# SOC 球塔规划 Trial 技术文档

**代码**：`lib/Pages/soc_game.dart`、`lib/Pages/soc_task_config.dart`、`lib/Pages/soc_ball_stacks.dart`、`lib/Controller/soc_behavior_controller.dart`

## 1. 任务定义

- 三根柱、彩色球（球号 1=最小），每次只移顶球。
- **汉诺塔规则**（默认开启）：不能把小球放在大球上；非法落子拒绝且记入 `illegalMoveAttempts`。
- **CANTAB C 组**：最少步数 2–5 的 8 题 × 每题 6 次；`responseWindowMs=0` 为不限时。
- **题表**：12 题起始/目标由 BFS 校验最少步数（`socComputeMinMoves`）；分布 2×2 步、2×3 步、4×4 步、4×5 步。重生成：`dart run tool/soc_generate_problems.dart`

## 2. 试次状态机

```
[FIXATION] → [PROBLEM] → (合法 move / illegal_move) → 达成目标 → [ISI] → 下一题
```

## 3. 时间戳与 phaseMarkers

| 阶段 | phase / 字段 |
|------|----------------|
| 注视 | `fixation_onset` |
| 题面呈现 | `problem_onset` |
| 首次合法动 | `firstMoveOnset` |
| 落子 | `move` / `illegal_move` |
| 完成 | `problem_solved` / `problem_end` |

行为 JSON v1.1，`paradigmFamily: CANTAB_SOC`。

## 4. 配置 UI

配置页可改：CANTAB 排期、每题重复、Block、练习、时限、汉诺塔规则、EEG 打标点说明。


---

## 综合报告（行为 + 脑电）

> **更新**：2026-08-16 · 总览见 [PARADIGM_REPORT_README.md](PARADIGM_REPORT_README.md)

- 任务正常结束后进入对应 `*CombinedReportView`（Go/No-Go 为独立 `gonogo_rpt.dart`）。
- 共享壳：雷达 5 维、口语化智能解读、结局条、**可切换行为图表2**、前额 EEG。
- 参数/图表设计依据：[范式报告参数设计表.md](范式报告参数设计表.md)；原始调研备份：[参考资料.md](参考资料.md)。

- 本范式报告构建：`lib/Pages/soc_combined_rpt.dart`（`SocCombinedReportView`）
- 行为图表2类型：LineSeries 双轴难度
