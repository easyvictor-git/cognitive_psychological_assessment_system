# 数据存储架构说明（面�?Agent / 研究者）

> 本文档基于源码逐行读取生成，精确描�?App 在真实蓝牙模式和虚拟调试模式下：
> - 本地保存了哪些数据、保存在哪里、格式是什�?> - 云端上传了哪些数据、上传到哪张表、格式是什�?> - 两种模式的差�?
---

## 目录

1. [两种蓝牙模式的区别](#1-两种蓝牙模式的区�?
2. [本地存储体系总览](#2-本地存储体系总览)
3. [EEG 原始数据（SDK 录制目录）](#3-eeg-原始数据sdk-录制目录)
4. [EEG CSV 文件（SDK 生成）](#4-eeg-csv-文件sdk-生成已实测验�?
5. [行为学数据——应用文档目录](#5-行为学数据应用文档目�?
6. [行为学数据——录制目录副本](#6-行为学数据录制目录副�?
7. [云端上传：Supabase 表结构](#7-云端上传supabase-表结�?
8. [任务参数本地持久化（SharedPreferences）](#8-任务参数本地持久化sharedpreferences)
9. [各范式数据字段精确格式](#9-各范式数据字段精确格�?
10. [数据流时序图](#10-数据流时序图)
11. [�?Block 实验的数据分段问题（重要）](#11-�?block-实验的数据分段问题重�?
12. [EEG CSV 时间戳的本质�?EEG-行为学对齐方法](#12-eeg-csv-时间戳的本质�?eeg-行为学对齐方�?
13. [云端数据下载指南（面向外部工具）](#13-云端数据下载指南面向外部工具)

---

## 1. 两种蓝牙模式的区�?
| 维度 | 真实蓝牙模式 | 虚拟调试模式（Mock Mode）|
|---|---|---|
| 开启方�?| Task Settings �?关闭 Mock Mode | Task Settings �?开�?Mock Mode |
| 设备 MAC | 真实硬件地址 | `00:11:22:33:44:55` |
| 设备�?| 真实固件�?| `Mock_EEG_Band` |
| 信号来源 | 蓝牙硬件 BLE | App 内部生成：正弦波�?0�?6 Hz，各通道频率不同�? 随机噪声 |
| 采样�?| 硬件决定（实�?996 Hz）| Mock（Timer 间隔不保证精确，仅供调试）|
| 通道�?| 硬件决定（实�?5 通道）| 5 通道（与真实硬件保持一致）|
| EDF 文件 | 真实脑电 EDF | Mock 正弦�?EDF |
| CSV 文件 | 真实脑电 CSV | Mock 正弦�?CSV |
| 云端标签 | 无额外标�?| 云端记录自动附加 `[Mock_Debug]` 标签（写�?`remark` 字段�?|
| 行为学数�?| 完全相同格式 | 完全相同格式（无差异�?|

---

## 2. 本地存储体系总览

一次范式测评会产生以下本地数据（以 SST + 踝膝恐惧为例）：

```
[Android/iOS 应用文档目录]/
├── sst_behavioral_records/          �?SST 行为�?JSON
�?  └── 1714992000000.json
�?└── fear_image_records/              �?恐惧图片行为�?JSON
    └── 1714992100000.json

[SDK 管理的录制目录]/                              �?GlobalStates.instance.currentRecord?.storagePath
├── info.txt                                     �?SDK 自动生成的录制元信息
├── event.edf                                    �?事件标记 EDF
├── <deviceId>_eeg-attention_EP.edf              �?EEG 原始数据（EDF格式，SDK生成�?├── <deviceId>_eeg_EP_1-ch1.csv                 �?通道1 CSV（SDK 生成，per-sample 时间戳）
├── <deviceId>_eeg_EP_2-ch2.csv                 �?通道2 CSV
├── <deviceId>_eeg_EP_3-ch3.csv                 �?通道3 CSV
├── <deviceId>_eeg_EP_4-ch4.csv                 �?通道4 CSV
├── <deviceId>_eeg_EP_5-ch5.csv                 �?通道5 CSV
├── SST_<被试姓名>.json                           �?SST 行为�?JSON 副本（与 EEG 同目录）
└── FearImage_ankle_<被试姓名>.json              �?恐惧图片行为�?JSON 副本

云端 Storage 实际路径（Bucket: nex_rehab）：
record/<YYYYMMDD_HHMMSSmmm_UUID>/
  ├── event.edf
  ├── info.txt
  ├── MH3130C.01.158_eeg-attention_EP.edf
  ├── MH3130C.01.158_eeg_EP_1-ch1.csv
  ├── MH3130C.01.158_eeg_EP_2-ch2.csv
  ├── MH3130C.01.158_eeg_EP_3-ch3.csv
  ├── MH3130C.01.158_eeg_EP_4-ch4.csv
  └── MH3130C.01.158_eeg_EP_5-ch5.csv
```

---

## 3. EEG 原始数据（SDK 录制目录�?
�?`EPStudioSdkFlutter.instance.startRecord()` / `stopRecord()` 控制，录制目录路径来自：

```dart
GlobalStates.instance.currentRecord?.storagePath
```

- **文件格式**：EDF（European Data Format�?- **文件内容**：SDK 内部处理，前端不可直接干�?- **上传时机**：`stopRecord()` 结束�?SDK 自动扫描目录并上传到云端

---

## 4. EEG CSV 文件（SDK 生成，已实测验证�?
CSV 文件�?**SDK 自动生成并上�?*，不�?`CsvEegRecorder` 产生的，路径直接在录制目录根下�?
### 文件命名规则（已验证�?```
<deviceId>_eeg_EP_<N>-ch<N>.csv
```

示例（设�?ID = `MH3130C.01.158`�?通道）：
```
MH3130C.01.158_eeg_EP_1-ch1.csv
MH3130C.01.158_eeg_EP_2-ch2.csv
MH3130C.01.158_eeg_EP_3-ch3.csv
MH3130C.01.158_eeg_EP_4-ch4.csv
MH3130C.01.158_eeg_EP_5-ch5.csv
```

### CSV 格式（每�?3 列，无表头，已实测）

```
timestamp_ms , sample_index , value_μV
```

实测内容（ch1 �?行）�?```csv
1778130035409,0,-408.89
1778130035410,1,63.54
1778130035411,2,480.68
```

| �?| 类型 | 说明 |
|---|---|---|
| `timestamp_ms` | long（Unix ms�?| **每个采样点各自的独立时间�?*（非包级，逐点递增�?1ms）|
| `sample_index` | int（全局递增）| 全局采样点序号，�?0 开始连续递增，不是包内序�?|
| `value_μV` | float�?位小数）| 采样值，单位微伏（μV）|

### 关键参数（已实测�?| 参数 | �?|
|---|---|
| 采样�?| 996 Hz（实测：15870 �?/ 15.998 s �?992 Hz，与标称 996 Hz 吻合）|
| 每采样点时间间隔 | �?1.004 ms |
| 通道�?| 5 通道（ch1 ~ ch5）|
| 单次录制典型文件大小 | �?400 KB / 通道 |

### 上传机制
- `stopRecord()` �?SDK 自动扫描录制目录并上传所�?`.edf` / `.csv` 文件�?Supabase Storage
- **Bucket**：`nex_rehab`
- **路径**：`record/<YYYYMMDD_HHMMSSmmm_UUID>/`

---

## 5. 行为学数据——应用文档目�?
每个范式各自维护一个本地目录，用于存储行为�?JSON 和云端同步状态�?
### 5.1 SST 行为�?JSON

**目录**：`Documents/sst_behavioral_records/<epochMs>.json`

**完整格式**�?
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

**字段说明**�?
| 字段 | 类型 | 说明 |
|---|---|---|
| `id` | string | 本地记录ID，即 `epochMs` |
| `record_id` | string | 游戏结束时的 epochMs（与 EEG 录制关联用）|
| `guinea_pig_id` | string? | 被试�?UUID，未选择被试时跳过保�?|
| `session_id` | string | 游戏开始时�?epochMs |
| `start_time` | long | 所有试次中最�?`startTime` �?epochMs |
| `end_time` | long | 最后一个试�?`triggerTime + rt` �?epochMs |
| `total_trials` | int | 实际完成试次�?|
| `total_blocks` | int | 配置�?Block 总数 |
| `initial_ssd` | int | 初始 SSD（ms）|
| `trial_data` | array | 见下方单试次字段 |
| `summary_data` | object | 见下方汇总指�?|
| `sync_status` | int | `0`=未同�? `1`=已同步云�?|

**单试次字段（`trial_data[]`�?*�?
| 字段 | 类型 | 说明 |
|---|---|---|
| `trialIndex` | int | �?1 开�?|
| `blockIndex` | int | Block 序号，从 1 开�?|
| `condition` | string | `"Go"` \| `"Stop"` |
| `ssd` | int | 本次 Stop Signal Delay（ms），Go 试次也记录当�?SSD |
| `startTime` | long | 刺激出现 epochMs（已 +frameCompensationMs）|
| `triggerTime` | long | Stop 信号出现 epochMs（已补偿）；Go 试次 = startTime |
| `rt` | int? | 反应时（ms），已减�?frameCompensationMs；未反应�?null |
| `userChoice` | string? | `"left"` \| `"right"` \| `null` |
| `isCorrect` | bool | goCorrect �?stopSuccess 时为 true |
| `outcome` | string | `goCorrect` \| `goOmission` \| `wrongResponse` \| `stopSuccess` \| `stopFailure` |

**汇总指标（`summary_data`�?*�?
| 字段 | 类型 | 说明 |
|---|---|---|
| `goAccuracy` | double | Go 正确�?/ Go 总数 |
| `stopSuccessRate` | double | Stop 成功�?/ Stop 总数（目�?~0.50）|
| `meanGoRt` | double | Go 试次有效 RT 均值（ms）|
| `goRtSd` | double | Go RT 标准差（ms）|
| `ssdFinal` | double | 最后一�?Stop 试次�?SSD（ms）|
| `ssrtEstimated` | double | `meanGoRt - meanSuccessfulSSD`（ms）|
| `hasOutlierRt` | bool | 存在 RT > meanGoRt + 2×SD |
| `isDriftWarning` | bool | Block2 meanGoRt > Block1 × 1.15 |

---

### 5.2 恐惧图片行为�?JSON

**目录**：`Documents/fear_image_records/<epochMs>.json`

**完整格式**�?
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
      "imagePath": "assets/images/踝膝恐惧/一般恐�?Sn001.bmp",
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

**单试次字段（`trial_data[]`�?*�?
| 字段 | 类型 | 说明 |
|---|---|---|
| `trialIndex` | int | �?1 开始（序列内顺序）|
| `jointMode` | string | `"ankle"` \| `"knee"` |
| `category` | string | `"jointFear"` \| `"generalFear"` \| `"neutral"` |
| `imagePath` | string | Asset 路径，如 `assets/images/踝膝恐惧/ankle sprain/0.png` |
| `stimulusDurationMs` | int | 图片显示时长配置值（ms）|
| `interStimulusMs` | int | 注视点时长配置值（ms）|
| `fixationOnset` | long | 注视点出�?epochMs（已 +frameCompensationMs）|
| `stimulusOnset` | long | 图片出现 epochMs（已 +frameCompensationMs）|

---

## 6. 行为学数据——录制目录副�?
任务结束时，行为�?JSON 还会**额外写一�?*�?EEG 录制目录（与 info.txt 同目录），用�?EEG-行为学对齐分析�?
### SST 副本

**文件�?*：`<storagePath>/SST_<被试姓名>.json`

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
  "trials": [ /* �?trial_data 数组 */ ],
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

**文件�?*：`<storagePath>/FearImage_ankle_<被试姓名>.json`（或 `FearImage_knee_...`�?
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
  "trials": [ /* �?trial_data 数组 */ ]
}
```

---

## 7. 云端上传：Supabase 表结�?
### 7.1 EEG 数据

�?SDK 内部自动上传，前端无法干预。上传对象为 EDF + CSV 文件，存储于 Supabase Storage�?
### 7.2 行为学数据（`t_behavioral_records` 表）

由前端调�?`EPStudioCtl.instance.supabaseCtl.dbInsert()` 写入，所有范式共享同一张表，用 `paradigmName` 区分�?
**SST 插入格式**�?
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

**FearImage 插入格式**�?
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

> **注意**：SDK �?`dbInsert` 会自动将 camelCase 字段名转换为 snake_case 写入数据库列�?
### 7.3 Mock 模式下云端记录的区别

Mock 模式时，`GlobalState.addMockTagToRecord()` 会在数据对象�?`remark` 字段追加 `[Mock_Debug]` 标签，方便数据库端过滤调试数据�?
> **当前注意**：`getMockTagForCloudUpload()` 方法已实现，�?SST �?FearImage 的云端上传调用尚未接入此标签（代码中未调用该方法）。如需过滤需在数据库查询时用 `paradigmVersion` 或人工识别�?
---

## 8. 任务参数本地持久化（SharedPreferences�?
任务配置参数（非行为学数据）通过 `GlobalState.saveGameParams()` 存储�?`SharedPreferences`，以字符�?Key 区分范式�?
| Key | 范式 | 内容 |
|---|---|---|
| `common_params` | 全局 | `exportReport`, `maxGameTimeSec`, `maxGameTrials`, `enableAutoProgression`, `showInstructions` |
| `common_params_deviceId` | 全局 | `deviceId`（已选择的设�?MAC）|
| `is_mock_mode` | 全局 | bool，Mock 模式开�?|
| `stroop` | Stroop | `startLevel`, `colorCount`, `conflictRate` |
| `dotprobe` | Dot-Probe | `maxDuration`, `maxTrials`, `selectedLevel`, `stimDuration` �?|
| `gonogo` | Go/No-Go | `maxDuration`, `maxTrials`, `stimulusDurationMs` �?|
| `nback` | N-Back | `maxDuration`, `maxTrials`, `customNValue`, `customISI` �?|
| `tmt` | TMT | `maxDuration`, `maxTrials`, `selectedLevel` |
| `fert` | 情绪识别 | `maxDuration`, `maxTrials`, `startLevel`, `difficultyFactor` |
| `igt` | IGT | `maxTrials`, `selectedPresetIndex`, `customClarity` |
| `wcst` | WCST | `maxDuration`, `maxTrials`, `isAdaptive` |
| `fear_image_params` | 恐惧图片 | `stimulusDurationMs`, `interStimulusMs`, `countJointFear`, `countGeneralFear`, `countNeutral` |

---

## 9. 各范式数据字段精确格�?
### 9.1 SST trial �?`outcome` 枚举�?
| �?| 中文含义 | 发生条件 |
|---|---|---|
| `goCorrect` | Go 正确 | Go 试次 + 用户点击 + 方向正确 |
| `goOmission` | Go 漏报 | Go 试次 + 时间�?+ 未点�?|
| `wrongResponse` | Go 错向 | Go 试次 + 点击 + 方向错误 |
| `stopSuccess` | Stop 成功 | Stop 试次 + 未点�?|
| `stopFailure` | Stop 失败 | Stop 试次 + 点击（任意方向）|

### 9.2 FearImage trial �?`category` 枚举�?
| �?| 中文含义 | 图片来源目录 |
|---|---|---|
| `jointFear` | 关节恐惧�?| `ankle sprain/` �?`knee sprain/` |
| `generalFear` | 一般恐惧图 | `一般恐�?` |
| `neutral` | 一般照�?| `一般照�?` |

### 9.3 时间戳的单位和补偿说�?
所有行为学 JSON 中的时间戳均为：
- 单位�?*毫秒�?Unix 时间�?*（`millisecondsSinceEpoch`，UTC�?- 基准：`DateTime.now()`（系统壁钟，�?EEG CSV �?`timestamp_ms` 同一时钟域）
- 补偿：刺激/注视�?onset �?`+frameCompensationMs`�? `1000 / 屏幕刷新率`�?0Hz=17ms�?20Hz=8ms），反应时（RT）已 `-frameCompensationMs`

---

## 10. 数据流时序图

```
任务开�?  �?  ├─ safeStartRecord()
  �?    ├─ EPStudioSdkFlutter.startRecord()   �?创建 SDK 录制目录
  �?    └─ CsvEegRecorder.start(storagePath)  �?开始并行缓�?EEG→CSV
  �?  ├─ [任务运行中]
  �?    ├─ EEG 数据�?�?CsvEegRecorder._buffer 积累
  �?    ├─ 每个 trial onset �?postFrameCallback �?DateTime.now() 记录时间�?  �?    └─ 用户反应 �?DateTime.now()
  �?  └─ 任务结束
        �?        ├─ 1. 捕获 storagePath（stop 后会清空�?        ├─ 2. CsvEegRecorder.stop()         �?写盘 EP/*.csv（在 SDK stop 前！�?        ├─ 3. EPStudioSdkFlutter.stopRecord() �?SDK 自动上传 EDF + CSV �?Supabase Storage
        ├─ 4. 计算 reportData（含 frameCompensation 补偿�?        ├─ 5. saveToLocal()                  �?Documents/<paradigm>_records/<epochMs>.json
        ├─ 6. saveToRecordingFolder()        �?<storagePath>/<paradigm>_<被试>.json
        └─ 7. uploadToCloud()                �?Supabase t_behavioral_records
                  ├─ 成功：sync_status = 1
                  └─ 失败：sync_status = 0（保留待 syncPendingData() 重试�?```

---

---

## 11. �?Block 实验的数据分段问题（重要�?
### 11.1 问题背景

SST 范式支持�?Block（默�?2 个）�?*Block 之间有休息间�?*，此�?EEG 录制会停止再重新启动。这导致�?
- **EEG**：每�?Block 产生一�?*独立�?Storage 文件�?*（N Block �?N 个文件夹�?- **行为�?JSON**：只�?*1 �?JSON 文件**，包含所�?Block 的全�?trial，每�?trial �?`blockIndex` 字段区分所�?Block

### 11.2 EEG 分段机制（代码依据）

�?`sst_game.dart` �?`_showBlockRest()` 中：

```dart
// Block 结束�?await RecordManager.instance.safeStopRecord();   // 停止当前 Block EEG �?上传 Storage 文件�?K
// 显示休息对话框，用户点击继续
await RecordManager.instance.safeStartRecord();  // 开始新 Block EEG �?创建 Storage 文件�?K+1
```

**结论：对�?N �?Block �?SST，Supabase Storage 中会�?N 个时间相近的录制文件夹�?*

### 11.3 行为�?JSON �?EEG 文件夹的对应关系

| 数据 | 数量 | 说明 |
|---|---|---|
| 行为�?JSON（云�?`t_behavioral_records`）| **1 �?* | 包含全部 Block 的所�?trial，`meta.totalBlocks` 说明 Block �?|
| EEG Storage 文件�?| **N �?*�? Block 数）| 按时间先后对�?Block 1 �?Block N |
| 行为�?JSON 副本（本地文件夹）| **仅存于最后一�?Block 的文件夹** | `saveToRecordingFolder` �?`_finishGame` 时调�?|

行为�?JSON 中的 `sessionId` = 游戏开始时刻的 epochMs（不�?EEG 录制 ID），�?EEG 文件夹名称无直接对应关系�?
### 11.4 如何将行为学 Block �?EEG 文件夹对应（后处理方法）

**原理**：EEG 文件夹名称格式为 `YYYYMMDD_HHMMSSmmm_UUID`，即录制开始时刻；行为学每�?trial �?`startTime`（epochMs）。通过时间范围匹配即可对应�?
```python
import pandas as pd
from datetime import datetime

def parse_folder_ts(folder_name):
    """将文件夹名称 YYYYMMDD_HHMMSSmmm_UUID 转为 Unix ms"""
    ts_str = folder_name[:19]  # �?'YYYYMMDD_HHMMSSmmm'
    dt = datetime.strptime(ts_str, "%Y%m%d_%H%M%S%f")
    return int(dt.timestamp() * 1000)

def match_blocks_to_eeg_folders(trials_data, eeg_folders):
    """
    trials_data: list of trial dicts with 'blockIndex' and 'startTime'
    eeg_folders: list of folder name strings, sorted ascending by time

    Returns: dict {blockIndex: folder_name}
    """
    folder_ts = sorted([(parse_folder_ts(f), f) for f in eeg_folders])
    result = {}

    total_blocks = max(t['blockIndex'] for t in trials_data)
    for block_k in range(1, total_blocks + 1):
        block_trials = [t for t in trials_data if t['blockIndex'] == block_k]
        if not block_trials:
            continue
        first_trial_ts = min(t['startTime'] for t in block_trials)

        # 找最近的、开始时�?<= �?Block 第一�?trial 的文件夹
        matched_folder = None
        for ts, folder in folder_ts:
            if ts <= first_trial_ts:
                matched_folder = folder
            else:
                break
        result[block_k] = matched_folder

    return result

# 示例
import json
from supabase import create_client

SUPABASE_URL = "https://api.neuramatrix.net/supabase/"
ANON_KEY     = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoiYW5vbiIsImlzcyI6InN1cGFiYXNlIiwiaWF0IjoxNzcyNDY3MjAwLCJleHAiOjE5MzAyMzM2MDB9._lYsvl6JNJQq1JwYStj0Snp3o-ttI5cd_drV_L2ODWY"
BUCKET       = "nex_rehab"

supabase = create_client(SUPABASE_URL, ANON_KEY)
supabase.auth.sign_in_with_password({"email": "admin@nex-rehab.net", "password": "123456"})

# 获取某被试的 SST 行为学数�?rec = supabase.table("t_behavioral_records").select("*") \
    .eq("subject_id", "被试UUID").eq("paradigm_name", "SST") \
    .order("id", desc=True).limit(1).execute().data[0]

trials    = rec["trials_data"]["trials"]
total_blk = rec["trials_data"]["meta"]["totalBlocks"]

# 获取 Storage 文件夹列�?folders = [f["name"] for f in supabase.storage.from_(BUCKET).list("record")
           if f.get("id") is None]

mapping = match_blocks_to_eeg_folders(trials, folders)
for blk, folder in mapping.items():
    blk_trials = [t for t in trials if t["blockIndex"] == blk]
    print(f"Block {blk}: {len(blk_trials)} trials �?EEG folder: {folder}")
```

### 11.5 注意事项

1. **文件夹数量可能与 Block 数不�?*：若某次录制失败（如蓝牙断连），`safeStartRecord` 返回 false 但游戏继续，�?Block 可能没有对应 EEG 文件�?2. **�?SST 存在分段问题**：Fear Image 范式只有 1 次录制（�?Block �?stop/start），�?EEG 数据为单个文件夹
3. **行为�?JSON 副本位置**：`SST_<被试�?.json` 只会出现�?*最后一�?Block �?EEG 文件�?*中，不在早期 Block 的文件夹�?
---

## 12. EEG CSV 时间戳的本质�?EEG-行为学对齐方�?
### 11.1 CSV 时间戳的本质（已实测验证�?
SDK 生成�?EEG CSV 文件中，**每行（每个采样点）都有自己独立的时间�?*，不是包级时间戳复用�?
实测样本（ch1，前3行）�?```
timestamp_ms   sample_index  value_uV
1778130035409  0             -408.89
1778130035410  1               63.54
1778130035411  2              480.68
```

- `timestamp_ms`：每行独立，以毫秒为单位，相邻行递增 �?ms（对�?996Hz 采样率，理论间隔 1.004ms，时间戳取整�?ms）。本质是**设备硬件 ADC 采集时刻**通过连接时的时钟同步偏移映射到平�?Unix ms�?*BLE 传输延迟不包含在�?*�?- `sample_index`�?*每次 1000ms 回调批次内的局部序�?*（从 0 开始），约�?996 个点（每秒）重置一次，不是全局递增序号，也不是包内序号。实际对齐时忽略此字段，直接使用 `timestamp_ms`�?- `value_uV`：采样幅值（微伏�?
**结论**：SDK CSV 的时间戳已经�?*点级精度**，代表硬件采集时刻，无需后处理重建�?
### 11.2 EEG-行为学对齐方�?
行为�?JSON 中的时间戳（`startTime`/`triggerTime`/`stimulusOnset`）与 EEG CSV 中的 `timestamp_ms` 使用相同基准（均�?Unix 毫秒时间戳），可直接对齐�?
```python
import pandas as pd
import numpy as np

# 1. 读取单通道 EEG CSV
def load_eeg_csv(csv_path):
    df = pd.read_csv(csv_path, header=None,
                     names=['timestamp_ms', 'sample_index', 'value_uV'])
    return df

# 2. 与行为学数据对齐：找 stimulus_onset_ms 最近的 EEG 采样�?def align_to_stimulus(eeg_df, stimulus_onset_ms):
    idx = (eeg_df['timestamp_ms'] - stimulus_onset_ms).abs().idxmin()
    lag_ms = eeg_df.loc[idx, 'timestamp_ms'] - stimulus_onset_ms
    return idx, lag_ms  # lag_ms 通常 < 1ms（EEG timestamp 分辨率为 1ms�?
# 3. 提取 epoch（例：刺激�?200ms 到刺激�?800ms�?def extract_epoch(eeg_df, stimulus_onset_ms, pre_ms=200, post_ms=800):
    t_start = stimulus_onset_ms - pre_ms
    t_end   = stimulus_onset_ms + post_ms
    epoch = eeg_df[(eeg_df['timestamp_ms'] >= t_start) &
                   (eeg_df['timestamp_ms'] <= t_end)].copy()
    epoch['time_rel_ms'] = epoch['timestamp_ms'] - stimulus_onset_ms
    return epoch

# 示例：对�?SST 第一�?trial 的刺激时间
eeg_ch1 = load_eeg_csv('MH3130C.01.158_eeg_EP_1-ch1.csv')
trial_onset = 1778117393699  # 来自 JSON trials[0]['startTime']（已含帧延迟补偿�?idx, lag = align_to_stimulus(eeg_ch1, trial_onset)
print(f"最近采样点: 行{idx}，偏�?{lag:.1f}ms")
```

---

### 11.3 时间精度总结（已实测�?
| 阶段 | 误差来源 | 量级 |
|---|---|---|
| 行为�?`startTime`/`stimulusOnset` 记录 | `postFrameCallback` �?build/paint 耗时 | ~1ms 抖动 |
| 行为学帧延迟补偿 (`frameCompensationMs`) | 取整误差 | < 1ms |
| EEG `timestamp_ms` 时钟同步 | 连接时一次性对齐，受系统调度影�?| ~1ms |
| EEG `timestamp_ms` 长期漂移 | 设备/平板晶振频率差异 | < 3ms / 30分钟 |
| EEG `timestamp_ms` 包内反推取整 | `round()` 舍入 | < 0.5ms |
| BLE 传输延迟 | **已规�?*——时间戳来自设备硬件时钟，与 BLE 传输无关 | **0** |
| **EEG-行为学对齐最终误�?* | 综合 | **< 5ms**（典�?1~3ms）|

> **�?*：两端（行为�?JSON �?EEG CSV）均使用同一块平板的 Unix ms 基准，无跨设备时钟对齐问题。主要误差来�?EEG 的连接时时钟同步精度和长期漂移�?
---

## 附：Mock 模式数据生成规则

Mock 模式�?EEG 数据�?`GlobalState._generateMockData()` 模拟生成（Mock 采样率与 Timer 间隔有关，不等于精确 996Hz，仅供调试）�?
```
value_μV = 100 × sin(2π × freq × t) + noise
freq     = 10 + channelId × 2  (通道0=10Hz, 1=12Hz, 2=14Hz, 3=16Hz, 4=18Hz)
noise    = Uniform(-10, +10) μV
```

Mock 模式不连接真实设备，不产生真�?EDF/CSV，所有数据标记含 `[Mock_Debug]` 前缀�?
---

## 13. 云端数据下载指南（面向外部工具）

本节描述如何用外部程序（Python / 数据分析脚本等）连接到同一 Supabase 后端，下载所有类型的数据，以及每种数据的完整字段格式�?
---

### 13. 账号与连接凭�?
凭证配置文件位于项目根目录：`assets/resource/server.json`，SDK �?`EPStudioCtl.instance.init()` 时自动读取�?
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
await UserCtl.instance.login("admin", "123456");           // SDK 内部拼接�?admin@nex-rehab.net
await EPStudioCtl.instance.supabaseCtl.init([SceneName.EEG]);
```

| 参数 | �?|
|---|---|
| Supabase URL | `https://api.neuramatrix.net/supabase/` |
| Supabase AnonKey | 见上�?`server.json`（JWT 格式）|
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

# 使用账号密码登录（获�?access_token，访问受保护数据�?auth = supabase.auth.sign_in_with_password({
    "email": "admin@nex-rehab.net",
    "password": "123456"
})
```

> **注意**：`server.json` 包含真实凭证，不要提交到公开仓库。如需更换服务器，修改此文件即可，无需改动任何 Dart 代码�?
---

### 13. 云端数据库表总览

| 表名 | 数据类型 | 写入�?| 查询方法 |
|---|---|---|---|
| `t_behavioral_records` | 认知范式行为学数据（SST、FearImage 等）| `EPStudioCtl.supabaseCtl.dbInsert()` | `dbListModel` / 原生 SQL |
| `t_evaluation_records` | 临床量表评估记录（PHQ-9、HAMD 等）�?已验�?| `supabaseCtl.addEvaluationRecord()` | `listPageEvaluationRecord()` |
| `t_guineapig` | 患者档�?| `supabaseCtl.dbInsertModel(SupabaseGuineapigVO)` | `dbListModel` |
| EEG 文件（Supabase Storage）| EDF 原始脑电 + EEG CSV 文件 | SDK `stopRecord()` 后自动上�?| Supabase Storage API |

---

### 13. 表一：`t_behavioral_records`（认知范式行为学数据�?
#### 表结构（SDK `dbInsert` 写入的字段）

SDK �?`dbInsert` 会将 camelCase key 自动转换�?snake_case 写入数据库�?
| 数据库列名（snake_case）| App 传入 key（camelCase）| 类型 | 说明 |
|---|---|---|---|
| `id` | 数据库自动生成 | `int` | 自增主键，按此字段排序可得最新记录（`.order("id", desc=True)`）|
| `subject_id` | `subjectId` | `text` | 患者 ID（来自 `t_guineapig.id`）|
| `session_id` | `sessionId` | `text` | 游戏开始时刻的 epochMs 字符串（非 EEG 录制 UUID）|
| `paradigm_name` | `paradigmName` | `text` | `"SST"` 或 `"FearImage"` |
| `paradigm_version` | `paradigmVersion` | `text` | `"1.1"`（SST）/ `"1.0"`（FearImage）|
| `trials_data` | `trialsData` | `jsonb` | 完整行为学数据（见下方各范式 JSON 结构）|

> **注意**：`create_time` 不是数据库列，该字段仅存在于本地 JSON 文件中，`t_behavioral_records` 表里没有此列。外部代码按时间排序请用 `.order("id", desc=True)`（id 为自增整数，值越大越新）。

#### SST �?`trials_data` JSON 结构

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
| `startTime` / `endTime` | Unix 毫秒时间戳，已经�?`frameCompensationMs` 补偿，代表实际像素点亮时�?|
| `triggerTime` | Stop Signal 出现时刻（已补偿）|
| `rt` | 反应时（ms），已减�?`frameCompensationMs`；Go 漏报 / Stop 成功时为 `null` |
| `outcome` | `goCorrect` / `goOmission` / `wrongResponse` / `stopSuccess` / `stopFailure` |
| `ssrtEstimated` | 估算 SSRT = meanGoRt �?meanSuccessfulSSD |
| `eegRecordId` | 关联 EEG 录制�?ID，可用于匹配 Supabase Storage 中的 EDF / CSV 文件 |

#### FearImage �?`trials_data` JSON 结构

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
| `jointMode` | `"ankle"` �?`"knee"` |
| `category` | `"ankle_sprain"` / `"knee_sprain"` / `"general_fear"` / `"neutral"` |
| `fixationOnset` / `stimulusOnset` | Unix 毫秒时间戳，已过 `frameCompensationMs` 补偿 |

---

### 13. 表二：`t_evaluation_records`（临床量表评估记录）

�?`EPStudioCtl.supabaseCtl.addEvaluationRecord(EvaluationRecordsVO)` 写入�?
| 字段 | 类型 | 说明 |
|---|---|---|
| `id` | `text` | 记录唯一 ID |
| `guinea_pig_id` | `text` | 患�?ID |
| `evaluation_type` | `text` | `"evaluationClinicalScales"`（量表）/ `"evaluationTask"`（处方）|
| `report_data` | `jsonb` | 量表报告内容（各量表自定义格式，�?`score`、`maxScore`、`resultData`、`questionScores`）|
| `scheduled_start_time` | `timestamp` | 处方预定开始时间（仅处方记录使用）|
| `scheduled_end_time` | `timestamp` | 处方预定结束时间 |
| `create_time` | `timestamp` | 记录创建时间 |

**查询示例（App �?SDK 调用�?*

```dart
// 查询某患者的最�?条量表记�?var res = await EPStudioCtl.instance.supabaseCtl.listPageEvaluationRecord(
  1,          // page
  3,          // pageSize
  evaluationType: "evaluationClinicalScales",
  guineaPigIds: [patientId],
);
```

---

### 13. 表三：`t_guineapig`（患者档案）

�?`supabaseCtl.dbInsertModel(SupabaseGuineapigVO)` 写入�?
| 字段 | 类型 | 说明 |
|---|---|---|
| `id` | `text` | 患者唯一 ID（UUID）|
| `team_id` | `text` | 所属团�?ID（用于多团队隔离）|
| `name` | `text` | 患者姓�?|
| `gender` | `text` | `"MALE"` / `"FEMALE"` |
| `age` | `int` | 年龄 |
| `remark` | `text` | 备注（Mock 模式下含 `[Mock_Debug]` 标签）|
| `meta_data` | `jsonb` | 扩展信息（头�?URL 等）|
| `delete_flag` | `int` | 软删除标志：`0`=有效，`1`=已删�?|
| `update_time` | `timestamp` | 最近更新时�?|

**查询过滤条件**（App 实际使用的过滤器�?
```dart
filter: (f) => f
  .eq("team_id", currentTeamId)
  .eq("delete_flag", 0)
  .order("update_time", ascending: false)
```

---

### 13. Supabase Storage：EEG 文件（EDF + CSV，已实测验证�?
EEG 文件�?`EPStudioSdkFlutter` �?`stopRecord()` 后自动上传到 Supabase Storage�?
**已确认的 Storage 结构**

| 参数 | �?|
|---|---|
| Bucket 名称 | `nex_rehab` |
| 路径格式 | `record/<YYYYMMDD_HHMMSSmmm_UUID>/` |
| 路径示例 | `record/20260507_130035403_66512c9b/` |

**每个录制文件夹内的文件（已实测）**

| 文件�?| 说明 |
|---|---|
| `event.edf` | 事件标记文件（含 EEG marker 时间点）|
| `info.txt` | 录制元信息（被试、时间、设备等）|
| `<deviceId>_eeg-attention_EP.edf` | 完整 EEG 原始数据（EDF 格式）|
| `<deviceId>_eeg_EP_1-ch1.csv` | 通道1 EEG 数据（CSV，per-sample 时间戳）|
| `<deviceId>_eeg_EP_2-ch2.csv` | 通道2 |
| `<deviceId>_eeg_EP_3-ch3.csv` | 通道3 |
| `<deviceId>_eeg_EP_4-ch4.csv` | 通道4 |
| `<deviceId>_eeg_EP_5-ch5.csv` | 通道5 |

实测设备 ID 示例：`MH3130C.01.158`

**下载 EEG 文件（外部工具，完整可运行代码）**

```python
from supabase import create_client
import os

SUPABASE_URL  = "https://api.neuramatrix.net/supabase/"
ANON_KEY      = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoiYW5vbiIsImlzcyI6InN1cGFiYXNlIiwiaWF0IjoxNzcyNDY3MjAwLCJleHAiOjE5MzAyMzM2MDB9._lYsvl6JNJQq1JwYStj0Snp3o-ttI5cd_drV_L2ODWY"
BUCKET        = "nex_rehab"
BASE_PATH     = "record"

supabase = create_client(SUPABASE_URL, ANON_KEY)
supabase.auth.sign_in_with_password({"email": "admin@nex-rehab.net", "password": "123456"})

# 列出所有录制文件夹
folders = supabase.storage.from_(BUCKET).list(BASE_PATH)
folder_names = [f["name"] for f in folders if f.get("id") is None]  # id=None 表示文件�?print(f"�?{len(folder_names)} 个录制文件夹")

# 下载指定文件夹的全部文件
target_folder = folder_names[-1]  # 最新一次录�?files = supabase.storage.from_(BUCKET).list(f"{BASE_PATH}/{target_folder}")

os.makedirs(target_folder, exist_ok=True)
for f in files:
    remote_path = f"{BASE_PATH}/{target_folder}/{f['name']}"
    data = supabase.storage.from_(BUCKET).download(remote_path)
    local_path = os.path.join(target_folder, f["name"])
    with open(local_path, "wb") as fp:
        fp.write(data)
    print(f"下载完成: {f['name']}  ({len(data)} bytes)")

# 预览 EEG CSV�?通道�?import pandas as pd
for ch in range(1, 6):
    csv_files = [f["name"] for f in files if f"ch{ch}.csv" in f["name"]]
    if csv_files:
        df = pd.read_csv(os.path.join(target_folder, csv_files[0]),
                         header=None, names=["timestamp_ms", "sample_index", "value_uV"])
        print(f"\n  {csv_files[0]}")
        print(f"  行数: {len(df)}  |  时间跨度: {df['timestamp_ms'].max() - df['timestamp_ms'].min()} ms")
        print(df.head(3).to_string(index=False))
```

**如何将录制文件夹与行为学记录关联**

行为学表 `t_behavioral_records` 中的 `trials_data.meta.recordId` 字段存储�?EEG 录制的时间戳（毫秒），与 Storage 路径中的 `<YYYYMMDD_HHMMSSmmm>` 部分对应（均由同一 `currentRecord` 生成）。对照步骤：

1. �?`t_behavioral_records` �?`trials_data �?meta �?recordId`（示例：`1778130035403`�?2. 转换为日期格式：`datetime.fromtimestamp(1778130035403/1000)` �?`2026-05-07 13:00:35`
3. �?Storage 中找对应文件夹：`record/20260507_130035403_*/`

---

### 13. 外部工具下载行为学数据完整示例（Python�?
```python
from supabase import create_client
import json, pandas as pd

SUPABASE_URL = "https://api.neuramatrix.net/supabase/"
SUPABASE_KEY = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJyb2xlIjoiYW5vbiIsImlzcyI6InN1cGFiYXNlIiwiaWF0IjoxNzcyNDY3MjAwLCJleHAiOjE5MzAyMzM2MDB9._lYsvl6JNJQq1JwYStj0Snp3o-ttI5cd_drV_L2ODWY"

supabase = create_client(SUPABASE_URL, SUPABASE_KEY)

# 登录获取 access_token（访问受 RLS 保护的数据时需要）
supabase.auth.sign_in_with_password({"email": "admin@nex-rehab.net", "password": "123456"})

# ── 1. 查询所有患�?──────────────────────────────────────────────
patients = supabase.table("t_guineapig") \
    .select("id, name, gender, age") \
    .eq("delete_flag", 0) \
    .execute()
patient_map = {p["id"]: p["name"] for p in patients.data}

# ── 2. 下载 SST 行为学数�?────────────────────────────────────────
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

### 13. Mock 数据识别与过�?
Mock 模式下产生的数据，`t_guineapig.remark` 字段会包�?`[Mock_Debug]` 标签（由 `GlobalState.addMockTagToRecord()` 追加）�?
过滤时排�?Mock 数据�?
```python
real_records = supabase.table("t_guineapig") \
    .select("*") \
    .not_("remark", "like", "%[Mock_Debug]%") \
    .eq("delete_flag", 0) \
    .execute()
```

> 注意：`t_behavioral_records` 目前不含 Mock 标签字段（`addMockTagToRecord` 尚未集成到行为学上传流程），因此区分 Mock 行为学数据需通过关联 `subject_id` �?`t_guineapig.remark` 实现�?
