# 快速刹车（Go/No-Go）— 临床 / 研究操作指南

> **读者**：医生、实验员  
> **年龄组**：默认 **C 组（18–35 岁）**；其他年龄组见 `范式可调参数全年龄组推荐值.txt` / `范式参数表.xlsx`  
> **技术文档**：[GONOGO_TRIAL_README.md](GONOGO_TRIAL_README.md) · 总索引 [PARADIGMS_MASTER_README.md](PARADIGMS_MASTER_README.md)

---

## 1. 测量什么

反应抑制；No-Go 25%。

## 2. C 组推荐配置（行为学标准）

80 题（Go 60 / No-Go 20）；刺激 300 ms；ISI 700 ms；固定 SOA 1000 ms；反应截止 500 ms。按键不会提前结束试次。

配置入口：`/gonogo_configuration_view` → 选择预设 **「行为学标准(C组)」** 或对照上表微调。

## 3. 前额 5 导 ERP 预设

No-Go 比例不变，试次 +30%

| 项 | 说明 |
|----|------|
| 对齐点 | Go/No-Go 刺激 onset |
| 分析位置 | **离线**（App 不提取 ERP）；见 [EEG_TRIAL_ALIGNMENT_README.md](EEG_TRIAL_ALIGNMENT_README.md) |
| 与后部经典 ERP | 本设备为前额连续采集，**勿**按 N2pc/后部 P3 论文直接解读 |

## 4. 能否用于正式研究？

- **可以**作为明确定义的视觉 Go/No-Go 任务发表；请在方法中写清刺激映射、25% No-Go、300 ms 刺激、1000 ms SOA、500 ms 反应窗、80 题及反馈。  
- Go/No-Go 版本差异很大，没有一个可以直接套用的通用常模。  
- 80 题只有 20 个 No-Go，基础行为研究够用，正式 ERP 通常应采用更长预设。

## 5. 教患者怎么做（要点）

1. 平板约 50–60 cm，坐姿稳定，先连接 EEG。  
2. 配置页确认预设 → **下一步：说明** → 读完再 **开始测评**。  
3. 练习段可有错反馈；**正式段一般无逐试反馈**。  
4. 多 Block 时中间会休息，勿关闭 App；按提示继续下一 Block。

## 6. 数据位置

- 行为：`GONOGO_<姓名>_<sessionId>.json` + 录制目录副本  
- EEG：同 session 录制文件夹内 CSV + `paradigm_eeg_block.json`

---

*更新日期：2026-08-19 · App paradigmVersion 2.0 / schema 2*


---

## 综合报告（行为 + 脑电）

> **更新**：2026-08-16 · 总览见 [PARADIGM_REPORT_README.md](PARADIGM_REPORT_README.md)

- 任务正常结束后进入对应 `*CombinedReportView`（Go/No-Go 为独立 `gonogo_rpt.dart`）。
- 共享壳：雷达 5 维、口语化智能解读、结局条、**可切换行为图表2**、前额 EEG。
- 参数/图表设计依据：[范式报告参数设计表.md](范式报告参数设计表.md)；原始调研备份：[参考资料.md](参考资料.md)。

- 本范式报告构建：`lib/Pages/gonogo_rpt.dart`（`GonogoCombinedReportView（独立壳）`）
- 行为图表2类型：本地 RT 趋势
