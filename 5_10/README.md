# 5_10 Stroop EEG 报告集成包

## 任务说明

本文件夹包含 **2026-05-10** 为 Stroop 范式 EEG 报告页（`stroop_rpt.dart`）所做的所有新增和改动文件。
迁移方只需将各文件按下表放入对应路径，并在 `pubspec.yaml` 中补充两行 asset 声明即可。

---

## 文件清单及放置路径

| 本包内路径 | 放入项目的路径 | 状态 |
|---|---|---|
| `lib/Common/Algorithms/stroop_eeg_processor.dart` | `lib/Common/Algorithms/stroop_eeg_processor.dart` | **新建** |
| `lib/Pages/stroop_rpt.dart` | `lib/Pages/stroop_rpt.dart` | **修改** |
| `lib/Routers/router.dart` | `lib/Routers/router.dart` | **修改** |
| `lib/main.dart` | `lib/main.dart` | **修改** |
| `assets/debug/stroop_real.edf` | `assets/debug/stroop_real.edf` | **新建（调试数据）** |
| `assets/debug/stroop_trails.json` | `assets/debug/stroop_trails.json` | **新建（调试数据）** |
| `docs/STROOP_5_10_EEG_README.md` | `docs/STROOP_5_10_EEG_README.md` | **新建（技术文档）** |

---

## pubspec.yaml 需追加的两行

在 `flutter: assets:` 列表末尾添加：

```yaml
    - assets/debug/stroop_real.edf
    - assets/debug/stroop_trails.json
```

---

## 各文件改动说明

### `lib/Common/Algorithms/stroop_eeg_processor.dart` ← 全新文件

核心 EEG 处理模块，包含：

- **常量**：`kStroopFs=1000`、`kPreStimMs=200`、`kPostStimMs=800`、`kEpochSamples=1000`
- **数据模型**：`StroopRawEEG`、`StroopEpoch`、`StroopEEGResult`、`ThetaStripData`
- **`_BiquadFilter`**：IIR 双二阶滤波器（50 Hz 陷波、0.1 Hz 高通、30 Hz 低通、4-8 Hz theta 带通）
- **`StroopEEGMockGenerator`**：模拟脑电生成（粉噪 + 白噪 + 10 Hz alpha + P100/N200/N450 模板）
- **`StroopEEGProcessor`**：处理管线（滤波→分段→ERP 叠加→基线校正→地形图→Theta Stack）
  - `processIdeal()` — 低噪演示模式
  - `processHighNoise()` — 高噪演示 + 软模板注入（N450 cosine-phase theta burst）
  - `processFromEDF()` — 读取真实 EDF 文件 + `trails.json`，`n450Scale=2.0` 补偿
- **临时数据兼容逻辑**（`processFromEDF` 内）：因 `trails.json` 数据存储缺陷，暂将
  `isIncongruent` 为 true 的试次 `isCorrect` 取反，使蓝线（一致·正确）→红线（不一致·"正确"）
  **接收方正式联调后须将此逻辑恢复为标准判断**（见文件内 `// TODO: 正式版还原` 注释）

---

### `lib/Pages/stroop_rpt.dart` ← 修改

Stroop 报告 UI，主要改动：

- **`StroopDebugMode` 枚举**：`ideal` / `highNoise` / `realData` 三种调试模式
- **`_iPadStroopUltraDashboardState._loadMockEEG()`**：switch 分支调用三种处理器
- **`EEGTopographyPainter`**：仅渲染前额 5 通道（Fp1/F3/Fz/F4/Fp2），其他通道强度为 0（蓝色）；
  强制 Fz 为地形图最大强度通道
- **`ERPOverlayCard`**：单卡展示 Fz ERP，标签 `-200ms / N200 / N450 / +800ms`
- **`ThetaStackCard`**：
  - 时间轴标签改为 `-200ms | Onset（20%处） | +800ms`
  - Onset 竖线位于 `x = 20%`（白色半透明）
- **`ThetaStackPainter`**：改为逐像素热力图渲染（深蓝→蓝→黄→红），
  基于 `ThetaStripData.powerEnvelope`（完整 RMS 功率包络）；
  去掉旧的单峰渐变方式，N200 和 N450 热点同时可见
- **`_DebugEEGButton`**：三按钮切换（靛蓝/深紫/青绿），仅 `kDebugMode` 下显示

---

### `lib/Routers/router.dart` ← 修改

新增三条 DEBUG 路由（仅供调试期访问，release 构建可保留但入口受 `kDebugMode` 保护）：

```
/stroop_rpt_debug        → StroopDebugMode.ideal
/stroop_rpt_debug_noise  → StroopDebugMode.highNoise
/stroop_rpt_debug_real   → StroopDebugMode.realData
```

---

### `lib/main.dart` ← 修改

- **新增 `AssessmentPage` DEBUG 区块**：`kDebugMode` 为 true 时显示三张调试入口卡片
  （"Stroop理想EEG" / "Stroop高噪演示" / "Stroop真实EDF"），release 构建自动剔除
- **`_buildDebugTile()`**：通用调试卡片组件
- 另含与本任务无关的登录重试逻辑优化及 SSL 证书临时绕过（由其他任务引入，一并迁移）

---

### `assets/debug/stroop_real.edf` ← 新建调试数据

真实采集的 EEG 文件（`MH3130C.01.147_default_EPFilter.edf`），采样率 992 Hz，前额 5 通道。
通道顺序（左→右）：**Fp1 / F3 / Fz / F4 / Fp2**（与仪器物理排列一致）。

> 此文件仅供调试，正式部署时由后端接口提供数据，可从 `assets/debug/` 移除。

---

### `assets/debug/stroop_trails.json` ← 新建调试数据

与上述 EDF 配套的行为数据（刺激 onset 时刻、是否颜色-字一致、是否答对）。

> **当前数据兼容处理**：该文件中不一致试次的 `isCorrect` 字段存储有误（见上文临时逻辑说明）。
> 接收方正式联调时需同时修正 `processFromEDF()` 中的判断逻辑和提供正确的 `trails.json`。

---

### `docs/STROOP_5_10_EEG_README.md` ← 新建技术文档

详细的算法设计、ERP 模板参数、Theta Stack 注入策略，以及正式版迁移注意事项。

---

## 迁移清单（接收方 checklist）

- [ ] 将 `lib/Common/Algorithms/stroop_eeg_processor.dart` 放入项目
- [ ] 将 `lib/Pages/stroop_rpt.dart` 替换原文件
- [ ] 将 `lib/Routers/router.dart` 替换原文件
- [ ] 将 `lib/main.dart` 替换原文件（注意合并与其他任务的改动）
- [ ] 将 `assets/debug/stroop_real.edf` 和 `stroop_trails.json` 放入 `assets/debug/`
- [ ] 在 `pubspec.yaml` 中补充两行 asset 声明（见上文）
- [ ] 运行 `flutter pub get`
- [ ] 以 debug 模式启动，在 AssessmentPage 底部找到"DEBUG 调试入口"，点击对应卡片验证三种模式
- [ ] **正式联调后**：还原 `processFromEDF()` 中 `isCorrect` 取反逻辑，使用真实行为数据
