# PAL 图形—位置配对联结学习 — Trial 技术契约

**代码**：`lib/Pages/pal_game.dart`、`lib/Pages/pal_task_config.dart`、`lib/Controller/pal_behavior_controller.dart`

**范式族**：visuospatial paired-associates learning（视觉—空间配对联结学习）

**数据版本**：`paradigmVersion: 2.1`、`schemaVersion: 3`

> 本实现依据公开文献中的经典 PAL 任务结构独立开发，不是获授权的 CANTAB 交付。即使参数一致，也必须完成实现等值性、本地信效度与适用人群验证后，才能使用外部商业常模。

## 1. 任务定义

- 屏幕呈现 6 个位置；8 图形阶段呈现 8 个位置。
- 每个目标图形只出现一次，只与一个空间位置关联；其余位置为空。
- **编码**：所有盒子按随机顺序逐一打开，显示图形或空盒。
- **回忆**：编码完成后，图形在屏幕中央逐个出现；被试选择图形原来的盒子。
- **阶段尝试**：一个阶段只编码一次，然后回忆该阶段的全部图形。
- **重学**：阶段内只要有错误，整个阶段使用相同布局重新编码并再次回忆。
- **停止**：临床行为预设每阶段最多 10 次呈现（首次学习 + 最多 9 次重学）；达到上限仍未全对则结束任务。
- **正式阶段**：经典临床行为预设为 1→1→2→2→3→3→6→8，共 8 个计分阶段；首次记忆原始分最高 26。

旧版 1.x 的“两份相同图形配对、每个回忆前重新编码整盘”流程已废止。

## 2. 预设与可比性

| 预设 | 负荷 | 编码 | 尝试上限 | 提示锁定 | 用途 |
|---|---|---:|---:|---:|---|
| 基础版（约24分钟组合） | 1,1,2,2,3,3,6,8 | 3000 ms/框 | 2 | 500 ms | 保留首次记忆26分结构；失败后继续后续阶段；不可套商业常模 |
| 经典PAL临床结构（行为） | 1,1,2,2,3,3,6,8 | 3000 ms/框 | 10 | 0 ms | 复现公开临床模式的 8 阶段结构 |
| ERP前额研究（改编） | 2,3,6,8，各2阶段 | 1800 ms/框 | 3 | 650 ms | 提高提示锁定试次数并隔离触摸 |
| 快速调试 | 1,2 | 150 ms/框 | 1 | 100 ms | 仅工程联调 |

`publishedClassicStructure=true` 只表示结构和关键参数满足本项目的公开协议检查，**不代表常模等值**。所有数据均固定写入：

```json
{
  "normativeComparisonEligible": false,
  "normativeComparisonReason": "Independent implementation; equivalence ... not established."
}
```

## 3. 状态机

```text
FIXATION
  → ENCODING（所有盒子随机逐个打开）
  → RETENTION
  → RECALL_CUE（中央图形）
  → RESPONSE_ENABLED
  → RESPONSE / MISS
  → 下一图形
  → STAGE_COMPLETE
      ├─ 全对：下一负荷
      ├─ 有错且未达上限：STAGE_RETRY → 同布局重学
      └─ 达上限：停止或按配置继续
```

Block 边界仍使用 `ParadigmGameHelpers.onFormalBlockBoundary`，每个 Block 重复完整难度阶梯。

## 4. 数据模型

### 4.1 `PalStageAttemptData`（一次完整学习—回忆循环）

| 字段 | 含义 |
|---|---|
| `stageAttemptId` | `stageId + attemptIndex` 唯一标识 |
| `patternCount`, `boxCount` | 记忆负荷和空间位置数 |
| `attemptIndex`, `maxAttempts` | 本阶段第几次学习及上限 |
| `stageSeed` | 布局与图形生成种子 |
| `boxPatternIds[]` | 每个盒子的图形 ID；空盒为 `null` |
| `recallPatternIds[]` | 中央提示顺序 |
| `encodingEvents[]` | 每个盒子的真实 onset/offset、图形/空盒、图形种子 |
| `stimulusSpecification` | 完整径向网格坐标、每盒内容、所有图案的形状/颜色/填充/归一化坐标、编码与回忆顺序 |
| `recallTrialIndexes[]` | 关联的回忆记录 |
| `errorCount`, `completed`, `willRetry` | 阶段结局 |
| `taskDiscontinued` | 是否因该尝试结束任务 |
| `stageOutcome` | `completed` / `retry` / `discontinued` / `failed_continue`；直接由已持久化的阶段尝试推导 |

### 4.2 `PalTrialData`（每个中央提示一行）

| 字段 | 含义 |
|---|---|
| `stageId`, `stageAttemptId` | 关联阶段与学习轮次 |
| `attemptIndex`, `isFirstAttempt` | 首次学习或重学 |
| `patternCount`, `boxCount` | 负荷 |
| `patternId`, `patternSeed` | 可复现的目标图形 |
| `patternVisualSpecification` | 本题中央提示实际使用的完整图案绘制参数 |
| `correctBoxIndex`, `selectedBoxIndex` | 正确与选择位置 |
| `recallOnset` | 中央提示图形实际显示 onset |
| `responseEnabledOnset` | 盒子开始可点击 |
| `responseOnset`, `feedbackOnset` | 反应与可见反馈 |
| `rt` | cue→response，已做帧补偿 |
| `decisionRt` | response-enabled→response，已做帧补偿 |

## 5. EEG 事件

时间戳均使用 Unix ms，与 EEG CSV `timestamp_ms` 对齐；不使用范式层 `event.edf` 作为 trial 主索引。

| phase | 说明 |
|---|---|
| `stage_attempt_start` | 一次阶段学习开始 |
| `fixation_onset` | 注视 |
| `encoding_onset` | 编码期开始 |
| `encoding_box_onset` / `encoding_box_offset` | 单个位置打开/关闭；onset 在绘制后的 post-frame 回调记录，meta 含 `renderConfirmed=true` 及完整图案参数 |
| `encoding_end` | 全部位置编码完成 |
| `retention_onset` | 保持期开始 |
| `recall_cue_onset` | 中央提示图形；主刺激锁定点 |
| `response_enabled` | 允许触摸；ERP 改编预设在 cue 后 650 ms |
| `recall_response` | 位置选择 |
| `recall_correct/error/miss` | 行为结局 |
| `feedback_onset` | 实际显示反馈时才存在 |
| `stage_retry/complete` | 重学或阶段达标；事件随 `PalStageAttemptData.phaseMarkers` 持久化，不依赖下一试次的临时 marker 缓冲区 |
| `task_discontinued` | 达上限停止 |

综合报告的主要 EEG 对比为：首次学习中的高负荷（6–8图形）与低负荷（1–3图形）。正确/错误仅保留为探索性分析，避免错误试次数不足。

## 6. 行为指标

- `firstAttemptMemoryScore`：各阶段第一次学习后正确定位的图形数。
- `firstAttemptAccuracy`：首次正确数 / 首次机会数。
- `totalErrors`：所有正式尝试的原始错误数。
- `stagesCompleted`：最终达到全对的阶段数。
- `stagesCompletedOnFirstAttempt`：第一次呈现即全对的阶段数。
- `totalStagePresentations`：正式阶段呈现总次数，包括重学。
- `maxPatternCountCompleted`：最高完成负荷。
- `meanAttemptsToSuccess`：已完成阶段达到全对所需的平均学习次数。

`totalErrorsAdjusted` 暂为 `null`：商业测验的调整计分与常模映射没有在本项目中伪造。

## 7. 保存、报告与云端

- 本地：`Documents/pal_behavioral_records/<id>.json`
  - `summary`
  - `stage_attempt_data[]`
  - `trial_data[]`
- EEG 录制目录：`PAL_<被试>.json`
  - `meta`、`summary`、`stageAttempts[]`、`trials[]`
- 云端：`t_behavioral_records`
  - `paradigmName=PAL`
  - `paradigmVersion=2.1`
  - `trialsData.meta/summary/stageAttempts/trials`
- 综合报告：`lib/Pages/pal_combined_rpt.dart`
  - 首次记忆、学习后表现、学习效率、最高负荷、阶段完成
  - 图表2：各负荷首次正确率 + 原始错误数
- 历史 1.x 本地 JSON：`report_from_local.dart` 保留字段迁移与报告回读。

## 8. 参考结构

- [Cambridge Cognition：Paired Associates Learning](https://cambridgecognition.com/paired-associates-learning-pal/)：公开任务流程、用途和结果指标类别。
- Barnett et al. (2016), *The Paired Associates Learning (PAL) Test: 30 Years of CANTAB Translational Neuroscience*，DOI：`10.1007/7854_2015_5001`。
- de Rover et al. (2011), *Hippocampal dysfunction in patients with mild cognitive impairment*，DOI：`10.1016/j.neuropsychologia.2011.03.037`。
- EPIC-Norfolk 大样本研究：公开使用 FTMS，并报告经典完整协议的原始最高分为 26；本文档据公开临床模式资料采用 8 阶段和每阶段至多 10 次呈现。
