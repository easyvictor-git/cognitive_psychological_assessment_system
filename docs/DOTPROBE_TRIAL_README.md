# 点探测 — Trial 技术文档

> **状态**：v0.1 可初步测试 · `dotprobe_game.dart`  
> **模板**：Block × 难度阶梯 — [PARADIGM_BUILD_GUIDE.md](PARADIGM_BUILD_GUIDE.md)

**代码**：`lib/Pages/dotprobe_game.dart`、`dotprobe_task_config.dart`、`lib/Controller/dotprobe_behavior_controller.dart`

## C 组默认

情绪-中性配对；探测点；SOA C 组。

## 时间戳（待联调细化）

| 字段 | 含义 |
|------|------|
| `stimulusOnset` | 主刺激出现 |
| `responseOnset` | 反应 |
| `trialEnd` | 试次结束 |

## 预设

| 预设 | 用途 |
|------|------|
| 行为学标准(C组) | 文献对标 |
| ERP前额探索 | 前额 ERP，试次更密 |

## 自测清单

- [ ] Config → Tutorial → Game 跑通  
- [ ] Block 停录 / manifest  
- [ ] JSON onset 与 CSV 抽检


---

## 综合报告（行为 + 脑电）

> **更新**：2026-08-16 · 总览见 [PARADIGM_REPORT_README.md](PARADIGM_REPORT_README.md)

- 任务正常结束后进入对应 `*CombinedReportView`（Go/No-Go 为独立 `gonogo_rpt.dart`）。
- 共享壳：雷达 5 维、口语化智能解读、结局条、**可切换行为图表2**、前额 EEG。
- 参数/图表设计依据：[范式报告参数设计表.md](范式报告参数设计表.md)；原始调研备份：[参考资料.md](参考资料.md)。

- 本范式报告构建：`lib/Pages/dotprobe_combined_rpt.dart`（`DotProbeCombinedReportView`）
- 行为图表2类型：rtTrend
