# N-back 工作记忆 — Trial 技术文档

> **实现**：`lib/Pages/nback_game.dart`、`lib/Pages/nback_task_config.dart`、`lib/Controller/nback_behavior_controller.dart`  
> **对齐**：[EEG_TRIAL_ALIGNMENT_README.md](EEG_TRIAL_ALIGNMENT_README.md)  
> **状态**：paradigm 2.0 / schema 2 — 与 Stroop/MOT/RVP 同套 Block×阶梯 + 多 Block EEG

---

## 1. 任务规则（Excel C 组）

- 中央大写字母（池：`BCDFGHJKLMNPQRSTVWXYZ`，无元音减少语音循环）。
- **0-back**：字母为 `X`（可配置）时按「匹配」。
- **N-back（N≥1）**：当前字母与 **N 个位置之前** 相同时按「匹配」；否则不按键。
- 目标试次比例默认 **30%**；正式 **无反馈**（练习可有）。

| C 组默认 | 值 |
|----------|-----|
| N 阶梯 | **0-back → 2-back**（每级 30 试） |
| 字母呈现 | 500 ms |
| 试次后 ISI | 1500 ms |
| 反应窗 | 2000 ms（自字母 onset，含空屏期） |
| 注视 | 500 ms |
| 当前状态机计划 onset 间隔 | 2000 + 1500 + 500 = 4000 ms；以导出的实际 `soaFromPreviousMs` 为准 |
| Block | 2（每 Block 重复完整阶梯） |
| 练习 | 10 试，1-back，有反馈 |

---

## 2. 试次状态机

```
[FIXATION] → [字母可见 ~500ms] → [空屏仍可反应至反应窗结束] → [ITI] → 下一试
```

- 漏报：目标未在反应窗内按键。  
- 虚报：非目标按键。  
- 正确抑制：非目标且未按键。
- 按键只锁定该试次第一次反应，**不会取消定时器或提前进入下一试次**；因此刺激 onset 间隔不再随 RT 改变。

**Block 边界**：正式 Block 结束 → `recordBlockEnd` → `safeStopRecord` → 休息对话框 → `safeStartRecord`。

---

## 3. 时间戳字段

| 阶段 | JSON 字段 | 补偿 |
|------|-----------|------|
| 注视 | `fixationOnset` | +compMs |
| 字母出现 | **`stimulusOnset`** | +compMs（ERP 主锁） |
| 字母消失 | `stimulusOffset` | +compMs |
| 按键 | `responseOnset` | 不补偿 |
| 试次结束 | `trialEnd` | +compMs |
| RT | `rt` | stimulus→response，导出 −compMs |

另有：

| 字段 | 说明 |
|---|---|
| `segmentIndex` / `positionInSegment` | N 水平段及段内位置 |
| `lureType` | `target`、`warmup`、`n_minus_1_lure`、`n_plus_1_lure`、`other_recent_repeat`、`non_lure`；0-back 使用对应 zero-back 标签 |
| `lureDistance` / `comparisonLetter` | lure 距离及当前题用于 N-back 比较的字母 |
| `outcomeLabel` | `hit` / `miss` / `false_alarm` / `correct_rejection` |
| `soaFromPreviousMs` | 相邻两次实际 `stimulusOnset` 的差 |
| `scheduledStimulusOnsetIntervalMs` | 配置计划的 onset 间隔 |
| `actualStimulusDurationMs` | 实际可见时长 |
| `responseTerminatedTrial` | schema 2 固定为 `false` |
| `phaseMarkers[]` | fixation、stimulus onset/offset、response、结局、trial end |

---

## 4. 预设

| 预设 | N 阶梯 | 每级试次 | Block | 目标率 | 备注 |
|------|--------|----------|-------|--------|------|
| 基础版（约24分钟组合） | 0→2 | 60 | 1 | 30% | 固定 2000 ms onset 间隔；约 36 个目标 |
| 行为学标准(C组) | 0→2 | 30 | 2 | 30% | 文献 C 组 |
| ERP前额探索 | 0→1→2 | 45 | 2 | 33% | ISI 2000，试次更密 |
| 快速调试 | 固定 1 | 12 | 1 | 30% | 联调 |

---

## 5. ERP（前额 5 导）

- **对齐**：`stimulusOnset`（目标/非目标分列叠加）；负荷效应比较 0/1/2-back 分段。  
- **勿**按后部 P3 单电极范式直接解释；宜结合 frontal theta / 负荷相关成分（离线）。  
- 预设 ERP 较行为学 **每级 +15 试、含 1-back**，便于分负荷叠加。

---

## 6. 自测清单

- [ ] Config 预设 → Tutorial → 完整跑通 0/2-back  
- [ ] 2 Block 各生成独立录制/manifest  
- [ ] JSON 中 `stimulusOnset` 与 CSV 抽检  
- [ ] 报告页分 condition 准确率/RT


---

## 综合报告（行为 + 脑电）

> **更新**：2026-08-16 · 总览见 [PARADIGM_REPORT_README.md](PARADIGM_REPORT_README.md)

- 任务正常结束后进入对应 `*CombinedReportView`（Go/No-Go 为独立 `gonogo_rpt.dart`）。
- 共享壳：雷达 5 维、口语化智能解读、结局条、**可切换行为图表2**、前额 EEG。
- 参数/图表设计依据：[范式报告参数设计表.md](范式报告参数设计表.md)；原始调研备份：[参考资料.md](参考资料.md)。

- 本范式报告构建：`lib/Pages/nback_combined_rpt.dart`（`NbackCombinedReportView`）
- 行为图表2类型：CategoryStat RT 分布
