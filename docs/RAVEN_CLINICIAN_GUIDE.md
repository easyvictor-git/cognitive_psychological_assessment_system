# 渐进矩阵推理 — 临床 / 研究操作指南

> 适用对象：研究人员、医生、实验员
> 技术契约：[RAVEN_TRIAL_README.md](RAVEN_TRIAL_README.md)

## 1. 测量什么

任务要求被试从 6 或 8 个选项中选择缺失矩阵格，主要反映非言语抽象关系发现和流体推理表现。它不是完整智力测验，也不能单独给出 IQ。

## 2. 应选哪个版本

| 研究目的 | 推荐预设 | 说明 |
|---|---|---|
| 建立稳定基线、自建常模、跨被试比较 | **SPM结构科研固定版** | 固定原创 60 题，A–E 各12题，默认不限时 |
| 任务参数操纵、短版或重复实验 | **科研生成标准版** | 题量、种子、Block和时限可调 |
| 增加多属性/逻辑负荷 | 生成版 + 高级规则负荷 | 不是官方 APM，不应写作 APM |
| 前额 EEG 探索 | **ERP前额探索** | 24题×2 Block；用于增加可叠加反应，不用于常模 |

相同生成器版本、设置和种子会得到完全相同的题目。正式研究应在方案注册或方法部分记录 `protocolId`、`generatorVersion`、种子、题量、反馈和时限。

## 3. 与官方 Raven 的关系

固定版只对齐公开的管理结构，不是 Pearson 官方 SPM 的数字复刻：

- 没有官方题图、答案键、百分位、标准分或 IQ 换算；
- 不能引用 Pearson 常模解释本 App 的分数；
- 可以作为“原创渐进矩阵推理任务”开展科研、比较组间原始表现，并在完成信效度/IRT 标定后建立自己的常模；
- 论文方法建议写作：`a custom, deterministic progressive-matrices task with an SPM-like 5×12 administration structure`，不要写作“administered the official Raven SPM”。

若项目必须获得官方可比成绩，应另行采购并按 Pearson 授权条件施测；本 App 可保留官方成绩字段做外部效标，但不能把两套题的原始分直接等同。

## 4. 标准操作

1. 平板置于约 50–60 cm，避免反光；连接 EEG 后确认信号质量。
2. 选择预设。固定版应保持单 Block、不限时、正式无反馈。
3. 让被试完成独立练习题，确认理解“找规律并补全右下缺口”。
4. 正式段不要讲解规律或提示答案；可以按研究方案安排整体休息。
5. 结束后核对报告顶部协议，导出 JSON 并保存 `stimulusSignature`。

## 5. 结果解释

- 原始分：正式题答对数，遗漏按错误计。
- A–E 组正确率：用于描述随设计难度序位的表现变化。
- 正确 RT：只作过程指标；不限时任务中不宜简单解释为能力高低。
- 雷达图：本次任务内部的描述性百分比，不是人群百分位。
- `normativeComparisonEligible=false`：表示当前没有可合法、有效套用的官方常模。

在完成预测试前，`intendedDifficultyRank` 只是设计难度。建议先进行题目通过率、点二列相关、选项功能、内部一致性、重测信度与外部效标分析，再决定删题、重排和建模。

## 6. EEG

- 刺激锁定：使用 `stimulus_onset` 研究题面加工，但每题思考时长差异大。
- 刺激锁定：当前报告使用矩阵 `stimulus_onset` 比较 D/E 高规则负荷与 A–C 基础/中等负荷；遗漏仍保留题面 onset。
- `response_onset` 继续保存，可在离线分析中用于错误/正确反应锁定探索。
- 前额 5 导只能支持有限的前额过程描述，不应声称获得全头皮 Raven 特异 ERP。

## 7. 数据位置

- 行为本地：`Documents/raven_behavioral_records/`
- 录制目录：`RAVEN_<姓名>.json`
- EEG：同 session 录制目录内 CSV 与 manifest
- 云端：`t_behavioral_records`，版本 `2.1.0`、schema 3；每题保存完整 `itemSpecification`。
