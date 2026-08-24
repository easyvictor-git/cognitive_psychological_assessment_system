# Motor 运动筛查 — Trial 技术文档

**代码**：`lib/Pages/motor_game.dart`、`motor_task_config.dart`、`lib/Controller/motor_behavior_controller.dart`

## 范式定位（CANTAB）

| 本应用条目 | CANTAB 对应 | 说明 |
|-----------|-------------|------|
| **Motor 运动筛查** | Motor Screening Task | 随机位置十字「+」，点击中心；RT + 空间误差；默认 12 试 |
| **MOT 多目标追踪** | *非* Motor Screening | 动态球追踪，见 `mot_game.dart` |

## 筛查流程（默认 `MotorParadigmMode.screening`）

1. 注视「+」（可选，约 400 ms）
2. 屏幕随机位置出现**彩色闪烁十字**目标
3. 被试尽快点击十字中心
4. 记录反应时、触控点与目标中心距离（px）
5. ISI 后下一随机位置，重复 10–15 次（默认 12）

## 进阶模式（`MotorParadigmMode.fitts`）

Fitts 大小×距离网格，含起点黄点与远端青圆；供研究用，**非**标准筛查。

## 指标

| 字段 | 含义 |
|------|------|
| `rt` | 刺激呈现 → 触控（ms） |
| `distancePx` | 触控点与目标中心距离 |
| `paradigmFamily` | `CANTAB_MOTOR_SCREENING` / `CANTAB_MOTOR_FITTS` |

## 预设

- **基础版（辅助项）**：12 正式 + 3 练习；300 ms 注视、3000 ms 反应窗、300 ms ISI；不计入六个核心范式的 20 分钟预算
- **CANTAB 运动筛查**：12 正式 + 3 练习
- **Fitts 进阶**：16×4 组合（非筛查）
- **快速调试**：6 试


---

## 综合报告（行为 + 脑电）

> **更新**：2026-08-16 · 总览见 [PARADIGM_REPORT_README.md](PARADIGM_REPORT_README.md)

- 任务正常结束后进入对应 `*CombinedReportView`（Go/No-Go 为独立 `gonogo_rpt.dart`）。
- 共享壳：雷达 5 维、口语化智能解读、结局条、**可切换行为图表2**、前额 EEG。
- 参数/图表设计依据：[范式报告参数设计表.md](范式报告参数设计表.md)；原始调研备份：[参考资料.md](参考资料.md)。

- 本范式报告构建：`lib/Pages/motor_combined_rpt.dart`（`MotorCombinedReportView`）
- 行为图表2类型：rtTrend
