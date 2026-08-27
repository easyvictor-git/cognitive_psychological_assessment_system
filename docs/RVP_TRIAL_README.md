# RVP 数字哨兵 — Trial 技术文档

> **状态**：paradigm 2.1 / schema 3。逐数字事件、本地保存、EEG 副本、云端与历史读取均已接线。

**代码**：`lib/Pages/rvp_game.dart`、`lib/Pages/rvp_task_config.dart`、`lib/Controller/rvp_behavior_controller.dart`

## 1. 任务与行为学标准预设

中央连续呈现 2–9。被试监控 `2-4-6`、`3-5-7`、`4-6-8` 三条序列，并在第三个数字出现后按键。

| 项目 | 行为学标准(C组) |
|---|---|
| 速率 | 100 个数字/分钟，SOA 600 ms |
| 数字可见 / ISI | 100 / 500 ms |
| 正式长度 | 700 个数字，约 7 分钟 |
| 目标序列 | 三条并行监控 |
| 计划目标密度 | 约每 30 个数字嵌入 1 个目标 |
| 反应窗 | 1800 ms，可跨越后续数字 |
| 练习 | 60 个数字，目标更密，有反馈 |

公开 CANTAB 页面给出的核心参数是 2–9、每分钟 100 个数字、1 或 3 条序列和约 7 分钟。当前实现保存全部生成流并禁止未标记的偶然目标窗；它是独立实现，不能套官方常模。

设置页的 **六院基础版** 完整沿用上述行为学标准参数。其正式目标约 23 个，只适合作为目标锁定 ERP 的探索性数据；预设不提高目标密度，以免改变低基率持续注意任务的行为口径。

## 2. 连续流与固定 SOA

RVP 的最小数据单元是一个实际呈现数字，不是“按键后结束”的离散试次。数字显示、空屏和下一数字按固定 SOA 推进；按键不会改变后续 onset。

目标锚点的反应窗独立保存。即使下一数字已经出现，后续按键仍归属该锚点，RT 始终使用该目标第三拍自己的 onset。

## 3. schema 3 逐数字字段

| 字段 | 含义 |
|---|---|
| `globalDigitIndex`、`positionInSegment` | 全流位置和段内位置 |
| `digit`、`sequenceWindowKey` | 当前数字与以当前位结尾的三数字窗 |
| `targetSequenceHit`、`targetSequenceKey` | 0=普通数字，1/2/3=目标序列拍位 |
| `isTargetAnchor`、`isScorableSequence` | 是否目标第三拍、是否已具备完整三位历史 |
| `digitOnset`、`digitOffset` | 实际绘制与实际消失时间 |
| `soaMs`、`actualSoaMs` | 计划 SOA 与相邻实际 onset 间隔 |
| `responseOnsets[]`、`responseCount` | 归属该事件的全部按键 |
| `trialType` | `hit`、`miss`、`false_alarm`、`correct_rejection`、`premature_response` |
| `streamSeed` | 流生成种子；完整数字内容已经逐行保存 |
| `phaseMarkers[]` | `digit_onset`、`digit_offset`、`response_onset`、`target_outcome` |

每个 segment 的前两位没有完整三数字历史，按键显式标为 `premature_response`，不进入 A′ 的 false alarm 分母。

## 4. 指标与 EEG

- `probabilityOfHit = hit / (hit + miss)`
- `probabilityOfFalseAlarm = falseAlarm / (falseAlarm + correctRejection)`
- A′、命中 RT、漏报、虚报和分段警觉衰减均可从逐数字数据重算。
- ERP 主锁定点为目标第三拍 `digitOnset`；正确拒绝可作 control。标准 7 分钟版本目标数约二十余次，通常只适合探索性 target ERP；正式 P3 研究宜重复 Block 或使用单独的 ERP 高密度预设。

## 5. 存储与发表边界

- 本地文档目录：`rvp_behavioral_records/`
- EEG 录制目录副本：`RVP_<姓名>.json`
- 云端：`t_behavioral_records`，`paradigmVersion=2.1`

行为学标准预设可与参数相同的 RVP 文献做方法层面的比较。若改为旧版 1000 ms / 420 数字，应在论文中称为 slower adapted RVP，而不是标准 100 digits/min 版本。不能使用 Cambridge Cognition 的商业常模或百分位。

参考：[Cambridge Cognition RVP task page](https://cambridgecognition.com/rapid-visual-information-processing-rvp/)；字段口径见 [NDA CANTAB data structure](https://nda.nih.gov/data_structure?short_name=cantab01)。
