# Stroop EEG 报告功能说明（跨版本移植指南）

> **2026-08-16 状态说明**：正式结束页已迁到共享壳 `StroopCombinedReportView`（`stroop_combined_rpt.dart` + `ParadigmDisplayEegProfile.stroop`）。下文部分路径指向历史 `stroop_rpt` / 专用 adapter，移植时请同时对照 [PARADIGM_REPORT_README.md](PARADIGM_REPORT_README.md)。


> **文档用途**：说明当前 Stroop **行为 + 脑电组合报告**及生产 CSV 适配方式。  
> **算法来源**：本仓库 `5_10/` 迁移包（2026-05-10）；滤波、ERP、地形图与 Theta 算法已迁入当前 `lib/`。  
> **当前状态**（2026-07）：正式任务结束后读取本次 Block CSV，生成实测 EEG 描述性报告；缺失或低有效 epoch 会明确显示数据质量状态。

---

## 0. 30 秒结论

| 问题 | 答案 |
|------|------|
| EEG 报告代码在哪？ | 当前 `lib/Common/Algorithms/` 与 `lib/Pages/stroop_rpt.dart` |
| 另一版如何确认有没有？ | 用 §7 的关键字 grep |
| 没有时从哪拷？ | 按 §8 从本仓库 `5_10/` 拷到对方工程 |
| 正式联调调哪个 API？ | `StroopEEGProcessor.processFromReal(eeg, epochs)` |
| 游戏侧要提供什么？ | 连续 EEG + 每试次 `onsetSample` / `isIncongruent` / `isCorrect` |
| 和当前游戏报告的关系？ | 正式完成页为 `StroopCombinedReportView`，同时显示真实行为和 EEG |

---

## 0.1 当前生产适配器（实现状态）

生产入口为 `lib/Common/Algorithms/stroop_eeg_csv_adapter.dart`：

1. 游戏停止录制并完成 CSV 写盘后，先快照
   `ParadigmEegSessionTracker.blocks`，再清理 tracker。
2. 每个 Block 从其 `storagePath/EP` 查找同一设备的
   `*_eeg_EP_<id>-ch<id>.csv`，要求物理通道 `1..5` 齐全。
3. 物理通道按 `1..5` 映射为 **Fp1、F3、Fz、F4、Fp2**。
4. 每个文件按无表头的 `timestamp_ms,sample_index,value` 解析；五通道取共同
   时间范围，并在绝对 Unix 毫秒轴上做线性插值，生成名义 **1000 Hz**
   虚拟连续信号。
5. 多 Block 按 `blockIndex` 排序，分别对齐本 Block 的行为试次，然后用
   **1000 点安全 padding** 拼接。Epoch 的 onset 会加上该 Block 在拼接信号
   中的偏移，因此不会跨 Block 误取数据。
6. 行为映射仅包含正式、非 miss 试次：
   `condition == 'incongruent'` → `isIncongruent`，
   当前 `StroopTrialData.isCorrect` → `isCorrect`。
   **不做任何 correctness 翻转。**
7. 每个 epoch 必须完整覆盖 `[-200,+800] ms`；越界 trial 会被排除。缺少五
   通道、共同范围不足、CSV 时间戳异常、没有有效 epoch 等情况返回可读错误，
   报告仍保留行为部分。
8. tracker 无 Block 条目但只有当前 `recordingPath` 时，支持单路径回退。

正式处理调用 `StroopEEGProcessor.processFromReal`，不裁幅、不合成、不注入、
不增强 EEG。Mock、高噪和 EDF API 只供三条 debug 路由使用。

---

## 1. 功能目标（报告展示什么）

报告页（`iPadStroopUltraDashboard` / `StroopReportContent`）左侧为占位评分/文案，**真正接 EEG 的是三块图**：

1. **前额地形图（N200 / N450）**  
   - 用「不一致且答对」试次的条件平均 ERP，在 N200 窗（150–250 ms）、N450 窗（350–550 ms）算各通道平均绝对幅值 → `[0,1]` intensity。  
   - 仅前额 5 通道有值；其余电极可填 0（蓝）。演示时若 Fz 不是最强，会把 Fz 与最大值互换，便于展示。

2. **ERP Overlay（Fz）**  
   - 红线：不一致 + 答对；蓝线：一致 + 答对。  
   - 时间窗：**刺激前 200 ms → 刺激后 800 ms**（共 1000 点 @ 1000 Hz 名义采样）。  
   - 两条件共用同一归一化尺度。

3. **Theta Stack（Fz，4–8 Hz）**  
   - 最多 **8** 条「不一致且答对」试次。  
   - 每条是完整 **RMS 功率包络热力图**（不是单峰渐变）。  
   - 时间轴与 ERP 对齐：左缘 −200 ms，**20% 处为 onset**，右缘 +800 ms。

**演示增强（仅 mock 高噪 / 真实 EDF 调试）**：`demoEnhance=true` 时对 epoch 限幅并软注入 N200/N450（N450 = cosine-phase theta burst），保证演示可见；**正式 `processFromReal` 默认不做注入**。

---

## 2. 权威文件清单（从本仓库取代码）

### 2.1 必须拷贝（功能本体）

| 本仓库路径 | 放入对方工程路径 | 说明 |
|------------|------------------|------|
| `5_10/lib/Common/Algorithms/stroop_eeg_processor.dart` | `lib/Common/Algorithms/stroop_eeg_processor.dart` | **新建**。滤波、Mock、EDF、ERP、Topo、Theta |
| `5_10/lib/Pages/stroop_rpt.dart` | `lib/Pages/stroop_rpt.dart` | **新建或替换**。报告 UI + Painter |
| `5_10/assets/debug/stroop_real.edf` | `assets/debug/stroop_real.edf` | 可选，仅调试 EDF 模式 |
| `5_10/assets/debug/stroop_trails.json` | `assets/debug/stroop_trails.json` | 可选，配套行为 JSON（文件名是 trails 拼写） |

### 2.2 按需合并（不要整文件覆盖）

| 本仓库路径 | 对方需改什么 |
|------------|--------------|
| `5_10/lib/Routers/router.dart` | **只合并**三条 debug 路由 + `import` stroop_rpt |
| `5_10/lib/main.dart` | **只合并** `kDebugMode` 下三张调试入口卡片 + `_buildDebugTile`；勿盲目整文件覆盖 |
| `pubspec.yaml` | 增加两行 assets（见 §5） |

### 2.3 参考文档（不必运行）

| 路径 | 内容 |
|------|------|
| `5_10/README.md` | 迁移 checklist |
| `5_10/docs/STROOP_5_10_EEG_README.md` | 算法细节（偏早期） |
| **本文** `docs/stroop_report.md` | 跨版本定位与用法（推荐给另一对话） |

> 当前实现已包含报告、处理器、CSV 适配器、三条 debug 路由和 pubspec debug assets。

---

## 3. 处理管线（算法入口）

```
输入: StroopRawEEG + List<StroopEpoch>
        │
        ▼
  50 Hz 陷波 → 0.1 Hz 高通 → 30 Hz 低通（零相位 filtfilt）
        │
        ▼
  按 epoch 切 [-200, +800] ms
  · 不一致∧正确 → ERP 红 / 地形图 / Theta
  · 一致∧正确   → ERP 蓝
        │
        ▼
  （可选）demoEnhance：限幅 + N200/N450 软模板
        │
        ▼
  StroopEEGResult → UI Painters
```

### 3.1 对外 API（`StroopEEGProcessor`）

| 方法 | 用途 |
|------|------|
| `processFromMockIdeal()` | 低噪固定种子，验算法 |
| `processFromMockHighNoise()` | 高噪 + `demoEnhance` |
| `processFromEDF({edfAsset, trialsAsset})` | 读打包 EDF+JSON；`demoEnhance` + `n450Scale: 2.0` |
| **`processFromReal(eeg, epochs)`** | **正式联调**，无注入 |
| `processFromMock()` | 等同 Ideal |

依赖：`epstudio_ctl_flutter`（仅 `processFromEDF` 需要 `EDFReader` / `EdfFileUtil`）。

### 3.2 常量（名义 1000 Hz）

```dart
kStroopFs = 1000
kPreStimMs = 200
kPostStimMs = 800
kEpochSamples = 1000   // 时间轴长度
kBaselineSamples = 200 // = onset 在 buffer 中的索引
```

真实 EDF 采样率约 **992 Hz**；Mock 用 1000。非 1000 Hz 联调时，需核对分段与 theta 滤波是否按真实 `eeg.sampleRate`（当前 theta 带通内部仍多用 `kStroopFs`）。

### 3.3 数据模型

**输入**

```dart
StroopRawEEG {
  int sampleRate;
  List<String> channels;          // 至少含 Fz
  List<List<double>> data;        // [通道][采样]，µV
}

StroopEpoch {
  int onsetSample;                // 刺激 onset 在连续 EEG 中的下标
  bool isIncongruent;             // 色词不一致
  bool isCorrect;                 // 答对（排除 miss）
}
```

后端 JSON 工厂：`StroopRawEEG.fromBackendJson` / `StroopEpoch.fromBackendJson`  
键名：`sample_rate`, `channels`, `data`；`onset_sample`, `is_incongruent`, `is_correct`。

**输出**

```dart
StroopEEGResult {
  List<double> erpIncongruent;      // Fz，[-1,1]，1000 点
  List<double> erpCongruent;
  Map<String,double> topoN200;      // [0,1]
  Map<String,double> topoN450;
  List<ThetaStripData> thetaStrips; // ≤8
  int nIncongruentCorrect;
}

ThetaStripData {
  double hotspotX;                  // 峰值位置 [0,1]（0=-200ms，0.2=onset）
  double intensity;
  bool isConflict;
  List<double> powerEnvelope;       // 完整热力图行，长度 ≈ kEpochSamples
}
```

### 3.4 通道约定

| 场景 | 顺序 |
|------|------|
| Mock | `Fp1, Fp2, Fz, F3, F4` |
| EDF 调试（物理左→右） | **`Fp1, F3, Fz, F4, Fp2`**（按 EDF key 排序后赋名） |
| ERP / Theta 显示通道 | **Fz** |

### 3.5 EDF 调试 JSON 与正式正确性

旧迁移包曾因调试 JSON 缺陷翻转不一致试次正确性。当前实现已删除该兼容：

```dart
final isIncongruent = !(m['isMatchColor'] as bool);
final isCorrect = m['isCorrect'] as bool;
```

正式 CSV 路径直接使用 `StroopTrialData.isCorrect`，**禁止翻转**。EDF 路径是
隔离的 debug API，并同样保留 JSON 原始正确性。

---

## 4. UI 与调试入口

### 4.1 主 Widget

| Widget | 作用 |
|--------|------|
| `iPadStroopUltraDashboard({ debugMode, isInComboMode })` | 全屏报告；debug 按钮按模式加载 EEG |
| `StroopReportContent({ gameData, eegResult })` | 可嵌入组合报告；传入 `eegResult` 即跳过 mock |

```dart
enum StroopDebugMode { ideal, highNoise, realData }
```

### 4.2 Debug 路由（仅需存在于 GoRouter）

| Path | Mode |
|------|------|
| `/stroop_rpt_debug` | ideal |
| `/stroop_rpt_debug_noise` | highNoise |
| `/stroop_rpt_debug_real` | realData |

Assessment 页在 `kDebugMode` 下三张卡片跳转同上。

### 4.3 时间轴（Painter 与数据一致）

- buffer 索引 `0` → −200 ms  
- 索引 `200`（`kBaselineSamples`）→ **onset = 0 ms**（画布宽度约 **20%**）  
- 索引 `999` → +800 ms  

---

## 5. Assets（pubspec）

```yaml
flutter:
  assets:
    - assets/debug/stroop_real.edf
    - assets/debug/stroop_trails.json
```

仅调试 EDF 模式需要；正式 `processFromReal` 可不打包这两文件。

---

## 6. 与当前 `beh-test` 游戏如何对接

### 6.1 当前游戏位置（行为侧已演进）

| 项 | 路径 / 路由 |
|----|-------------|
| 游戏 UI | `lib/Pages/stroop_game.dart` |
| 试次配置 | `lib/Pages/stroop_task_config.dart` |
| 行为落盘 | `lib/Controller/stroop_behavior_controller.dart` |
| 路由 | `/stroop`, `/stroop_configuration_view`, `/stroop_tutorial_view` |
| **当前结束报告** | `StroopCombinedReportView`（行为 + EEG；EEG 不可用时显示原因） |

### 6.2 行为字段 → `StroopEpoch` 映射

`StroopTrialData`（`stroop_behavior_controller.dart`）关键字段：

| 游戏字段 | EEG 报告字段 |
|----------|----------------|
| `stimulusOnset`（Unix ms） | 与 EEG 时间戳对齐 → `onsetSample` |
| `condition == 'incongruent'` 或 `!isCongruent` | `isIncongruent` |
| `isCorrect` | `isCorrect` |
| `isMiss` / `isPractice` | **不要进 epoch 列表** |

示例：

```dart
for (final t in trials.where((t) => !t.isPractice && !t.isMiss)) {
  final onsetSample = firstIndexWhere(eegTimesMs, (ts) => ts >= t.stimulusOnset);
  if (onsetSample < 0) continue;
  epochs.add(StroopEpoch(
    onsetSample: onsetSample,
    isIncongruent: t.condition == 'incongruent',
    isCorrect: t.isCorrect,
  ));
}
final result = await StroopEEGProcessor.processFromReal(eeg, epochs);

// 展示
StroopReportContent(eegResult: result);
```

`onsetSample` 对齐方式与 EDF 调试一致：**第一个 EEG 采样时间戳 ≥ 刺激 onset**。

### 6.3 两套「报告」不要混

| 名称 | 文件 | 内容 |
|------|------|------|
| 被试行为报告 | `stroop_game.dart` 内 `StroopReportView` | 正确率、RT、interference |
| EEG 临床演示报告 | `stroop_rpt.dart` | 地形图、ERP、Theta Stack |

另一版若只有行为报告，**不能**认为 EEG 报告已存在。

---

## 7. 另一版程序：如何「找得到 / 找不到」

在对方仓库检索：

```text
StroopEEGProcessor
stroop_eeg_processor
iPadStroopUltraDashboard
StroopReportContent
ThetaStripData
/stroop_rpt_debug
processFromEDF
kStroopFs
powerEnvelope
```

| 结果 | 含义 | 动作 |
|------|------|------|
| 命中 `stroop_eeg_processor` + `stroop_rpt` | 已有 EEG 报告骨架 | 对照本文 API / 时间轴 / 通道，合并 diff |
| 只有 `StroopReportView` / 行为 summary | **仅有行为报告** | 从本仓库 `5_10/` 按 §8 拷贝 |
| 完全无 stroop 报告相关 | 需全量移植 | 拷贝文件 + 合并路由 + 接 `processFromReal` |

也可对照 git 历史：本仓库有 commit  
`[5_10] Stroop EEG report integration: processor, UI, routes, data, migration pack`（`90c8d85`）。

---

## 8. 移植步骤（另一版没有时）

1. 从本仓库复制 §2.1 四个文件（EDF/JSON 可选）。  
2. `pubspec.yaml` 声明 assets（若用 EDF 调试）。  
3. `flutter pub get`。  
4. Router 增加三条 `/stroop_rpt_debug*`（或先只挂一条验证）。  
5. （可选）Assessment 页加 `kDebugMode` 入口。  
6. Debug 跑通 ideal → highNoise → realData。  
7. 用游戏 `StroopTrialData` + 真实 EEG 调 `processFromReal`。  
8. 删掉 / 关掉 `processFromEDF` 里的 `isCorrect` 翻转。  
9. 正式路径关闭 `demoEnhance`（`processFromReal` 已关闭）。  
10. 决定是否用 `StroopReportContent` 嵌进现有组合报告，或单独路由。

---

## 9. 演示 vs 正式：参数速查

| 项 | 演示（高噪 / EDF） | 正式 |
|----|-------------------|------|
| 入口 | `processFromMockHighNoise` / `processFromEDF` | `processFromReal` |
| `demoEnhance` | true | false |
| `n450Scale` | EDF 用 2.0 | 1.0（默认） |
| trails 翻转 | EDF 临时开 | **关** |
| 有效试次 | 不一致∧正确（演示可人为造） | 真实答对；epoch 太少则 SNR 差 |

---

## 10. 已知坑（移植时优先核对）

1. **`beh-test` 的 `5_10/router` 仍引用旧 `stroop.dart`**，与当前 `stroop_game.dart` 不同——合并路由时只取 **报告三条**，不要覆盖整份 router。  
2. **Theta 热力图依赖 `powerEnvelope`**；旧文档若只写 `hotspotX`，对方 UI 可能仍是单峰渐变——以 `5_10` 里 `ThetaStackPainter` 为准。  
3. **通道顺序**：EDF 用 `Fp1,F3,Fz,F4,Fp2`；注释里旧写法可能过时。  
4. **文件名** `stroop_trails.json`（trails）不是 trials。  
5. 报告里 **认知分 / AI 文案 / RT 曲线** 仍多为硬编码，与 EEG 无关；接行为数据是后续工作。  
6. 非 1000 Hz 设备：分段用 `onsetSample ± ms*fs/1000`，并检查 theta 滤波 fs。

---

## 11. 给「另一对话」的最短 Prompt 模板

可直接粘贴：

```text
请在当前工程检索 Stroop EEG 报告是否存在（关键字：StroopEEGProcessor、
stroop_rpt、iPadStroopUltraDashboard、/stroop_rpt_debug）。

若不存在：从兄弟仓库路径
  .../cognitive_psychological_assessment_system/5_10/
按 docs/stroop_report.md §2 与 §8 拷贝并接线。

正式数据用 StroopEEGProcessor.processFromReal(StroopRawEEG, List<StroopEpoch>)；
epoch 由游戏 StroopTrialData 映射（排除 practice/miss），
onsetSample = EEG 时间戳中第一个 ≥ stimulusOnset 的下标。
不要使用 processFromEDF 里的 isCorrect 翻转逻辑。
```

---

## 12. 版本备忘

| 项 | 值 |
|----|-----|
| 报告功能落地标记 | git `[5_10]` / 目录 `5_10/` |
| 本说明编写时分支 | `beh-test`（游戏已更新，EEG 报告未合回 `lib/`） |
| 本文路径 | `docs/stroop_report.md` |
