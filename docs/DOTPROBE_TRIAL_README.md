# 点探测 — Trial 技术文档

> **状态**：行为版本 `2.0`、schema `2`；2026-10-30 新增乳腺专项固定刺激集。

**代码**：`lib/Pages/dotprobe_game.dart`、`dotprobe_task_config.dart`、`lib/Controller/dotprobe_behavior_controller.dart`

## 1. 通用版与乳腺专项版

| 预设 | 正式设计 |
|---|---|
| 行为学标准(C组) | 情绪—中性词对，500 ms，80 试次，一致/不一致 1:1 |
| ERP前额探索 | 多刺激时长、更高试次数，用于探索性 ERP |
| RXWK乳腺专项 | 固定 V1 词表，1 Block × 80 试次，刺激 500 ms、反应窗 1500 ms |

乳腺专项刺激集 ID 为 `breast_cancer_words_v1_20261030`。五类各 8 对词，每对呈现 2 次：

- `breast_cancer_negative`
- `breast_cancer_positive`
- `general_negative`
- `general_positive`
- `neutral_neutral`

每类 16 试次内均严格平衡一致/不一致 8:8、目标词左右 8:8、探针左右 8:8。`neutral_neutral` 的左右目标仅用于呈现平衡，不进入注意偏向分数。

## 2. Trial 字段

| 字段 | 含义 |
|---|---|
| `fixationOnset` | 注视点实际出现时间（epoch ms） |
| `stimulusOnset` / `stimulusOffset` | 词对实际出现/消失时间 |
| `probeOnset` / `probeOffset` | 探针实际出现/消失时间 |
| `responseOnset` | 有反应时的按键时间 |
| `trialEnd` | 试次结束时间 |
| `pairId` | 固定词对 ID，如 `BCN01` |
| `pairType` | 上述五类之一 |
| `stimulusSetId` | 刺激集版本，下载脚本必须保留 |
| `emotionalWord` / `neutralWord` | 目标词和比较词；命名沿用旧字段以兼容历史脚本 |
| `emotionalSide` / `probeSide` | 目标词侧与探针侧 |
| `isCongruent` / `condition` | 探针是否落在目标词位置 |
| `responseSide` / `correct` / `rtMs` | 反应、正确性和 RT |
| `trialSeed` | 该试次随机种子 |

正式分析以实际 `stimulusOnset`、`stimulusOffset`、`probeOnset`、`probeOffset` 为准，不用计划时长反推。

## 3. 汇总与 EEG

- `summaryByCondition`：通用的一致/不一致正确率与 RT。
- `attentionBiasByPairType`：排除练习和 `neutral_neutral` 后，按四种效价分别计算注意偏向 RT。
- ERP 可锁定 `stimulusOnset`（词对加工）或 `probeOnset`（空间定向/反应）；预注册中应固定一种锁时方案。
- 组合内通过 `meta.comboSessionId` 与总清单、校准、LeadOff 和 EEG block 关联。

## 4. 质控

- 正式试次必须为 80；五类各 16。
- 每个 `pairId` 必须出现 2 次。
- 每类一致性、目标侧、探针侧都必须为 8:8。
- 只纳入正确且 RT 在预注册范围内的试次计算偏向分数；范围由分析脚本统一决定，不在 App 内静默删试次。

---

## 综合报告（行为 + 脑电）

- 报告构建：`lib/Pages/dotprobe_combined_rpt.dart`（`DotProbeCombinedReportView`）
- 行为图表2类型：RT trend
