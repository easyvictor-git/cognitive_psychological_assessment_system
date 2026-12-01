# 记忆与决策脑电评估预设

> 协议 ID：`combo_memory_decision_eeg_battery`；预计总时长约 50 分钟。

## 固定流程

1. 首次 LeadOff；检测可与 180 秒个体化脑电校准说明页重叠进行。
2. 180 秒个体化脑电校准。
3. 睁眼静息 5 分钟。
4. 闭眼静息 5 分钟。
5. PAL：`PalPresets.behavioralStandard()`。
6. N-back：通用基础版 `NbackPresets.basicBattery()`。
7. IGT：`IgtPresets.classicResearch()`，100 选经典固定收益表。

组合跳过参数设置页，不自动生成报告，摄像默认关闭。说明页/教学视频阶段可并行进行中途 LeadOff；每次检测仍独立保存。

## 教学视频

- PAL、N-back 使用现有教学视频。
- IGT 当前播放医院提供的教学视频；视频内容直接说明了 A/B 与 C/D 的收益/惩罚差异。
- 若后续医院认为提示过强，可只替换 `IGT_Intro.mp4` 为不透露牌堆规律的中性版本，组合流程和数据协议无需调整。

## 数据入口

先查询 `paradigm_name=COGNITIVE_BATTERY` 且 `meta.comboProtocolId=combo_memory_decision_eeg_battery` 的总清单，再按 `comboSessionId` 聚合：

- `LEADOFF`
- `EEG_PERSONAL_CALIB`
- `EEG_EyesOpen`
- `EEG_EyesClosed`
- `PAL`
- `NBACK`
- `IGT`

除 LeadOff 外，各正式脑电记录应带 `meta.eegBlockManifests`。缺项、组合状态非 `completed`、关键记录无 manifest 时需标记质控失败。

