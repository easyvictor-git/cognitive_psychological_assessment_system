# RXWK 乳腺课题测试预设

> 协议 ID：`combo_rxwk_breast_study`；预计总时长约 27 分钟。

## 固定流程

1. 首次 LeadOff；检测可与 180 秒校准说明页重叠。
2. 180 秒个体化脑电校准。
3. PHQ-9。
4. GAD-7。
5. 闭眼 10 秒：开始前与结束后播放固定中文语音提示。
6. RT：通用基础版，SRT 20 + CRT 20，保留基础版练习。
7. 乳腺专项 Dot-Probe：1 Block × 80，词对 500 ms、反应窗 1500 ms，V1 固定词表与严格平衡表。
8. N-back：0-back 与 2-back 各 36，正式共 72；2-back 练习 12；正式无反馈。

组合跳过参数设置页，不自动生成报告，摄像默认关闭。RT、Dot-Probe、N-back 使用新增或既有教学视频。

## 固定刺激与参数版本

- Dot-Probe 刺激集：`breast_cancer_words_v1_20261030`。
- N-back：刺激 800 ms、反应窗 2000 ms、ISI 1500 ms、注视 500 ms、目标比例 0.30、0-back 目标字母 X。
- 点探测正式表的五类各 16 试次；每类一致/不一致、目标侧、探针侧均为 8:8。

后续若改词表或配对关系，必须建立新的 `stimulusSetId`，不能覆盖 V1 后继续与旧数据合并。

## 数据入口

先查询 `COGNITIVE_BATTERY` 且 `meta.comboProtocolId=combo_rxwk_breast_study`，再按 `comboSessionId` 聚合：

- `LEADOFF`、`EEG_PERSONAL_CALIB`
- PHQ-9、GAD-7 量表记录
- `EEG_EyesClosed`
- `RT`、`DOTPROBE`、`NBACK`

## 量表保存与导出（2026-11-03）

PHQ-9/GAD-7 提交后先写入应用 Documents，与各范式使用相同的本地归档和导出入口：

- `phq9_behavioral_records/<reportId>.json`
- `gad7_behavioral_records/<reportId>.json`

JSON 保存题干、回答选项、逐题分数、答题时间、总分、症状分级、报告解读，以及统一的 `comboProtocolId`、`comboProtocolName`、`comboSessionId`。本地保存失败时页面提示重试，不显示提交成功、不推进组合。

在“数据管理”中可直接查看 PHQ9/GAD7。选择 RXWK 的“综合评估总清单”导出，会自动带上同一 `comboSessionId` 的量表、范式、静息、校准和阻抗记录。公开导出路径为：

`内部存储/Documents/认知心理评估/session_exports/<日期_批次>/`

默认按范式分类，量表位于该批次的 `PHQ9/<被试>/<会话包>/`、`GAD7/<被试>/<会话包>/`；每个包包含：

- `behavioral_PHQ9.json` / `behavioral_GAD7.json`：完整答案与报告归档。
- `report_PHQ9.json` / `report_GAD7.json`：报告结果。
- `report_PHQ9.txt` / `report_GAD7.txt`：可直接阅读的报告与逐题回答。

选择“导出报告”时，量表生成专用 1 页 PDF，位于同一公开根目录的 `report_exports/<日期_批次>/`。

联网模式保留 `t_evaluation_records.report_data` 的原临床报告通道，同时向 `t_behavioral_records` 写入 `paradigm_name=PHQ9` / `GAD7` 的科研镜像。科研镜像可与范式按 `trials_data.meta.comboSessionId` 一次聚合。保密本地及无 WiFi 本地模式仅本地保存。

### 旧 RXWK 数据

旧版只调用临床报告云通道，独立量表 JSON 未落地；组合总清单的 `completedItems` 保存了逐题分数和报告解读。新版扫描时从该清单只读恢复 PHQ9/GAD7 视图，导出时生成相同量表文件；已有独立量表时优先使用独立文件，避免重复。恢复记录标记 `session_meta.recoveredFrom=COGNITIVE_BATTERY.completedItems`，开始时间和独立镜像同步状态为未知，旧清单未保存的题干仍留空。若总清单和云端报告均缺失，无法从范式记录补回量表答案。

