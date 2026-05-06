# 数据存储架构说明（面向 Agent / 研究者）

> 本文档基于源码逐行读取生成，精确描述 App 在真实蓝牙模式和虚拟调试模式下：
> - 本地保存了哪些数据、保存在哪里、格式是什么
> - 云端上传了哪些数据、上传到哪张表、格式是什么
> - 两种模式的差异

---

## 目录

1. [两种蓝牙模式的区别](#1-两种蓝牙模式的区别)
2. [本地存储体系总览](#2-本地存储体系总览)
3. [EEG 原始数据（SDK 录制目录）](#3-eeg-原始数据sdk-录制目录)
4. [EEG 并行 CSV 文件](#4-eeg-并行-csv-文件)
5. [行为学数据——应用文档目录](#5-行为学数据应用文档目录)
6. [行为学数据——录制目录副本](#6-行为学数据录制目录副本)
7. [云端上传：Supabase 表结构](#7-云端上传supabase-表结构)
8. [任务参数本地持久化（SharedPreferences）](#8-任务参数本地持久化sharedpreferences)
9. [各范式数据字段精确格式](#9-各范式数据字段精确格式)
10. [数据流时序图](#10-数据流时序图)
11. [EEG CSV 时间戳的本质与后处理重建方法](#11-eeg-csv-时间戳的本质与后处理重建方法)
12. [云端数据下载指南（面向外部工具）](#12-云端数据下载指南面向外部工具)

---

## 1. 两种蓝牙模式的区别

| 维度 | 真实蓝牙模式 | 虚拟调试模式（Mock Mode）|
|---|---|---|
| 开启方式 | Task Settings → 关闭 Mock Mode | Task Settings → 开启 Mock Mode |
| 设备 MAC | 真实硬件地址 | `00:11:22:33:44:55` |
| 设备名 | 真实固件名 | `Mock_EEG_Band` |
| 信号来源 | 蓝牙硬件 BLE | App 内部生成：正弦波（10–16 Hz，各通道频率不同）+ 随机噪声 |
| 采样率 | 硬件决定（典型 250 Hz）| 250 Hz（Timer 每 40ms 发 10 个点） |
| 通道数 | 硬件决定（实际 5 通道）| 5 通道（与真实硬件保持一致）|
| EDF 文件 | 真实脑电 EDF | Mock 正弦波 EDF |
| CSV 文件 | 真实脑电 CSV | Mock 正弦波 CSV |
| 云端标签 | 无额外标签 | 云端记录自动附加 `[Mock_Debug]` 标签（写入 `remark` 字段） |
| 行为学数据 | 完全相同格式 | 完全相同格式（无差异） |

---

## 2. 本地存储体系总览

一次范式测评会产生以下本地数据（以 SST + 踝膝恐惧为例）：

```
[Android/iOS 应用文档目录]/
├── sst_behavioral_records/          ← SST 行为学 JSON
│   └── 1714992000000.json
│
└── fear_image_records/              ← 恐惧图片行为学 JSON
    └── 1714992100000.json

[SDK 管理的录制目录]/                 ← GlobalStates.instance.currentRecord?.storagePath
├── info.txt                         ← SDK 自动生成的录制元信息
├── <deviceMAC>.edf                  ← EEG 原始数据（EDF格式）
├── EP/
│   ├── 00_11_22_33_44_55-0.csv      ← EEG 通道0 CSV（并行录制）
│   ├── 00_11_22_33_44_55-1.csv      ← EEG 通道1 CSV
│   ├── 00_11_22_33_44_55-2.csv      ← EEG 通道2 CSV
│   ├── 00_11_22_33_44_55-3.csv      ← EEG 通道3 CSV
│   └── 00_11_22_33_44_55-4.csv      ← EEG 通道4 CSV
├── SST_<被试姓名>.json               ← SST 行为学 JSON 副本（与 EEG 同目录）
└── FearImage_ankle_<被试姓名>.json   ← 恐惧图片行为学 JSON 副本
```

---

## 3. EEG 原始数据（SDK 录制目录）

由 `EPStudioSdkFlutter.instance.startRecord()` / `stopRecord()` 控制，录制目录路径来自：

```dart
GlobalStates.instance.currentRecord?.storagePath
```

- **文件格式**：EDF（European Data Format）
- **文件内容**：SDK 内部处理，前端不可直接干预
- **上传时机**：`stopRecord()` 结束后 SDK 自动扫描目录并上传到云端

---

## 4. EEG 并行 CSV 文件

由 `CsvEegRecorder`（`lib/Common/Utils/csv_eeg_recorder.dart`）并行录制，写在录制目录的 `EP/` 子目录下。

### 文件命名规则
```
<deviceId 中 ":" 替换为 "_">-<channelId>.csv
```

示例：
- 真实设备：`A1_B2_C3_D4_E5_F6-0.csv`
- Mock 设备：`00_11_22_33_44_55-0.csv`

### CSV 格式（每行 3 列，无表头）

```
timestamp_ms , sample_index_in_packet , value_μV
```

示例内容：
```csv
1714992001234,0,98.45
1714992001234,1,102.31
1714992001234,2,95.78
1714992001234,3,88.12
...
1714992001274,0,101.56
```

| 列 | 类型 | 说明 |
|---|---|---|
| `timestamp_ms` | long（Unix ms） | 该数据包的绝对时间戳，包内所有点共用同一时间戳 |
| `sample_index_in_packet` | int (0~9) | 包内采样点序号（每包 10 个点，250Hz → 每包 40ms）|
| `value_μV` | float（2位小数）| 采样值，单位微伏（μV） |

### 上传机制
- SDK 的上传正则 `.*[.](edf|csv)$` 匹配 `.csv`，因此 CSV 文件随 EDF 文件一同上传到云端
- **写盘顺序**：`CsvEegRecorder.stop()` 先于 `EPStudioSdkFlutter.stopRecord()` 调用，确保 CSV 落盘后 SDK 才扫描目录

---

## 5. 行为学数据——应用文档目录

每个范式各自维护一个本地目录，用于存储行为学 JSON 和云端同步状态。

### 5.1 SST 行为学 JSON

**目录**：`Documents/sst_behavioral_records/<epochMs>.json`

**完整格式**：

```json
{
  "id": "1714992000000",
  "record_id": "1714992001234",
  "guinea_pig_id": "uuid-被试ID",
  "session_id": "1714991900000",
  "start_time": 1714991900123,
  "end_time": 1714992100456,
  "total_trials": 200,
  "total_blocks": 2,
  "initial_ssd": 250,
  "trial_data": [
    {
      "trialIndex": 1,
      "blockIndex": 1,
      "condition": "Go",
      "ssd": 250,
      "startTime": 1714991900500,
      "triggerTime": 1714991900500,
      "rt": 380,
      "userChoice": "left",
      "isCorrect": true,
      "outcome": "goCorrect"
    },
    {
      "trialIndex": 2,
      "blockIndex": 1,
      "condition": "Stop",
      "ssd": 300,
      "startTime": 1714991902100,
      "triggerTime": 1714991902400,
      "rt": null,
      "userChoice": null,
      "isCorrect": true,
      "outcome": "stopSuccess"
    }
  ],
  "summary_data": {
    "goAccuracy": 0.95,
    "stopSuccessRate": 0.50,
    "meanGoRt": 420.5,
    "goRtSd": 58.3,
    "ssdFinal": 300.0,
    "ssrtEstimated": 178.2,
    "hasOutlierRt": false,
    "isDriftWarning": false
  },
  "sync_status": 0,
  "create_time": 1714992000000,
  "update_time": 1714992000000,
  "cloud_table": "t_behavioral_records"
}
```

**字段说明**：

| 字段 | 类型 | 说明 |
|---|---|---|
| `id` | string | 本地记录ID，即 `epochMs` |
| `record_id` | string | 游戏结束时的 epochMs（与 EEG 录制关联用）|
| `guinea_pig_id` | string? | 被试者 UUID，未选择被试时跳过保存 |
| `session_id` | string | 游戏开始时间 epochMs |
| `start_time` | long | 所有试次中最早 `startTime` 的 epochMs |
| `end_time` | long | 最后一个试次 `triggerTime + rt` 的 epochMs |
| `total_trials` | int | 实际完成试次数 |
| `total_blocks` | int | 配置的 Block 总数 |
| `initial_ssd` | int | 初始 SSD（ms）|
| `trial_data` | array | 见下方单试次字段 |
| `summary_data` | object | 见下方汇总指标 |
| `sync_status` | int | `0`=未同步, `1`=已同步云端 |

**单试次字段（`trial_data[]`）**：

| 字段 | 类型 | 说明 |
|---|---|---|
| `trialIndex` | int | 从 1 开始 |
| `blockIndex` | int | Block 序号，从 1 开始 |
| `condition` | string | `"Go"` \| `"Stop"` |
| `ssd` | int | 本次 Stop Signal Delay（ms），Go 试次也记录当前 SSD |
| `startTime` | long | 刺激出现 epochMs（已 +frameCompensationMs）|
| `triggerTime` | long | Stop 信号出现 epochMs（已补偿）；Go 试次 = startTime |
| `rt` | int? | 反应时（ms），已减去 frameCompensationMs；未反应为 null |
| `userChoice` | string? | `"left"` \| `"right"` \| `null` |
| `isCorrect` | bool | goCorrect 或 stopSuccess 时为 true |
| `outcome` | string | `goCorrect` \| `goOmission` \| `wrongResponse` \| `stopSuccess` \| `stopFailure` |

**汇总指标（`summary_data`）**：

| 字段 | 类型 | 说明 |
|---|---|---|
| `goAccuracy` | double | Go 正确数 / Go 总数 |
| `stopSuccessRate` | double | Stop 成功数 / Stop 总数（目标 ~0.50）|
| `meanGoRt` | double | Go 试次有效 RT 均值（ms）|
| `goRtSd` | double | Go RT 标准差（ms）|
| `ssdFinal` | double | 最后一个 Stop 试次的 SSD（ms）|
| `ssrtEstimated` | double | `meanGoRt - meanSuccessfulSSD`（ms）|
| `hasOutlierRt` | bool | 存在 RT > meanGoRt + 2×SD |
| `isDriftWarning` | bool | Block2 meanGoRt > Block1 × 1.15 |

---

### 5.2 恐惧图片行为学 JSON

**目录**：`Documents/fear_image_records/<epochMs>.json`

**完整格式**：

```json
{
  "id": "1714993000000",
  "record_id": "1714993001000",
  "guinea_pig_id": "uuid-被试ID",
  "session_id": "1714992950000",
  "joint_mode": "ankle",
  "start_time": 1714992950000,
  "end_time": 1714993150000,
  "total_trials": 60,
  "count_joint_fear": 20,
  "count_general_fear": 20,
  "count_neutral": 20,
  "stimulus_duration_ms": 2000,
  "inter_stimulus_ms": 500,
  "trial_data": [
    {
      "trialIndex": 1,
      "jointMode": "ankle",
      "category": "jointFear",
      "imagePath": "assets/images/踝膝恐惧/ankle sprain/0.png",
      "stimulusDurationMs": 2000,
      "interStimulusMs": 500,
      "fixationOnset": 1714992950517,
      "stimulusOnset": 1714992951034
    },
    {
      "trialIndex": 21,
      "jointMode": "ankle",
      "category": "generalFear",
      "imagePath": "assets/images/踝膝恐惧/一般恐惧/Sn001.bmp",
      "stimulusDurationMs": 2000,
      "interStimulusMs": 500,
      "fixationOnset": 1714993000517,
      "stimulusOnset": 1714993001034
    }
  ],
  "sync_status": 0,
  "create_time": 1714993000000,
  "update_time": 1714993000000,
  "cloud_table": "t_behavioral_records"
}
```

**单试次字段（`trial_data[]`）**：

| 字段 | 类型 | 说明 |
|---|---|---|
| `trialIndex` | int | 从 1 开始（序列内顺序）|
| `jointMode` | string | `"ankle"` \| `"knee"` |
| `category` | string | `"jointFear"` \| `"generalFear"` \| `"neutral"` |
| `imagePath` | string | Asset 路径，如 `assets/images/踝膝恐惧/ankle sprain/0.png` |
| `stimulusDurationMs` | int | 图片显示时长配置值（ms）|
| `interStimulusMs` | int | 注视点时长配置值（ms）|
| `fixationOnset` | long | 注视点出现 epochMs（已 +frameCompensationMs）|
| `stimulusOnset` | long | 图片出现 epochMs（已 +frameCompensationMs）|

---

## 6. 行为学数据——录制目录副本

任务结束时，行为学 JSON 还会**额外写一份**到 EEG 录制目录（与 info.txt 同目录），用于 EEG-行为学对齐分析。

### SST 副本

**文件名**：`<storagePath>/SST_<被试姓名>.json`

```json
{
  "paradigm": "SST",
  "version": "1.1",
  "subject": "张三",
  "summary": {
    "goAccuracy": 0.95,
    "stopSuccessRate": 0.50,
    "meanGoRt": 420.5,
    "goRtSd": 58.3,
    "ssdFinal": 300.0,
    "ssrtEstimated": 178.2,
    "hasOutlierRt": false,
    "isDriftWarning": false
  },
  "trials": [ /* 同 trial_data 数组 */ ],
  "meta": {
    "totalTrials": 200,
    "totalBlocks": 2,
    "initialSsd": 250,
    "startTime": 1714991900123,
    "endTime": 1714992100456,
    "recordId": "1714992001234",
    "guineaPigId": "uuid-被试ID"
  }
}
```

### 恐惧图片副本

**文件名**：`<storagePath>/FearImage_ankle_<被试姓名>.json`（或 `FearImage_knee_...`）

```json
{
  "paradigm": "FearImage",
  "version": "1.0",
  "subject": "张三",
  "meta": {
    "jointMode": "ankle",
    "totalTrials": 60,
    "stimulusDurationMs": 2000,
    "interStimulusMs": 500,
    "startTime": 1714992950000,
    "endTime": 1714993150000,
    "recordId": "1714993001000",
    "guineaPigId": "uuid-被试ID"
  },
  "trials": [ /* 同 trial_data 数组 */ ]
}
```

---

## 7. 云端上传：Supabase 表结构

### 7.1 EEG 数据

由 SDK 内部自动上传，前端无法干预。上传对象为 EDF + CSV 文件，存储于 Supabase Storage。

### 7.2 行为学数据（`t_behavioral_records` 表）

由前端调用 `EPStudioCtl.instance.supabaseCtl.dbInsert()` 写入，所有范式共享同一张表，用 `paradigmName` 区分。

**SST 插入格式**：

```json
{
  "subjectId": "uuid-被试ID",
  "sessionId": "1714991900000",
  "paradigmName": "SST",
  "paradigmVersion": "1.1",
  "trialsData": {
    "summary": {
      "goAccuracy": 0.95,
      "stopSuccessRate": 0.50,
      "meanGoRt": 420.5,
      "goRtSd": 58.3,
      "ssdFinal": 300.0,
      "ssrtEstimated": 178.2,
      "hasOutlierRt": false,
      "isDriftWarning": false
    },
    "trials": [ /* SSTTrialData[] */ ],
    "meta": {
      "totalTrials": 200,
      "totalBlocks": 2,
      "initialSsd": 250,
      "startTime": 1714991900123,
      "endTime": 1714992100456,
      "recordId": "1714992001234"
    }
  }
}
```

**FearImage 插入格式**：

```json
{
  "subjectId": "uuid-被试ID",
  "sessionId": "1714992950000",
  "paradigmName": "FearImage",
  "paradigmVersion": "1.0",
  "trialsData": {
    "meta": {
      "jointMode": "ankle",
      "totalTrials": 60,
      "stimulusDurationMs": 2000,
      "interStimulusMs": 500,
      "startTime": 1714992950000,
      "endTime": 1714993150000
    },
    "trials": [ /* FearImageTrialData[] */ ]
  }
}
```

> **注意**：SDK 的 `dbInsert` 会自动将 camelCase 字段名转换为 snake_case 写入数据库列。

### 7.3 Mock 模式下云端记录的区别

Mock 模式时，`GlobalState.addMockTagToRecord()` 会在数据对象的 `remark` 字段追加 `[Mock_Debug]` 标签，方便数据库端过滤调试数据。

> **当前注意**：`getMockTagForCloudUpload()` 方法已实现，但 SST 和 FearImage 的云端上传调用尚未接入此标签（代码中未调用该方法）。如需过滤需在数据库查询时用 `paradigmVersion` 或人工识别。

---

## 8. 任务参数本地持久化（SharedPreferences）

任务配置参数（非行为学数据）通过 `GlobalState.saveGameParams()` 存储在 `SharedPreferences`，以字符串 Key 区分范式：

| Key | 范式 | 内容 |
|---|---|---|
| `common_params` | 全局 | `exportReport`, `maxGameTimeSec`, `maxGameTrials`, `enableAutoProgression`, `showInstructions` |
| `common_params_deviceId` | 全局 | `deviceId`（已选择的设备 MAC）|
| `is_mock_mode` | 全局 | bool，Mock 模式开关 |
| `stroop` | Stroop | `startLevel`, `colorCount`, `conflictRate` |
| `dotprobe` | Dot-Probe | `maxDuration`, `maxTrials`, `selectedLevel`, `stimDuration` 等 |
| `gonogo` | Go/No-Go | `maxDuration`, `maxTrials`, `stimulusDurationMs` 等 |
| `nback` | N-Back | `maxDuration`, `maxTrials`, `customNValue`, `customISI` 等 |
| `tmt` | TMT | `maxDuration`, `maxTrials`, `selectedLevel` |
| `fert` | 情绪识别 | `maxDuration`, `maxTrials`, `startLevel`, `difficultyFactor` |
| `igt` | IGT | `maxTrials`, `selectedPresetIndex`, `customClarity` |
| `wcst` | WCST | `maxDuration`, `maxTrials`, `isAdaptive` |
| `fear_image_params` | 恐惧图片 | `stimulusDurationMs`, `interStimulusMs`, `countJointFear`, `countGeneralFear`, `countNeutral` |

---

## 9. 各范式数据字段精确格式

### 9.1 SST trial 的 `outcome` 枚举值

| 值 | 中文含义 | 发生条件 |
|---|---|---|
| `goCorrect` | Go 正确 | Go 试次 + 用户点击 + 方向正确 |
| `goOmission` | Go 漏报 | Go 试次 + 时间到 + 未点击 |
| `wrongResponse` | Go 错向 | Go 试次 + 点击 + 方向错误 |
| `stopSuccess` | Stop 成功 | Stop 试次 + 未点击 |
| `stopFailure` | Stop 失败 | Stop 试次 + 点击（任意方向）|

### 9.2 FearImage trial 的 `category` 枚举值

| 值 | 中文含义 | 图片来源目录 |
|---|---|---|
| `jointFear` | 关节恐惧图 | `ankle sprain/` 或 `knee sprain/` |
| `generalFear` | 一般恐惧图 | `一般恐惧/` |
| `neutral` | 一般照片 | `一般照片/` |

### 9.3 时间戳的单位和补偿说明

所有行为学 JSON 中的时间戳均为：
- 单位：**毫秒级 Unix 时间戳**（`millisecondsSinceEpoch`，UTC）
- 基准：`DateTime.now()`（系统壁钟，与 EEG CSV 的 `timestamp_ms` 同一时钟域）
- 补偿：刺激/注视点 onset 已 `+frameCompensationMs`（= `1000 / 屏幕刷新率`，60Hz=17ms，120Hz=8ms），反应时（RT）已 `-frameCompensationMs`

---

## 10. 数据流时序图

```
任务开始
  │
  ├─ safeStartRecord()
  │     ├─ EPStudioSdkFlutter.startRecord()   → 创建 SDK 录制目录
  │     └─ CsvEegRecorder.start(storagePath)  → 开始并行缓冲 EEG→CSV
  │
  ├─ [任务运行中]
  │     ├─ EEG 数据流 → CsvEegRecorder._buffer 积累
  │     ├─ 每个 trial onset → postFrameCallback → DateTime.now() 记录时间戳
  │     └─ 用户反应 → DateTime.now()
  │
  └─ 任务结束
        │
        ├─ 1. 捕获 storagePath（stop 后会清空）
        ├─ 2. CsvEegRecorder.stop()         → 写盘 EP/*.csv（在 SDK stop 前！）
        ├─ 3. EPStudioSdkFlutter.stopRecord() → SDK 自动上传 EDF + CSV → Supabase Storage
        ├─ 4. 计算 reportData（含 frameCompensation 补偿）
        ├─ 5. saveToLocal()                  → Documents/<paradigm>_records/<epochMs>.json
        ├─ 6. saveToRecordingFolder()        → <storagePath>/<paradigm>_<被试>.json
        └─ 7. uploadToCloud()                → Supabase t_behavioral_records
                  ├─ 成功：sync_status = 1
                  └─ 失败：sync_status = 0（保留待 syncPendingData() 重试）
```

---

---

## 11. EEG CSV 时间戳的本质与后处理重建方法

### 11.1 CSV 时间戳的本质

`CsvEegRecorder` 写入 CSV 的 `timestamp_ms` 是**平板接收到该 BLE 数据包的时刻**，由 `epData.timestamp` 提供，其底层来源是 `DateTime.now().millisecondsSinceEpoch`（SDK 收到 BLE 通知时打戳）。

这不是硬件产生每个采样点的时刻，而是包级到达时刻。一个包内的所有采样点（默认每包 N 个点，996Hz 下每个采样点间隔 ≈1.004ms）**共用同一个时间戳**：

```csv
1714992001234, 0, 98.45   ← 包内第0个采样点，与包同时间戳
1714992001234, 1, 102.31  ← 包内第1个采样点，同一时间戳
...
1714992001234, N-1, 88.12 ← 包内最后一个采样点，同一时间戳
1714992001244, 0, 95.10   ← 下一个包（约10ms后到达，包内10点时）
...
```

`sample_index_in_packet`（第2列，从 0 开始）记录了该采样点是包内第几个点，是重建点级时间戳的关键。

**注意**：`EPData` 对象本身有 `times`/`timesDetail`/`timestampFirst` 字段（Mock 数据里按 ≈1ms 步长生成），但 `CsvEegRecorder` 目前未使用这些字段，只保存了包级时间戳和包内序号。原始信息已足够后处理重建点级时间戳。

---

### 11.2 为什么需要重建点级时间戳

行为学 JSON 里的 `stimulusOnset` 是**点级绝对时刻**（Unix ms），精度约 1ms。

若直接用 CSV 的包时间戳与 `stimulusOnset` 对齐，误差最大为一个包的时长（996Hz、每包10点时约 10ms），远超可接受范围。因此需要把包级时间戳还原为每个采样点的点级估算时刻，再与行为学数据对齐。

---

### 11.3 点级时间戳重建方法（后处理建议）

**核心原则**：BLE 传输存在到达抖动（jitter，典型 ±5ms），采样率在硬件侧是稳定的（±ppm 级），因此最优方案是相邻包之间用线性插值分配采样点，而不是假设采样率绝对均匀后从包时间戳单向推算。

#### 第一个包（无前包参考）

只能用已知采样率向后分配：

```
point_time[i] = timestamp_pkg0 + i × (1000 / sampling_rate_hz)

示例（996Hz，每点间隔 ≈1.004ms，包内10点）：
point_time[0] = 1714992001234 + 0 × 1.004 = 1714992001234.000
point_time[1] = 1714992001234 + 1 × 1.004 = 1714992001235.004
...
point_time[9] = 1714992001234 + 9 × 1.004 = 1714992001243.036
```

#### 第2包及之后（有前包时间戳参考）

在当前包时间戳和上一包最后一个点的估算时刻之间线性插值：

```
interval = (timestamp_curr - timestamp_prev) / N_points_per_packet

point_time[i] = timestamp_prev_last + (i + 1) × interval

其中 timestamp_prev_last = 上一包最后一个点的估算时刻
     N_points_per_packet = 实际包内采样点数（由 sample_index_in_packet 最大值+1 得出）
```

示例（996Hz，包内10点，连续两包）：
```
包0到达：1714992001234，包内最后一点估算时刻：1714992001243.036
包1到达：1714992001245（间隔约11ms，含约1ms抖动）

interval = (1714992001245 - 1714992001243.036) / 10 ≈ 0.196ms

但更常见情况：包间隔约 10.04ms（10个点 × 1.004ms/点）
包1到达：1714992001244，interval = (1244 - 1243.036) / 10 ≈ 0.096ms

point_time_pkg1[0] = prev_last + 1 × interval
...
point_time_pkg1[9] = prev_last + 10 × interval ≈ 1714992001244（收敛到包时间戳）
```

**优势对比**：

| | 方法A：固定采样率单向推算 | 方法B：相邻包插值（推荐）|
|---|---|---|
| BLE 到达抖动 | 忽略，误差逐包积累 | 每包自适应消化抖动 |
| 采样率轻微漂移 | 长时间误差放大 | 不影响（按实际到达间隔插值）|
| 第一个包 | 可用 | 只能用方法A |
| 丢包情况 | 无法检测 | 可通过包间隔异常大来检测 |

---

### 11.4 EEG-行为学对齐方法（后处理伪代码）

```python
import pandas as pd
import numpy as np

# 1. 读取 CSV 并重建点级时间戳
def rebuild_timestamps(csv_path, sampling_rate=996):
    df = pd.read_csv(csv_path, header=None,
                     names=['timestamp_ms', 'sample_index', 'value_uV'])

    interval_nominal = 1000.0 / sampling_rate  # ≈1.004ms @ 996Hz
    point_times = []

    packets = df.groupby('timestamp_ms', sort=False)
    prev_last_time = None

    for pkg_ts, group in packets:
        n = len(group)
        if prev_last_time is None:
            # 第一个包：固定采样率向后分配
            times = [pkg_ts + i * interval_nominal for i in range(n)]
        else:
            # 后续包：插值分配
            interval = (pkg_ts - prev_last_time) / n
            times = [prev_last_time + (i + 1) * interval for i in range(n)]

        point_times.extend(times)
        prev_last_time = times[-1]

    df['point_time_ms'] = point_times
    return df

# 2. 与行为学数据对齐：找 stimulusOnset 对应的 EEG 采样行
def align_to_stimulus(eeg_df, stimulus_onset_ms):
    idx = (eeg_df['point_time_ms'] - stimulus_onset_ms).abs().idxmin()
    lag_ms = eeg_df.loc[idx, 'point_time_ms'] - stimulus_onset_ms
    return idx, lag_ms  # lag_ms 理论上 < 0.5ms（半个采样间隔 ≈0.502ms @ 996Hz）
```

---

### 11.5 时间精度总结

| 阶段 | 误差来源 | 量级 |
|---|---|---|
| 行为学 `stimulusOnset` 记录 | postFrameCallback 内 build/paint 耗时变化 | ~1ms 抖动 |
| 行为学 `stimulusOnset` 补偿 | frameCompensationMs 取整误差 | < 1ms |
| BLE 包到达时间 `timestamp_ms` | 系统调度 + BLE 协议栈抖动 | ±2~5ms |
| 包内点级时间重建（方法B）| 插值误差 | < 1/2 采样间隔 ≈ 0.5ms（996Hz）|
| **最终 EEG-行为学对齐误差** | 综合 | **< 5ms**（典型 1~2ms）|

---

## 附：Mock 模式数据生成规则

Mock 模式下 EEG 数据由 `GlobalState._generateMockData()` 模拟生成（注意 Mock 模式的采样率与代码内 Timer 间隔有关，不一定精确等于 996Hz，仅供调试使用）：

```
value_μV = 100 × sin(2π × freq × t) + noise
freq     = 10 + channelId × 2  (通道0=10Hz, 1=12Hz, 2=14Hz, 3=16Hz, 4=18Hz)
noise    = Uniform(-10, +10) μV
```

每包 10 个点，包时间戳为 `DateTime.now().millisecondsSinceEpoch`，包内点时间戳依次 `+（1000/996）ms ≈ 1.004ms`。

CSV 中的 `timestamp_ms` 列即为包级时间戳（包内所有点共用），不是点级时间戳。

---

## 12. 云端数据下载指南（面向外部工具）

本节描述如何用外部程序（Python / 数据分析脚本等）连接到同一 Supabase 后端，下载所有类型的数据，以及每种数据的完整字段格式。

---

### 12.1 账号与连接凭证

凭证配置文件位于项目根目录：`assets/resource/server.json`，SDK 在 `EPStudioCtl.instance.init()` 时自动读取。

```json
{
  "supabaseUrl":           "https://api.neuramatrix.net/supabase/",
  "supabaseAnonKey":       "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoiYW5vbiIsImlzcyI6InN1cGFiYXNlIiwiaWF0IjoxNzcyNDY3MjAwLCJleHAiOjE5MzAyMzM2MDB9._lYsvl6JNJQq1JwYStj0Snp3o-ttI5cd_drV_L2ODWY",
  "supabaseAccountSuffix": "@nex-rehab.net",
  "teamId":                "nex_rehab",
  "isSyncToRemote":        "true"
}
```

App 登录逻辑（`lib/main.dart:114`）：

```dart
await EPStudioCtl.instance.init();                         // 读取 server.json
await UserCtl.instance.login("admin", "123456");           // SDK 内部拼接为 admin@nex-rehab.net
await EPStudioCtl.instance.supabaseCtl.init([SceneName.EEG]);
```

| 参数 | 值 |
|---|---|
| Supabase URL | `https://api.neuramatrix.net/supabase/` |
| Supabase AnonKey | 见上方 `server.json`（JWT 格式）|
| 登录邮箱 | `admin@nex-rehab.net`（`"admin"` + `supabaseAccountSuffix`）|
| 登录密码 | `123456` |
| 数据隔离 Team ID | `nex_rehab` |
| 场景标识 | `SceneName.EEG` |

外部工具直接连接示例（Python）：

```python
from supabase import create_client

SUPABASE_URL = "https://api.neuramatrix.net/supabase/"
SUPABASE_KEY = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoiYW5vbiIsImlzcyI6InN1cGFiYXNlIiwiaWF0IjoxNzcyNDY3MjAwLCJleHAiOjE5MzAyMzM2MDB9._lYsvl6JNJQq1JwYStj0Snp3o-ttI5cd_drV_L2ODWY"

supabase = create_client(SUPABASE_URL, SUPABASE_KEY)

# 使用账号密码登录（获取 access_token，访问受保护数据）
auth = supabase.auth.sign_in_with_password({
    "email": "admin@nex-rehab.net",
    "password": "123456"
})
```

> **注意**：`server.json` 包含真实凭证，不要提交到公开仓库。如需更换服务器，修改此文件即可，无需改动任何 Dart 代码。

---

### 12.2 云端数据库表总览

| 表名 | 数据类型 | 写入方 | 查询方法 |
|---|---|---|---|
| `t_behavioral_records` | 认知范式行为学数据（SST、FearImage 等）| `EPStudioCtl.supabaseCtl.dbInsert()` | `dbListModel` / 原生 SQL |
| `t_evaluation_records` | 临床量表评估记录（PHQ-9、HAMD 等）✅ 已验证 | `supabaseCtl.addEvaluationRecord()` | `listPageEvaluationRecord()` |
| `t_guineapig` | 患者档案 | `supabaseCtl.dbInsertModel(SupabaseGuineapigVO)` | `dbListModel` |
| EEG 文件（Supabase Storage）| EDF 原始脑电 + EEG CSV 文件 | SDK `stopRecord()` 后自动上传 | Supabase Storage API |

---

### 12.3 表一：`t_behavioral_records`（认知范式行为学数据）

#### 表结构（SDK `dbInsert` 写入的字段）

SDK 的 `dbInsert` 会将 camelCase key 自动转换为 snake_case 写入数据库。

| 数据库列名（snake_case）| App 传入 key（camelCase）| 类型 | 说明 |
|---|---|---|---|
| `subject_id` | `subjectId` | `text` | 患者 ID（来自 `t_guineapig.id`）|
| `session_id` | `sessionId` | `text` | EEG 录制会话 ID（来自 `currentRecord.id`）|
| `paradigm_name` | `paradigmName` | `text` | `"SST"` 或 `"FearImage"` |
| `paradigm_version` | `paradigmVersion` | `text` | `"1.1"`（SST）/ `"1.0"`（FearImage）|
| `trials_data` | `trialsData` | `jsonb` | 完整行为学数据（见下方各范式 JSON 结构）|
| `create_time` | 由 SDK / 数据库自动填充 | `timestamp` | 记录创建时间 |

#### SST 的 `trials_data` JSON 结构

```json
{
  "summary": {
    "goAccuracy": 0.95,
    "stopSuccessRate": 0.52,
    "meanGoRt": 412.3,
    "goRtSd": 87.1,
    "ssdFinal": 300.0,
    "ssrtEstimated": 198.7,
    "hasOutlierRt": false,
    "isDriftWarning": false
  },
  "trials": [
    {
      "trialIndex": 1,
      "blockIndex": 1,
      "condition": "Go",
      "ssd": 0,
      "startTime": 1714992001234,
      "triggerTime": 1714992001234,
      "rt": 387,
      "userChoice": "left",
      "isCorrect": true,
      "outcome": "goCorrect"
    },
    {
      "trialIndex": 2,
      "blockIndex": 1,
      "condition": "Stop",
      "ssd": 250,
      "startTime": 1714992002500,
      "triggerTime": 1714992002750,
      "rt": null,
      "userChoice": null,
      "isCorrect": true,
      "outcome": "stopSuccess"
    }
    // ... 更多试次
  ],
  "meta": {
    "totalTrials": 200,
    "totalBlocks": 2,
    "initialSsd": 250,
    "startTime": 1714992001234,
    "endTime": 1714992009876,
    "recordId": "1714992001000",
    "eegRecordId": "rec_xxxx"
  }
}
```

**字段说明**

| 字段 | 说明 |
|---|---|
| `startTime` / `endTime` | Unix 毫秒时间戳，已经过 `frameCompensationMs` 补偿，代表实际像素点亮时刻 |
| `triggerTime` | Stop Signal 出现时刻（已补偿）|
| `rt` | 反应时（ms），已减去 `frameCompensationMs`；Go 漏报 / Stop 成功时为 `null` |
| `outcome` | `goCorrect` / `goOmission` / `wrongResponse` / `stopSuccess` / `stopFailure` |
| `ssrtEstimated` | 估算 SSRT = meanGoRt − meanSuccessfulSSD |
| `eegRecordId` | 关联 EEG 录制的 ID，可用于匹配 Supabase Storage 中的 EDF / CSV 文件 |

#### FearImage 的 `trials_data` JSON 结构

```json
{
  "meta": {
    "jointMode": "ankle",
    "totalTrials": 60,
    "stimulusDurationMs": 2000,
    "interStimulusMs": 500,
    "startTime": 1714992001234,
    "endTime": 1714992121234
  },
  "trials": [
    {
      "trialIndex": 1,
      "category": "ankle_sprain",
      "imagePath": "assets/images/踝膝恐惧/ankle sprain/0.png",
      "stimulusDurationMs": 2000,
      "interStimulusMs": 500,
      "fixationOnset": 1714992001234,
      "stimulusOnset": 1714992001750
    }
    // ... 更多试次
  ]
}
```

**字段说明**

| 字段 | 说明 |
|---|---|
| `jointMode` | `"ankle"` 或 `"knee"` |
| `category` | `"ankle_sprain"` / `"knee_sprain"` / `"general_fear"` / `"neutral"` |
| `fixationOnset` / `stimulusOnset` | Unix 毫秒时间戳，已过 `frameCompensationMs` 补偿 |

---

### 12.4 表二：`t_evaluation_records`（临床量表评估记录）

由 `EPStudioCtl.supabaseCtl.addEvaluationRecord(EvaluationRecordsVO)` 写入。

| 字段 | 类型 | 说明 |
|---|---|---|
| `id` | `text` | 记录唯一 ID |
| `guinea_pig_id` | `text` | 患者 ID |
| `evaluation_type` | `text` | `"evaluationClinicalScales"`（量表）/ `"evaluationTask"`（处方）|
| `report_data` | `jsonb` | 量表报告内容（各量表自定义格式，含 `score`、`maxScore`、`resultData`、`questionScores`）|
| `scheduled_start_time` | `timestamp` | 处方预定开始时间（仅处方记录使用）|
| `scheduled_end_time` | `timestamp` | 处方预定结束时间 |
| `create_time` | `timestamp` | 记录创建时间 |

**查询示例（App 侧 SDK 调用）**

```dart
// 查询某患者的最近3条量表记录
var res = await EPStudioCtl.instance.supabaseCtl.listPageEvaluationRecord(
  1,          // page
  3,          // pageSize
  evaluationType: "evaluationClinicalScales",
  guineaPigIds: [patientId],
);
```

---

### 12.5 表三：`t_guineapig`（患者档案）

由 `supabaseCtl.dbInsertModel(SupabaseGuineapigVO)` 写入。

| 字段 | 类型 | 说明 |
|---|---|---|
| `id` | `text` | 患者唯一 ID（UUID）|
| `team_id` | `text` | 所属团队 ID（用于多团队隔离）|
| `name` | `text` | 患者姓名 |
| `gender` | `text` | `"MALE"` / `"FEMALE"` |
| `age` | `int` | 年龄 |
| `remark` | `text` | 备注（Mock 模式下含 `[Mock_Debug]` 标签）|
| `meta_data` | `jsonb` | 扩展信息（头像 URL 等）|
| `delete_flag` | `int` | 软删除标志：`0`=有效，`1`=已删除 |
| `update_time` | `timestamp` | 最近更新时间 |

**查询过滤条件**（App 实际使用的过滤器）

```dart
filter: (f) => f
  .eq("team_id", currentTeamId)
  .eq("delete_flag", 0)
  .order("update_time", ascending: false)
```

---

### 12.6 Supabase Storage：EEG 文件（EDF + CSV）

EEG 文件由 `EPStudioSdkFlutter` 在 `stopRecord()` 后自动上传，路径规则完全由 SDK 内部决定，前端无法干预。

**文件类型与匹配规则**

SDK 上传时扫描 `storagePath/` 目录，匹配正则 `.*[.](edf|csv)$`：

| 文件 | 格式 | 说明 |
|---|---|---|
| `*.edf` | European Data Format | 原始脑电，包含完整通道/采样率/标注元信息 |
| `EP/<deviceMac>-<channelId>.csv` | 纯文本 CSV | 并行录制的带绝对时间戳 EEG 数据（见第 4 节）|

**下载 EEG 文件（外部工具）**

通过 Supabase Storage API：

```python
from supabase import create_client

supabase = create_client(SUPABASE_URL, SUPABASE_ANON_KEY)

# 列出某次录制的所有文件
files = supabase.storage.from_("eeg-records").list("recordings/SESSION_ID/")

# 下载特定文件
data = supabase.storage.from_("eeg-records").download("recordings/SESSION_ID/EP/AA_BB_CC-0.csv")
with open("ch0.csv", "wb") as f:
    f.write(data)
```

> **注意**：经验证，目前 Storage bucket 列表为空，原因是尚未用真实设备完成过完整录制并上传。bucket 由 SDK 在首次 `stopRecord()` 上传时自动创建。待真实录制完成后，用以下代码查看 bucket 名和文件路径：
> ```python
> buckets = supabase.storage.list_buckets()
> print([b.name for b in buckets])
> # 再列出某 bucket 内的文件：
> # files = supabase.storage.from_("bucket_name").list("path/")
> ```

---

### 12.7 外部工具下载行为学数据完整示例（Python）

```python
from supabase import create_client
import json, pandas as pd

SUPABASE_URL = "https://api.neuramatrix.net/supabase/"
SUPABASE_KEY = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoiYW5vbiIsImlzcyI6InN1cGFiYXNlIiwiaWF0IjoxNzcyNDY3MjAwLCJleHAiOjE5MzAyMzM2MDB9._lYsvl6JNJQq1JwYStj0Snp3o-ttI5cd_drV_L2ODWY"

supabase = create_client(SUPABASE_URL, SUPABASE_KEY)

# 登录获取 access_token（访问受 RLS 保护的数据时需要）
supabase.auth.sign_in_with_password({"email": "admin@nex-rehab.net", "password": "123456"})

# ── 1. 查询所有患者 ──────────────────────────────────────────────
patients = supabase.table("t_guineapig") \
    .select("id, name, gender, age") \
    .eq("delete_flag", 0) \
    .execute()
patient_map = {p["id"]: p["name"] for p in patients.data}

# ── 2. 下载 SST 行为学数据 ────────────────────────────────────────
sst_records = supabase.table("t_behavioral_records") \
    .select("*") \
    .eq("paradigm_name", "SST") \
    .execute()

rows = []
for rec in sst_records.data:
    td = rec["trials_data"]
    summary = td.get("summary", {})
    meta    = td.get("meta", {})
    rows.append({
        "record_id":        rec["id"],
        "subject_id":       rec["subject_id"],
        "subject_name":     patient_map.get(rec["subject_id"], "unknown"),
        "paradigm_version": rec["paradigm_version"],
        "session_id":       rec["session_id"],
        "start_time_ms":    meta.get("startTime"),
        "end_time_ms":      meta.get("endTime"),
        "total_trials":     meta.get("totalTrials"),
        "go_accuracy":      summary.get("goAccuracy"),
        "stop_success_rate":summary.get("stopSuccessRate"),
        "mean_go_rt_ms":    summary.get("meanGoRt"),
        "go_rt_sd_ms":      summary.get("goRtSd"),
        "ssrt_ms":          summary.get("ssrtEstimated"),
        "ssd_final_ms":     summary.get("ssdFinal"),
        "has_outlier_rt":   summary.get("hasOutlierRt"),
        "drift_warning":    summary.get("isDriftWarning"),
    })

df_sst = pd.DataFrame(rows)
df_sst.to_csv("sst_summary.csv", index=False)
print(df_sst)

# ── 3. 展开 Trial-level 数据 ─────────────────────────────────────
trial_rows = []
for rec in sst_records.data:
    for t in rec["trials_data"].get("trials", []):
        trial_rows.append({
            "record_id":   rec["id"],
            "subject_id":  rec["subject_id"],
            "trial_index": t["trialIndex"],
            "block_index": t["blockIndex"],
            "condition":   t["condition"],
            "ssd_ms":      t["ssd"],
            "start_time":  t["startTime"],
            "rt_ms":       t.get("rt"),
            "outcome":     t["outcome"],
            "is_correct":  t["isCorrect"],
        })

df_trials = pd.DataFrame(trial_rows)
df_trials.to_csv("sst_trials.csv", index=False)

# ── 4. 下载 FearImage 数据 ────────────────────────────────────────
fear_records = supabase.table("t_behavioral_records") \
    .select("*") \
    .eq("paradigm_name", "FearImage") \
    .execute()

fear_trial_rows = []
for rec in fear_records.data:
    meta   = rec["trials_data"].get("meta", {})
    trials = rec["trials_data"].get("trials", [])
    for t in trials:
        fear_trial_rows.append({
            "record_id":       rec["id"],
            "subject_id":      rec["subject_id"],
            "joint_mode":      meta.get("jointMode"),
            "trial_index":     t["trialIndex"],
            "category":        t["category"],
            "image_path":      t["imagePath"],
            "fixation_onset":  t["fixationOnset"],
            "stimulus_onset":  t["stimulusOnset"],
        })

df_fear = pd.DataFrame(fear_trial_rows)
df_fear.to_csv("fear_image_trials.csv", index=False)
```

---

### 12.8 Mock 数据识别与过滤

Mock 模式下产生的数据，`t_guineapig.remark` 字段会包含 `[Mock_Debug]` 标签（由 `GlobalState.addMockTagToRecord()` 追加）。

过滤时排除 Mock 数据：

```python
real_records = supabase.table("t_guineapig") \
    .select("*") \
    .not_("remark", "like", "%[Mock_Debug]%") \
    .eq("delete_flag", 0) \
    .execute()
```

> 注意：`t_behavioral_records` 目前不含 Mock 标签字段（`addMockTagToRecord` 尚未集成到行为学上传流程），因此区分 Mock 行为学数据需通过关联 `subject_id` 到 `t_guineapig.remark` 实现。
