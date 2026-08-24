# MOT 范式 Trial-by-Trial 技术文档（多目标追踪）

> **面向 Agent / 实现者**：本文档定义多目标追踪（Multiple Object Tracking, MOT）在本 App 内的**试次时序、行为学 JSON、Trial 级 EEG 对齐时间戳、录制与上传流程**。  
> **范围**：实验呈现与数据记录；**滤波、伪迹剔除、ERP/频谱指标计算** 由离线分析软件完成，不在本系统内实现。  
> **Trial 级 EEG 对齐**（JSON + CSV、不用 `event.edf` trial 码、帧补偿）→ [EEG_TRIAL_ALIGNMENT_README.md](EEG_TRIAL_ALIGNMENT_README.md)。

**实现状态**：`lib/Pages/mot_game.dart`、`lib/Controller/mot_behavior_controller.dart` 已实现；路由见 `router.dart`。

---

## 1. 任务定义（行为学，来自参数表）

### 1.1 规则摘要

- 屏幕 **8 个相同外观圆球** 全视野运动（**Excel 全视野**，不做侧化 block）。
- 其中 **N 个为目标**（N ∈ {2,3,4,5}），先 **闪烁标记 2 s**，再与干扰球 **同色** 一并 **随机运动 8 s**。
- 被试 **注视追踪**（追踪期不点击）；运动停止后 **点选** 认为是目标的球，再 **确认完成**。
- **练习**：2 目标 × 5 试（可给反馈）；**正式**：4 个负荷各 10 试，共 **40 试**。

### 1.2 默认参数与可配置项（v1.1）

配置模型：`lib/Pages/mot_task_config.dart`；UI：`MOTConfigView`。临床说明见 [MOT_CLINICIAN_GUIDE.md](MOT_CLINICIAN_GUIDE.md)，预设表 [MOT_PRESETS.csv](MOT_PRESETS.csv)。

| 参数 | 默认值 | 说明 |
|------|--------|------|
| `totalBalls` | 8 | 目标 + 干扰总数 |
| `loadScheduleMode` | `gradient` | `gradient` / `single` / `customList` |
| `minTargetLoad` / `maxTargetLoad` / `loadStep` | 2 / 5 / 1 | 梯度：从少到多、步长 |
| `trialsPerLoad` | 10 | 每个负荷级别试次数 |
| `singleTargetLoad` / `singleTrialCount` | 4 / 40 | 单一负荷模式 |
| `customTargetLoads` | [2,3,4,5] | 自定义列表模式 |
| `loadOrder` | `ascending` | `ascending` / `descending` / `shuffledBlocks` |
| `enablePractice` / `practiceTargetLoad` / `practiceTrials` | true / 2 / 5 | 练习 |
| `practiceShowFeedback` / `formalShowFeedback` | true / false | 试次间反馈 |
| `cueDurationMs` | 2000 | 目标闪烁/高亮标记 |
| `trackingDurationMs` | 8000 | 全体运动追踪 |
| `fixationDurationMs` | 800 | 试次前注视 |
| `itiDurationMs` | 1500 | 试次间休息 |
| `ballSpeedDegPerSec` | 8.0 | 视角速度（Excel 7–9°/s 取中值） |
| `ballDiameterDeg` | 1.5 | 球体直径（视角） |
| `minSeparationDiameter` | 2.0 | 球心最小间距 ≥ 2 倍球径 |
| `presetLabel` | '' | 临床预设名（写入 session meta） |

**预设**：`MOTPresets.basicBattery()`（8 球、2/3/4 目标、每负荷 4 试、8 s 追踪）、`behavioralStandard()`、`erpExploration()`、`quickScreening()`、`highLoadFixed()`。

**试次序列**：`MOTTaskConfig.buildFormalLoadSequence()`；练习负荷由 `practiceTargetLoad` 决定（不再写死 2）。

### 1.3 设计约束（实现必守）

1. **目标与干扰速度同分布**（防速度作弊）。  
2. **碰撞/反弹 + 最小间距**（减少不可分遮挡）。  
3. **正式试次无试次间反馈**（不泄露目标位置）。  
4. **固定速度、只操纵目标数**（勿同时拉高速度与负荷）。  
5. 每试次记录 **`trialSeed`**，轨迹可复现。

---

## 2. 核心文件（规划）

| 文件 | 职责 |
|------|------|
| `lib/Pages/mot_game.dart` | Config / Tutorial / GameEngine、试次状态机、时间戳采集 |
| `lib/Controller/mot_behavior_controller.dart` | 数据模型、本地存储、录制目录副本、云端上传 |

---

## 3. 产品流程与 EEG 录制

```
选患者 (GuineaPigCtl) → 评估中心 / 设置页 Config
    → Tutorial → GameEngine
    → safeStartRecord()          ← 练习开始前一次，贯穿练习+正式（学 FearImage）
    → 练习 5 试 + 正式 40 试
    → safeStopRecord()
    → saveToLocal / saveToRecordingFolder / uploadToCloud
    → 报告页（可选）
```

| 项 | 约定 |
|----|------|
| 录制分段 | **不分 Block 停录**；40+5 试约 10–15 min 单次录制 |
| 设备 | 真实蓝牙 / Mock；EEG **5 通道前额**（设备/SDK 决定，App 只存 CSV） |
| 会话 ID | `sessionId` = 游戏开始 `DateTime.now().millisecondsSinceEpoch` |

---

## 4. 单试次状态机与时间轴

```
[试次开始 trialIndex++]
    │
    ├─ Phase A: FIXATION（中央 +）
    │   └─ 固定或随机 500–1000 ms（默认 800 ms）
    │   └─ 拒绝点击
    │
    ├─ Phase B: CUE / ENCODING（8 球静止，目标闪烁/高亮）
    │   └─ setState 显示高亮 → addPostFrameCallback → cueOnset
    │   └─ 持续 cueDurationMs（2000 ms）
    │   └─ 结束：目标与干扰同色
    │
    ├─ Phase C: TRACKING（全体运动）
    │   └─ setState 开始运动 → addPostFrameCallback → motionOnset
    │   └─ 持续 trackingDurationMs（8000 ms）
    │   └─ 结束：setState 停止 → addPostFrameCallback → motionOffset
    │
    ├─ Phase D: RESPONSE（点选 + 确认）
    │   └─ 首次点击某球 → firstClickOnset（DateTime.now()）
    │   └─ 每次 toggle 选中可记录 clicks[]（可选）
    │   └─ 按「完成」→ confirmOnset
    │   └─ 计算 accuracy、rt（confirmOnset - motionOffset）
    │
    ├─ Phase E: ITI（空屏或 +）
    │   └─ itiDurationMs（默认 1500 ms）→ trialEnd
    │
    └─ 下一试次
```

**试次顺序（默认）**：练习 5 试（load=2）→ 正式 block：load 2×10 → 3×10 → 4×10 → 5×10（顺序可 counterbalance，写入 `meta.blockOrder`）。

---

## 5. Trial 级时间戳（打标）——完整清单

本节是 **离线 EEG 分析** 唯一能依赖的 trial 事件锚点。下列字段 **均须写入 JSON**（导出时做帧补偿，见 §6）。

### 5.1 必存字段（每个试次）

| JSON 字段 | 认知 / 阶段 | 采集方式 | 为何需要（供分析端选 epoch，非本 App 计算） |
|-----------|-------------|----------|---------------------------------------------|
| `cueOnset` | 目标标记/编码开始 | `addPostFrameCallback` 后首次高亮帧 | 编码期 onset；文献 MOT 分阶段 ERP/频谱常锁此点 |
| `cueOffset` | 标记结束、运动即将开始 | Timer 或 `motionOnset` 前最后一帧 | 编码窗结束边界 |
| `motionOnset` | 全体球开始运动 | `addPostFrameCallback` | **追踪期主锚点**；8 s 运动窗起点 |
| `motionOffset` | 全体球停止 | `addPostFrameCallback` | 追踪结束 / 反应期开始 |
| `firstClickOnset` | 首次点选球 | `DateTime.now()` on first tap | 反应起始、决策不确定性 |
| `confirmOnset` | 按「完成」确认 | `DateTime.now()` | 反应结束；与 `motionOffset` 算 RT |
| `trialEnd` | 试次结束（ITI 开始前） | Timer / 状态切换 | ITI 基线、试次边界 |

### 5.2 建议存字段（便于分析，不增加范式层 event.edf）

| JSON 字段 | 说明 |
|-----------|------|
| `fixationOnset` | 注视点出现（试次起点） |
| `fixationOffset` | 注视点消失、cue 即将出现 |
| `clicks` | `[{ "time": epochMs, "ballId": int, "selected": bool }]` 每次点选 |
| `selectedBallIds` | 最终提交的目标 id 列表 |
| `targetBallIds` | 本试次真实目标 id（分析可盲化导出） |
| `correctCount` | 正确点选目标数 |
| `accuracy` | `correctCount / targetLoad` |
| `rt` | `confirmOnset - motionOffset`（ms，导出时可补偿） |
| `targetLoad` | 2 / 3 / 4 / 5 |
| `trialSeed` | 本试次运动轨迹随机种子 |
| `isPractice` | 是否练习试次 |
| `trajectory[]` | 运动期间每 50 ms 一帧；每帧含 epoch、距 motion onset 时间及所有球的位置/速度 |
| `playArea` | 运动区域像素边界与坐标系说明 |
| `physicsVersion` | 碰撞/边界物理实现版本；用于识别跨版本差异 |

轨迹中的 `xNorm/yNorm` 以 play area 左上角为原点并归一化到 0–1；`vxNormPerSec/vyNormPerSec` 为每秒相对 play area 尺寸。离线复核优先使用实际 `trajectory`，不再假定 `trialSeed` 能跨 Flutter、设备尺寸或物理版本单独复现完全相同的路径。

### 5.3 会话 / 设备 meta（`trials_data.meta` 或报告顶层）

| 字段 | 说明 |
|------|------|
| `sessionId` | 会话 epoch ms |
| `paradigmName` | `MOT` |
| `paradigmVersion` | `2.0`（schema 2） |
| `stimulusLayout` | `fullField`（全视野） |
| `totalBalls` | 8 |
| `cueDurationMs` / `trackingDurationMs` | 与配置一致 |
| `ballSpeedDegPerSec` | 实际使用值 |
| `displayRefreshRateHz` | 帧补偿用 |
| `frameCompensationMs` | 写入 JSON 的补偿毫秒 |
| `screenWidthPx` / `screenHeightPx` / `devicePixelRatio` | 视角→像素换算审计 |
| `eegChannelCount` | 5（记录用；通道名由 SDK/CSV 表头为准） |

### 5.4 与 `event.edf` 的关系

不向范式层 `eventAdd` 写 trial 码；分析用下文 phase 字段对齐 CSV `timestamp_ms`。通用说明见 [EEG_TRIAL_ALIGNMENT_README.md](EEG_TRIAL_ALIGNMENT_README.md)。

---

## 6. 时间戳采集与帧补偿

通用规则（`postFrameCallback`、±compMs、为何不用 `event.edf`）见 [EEG_TRIAL_ALIGNMENT_README.md](EEG_TRIAL_ALIGNMENT_README.md)。MOT 实现要点：

**须补偿的字段**：`cueOnset`, `cueOffset`, `motionOnset`, `motionOffset`, `fixationOnset`, `fixationOffset`, `rt`（若基于 phase 起算）。  
**通常不补偿**：`firstClickOnset`, `confirmOnset`（已是用户动作时刻；若分析要相对 `motionOffset` 的 RT，用导出后统一公式）。

---

## 7. 数据模型（规划）

### 7.1 内存：`MOTTrialResult`（原始，未补偿）

```dart
class MOTTrialResult {
  final int trialIndex;
  final int targetLoad;
  final bool isPractice;
  final List<int> targetBallIds;
  final List<int> selectedBallIds;
  final int correctCount;
  final DateTime? fixationOnset;
  final DateTime cueOnset;
  final DateTime cueOffset;
  final DateTime motionOnset;
  final DateTime motionOffset;
  final DateTime? firstClickOnset;
  final DateTime? confirmOnset;
  final DateTime trialEnd;
  final int? rtMs;              // 原始：confirm - motionOffset
  final int trialSeed;
}
```

### 7.2 导出：`MOTTrialData`（JSON trial 元素，已补偿 onset）

```json
{
  "trialIndex": 1,
  "targetLoad": 4,
  "isPractice": false,
  "targetBallIds": [0, 2, 5, 7],
  "selectedBallIds": [0, 2, 5, 6],
  "correctCount": 3,
  "accuracy": 0.75,
  "fixationOnset": 1730000000000,
  "cueOnset": 1730000000800,
  "cueOffset": 1730000002800,
  "motionOnset": 1730000002800,
  "motionOffset": 1730000010800,
  "firstClickOnset": 1730000010950,
  "confirmOnset": 1730000011200,
  "trialEnd": 1730000012700,
  "rt": 400,
  "trialSeed": 842911,
  "clicks": [
    { "time": 1730000010950, "ballId": 0, "selected": true }
  ],
  "trajectorySampleIntervalMs": 50,
  "physicsVersion": "mot_elastic_2d_v1",
  "playArea": {"coordinateSystem": "play_area_normalized"},
  "trajectory": [
    {"epochMs": 1730000002800, "timeFromMotionOnsetMs": 0,
     "balls": [{"ballId": 0, "xNorm": 0.25, "yNorm": 0.61,
                 "vxNormPerSec": 0.12, "vyNormPerSec": -0.08}]}
  ]
}
```

### 7.3 报告：`MOTReportData`

| 字段 | 说明 |
|------|------|
| `recordId` / `sessionId` / `guineaPigId` | 与 SST 同义 |
| `startTime` / `endTime` | 整场游戏 |
| `totalTrials` | 45（含练习）或 40（仅正式，需在 meta 标明） |
| `trials` | `MOTTrialData[]` |
| `summaryByLoad` | 每负荷 `accuracyMean`, `rtMean` 等（行为报告用） |

---

## 8. 保存与上传

与 `SSTBehaviorController` 三件套一致：

```
_finishGame()
    ├─ recordingPath = currentRecord?.storagePath   // stop 前捕获
    ├─ safeStopRecord()
    ├─ build MOTReportData
    ├─ saveToLocal        → Documents/mot_behavioral_records/<id>.json
    ├─ saveToRecordingFolder → <recordingPath>/MOT_<姓名>.json
    └─ uploadToCloud      → t_behavioral_records
           paradigmName: 'MOT'
           paradigmVersion: '2.0'
           trialsData: { trials: [...], meta: { ... } }
```

**云端 `trialsData.meta` 建议包含**：§5.3 全部字段 + `frameCompensationMs`。

---

## 9. 行为学因变量（App 内可算，供报告）

| 指标 | 定义 |
|------|------|
| 追踪准确率 | `correctCount / targetLoad`，按负荷汇总 |
| 负荷曲线 | load 2→5 准确率 |
| RT | `confirmOnset - motionOffset` |
| 容量相关 | d′ 等（可选，Controller 扩展） |

EEG 相关指标 **不在 App 内计算**。

---

## 10. 实现检查清单

- [ ] Tutorial 开始前 `safeStartRecord()`，整段测评一次 `safeStopRecord()`  
- [ ] 每个 Phase 切换至少一个 **`addPostFrameCallback` onset**（§5.1 全覆盖）  
- [ ] 导出 JSON 含 **帧补偿** 与 `frameCompensationMs`  
- [ ] `mot_params` 持久化 + `fromSetting` 分支  
- [ ] 练习/正式分标记；正式试次无逐试反馈  
- [ ] 路由 + `main.dart` taskItems  
- [ ] 录制目录写入 `MOT_<姓名>.json`  

复制范式总览：`PARADIGM_COPY_CHECKLIST.md`。

---

## 11. 参考文献（任务与 epoch 锚点依据，非分析流程）

| 文献 | 与本规范关系 |
|------|----------------|
| Pylyshyn & Storm (1988); Cavanagh & Alvarez (2005) | 8 球 MOT、容量与参数 |
| Alvarez & Franconeri (2007) | 速度–容量权衡；固定速度、变目标数 |
| 3D-MOT EEG 分阶段（如 arXiv:2207.14470） | 识别→追踪→反应；**阶段 onset 需分别打标** |
| Boundary-free MOT + 8 s 运动 EEG（Brain Sci. 2025, [PMC12293150](https://pmc.ncbi.nlm.nih.gov/articles/PMC12293150/)） | 全视野、8 s 追踪窗；支持 `motionOnset` 长窗对齐 |
| Drew & Vogel (2008) | 经典 MOT+EEG（后部 CDA/N2pc）；**本设备为前额 5 导，分析目标不同，但 phase 划分仍可借鉴** |

---

## 12. 相关文档

| 文档 | 内容 |
|------|------|
| [EEG_TRIAL_ALIGNMENT_README.md](EEG_TRIAL_ALIGNMENT_README.md) | JSON + CSV 对齐 |
| [DATA_STORAGE_README.md](DATA_STORAGE_README.md) | 路径、云端表 |
| [SST_TRIAL_README.md](SST_TRIAL_README.md) | 帧补偿与打标范例 |
| [PARADIGM_COPY_CHECKLIST.md](PARADIGM_COPY_CHECKLIST.md) | 新范式复制步骤 |


---

## 综合报告（行为 + 脑电）

> **更新**：2026-08-16 · 总览见 [PARADIGM_REPORT_README.md](PARADIGM_REPORT_README.md)

- 任务正常结束后进入对应 `*CombinedReportView`（Go/No-Go 为独立 `gonogo_rpt.dart`）。
- 共享壳：雷达 5 维、口语化智能解读、结局条、**可切换行为图表2**、前额 EEG。
- 参数/图表设计依据：[范式报告参数设计表.md](范式报告参数设计表.md)；原始调研备份：[参考资料.md](参考资料.md)。

- 本范式报告构建：`lib/Pages/mot_combined_rpt.dart`（`MotCombinedReportView`）
- 行为图表2类型：LineSeries 负荷 F1
