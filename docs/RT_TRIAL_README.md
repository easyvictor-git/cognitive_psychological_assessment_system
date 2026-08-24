# RT (RT) Trial 技术文档

> **状态**：脚手架生成模板，请补全后作为实现契约。  
> **流程**：docs/PARADIGM_BUILD_GUIDE.md

**代码**：`lib/Pages/rt_game.dart`、`lib/Pages/rt_task_config.dart`、`lib/Controller/rt_behavior_controller.dart`

---

## 1. 任务定义

- TODO：刺激、反应规则、练习/正式
- **基础模板**：`buildFullSchedule()` = 练习 + 每 Block **重复**难度阶梯（BUILD_GUIDE §1.2）
- 占位：`totalBlocks=1`，`formalTrialCount` 由阶梯 × Block 推导
- **基础版（辅助项）**：简单反应与选择反应各 20 试、4 练习、前期间 1000–2500 ms；不计入六个核心范式的 20 分钟预算。

## 2. 试次状态机

```
TODO: 例如
[FIXATION] → [STIMULUS] → [ISI] → 下一试
```

## 3. 时间戳字段表（必填）

| 阶段 | JSON 字段 | 说明 |
|------|-----------|------|
| TODO | `startTime` / `stimulusOnset` | postFrameCallback + 帧补偿 |
| | | |

## 4. Block 与录制

- `ParadigmEegSessionTracker` + 每 Block `safeStop` / `safeStart`
- 见 PARADIGM_BUILD_GUIDE §3

## 5. 存储路径

- 本地：`Documents/rt_behavioral_records/`
- 录制目录：`Rt_<姓名>.json`
- 对齐：JSON epoch ms + CSV `timestamp_ms`（见 EEG_TRIAL_ALIGNMENT_README.md）


---

## 综合报告（行为 + 脑电）

> **更新**：2026-08-16 · 总览见 [PARADIGM_REPORT_README.md](PARADIGM_REPORT_README.md)

- 任务正常结束后进入对应 `*CombinedReportView`（Go/No-Go 为独立 `gonogo_rpt.dart`）。
- 共享壳：雷达 5 维、口语化智能解读、结局条、**可切换行为图表2**、前额 EEG。
- 参数/图表设计依据：[范式报告参数设计表.md](范式报告参数设计表.md)；原始调研备份：[参考资料.md](参考资料.md)。

- 本范式报告构建：`lib/Pages/rt_combined_rpt.dart`（`RtCombinedReportView`）
- 行为图表2类型：rtTrend
