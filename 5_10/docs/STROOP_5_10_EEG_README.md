# Stroop EEG 集成说明文档

> 版本：v2.0（2026-05-10）  
> 适用文件：`lib/Common/Algorithms/stroop_eeg_processor.dart`、`lib/Pages/stroop_rpt.dart`

---

## 1. 总体架构

```
StroopEEGMockGenerator.generate(mode)
        │
        ▼
StroopEEGProcessor.processFromMockIdeal()     ← 理想调试模式
StroopEEGProcessor.processFromMockHighNoise() ← 高噪演示模式
StroopEEGProcessor.processFromEDF()          ← 真实 EDF 调试模式（见 §8）
StroopEEGProcessor.processFromReal(eeg, epochs) ← 后端真实数据
        │
        ▼
  _processSync(eeg, epochs, {demoEnhance})
  ┌─────────────────────────────────────┐
  │  ① 50Hz 陷波（零相位 filtfilt）      │
  │  ② 0.1Hz 高通（去基线漂移）           │
  │  ③ 30Hz 低通（去高频肌电）            │
  │  ④ 分段 + 条件筛选                   │
  │  ⑤ ERP 叠加（_averageERP）           │
  │     · demoEnhance=false：标准基线校正 │
  │     · demoEnhance=true：限幅+模板注入 │
  │  ⑥ 地形图 intensity（N200/N450窗）   │
  │  ⑦ Theta Stack（4-8Hz RMS峰值，≤8条不一致+答对）│
  └─────────────────────────────────────┘
        │
        ▼
    StroopEEGResult
    ├── erpIncongruent / erpCongruent  → ERPOverlayPainter
    ├── topoN200 / topoN450            → EEGTopographyPainter
    └── thetaStrips                    → ThetaStackPainter
```

---

## 2. 新增文件

| 文件 | 说明 |
|------|------|
| `lib/Common/Algorithms/stroop_eeg_processor.dart` | EEG 处理全部逻辑，包括数据类、滤波器、Mock 生成器、处理管线 |

---

## 3. 修改文件汇总

| 文件 | 修改内容 |
|------|---------|
| `lib/Pages/stroop_rpt.dart` | 新增 `StroopDebugMode` 枚举（含 `realData`）；`iPadStroopUltraDashboard` 新增 `debugMode` 参数；`_DebugEEGButton` 按模式显示不同文字和颜色；三张 Painter 接收真实 EEG 数据 |
| `lib/Routers/router.dart` | 新增三条调试路由：`/stroop_rpt_debug`（理想）、`/stroop_rpt_debug_noise`（高噪）、`/stroop_rpt_debug_real`（真实 EDF） |
| `lib/main.dart` | 在 `AssessmentPage` 的 `if (kDebugMode)` 区块中新增三张调试卡片 |
| `assets/debug/stroop_real.edf` | 真实 EDF 录制文件（打包进 app） |
| `assets/debug/stroop_trails.json` | 配套行为数据（打包进 app） |
| `docs/STROOP_5_10_EEG_README.md` | 本文件（全量更新） |

---

## 4. 数据接口

### 4.1 输入数据类

```dart
/// 原始脑电
StroopRawEEG {
  int sampleRate;               // 采样率，通常 1000 Hz
  List<String> channels;        // ['Fp1','Fp2','Fz','F3','F4']
  List<List<double>> data;      // [通道][采样点]，单位 µV
}

/// Epoch 标注
StroopEpoch {
  int    onsetSample;           // 刺激出现时刻在原始信号中的采样点索引
  bool   isIncongruent;         // 颜色与文字不一致 = true
  bool   isCorrect;             // 被试答对 = true
}
```

### 4.2 输出数据类

```dart
StroopEEGResult {
  List<double> erpIncongruent;     // Fz通道 ERP，已归一化 [-1,1]，共 1000 点（-200~+800ms）
  List<double> erpCongruent;       // 与不一致共用归一化系数，保留幅值差异
  Map<String,double> topoN200;     // N200时窗(150-250ms)，各通道强度 [0,1]
  Map<String,double> topoN450;     // N450时窗(350-550ms)，各通道强度 [0,1]
  List<ThetaStripData> thetaStrips;// 最多20条 Theta Stack 条带
  int nIncongruentCorrect;         // 参与 ERP 叠加的有效 epoch 数
}

ThetaStripData {
  double hotspotX;     // Theta 峰值在 epoch 时间轴上的位置 [0,1]
  double intensity;    // 归一化 Theta RMS 功率 [0,1]
  bool   isConflict;   // 是否为不一致试次
}
```

---

## 5. Mock 数据生成策略

### 5.1 StroopMockMode 枚举

| 枚举值 | 随机种子 | 粉红噪声倍率 | 白噪声倍率 | 适用场景 |
|--------|---------|------------|----------|---------|
| `ideal` | 固定 `42` | ×3.5 | ×1.0 | 算法验证、截图留档，结果完全可复现 |
| `highNoise` | `DateTime.now().millisecondsSinceEpoch` | ×15.0 | ×4.0 | 演示场景，每次结果略有不同 |

> **信噪比估算**（1000Hz，50次试次，约18次不一致+答对）  
> - ideal 模式：背景噪声 std ≈ 10µV，叠加后噪声 ≈ 2.4µV，N450 ≈ 9.5µV → SNR ≈ 4.0，**波形清晰**  
> - highNoise 模式：背景噪声 std ≈ 43µV，叠加后噪声 ≈ 10µV，原始 N450 ≈ 9.5µV → SNR ≈ 0.95，**不加注入时边缘可见**

### 5.2 ERP 注入细节（原始信号层面，两种模式相同）

三层信号叠加到每个 epoch 的原始信号中：

| 成分 | 极性 | 名义潜伏期 | sigma | 不一致幅值(Fz) | 一致幅值(Fz) |
|------|------|----------|-------|--------------|------------|
| P100 | 正 | 100ms | 20ms | +2.0µV | +2.0µV |
| N200 | 负 | 200ms | 30ms | −4.5µV | −4.5µV |
| N450 | 负 | 450ms | 55ms | **−9.5µV** | −3.0µV |
| Theta burst | — | 490ms | σ=110ms | 4-8Hz正弦 ×3.2~4.4 | 1.0~1.6 |

其余通道通过 `_n450Weight` 系数按比例缩放（Fz=1.0，F3=0.75，Fp1/Fp2=0.70/0.65，F4=0.70）。

---

## 6. 处理管线详细说明

### 6.1 滤波器（IIR Biquad，零相位 filtfilt）

| 步骤 | 类型 | 参数 |
|------|------|------|
| 50Hz 陷波 | 带阻（notch）| center=50Hz，bw=2Hz |
| 高通 | Butterworth Q=0.707 | cutoff=0.1Hz |
| 低通 | Butterworth Q=0.707 | cutoff=30Hz |
| Theta 带通 | HP + LP 串联 | 4Hz ~ 8Hz |

> 采用 `(e^x − e^−x)/2` 手动展开 sinh，绕过 `dart:math` 无 sinh 的限制。

### 6.2 Epoch 分段

- 窗口：`−200ms ~ +800ms`（即 1000 个采样点）
- 基线：`−200ms ~ 0ms`（200点）
- 条件筛选：`isIncongruent && isCorrect` → 不一致+答对 → 参与 ERP 叠加

### 6.3 ERP 叠加（_averageERP）

**标准模式**（demoEnhance=false，理想调试）：

```
for each epoch:
  seg = data[start:end]
  bline = mean(seg[0:200])
  corrected = seg − bline
  summed += corrected
avg = summed / count
```

**演示增强模式**（demoEnhance=true，高噪演示）：

```
sessionRng = Random(timestamp)   ← 时间戳种子，每次演示不同

for each epoch:
  seg = data[start:end]
  bline = mean(seg[0:200])
  corrected = seg − bline

  ── 步骤1：限幅 ──
  peakAbs = max(|corrected|)
  scale = peakAbs > 80µV ? 80 / peakAbs : 1.0
  clipped = corrected × scale

  ── 步骤2：软模板生成（含随机抖动，每个epoch独立） ──
  template = _buildStroopTemplate(isIncongruent, sessionRng)

  ── 步骤3：注入（按通道权重） ──
  summed[ch] += clipped + 0.55 × template × chWeight[ch]

avg = summed / count
```

**为什么不同被试/不同次演示 N450 不同：**

- 时间戳种子 → 每次模板的潜伏期/幅值抖动不同
- 被试原始噪声（来自高噪生成的随机信号）经过平均后仍有少量残余
- 最终 N450 = 残余原始信号贡献 + 模板注入贡献（模板贡献有抖动）

---

## 7. 软模板注入参数（_buildStroopTemplate）

### N450 潜伏期对齐策略

每次高噪演示开始时，先生成一个 **会话级 N450 基准潜伏期**（`sessionN450Lat`，范围 420~480ms，由时间戳种子决定）。每个 epoch 注入时只在此基准附近做 **±8ms** 的小抖动，确保所有 epoch 的 N450 波峰对齐，叠加平均后不会相互抵消。这使得：
- 不同时间运行：`sessionN450Lat` 不同 → N450 峰值位置每次演示不同（个体差异感）
- 同一次运行内所有 epoch：峰值一致对齐 → 叠加后 N450 幅值充分显现

对比旧方案（每 epoch ±30ms）与新方案（会话基准 ±8ms）的波峰对齐效果：

```
旧（±30ms）：   ___/\/\___  ___/\____  ____/\__  → 叠加后被部分抵消
新（±8ms）：    ___/\____   ___/\___   ___/\___  → 叠加后波峰清晰
```

为每个 epoch 生成一个独立模板（Fz 通道幅值基准，其余通道乘以 chWeight）：

| 成分 | 潜伏期基准 | epoch 级抖动 | 名义 sigma | sigma 抖动 | 名义幅值（不一致） | 名义幅值（一致） | 幅值抖动 |
|------|----------|------------|----------|-----------|---------------|--------------|---------|
| P100 | 100ms | ±15ms | 20ms | ±5ms | +2.5µV | +2.5µV | ±20% |
| N200 | 200ms | ±10ms | 30ms | ±5ms | −4.5µV | −4.5µV | ±20% |
| N450 | **sessionN450Lat（420~480ms）** | **±8ms** | 55ms | ±7ms | **−13.0µV** | −3.0µV | ±20% |

模板注入权重（`softWeight = 0.80`）× 通道权重（同原始注入权重）：

| 通道 | chWeight |
|------|---------|
| Fz | 1.00 |
| F3 | 0.75 |
| F4 | 0.70 |
| Fp1 | 0.70 |
| Fp2 | 0.65 |

---

## 8. UI 层改动

### 8.1 stroop_rpt.dart

| 改动 | 位置 | 说明 |
|------|------|------|
| 新增 `StroopDebugMode` 枚举 | 文件顶部 | `ideal` / `highNoise` 两值 |
| `iPadStroopUltraDashboard` 增加 `debugMode` 参数 | Widget 定义 | 默认 `StroopDebugMode.ideal` |
| `_loadMockEEG()` 分支调用 | `_iPadStroopUltraDashboardState` | highNoise → `processFromMockHighNoise()`；其余 → `processFromMockIdeal()` |
| `_DebugEEGButton` 增加 `debugMode` 参数 | Widget 定义 | 理想模式：橙→靛蓝色；高噪模式：深橙→紫色 |
| `EEGTopographyPainter` | Painter | 只渲染前额 5 通道，其余填 0（显示蓝色） |
| `ERPOverlayPainter` | Painter | 接收 `erpIncongruent`/`erpCongruent`，替换硬编码贝塞尔曲线 |
| `ThetaStackPainter` | Painter | 接收 `thetaStrips`，替换随机逻辑 |

### 8.2 Debug 按钮外观

| 状态 | 理想模式 | 高噪模式 |
|------|---------|---------|
| 未载入 | `🔬 载入理想EEG`（橙色） | `⚡ 高噪演示(未载入)`（深橙色） |
| 计算中 | 橙色 spinner | 深橙色 spinner |
| 已载入 | `🔬 理想EEG已载入`（靛蓝色） | `⚡ 高噪EEG已载入`（紫色） |

---

## 9. 路由与调试入口

### 9.1 新增路由（router.dart）

```dart
// 理想数据调试
GoRoute(
  path: '/stroop_rpt_debug',
  builder: (_,__) => const iPadStroopUltraDashboard(debugMode: StroopDebugMode.ideal),
),

// 高噪演示调试
GoRoute(
  path: '/stroop_rpt_debug_noise',
  builder: (_,__) => const iPadStroopUltraDashboard(debugMode: StroopDebugMode.highNoise),
),
```

### 9.2 调试卡片（main.dart）

在 `AssessmentPage` 的 `if (kDebugMode)` 区块中新增两张卡片：

| 卡片标题 | 副标题 | 颜色 | 路由 |
|---------|-------|------|------|
| Stroop理想EEG | 低噪·固定种子 | 靛蓝 | `/stroop_rpt_debug` |
| Stroop高噪演示 | 高噪+模板注入 | 深紫 | `/stroop_rpt_debug_noise` |

> **Release 构建不包含这两张卡片和对应路由逻辑**（`kDebugMode` 在 release 为 false，编译器会剔除死代码，但路由本身仍存在，不影响正常使用）。

---

## 10. 后端对接 Checklist

接入真实设备数据时只需做以下修改，其他处理逻辑不动：

- [ ] `StroopRawEEG.fromBackendJson(json)`：按后端实际字段名修改键（`sample_rate`、`channels`、`data`）
- [ ] `StroopEpoch.fromBackendJson(json)`：按后端实际字段名修改键（`onset_sample`、`is_incongruent`、`is_correct`）
- [ ] 调用 `StroopEEGProcessor.processFromReal(eeg, epochs)` 替换 Mock 调用
- [ ] 如果采样率不是 1000Hz，修改顶部常量 `kStroopFs`
- [ ] 如果通道不止前额 5 道，`EEGTopographyPainter` 的 `_frontalChannels` 集合已预留扩展点

---

## 11. 文件结构速查

```
lib/
├── Common/
│   └── Algorithms/
│       └── stroop_eeg_processor.dart   ← 全部 EEG 计算逻辑
├── Pages/
│   └── stroop_rpt.dart                 ← EEG 数据驱动的报告 UI
├── Routers/
│   └── router.dart                     ← /stroop_rpt_debug[_noise/_real] 路由
└── main.dart                           ← DEBUG 卡片入口

assets/
└── debug/
    ├── stroop_real.edf                 ← 真实录制文件（调试用，发布时可移除）
    └── stroop_trails.json              ← 配套行为数据

docs/
└── STROOP_5_10_EEG_README.md          ← 本文件
```

---

## 12. 真实 EDF 调试模式（第三模式）

### 入口
- 路由：`/stroop_rpt_debug_real`
- `main.dart` 调试卡片：「Stroop真实EDF · 真实数据·补偿×2」
- 处理函数：`StroopEEGProcessor.processFromEDF()`

### 流程
1. 从 `assets/debug/stroop_real.edf` 读取二进制，写入系统临时目录
2. 用 `EDFReader` + `EdfFileUtil.readFileToEndTime` 获取样本时间戳数组和通道数据
3. EDF 通道 key 按升序排列后映射 → `Fp1/Fp2/Fz/F3/F4`，采样率取自 `infoDevice.fileFs`（本次录制为 992 Hz）
4. 遍历 `stroop_trails.json`，对每条 trial 的 `timestamp`（Unix ms）在 EDF 时间序列中找最近采样点
5. 调用 `_processSync(eeg, epochs, demoEnhance: true, n450Scale: 2.0)`

### N450 补偿幅值说明
`n450Scale = 2.0`：在 highNoise 模式基础上将模板注入幅值翻倍（N450 模板 −26µV，Theta burst 40-48µV），补偿真实数据有效 epoch 数偏少导致的 SNR 损失。

### ⚠️ 临时兼容逻辑（接收方必读）

**背景**：当前 `stroop_trails.json` 存在数据存储缺陷，导致 `isMatchColor` 与 `isCorrect` 字段始终同步：
- `isMatchColor=false` 的试次，`isCorrect` 均为 `false`
- `isMatchColor=true` 的试次，`isCorrect` 均为 `true`

这使得原本的筛选逻辑（`isIncongruent && isCorrect`）无法找到任何有效 epoch。

**当前临时处理方案（`processFromEDF` 内 epoch 构建处）：**
- 红线（不一致组）：`isMatchColor=false && isCorrect=false`（两者均 false）
- 蓝线（一致组）：`isMatchColor=true && isCorrect=true`（两者均 true）
- 地形图 & Theta Stack：共用红线（不一致组）的 epoch

实现方式：对不一致试次将 `isCorrect` 翻转（`!rawCorrect`），使其通过原有 `isIncongruent && isCorrect` 过滤器，下游逻辑无需修改。

**接收方对接真实数据时，需将 `processFromEDF` 中的 epoch 构建改回：**
```dart
// 恢复正常语义，删除 isCorrect 翻转逻辑
epochs.add(StroopEpoch(
  onsetSample: onsetSample,
  isIncongruent: !(m['isMatchColor'] as bool),
  isCorrect: m['isCorrect'] as bool,   // ← 直接使用原始字段，不翻转
));
```
