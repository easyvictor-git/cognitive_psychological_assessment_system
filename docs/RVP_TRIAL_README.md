# RVP 数字哨兵 — Trial 技术文档

> **状态**：v0.1 — `rvp_task_config.dart` 已实现数字流生成；`rvp_game.dart` GameEngine **待实现**  
> **行为学参考**：`范式参数表.xlsx` C 组 · Wesnes & Warburton (1983) · CANTAB RVP  
> **模板**：Block × SOA 难度阶梯（[PARADIGM_BUILD_GUIDE.md](PARADIGM_BUILD_GUIDE.md) §1.2）

**代码**：`lib/Pages/rvp_game.dart`、`lib/Pages/rvp_task_config.dart`、`lib/Controller/rvp_behavior_controller.dart`

---

## 1. 任务定义

- 中央快速呈现数字 **2–9**（每次可见 `digitDisplayMs`，默认 100 ms）。
- 被试监控 **连续三数字目标序列**（默认 `2-4-6` 或 `3-5-7`），见序列**最后一位**后在 `responseWindowMs` 内按键。
- **非**单数字 CPT：必须判断三连序，见参数表 §有效性说明。

| C 组默认 | 值 |
|----------|-----|
| SOA | 1000 ms（100 ms 显示 + 900 ms 空屏） |
| 目标频率 | ≈ 每 30 数字 1 次完整序列（3.3%） |
| 正式数字量 | 420 个/Block（SOA 1000 ms ≈ 7 min） |
| 练习 | 60 个数字，约每 12 个 1 次目标，有反馈 |
| 正式反馈 | **关闭** |

---

## 2. 范式类型：连续流 + Block × 阶梯

与 Stroop/MOT 不同，RVP **没有离散「试次」边界**，最小对齐单元为 **`RvpDigitEvent`（每个数字 onset）**。

**难度阶梯 = SOA（ms）**：

```
练习（固定 SOA，practiceDigitCount 个数字）
for block = 1 .. totalBlocks:
    for soa in resolveSoaLevels():   // 如 1200 → 1000
        跑 digitsPerSoaLevel（或 formalDigitsPerBlock）个数字
    Block 结束 → 停录 / 休息 / 下 Block 再录
```

| 模式 | 说明 |
|------|------|
| `single` | 固定 SOA 1000 ms × 420 数字/Block（≈7 min） |
| `gradient` | Block 内 1200→1000 ms，每级 210 数字（ERP 预设 2 Block） |
| `customList` | 自定义 SOA 列表 |

---

## 3. 时间戳（每个数字 / 每次目标）

| 字段 | 含义 | 采集 |
|------|------|------|
| `digitOnset` | 数字出现 | postFrameCallback + 补偿 |
| `digitOffset` | 数字消失 | onset + digitDisplayMs |
| `targetAnchorOnset` | 目标序列第 3 位出现 | 同 digitOnset（`targetSequenceHit==3`） |
| `responseOnset` | 按键 | DateTime.now()，不补偿 |
| `trialEnd` | 反应窗结束或超时 | Timer |
| `rt` | response − targetAnchorOnset | 导出 −compMs |

**响应试次 JSON**（由连续流聚合）：每次 `isResponseAnchor` 记 1 条，含 `blockIndex`、`segmentIndex`、`soaMs`、`hit/miss/fa` 标记。

---

## 4. 预设

| 预设 | Block | SOA | 正式时长 | 目标序列 |
|------|-------|-----|----------|----------|
| 行为学标准(C组) | 1 | 1000 ms 固定 | 420 数字 | 2-4-6 |
| ERP前额探索 | 2 | 1200→1000 梯度 | 2×420 数字 | 3-5-7；**每 10 数字 1 次目标**（≈84 锚点/全程） |
| 快速调试 | 1 | 1000 ms | 90 数字 | 2-4-6 |

---

## 5. 行为学指标（离线）

| 指标 | 说明 |
|------|------|
| A′ | 低频率警觉任务核心（非参数 d′） |
| Hit rate / Miss | 目标序列命中率 |
| False alarm | 非目标按键率 |
| RT mean & SD（命中） | SD 升高 → 注意不稳定 |
| Vigilance decrement | 按 Block 内 quartile 或 SOA 段比较命中率 |

**EEG（前额 5 导，离线）**：额中线 **theta** 功率/相位变异性与 RTV、持续注意衰退相关（见 RVP_最终范式说明 §EEG）。

### ERP 试次数：加密度 vs 加时

行为学 CANTAB（≈每 30 数字 1 次）在 7 min 内目标偏少，**不适合**单独做 P300 叠加。文献常见做法：

| 策略 | 例子 |
|------|------|
| **提高目标密度** | Inquisit RVIP：1200 数字、96 目标，平均间隔 **~9** 个数字（≈12 min）；本 App ERP 预设 **N=10** |
| **加长 + 仍低密度** | CANTAB 仍 7 min；部分研究多 Block/重复跑 |
| **多段/多被试叠加** | RSVP-BCI：多 session × 150 trial，凑 300+ target epoch |
| **经典 oddball** | 600 trial 中目标比例 15–25%，一次实验即可 80–150 次目标相关试次 |

结论：脑电研究**不必然**「做很久很久」；更常 **提高目标率** 或 **略延长 + 多 Block**，本预设 2 Block×420 数字、N=10 → 约 **84** 个锚点。

---

## 6. 实现检查清单

- [x] `buildFullDigitStream()` + Block×SOA 阶梯
- [ ] `RvpGameEngine`：按 SOA 定时呈现数字、响应窗、无正式反馈
- [ ] 练习/正式标记；`rvp_params` 持久化
- [ ] 路由 + `main.dart` taskItems
- [ ] `RVP_<姓名>.json` + 多 Block manifest
- [ ] 分段命中率写入 `sessionMeta`

---

## 7. 相关文档

- [PARADIGM_BUILD_GUIDE.md](PARADIGM_BUILD_GUIDE.md) §1.2 Block×阶梯
- [EEG_TRIAL_ALIGNMENT_README.md](EEG_TRIAL_ALIGNMENT_README.md)
- 暑研交付：`D:\暑研分夹\范式调研\最终集合\RVP_最终范式说明.md`


---

## 综合报告（行为 + 脑电）

> **更新**：2026-08-16 · 总览见 [PARADIGM_REPORT_README.md](PARADIGM_REPORT_README.md)

- 任务正常结束后进入对应 `*CombinedReportView`（Go/No-Go 为独立 `gonogo_rpt.dart`）。
- 共享壳：雷达 5 维、口语化智能解读、结局条、**可切换行为图表2**、前额 EEG。
- 参数/图表设计依据：[范式报告参数设计表.md](范式报告参数设计表.md)；原始调研备份：[参考资料.md](参考资料.md)。

- 本范式报告构建：`lib/Pages/rvp_combined_rpt.dart`（`RvpCombinedReportView`）
- 行为图表2类型：LineSeries Block 命中率
