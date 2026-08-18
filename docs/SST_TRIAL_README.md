# SST 范式 Trial-by-Trial 技术文档

> **面向 Agent 的阅读指引**：本文档描述停止信号任务（Stop Signal Task）的单试次数据格式、时间戳采集、数据保存/上传流程。  
> **Trial 级 EEG 对齐通用规则**（JSON + CSV、不用 `event.edf`、帧补偿）见 [EEG_TRIAL_ALIGNMENT_README.md](EEG_TRIAL_ALIGNMENT_README.md)。

---

## 1. 核心文件索引

| 文件 | 职责 |
|---|---|
| `lib/Pages/sst_game.dart` | 游戏引擎、UI、时间戳采集、试次状态机 |
| `lib/Controller/sst_behavior_controller.dart` | 数据模型、指标计算、本地存储、云端上传 |
| `lib/Controller/sst_staircase_controller.dart` | SSD 阶梯法/随机法控制 |
| `lib/Common/Utils/record_manager.dart` | EEG 录制启停（`EPStudioSdkFlutter`封装） |

---

## 2. 试次类型与结果枚举

```dart
enum SSTTrialType { go, stop }

enum SSTOutcome {
  goCorrect,     // Go 试次正确反应（方向正确）
  goOmission,    // Go 试次漏报（未反应）
  wrongResponse, // Go 试次错向反应
  stopSuccess,   // Stop 试次成功抑制
  stopFailure,   // Stop 试次失败（有反应）
}

enum SSTUserChoice { left, right }
```

---

## 3. 单试次时间轴

```
[试次开始]
    │
    ├─ fixation（十字显示）：随机 500–800ms
    │   └─ 此阶段拒绝接收用户点击（_currentArrow == null 时 _handleTap 返回）
    │
    ├─ setState() 触发箭头渲染
    │   └─ addPostFrameCallback → _stimulusOnsetTime = DateTime.now()   ← 刺激onset时间戳
    │
    ├─ [Stop 试次] Timer(SSD ms) 触发 _showStopSignal()
    │   └─ setState() 触发箭头变红
    │       └─ addPostFrameCallback → _stopSignalOnsetTime = DateTime.now()  ← 停止信号onset
    │
    ├─ [用户点击] _handleTap() → _responseTime = DateTime.now()          ← 反应时间戳
    │   └─ 注意：点击后定时器不取消，试次必须走完 totalDisplayTime
    │
    ├─ _stimulusTimer 到期（totalDisplayTime）→ _endTrial()
    │   ├─ Go 试次：totalDisplayTime = 800ms
    │   └─ Stop 试次：totalDisplayTime = max(800, SSD + 300) ms
    │
    ├─ ITI 黑屏 200ms（固定）
    │
    └─ 调度下一试次 _scheduleNextTrial()
```

**rawRT 计算**（在内存中，未补偿）：
```
rawRT = _responseTime - _stimulusOnsetTime  （单位：ms）
```

---

## 4. 时间戳采集机制与误差补偿

### 4.1 采集方式（已实现）

所有刺激时间戳均在 **`addPostFrameCallback`** 回调中采集 `DateTime.now()`：

```dart
// 刺激 onset
setState(() {});
WidgetsBinding.instance.addPostFrameCallback((_) {
  if (mounted) _stimulusOnsetTime = DateTime.now();
});

// 停止信号 onset
setState(() {});
WidgetsBinding.instance.addPostFrameCallback((_) {
  if (mounted) _stopSignalOnsetTime = DateTime.now();
});
```

**原因**：`addPostFrameCallback` 在 vsync 驱动的帧 build→layout→paint 全部完成后同步触发（同一 UI 线程，无抢占），消除了 `setState()` 调用时刻在帧周期内的随机等待（0–16ms），以及 Timer 回调抖动对"落帧位置"的影响。

| 误差源 | 改造前 | 改造后 |
|---|---|---|
| setState→vsync 随机等待 | 0–16ms 随机 | **消除** |
| Timer 回调抖动（±1–5ms）对落帧影响 | 影响采集帧 | **消除**（记录真实渲染帧）|
| build/paint 耗时变化 | N/A | **~1ms 残余抖动** |
| 渲染管线到像素点亮 | ~1帧系统性偏移 | **依然存在，写JSON时补偿** |

**用户反应时间戳** `_responseTime` 使用 `DateTime.now()`（在 `onTap` 回调中），与其他同步信号保持同一时钟域（`DateTime.now()` = 系统壁钟），不存在跨时钟漂移。

### 4.2 渲染管线补偿（写 JSON 时）

`addPostFrameCallback` 记录的时间戳比像素实际点亮早约 1 帧（GPU rasterize + display scan）。  
补偿在 `_calculateReportData()` 中、写入 `SSTTrialData` 时一次性应用，**内存中原始数据不修改**：

```dart
final int compMs = _frameCompensationMs.round();  // 单帧时长，单位 ms

startTime:   r.stimulusOnset.millisecondsSinceEpoch + compMs,
triggerTime: (r.stopSignalOnset ?? r.stimulusOnset).millisecondsSinceEpoch + compMs,
rt:          (r.reactionTimeMs! - compMs).clamp(1, 99999),  // RT 同步减去 1 帧
```

**RT 必须同步减去 compMs**：否则 `startTime + rt ≠ responseTime`，前后不自洽。

### 4.3 屏幕刷新率检测

在 `_SSTGameEngineState.initState()` 中调用 `_detectRefreshRate()`：

```dart
void _detectRefreshRate() {
  final displays = WidgetsBinding.instance.platformDispatcher.displays;
  if (displays.isNotEmpty) {
    final hz = displays.first.refreshRate;  // 60.0 / 90.0 / 120.0
    if (hz > 0) _frameCompensationMs = 1000.0 / hz;
  }
  // 失败时保持默认 16.67ms（60Hz）
}
```

`_frameCompensationMs` 字段默认 `16.67`，自动适配高刷屏（120Hz → 8.33ms）。

---

## 5. 内存数据结构：SSTTrialResult

`sst_game.dart` 中的内存模型，保存每个试次的**原始未补偿数据**：

```dart
class SSTTrialResult {
  final int trialNumber;          // 试次序号（从1开始）
  final int blockNumber;          // Block序号（从1开始）
  final SSTTrialType trialType;   // go | stop
  final int ssd;                  // 本试次实际使用的 SSD (ms)
  final bool userResponded;       // 是否有反应
  final int? reactionTimeMs;      // rawRT = _responseTime - _stimulusOnsetTime (ms)，未补偿
  final SSTOutcome outcome;       // 试次结果枚举
  final DateTime stimulusOnset;   // 刺激onset（postFrameCallback采集，未补偿）
  final DateTime? stopSignalOnset;// 停止信号onset（postFrameCallback采集，未补偿）
  final DateTime? responseTime;   // 用户点击时刻（DateTime.now()，与壁钟同域）
  final SSTUserChoice? userChoice;// left | right
}
```

---

## 6. JSON 数据结构：SSTTrialData

写入本地 JSON / 上传云端时使用，包含**已补偿**的时间戳和 RT：

```dart
class SSTTrialData {
  final int trialIndex;    // 试次序号（从1开始）
  final int blockIndex;    // Block序号（从1开始）
  final String condition;  // 'Go' | 'Stop'
  final int ssd;           // 本试次 SSD (ms)（标称值，Timer调度，±2–5ms精度）
  final int startTime;     // 刺激出现时间戳 epochMs（已+compMs补偿）
  final int triggerTime;   // Stop信号onset epochMs（已+compMs）；Go试次同startTime
  final int? rt;           // 反应时 ms（已-compMs补偿），null表示未反应
  final String? userChoice;// 'left' | 'right' | null
  final bool isCorrect;    // 综合正确性
  final String outcome;    // 'goCorrect'|'goOmission'|'wrongResponse'|'stopSuccess'|'stopFailure'
}
```

**时间对齐说明**：
- `startTime` / `triggerTime` 对应像素点亮的壁钟时间（epochMs），可与 EEG 等同步信号的 `DateTime.now()` epochMs 直接做差值对齐
- `startTime + rt` ≈ 用户点击的壁钟时间（误差 < 2ms）

---

## 7. 数据保存与上传流程

```
_finishGame()
    │
    ├─ 1. 捕获 recordingFolderPath（safeStopRecord 前，stop 后路径清空）
    ├─ 2. safeStopRecord()           ── SDK 自动上传 EEG 数据
    ├─ 3. Future.delayed(1s)         ── 等待 EEG 数据上传
    ├─ 4. _calculateReportData()     ── 生成含补偿的 SSTReportData（含所有 SSTTrialData）
    │
    ├─ 5. saveToLocal(reportData)    ── 写入 Documents/sst_behavioral_records/<epochMs>.json
    ├─ 6. saveToRecordingFolder()    ── 写入 EEG 录制目录/SST_<姓名>.json（与 info.txt 同目录）
    ├─ 7. uploadToCloud(localId)     ── 插入 Supabase t_behavioral_records 表
    │       字段：subjectId, sessionId, paradigmName='SST', paradigmVersion='1.1', trialsData
    │       失败则保留本地 sync_status=0，待 syncPendingData() 重试
    │
    └─ 8. 跳转 SSTReportView
```

**本地 JSON 完整结构**（`sst_behavioral_records/<id>.json`）：
```json
{
  "id": "epochMs字符串",
  "record_id": "...",
  "guinea_pig_id": "被试ID",
  "session_id": "游戏开始epochMs",
  "start_time": 1234567890000,
  "end_time": 1234567890000,
  "total_trials": 200,
  "total_blocks": 2,
  "initial_ssd": 250,
  "trial_data": [ /* SSTTrialData[] */ ],
  "summary_data": {
    "goAccuracy": 0.95,
    "stopSuccessRate": 0.50,
    "meanGoRt": 420.0,
    "goRtSd": 60.0,
    "ssdFinal": 300.0,
    "ssrtEstimated": 180.0,
    "hasOutlierRt": false,
    "isDriftWarning": false
  },
  "sync_status": 0,
  "create_time": 1234567890000,
  "cloud_table": "t_behavioral_records"
}
```

---

## 8. Trial 级 EEG 对齐（打标）——行为学 JSON + CSV

### 8.1 本项目的定义（已实现）

在本 App 中，**Trial 级「打标」= 行为学 JSON 中的绝对时间戳**，与 EEG CSV 的 `timestamp_ms` 后处理对齐；**不是**在范式代码里调用 SDK 实时事件接口。

SST 每个试次写入 `trial_data[]` 的字段即对齐用的 ground truth：

| JSON 字段 | 认知事件 | 采集位置 |
|---|---|---|
| `startTime` | Go/Stop 箭头刺激 onset（像素点亮，已帧补偿）| `addPostFrameCallback` → `_stimulusOnsetTime` |
| `triggerTime` | Stop 信号变红 onset；Go 试次 = `startTime` | `addPostFrameCallback` → `_stopSignalOnsetTime` |
| `rt` | 相对刺激的 RT（已帧补偿，与 `startTime` 自洽）| `_responseTime - _stimulusOnsetTime`，导出时 `-compMs` |

ERP / epoch 提取：用 `startTime` 或 `triggerTime` 在 `*_eeg_EP_*-ch*.csv` 中找最近 `timestamp_ms`（流程见 [EEG_TRIAL_ALIGNMENT_README.md](EEG_TRIAL_ALIGNMENT_README.md)；存储路径见 [DATA_STORAGE_README.md](DATA_STORAGE_README.md) §12）。

录制边界：`RecordManager.safeStartRecord()` / `safeStopRecord()` 仅控制 **会话级** EEG 文件落盘与上传，不替代上述 trial 时间戳。

### 8.2 通用对齐与 `event.edf`

**为何不采用 SDK `event.edf` / `eventAdd`、帧补偿边界、残余误差说明** → 见 [EEG_TRIAL_ALIGNMENT_README.md](EEG_TRIAL_ALIGNMENT_README.md)（全文以此为准，本文不再重复）。

### 8.3 SST 特有实现要点

| 要点 | 说明 |
|------|------|
| Stop onset | **记录真实** `_stopSignalOnsetTime`，不用 Timer 标称 SSD 作为 `triggerTime` |
| 导出字段 | `startTime` / `triggerTime` 已 +compMs；`rt` 已 −compMs |
| 未写入 JSON | fixation onset（锁时用 `startTime` / `triggerTime` 即可） |

---

## 9. 汇总指标计算逻辑

在 `SSTBehaviorController.calculateMetrics()` 中计算，基于补偿后的 `SSTTrialData[]`：

| 指标 | 计算方法 |
|---|---|
| `goAccuracy` | Go 正确数 / Go 总数 |
| `stopSuccessRate` | Stop 成功数 / Stop 总数（目标 ~50%）|
| `meanGoRt` | Go 试次中有反应的 RT 均值 |
| `goRtSd` | Go RT 标准差 |
| `ssrtEstimated` | `meanGoRt - meanSuccessfulSsd`（成功抑制试次的平均 SSD）|
| `ssdFinal` | 最后一个 Stop 试次的 SSD |
| `hasOutlierRt` | 存在 RT > meanGoRt + 2×SD |
| `isDriftWarning` | Block2 的 meanGoRt > Block1 的 1.15 倍 |

---

## 10. 关键常量（SSTConstants）

```dart
TOTAL_TRIALS = 200          // 默认总试次
TOTAL_BLOCKS = 2            // 默认Block数
INITIAL_SSD_MS = 250        // 默认初始SSD
SSD_STEP_MS = 50            // 阶梯步长
SSD_MIN_MS = 50             // SSD下限
SSD_MAX_MS = 700            // SSD上限
GO_TRIAL_RATIO = 0.75       // Go试次比例（可配置）
BASE_DISPLAY_TIME_MS = 800  // 刺激基准显示时长
STOP_SIGNAL_FORCED_DISPLAY_MS = 300  // Stop信号最短显示时长
// ITI：固定 200ms（在 _endTrial 中硬编码）
// Fixation：随机 500–800ms（在 _startTrial 中随机生成）
```

---

## 11. 时间精度总结

通用对齐精度与补偿原则见 [EEG_TRIAL_ALIGNMENT_README.md](EEG_TRIAL_ALIGNMENT_README.md)。

| 时间量 | 说明（SST 特有） |
|---|---|
| `startTime` / `triggerTime`（JSON）| postFrameCallback + `compMs` |
| rawRT / `rt` | 导出时 `rt = rawRT - compMs`；`startTime + rt` ≈ 点击壁钟时刻 |
| SSD 标称值 | 仅调度 Stop Timer；`triggerTime` 记真实 onset |


---

## 综合报告（行为 + 脑电）

> **更新**：2026-08-16 · 总览见 [PARADIGM_REPORT_README.md](PARADIGM_REPORT_README.md)

- 任务正常结束后进入对应 `*CombinedReportView`（Go/No-Go 为独立 `gonogo_rpt.dart`）。
- 共享壳：雷达 5 维、口语化智能解读、结局条、**可切换行为图表2**、前额 EEG。
- 参数/图表设计依据：[范式报告参数设计表.md](范式报告参数设计表.md)；原始调研备份：[参考资料.md](参考资料.md)。

- 本范式报告构建：`lib/Pages/sst_combined_rpt.dart`（`SstCombinedReportView`）
- 行为图表2类型：rtTrend
