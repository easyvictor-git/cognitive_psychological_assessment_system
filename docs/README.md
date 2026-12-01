# 项目文档索引

> **更新**：2026-10-30  
> 按用途分区；**Trial 级 EEG 对齐**以 [EEG_TRIAL_ALIGNMENT_README.md](EEG_TRIAL_ALIGNMENT_README.md) 为准。  
> **综合报告**以 [PARADIGM_REPORT_README.md](PARADIGM_REPORT_README.md) 为准。  
> **暑研/设计表备份**见 [参考资料.md](参考资料.md)。

---

## 入门

| 文件 | 何时读 |
|------|--------|
| [architecture_overview.md](architecture_overview.md) | 刚接手：技术栈、目录结构、模块关系 |
| [UI_STRUCTURE_README.md](UI_STRUCTURE_README.md) | 改页面/路由：界面树、功能耦合点、路由速查 |

---

## 数据管理

| 文件 | 何时读 |
|------|--------|
| [SESSION_DATA_MANAGER_README.md](SESSION_DATA_MANAGER_README.md) | 本地会话列表 / 导出 / 文件在哪 |

## 范式总览与构建

| 文件 | 何时读 |
|------|--------|
| **[PARADIGMS_MASTER_README.md](PARADIGMS_MASTER_README.md)** | **19 范式总手册**（路由、医生指南、ERP 对比、报告状态） |
| **[BASIC_BATTERY_PRESET_README.md](BASIC_BATTERY_PRESET_README.md)** | **基础版约20分钟参数、时间预算、文献依据与可比性边界** |
| **[SIXTH_HOSPITAL_BATTERY_PRESET_README.md](SIXTH_HOSPITAL_BATTERY_PRESET_README.md)** | **六院最终7项、均值约50分钟预算、2秒CGT与ERP/静息安排** |
| **[HIGH_ALTITUDE_BATTERY_PRESET_README.md](HIGH_ALTITUDE_BATTERY_PRESET_README.md)** | **高原测评：180秒校准、Go/No-Go、N-back、闭眼静息、RVP及数据聚合** |
| **[MEMORY_DECISION_BATTERY_PRESET_README.md](MEMORY_DECISION_BATTERY_PRESET_README.md)** | **记忆与决策脑电评估：180秒校准、双静息、PAL、N-back、经典 IGT** |
| **[RXWK_BREAST_STUDY_PRESET_README.md](RXWK_BREAST_STUDY_PRESET_README.md)** | **乳腺课题：量表、10秒闭眼、RT、固定词表点探测与 N-back** |
| **[PARADIGM_REPORT_README.md](PARADIGM_REPORT_README.md)** | **行为+脑电综合报告**（共享壳、图表2、各范式入口） |
| **[参考资料.md](参考资料.md)** | 参数表 xlsx / 报告设计表 / 暑研说明 **本地备份** |
| [PARADIGM_BUILD_GUIDE.md](PARADIGM_BUILD_GUIDE.md) | 规划 → 脚手架 → 实现 |
| [PARADIGM_COPY_CHECKLIST.md](PARADIGM_COPY_CHECKLIST.md) | 实现时逐项勾选 |
| [PARADIGM_ROLLOUT_PLAN.md](PARADIGM_ROLLOUT_PLAN.md) | 上线/联调计划（历史） |
| [tool/README.md](../tool/README.md) | 脚手架与报告设计脚本 |

---

## 数据与对齐

| 文件 | 何时读 |
|------|--------|
| **[EEG_TRIAL_ALIGNMENT_README.md](EEG_TRIAL_ALIGNMENT_README.md)** | JSON + CSV 对齐、多 Block 索引 |
| [DATA_STORAGE_README.md](DATA_STORAGE_README.md) | 本地/云端/录制目录、上传路径 |
| **[CLOUD_DATA_DOWNLOAD.md](CLOUD_DATA_DOWNLOAD.md)** | **云端批处理拉取协议（Python 脚本）** |
| **[SIXTH_HOSPITAL_DATA_PIPELINE.md](SIXTH_HOSPITAL_DATA_PIPELINE.md)** | **六院正式版：comboSessionId 聚合、对账、给脚本的最短指令；速度版为零采集UI预览** |

---

## 报告设计

| 文件 | 何时读 |
|------|--------|
| [范式报告参数设计表.md](范式报告参数设计表.md) | 设计表说明与生成脚本 |
| `范式报告参数设计表_完整版.xlsx` | 19 范式雷达/行为图/EEG 设计（亦备份于 references） |
| [stroop_report.md](stroop_report.md) | Stroop EEG 报告历史移植笔记（部分过时） |

---

## 单范式（实现契约 + 医生指南）

| 文件 | 范式 |
|------|------|
| [STROOP_TRIAL_README.md](STROOP_TRIAL_README.md) / [STROOP_CLINICIAN_GUIDE.md](STROOP_CLINICIAN_GUIDE.md) | 色词干扰 |
| [GONOGO_TRIAL_README.md](GONOGO_TRIAL_README.md) / [GONOGO_CLINICIAN_GUIDE.md](GONOGO_CLINICIAN_GUIDE.md) | 快速刹车 |
| [SST_TRIAL_README.md](SST_TRIAL_README.md) / [SST_CLINICIAN_GUIDE.md](SST_CLINICIAN_GUIDE.md) | 停止信号 |
| [FLANKER_TRIAL_README.md](FLANKER_TRIAL_README.md) / [FLANKER_CLINICIAN_GUIDE.md](FLANKER_CLINICIAN_GUIDE.md) | 箭头冲突 |
| [WCST_TRIAL_README.md](WCST_TRIAL_README.md) / [WCST_CLINICIAN_GUIDE.md](WCST_CLINICIAN_GUIDE.md) | 威斯康星分类 |
| [NBACK_TRIAL_README.md](NBACK_TRIAL_README.md) / [NBACK_CLINICIAN_GUIDE.md](NBACK_CLINICIAN_GUIDE.md) | 工作记忆 |
| [SWM_TRIAL_README.md](SWM_TRIAL_README.md) / [SWM_CLINICIAN_GUIDE.md](SWM_CLINICIAN_GUIDE.md) | 空间工作记忆 |
| [PAL_TRIAL_README.md](PAL_TRIAL_README.md) / [PAL_CLINICIAN_GUIDE.md](PAL_CLINICIAN_GUIDE.md) | 配对联结学习 |
| [DMS_TRIAL_README.md](DMS_TRIAL_README.md) / [DMS_CLINICIAN_GUIDE.md](DMS_CLINICIAN_GUIDE.md) | 延迟匹配 |
| [RVP_TRIAL_README.md](RVP_TRIAL_README.md) / [RVP_CLINICIAN_GUIDE.md](RVP_CLINICIAN_GUIDE.md) | 数字哨兵 |
| [MOT_TRIAL_README.md](MOT_TRIAL_README.md) / [MOT_CLINICIAN_GUIDE.md](MOT_CLINICIAN_GUIDE.md) | 多目标追踪 |
| [DOTPROBE_TRIAL_README.md](DOTPROBE_TRIAL_README.md) / [DOTPROBE_CLINICIAN_GUIDE.md](DOTPROBE_CLINICIAN_GUIDE.md) | 点探测 |
| [TMT_TRIAL_README.md](TMT_TRIAL_README.md) / [TMT_CLINICIAN_GUIDE.md](TMT_CLINICIAN_GUIDE.md) | 连线任务 |
| [IGT_TRIAL_README.md](IGT_TRIAL_README.md) / [IGT_CLINICIAN_GUIDE.md](IGT_CLINICIAN_GUIDE.md) | 爱荷华赌博 |
| [CGT_TRIAL_README.md](CGT_TRIAL_README.md) / [CGT_CLINICIAN_GUIDE.md](CGT_CLINICIAN_GUIDE.md) | 剑桥赌博 |
| [RT_TRIAL_README.md](RT_TRIAL_README.md) / [RT_CLINICIAN_GUIDE.md](RT_CLINICIAN_GUIDE.md) | 反应时间 |
| [MOTOR_TRIAL_README.md](MOTOR_TRIAL_README.md) / [MOTOR_CLINICIAN_GUIDE.md](MOTOR_CLINICIAN_GUIDE.md) | 运动控制 |
| [SOC_TRIAL_README.md](SOC_TRIAL_README.md) / [SOC_CLINICIAN_GUIDE.md](SOC_CLINICIAN_GUIDE.md) | 剑桥袜袋 |
| [RAVEN_TRIAL_README.md](RAVEN_TRIAL_README.md) / [RAVEN_CLINICIAN_GUIDE.md](RAVEN_CLINICIAN_GUIDE.md) | 瑞文矩阵 |
| [MOT_PRESETS.csv](MOT_PRESETS.csv) | MOT 预设参数表 |

---

## 硬件

| 文件 | 何时读 |
|------|--------|
| [OSCILLOSCOPE_README.md](OSCILLOSCOPE_README.md) | 蓝牙页示波器、实时波形、Mock |

---

## 快速导航

| 我想… | 读 |
|--------|-----|
| 查 19 范式总表 | [PARADIGMS_MASTER_README](PARADIGMS_MASTER_README.md) |
| 查综合报告 / 图表2 | [PARADIGM_REPORT_README](PARADIGM_REPORT_README.md) |
| 找暑研 xlsx 备份 | [参考资料](参考资料.md) |
| 新建认知范式 | [PARADIGM_BUILD_GUIDE](PARADIGM_BUILD_GUIDE.md) → Checklist |
| EEG 与 trial 对齐 | [EEG_TRIAL_ALIGNMENT_README](EEG_TRIAL_ALIGNMENT_README.md) |
| 数据存哪 | [DATA_STORAGE_README](DATA_STORAGE_README.md) |

*索引更新：2026-10-30*
