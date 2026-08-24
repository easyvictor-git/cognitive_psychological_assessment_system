# 威斯康星分类 — Trial 技术文档

> **状态**：paradigm 2.0 / schema 2 · `wcst_game.dart`
> **模板**：Block × 难度阶梯 — [PARADIGM_BUILD_GUIDE.md](PARADIGM_BUILD_GUIDE.md)

**代码**：`lib/Pages/wcst_game.dart`、`wcst_task_config.dart`、`lib/Controller/wcst_behavior_controller.dart`

## C 组默认

64 张；6 连续正确换规则；反馈 750 ms。

## Trial 数据与时间戳

| 字段 | 含义 |
|------|------|
| `cardOnset` | 反应卡与参照卡实际绘制后的 onset；ERP 主锁 |
| `responseOnset` | 反应 |
| `feedbackOnset` / `feedbackOffset` | 配置实际显示反馈时的出现/消失；关闭反馈时为 null |
| `trialEnd` | 反馈窗结束、试次提交完成 |
| `rule` / `previousRule` / `nextRule` | 本试次实际应用规则、前一已完成类别规则、反应后的规则 |
| `ruleSwitched` | 本试次是否完成类别并切换规则 |
| `categoryIndexBefore` / `categoriesCompletedAfter` | 反应前所在类别及反应后的已完成类别数 |
| `consecutiveCorrectBefore/After` | 反应前后连续正确数 |
| `responseCard` / `selectedKeyCard` | 两张卡的完整 color/shape/number 属性 |
| `matchingDimensions[]` | 反应卡与所选参照卡同时匹配的全部维度，而非只保存当前规则 |
| `isPerseverative` | 错误反应是否仍按上一已完成规则匹配 |
| `deckSeed` | 反应卡牌序复现种子 |
| `phaseMarkers[]` | `card_onset`、`response_onset`、`feedback_onset/offset`、`rule_switch`、`trial_end` |

规则切换发生在结算之后，但 trial 的 `rule` 始终保存**作答时实际使用的规则**；不会把类别完成题误记为下一条规则。

## 预设

| 预设 | 用途 |
|------|------|
| 基础版（约24分钟组合） | 96卡；10连对换规则；600ms反馈；行为 + 反馈/切换锁定探索 |
| 行为学标准(C组) | 文献对标 |
| ERP前额探索 | 前额 ERP，试次更密 |
| 快速调试 | 16卡联调 |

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

- 本范式报告构建：`lib/Pages/wcst_combined_rpt.dart`（`WcstCombinedReportView`）
- 行为图表2类型：LineSeries 滚动准确率
