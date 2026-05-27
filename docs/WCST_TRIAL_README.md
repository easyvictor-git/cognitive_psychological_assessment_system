# 威斯康星分类 — Trial 技术文档

> **状态**：v0.1 可初步测试 · `wcst_game.dart`  
> **模板**：Block × 难度阶梯 — [PARADIGM_BUILD_GUIDE.md](PARADIGM_BUILD_GUIDE.md)

**代码**：`lib/Pages/wcst_game.dart`、`wcst_task_config.dart`、`lib/Controller/wcst_behavior_controller.dart`

## C 组默认

64 张；6 连续正确换规则；反馈 750 ms。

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
