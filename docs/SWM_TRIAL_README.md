# SWM 空间工作记忆 — Trial 技术文档（CANTAB）

**代码**：`lib/Pages/swm_game.dart`、`lib/Pages/swm_task_config.dart`、`lib/Pages/swm_box_layout.dart`、`lib/Controller/swm_behavior_controller.dart`

**范式族**：剑桥 CANTAB Spatial Working Memory（箱搜索 + 右侧代币列），**无编码预览阶段**。`paradigmVersion: 2.1`

---

## 1. 任务定义

- 左侧：2–12 个彩色箱（C 组阶梯 2→3→4→6→8）。箱位由 `useCantabFixedBoxLayout` 控制：
  - **true（默认）**：剑桥标准，同色箱屏幕坐标固定，仅代币换箱；
  - **false**：每题 `trialScatterPositions` 随机散布。
- 右侧：与箱数等长的空槽列；每箱藏 1 枚黄色代币，需逐枚搜索找出。
- 找到一枚后代币飞入右侧列，开启**下一枚**搜索；先前空箱可再次打开。
- C 组题量：≤4 箱每级 6 题，6/8 箱每级 8 题（`trialsPerDifficultyLevel=0` 时自动）；可多 **Block** 重复整条阶梯。

## 2. 配置项（`SwmTaskConfig`）

| 类别 | 字段 | 说明 |
|------|------|------|
| 难度 | `difficultyScheduleMode` | `gradient` / `single` / `customList` |
| 梯度 | `min/maxDifficultyLevel`, `difficultyStep` | 箱数递增 |
| 自定义 | `customDifficultyLevels` | 如 `2,3,4,6,8` |
| 题量 | `trialsPerDifficultyLevel` | 0 = CANTAB 自动；>0 覆盖每级题数 |
| 固定 | `singleDifficultyLevel`, `singleTrialsPerBlock` | 固定箱数 × 每 Block 题数 |
| Block | `totalBlocks` | 每 Block 重复完整阶梯 |
| 练习 | `enablePractice`, `practiceBoxCount`, `practiceTrials` | |
| 时间 | `fixationDurationMs`, `problemTimeLimitMs`（0=不限）, `tokenRevealMs`, `isiDurationMs` | |
| 计分 | `enableStrategyScoring` | CANTAB 策略分 |
| 反馈 | `practiceShowFeedback`, `formalShowFeedback` | |
| 布局 | `useCantabFixedBoxLayout` | true = 固定箱位(CANTAB)；false = 每题随机散布 |

## 3. 试次状态机

```
[FIXATION] → [SEARCH] ⇄ (找到代币 → [TOKEN_FLY] → 继续 SEARCH) → [ITI] → 下一题
```

正式 Block 之间：`ParadigmGameHelpers.onFormalBlockBoundary`（段间休息 + EEG 分段 manifest）。

## 4. 错误与策略（CANTAB 对齐）

| 指标 | 定义 |
|------|------|
| **withinErrors** | 同一轮搜索中再次点击已确认空箱 |
| **betweenErrors** | 再次点击已出过代币的箱 |
| **strategyScore** | 找到一枚后，下一次搜索首点 ≠ 最小未出代币箱号（越低越好） |

## 5. EEG / 行为打标点（`phaseMarkers` + 题级 onset）

与连续 EEG CSV 的 `timestamp_ms` 对齐（`postFrameCallback` + 帧补偿）。**不**使用范式层 `sendEvent`。

### 5.1 题级字段（每 problem 一条 `SwmTrialData`）

| 字段 | 含义 | 文献 / 分析用途 |
|------|------|----------------|
| `fixationOnset` | 「+」呈现 | 试次 epoch、基线 |
| `searchDisplayOnset` | 箱阵可见 | **刺激锁时**（视觉搜索 / 负荷起始） |
| `firstTouchOnset` | 首次开箱 | **反应锁时**（运动与决策起始） |
| `trialEnd` | 本题结束 | 试次截止、分段基线 |
| `touches[]` | 每次点击类型与时间 | 探索轨迹、错误时刻 |
| `phaseMarkers[]` | 细粒度阶段列表 | 见下表 |

兼容旧脚本：JSON 仍写出 `searchOnset` = `searchDisplayOnset`。

### 5.2 `phaseMarkers` 推荐锁时（按 CANTAB / Owen / 前额 ERP 探索）

| phase | 何时 | 建议分析 |
|-------|------|----------|
| `fixation_onset` | 注视点出现 | 试次对齐、基线 |
| `search_display_onset` | 箱阵呈现 | **ERP 刺激锁**（Fz 等）；搜索负荷 onset |
| `first_touch_onset` | 首次点击箱 | 反应锁；运动起始 |
| `open_empty` | 开到空箱 | 探索 / 记忆更新 |
| `token_found` | 开到代币 | 正确发现；反馈前成分 |
| `token_reveal_onset` | 代币飞入动画 | 反馈窗（奖赏相关探索） |
| `next_search_onset` | 找下一枚前 | **题内 mini-search**；负荷递增（多箱题） |
| `within_error` | 重复点空箱 | CANTAB within；错误相关电位 |
| `between_error` | 重复点已出代币箱 | CANTAB between |
| `problem_end` | 本题结束 | 分段、完成/超时 |

**前额 5 导（Fp1/Fp2/Fz/F3/F4）建议**：

1. 主分析：**`search_display_onset`** 锁时，箱数作负荷；  
2. 探索性：**`next_search_onset`** 看重入搜索的工作记忆更新；  
3. 错误相关：**`within_error` / `between_error`**（需足够错误试次）；  
4. 不宜声称标准 **N2pc/CDA**（需枕顶电极）。

**参考文献**：Owen et al., CANTAB SWM；Cambridge Cognition SWM manual；视觉搜索与工作记忆 ERP 综述（刺激 vs 反应锁）。

## 6. 存储

- 本地：`Documents/swm_behavioral_records/`
- 录制目录：`SWM_<姓名>.json`
- Block：`ParadigmEegSessionTracker` + `recordBlockEndAndWriteManifest`


---

## 综合报告（行为 + 脑电）

> **更新**：2026-08-16 · 总览见 [PARADIGM_REPORT_README.md](PARADIGM_REPORT_README.md)

- 任务正常结束后进入对应 `*CombinedReportView`（Go/No-Go 为独立 `gonogo_rpt.dart`）。
- 共享壳：雷达 5 维、口语化智能解读、结局条、**可切换行为图表2**、前额 EEG。
- 参数/图表设计依据：[范式报告参数设计表.md](范式报告参数设计表.md)；原始调研备份：[参考资料.md](参考资料.md)。

- 本范式报告构建：`lib/Pages/swm_combined_rpt.dart`（`SwmCombinedReportView`）
- 行为图表2类型：LineSeries 负荷错误
