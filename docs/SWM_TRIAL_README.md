# SWM 空间工作记忆 — Trial 技术文档

> **状态**：paradigm 2.2 / schema 2。公开方法兼容的独立实现；不是 Cambridge Cognition 官方软件，也不含官方常模。

**代码**：`lib/Pages/swm_game.dart`、`lib/Pages/swm_task_config.dart`、`lib/Pages/swm_box_layout.dart`、`lib/Controller/swm_behavior_controller.dart`

## 1. 任务与行为学标准预设

被试反复点击屏幕上的彩色箱寻找代币。每找到一枚代币，就开始下一轮搜索；已出过代币的箱不会再藏代币。任务没有编码预览阶段。

| 项目 | 行为学标准(C组) |
|---|---|
| 正式箱数 | 4、6、8 箱 |
| 正式题量 | 每个箱数 4 题，共 12 题 |
| 练习 | 3 箱 × 4 题，有反馈 |
| 箱位和颜色 | 每题重新随机，并保存实际坐标与 ARGB 颜色 |
| 单题时限 | 0 = 不限时 |
| 正式提示 | 不标记已经出过代币的箱 |

公开研究经常采用 4/6/8 箱、每级 4 题。当前刺激外观和具体随机化是本项目实现，因此论文中应写成“computerized spatial working-memory box-search task, based on the CANTAB SWM procedure”，不能写成“administered with CANTAB”或直接套官方常模。

设置页的 **六院基础版** 与上述行为学标准结构相同，优先用于行为指标和搜索期时频分析；不通过增加题量强行把 12 个题级 onset 包装成稳定 ERP。

## 2. 状态机

```text
FIXATION → SEARCH
             ├─ 空箱：继续 SEARCH
             ├─ 找到代币：TOKEN_REVEAL → 下一轮 SEARCH
             └─ 找齐全部代币 / 超时：ITI → 下一题
```

代币位置、箱位、颜色和点击轨迹均在每题 JSON 中落盘。`search_display_onset`、`token_reveal_onset` 和 `next_search_onset` 都在实际绘制后的回调中记录。

## 3. 错误与策略口径

| 字段 | 定义 |
|---|---|
| `withinErrors` | 同一轮搜索内，再次点击本轮已经确认为空的箱 |
| `betweenErrors` | 点击此前已经找到过代币的箱 |
| `doubleErrors` | 一次点击同时满足 within 与 between；单独保存，避免总错误重复计算 |
| `totalErrors` | `withinErrors + betweenErrors - doubleErrors` |
| `searchStartBoxes[]` | 每轮搜索的第一个箱号 |
| `strategyScore` | 每题使用过多少个不同的搜索起始箱；越低表示起始策略越一致 |

报告中的策略汇总只使用 6/8 箱题。它是可复算的原始策略指标，不是 CANTAB 商业软件的标准分或百分位。

## 4. EEG 与逐题字段

| 字段 / phase | 含义 | 建议用途 |
|---|---|---|
| `fixationOnset` / `fixation_onset` | 注视点实际出现 | 基线 |
| `searchDisplayOnset` / `search_display_onset` | 箱阵实际出现 | 负荷刺激锁定 |
| `firstTouchOnset` / `first_touch_onset` | 第一次开箱 | 反应锁定 |
| `open_empty` | 打开空箱 | 搜索更新 |
| `within_error` / `between_error` | 错误点击 | 错误相关探索 |
| `token_found` | 确认找到代币 | 正确发现事件 |
| `token_reveal_onset` | 代币动画实际出现 | 反馈锁定 |
| `next_search_onset` | 下一轮搜索画面实际开始 | 工作记忆更新 |
| `problem_end` | 完成或超时 | 题目结束 |

每次点击还保存 `searchIndex`、`tokenIndex`、`isSearchStart` 和时间戳。每题保存 `boxPositions[]`、`boxColorsArgb[]`、`tokenBoxSequence[]`、`trialSeed`；因此离线分析不依赖跨版本按 seed 猜测刺激。

## 5. 存储与发表边界

- 本地文档目录：`swm_behavioral_records/`
- EEG 录制目录副本：`SWM_<姓名>.json`
- 云端：`t_behavioral_records`，`paradigmVersion=2.2`
- 三条链路均包含相同 `sessionMeta`、summary、trials 和 EEG session meta。

可以发表原始错误数、分箱数错误、完成时间和明确定义的策略分；跨文献比较时必须核对箱数、每级题数、布局随机化、反馈、样本和设备。不得将本项目分数换算为官方 CANTAB 常模。

参考：公开 4/6/8 箱、每级 4 题方法与 Box Task 复现实例，[Kessels & Postma, 2018](https://doi.org/10.3758/s13428-017-0966-7)；CANTAB 字段定义见 [NDA CANTAB data structure](https://nda.nih.gov/data_structure?short_name=cantab01)。
