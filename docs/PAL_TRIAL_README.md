# PAL 配对联想学习 — Trial 技术文档（CANTAB）

**代码**：`lib/Pages/pal_game.dart`、`lib/Pages/pal_task_config.dart`、`lib/Controller/pal_behavior_controller.dart`

**范式族**：剑桥 CANTAB Paired Associates Learning · `paradigmVersion: 1.1`

---

## 1. 任务定义

- **学习（编码）**：`pairCount` 对图案分布在 `pairCount×2` 个位置，**逐框**呈现 `encodingMsPerBox` ms（C 组默认 3000 ms/框）。
- **回忆**：每次呈现一个 **cue** 图案（提示条 + 网格内翻开），点选配对位置的牌背。
- **阶段（stage）**：同一难度下学完 N 对后，进行 N 次回忆（每对一次 cue）。
- **重学**：阶段内若有错误且未达上限 `maxRetriesPerStage`，整阶段重学（C 组 ≤5）。
- **Block**：每 Block 重复完整配对数阶梯。

## 2. 配置项（`PalTaskConfig`）

| 类别 | 字段 | 说明 |
|------|------|------|
| 难度 | `difficultyScheduleMode` | `gradient` / `single` / `customList` |
| C 组 | `customDifficultyLevels` | 默认 `1,2,3,6,8` |
| 重复 | `trialsPerDifficultyLevel` | 每配对数阶段重复次数 |
| Block | `totalBlocks` | 1–4（可扩展至 20） |
| 练习 | `enablePractice`, `practicePairCount`, `practiceTrials` | 练习阶段次数 × 每阶段回忆数 |
| 编码 | `encodingMsPerBox` | 逐框时长（非全屏同时呈现） |
| 回忆 | `recallResponseWindowMs` | 0 = 不限时（C 组） |
| 重学 | `maxRetriesPerStage` | 阶段错误重学上限 |
| 布局 | `gridColumns` | 2–4 列翻牌网格 |

## 3. 试次状态机（单次回忆 trial）

```
[FIXATION] → [ENCODING 逐框] → [RECALL] → [ITI] → 下一回忆
                ↑ 阶段错误达上限前可 [STAGE_RETRY]
```

正式 Block 间：`ParadigmGameHelpers.onFormalBlockBoundary`。

## 4. EEG / 行为打标点

与 CSV `timestamp_ms` 对齐；**不**使用范式层 `sendEvent`。

### 4.1 题级字段（每次回忆一条 `PalTrialData`）

| 字段 | 含义 |
|------|------|
| `fixationOnset` | 注视点 |
| `encodingOnset` | 学习阶段开始 |
| `encodingEndOnset` | 学习结束 |
| `recallOnset` | 提示呈现（**主刺激锁时**） |
| `responseOnset` | 点选牌背 |
| `trialEnd` | 试次结束 |
| `rt` | recall→response（ms） |
| `stageId` | 阶段 ID |
| `phaseMarkers[]` | 细粒度列表 |

### 4.2 `phaseMarkers` 推荐锁时

| phase | 何时 | 分析建议 |
|-------|------|----------|
| `fixation_onset` | 注视 | 试次 epoch |
| `encoding_onset` | 学习开始 | 编码期起始 |
| `encoding_box_onset` | 每框翻开 | 学习负荷、逐位置编码 |
| `encoding_end` | 学习结束 | 编码→回忆转换 |
| `recall_onset` | cue 呈现 | **ERP 刺激锁**（Fz 等） |
| `recall_response` | 点击牌背 | 反应锁 |
| `recall_correct` / `recall_error` / `recall_miss` | 判定 | 正确/错误/超时 ERP |
| `stage_retry` | 阶段重学 | 重学 epoch |
| `trial_end` | 试次结束 | 分段基线 |

**前额 5 导**：主分析锁 `recall_onset`；探索性可看 `encoding_box_onset` 累积负荷、`encoding_end`→`recall_onset` 维持期。

**参考**：Cambridge Cognition PAL；Owen et al.；配对联想学习与海马/前额 EEG 文献。

## 5. 存储

- 本地：`Documents/pal_behavioral_records/`
- 录制：`PAL_<姓名>.json`


---

## 综合报告（行为 + 脑电）

> **更新**：2026-08-16 · 总览见 [PARADIGM_REPORT_README.md](PARADIGM_REPORT_README.md)

- 任务正常结束后进入对应 `*CombinedReportView`（Go/No-Go 为独立 `gonogo_rpt.dart`）。
- 共享壳：雷达 5 维、口语化智能解读、结局条、**可切换行为图表2**、前额 EEG。
- 参数/图表设计依据：[范式报告参数设计表.md](范式报告参数设计表.md)；原始调研备份：[参考资料.md](参考资料.md)。

- 本范式报告构建：`lib/Pages/pal_combined_rpt.dart`（`PalCombinedReportView`）
- 行为图表2类型：LineSeries 负荷准确率
