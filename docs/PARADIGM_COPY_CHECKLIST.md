# 认知范式复制 Checklist（一页纸）

> 新建带脑电的认知范式时，按顺序勾选。金标准代码：**SST**（离散试次 + 可选多 Block）、**FearImage**（连续刺激、单次录制）。  
> 详细说明见各专项 README，本文只列**必做步骤**。

---

## 0. 开始前

- [ ] 确认范式 ID（英文 snake_case，如 `mot`）、中文名、评估中心路由（如 `/mot_configuration_view`）
- [ ] 确认录制策略：**单次录制贯穿**（默认，学 FearImage）或 **多 Block 分段录制**（学 SST，需接 `ParadigmEegSessionTracker`）
- [ ] 运行脚手架（推荐）：`dart run tool/new_paradigm.dart --id mot --title "多目标追踪"`（见 [tool/README.md](../tool/README.md)）

---

## 1. 代码文件

| 步骤 | 文件 | 说明 |
|------|------|------|
| [ ] | `lib/Pages/{id}_game.dart` | Config → Tutorial → GameEngine → Report；参考 `sst_game.dart` |
| [ ] | `lib/Controller/{id}_behavior_controller.dart` | `saveToLocal` / `saveToRecordingFolder` / `uploadToCloud`；参考 `sst_behavior_controller.dart` |
| [ ] | `lib/Routers/router.dart` | 注册 `/id`、`/id_configuration_view`、`/id_tutorial_view` |
| [ ] | `lib/main.dart` | `taskItems` 增加一项；`AssessmentPage` 的 `loadGameParams` switch（若有独立 params key）|
| [ ] | `pubspec.yaml` | 若有图片/音频资源，注册 `assets/` |

---

## 2. 产品流程（必须打通）

| 步骤 | 要点 | 参考 |
|------|------|------|
| [ ] | 评估中心入口 | `GlobalState.updateFromSetting(false)` + `context.push(route, extra: params)` |
| [ ] | 选患者 | `MainDashboard` 胶囊 → `GuineaPigCtl.setCurrentGuineaPigCache`；游戏前 `_ensurePatientSelected` |
| [ ] | 设备连接 | 开始前检查 `GlobalState.isDeviceConnected`；`common_params_deviceId` |
| [ ] | 参数持久化 | `SharedPreferences` key：`{id}_params`；设置页 `fromSetting=true` |
| [ ] | 开始录制 | `RecordManager.safeStartRecord()`（Tutorial/Game 开始前一次，或多 Block 见 §4）|
| [ ] | 结束录制 | `_finishGame` 里 `safeStopRecord()`；先捕获 `currentRecord?.storagePath` |

---

## 3. Trial 时间戳与 EEG 对齐（必做）

| 步骤 | 要点 | 文档 |
|------|------|------|
| [ ] | 刺激 onset | `setState` 后 `addPostFrameCallback` → `DateTime.now()` |
| [ ] | 帧补偿 | `_detectRefreshRate()`；写 JSON 时 `startTime + compMs`，`rt - compMs` |
| [ ] | **不要**用 `sendEvent` / 范式层 `eventAdd` | Trial 对齐用 **行为学 JSON + CSV `timestamp_ms`** |
| [ ] | Trial 字段 | 每个试次至少 1 个 epoch ms 字段（如 `startTime` / `stimulusOnset`）|
| [ ] | 云端行为学 | `EPStudioCtl.supabaseCtl.dbInsert('t_behavioral_records', ...)` |
| [ ] | 录制目录副本 | `saveToRecordingFolder` 写入 `{Paradigm}_<姓名>.json` |

详见：`docs/EEG_TRIAL_ALIGNMENT_README.md`、`docs/SST_TRIAL_README.md` §4–§8。

---

## 4. 多 Block 分段录制（仅 SST 类）

- [ ] Block 间：`recordBlockEndAndWriteManifest(blockIndex)` → `safeStopRecord` → 休息 → `safeStartRecord`
- [ ] 游戏开始：`ParadigmEegSessionTracker.instance.startSession(...)`
- [ ] 游戏结束：`writeSessionManifestTo` + `uploadToCloud(..., eegSessionMeta: ...)`
- [ ] 说明：云端仍为 N 个 `record/<folder>/`，靠 `info.txt` 中 `PARADIGM_EEG_BLOCK_JSON` 分辨 Block

详见：`docs/EEG_TRIAL_ALIGNMENT_README.md` §4。

---

## 5. 数据与文档

| 步骤 | 内容 |
|------|------|
| [ ] | 本地目录 `Documents/{id}_behavioral_records/<epochMs>.json` |
| [ ] | `trials_data.meta` 含 `eegSessionId`、`eegBlockManifests`（若多 Block）|
| [ ] | 新增或更新范式 Trial README：`docs/{ID}_TRIAL_README.md`（MOT 见 `MOT_TRIAL_README.md`；其他可复制 `SST_TRIAL_README.md`）|
| [ ] | `docs/UI_STRUCTURE_README.md` §5.x 增加一节子流程（可选）|

存储总览：`docs/DATA_STORAGE_README.md`。

---

## 6. 自测清单

- [ ] Mock 模式跑通全流程（无硬件）
- [ ] 真实设备：录制目录含 EDF + CSV + `info.txt`
- [ ] 行为学 JSON 中 `startTime` 与 CSV 最近点偏差 &lt; 5ms（抽样 3 个 trial）
- [ ] 云端 `t_behavioral_records` 能查到记录；Storage 能下载对应 EEG 文件夹
- [ ] 多 Block（若有）：每个文件夹 `info.txt` 含正确 `blockIndex`

---

## 7. 文档索引（不必全读，按需跳转）

| 文档 | 何时读 |
|------|--------|
| **本文** | 复制新范式全程 |
| `architecture_overview.md` | 不熟项目结构 |
| `UI_STRUCTURE_README.md` | 改 UI / 路由 |
| `DATA_STORAGE_README.md` | 存什么、传哪里 |
| `EEG_TRIAL_ALIGNMENT_README.md` | 打标、对齐、多 Block 文件夹 |
| `SST_TRIAL_README.md` | 离散试次、时间戳细节 |
