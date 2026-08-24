# 基础版参数预设（核心计划约 23 分钟）

## 1. 设计口径

设置页中的 **基础版（约24分钟组合）** 按以下顺序取舍：

1. 六个核心范式的计划时序约 22–24 分钟，实际总时长仍控制在 30 分钟以内。
2. 优先保留论文方法段中常见、容易复现的任务结构和主要行为指标。
3. 在不明显拉长时长的前提下，保留刺激锁定、反馈锁定和连续追踪期的 EEG 分析条件。

Motor 与 RT 是触控/反应质控辅助项，使用 **基础版（辅助项）**，不纳入六个核心范式的有效性与时间预算。

## 2. 最终参数与时间预算

| 范式 | 基础版关键参数 | 计划时间 | 主要可比指标 | EEG 主用途 |
|---|---|---:|---|---|
| Stroop | 4 色；96 正式 + 8 练习；一致/不一致各 48 题；450 ms 刺激；1500 ms 反应窗 | 4.0 min 计划 | 一致/不一致正确率和正确 RT 差 | 每条件 48 个原始 epoch，冲突 ERP 更稳 |
| N-back | 0/2-back；每负荷 60 试；8 练习；目标 30%；500 ms 刺激；固定 2000 ms onset 间隔 | 4.3 min | 负荷、hit/miss/FA/CR、d-prime | 每负荷 60 个刺激 epoch；总目标约 36 |
| PAL | 1,1,2,2,3,3,6,8；3000 ms/框；首次记忆满分 26；最多 2 次学习；500 ms 提示锁定；3 s 回忆窗 | 5.2 min 首次学习估算 | 首次记忆原始分、各负荷错误与重学 | 编码 onset、回忆提示 onset；高/低负荷 |
| MOT | 8 球；2/3/4 目标；每负荷 4 试；2 练习；8 s 追踪 | 3.0 min 典型估算 | 各负荷正确率/F1 | 8 s 追踪期时频；cue/motion onset |
| WCST | 96 卡；10 连对换规则；最多 6 类；4 练习；600 ms 反馈 | 3.5 min 典型估算 | 类别数、持续性错误、规则切换 | 增加错误反馈和切换周边 epoch，达到探索性门槛 |
| Raven | 原创生成版 15 题 + 2 练习；固定种子 `20260819`；15 s/题；A–E 结构难度轴等距取样 | 2.6 min 典型；4.5 min 超时上限 | 本项目固定题组原始正确率、难度趋势 | 矩阵 onset；规则负荷探索 |
| **六项合计** | 不含教程、范式切换和人工休息 | **约 22.5 min** |  |  |
| RT（辅助） | 简单/选择反应各 20 试 + 4 练习；随机前期间 1000–2500 ms | 约 2.2 min，不计核心 | RT 中位数与变异 | 仅质控/协变量 |
| Motor（辅助） | 12 正式 + 3 练习；56 dp 随机目标 | <1 min，不计核心 | 触控 RT、命中和空间误差 | 仅质控/协变量 |

“约 22.5 分钟”使用代码中的计划时序估算：Stroop 约 4.0 分钟、N-back 约 4.3 分钟、PAL 约 5.2 分钟、MOT 约 3.0 分钟、WCST 假定每张卡反应 1.5 秒后约 3.5 分钟、Raven 假定每题反应 8 秒后约 2.6 分钟。PAL 重学以及 WCST/MOT/Raven 自定步反应会增加实测时间；教程、切换与人工休息不在表内，因此这是研究计划值，不是自动强制中止的 watchdog。

## 3. 可比性边界

- Stroop、N-back、MOT 和 WCST 可按相同条件、试次数、时序和指标与论文数据做方法学层面的比较；跨设备比较仍需报告屏幕、输入方式、样本和剔除规则。
- PAL 保留经典负荷序列、3000 ms/框和首次记忆 26 分结构，但只允许 2 次学习且图案/评分实现独立，因此不能套用 CANTAB 商业常模、百分位或 Total Errors Adjusted。
- Raven 使用固定种子的原创 15 题，覆盖 A–E 结构难度层级；它不是 Pearson SPM 官方题目或经验证的官方短版，不能换算官方百分位或 IQ。论文中应报告为“progressive-matrix-style fixed research form”。
- 对 ERP 来说，Stroop 的两类条件和 N-back 的负荷比较已有较稳定的原始 epoch 数；N-back target 与 WCST 错误反馈/规则切换仍属勉强或探索级。正式成分研究应报告伪迹剔除后的实际 epoch 数，不应用计划题数替代。

## 4. 参数入口

八个相关范式的设置页都会在原有行为学、ERP、调试预设前显示基础版选项。选择后，`presetLabel` 和全部参数会随 session meta、本地 JSON、录制目录副本及云端行为记录一起保存。

## 5. 主要方法学来源

- Stroop：四选一手动反应、四种颜色及刺激/间隔参数的计算机化实现示例，见 [Samuels et al., 2013](https://pmc.ncbi.nlm.nih.gov/articles/PMC3539116/)；基础版保留四颜色与两类一致性，但缩短总试次数。
- N-back：任务定义与神经影像研究的通用性见 [Owen et al., 2005](https://pubmed.ncbi.nlm.nih.gov/15846822/)；500 ms 刺激与固定试次时序的 EEG 实现实例见 [Wan et al., 2020](https://pmc.ncbi.nlm.nih.gov/articles/PMC7481691/)。
- PAL：盒子依次打开、中央逐图提示、错误后重学及主要结果指标见 [Cambridge Cognition PAL 任务页](https://cambridgecognition.com/paired-associates-learning-pal/)。
- MOT：原始多目标追踪范式见 [Pylyshyn & Storm, 1988](https://pubmed.ncbi.nlm.nih.gov/3153671/)；8 物体、1–4 目标和 8 秒追踪的研究实例见 [Wilms et al., 2020](https://pmc.ncbi.nlm.nih.gov/articles/PMC7409588/)，8 秒追踪期 EEG 实例见 [Drew et al., 2011](https://pmc.ncbi.nlm.nih.gov/articles/PMC3144242/)。
- WCST：基础版使用 96 卡研究长度；颜色/形状/数量、连续 10 次正确后无提示换规则的研究方法见 [Chiu et al., 2009](https://pmc.ncbi.nlm.nih.gov/articles/PMC2722750/)。
- Raven：官方 SPM 的 5 组、每组 12 题、共 60 题及不限时管理结构见 [Pearson SPM 产品资料](https://www.pearsonassessments.com/en-us/Store/Professional-Assessments/Cognition-%26-Neuro/Raven%27s-Standard-Progressive-Matrices-%28SPM%29-and-Raven%27s-Standard-Progressive-Matrices-Plus-%28SPM-Plus%29/p/100000504?tab=resources)。基础版只借用公开的层级结构，题目本身为项目原创。
