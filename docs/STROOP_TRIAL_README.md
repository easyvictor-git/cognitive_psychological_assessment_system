# Stroop 色词干扰 — Trial 技术文档

> **实现**：`lib/Pages/stroop_game.dart`、`lib/Pages/stroop_task_config.dart`、`lib/Controller/stroop_behavior_controller.dart`  
> **对齐**： [EEG_TRIAL_ALIGNMENT_README.md](EEG_TRIAL_ALIGNMENT_README.md)（JSON epoch ms + CSV，不用 `event.edf` trial 码）
> **数据版本**：paradigm 2.0 / schema 2

---

## 1. 任务规则（Excel C 组）

- 中央呈现颜色词；被试按 **字体颜色** 反应（底部为 **中性白底 + 色名文字** 按钮，选项数可配置 2–6；按钮不着色，对齐文献键盘版映射）。
- **一致**：词义与字色相同；**不一致**：词义与字色不同。
- 默认：正式 72 试（50% 不一致）+ 练习 16 试（额外，不计入正式数）。

---

## 2. 试次状态机

```
[FIXATION] → [色词可见 + 按钮] (~450ms) → [色词消失，按钮仍可见] → (反应或反应窗超时) → [ISI]
```

- **色词呈现** `stimulusDisplayMs`（默认 450，ERP 预设 400）：中央字消失，减少「盯着字思考」。
- **反应窗** `responseWindowMs`（默认 1500）：自 `stimulusOnset` 起计时，按钮全程可点。

正式多 Block：Block 边界 → `recordBlockEnd` → `safeStopRecord` → 休息 → `safeStartRecord`。

---

## 3. 时间戳字段

| 阶段 | JSON 字段 | 补偿 |
|------|-----------|------|
| 注视 | `fixationOnset` | +compMs |
| 色词出现 | **`stimulusOnset`** | +compMs（ERP 主锁） |
| 色词消失 | `stimulusOffset` | +compMs |
| 按键 | `responseOnset` | 不补偿 |
| 试次结束 | `trialEnd` | +compMs |
| RT | `rt` | stimulus→response，导出时 −compMs |

`stimulusOffset` 是实际状态切换时间，不再用“onset + 计划呈现时长”推算。`stimulusOffsetSource` 区分：

- `response_terminated_post_frame`：可见期内作答，作答使刺激消失后在实际绘制帧记录；
- `display_timer_post_frame`：显示定时结束后的实际绘制帧；
- `timeout_terminated_post_frame`：刺激仍可见时反应窗超时，实际隐藏后的绘制帧；
- `trial_termination_fallback`：异常情况下以试次结束兜底。

另有：`actualStimulusDurationMs`、`outcomeLabel`（correct/error/miss）及 `phaseMarkers[]`。RT 汇总只纳入正式、正确且有 RT 的反应，错误反应 RT 仍保留在 trial 原始数据中但不进入条件均值。

---

## 4. 预设

| 预设 | 正式 | Block | ISI | 练习 |
|------|------|-------|-----|------|
| 基础版（约24分钟组合） | 96 | 1 | 400ms | 8 |
| 行为学标准(C组) | 72 | 1 | 500ms | 16 |
| ERP前额探索 | 96 | 2 | 1200ms | 12 |
| 快速调试 | 40 | 1 | 500ms | 8 |

---

## 5. 存储

- 本地：`Documents/stroop_behavioral_records/`
- 录制目录：`STROOP_<姓名>.json`
- 云端：`t_behavioral_records`，`trialsData.meta.eegBlockManifests`（多 Block 时）

---

## 6. 指标（离线/报告）

- 干扰效应 RT = mean(RT_incongruent) − mean(RT_congruent)（正式、非 Miss）
- 准确率干扰、分条件 RT/准确率


---

## 综合报告（行为 + 脑电）

> **更新**：2026-08-16 · 总览见 [PARADIGM_REPORT_README.md](PARADIGM_REPORT_README.md)

- 任务正常结束后进入对应 `*CombinedReportView`（Go/No-Go 为独立 `gonogo_rpt.dart`）。
- 共享壳：雷达 5 维、口语化智能解读、结局条、**可切换行为图表2**、前额 EEG。
- 参数/图表设计依据：[范式报告参数设计表.md](范式报告参数设计表.md)；原始调研备份：[参考资料.md](参考资料.md)。

- 本范式报告构建：`lib/Pages/stroop_combined_rpt.dart`（`StroopCombinedReportView`）
- 行为图表2类型：rtTrend
