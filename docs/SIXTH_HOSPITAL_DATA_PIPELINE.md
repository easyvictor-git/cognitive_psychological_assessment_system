# 六院认知测试：完整数据链与自动下载契约

> 更新：2026-09-01  
> 面向：**Python/MATLAB 下载脚本、EEG 分析脚本、其它对话里写脚本的 Agent**  
> 凭证与单文件下载实现：见 [CLOUD_DATA_DOWNLOAD.md](CLOUD_DATA_DOWNLOAD.md)  
> 试次字段：见 [DATA_STORAGE_README.md](DATA_STORAGE_README.md) 与各 `*_TRIAL_README.md`

本文是**拉齐一次正式六院组合云端数据**的单一真源。App 中的“六院认知测评速度版”自 2026-09-01 起是**纯 UI 流程预览**：不连接设备、不运行 LeadOff/180 秒校准/闭眼静息/正式范式、不启动录制，也不写 `COGNITIVE_BATTERY` 或任何行为/EEG 云端行。下载脚本必须忽略该预览项，不得等待 `combo_sixth_hospital_speed_test` 数据。

---

## 0. 正式采集与 UI 预览必须区分

| App 列表名 | `comboProtocolId`（写入所有相关行的 `trials_data.meta`） | 用途 |
|---|---|---|
| **六院认知测评** | `combo_sixth_hospital_battery` | 正式采集；会产生行为、EEG、LeadOff 与总清单 |
| **六院认知测评速度版** | `combo_sixth_hospital_speed_test` | 仅看说明页和教学视频；**零采集、零数据** |

正式版包含 180 秒校准、三段闭眼静息、Go/No-Go、RVP、CGT、WCST、N-back，以及 `COGNITIVE_BATTERY` 总清单。速度版只有五个认知范式的说明页；Go/No-Go、RVP、CGT、N-back继续播放正式教学视频，WCST当前无视频，确认说明后直接进入下一项。

---

## 1. 一次正常完成组合应出现什么

正式版正常完成后：

| 数据 | 正常数量 | 云端 `paradigm_name` | EEG Storage |
|---|---:|---|---|
| 组合总清单 | 1 | `COGNITIVE_BATTERY` | 无 |
| 180 秒个体化校准 | 1 | `EEG_PERSONAL_CALIB` | **有**（含已启用陀螺仪同 block） |
| 5 个认知范式 | 5 | `GONOGO` / `RVP` / `CGT` / `WCST` / `NBACK` | 各自有 |
| 三段闭眼静息 | 3 | `EEG_EyesClosed` | **各自**有 |
| LeadOff | 默认首检 + 各任务/静息前间隙检测；重测会更多 | `LEADOFF` | **无**（检测时临时停采） |

正式版默认 LeadOff ≈：

1. 校准说明页首检：`checkpointId=pre_calibration`，`overlapContext=calibration_instruction`；  
2. 后续项目各自使用稳定 checkpoint；有教学视频时贯穿视频，无视频时在说明阶段完成；  
   - `checkpointId=interleaved_<paradigmCode>_<itemIndex>`  
   - `overlapContext=tutorial_then_teaching_video`（历史数据也可能是 `teaching_video` / `paradigm_tutorial`，脚本应兼容）

末尾独立 LeadOff 默认关闭。摄像头视频**不上云**；关掉摄像头不影响上述行。

任务顺序（`plannedItems` / 完成顺序）：

1. 闭眼静息 2分30秒 → 2. Go/No-Go → 3. RVP → 4. 闭眼静息 1分钟 → 5. CGT → 6. WCST → 7. N-back → 8. 闭眼静息 2分30秒  

（校准与首检 LeadOff 在正式任务之前。）

---

## 2. 唯一聚合键与协议键

| 字段 | 位置 | 用途 |
|---|---|---|
| **`comboSessionId`** | `COGNITIVE_BATTERY` 及所有子行 / LeadOff / EEG block manifest 的 `trials_data.meta`（或 measurement） | **一套流程**的唯一聚合键 |
| **`comboProtocolId`** | 同上 | 正式六院固定为 `combo_sixth_hospital_battery` |
| **`comboProtocolName`** | 同上 | 人类可读标题 |
| 子范式自己的 `session_id` | 行为行顶层 / meta | 区分两次 `EEG_EyesClosed` 等；**不能**代替 `comboSessionId` |

---

## 3. 正式版下载算法

```text
1. 查 t_behavioral_records，paradigm_name = COGNITIVE_BATTERY
   （可再按 subject_id / create_time 缩窗）
2. 选中目标行后读取：
     meta.comboSessionId
     meta.comboProtocolId          ← 必须为 combo_sixth_hospital_battery
     plannedItems / completedItems / leadOffMeasurements / status
3. 拉同一被试、组合起止时间窗内的候选行为行；在脚本本地保留
     trials_data.meta.comboSessionId == 该 comboSessionId 的全部行
4. 对 EEG_PERSONAL_CALIB、三段 EEG_EyesClosed、五个范式：
     读 trials_data.meta.eegBlockManifests[]
     逐个下载 Storage：<teamId>/record/<storageFolder>/
     （CSV / EDF / info.txt；info 中可有 PARADIGM_EEG_BLOCK_JSON）
5. 对 LEADOFF：只落盘 measurement（+ meta）；不要找 EEG folder
6. 用 plannedItems 对账；不要用「行数==固定常数」——
     EEG_EyesClosed 合法出现 3 次；
     LeadOff 重测可使同一 checkpoint 出现多条记录
```

PostgREST 对 JSONB 过滤不稳定时：先按被试+时间拉候选，再在 Python 里比 `comboSessionId` / `comboProtocolId`。细节与鉴权见 [CLOUD_DATA_DOWNLOAD.md](CLOUD_DATA_DOWNLOAD.md) §2、§8.1。

**禁止**：从 Storage 找 `STROOP_*.json` 当行为学（stop 之后写入，**不上云**）。行为学只认 `t_behavioral_records.trials_data`。

---

## 4. LeadOff 结构（脚本质控）

```json
{
  "measurementId": "...",
  "sequenceIndex": 1,
  "checkpointId": "pre_calibration",
  "checkpointLabel": "180秒脑电校准前",
  "beforeItemIndex": 0,
  "beforeParadigmCode": "EEG_PERSONAL_CALIB",
  "overlapContext": "calibration_instruction",
  "startedAtMs": 0,
  "endedAtMs": 0,
  "durationMs": 0,
  "quality": "good",
  "canContinue": true,
  "devices": [
    {
      "deviceId": "...",
      "channels": [
        {"channelId": "1", "impedanceKOhm": 42.1, "status": 2},
        {"channelId": "REF", "impedanceKOhm": 38.7, "status": 2}
      ]
    }
  ]
}
```

质量：`good` 全通道含 REF ≤100 kΩ；`warning` 最大在 (100,200]；`critical` 任一 >200 / 饱和 / 缺值；`unavailable|error` 设备或 SDK 失败。重测另存一行；按 `sequenceIndex` 保留全过程。

---

## 5. 180 秒校准时间字段

- 顶层 / `meta.startTime|endTime`：Unix ms  
- `events[].onsetMs`、`phases[]` 内时间为相对本次校准开始的 ms  
- 绝对时间 ≈ `meta.startTime + onsetMs`  
- 五导 EEG + 已启用陀螺仪在同一录制 block → 用该行 `eegBlockManifests` 下载  

---

## 6. 正式版完整性与质控

进入「通路 OK / 可分析」前至少：

- [ ] `COGNITIVE_BATTERY.status == completed`  
- [ ] `meta.comboProtocolId == combo_sixth_hospital_battery`  
- [ ] `plannedItems` 每项出现在 `completedItems`  
- [ ] 存在 1×校准 + 3×闭眼 + 5×范式行为行  
- [ ] 上述 **9** 个连续记录均有**非空** `eegBlockManifests`，且 Storage 可下、含 `info.txt` 与 EEG 文件  
- [ ] 存在 `LEADOFF`；首检最终一次 `canContinue == true`  
- [ ] 校准 `aborted == false`  
- [ ] 各范式试次数符合六院基础版参数，并有有效 trial/segment onset  

---

## 7. 时间精度边界

正式 ERP 对齐行为 JSON 刺激 onset 与 EEG CSV `timestamp_ms`，不以 `event.edf` 作 trial 主索引。见 [EEG_TRIAL_ALIGNMENT_README.md](EEG_TRIAL_ALIGNMENT_README.md)。

---

## 8. 给写脚本的 Agent 的最短指令

```text
目标：按 comboSessionId 拉齐一套正式六院组合。
入口：t_behavioral_records 中 paradigm_name=COGNITIVE_BATTERY。
过滤：trials_data.meta.comboProtocolId == combo_sixth_hospital_battery。
聚合：所有同 comboSessionId 的子范式 / 静息 / 校准 / LEADOFF。
EEG：仅从 meta.eegBlockManifests[].storageFolder 下 Storage record/<folder>/。
LEADOFF：无 EEG folder。
对账：plannedItems vs completedItems；9 个正式连续记录必须有 manifest。
凭证与 list/download API：CLOUD_DATA_DOWNLOAD.md。
试次字段：DATA_STORAGE_README.md + 各 *_TRIAL_README.md。
```
