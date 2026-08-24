# 渐进矩阵推理（RAVEN）Trial 技术文档

> 实现版本：2.1.0 / schema 3（2026-08-19）
> 代码：`lib/Pages/raven_task_config.dart`、`lib/Pages/raven_game.dart`、`lib/Controller/raven_behavior_controller.dart`

## 1. 科研定位与边界

本任务测量非言语抽象关系推理。App 提供两种协议：

1. `spm_structure_original_60_v1`：SPM 结构科研固定版。固定 A–E 五组、每组 12 题、组内及组间递增；A/B 为六选一，C–E 为八选一；正式题固定顺序、固定种子、固定题面和答案位置，默认不限时。
2. `pgm_style_generated_v2`：科研生成版。可调题量、规则负荷、Block、时限和生成种子。

两种协议的题面均为项目原创，不含 Pearson 的 Raven 题图、答案键、评分表或常模。因此：

- `officialRavenItemContent=false`
- `normativeComparisonEligible=false`
- 结果不得直接套用官方百分位、标准分或 IQ 换算。
- `spmAdministrationStructureConformant=true` 只表示 60 题、五组、顺序、不限时、无正式反馈等公开管理结构一致，不表示题目等值。

固定版的意义是形成稳定、可复测和可积累自有常模的研究题包。其“目标难度序位”是设计序位，不是经 IRT 或人群标定得到的官方难度。

## 2. 题目生成契约

生成器版本：`rpm_research_generator_2.0.0`。

每格由下列可序列化属性构成：

| 属性 | JSON/枚举 | 说明 |
|---|---|---|
| 形状 | `shape` | 圆、三角、方形、菱形、五边形、箭头 |
| 填充 | `fill` | 空心、灰色、实心 |
| 大小 | `size` | 3 级 |
| 旋转 | `rotation` | 45° 步进；旋转题强制使用非对称图形 |
| 数量 | `number` | 1–4 个 |
| 位置 | `position` | 3×3 子位置锚点 |
| 线段 | `lineMask` | 上/右/下/左四方向位掩码 |

关系库包括 `progression`、`distributionThree`、`XOR`、`OR`、`AND` 和 `consistentUnion`。固定版随 A→E 增加矩阵维度、备选数、同时变化属性数和逻辑关系负荷。所有错误选项由正确项的属性近邻扰动产生，并进行视觉签名去重。

复现一题至少需要：`generatorVersion + protocolId + itemSeed + itemId`。每次作答还保存 `stimulusSignature`，用于发现版本漂移或意外题面变化。

## 3. Schedule 与状态机

```
[练习题 P1…Pn] → [FIXATION] → [MATRIX + CHOICES] → [RESPONSE/超时]
                                      ↑                   ↓
                                      └────── [ISI] ──────┘
```

- 练习题使用独立 `P` 编号和独立种子，不重复正式 A1–E12。
- 固定版正式段为单 Block、A1→E12，不随机化。
- 科研生成版同一 Block 使用同一题包；多 Block 重复题包用于计划内重复测量。
- 正式反馈默认关闭；练习反馈可开。

## 4. 事件标记与 EEG 对齐

| 事件 | 字段/marker | 含义 |
|---|---|---|
| 注视 | `fixationOnset` / `fixation_onset` | “+”首帧（epoch ms，含帧补偿） |
| 题面 | `stimulusOnset` / `stimulus_onset` | 矩阵与选项首帧 |
| 按键 | `responseOnset` / `response_onset` | 选择发生时刻，meta 含 `choice` |
| 结束 | `trialEnd` / `trial_end` | 本试次结束，meta 含 `correct` |

App 的默认 ERP 预览采用 **matrix stimulus-locked**：D/E 高规则负荷为 focus，A–C 基础/中等负荷为 control；有反应和遗漏均保留题面 onset。`responseOnset` 仍可供离线 response-locked 错误监测探索，但不再被报告优先当成矩阵出现时间。前额 5 导结果仅作探索。

**基础版（约24分钟组合）** 使用科研生成版 15 题、2 练习、固定种子 `20260819`、15 秒作答窗、500 ms 注视与 500 ms ISI。15 题沿生成器的 60 级难度轴等距取样并覆盖 A–E 结构层级；它是固定原创研究题组，不是 Pearson 官方短版，不能套用 SPM 常模或 IQ 换算。

## 5. Trial 数据（schema 3）

除通用字段外，每条 trial 保存：

- 协议：`protocolId`、`generatorVersion`
- 题目标识：`itemId`、`setLabel`、`withinSetIndex`、`itemIndex`
- 结构：`matrixDimension`、`choiceCount`、`configuration`
- 认知规则：`logicRules`、`activeAttributes`
- 复现：`itemSeed`、`trialSeed`、`stimulusSignature`
- 完整题面：`itemSpecification`，含 `matrixCells[]`、`choices[]`、`rules[]`、正确选项、结构、种子和签名；分析时无需依赖当前版本生成器反推旧题
- 反应：`correctChoice`、`selectedChoice`、`isCorrect`、`isMiss`、`rt`
- 时间：四类 onset/end 与 `phaseMarkers`

Session meta 同时保存完整 `taskConfig`、生成种子、结构符合性和常模资格标记。

## 6. 保存、上云与历史报告

- App 本地：`Documents/raven_behavioral_records/<localId>.json`
- EEG 录制目录副本：`RAVEN_<姓名>.json`
- 云端：`t_behavioral_records`，`paradigmName=RAVEN`，`paradigmVersion=2.1.0`
- 历史记录读取器兼容 v1 数据；缺失的新字段标记为 `legacy_unknown`。

报告只给原始分、总正确率、A–E 各组正确率、遗漏率与正确 RT 中位数。遗漏计入正式题正确率分母。报告不再计算未经验证的“参考百分位”。

## 7. 方法学依据

- Pearson 公开产品页确认 SPM 为 60 题、A–E 五组各 12 题、通常 20–45 分钟且不限时：<https://www.pearsonassessments.com/en-us/Store/Professional-Assessments/Cognition-%26-Neuro/Non-Verbal-Ability/Raven%27s-Standard-Progressive-Matrices-%28SPM%29-and-Raven%27s-Standard-Progressive-Matrices-Plus-%28SPM-Plus%29/p/100000504>
- Barrett 等（2018）PGM 提供 progression、XOR、OR、AND、consistent union 与形状/线段/大小/颜色/位置/数量属性框架：<https://github.com/google-deepmind/abstract-reasoning-matrices>
- Zhang 等（2019）RAVEN 数据集提供分层图形配置和随机图像语法的研究框架：<https://github.com/WellyZhang/RAVEN>

本项目是对这些公开研究思想的独立 Dart 实现，没有复制上述仓库代码或 Pearson 题目。
