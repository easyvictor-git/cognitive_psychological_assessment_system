# 爱荷华赌博 — Trial 技术文档

> **状态**：行为版本 `2.0`、schema `2`；研究组合使用经典 100 选固定收益表。

**代码**：`lib/Pages/igt_game.dart`、`igt_task_config.dart`、`lib/Controller/igt_behavior_controller.dart`

## 1. 经典研究预设

- 起始金额：2000。
- 正式选择：100 次；无练习。
- 四副牌外观保持中性且一致，不显示好/坏牌提示，不显示正式进度。
- 每副牌最多抽取 40 次；每副牌按自己的抽取序号推进 10 张收益表并循环。
- 每次选择后反馈 900 ms；记录收益、损失、净变化和余额。

10 张一个周期的固定收益为：

| 牌堆 | 每次收益 | 10 张惩罚序列 | 10 张净结果 |
|---|---:|---|---:|
| A | 100 | 0,0,150,0,300,0,200,0,250,350 | -250 |
| B | 100 | 0,0,0,0,0,0,0,0,1250,0 | -250 |
| C | 50 | 0,0,50,0,50,0,50,0,50,50 | +250 |
| D | 50 | 0,0,0,0,0,0,0,0,0,250 | +250 |

协议 ID 写入 `meta.protocolId=igt_classic_10_card_schedule_repeated_v1`。当前研究组合按项目方要求播放医院提供的 IGT 教学视频；该视频直接说明 A/B 与 C/D 的收益/惩罚差异，记录中标记 `meta.teachingMaterialId=igt_video_rule_disclosure_v1`，分析和论文方法部分应如实记录这一指导条件。若后续改为中性说明，记录会标记为 `igt_text_neutral_v1`，两版数据不能无标记混合。

## 2. Trial 与事件字段

| 字段 | 含义 |
|---|---|
| `stimulusOnset` | 四副牌可选择界面实际出现时间 |
| `responseOnset` | 被试选择牌堆时间 |
| `trialEnd` | 本次反馈结束时间 |
| `deckId` | A/B/C/D |
| `deckDrawIndex` | 该牌堆第几次被抽取（1-based） |
| `rewardAmount` / `penaltyAmount` | 本次收益与损失 |
| `netChange` / `balanceAfter` | 净变化与反馈后余额 |
| `feedbackOnset` / `feedbackEnd` | 实际反馈开始/结束 |
| `phaseMarkers[]` | `choice_onset`、`reward_onset`、有损失时的 `penalty_onset`、`feedback_onset`、`feedback_end` |
| `trialSeed` | 试次随机种子；经典收益不依赖此种子 |

ERP/FRN 分析优先锁定 `feedbackOnset`，并使用 `rewardAmount`、`penaltyAmount`、`netChange` 分条件；决策前分析锁定 `stimulusOnset` 或 `responseOnset`，不能用反馈结束时间替代。

## 3. 质控与可比性

- 正式记录应有 100 次选择；任一牌堆不得超过 40 次。
- 下载后逐牌堆用 `deckDrawIndex` 重算收益表，并核对余额递推。
- 常用行为指标为 `(C+D)-(A+B)`，建议同时报告五个 20-trial block 的学习曲线。
- 这是公开文献常见经典收益结构的实现，不宣称与某一商业软件的界面、常模或专有评分完全相同。

---

## 综合报告（行为 + 脑电）

- 报告构建：`lib/Pages/igt_combined_rpt.dart`（`IgtCombinedReportView`）
- 行为图表2类型：选牌序列 + 余额
