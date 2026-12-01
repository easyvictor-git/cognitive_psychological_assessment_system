# 六院基础版参数预设（最终 7 项 · 均值约 50 分钟）

> **更新**：2026-09-01
> **预设名称**：`六院基础版`  
> **固定范式**：SWM、RVP、Go/No-Go、CGT

> **2026-09-01 当前代码说明**：正式组合现为“闭眼2分30秒→Go/No-Go→RVP→闭眼1分钟→CGT→WCST→N-back→闭眼2分30秒”，前置180秒校准及LeadOff照常工作。调试版 `flutter run` 默认显示 **「六院认知测评速度版」**（`combo_sixth_hospital_speed_test`），发布构建默认隐藏；它已改为**零采集 UI 预览**：无需设备/档案，不做LeadOff、180秒校准、闭眼静息或正式范式，只依次检查五项说明页与已有教学视频，不保存实验数据。下面较早的7项组合与时间表保留作历史参数讨论，不能代替当前代码顺序；云端契约以 [SIXTH_HOSPITAL_DATA_PIPELINE.md](SIXTH_HOSPITAL_DATA_PIPELINE.md) 为准。

## 1. 最终组合与时间边界

最终组合为固定四项 SWM、RVP、Go/No-Go、CGT，加基础范式 Stroop、N-back、MOT；删除 PAL、Raven 和 WCST。六院 CGT 保留完整 72 题与升/降序结构，将下注档位由经典 5 秒缩短为有发表先例的 2 秒，降低长电池中的无聊与疲劳污染。

| 范式 | 六院基础版任务结构 | 预计任务时间 | 时间性质 |
|---|---|---:|---|
| SWM | 4/6/8 箱，各 4 题；4 个 3 箱练习题 | 约 4–6 min | 自定步；采用 Cambridge Cognition 公布的管理时间范围 |
| RVP | 600 ms SOA；700 正式数字；三目标序列；60 练习数字 | 正式 7.0 min；含练习约 7.6 min | 固定时序 |
| Go/No-Go | 160 正式题；Go/No-Go=120/40；300/700 ms；10 练习题 | 约 2.8 min | 固定时序 |
| CGT | 8 个下注区块 × 9 题；升/降序各 4 区块；每档 2 s；颜色选择 4 s 上限 | 约 9–12 min | 72 题完整改编版；不是经典 5 s delay-aversion 时序 |
| **固定四项合计** | 不含教程、切换和人工休息 | **约 23–28 min** | SWM、CGT仍含个体速度差异 |
| Stroop + N-back + MOT | 沿用现有基础版设置 | 约 11.3 min | 三项均含练习 |
| **7项任务合计** | 不含视频、休息和额外事项 | **约 34.7–39.7 min** | 典型计划范围 |

### 完整流程预算

| 流程组成 | 时间 |
|---|---:|
| 7项任务 | 34.7–39.7 min |
| 6段教学视频（实测） | 6 min 06 s |
| 额外事项 | 3 min |
| 2次闭眼静息（每次45 s） | 1.5 min |
| **不含页面切换合计** | **约 45.3–50.3 min** |
| 页面切换、MOT文字说明等现场开销 | 建议预留 1–2 min |

上表是原有正式任务电池预算。开启严谨采集前置项后另加个体化脑电校准固定 **3 min**。首次 LeadOff 与校准说明重叠，后续 LeadOff 与教学视频重叠，电极正常时不再增加独占流程时间；只有 >200 kΩ、检测失败或人工选择重测时才增加调整时间。因此默认完整流程仍约 **48.3–53.3 min**，现场波动主要来自自定步范式和电极返工。

### 严谨采集顺序

1. 打开180秒校准说明页，同时后台运行首次 LeadOff（首检可关闭）。全部通道及 REF ≤100 kΩ直接通过；100–200 kΩ提醒加固后允许继续；任一通道 >200 kΩ、饱和或无数值时必须检查重戴并重测。
2. 运行180秒个体化脑电校准（可关闭）：睁/闭眼、眨眼、水平/垂直眼动、抬眉、皱眉、轻咬牙、左右转头、点头与恢复。
3. 按固定顺序运行任务；Go/No-Go、Stroop、RVP、CGT、N-back、SWM 在**任务说明页启动 LeadOff，并贯穿教学视频**（空档复测可关闭），不与正式 EEG 记录并行。
4. 全部任务后独立 LeadOff 默认关闭；如研究方案要求真正的会话末阻抗，可单独开启，但会额外占时。

六院组合默认不调用摄像头，即使系统总视频开关处于开启状态，组合级“视频关闭”也优先，避免医院现场误录。若伦理审批和知情同意允许，可在运行设置中开启；视频仍仅本地保存。已在设备管理中启用的陀螺仪继续同步采集。校准行为 JSON 保存 `comboSessionId`、设备列表、`gyroDeviceIds`、实际相机/IMU启用状态、阶段及逐次动作/放松/方向提示事件；每次 LeadOff 另存完整通道数值、检测位置和质量分档；`COGNITIVE_BATTERY` 总清单负责枚举整套流程。只有实际开启摄像头时才生成 `video_pairing.json`。

### 固定任务顺序

1. Go/No-Go
2. Stroop
3. RVP
4. 闭眼静息 45 s
5. CGT
6. 闭眼静息 45 s
7. N-back
8. SWM
9. MOT

CGT放在第一次静息后，避免把delay aversion与整套末段疲劳混在一起；第二次静息用于隔开CGT奖惩反馈和后续工作记忆任务。两段静息使用相同指导语、相同45秒时长并保存独立事件边界，可作为短时闭眼静息脑电；30–60秒适合本项目内部状态比较，不替代标准长时静息采集。

## 2. 四项参数

### SWM

- 箱数：4、6、8。
- 正式题量：每个箱数 4 题，共 12 题。
- 练习：3 箱 × 4 题，有反馈。
- 题目不限时；正式阶段不标记已经找到过代币的箱。
- 每题重新随机箱位和颜色；保存完整位置、颜色、代币顺序和点击轨迹。

主要可比指标：within errors、between errors、total errors、6/8 箱策略分和完成时间。当前软件是公开方法兼容的独立实现，不能声称使用官方 CANTAB 软件或套官方常模。

### RVP

- 数字：2–9。
- 正式速率：100 digits/min，数字显示 100 ms、ISI 500 ms、固定 SOA 600 ms。
- 正式长度：700 个数字，约 7 分钟。
- 目标：`2-4-6`、`3-5-7`、`4-6-8`。
- 反应窗：1800 ms；按键不改变后续数字 onset。
- 练习：60 个数字，较高目标密度，有反馈。

主要可比指标：A′、命中概率、虚报概率、命中RT和分段警觉衰减。正式目标密度保持约每 30 个数字 1 次，不为增加 ERP 次数而修改。

### Go/No-Go

- 正式题量：160 题，120 Go、40 No-Go；单 Block 连续完成。
- 比例：75%/25%；第一题为 Go，连续 No-Go 不超过 2 个。
- 刺激：300 ms；ISI 700 ms；固定 onset-to-onset 1000 ms。
- 反应截止：500 ms。
- 练习：10 题，有反馈；正式阶段无逐题反馈。
- 按键只记录反应，不提前结束刺激或试次。

Go/No-Go 不存在唯一“官方标准参数”。发表时必须报告上述全部方法参数；可以与参数匹配的视觉 Go/No-Go 研究比较原始正确率、commission error、omission error 和正确 Go RT，不能套通用常模。

### CGT

- 练习：4 题。
- 正式：8 个下注区块 × 9 种红蓝比例，共 72 题。
- 比例：9:1 到 1:9，含 5:5。
- 下注：5%、25%、50%、75%、95%；六院版每档 2 秒。
- 顺序：4 个升序区块、4 个降序区块。
- 积分：每个 9 题下注区块重置 100 分；颜色选择 4 秒上限，超时显式记录 miss，不自动替被试选择颜色。
- 结果反馈：1500 ms；题间间隔 800 ms。

主要可比指标：quality of decision making、deliberation time、risk taking、overall proportion bet 和 risk adjustment。完整 72 题、比例、下注比例及升降序均保留，可以与参数匹配的改编 CGT 比较这些明确定义的原始指标。由于下注档从 5 秒改为 2 秒，delay aversion 只能作为本项目内部指标，不能与经典 5 秒版本直接比较。设置页中的 **行为学标准(C组)** 仍完整保留 5 秒档位和不限时颜色选择，需要经典口径时使用该预设。

## 3. EEG / ERP定位

| 范式 | 主要脑电用途 | 计划原始事件数 | 定位 |
|---|---|---:|---|
| SWM | 搜索期前额 theta/alpha；首次开箱、错误点击、找到代币事件 | 12 个题级箱阵；大量自定步点击事件 | 行为 + 时频为主；ERP探索 |
| RVP | 连续警觉期时频；目标第三拍锁定 P3 探索 | 正式目标约 23 个 | 行为 + 时频为主；目标 ERP 边缘数量 |
| Go/No-Go | Go vs 正确 No-Go 的前额 N2/P3 | 120 Go、40 No-Go 原始 epoch | 四项中的主要 ERP 范式 |
| CGT | 决策期时频；结果 onset 锁定 FRN/Reward positivity/P3 探索 | 72 个正式结果；赢/输数不平衡且由行为决定 | 行为为主；反馈 ERP 探索 |

ERP应报告伪迹剔除后的实际有效 epoch 数，不能用计划题数替代。前额五导适合观察前额/额中央效应和时频变化，但不应把缺少中央、顶叶电极的结果直接等同于全帽 N2/P3 或后部 P3b。

## 4. 主要依据

- SWM公开任务格式和 4–6 分钟管理时间：[Cambridge Cognition SWM](https://cambridgecognition.com/spatial-working-memory-swm/)。
- RVP 100 digits/min、1/3 目标序列和 7 分钟管理时间：[Cambridge Cognition RVP](https://cambridgecognition.com/rapid-visual-information-processing-rvp/)。
- CGT公开任务结构和 12–18 分钟管理时间：[Cambridge Cognition CGT](https://cambridgecognition.com/cambridge-gambling-task-cgt/)；8×9题、升降序及 5 秒下注步进的公开复现实例：[Millisecond CGT manual](https://www.millisecond.com/library/v7/millisecondgamblingtask/millisecondgamblingtask/millisecondgamblingtask.manual)。将下注档由 5 秒缩短为 2 秒以降低无聊效应已有发表先例：[Zois et al., 2014](https://pmc.ncbi.nlm.nih.gov/articles/PMC4107466/)；该时序变化会改变delay aversion的绝对口径。
- 160题、25% No-Go 用于脑电研究的实例：[Morand-Beaulieu et al., 2022](https://simonmorandbeaulieu.com/publication/morand-beaulieu-evaluation-2022/morand-beaulieu-evaluation-2022.pdf)；前额/额中央 No-Go N2/P3 的刺激锁定依据：[Kim et al., 2016](https://www.nature.com/articles/srep37683)。
- 赌博结果锁定 FRN/P3 的方法学依据：[Osinsky et al., 2017](https://pmc.ncbi.nlm.nih.gov/articles/PMC5468781/)。当前 CGT 并非该研究任务的直接复刻，因此只支持成分层面的探索，不支持直接套用其数值。
