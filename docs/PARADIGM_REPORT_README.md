# 认知范式综合报告说明（行为 + 脑电）

> **更新**：2026-08-16  
> **共享壳**：`lib/Pages/paradigm_display_report.dart`（`ParadigmCombinedReportView`）  
> **设计表**：[范式报告参数设计表.md](范式报告参数设计表.md) · 备份见 [参考资料.md](参考资料.md)  
> **口语化解读**：`lib/Common/Utils/paradigm_insight_copy.dart`

---

## 1. 报告结构（共享壳）

1. **综合评价**：雷达 5 维（`referencePercentile`：均值→80，tanh 软饱和约 60–100）+ 智能解读（雷达一句 / 行为一句 / EEG 一句）
2. **行为学**
   - **图表1**：结局条 `outcomes`（双条件对比）
   - **图表2**：可切换 `behaviorChart2`
     - `DisplayRtTrendChart`：逐试次 RT 点图（成熟路径）
     - `DisplayLineSeriesChart`：折线 / 双轴
     - `DisplayCategoryStatChart`：分类中位数 + IQR
     - `DisplaySequenceChart`：序列点阵 + 可选余额叠线
3. **脑电**：前额 5 点地形图、ERP Overlay、功率条带（`ParadigmDisplayEegProfile` + CSV loader）

设备限制：仅 Fp1/F3/Fz/F4/Fp2，勿外推全头皮经典成分。

---

## 2. 各范式报告入口与图表2

| 范式 | 报告构建文件 | 结束页 Widget | 图表2 |
|------|--------------|---------------|-------|
| 色词干扰 | `lib/Pages/stroop_combined_rpt.dart` | `StroopCombinedReportView` | rtTrend |
| 快速刹车 | `lib/Pages/gonogo_rpt.dart` | `GonogoCombinedReportView（独立壳）` | 本地 RT 趋势 |
| 停止信号 | `lib/Pages/sst_combined_rpt.dart` | `SstCombinedReportView` | rtTrend |
| 箭头冲突 | `lib/Pages/flanker_combined_rpt.dart` | `FlankerCombinedReportView` | rtTrend |
| 威斯康星分类 | `lib/Pages/wcst_combined_rpt.dart` | `WcstCombinedReportView` | LineSeries 滚动准确率 |
| 工作记忆 | `lib/Pages/nback_combined_rpt.dart` | `NbackCombinedReportView` | CategoryStat RT 分布 |
| 空间工作记忆 | `lib/Pages/swm_combined_rpt.dart` | `SwmCombinedReportView` | LineSeries 负荷错误 |
| 配对联结学习 | `lib/Pages/pal_combined_rpt.dart` | `PalCombinedReportView` | LineSeries 各负荷首次正确率 + 原始错误 |
| 延迟匹配 | `lib/Pages/dms_combined_rpt.dart` | `DmsCombinedReportView` | LineSeries 延迟准确率 |
| 数字哨兵 | `lib/Pages/rvp_combined_rpt.dart` | `RvpCombinedReportView` | LineSeries Block 命中率 |
| 多目标追踪 | `lib/Pages/mot_combined_rpt.dart` | `MotCombinedReportView` | LineSeries 负荷 F1 |
| 点探测 | `lib/Pages/dotprobe_combined_rpt.dart` | `DotProbeCombinedReportView` | rtTrend |
| 连线任务 | `lib/Pages/tmt_combined_rpt.dart` | `TmtCombinedReportView` | rtTrend |
| 爱荷华赌博 | `lib/Pages/igt_combined_rpt.dart` | `IgtCombinedReportView` | Sequence 选牌+余额 |
| 剑桥赌博 | `lib/Pages/cgt_combined_rpt.dart` | `CgtCombinedReportView` | Sequence 输赢+积分 |
| 反应时间 | `lib/Pages/rt_combined_rpt.dart` | `RtCombinedReportView` | rtTrend |
| 运动控制 | `lib/Pages/motor_combined_rpt.dart` | `MotorCombinedReportView` | rtTrend |
| 剑桥袜袋 | `lib/Pages/soc_combined_rpt.dart` | `SocCombinedReportView` | LineSeries 双轴难度 |
| 渐进矩阵推理 | `lib/Pages/raven_combined_rpt.dart` | `RavenCombinedReportView` | A–E组原始正确率/正确RT双轴；无官方常模换算 |

**标杆 UX（优先参考）**：Go/No-Go、Flanker、Stroop、SST、N-back。

**Debug 路由**：`/{id}_rpt_debug`（见 `lib/Routers/router.dart`），如 `/igt_rpt_debug`、`/flanker_rpt_debug`。

---

## 3. EEG 处理入口

| 项 | 路径 |
|----|------|
| 共享处理器 | `lib/Common/Algorithms/paradigm_display_eeg.dart` |
| CSV 加载 | `ParadigmEegCsvLoader`（同文件） |
| Session 分 Block | `lib/Common/Utils/paradigm_eeg_session_tracker.dart` |
| 历史 Stroop 专用适配（遗留） | `stroop_eeg_csv_adapter.dart` / `stroop_eeg_processor.dart`（正式路径已迁共享壳） |

正式完成页：游戏 `_finish` → 读 EP CSV → `processForReport` → `*CombinedReportView`。

---

## 4. 与设计表差异（已知）

- 设计表「行为图表1」里的小提琴/雨云等，共享壳用结局条近似，未全量实现。
- PAL 图表2 当前为首次正确率与原始错误双轴折线；位置混淆热图可由 schema 3 的 `correctBoxIndex × selectedBoxIndex` 离线生成。
- Go/No-Go 仍为独立报告壳，图表2 尚未迁到共享 `behaviorChart2`。
- CGT「冲动控制 / Delay Aversion」任务未支持时用非遗漏率近似。

---

## 5. 相关文档

- 总手册：[PARADIGMS_MASTER_README.md](PARADIGMS_MASTER_README.md)
- 文档索引：[README.md](README.md)
- 参考资料备份：[参考资料.md](参考资料.md)
- Stroop 历史移植笔记：[stroop_report.md](stroop_report.md)（部分内容已过时，以本文与共享壳为准）

*生成日期：2026-08-16*
