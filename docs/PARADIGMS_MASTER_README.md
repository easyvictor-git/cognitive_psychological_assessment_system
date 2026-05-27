# 认知范式总手册（19 项 · C 组 · 前额 ERP）

> **读者**：医生、研究负责人、开发联调  
> **参数金标准**：`D:\暑研分夹\范式调研\最终集合\范式参数表.xlsx`  
> **单项技术文档**：`docs/{ID}_TRIAL_README.md`  
> **单项医生指南**：`docs/{ID}_CLINICIAN_GUIDE.md`  
> **暑研说明**：`D:\暑研分夹\范式调研\最终集合\*_最终范式说明.md`

---

## 1. 统一流程

1. 评估中心选范式 → `*_configuration_view`  
2. 预设：**行为学标准(C组)** 或 **ERP前额探索**  
3. 说明页 → 连接设备 → **开始测评**（Block 录制）  
4. 行为 JSON + EEG CSV 同文件夹；ERP 在 PC 离线叠加  

详见 [PARADIGM_BUILD_GUIDE.md](PARADIGM_BUILD_GUIDE.md)、[EEG_TRIAL_ALIGNMENT_README.md](EEG_TRIAL_ALIGNMENT_README.md)。

---

## 2. 范式索引（19）

| # | 范式 | 路由 | Trial | 医生指南 | 状态 |
|---|------|------|-------|----------|------|
| 1 | 色词干扰 | `/stroop_configuration_view` | [STROOP_TRIAL_README.md](STROOP_TRIAL_README.md) | [STROOP_CLINICIAN_GUIDE.md](STROOP_CLINICIAN_GUIDE.md) | 可初步测试 |
| 2 | 快速刹车 | `/gonogo_configuration_view` | [GONOGO_TRIAL_README.md](GONOGO_TRIAL_README.md) | [GONOGO_CLINICIAN_GUIDE.md](GONOGO_CLINICIAN_GUIDE.md) | 可初步测试 |
| 3 | 停止信号 | `/sst_configuration_view` | [SST_TRIAL_README.md](SST_TRIAL_README.md) | [SST_CLINICIAN_GUIDE.md](SST_CLINICIAN_GUIDE.md) | 可初步测试 |
| 4 | 箭头冲突 | `/flanker_configuration_view` | [FLANKER_TRIAL_README.md](FLANKER_TRIAL_README.md) | [FLANKER_CLINICIAN_GUIDE.md](FLANKER_CLINICIAN_GUIDE.md) | 可初步测试 |
| 5 | 威斯康星分类 | `/wcst_configuration_view` | [WCST_TRIAL_README.md](WCST_TRIAL_README.md) | [WCST_CLINICIAN_GUIDE.md](WCST_CLINICIAN_GUIDE.md) | 可初步测试 |
| 6 | 工作记忆 | `/nback_configuration_view` | [NBACK_TRIAL_README.md](NBACK_TRIAL_README.md) | [NBACK_CLINICIAN_GUIDE.md](NBACK_CLINICIAN_GUIDE.md) | 可初步测试 |
| 7 | 空间工作记忆 | `/swm_configuration_view` | [SWM_TRIAL_README.md](SWM_TRIAL_README.md) | [SWM_CLINICIAN_GUIDE.md](SWM_CLINICIAN_GUIDE.md) | CANTAB C 组 v1 |
| 8 | 配对联结学习 | `/pal_configuration_view` | [PAL_TRIAL_README.md](PAL_TRIAL_README.md) | [PAL_CLINICIAN_GUIDE.md](PAL_CLINICIAN_GUIDE.md) | CANTAB C 组 v1 |
| 9 | 延迟匹配 | `/dms_configuration_view` | [DMS_TRIAL_README.md](DMS_TRIAL_README.md) | [DMS_CLINICIAN_GUIDE.md](DMS_CLINICIAN_GUIDE.md) | 可初步测试 |
| 10 | 数字哨兵 | `/rvp_configuration_view` | [RVP_TRIAL_README.md](RVP_TRIAL_README.md) | [RVP_CLINICIAN_GUIDE.md](RVP_CLINICIAN_GUIDE.md) | 可初步测试 |
| 11 | 多目标追踪 | `/mot_configuration_view` | [MOT_TRIAL_README.md](MOT_TRIAL_README.md) | [MOT_CLINICIAN_GUIDE.md](MOT_CLINICIAN_GUIDE.md) | 可初步测试 |
| 12 | 点探测 | `/dot_probe_configuration_view` | [DOTPROBE_TRIAL_README.md](DOTPROBE_TRIAL_README.md) | [DOTPROBE_CLINICIAN_GUIDE.md](DOTPROBE_CLINICIAN_GUIDE.md) | 可初步测试 |
| 13 | 连线任务 | `/tmt_configuration_view` | [TMT_TRIAL_README.md](TMT_TRIAL_README.md) | [TMT_CLINICIAN_GUIDE.md](TMT_CLINICIAN_GUIDE.md) | 可初步测试 |
| 14 | 爱荷华赌博 | `/igt_configuration_view` | [IGT_TRIAL_README.md](IGT_TRIAL_README.md) | [IGT_CLINICIAN_GUIDE.md](IGT_CLINICIAN_GUIDE.md) | 可初步测试 |
| 15 | 剑桥赌博 | `/cgt_configuration_view` | [CGT_TRIAL_README.md](CGT_TRIAL_README.md) | [CGT_CLINICIAN_GUIDE.md](CGT_CLINICIAN_GUIDE.md) | CANTAB C 组 v1 |
| 16 | 反应时间 | `/rt_configuration_view` | [RT_TRIAL_README.md](RT_TRIAL_README.md) | [RT_CLINICIAN_GUIDE.md](RT_CLINICIAN_GUIDE.md) | CANTAB C 组 v1 |
| 17 | 运动控制 | `/motor_configuration_view` | [MOTOR_TRIAL_README.md](MOTOR_TRIAL_README.md) | [MOTOR_CLINICIAN_GUIDE.md](MOTOR_CLINICIAN_GUIDE.md) | CANTAB C 组 v1 |
| 18 | 剑桥袜袋 | `/soc_configuration_view` | [SOC_TRIAL_README.md](SOC_TRIAL_README.md) | [SOC_CLINICIAN_GUIDE.md](SOC_CLINICIAN_GUIDE.md) | CANTAB C 组 v1 |
| 19 | 瑞文矩阵 | `/raven_configuration_view` | [RAVEN_TRIAL_README.md](RAVEN_TRIAL_README.md) | [RAVEN_CLINICIAN_GUIDE.md](RAVEN_CLINICIAN_GUIDE.md) | CANTAB C 组 v1 |

---

## 3. 前额 5 导 ERP 对比总表

| 范式 | 主要对齐点 | 行为学预设要点 | ERP 预设差异（相对 C 组） |
|------|------------|----------------|---------------------------|

| 色词干扰 | 词 onset | 4 色；不一致 50%；反应窗 1500 ms；梯度试次见配置。 | 试次 ×1.2 |
| 快速刹车 | Go/No-Go 刺激 onset | 刺激 300 ms；ISI 700 ms；反应截止 500 ms。 | No-Go 比例不变，试次 +30% |
| 停止信号 | Go onset；Stop 信号 onset | Go 75%；SSD 追踪；200 试 / 2 Block。 | 同 C 组，Block 2 |
| 箭头冲突 | 箭头阵列 onset | 中央箭头；不一致比例可调；反应窗 C 组。 | 试次 +25% |
| 威斯康星分类 | 反应卡片 onset | 64 张；6 连续正确换规则；反馈 750 ms。 | 试次同 C 组 |
| 工作记忆 | 字母 onset | 1→2→3-back 梯度；SOA/窗 C 组。 | 2-back 试次 +30% |
| 空间工作记忆 | 搜索 onset（首次开箱） | CANTAB：箱搜索+代币列；within/between/策略。 | 箱数阶梯 +1 级试次 |
| 配对联结学习 | 编码/回忆 onset | 配对 1→2→3→6→8；编码 3 s/框。 | 阶梯多 1 重复 |
| 延迟匹配 | 样本/测试图 onset | 延迟 0/4/12 s；相似度阶梯。 | 每延迟 +5 试 |
| 数字哨兵 | 数字 onset；目标第三位 | SOA 1000 ms；每 30 数字 1 目标；420 数字/7 min。 | 每 10 数字 1 目标 |
| 多目标追踪 | cue / 运动 / 确认 | 8 球；负荷 2→5；追踪 8 s。 | 2→4 级，每级 +5 试 |
| 点探测 | 探测点 onset | 情绪-中性配对；探测点；SOA C 组。 | 试次 +30% |
| 连线任务 | 节点点击 onset | A/B 或 B-A；限时 C 组。 | 节点数同 C 组 |
| 爱荷华赌博 | 选牌 onset | 4 副牌；100 选；起始 $2000。 | 选择数 +20 |
| 剑桥赌博 | 决策/结果 onset | 红蓝盒；赌注比例 C 组。 | 轮数 +25% |
| 反应时间 | 刺激 onset | 简单反应；随机 foreperiod。 | 试次 80→120 |
| 运动控制 | 目标出现 onset | 触屏点击目标；RT 分布。 | 试次 +30% |
| 剑桥袜袋 | 问题呈现 onset | 球塔最少步；时限 C 组。 | 问题数 +2 |
| 瑞文矩阵 | 矩阵 onset | 矩阵推理；逐级难度。 | 题量 +20% |

**说明**：本系统为 **前额连续 EEG**，不替代后部高密度 ERP 范式；成分解释宜结合 Theta/Alpha 功率、FRN/Pe 等前额相关指标，并在方法中写明电极布局。

---

## 4. 额外任务（不在 19 项）

- 恐惧图片 `/fear_image`  
- 情绪识别 `/fert`  

---

## 5. 回来后联调顺序建议

Flanker → N-back → Go/No-Go → Dot-Probe → PAL → 其余。

---

*生成：`dart run tool/generate_paradigm_deliverables.dart`*

