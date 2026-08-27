# 认知范式总手册（19 项 · C 组 · 前额 ERP）

> **读者**：医生、研究负责人、开发联调  
> **更新**：2026-08-26  
> **参数金标准（本地备份）**：[参考资料.md](参考资料.md) → `references/暑研最终集合/范式参数表.xlsx`  
> **原路径（可选）**：`D:\暑研分夹\范式调研\最终集合\范式参数表.xlsx`  
> **单项技术文档**：`docs/{ID}_TRIAL_README.md`  
> **单项医生指南**：`docs/{ID}_CLINICIAN_GUIDE.md`  
> **综合报告总览**：[PARADIGM_REPORT_README.md](PARADIGM_REPORT_README.md)

---

## 1. 统一流程

1. 评估中心选范式 → `*_configuration_view`  
2. 预设：**基础版（约24分钟组合）**、**行为学标准(C组)** 或 **ERP前额探索**；SWM、RVP、Go/No-Go、CGT 另有 **六院基础版**（部分范式评估中心可跳过配置直达说明；基础版参数见 [BASIC_BATTERY_PRESET_README.md](BASIC_BATTERY_PRESET_README.md)，六院参数见 [SIXTH_HOSPITAL_BATTERY_PRESET_README.md](SIXTH_HOSPITAL_BATTERY_PRESET_README.md)）
3. 说明页 → 连接设备 → **开始测评**（Block 录制）  
4. 行为 JSON + EEG CSV 同文件夹  
5. 任务结束 → **行为 + 脑电综合报告**（雷达 / 行为图 / 前额 EEG）

详见 [PARADIGM_BUILD_GUIDE.md](PARADIGM_BUILD_GUIDE.md)、[EEG_TRIAL_ALIGNMENT_README.md](EEG_TRIAL_ALIGNMENT_README.md)、[PARADIGM_REPORT_README.md](PARADIGM_REPORT_README.md)。

---

## 2. 范式索引（19）

| # | 范式 | 路由 | Trial | 医生指南 | 状态 |
|---|------|------|-------|----------|------|
| 1 | 色词干扰 | `/stroop_configuration_view` | [STROOP_TRIAL_README.md](STROOP_TRIAL_README.md) | [STROOP_CLINICIAN_GUIDE.md](STROOP_CLINICIAN_GUIDE.md) | 行为+EEG综合报告已接线 |
| 2 | 快速刹车 | `/gonogo_configuration_view` | [GONOGO_TRIAL_README.md](GONOGO_TRIAL_README.md) | [GONOGO_CLINICIAN_GUIDE.md](GONOGO_CLINICIAN_GUIDE.md) | 行为+EEG综合报告已接线 |
| 3 | 停止信号 | `/sst_configuration_view` | [SST_TRIAL_README.md](SST_TRIAL_README.md) | [SST_CLINICIAN_GUIDE.md](SST_CLINICIAN_GUIDE.md) | 行为+EEG综合报告已接线 |
| 4 | 箭头冲突 | `/flanker_configuration_view` | [FLANKER_TRIAL_README.md](FLANKER_TRIAL_README.md) | [FLANKER_CLINICIAN_GUIDE.md](FLANKER_CLINICIAN_GUIDE.md) | 行为+EEG综合报告已接线 |
| 5 | 威斯康星分类 | `/wcst_configuration_view` | [WCST_TRIAL_README.md](WCST_TRIAL_README.md) | [WCST_CLINICIAN_GUIDE.md](WCST_CLINICIAN_GUIDE.md) | 行为+EEG综合报告已接线 |
| 6 | 工作记忆 | `/nback_configuration_view` | [NBACK_TRIAL_README.md](NBACK_TRIAL_README.md) | [NBACK_CLINICIAN_GUIDE.md](NBACK_CLINICIAN_GUIDE.md) | 行为+EEG综合报告已接线 |
| 7 | 空间工作记忆 | `/swm_configuration_view` | [SWM_TRIAL_README.md](SWM_TRIAL_README.md) | [SWM_CLINICIAN_GUIDE.md](SWM_CLINICIAN_GUIDE.md) | 行为+EEG综合报告已接线 |
| 8 | 配对联结学习 | `/pal_configuration_view` | [PAL_TRIAL_README.md](PAL_TRIAL_README.md) | [PAL_CLINICIAN_GUIDE.md](PAL_CLINICIAN_GUIDE.md) | 行为+EEG综合报告已接线 |
| 9 | 延迟匹配 | `/dms_configuration_view` | [DMS_TRIAL_README.md](DMS_TRIAL_README.md) | [DMS_CLINICIAN_GUIDE.md](DMS_CLINICIAN_GUIDE.md) | 行为+EEG综合报告已接线 |
| 10 | 数字哨兵 | `/rvp_configuration_view` | [RVP_TRIAL_README.md](RVP_TRIAL_README.md) | [RVP_CLINICIAN_GUIDE.md](RVP_CLINICIAN_GUIDE.md) | 行为+EEG综合报告已接线 |
| 11 | 多目标追踪 | `/mot_configuration_view` | [MOT_TRIAL_README.md](MOT_TRIAL_README.md) | [MOT_CLINICIAN_GUIDE.md](MOT_CLINICIAN_GUIDE.md) | 行为+EEG综合报告已接线 |
| 12 | 点探测 | `/dot_probe_configuration_view` | [DOTPROBE_TRIAL_README.md](DOTPROBE_TRIAL_README.md) | [DOTPROBE_CLINICIAN_GUIDE.md](DOTPROBE_CLINICIAN_GUIDE.md) | 行为+EEG综合报告已接线 |
| 13 | 连线任务 | `/tmt_configuration_view` | [TMT_TRIAL_README.md](TMT_TRIAL_README.md) | [TMT_CLINICIAN_GUIDE.md](TMT_CLINICIAN_GUIDE.md) | 行为+EEG综合报告已接线 |
| 14 | 爱荷华赌博 | `/igt_configuration_view` | [IGT_TRIAL_README.md](IGT_TRIAL_README.md) | [IGT_CLINICIAN_GUIDE.md](IGT_CLINICIAN_GUIDE.md) | 行为+EEG综合报告已接线 |
| 15 | 剑桥赌博 | `/cgt_configuration_view` | [CGT_TRIAL_README.md](CGT_TRIAL_README.md) | [CGT_CLINICIAN_GUIDE.md](CGT_CLINICIAN_GUIDE.md) | 行为+EEG综合报告已接线 |
| 16 | 反应时间 | `/rt_configuration_view` | [RT_TRIAL_README.md](RT_TRIAL_README.md) | [RT_CLINICIAN_GUIDE.md](RT_CLINICIAN_GUIDE.md) | 行为+EEG综合报告已接线 |
| 17 | 运动控制 | `/motor_configuration_view` | [MOTOR_TRIAL_README.md](MOTOR_TRIAL_README.md) | [MOTOR_CLINICIAN_GUIDE.md](MOTOR_CLINICIAN_GUIDE.md) | 行为+EEG综合报告已接线 |
| 18 | 剑桥袜袋 | `/soc_configuration_view` | [SOC_TRIAL_README.md](SOC_TRIAL_README.md) | [SOC_CLINICIAN_GUIDE.md](SOC_CLINICIAN_GUIDE.md) | 行为+EEG综合报告已接线 |
| 19 | 渐进矩阵推理 | `/raven_configuration_view` | [RAVEN_TRIAL_README.md](RAVEN_TRIAL_README.md) | [RAVEN_CLINICIAN_GUIDE.md](RAVEN_CLINICIAN_GUIDE.md) | 固定原创60题/可调生成版；非Pearson官方题库；行为+EEG已接线 |

---

## 3. 前额 5 导 ERP 对比总表

| 范式 | 主要对齐点 | 行为学预设要点 | ERP 预设差异（相对 C 组） |
|------|------------|----------------|---------------------------|
| 色词干扰 | 词 onset | 4 色；不一致 50%；反应窗 1500 ms；梯度试次见配置。 | 试次 ×1.2 |
| 快速刹车 | Go/No-Go 刺激 onset | 80题；No-Go 25%；刺激300 ms；固定 SOA 1000 ms；反应截止500 ms。 | No-Go比例不变，增加试次 |
| 停止信号 | Go onset；Stop 信号 onset | Go 75%；SSD 追踪；200 试 / 2 Block。 | 同 C 组，Block 2 |
| 箭头冲突 | 箭头阵列 onset | 中央箭头；不一致比例可调；反应窗 C 组。 | 试次 +25% |
| 威斯康星分类 | 反应卡片 onset | 基础版96张；10连续正确换规则；反馈600 ms。 | 基础版已到探索性反馈/切换 ERP 题量 |
| 工作记忆 | 字母 onset | 1→2→3-back 梯度；SOA/窗 C 组。 | 2-back 试次 +30% |
| 空间工作记忆 | 箱阵 onset / 每轮搜索 onset | 公开方法兼容：4/6/8箱，各4题；随机箱位与颜色；within/between/策略。 | 工作记忆更新的探索性时频/ERP |
| 配对联结学习 | 逐框编码 onset；中央回忆线索 onset | 唯一图形—唯一位置；临床模式1→1→2→2→3→3→6→8；整阶段编码一次；错误后整阶段重学，最多10次呈现。 | 2/3/6/8 各2阶段；线索后650 ms开放触摸；主比高负荷vs低负荷 |
| 延迟匹配 | 样本/测试图 onset | 延迟 0/4/12 s；相似度阶梯。 | 每延迟 +5 试 |
| 数字哨兵 | 每个数字 onset；目标第三位 | 100数字/分钟；SOA600 ms；三序列；700数字/7 min。 | 每10数字1目标的高密度探索版 |
| 多目标追踪 | cue / 运动 / 确认 | 8 球；负荷 2→5；追踪 8 s。 | 2→4 级，每级 +5 试 |
| 点探测 | 探测点 onset | 情绪-中性配对；探测点；SOA C 组。 | 试次 +30% |
| 连线任务 | 节点点击 onset | A/B 或 B-A；限时 C 组。 | 节点数同 C 组 |
| 爱荷华赌博 | 选牌 onset | 4 副牌；100 选；起始 $2000。 | 选择数 +20 |
| 剑桥赌博 | 颜色决策 / 逐档下注 / 结果 onset | 8×9；5/25/50/75/95%；升降序各4块；每块重置100分。 | 4×9、每档1500 ms的探索版 |
| 反应时间 | 刺激 onset | 简单/选择反应；随机 foreperiod。 | 试次 80→120 |
| 运动控制 | 目标出现 onset | 触屏点击目标；RT 分布。 | 试次 +30% |
| 剑桥袜袋 | 问题呈现 onset | 球塔最少步；时限 C 组。 | 问题数 +2 |
| 渐进矩阵推理 | 矩阵 onset（主）/ 反应 onset（离线可选） | 原创固定版或科研生成版；报告按 D/E 高规则负荷 vs A–C 基础/中等负荷做刺激锁定。 | 24题×2 Block探索预设 |

**说明**：本系统为 **前额连续 EEG**，不替代后部高密度 ERP 范式；成分解释宜结合 Theta/Alpha 功率、FRN/Pe 等前额相关指标，并在方法中写明电极布局。

---

## 4. 额外任务（不在 19 项正式报告设计表）

- 恐惧图片 `/fear_image`
- 闭眼/睁眼静息、四角眼动等基线范式（评估中心有入口；**不在**报告参数设计表 19 项内）

---

## 5. 联调 / 冒烟建议

1. 综合报告路径：IGT（序列图）→ N-back（分类 RT）→ Flanker（RT 趋势回归）
2. 再抽 DMS / CGT / Stroop 看折线与遗漏着色
3. Go/No-Go 仍为独立报告页（见报告总览）

---

## 6. 文档与备份

| 文档 | 用途 |
|------|------|
| [README.md](README.md) | docs 分区索引 |
| [参考资料.md](参考资料.md) | 暑研 xlsx/docx **本地备份**索引 |
| [PARADIGM_REPORT_README.md](PARADIGM_REPORT_README.md) | 综合报告实现 |
| [EEG_TRIAL_ALIGNMENT_README.md](EEG_TRIAL_ALIGNMENT_README.md) | Trial–CSV 对齐 |

*上次结构生成：`dart run tool/generate_paradigm_deliverables.dart`（若脚本仍存在）· 本文手工同步于 2026-08-16*
