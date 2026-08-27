# Go/No-Go 快速刹车 — Trial 技术文档

> **状态**：paradigm 2.0 / schema 2。固定 SOA、实际 onset/offset、结局标签和历史读取已接线。

**代码**：`lib/Pages/gonogo_game.dart`、`lib/Pages/gonogo_task_config.dart`、`lib/Controller/gonogo_behavior_controller.dart`

## 1. 行为学标准预设

| 项目 | 设置 |
|---|---|
| 正式题量 | 80 题：60 Go、20 No-Go |
| No-Go 比例 | 25% |
| 刺激 / ISI | 300 / 700 ms，固定 onset 间隔 1000 ms |
| 反应截止 | onset 后 500 ms |
| 练习 | 10 题，有反馈 |
| 正式反馈 | 关闭 |
| 序列约束 | 第一题为 Go；连续 No-Go 不超过 2 个 |

按键只记录反应，不会提前结束刺激或试次，因此所有题保持相同的 onset-to-onset 间隔。标准预设不额外插入逐题 fixation；自定义配置可以启用。

Go/No-Go 没有唯一全球标准版本。论文必须完整报告刺激映射、Go/No-Go 比例、刺激时长、SOA、反应窗、总题量、练习和反馈，不能只写“采用标准 Go/No-Go”。

## 2. 结局和事件字段

| 字段 | 含义 |
|---|---|
| `condition` | `go` / `nogo` |
| `outcomeLabel` | `go_hit`、`go_miss`、`nogo_correct_rejection`、`nogo_false_alarm` |
| `stimulusOnset` / `stimulusOffset` | 实际出现和消失时间 |
| `actualStimulusDurationMs` | 实际可见时长 |
| `plannedOnsetToOnsetMs` / `actualOnsetToOnsetMs` | 计划与实测 SOA |
| `responseOnset` / `responseCount` | 首次反应和全部反应数 |
| `rt` | 正确 Go 或 No-Go 错按的 onset-locked RT |
| `phaseMarkers[]` | fixation、stimulus、response、stimulus offset、trial outcome |
| `scheduleSeed` / `trialSeed` | 整体顺序和题级种子 |

主要行为指标是 Go 正确率/遗漏、No-Go commission error、正确 Go RT 与变异。No-Go 正确拒绝和错误按键都被显式保存，可用于 N2/P3 或错误相关探索。

## 3. 存储与发表边界

- 本地文档目录：`gonogo_behavioral_records/`
- EEG 录制目录副本：`GONOGO_<姓名>.json`
- 云端：`t_behavioral_records`，`paradigmVersion=2.0`

当前版本可以作为明确定义的视觉 Go/No-Go 研究任务发表，但没有可直接套用的通用常模。前额 ERP 常见比较是 No-Go correct rejection vs Go hit；80 题仅有 20 个 No-Go，剔除伪迹后通常偏探索性，ERP 预设应增加题量。

设置页的 **六院基础版** 保留 75%/25%、300/700 ms 和固定 1000 ms SOA，把正式题量增加到 160 题（120 Go、40 No-Go），约 2.8 分钟含练习。它是四项固定范式中主要承担前额 No-Go N2/P3 的版本；仍须报告清理后的实际正确 epoch 数。
