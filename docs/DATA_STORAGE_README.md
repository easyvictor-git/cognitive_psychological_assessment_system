# 数据存储架构说明（面向 Agent / 研究者）

> **报告读数**：任务结束页综合报告读取同目录行为 JSON + EEG CSV，见 [PARADIGM_REPORT_README.md](PARADIGM_REPORT_README.md)。
> **数据管理**：本地会话浏览与导出见 [SESSION_DATA_MANAGER_README.md](SESSION_DATA_MANAGER_README.md)。

> 本文档描述 App 在真实蓝牙与 Mock 模式下：本地保存什么、云端上传什么、格式是什么，以及 EEG 与行为学如何对齐。  
> Trial 级对齐与 `event.edf` 说明见 [EEG_TRIAL_ALIGNMENT_README.md](EEG_TRIAL_ALIGNMENT_README.md)。

---

## 目录

1. [两种蓝牙模式的区别](#1-两种蓝牙模式的区别)
2. [本地存储体系总览](#2-本地存储体系总览)
3. [EEG 原始数据（SDK 录制目录）](#3-eeg-原始数据sdk-录制目录)
4. [EEG CSV 文件（SDK 生成）](#4-eeg-csv-文件sdk-生成)
5. [行为学数据——应用文档目录](#5-行为学数据应用文档目录)
6. [行为学数据——录制目录副本](#6-行为学数据录制目录副本)
7. [云端上传：Supabase 表结构](#7-云端上传supabase-表结构)
8. [任务参数本地持久化](#8-任务参数本地持久化)
9. [各范式数据字段格式](#9-各范式数据字段格式)
10. [数据流时序图](#10-数据流时序图)
11. [多 Block 与 EEG 文件夹索引](#11-多-block-与-eeg-文件夹索引)
12. [EEG CSV 时间戳与行为学对齐](#12-eeg-csv-时间戳与行为学对齐)
13. [云端数据下载（外部工具）](#13-云端数据下载外部工具)

---

## 1. 两种蓝牙模式的区别

| 维度 | 真实蓝牙模式 | 虚拟调试模式（Mock Mode）|
|---|---|---|
| 开启方式 | Task Settings → 关闭 Mock Mode | Task Settings → 开启 Mock Mode |
| 设备 MAC | 真实硬件地址 | `00:11:22:33:44:55` |
| 设备名 | 真实固件名 | `Mock_EEG_Band` |
| 信号来源 | 蓝牙硬件 BLE | App 内正弦波 + 噪声 |
| 采样率 | 硬件决定（实测约 996 Hz）| Mock，仅供调试 |
| 通道数 | 实测 5 通道 | 5 通道 |
| EDF / CSV | 真实脑电 | Mock 数据 |
| 云端标签 | 无 | `[Mock_Debug]`（若接入 remark）|
| 行为学 JSON | 相同格式 | 相同格式 |

---

## 2. 本地存储体系总览

```
[应用 Documents]/
├── sst_behavioral_records/<epochMs>.json
├── fear_image_records/<epochMs>.json
├── …（其它范式 *_behavioral_records/）
├── eeg_session_index/<sessionId>.json   ← 数据管理用 EEG 路径索引
└── session_exports/…                   ← 用户导出的数据包

[SDK 录制目录]/  ← GlobalStates.instance.currentRecord?.storagePath
├── info.txt                          ← SDK；范式可追加 PARADIGM_EEG_* 行（会上传）
├── event.edf                         ← SDK 系统事件（非 trial ERP 主索引）
├── paradigm_eeg_block.json           ← 应用写入（多 Block 时；本地备份）
├── paradigm_eeg_session.json           ← 最后一格写入（会话汇总）
├── <deviceId>_eeg-attention_EP.edf
├── <deviceId>_eeg_EP_1-ch1.csv … ch5
├── SST_<被试姓名>.json                 ← 行为学副本（多 Block 时通常在最后一格）
└── FearImage_<关节>_<被试姓名>.json

云端 Storage（Bucket: nex_rehab）：
record/<YYYYMMDD_HHMMSSmmm_UUID>/
  ├── info.txt
  ├── event.edf
  ├── *.edf
  └── *_eeg_EP_*-ch*.csv
```

---

## 3. EEG 原始数据（SDK 录制目录）

由 `EPStudioSdkFlutter.instance.startRecord()` / `stopRecord()` 控制。

```dart
GlobalStates.instance.currentRecord?.storagePath
```

- **格式**：EDF（European Data Format）
- **内容**：SDK 内部生成，范式层不直接改写 EDF 字节
- **上传**：`stopRecord()` 后由 SDK/CTL 扫描并上传至 Supabase Storage

---

## 4. EEG CSV 文件（SDK 生成）

CSV 由 **SDK 自动生成并上传**（`CsvEegRecorder` 并行写入的 CSV 须与 SDK 命名规则一致，见 `lib/Common/Utils/csv_eeg_recorder.dart`）。

### 命名规则

```
<deviceId>_eeg_EP_<N>-ch<N>.csv
```

示例：`MH3130C.01.158_eeg_EP_1-ch1.csv` … `ch5`

### 格式（无表头，每行 3 列）

```
timestamp_ms , sample_index , value_μV
```

| 列 | 说明 |
|---|---|
| `timestamp_ms` | 每采样点 Unix 毫秒（硬件时钟映射，对齐用此列）|
| `sample_index` | 批次内局部序号，对齐时可忽略 |
| `value_μV` | 幅值（微伏）|

### 上传

- Bucket：`nex_rehab`
- 路径：`record/<folder>/`（`folder` = `YYYYMMDD_HHMMSSmmm_UUID` 片段）

---

## 5. 行为学数据——应用文档目录

每个范式独立目录：`Documents/<paradigm>_behavioral_records/<epochMs>.json`

- `sync_status`：`0` 未同步，`1` 已同步云端
- `cloud_table`：一般为 `t_behavioral_records`

### 5.1 SST

目录：`sst_behavioral_records/<id>.json`

单试次 `trial_data[]` 关键字段：

| 字段 | 说明 |
|---|---|
| `trialIndex` / `blockIndex` | 试次 / Block 序号 |
| `condition` | `Go` \| `Stop` |
| `startTime` | 刺激 onset（epoch ms，已帧补偿）|
| `triggerTime` | Stop 信号 onset；Go 试次等于 `startTime` |
| `rt` | 反应时（ms，已补偿）；未反应为 null |
| `outcome` | `goCorrect` \| `goOmission` \| … |

详见 [SST_TRIAL_README.md](SST_TRIAL_README.md)。

### 5.2 FearImage

目录：`fear_image_records/<id>.json`

| 字段 | 说明 |
|---|---|
| `fixationOnset` / `stimulusOnset` | 注视点 / 图片 onset（epoch ms，已补偿）|
| `category` | `jointFear` \| `generalFear` \| `neutral` |

---

## 6. 行为学数据——录制目录副本

任务结束时写入 **当前** `storagePath`（`stopRecord` 前捕获路径）。

| 范式 | 文件名 |
|---|---|
| SST | `SST_<被试姓名>.json` |
| FearImage | `FearImage_<ankle\|knee>_<被试姓名>.json` |

用于与当次 EEG 文件夹一起做离线对齐。多 Block SST 时，完整行为学仍以 `Documents/sst_behavioral_records/` 与云端 `t_behavioral_records` 为准；最后一格录制目录另有 `paradigm_eeg_session.json`。

---

## 7. 云端上传：Supabase 表结构

### 7.1 行为学 `t_behavioral_records`

由 `SSTBehaviorController.uploadToCloud` 等通过 `EPStudioCtl.instance.supabaseCtl.dbInsert` 写入。

| 字段 | 说明 |
|---|---|
| `subject_id` | 被试 UUID |
| `session_id` | 游戏开始 epochMs 字符串 |
| `paradigm_name` | 如 `SST`、`FearImage` |
| `paradigm_version` | 如 `1.1` |
| `trials_data` | JSON：`summary`、`trials`、`meta` |

`trials_data.meta` 可含：

- `eegSessionId`、`eegTotalBlocks`
- `eegBlockManifests[]`（多 Block 时各 Storage 文件夹索引）

### 7.2 EEG 文件（Storage）

- 上传方：SDK `stopRecord` 后自动（`epstudio_server_flutter` → `record/<folder>/`）
- 前端范式层 **不直接** 调用 Storage API 上传 EDF/CSV

### 7.3 EEG 数据记录表

本地/SDK 侧 `t_data_record` 等由 CTL 维护；与 Storage 路径 `record.folder` 关联。详见 SDK/CTL 文档。

---

## 8. 任务参数本地持久化

| 存储 | Key 示例 | API |
|---|---|---|
| 范式参数 | `sst_params`、`fear_image_params` | `GlobalState.saveGameParams` / `loadGameParams` |
| 通用 | `common_params` | 是否出报告等 |
| 设备 | `common_params_deviceId` | 上次连接 MAC |

`GlobalState.fromSetting`：`true` 仅配置预览，`false` 正式评估。

---

## 9. 各范式数据字段格式

- **SST**：见 §5.1、[SST_TRIAL_README.md](SST_TRIAL_README.md)
- **FearImage**：见 §5.2
- **新建范式**：在 `lib/Controller/*_behavior_controller.dart` 定义 `TrialData` + `ReportData`

---

## 10. 数据流时序图

```
用户完成范式
  ├─ 捕获 storagePath（stop 前）
  ├─ CsvEegRecorder.stop()（若在跑）
  ├─ EPStudioSdkFlutter.stopRecord() → SDK 上传 EDF/CSV/info.txt
  ├─ Controller.saveToLocal() → Documents/<paradigm>_records/
  ├─ Controller.saveToRecordingFolder() → 录制目录副本 JSON
  └─ Controller.uploadToCloud() → t_behavioral_records
```

Trial 时间戳在 GameEngine 循环中写入内存，结束游戏时一次性生成 `trial_data`。

---

## 11. 多 Block 与 EEG 文件夹索引

SST 等范式可在 Block 间 `stopRecord` → `startRecord`，云端产生 **N 个** `record/<folder>/`。

| 数据 | 数量 |
|---|---|
| 行为学 JSON | 1 份（含全部 trial，`blockIndex` 区分）|
| EEG Storage 文件夹 | N 个 |

应用层（`ParadigmEegSessionTracker`）在每个 Block **停止录制前** 写入：

1. `paradigm_eeg_block.json`（本地可读）
2. `info.txt` 追加：`PARADIGM_EEG_BLOCK_JSON: {...}`（**随 SDK 上传**）
3. 结束时最后一格：`paradigm_eeg_session.json` + `PARADIGM_EEG_SESSION_JSON` in `info.txt`
4. 云端行为学 `meta.eegBlockManifests`

通过 `sessionId` + `blockIndex` + `storageFolder` 关联同一次测评的多个文件夹。  
详见 [EEG_TRIAL_ALIGNMENT_README.md](EEG_TRIAL_ALIGNMENT_README.md) §4。

---

## 12. EEG CSV 时间戳与行为学对齐

### 12.1 原则

- **不用** 范式层 `event.edf` trial 码做 ERP 主索引（见 [EEG_TRIAL_ALIGNMENT_README.md](EEG_TRIAL_ALIGNMENT_README.md)）
- 行为学 JSON 的 `startTime` / `stimulusOnset` 与 CSV 的 `timestamp_ms` 均为 **Unix ms**，可直接 `nearest` 对齐

### 12.2 Python 示例

```python
import pandas as pd

def load_eeg_csv(path):
    return pd.read_csv(path, header=None,
                     names=['timestamp_ms', 'sample_index', 'value_uV'])

def align_to_stimulus(eeg_df, onset_ms):
    idx = (eeg_df['timestamp_ms'] - onset_ms).abs().idxmin()
    lag = eeg_df.loc[idx, 'timestamp_ms'] - onset_ms
    return idx, lag

def extract_epoch(eeg_df, onset_ms, pre_ms=200, post_ms=800):
    t0, t1 = onset_ms - pre_ms, onset_ms + post_ms
    seg = eeg_df[(eeg_df['timestamp_ms'] >= t0) & (eeg_df['timestamp_ms'] <= t1)].copy()
    seg['time_rel_ms'] = seg['timestamp_ms'] - onset_ms
    return seg

# trial_onset 来自 JSON trials[i]['startTime']（已含帧补偿）
```

### 12.3 精度（实测）

| 环节 | 典型误差 |
|---|---|
| 行为学 onset（postFrameCallback + 补偿）| ~1–2 ms |
| EEG `timestamp_ms` | ~1 ms 量级 |
| **综合对齐** | **< 5 ms**（常见 1–3 ms）|

---

## 13. 云端数据下载（外部工具）

### 凭证

`assets/resource/server.json`：`supabaseUrl`、`supabaseAnonKey`、`teamId`（如 `nex_rehab`）。

### Storage 路径

```
record/<YYYYMMDD_HHMMSSmmm_UUID>/
```

### 行为学

```python
# 表名以实际 Supabase 为准，常为 t_behavioral_records
records = supabase.table("t_behavioral_records") \
    .select("*") \
    .eq("paradigm_name", "SST") \
    .execute()
```

`trials_data.meta.eegBlockManifests` 列出各 Block 的 `storageFolder`，用于匹配 EEG 目录。

---

## 附：Mock 模式

Mock EEG 由 `GlobalState` 生成，**不等于** 真实 996 Hz；仅用于 UI/流程调试。行为学格式与真实模式相同。

---

## 相关文档

| 文档 | 内容 |
|---|---|
| [PARADIGM_COPY_CHECKLIST.md](PARADIGM_COPY_CHECKLIST.md) | 新范式复制一页清单 |
| [EEG_TRIAL_ALIGNMENT_README.md](EEG_TRIAL_ALIGNMENT_README.md) | JSON+CSV 对齐、多 Block 索引 |
| [SST_TRIAL_README.md](SST_TRIAL_README.md) | SST trial 时序与补偿 |
