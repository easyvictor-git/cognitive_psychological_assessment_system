# Trial 级 EEG 对齐说明（JSON + CSV，非 event.edf）

> **综合报告如何消费对齐后的 CSV**：[PARADIGM_REPORT_README.md](PARADIGM_REPORT_README.md)

> 面向 Agent / 数据分析：说明本 App 如何将认知范式试次与脑电对齐，以及为何**不依赖** SDK `event.edf` 做 trial ERP。

---

## 1. 推荐路径（已实现、已实测）

```
范式 GameEngine
  ├─ addPostFrameCallback → DateTime.now()  （刺激/Stop onset，内存）
  ├─ 导出 JSON：startTime / triggerTime / rt （+frameCompensationMs）
  └─ RecordManager.safeStartRecord → SDK 写 EEG CSV（每行 timestamp_ms）

分析脚本
  └─ align(JSON.startTime, CSV.timestamp_ms) → extract_epoch
```

| 数据源 | 关键字段 | 时间基准 |
|--------|----------|----------|
| 行为学 JSON | `startTime`, `triggerTime`, `rt` | 平板 Unix ms，已帧补偿 |
| EEG CSV | `timestamp_ms` | 设备 ADC → Unix ms（不含 BLE 延迟）|
| 会话边界 | `safeStartRecord` / `safeStopRecord` | 控制录制文件夹起止 |

范式实现细节：`SST_TRIAL_README.md` §4、§8.1；`MOT_TRIAL_README.md` §5–§6。存储路径：`DATA_STORAGE_README.md` §12。

---

## 2. `event.edf` 是什么、为何不用于 trial ERP

录制目录中的 **`event.edf` 由 SDK（`epstudio_sdk_flutter`）生成与维护**，本仓库认知范式代码**不写入** trial 级事件。

### 2.1 SDK 内如何写入

- API：`EPStudioSdkFlutter.instance.eventAdd(...)`（**不存在** `sendEvent`）。
- 流程：`EventService.addEvent` → `DataStorage.writeAnnotation` → 写入 `event.edf`。
- 时间：`writeAnnotation(10 * (timestamp - recordStartTimestamp), duration, eventName)`  
  → annotation 为相对**本次录制开始**的 0.1ms 单位，与 CSV 的绝对 `timestamp_ms` **不是同一条时间链**。

### 2.2 默认会有哪些事件

`startRecord()` / `stopRecord()` 自动写入例如：

- `START_RECORD`（含录制元信息 JSON）
- `STOP_RECORD`
- 设备连接/断开等系统事件

**不会**自动包含 SST 每个 trial 的 Go/Stop/按键码，除非其他模块主动 `eventAdd`。

### 2.3 为何不推荐范式层使用 `eventAdd`

| 问题 | 说明 |
|------|------|
| 维护边界 | Event 管线由 SDK/其他团队演进，范式层耦合成本高 |
| 与 UI 不同步 | 若在 `setState` 或异步路径传 `startTime`，易与 `postFrameCallback` 行为学时间不一致 |
| 双时间链 | 分析时需把 event.edf 相对时间再换算到 CSV，多一步误差 |
| 实测替代方案 | JSON + CSV 对齐综合 **<5ms**（典型 1–3ms），已满足当前需求 |

**结论**：`event.edf` 可作会话/设备审计；**范式 ERP 请以 `SST_<姓名>.json`（或同范式 JSON）+ `*_eeg_EP_*-ch*.csv` 为准**。

---

## 3. 误差补偿（应用层已做与未做）

### 已补偿

- `setState` → 首帧显示的随机等待：`addPostFrameCallback` 记 onset。
- 约 1 帧显示管线延迟：JSON 导出时 `startTime`/`triggerTime` **+compMs**，`rt` **-compMs**（`compMs = round(1000/refreshRate)`）。
- Stop 信号：记录真实 `_stopSignalOnsetTime`，不用 Timer 标称 SSD。
- EEG：使用硬件时间戳 CSV，规避 BLE 传输延迟。

### 故意保留的残余（组内一致即可）

- 触摸反应 ~10–30ms（含在 `rt` 内）。
- postFrameCallback 后 paint 抖动 ~1ms。
- 头带与平板时钟连接同步 / 长时漂移（见数据文档实测）。

在当前架构下，**应用层已达合理上限**；进一步压误差需硬件触发或改实验设计，而非叠加 SDK trial event 码。

---

## 4. 多 Block 多次录制：如何分辨 Storage 文件夹

SST 等范式每个 Block 会 `stopRecord` → `startRecord`，云端出现 **N 个** `record/<folder>/` 目录。

应用层（无需改 SDK）在每个 Block **停止录制前** 写入：

| 文件 / 位置 | 是否随 SDK 上传 | 内容 |
|-------------|----------------|------|
| `info.txt` 追加行 `PARADIGM_EEG_BLOCK_JSON: {...}` | **是**（INFO 类型） | 含 `sessionId`、`blockIndex`、`storageFolder` |
| `paradigm_eeg_block.json` | 否（本地备份） | 同上，便于人工查看 |
| 最后一格 `paradigm_eeg_session.json` + `info.txt` 中 `PARADIGM_EEG_SESSION_JSON` | 最后一格 info **是** | 全部 Block 列表 |
| `t_behavioral_records.trials_data.meta.eegBlockManifests` | 是（行为学表） | 与行为学同 session 的索引 |

实现：`lib/Common/Utils/paradigm_eeg_session_tracker.dart`（SST 已接入）。

---

## 5. 相关文件

| 文档 | 内容 |
|------|------|
| `SST_TRIAL_README.md` §8.1、§8.3 | SST 对齐字段与特有实现 |
| `MOT_TRIAL_README.md` §5–§6 | MOT 阶段字段与补偿字段列表 |
| `DATA_STORAGE_README.md` §12 | CSV 格式与 Python 对齐示例 |
| `UI_STRUCTURE_README.md` §5.1 | 通用四阶段流程 |
