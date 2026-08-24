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

### 5.3 PAL（schema 3）

目录：`pal_behavioral_records/<id>.json`

| 顶层字段 | 说明 |
|---|---|
| `summary` | 首次记忆、原始总错误、阶段呈现总数、完成阶段、最高负荷、平均达标尝试 |
| `stage_attempt_data[]` | 每次整阶段学习—回忆循环；含完整布局、编码事件和重学结局 |
| `trial_data[]` | 每个中央提示一行；含图形、正确位置、选择位置及 EEG onset |

PAL 2.1 的云端 `trialsData` 同步包含 `summary`、`stageAttempts`、`trials`；详情见 [PAL_TRIAL_README.md](PAL_TRIAL_README.md)。

### 5.4 ERP/复现字段升级（2026-08-19）

以下字段同时进入应用文档目录 JSON、EEG 录制目录副本和云端 `trialsData`。历史记录读取器对旧 schema 使用空值或 `legacy_unknown`，不会把估算值伪装成实测值。

| 范式 | 版本 / schema | 新增的最小分析单元与关键字段 |
|---|---|---|
| Stroop | 2.0 / 2 | 实际 `stimulusOffset`、`stimulusOffsetSource`、`actualStimulusDurationMs`、`outcomeLabel`、`phaseMarkers`；RT 汇总只纳入正确反应 |
| N-back | 2.0 / 2 | `segmentIndex`、`positionInSegment`、`lureType`/`lureDistance`、hit/miss/FA/CR、实际 SOA；按键不再提前结束试次 |
| PAL | 2.1 / 3 | 完整盒位布局、每个图案的可视参数、编码顺序/回忆顺序、实际绘制确认、阶段 retry/discontinue 结局 |
| WCST | 2.0 / 2 | 实际反馈 onset/offset、规则切换前后、类别与连续正确状态、反应卡/参照卡属性、全部匹配维度、`deckSeed` |
| MOT | 2.0 / 2 | 每 50 ms 保存一次归一化球位置与速度；同时保存 play area、physics version 和 seed |
| SWM | 2.2 / 2 | 每题保存实际箱位、ARGB 颜色、代币箱序列、逐次触摸、每轮搜索首箱、within/between/double/total errors 与实际阶段 onset |
| RVP | 2.1 / 3 | **每个实际呈现数字一行**；含段内位置、完整三数字窗、可计分标记、计划/实际 SOA、digit onset/offset、目标锚点、hit/miss/FA/CR/premature 和响应列表 |
| Raven | 2.1.0 / 3 | 每题保存完整 `itemSpecification`（矩阵格、选项、规则、答案）；ERP 默认锁定矩阵 `stimulusOnset` |
| Go/No-Go | 2.0 / 2 | 固定 onset 间隔；实际刺激 onset/offset、实际可见时长、Go/No-Go 显式结局、反应数、计划/实际 SOA、阶段 markers 与 schedule seed |
| CGT | 2.1 / 3 | 颜色决策、逐档下注与结果阶段 onset；8×9 区块、token box、概率/下注/积分上下文、区块低积分终止记录与全部 phase markers |

`phaseMarkers[]` 的统一结构为 `{phase, onsetMs, meta?}`。`onsetMs` 是 Unix epoch 毫秒；`meta` 保存该事件发生时的条件快照，不能用 session 结束时的最终状态反推。

---

## 6. 行为学数据——录制目录副本（仅本地）

任务结束时，在 **`safeStopRecord()` 之后** 写入当次捕获的 `storagePath`（路径在 stop 前读取）。

| 范式 | 文件名模式 |
|---|---|
| SST | `SST_<被试姓名>.json` |
| FearImage | `FearImage_<ankle\|knee>_<被试姓名>.json` |
| Stroop / N-back / WCST / MOT / … | `<PARADIGM>_<被试姓名>.json`（如 `STROOP_张三.json`） |
| EEG 基线 | `<paradigmCode>_<被试姓名>.json`（如 `EEG_EyesClosed_张三.json`） |
| 眼电校准 | `EOG_CALIB_<被试姓名>.json` |

**云端不会自动包含这些 JSON**：SDK 在 `stopRecord()` 时扫描并上传录制目录内已有文件；行为学副本与会话汇总写在 stop **之后**，仅供平板本地离线对齐。

多 Block 时：

- 完整行为学 + 云端索引：`Documents/<paradigm>_behavioral_records/` 与 `t_behavioral_records.trials_data`
- 每个 Block 的 `paradigm_eeg_block.json` / `info.txt` 中 `PARADIGM_EEG_BLOCK_JSON`（stop **前** 写入）**会**上传
- `paradigm_eeg_session.json`（stop **后** 写入）**仅本地**

---

## 7. 云端上传：Supabase 表结构

### 7.1 行为学 `t_behavioral_records`

由各范式 `*BehaviorController.uploadToCloud` 通过 `EPStudioCtl.instance.supabaseCtl.dbInsert` 写入（camelCase → snake_case）。

| 字段 | 说明 |
|---|---|
| `subject_id` | 被试 UUID |
| `session_id` | 游戏开始 epochMs 字符串 |
| `paradigm_name` | **大小写敏感**，见下表 |
| `paradigm_version` | 如 `1.1`、`2.0`、`2.1` |
| `trials_data` | JSON；**公共键**为 `meta` + 试次数组，汇总键因范式而异 |

#### `paradigm_name` 取值（下载端必须精确匹配）

| `paradigm_name` | 本地目录 |
|---|---|
| `SST` | `sst_behavioral_records` |
| `FearImage` | `fear_image_records`（云端大小写为 `FearImage`，不是 `FEARIMAGE`） |
| `STROOP` | `stroop_behavioral_records` |
| `NBACK` | `nback_behavioral_records` |
| `GONOGO` | `gonogo_behavioral_records` |
| `WCST` | `wcst_behavioral_records` |
| `CGT` | `cgt_behavioral_records` |
| `RVP` | `rvp_behavioral_records` |
| `PAL` | `pal_behavioral_records` |
| `MOT` | `mot_behavioral_records` |
| `SWM` | `swm_behavioral_records` |
| `RAVEN` | `raven_behavioral_records` |
| `EOG_CALIB` | `eog_calib_behavioral_records` |
| `FLANKER` / `DMS` / `DOTPROBE` / `IGT` / `TMT` / `RT` / `SOC` / `MOTOR` | 对应 `*_behavioral_records` |
| `EEG_EyesClosed` / `EEG_EyesOpen` / `EEG_CornerSaccade` | `eeg_baseline_records`（云端 `paradigm_name` 为三选一，不是 `EEGBASELINE`） |

当前主要范式的 `paradigm_version`（写入云端，脚本可用于校验）：

| 范式 | `paradigm_version` | `trials_data.meta.schemaVersion` |
|---|---|---|
| SST | `1.1` | — |
| FearImage | `1.0` | — |
| Stroop / N-back / GoNoGo / WCST / MOT | `2.0` | `2` |
| PAL / RVP / CGT / Raven | `2.1` / `2.1.0` | `3` |
| SWM | `2.2` | `2` |
| EOG_CALIB | `1.0.0` | `1` |
| EEG 基线 | `1.0` | — |

#### `trials_data` 形态（不要假定全是 SST 的 `summary`）

| 范式族 | 典型键 |
|---|---|
| SST | `summary` + `trials` + `meta` |
| Stroop / N-back / GoNoGo | `summaryByCondition` + `trials` + `meta` |
| MOT | `summaryByLoad` + `trials` + `meta` |
| PAL | `summary` + `stageAttempts` + `trials` + `meta` |
| SWM | `summary` + `trials` + `meta` |
| RVP / Raven / 多数 1.x | 多为 `trials` + `meta`（汇总进 `meta`） |
| EEG 基线 | `segments` + `meta`（**不是** `trials`） |
| EOG_CALIB | `segments` + `phaseMarkers` + `meta` |

`trials_data.meta` 可含：

- `startTime` / `endTime`（Unix ms）
- `eegSessionId`、`eegTotalBlocks`
- `eegBlockManifests[]`（各 Block 的 `storageFolder` / `cloudStoragePrefix`；**云端匹配 EEG 的首选依据**）

PAL 2.1 额外写入：`summary`、`stageAttempts[]`、`trials[]`。

### 7.2 EEG 文件（Storage）

- Bucket 名 = `server.json` 的 `teamId`（如 `nex_rehab`）
- 对象前缀：`record/<folder>/`，其中 `folder` = `yyyyMMdd_HHmmssSSS_<uuid8>`（SDK `startRecord()` 生成）
- 上传方：SDK `stopRecord` 成功后由 `data_record_service` 排队上传（`uploadDir = record/<folder>`）
- 范式层 **不直接** 调用 Storage API 上传 EDF/CSV

### 7.3 EEG 数据记录表（备用索引）

云端/SDK 同步表（脚本在缺少 `eegBlockManifests` 时可回退）：

| 表 | 关键字段 |
|---|---|
| `t_data_record` | `id`, `folder`（= Storage folder 名）, `guinea_pig_id`, `create_time`, `team_id` |
| `t_data_record_detail` | `record_id`, `file_path`（文件名）, `file_type`, `data_type` |

`folder` 与 `eegBlockManifests[].storageFolder` 一致。详见 [CLOUD_DATA_DOWNLOAD.md](CLOUD_DATA_DOWNLOAD.md) §7。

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

## 13. 云端数据下载（外部脚本）

**完整拉取协议（推荐脚本作者阅读）**：[CLOUD_DATA_DOWNLOAD.md](CLOUD_DATA_DOWNLOAD.md)

### 要点摘要

| 项 | 说明 |
|---|---|
| 凭证 | `assets/resource/server.json` → `supabaseUrl`, `supabaseAnonKey`, `teamId` |
| 行为学 | 表 `t_behavioral_records`；载荷在 `trials_data`（**不是** Storage 里的 `*_姓名.json`） |
| EEG | Bucket `<teamId>`，路径 `record/<storageFolder>/` |
| 关联键 | **优先** `trials_data.meta.eegBlockManifests[].storageFolder`；回退 `t_data_record.folder` + 被试/时间 |
| 范式名 | 大小写敏感：`FearImage`、`EOG_CALIB`、`EEG_EyesClosed` 等，见 CLOUD 文档 §4 |

### 最小查询示例

```python
rows = (
    supabase.table("t_behavioral_records")
    .select("*")
    .eq("paradigm_name", "STROOP")
    .eq("delete_flag", 0)
    .execute()
)
manifests = rows.data[0]["trials_data"]["meta"]["eegBlockManifests"]
```

### 旧脚本迁移

暑研 `py_matlab` 仓中的 `download_data.py`（仅 SST）/ `download_data_v2.py` 若失效，常见原因是：未处理 `summaryByCondition` / `stageAttempts`、仍从 Storage 找行为 JSON、或 `paradigm_name` 大小写不匹配。对照 [CLOUD_DATA_DOWNLOAD.md §9](CLOUD_DATA_DOWNLOAD.md#9-与旧脚本的差异迁移检查清单)。

---

## 附：Mock 模式

Mock EEG 由 `GlobalState` 生成，**不等于** 真实 996 Hz；仅用于 UI/流程调试。行为学格式与真实模式相同。

---

## 相关文档

| 文档 | 内容 |
|---|---|
| [PARADIGM_COPY_CHECKLIST.md](PARADIGM_COPY_CHECKLIST.md) | 新范式复制一页清单 |
| [EEG_TRIAL_ALIGNMENT_README.md](EEG_TRIAL_ALIGNMENT_README.md) | JSON+CSV 对齐、多 Block 索引 |
| [CLOUD_DATA_DOWNLOAD.md](CLOUD_DATA_DOWNLOAD.md) | 云端批处理拉取协议（脚本） |
| [SST_TRIAL_README.md](SST_TRIAL_README.md) | SST trial 时序与补偿 |
