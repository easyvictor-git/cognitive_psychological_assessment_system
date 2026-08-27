# CGT 剑桥赌博任务 — Trial 技术文档

> **状态**：paradigm 2.1 / schema 3。采用公开 CGT 两阶段结构的独立实现；不是 Cambridge Cognition 官方软件，也不含官方常模。

**代码**：`lib/Pages/cgt_game.dart`、`lib/Pages/cgt_task_config.dart`、`lib/Controller/cgt_behavior_controller.dart`

## 1. 任务与行为学标准预设

每题先根据 10 个红/蓝盒的比例选择更可能藏有黄色代币的颜色，再从逐个出现的下注比例中选择下注。当前 UI 保留项目原有的红/蓝计数面板，而不是官方软件的一排 10 个独立小盒；概率信息和任务逻辑等价，但论文必须说明这是视觉呈现上的改编。

| 项目 | 行为学标准(C组) |
|---|---|
| 练习 | 4 题 |
| 正式 | 8 个下注区块 × 9 种红蓝比例 = 72 题 |
| 红蓝比例 | 9:1 到 1:9，含 5:5 |
| 下注方向 | 4 个升序、4 个降序，顺序由 session seed 平衡 |
| 下注比例 | 5%、25%、50%、75%、95% 当前积分 |
| 每档出现 | 5 秒；未点击则自动选择最后一档 |
| 积分 | 每个 9 题区块开始重置为 100；积分低于 2 时提前结束该区块 |

黄色代币盒位通过 `0..9` 均匀抽样；`tokenBoxIndex` 与由此确定的 `winningColor` 同时保存。可见概率、开奖结果和随机种子都能离线复核。

## 2. 状态机

```text
FIXATION
  → COLOR_DECISION
  → BETTING（5 个比例依次出现，升序或降序）
  → OUTCOME
  → ITI
```

积分低于 2 时跳过当前 9 题区块剩余计划题，并在 `sessionMeta.assessmentBlockAborts[]` 保存区块号、终止积分、已完成题号和跳过题数。下一下注区块重新从 100 分开始。

## 3. schema 3 字段和打标

| 字段 / phase | 含义 |
|---|---|
| `decisionOnset` / `decision_display_onset` | 红蓝概率信息实际出现 |
| `colorResponseOnset` / `color_response_onset` | 颜色选择 |
| `bettingOnset` / `betting_onset` | 下注序列开始 |
| `bet_option_onset` | 每一档下注比例实际点亮；meta 含比例和序号 |
| `responseOnset` / `bet_response_onset` | 下注选择；meta 含金额、比例、是否自动 |
| `outcomeOnset` / `outcomeOffset` | 输赢反馈实际出现和消失 |
| `assessmentBlockIndex` | 1–8 的下注区块 |
| `redCount`、`blueCount`、`tokenBoxIndex` | 完整概率与结果上下文 |
| `betPercent`、`betAmount`、`betAscending` | 下注比例、实际积分和顺序条件 |
| `pointsBefore`、`pointsAfter` | 每题前后积分 |
| `majorityColor`、`choseMajority`、`chosenProbability` | 决策质量可复算字段 |
| `colorDecisionRt`、`betDecisionRt` | 两阶段分开的反应时间 |
| `trialSeed`、`phaseMarkers[]` | 重现和 EEG 事件 |

## 4. 主要指标

- Quality of decision making：非 5:5 题选择多数颜色的比例。
- Deliberation time：颜色呈现到颜色选择。
- Risk taking：选择多数颜色的题中平均下注比例。
- Overall proportion bet：全部已下注题平均比例。
- Risk adjustment：下注随 9:1、8:2、7:3、6:4 概率变化的梯度。
- Delay aversion：降序与升序平均下注比例之差。

5:5 题不进入“多数颜色选择”指标。风险指标应明确是否只纳入选择多数颜色的题，避免与不同论文口径混用。

## 5. 存储与发表边界

- 本地文档目录：`cgt_behavioral_records/`
- EEG 录制目录副本：`CGT_<姓名>.json`
- 云端：`t_behavioral_records`，`paradigmVersion=2.1`

当前结构可以按 adapted computerized CGT 发表，并与使用相同 72 题、下注比例和升降序结构的论文比较原始指标。由于 UI、声音、指令、随机序列和商业评分并非官方实现，不能声称“使用 CANTAB CGT”、不能套官方常模或百分位。

设置页的 **六院基础版** 完整保留 72 题、8×9比例和升降序结构，但采用 2 秒下注档及 4 秒颜色选择上限，以降低长电池中的无聊与疲劳污染。该版本可以比较参数匹配的 QDM、risk taking、risk adjustment 等原始指标；delay aversion 不能与经典 5 秒版本直接比较。结果 onset 可用于反馈锁定探索，但赢/输事件数由被试选择和随机结果共同决定，不能预先保证条件平衡。

参考：公开两阶段与 5/25/50/75/95% 结构见 [Steyvers et al., 2020](https://pmc.ncbi.nlm.nih.gov/articles/PMC6980771/)；8×9、4 个升序和 4 个降序的公开方法实例见 [Brain, 2008](https://doi.org/10.1093/brain/awn066)；任务目标与指标见 [Cambridge Cognition CGT task page](https://cambridgecognition.com/cambridge-gambling-task-cgt/)；2 秒下注档以降低无聊效应的改编实例见 [Zois et al., 2014](https://pmc.ncbi.nlm.nih.gov/articles/PMC4107466/)。
