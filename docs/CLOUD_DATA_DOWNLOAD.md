# 云端数据自动拉取协议（脚本 / 分析端）

> **更新**：2026-08-27
> **适用 App 版本**：≥ 1.0.7（含 ERP 字段升级、多 Block manifest、LeadOff 与组合总清单）
> **代码真源**：`lib/Controller/*_behavior_controller.dart`、`lib/Common/Utils/paradigm_eeg_session_tracker.dart`、SDK `epstudio_server_flutter` 的 `data_record_service.dart` / `sync_task_service.dart`

本文档面向 **Python / MATLAB 批处理脚本**，说明如何从 Supabase **拉取行为学 + EEG**，并与本地 App 导出格式对齐。  
本地目录结构见 [DATA_STORAGE_README.md](DATA_STORAGE_README.md)；Trial 对齐见 [EEG_TRIAL_ALIGNMENT_README.md](EEG_TRIAL_ALIGNMENT_README.md)。
六院整套流程的一页式聚合、对账与质控契约见 [SIXTH_HOSPITAL_DATA_PIPELINE.md](SIXTH_HOSPITAL_DATA_PIPELINE.md)。

---

## 1. 架构总览

一次认知测评在云端拆成两条链路：

| 链路 | 存储位置 | 写入方 | 脚本主要用途 |
|------|----------|--------|--------------|
| **行为学** | Postgres `t_behavioral_records` | 各范式 `uploadToCloud()` | 试次 JSON、`eegBlockManifests` 索引 |
| **EEG 原始文件** | Storage Bucket `<teamId>/record/<folder>/` | SDK `stopRecord()` 后自动上传 | CSV / EDF / `info.txt` |

```
t_behavioral_records (1 行 / 次测评)
  ├─ subject_id  ─────────────► t_guineapig.id
  ├─ session_id  ─────────────► 与本地 JSON session_id 相同（epoch ms 字符串）
  └─ trials_data.meta.eegBlockManifests[]
         └─ storageFolder / cloudStoragePrefix
                └─ Storage: record/<storageFolder>/*.csv, *.edf, info.txt
```

**重要**：录制目录里的 `STROOP_<姓名>.json`、`paradigm_eeg_session.json` 等，是在 `safeStopRecord()` **之后**才写入的，**不会**随 SDK 上传。云端行为学请以 **`t_behavioral_records.trials_data`** 为准。

---

## 2. 连接配置

### 2.1 凭证来源

App 打包配置：`assets/resource/server.json`

| 字段 | 含义 |
|------|------|
| `supabaseUrl` | 例：`https://api.neuramatrix.net/supabase/`（自定义反代路径，不是默认 `*.supabase.co`） |
| `supabaseAnonKey` | 匿名 JWT；App 写入行为学时使用 |
| `teamId` | 团队 ID，**同时是 Storage Bucket 名**（当前为 `nex_rehab`） |
| `supabaseAccountSuffix` | 注册用户邮箱后缀（脚本一般不用） |

**不要把 anon key / service role key 提交到 Git。** 脚本侧用环境变量或本地 `server.json` 只读加载。

### 2.2 鉴权建议

| 场景 | 推荐 |
|------|------|
| 与 App 相同权限的查询 | `supabaseAnonKey` + 已登录用户 session（若 RLS 要求） |
| **批处理自动拉取（推荐）** | Supabase **service_role** key（需运维提供）；可绕过 RLS 做全团队导出 |
| Storage 下载 | 同一 client；路径为 `record/<folder>/<fileName>` |

Python 示例（`supabase-py` ≥ 2.x）：

```python
import json
import os
from pathlib import Path
from supabase import create_client

def load_config(path: str | Path = "assets/resource/server.json") -> dict:
    with open(path, encoding="utf-8") as f:
        return json.load(f)

cfg = load_config()
# 批处理建议：os.environ["SUPABASE_SERVICE_ROLE_KEY"]
key = os.environ.get("SUPABASE_SERVICE_ROLE_KEY") or cfg["supabaseAnonKey"]
client = create_client(cfg["supabaseUrl"], key)
TEAM_ID = cfg["teamId"]  # bucket 名
```

---

## 3. 行为学表 `t_behavioral_records`

### 3.1 App 写入字段（`dbInsert` → snake_case）

各范式 `uploadToCloud()` 实际插入的键（SDK 自动转 snake_case）：

| 列名 | 类型 | 说明 |
|------|------|------|
| `subject_id` | text | 被试 UUID（`guinea_pig_id`） |
| `session_id` | text | 测评开始时间 epoch ms 字符串 |
| `paradigm_name` | text | **大小写敏感**，见 §4 |
| `paradigm_version` | text | 范式协议版本，见 §4.2 |
| `trials_data` | jsonb | 试次载荷，结构因范式而异 |

云端行通常还有 `id`、`create_time`、`team_id`、`delete_flag` 等（由库表默认 / 触发器维护）；**App 插入时不传 `team_id`**。

查询时建议始终加：

```python
q = (
    client.table("t_behavioral_records")
    .select("*")
    .eq("delete_flag", 0)  # 若表含逻辑删除
)
# 按需：.eq("team_id", TEAM_ID)
```

### 3.2 `trials_data` 顶层键（按范式族）

| 范式族 | `paradigm_name` 示例 | 典型顶层键 |
|--------|----------------------|------------|
| SST | `SST` | `summary` + `trials` + `meta` |
| 条件汇总类 | `STROOP`, `NBACK`, `GONOGO` | `summaryByCondition` + `trials` + `meta` |
| 负荷汇总类 | `MOT` | `summaryByLoad` + `trials` + `meta` |
| PAL | `PAL` | `summary` + `stageAttempts` + `trials` + `meta` |
| SWM | `SWM` | `summary` + `trials` + `meta` |
| RVP / Raven 等 | `RVP`, `RAVEN` | 多为 `trials` + `meta`（汇总在 `meta` 或试次内） |
| 恐惧图片 | `FearImage` | `trials` + `meta`（**不是** `FEARIMAGE`） |
| EEG 基线 | `EEG_EyesClosed` / `EEG_EyesOpen` / `EEG_CornerSaccade` | `segments` + `meta`（**无** `trials`） |
| 眼电校准 | `EOG_CALIB` | `segments` + `phaseMarkers` + `meta` |
| 个体化脑电校准 | `EEG_PERSONAL_CALIB` | `phases` + `events` + `aborted` + `meta` |
| 阻抗检测 | `LEADOFF` | `measurement` + `meta`（无 EEG block） |
| 综合评估总清单 | `COGNITIVE_BATTERY` | `plannedItems` + `completedItems` + `leadOffMeasurements` + `status` + `meta` |

### 3.3 `trials_data.meta` 公共字段

| 字段 | 说明 |
|------|------|
| `startTime` / `endTime` | Unix ms |
| `recordId` | 行为记录 ID |
| `schemaVersion` | JSON schema 整数（2 / 3 等），用于区分旧版脚本 |
| `eegSessionId` | 与 `session_id` 通常相同 |
| `eegTotalBlocks` | 计划 Block 数 |
| **`eegBlockManifests`** | **关联 EEG Storage 的首选索引**，见 §5 |

---

## 4. `paradigm_name` 与版本（脚本必须精确匹配）

与 `lib/Common/Utils/session_data_catalog.dart` 及 `uploadToCloud()` 一致：

| `paradigm_name`（云端） | 本地目录 | 当前 `paradigm_version` |
|-------------------------|----------|-------------------------|
| `STROOP` | `stroop_behavioral_records` | `2.0` |
| `NBACK` | `nback_behavioral_records` | `2.0` |
| `GONOGO` | `gonogo_behavioral_records` | `2.0` |
| `WCST` | `wcst_behavioral_records` | `2.0` |
| `PAL` | `pal_behavioral_records` | `2.1` |
| `MOT` | `mot_behavioral_records` | `2.0` |
| `SWM` | `swm_behavioral_records` | `2.2` |
| `RVP` | `rvp_behavioral_records` | `2.1` |
| `RAVEN` | `raven_behavioral_records` | `2.1.0` |
| `CGT` | `cgt_behavioral_records` | `2.1` |
| `SST` | `sst_behavioral_records` | `1.1` |
| `FearImage` | `fear_image_records` | `1.0` |
| `FLANKER` | `flanker_behavioral_records` | `1.0` |
| `DMS` | `dms_behavioral_records` | `1.0` |
| `DOTPROBE` | `dotprobe_behavioral_records` | `2.0` |
| `TMT` | `tmt_behavioral_records` | `1.0` |
| `IGT` | `igt_behavioral_records` | `2.0` |
| `RT` | `rt_behavioral_records` | `1.0` |
| `MOTOR` | `motor_behavioral_records` | `1.0` |
| `SOC` | `soc_behavioral_records` | `1.1` |
| `EEG_EyesClosed` / `EEG_EyesOpen` / `EEG_CornerSaccade` | `eeg_baseline_records` | `1.0` |
| `EOG_CALIB` | `eog_calib_behavioral_records` | `1.0.0` |
| `EEG_PERSONAL_CALIB` | `personal_eeg_calib_behavioral_records` | `1.0.0-pilot` |
| `LEADOFF` | `lead_off_records` | `1.0.0` |
| `COGNITIVE_BATTERY` | `combo_battery_records` | `1.0.0` |
| `PHQ9` | `phq9_behavioral_records` | `1.0.0`（RXWK科研镜像） |
| `GAD7` | `gad7_behavioral_records` | `1.0.0`（RXWK科研镜像） |

本地数据管理页用的展示码 `FEARIMAGE` / `EEGBASELINE` **不等于** 云端 `paradigm_name`。

---

## 5. 行为学 ↔ EEG 关联（`eegBlockManifests`）

### 5.1 写入时机（决定云端有什么）

`ParadigmEegSessionTracker.recordBlockEndAndWriteManifest()` 在 **每次 `safeStopRecord()` 之前** 调用：

1. 本地写 `paradigm_eeg_block.json`
2. 向 `info.txt` 追加：`PARADIGM_EEG_BLOCK_JSON: {...}` → **随 SDK 上传**
3. 内存累积 `_blocks`，最终进入 `trials_data.meta.eegBlockManifests`

`writeSessionManifestTo()` / `saveToRecordingFolder()` 在 **stop 之后** 执行 → **仅本地**，云端不要依赖 `paradigm_eeg_session.json`。

### 5.2 manifest 单条结构

```json
{
  "paradigm": "NBACK",
  "sessionId": "1724256789012",
  "behavioralRecordId": "1724256790123",
  "guineaPigId": "uuid-...",
  "blockIndex": 1,
  "totalBlocks": 2,
  "eegRecordId": "uuid-...",
  "storageFolder": "20260821_143052123_a1b2c3d4",
  "storagePath": "/data/.../local only",
  "recordCreateTime": "2026-08-21 14:30:52",
  "manifestWrittenAtMs": 1724256850000,
  "cloudStoragePrefix": "record/20260821_143052123_a1b2c3d4"
}
```

脚本关联 EEG 时只用：

- `storageFolder`，或
- `cloudStoragePrefix`（去掉 `record/` 前缀后与 `storageFolder` 相同）

**不要使用** `storagePath`（设备本地绝对路径）。

### 5.3 多 Block（如 SST）

- 行为学：**1 行** `t_behavioral_records`，全部试次在 `trials`，用 `blockIndex` 区分
- EEG：**N 个** `record/<folder>/`，`eegBlockManifests` 中 N 条，`blockIndex` 1…N

---

## 6. EEG Storage

### 6.1 路径规则

| 项 | 值 |
|----|-----|
| Bucket | `teamId`（`nex_rehab`） |
| 对象前缀 | `record/<storageFolder>/` |
| `storageFolder` 生成 | SDK `startRecord()`：`yyyyMMdd_HHmmssSSS_<uuid8>` |

与 SDK 上传代码一致（`UploadFileVO.uploadDir = "record/<folder>"`）。

### 6.2 常见文件

| 文件 | 说明 |
|------|------|
| `info.txt` | 设备/场景元数据；含 `PARADIGM_EEG_BLOCK_JSON:` 行 |
| `event.edf` | SDK 系统事件（**非** trial ERP 主索引） |
| `<deviceId>_eeg-attention_EP.edf` | 连续脑电 EDF |
| `<deviceId>_eeg_EP_<N>-ch<N>.csv` | 分通道 CSV，无表头，列：`timestamp_ms,sample_index,value_μV` |

### 6.3 下载示例

```python
def storage_prefix(manifest: dict) -> str:
    p = manifest.get("cloudStoragePrefix") or ""
    if p.startswith("record/"):
        return p
    folder = manifest["storageFolder"]
    return f"record/{folder}"

def download_block(bucket: str, manifest: dict, out_dir: Path):
    prefix = storage_prefix(manifest)
    folder_name = manifest["storageFolder"]
    dest = out_dir / folder_name
    dest.mkdir(parents=True, exist_ok=True)

    # 方式 A：若已知文件名（来自 t_data_record_detail，见 §7）
    for name in ["info.txt", "event.edf"]:
        data = client.storage.from_(bucket).download(f"{prefix}/{name}")
        (dest / name).write_bytes(data)

    # 方式 B：list 当前目录（Supabase list 仅一层；深目录需递归或查 detail 表）
    entries = client.storage.from_(bucket).list(prefix.split("/", 1)[1])
    for ent in entries:
        if ent.get("id") is None:  # 子目录
            continue
        name = ent["name"]
        if name.endswith(".csv") or name.endswith(".edf") or name == "info.txt":
            blob = client.storage.from_(bucket).download(f"{prefix}/{name}")
            (dest / name).write_bytes(blob)
```

---

## 7. 备用索引：`t_data_record` / `t_data_record_detail`

当历史数据 **没有** `eegBlockManifests`（2026-08 前或上传失败）时，可用 SDK 脑电记录表反查：

| 表 | 关键列 |
|----|--------|
| `t_data_record` | `id`, `folder`, `guinea_pig_id`, `create_time`, `team_id`, `delete_flag` |
| `t_data_record_detail` | `record_id`, `file_path`（相对文件名）, `file_type`, `data_type` |

`folder` **等于** Storage 的 `<storageFolder>`。  
按 `guinea_pig_id` + `create_time` 与行为学 `meta.startTime` 做最近邻匹配（注意时区与毫秒）。

App 内 SDK 下载逻辑见 `sync_task_service.downloadDataRecord()`：先同步表，再按 detail 拼 `record/<folder>/<fileName>` 拉 Storage。

---

## 8. 推荐拉取流程（全范式）

### 8.1 拉取一整套六院认知测试（推荐入口）

以下步骤只适用于会产生数据的**正式六院认知测评**。2026-09-01 起，“六院认知测评速度版”是零采集 UI 预览，不写总清单、行为行或 EEG；下载脚本应忽略它。

| 预设 | `trials_data.meta.comboProtocolId` |
|------|--------------------------------------|
| 六院认知测试（正式） | `combo_sixth_hospital_battery` |
| 六院认知测评速度版（UI预览） | `combo_sixth_hospital_speed_test`（不应出现在云端） |
| 高原测评（正式） | `combo_high_altitude_battery` |
| 记忆与决策脑电评估（正式） | `combo_memory_decision_eeg_battery` |
| RXWK乳腺课题（正式） | `combo_rxwk_breast_study` |

完整对账表、LeadOff、校准字段见 [SIXTH_HOSPITAL_DATA_PIPELINE.md](SIXTH_HOSPITAL_DATA_PIPELINE.md)。

```text
1. 查询 paradigm_name = COGNITIVE_BATTERY，按 subject_id / create_time 选择一次组合。
2. 读取 trials_data.meta.comboSessionId、comboProtocolId、plannedItems、
   completedItems、leadOffMeasurements、status。
3. 查询同一被试和本次时间窗内全部 t_behavioral_records；保留
   trials_data.meta.comboSessionId == 该 comboSessionId 的行。
4. 对 EEG_PERSONAL_CALIB、三段 EEG_EyesClosed、GONOGO、RVP、CGT、WCST、NBACK：
   按各行 meta.eegBlockManifests 下载 record/<storageFolder>/。
5. 对 LEADOFF：只保存 measurement JSON；它没有 EEG Storage 文件夹。
6. 用 COGNITIVE_BATTERY.plannedItems 对账：发现缺项、status != completed、
   子范式无 eegBlockManifests 或 LeadOff quality=critical/error 时，标记该组合需要质控。
```

若云端出现 `comboProtocolId=combo_sixth_hospital_speed_test` 的新数据，应视为旧版本或异常运行单独隔离，不能与当前正式数据合并。

### 8.1.1 拉取一整套高原测评

高原测评同样以 `COGNITIVE_BATTERY` 为入口，筛选
`trials_data.meta.comboProtocolId == combo_high_altitude_battery`，读取其
`comboSessionId` 后拉取同一会话的 `EEG_PERSONAL_CALIB`、`GONOGO`、
`NBACK`、`EEG_EyesClosed`、`RVP` 和全部 `LEADOFF`。详细顺序、时间口径与
预期字段见 [HIGH_ALTITUDE_BATTERY_PRESET_README.md](HIGH_ALTITUDE_BATTERY_PRESET_README.md)。

### 8.1.2 拉取记忆与决策 / RXWK 组合

两者仍以 `COGNITIVE_BATTERY` 为入口：

- `combo_memory_decision_eeg_battery`：应聚合 `LEADOFF`、`EEG_PERSONAL_CALIB`、`EEG_EyesOpen`、`EEG_EyesClosed`、`PAL`、`NBACK`、`IGT`。
- `combo_rxwk_breast_study`：应聚合 `LEADOFF`、`EEG_PERSONAL_CALIB`、`PHQ9`、`GAD7`、`EEG_EyesClosed`、`RT`、`DOTPROBE`、`NBACK`，并结合总清单 `completedItems` 对账。

2026-11-03 起，PHQ9/GAD7 与范式同样写入 `t_behavioral_records`，载荷为 `meta`、`report`、`answers`、`questionScores`、`answerTimestamps`、`trials`；`meta.schemaVersion=1`、`meta.recordKind=clinical_scale`。两者没有 EEG block，下载器应直接保存量表 JSON，**不执行缺 manifest 的 EEG 时间邻近回退**。`trials` 是逐题回答记录，含 `questionIndex`、`question`、`answerLabel`、`score`、`answeredAtMs`。

原 `t_evaluation_records.report_data` 临床报告通道保留。旧 RXWK 若无 PHQ9/GAD7 科研镜像，优先从同一组合总清单的 `completedItems`（`scaleId=phq_9` / `gad_7`）恢复 `data.questionScores`、`data.totalScore`、`data.level`、`data.interpretation`；再按 `report_data.comboSessionId` 查询 `t_evaluation_records` 补查。只把“没有镜像”标为格式代际差异，不能据此判定量表未完成。新旧通道用同一个报告 ID 去重。

乳腺点探测下载后必须校验 `meta.stimulusSetId` 或 trial 内 `stimulusSetId` 为 `breast_cancer_words_v1_20261030`；IGT 必须校验 `meta.protocolId=igt_classic_10_card_schedule_repeated_v1`。详见 [MEMORY_DECISION_BATTERY_PRESET_README.md](MEMORY_DECISION_BATTERY_PRESET_README.md) 与 [RXWK_BREAST_STUDY_PRESET_README.md](RXWK_BREAST_STUDY_PRESET_README.md)。

PostgREST/Supabase 对 JSONB 的服务端过滤语法可能随网关配置不同。最稳妥的批处理方式是先按 `subject_id` 和组合起止时间拉取候选行，再在 Python 中比较 `row["trials_data"]["meta"]["comboSessionId"]`。不要把各子范式自己的 `session_id` 当成组合 ID。

### 8.2 拉取任意单范式

```text
1. 解析 server.json / 环境变量
2. 查询 t_behavioral_records（按 subject / 时间 / paradigm_name 过滤）
3. 对每一行：
   a. 保存 trials_data → behavioral_<paradigm>_<session_id>.json
   b. 读取 trials_data.meta.eegBlockManifests
   c. PHQ9/GAD7 是量表，无 EEG，跳过 Storage；其它范式若无 manifest → 回退 §7 用 subject_id + 时间查 t_data_record.folder
   d. 对每个 manifest → 下载 Storage record/<folder>/ 下 CSV/EDF/info.txt
4. 写 sidecar manifest（对齐 App 导出格式，便于与本地 session_exports 合并）：
```

`export_manifest.json` 建议字段（与 `SessionDataCatalog` 一致）：

```json
{
  "paradigm": "STROOP",
  "subjectId": "...",
  "sessionId": "...",
  "cloudTable": "t_behavioral_records",
  "eegBlocks": [
    {
      "blockIndex": 1,
      "storageFolder": "20260821_143052123_a1b2c3d4",
      "cloudStoragePrefix": "record/20260821_143052123_a1b2c3d4"
    }
  ],
  "source": "cloud_download",
  "downloadedAt": "2026-08-23T10:00:00+08:00"
}
```

---

## 9. 与旧脚本的差异（迁移检查清单）

若你手头的 `download_data.py` / `download_data_v2.py`（暑研 `py_matlab` 仓）拉不到或解析失败，按下面逐项核对：

| 项目 | 旧脚本常见假设 | 当前 App 实际 |
|------|----------------|---------------|
| 范式过滤 | 仅 `SST` | 需支持 §4 全部 `paradigm_name` |
| 试次结构 | 仅 `summary`+`trials` | Stroop/N-back 等用 `summaryByCondition`；PAL 用 `stageAttempts` |
| EEG 路径 | 按时间猜 folder | **优先** `eegBlockManifests[].storageFolder` |
| 行为学文件 | 从 Storage 找 `SST_*.json` | **不存在于云端**；用 `trials_data` |
| 恐惧图片名 | `FEARIMAGE` | 云端为 **`FearImage`** |
| Schema | 无版本字段 | 读 `meta.schemaVersion`；≥2 才有 `phaseMarkers`、实际 onset/offset 等 |
| PAL | 仅 `trials` | 必须读 `stageAttempts` + `summary`（schema 3） |
| Bucket | 写死 bucket 名 | 以 `server.json` 的 `teamId` 为准 |

---

## 10. 被试信息

行为学只有 `subject_id`（UUID）。姓名在 `t_guineapig`：

```python
subjects = (
    client.table("t_guineapig")
    .select("id,name,prefix_name,birthday,gender")
    .eq("delete_flag", 0)
    .execute()
)
name_by_id = {r["id"]: r["name"] for r in subjects.data}
```

---

## 11. 相关文档与代码

| 资源 | 内容 |
|------|------|
| [DATA_STORAGE_README.md](DATA_STORAGE_README.md) | 本地 / 云端存储总览 |
| [EEG_TRIAL_ALIGNMENT_README.md](EEG_TRIAL_ALIGNMENT_README.md) | JSON onset 与 CSV 对齐 |
| [SESSION_DATA_MANAGER_README.md](SESSION_DATA_MANAGER_README.md) | App 内导出目录结构 |
| `lib/Common/Utils/session_data_catalog.dart` | 范式目录 ↔ 代码映射真源 |
| `lib/Common/Utils/paradigm_eeg_session_tracker.dart` | manifest 写入逻辑 |

---

## 12. 最小可运行拉取片段

```python
def fetch_sessions(client, *, paradigm: str, subject_id: str | None = None, limit: int = 100):
    q = (
        client.table("t_behavioral_records")
        .select("id,subject_id,session_id,paradigm_name,paradigm_version,trials_data,create_time")
        .eq("paradigm_name", paradigm)
        .order("create_time", desc=True)
        .limit(limit)
    )
    if subject_id:
        q = q.eq("subject_id", subject_id)
    return q.execute().data


def manifests_from_row(row: dict) -> list[dict]:
    td = row.get("trials_data") or {}
    meta = td.get("meta") or {}
    return meta.get("eegBlockManifests") or []


# 用法
rows = fetch_sessions(client, paradigm="STROOP", subject_id="...")
for row in rows:
    for m in manifests_from_row(row):
        download_block(TEAM_ID, m, Path("downloads") / row["session_id"])
```

以上片段需自行补上 §2 的 client 初始化与错误处理；生产脚本建议加重试、增量游标（`create_time`）与本地缓存。
