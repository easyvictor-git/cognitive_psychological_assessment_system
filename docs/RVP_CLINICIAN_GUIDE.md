# 数字哨兵（RVP）— 临床 / 研究操作指南

> **读者**：医生、实验员  
> **年龄组**：默认 **C 组（18–35 岁）**；其他年龄组见 `范式可调参数全年龄组推荐值.txt` / `范式参数表.xlsx`  
> **技术文档**：[RVP_TRIAL_README.md](RVP_TRIAL_README.md) · 总索引 [PARADIGMS_MASTER_README.md](PARADIGMS_MASTER_README.md)

---

## 1. 测量什么

持续注意、低基率警觉。

## 2. C 组推荐配置（行为学标准）

SOA 600 ms（100 个数字/分钟）；监控 `2-4-6`、`3-5-7`、`4-6-8`；每 30 数字约 1 个目标；700 数字/7 min。

配置入口：`/rvp_configuration_view` → 选择预设 **「行为学标准(C组)」** 或对照上表微调。

## 3. 前额 5 导 ERP 预设

每 10 数字 1 目标

| 项 | 说明 |
|----|------|
| 对齐点 | 数字 onset；目标第三位 |
| 分析位置 | **离线**（App 不提取 ERP）；见 [EEG_TRIAL_ALIGNMENT_README.md](EEG_TRIAL_ALIGNMENT_README.md) |
| 与后部经典 ERP | 本设备为前额连续采集，**勿**按 N2pc/后部 P3 论文直接解读 |

## 4. 能否用于正式研究？

- **可以**，若完整报告 600 ms SOA、三条序列、目标密度、反应窗、700 数字以及逐数字结局。  
- 若采用 1000 ms / 420 数字，应写成 slower adapted RVP，不要与 100 digits/min 版本直接混合。  
- 本实现不是 CANTAB 官方软件，不能套官方常模；**ERP前额探索**也不等同行为学标准版本。

## 5. 教患者怎么做（要点）

1. 平板约 50–60 cm，坐姿稳定，先连接 EEG。  
2. 配置页确认预设 → **下一步：说明** → 读完再 **开始测评**。  
3. 练习段可有错反馈；**正式段一般无逐试反馈**。  
4. 多 Block 时中间会休息，勿关闭 App；按提示继续下一 Block。

## 6. 数据位置

- 行为：`RVP_<姓名>_<sessionId>.json` + 录制目录副本  
- EEG：同 session 录制文件夹内 CSV + `paradigm_eeg_block.json`

---

*更新日期：2026-08-19 · App paradigmVersion 2.1 / schema 3*


---

## 综合报告（行为 + 脑电）

> **更新**：2026-08-16 · 总览见 [PARADIGM_REPORT_README.md](PARADIGM_REPORT_README.md)

- 任务正常结束后进入对应 `*CombinedReportView`（Go/No-Go 为独立 `gonogo_rpt.dart`）。
- 共享壳：雷达 5 维、口语化智能解读、结局条、**可切换行为图表2**、前额 EEG。
- 参数/图表设计依据：[范式报告参数设计表.md](范式报告参数设计表.md)；原始调研备份：[参考资料.md](参考资料.md)。

- 本范式报告构建：`lib/Pages/rvp_combined_rpt.dart`（`RvpCombinedReportView`）
- 行为图表2类型：LineSeries Block 命中率
