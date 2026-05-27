# Raven (RAVEN) Trial 技术文档

> **状态**：脚手架生成模板，请补全后作为实现契约。  
> **流程**：docs/PARADIGM_BUILD_GUIDE.md

**代码**：`lib/Pages/raven_game.dart`、`lib/Pages/raven_task_config.dart`、`lib/Controller/raven_behavior_controller.dart`

---

## 1. 任务定义

- TODO：刺激、反应规则、练习/正式
- **基础模板**：`buildFullSchedule()` = 练习 + 每 Block **重复**难度阶梯（BUILD_GUIDE §1.2）
- 占位：`totalBlocks=1`，`formalTrialCount` 由阶梯 × Block 推导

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

- 本地：`Documents/raven_behavioral_records/`
- 录制目录：`Raven_<姓名>.json`
- 对齐：JSON epoch ms + CSV `timestamp_ms`（见 EEG_TRIAL_ALIGNMENT_README.md）

