# 剑桥赌博（CGT）— 临床 / 研究操作指南

> **读者**：医生、实验员  
> **年龄组**：默认 **C 组（18–35 岁）**；其他年龄组见 `范式可调参数全年龄组推荐值.txt` / `范式参数表.xlsx`  
> **技术文档**：[CGT_TRIAL_README.md](CGT_TRIAL_README.md) · 总索引 [PARADIGMS_MASTER_README.md](PARADIGMS_MASTER_README.md)

---

## 1. 测量什么

奖赏概率决策。

## 2. C 组推荐配置（行为学标准）

4 题练习；正式 8 个区块 × 9 种比例。每区块从 100 分开始；下注比例 5%、25%、50%、75%、95%，以升序或降序逐档出现，每档 5 秒。

配置入口：`/cgt_configuration_view` → 选择预设 **「行为学标准(C组)」** 或对照上表微调。

### 六院基础版

完整保留 72 题和升降序结构；下注档位 2 秒，颜色判断 4 秒上限。用于约 50 分钟的六院长电池，降低无聊与疲劳污染。QDM、risk taking、risk adjustment 可按参数匹配的改编 CGT 报告；delay aversion 不与经典 5 秒版本直接比较。

## 3. 前额 5 导 ERP 预设

4 个区块（36 题）、每档 1500 ms 的探索版本；不用于行为学标准值比较

| 项 | 说明 |
|----|------|
| 对齐点 | 决策/结果 onset |
| 分析位置 | **离线**（App 不提取 ERP）；见 [EEG_TRIAL_ALIGNMENT_README.md](EEG_TRIAL_ALIGNMENT_README.md) |
| 与后部经典 ERP | 本设备为前额连续采集，**勿**按 N2pc/后部 P3 论文直接解读 |

## 4. 能否用于正式研究？

- **可以**按 adapted computerized CGT 发表，并比较相同结构下的原始 QDM、risk taking、risk adjustment 和 delay aversion。  
- 当前 UI 用红/蓝计数面板表达 10 盒比例，并非官方一排 10 个盒子的画面；论文须说明这个视觉改编。  
- 不能声称使用官方 CANTAB 软件，也不能套官方常模或百分位。

## 5. 教患者怎么做（要点）

1. 平板约 50–60 cm，坐姿稳定，先连接 EEG。  
2. 配置页确认预设 → **下一步：说明** → 读完再 **开始测评**。  
3. 练习段可有错反馈；**正式段一般无逐试反馈**。  
4. 多 Block 时中间会休息，勿关闭 App；按提示继续下一 Block。

## 6. 数据位置

- 行为：`CGT_<姓名>_<sessionId>.json` + 录制目录副本  
- EEG：同 session 录制文件夹内 CSV + `paradigm_eeg_block.json`

---

*更新日期：2026-08-26 · App paradigmVersion 2.1 / schema 3*


---

## 综合报告（行为 + 脑电）

> **更新**：2026-08-16 · 总览见 [PARADIGM_REPORT_README.md](PARADIGM_REPORT_README.md)

- 任务正常结束后进入对应 `*CombinedReportView`（Go/No-Go 为独立 `gonogo_rpt.dart`）。
- 共享壳：雷达 5 维、口语化智能解读、结局条、**可切换行为图表2**、前额 EEG。
- 参数/图表设计依据：[范式报告参数设计表.md](范式报告参数设计表.md)；原始调研备份：[参考资料.md](参考资料.md)。

- 本范式报告构建：`lib/Pages/cgt_combined_rpt.dart`（`CgtCombinedReportView`）
- 行为图表2类型：Sequence 输赢+积分
