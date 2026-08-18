# 延迟匹配 — Trial 技术文档

> **状态**：v1.0 宫格图案 · `dms_game.dart`  
> **模板**：Block × 延迟阶梯 — [PARADIGM_BUILD_GUIDE.md](PARADIGM_BUILD_GUIDE.md)

**代码**：`lib/Pages/dms_game.dart`、`dms_task_config.dart`、`dms_stimulus.dart`、`lib/Controller/dms_behavior_controller.dart`

## 图案呈现（宫格）

| 配置项 | 枚举 | 说明 |
|--------|------|------|
| 呈现模式 | `DmsGridMode` | `single` 单图 · `grid4` 四宫格 (2×2) · `grid9` 九宫格 (3×3) |
| 非匹配难度 | `DmsNonMatchDifficulty` | `oneCell` 改 1 格 · `twoCells` 改 2 格 |

每格为一种**彩色基础图形**（圆/方/三角 + 实心/条纹/点/十字纹理），组合成整幅「图案」。

### 试次生成规则

- **匹配 (`match`)**：`testCells` 与 `sampleCells` 为相同图形集合（multiset），仅**宫格位置打乱** → 应答「相同」。
- **非匹配 (`non_match`)**：随机替换 **1 或 2** 个宫格内的图形（由 `nonMatchDifficulty` 决定），再打乱位置 → 应答「不同」。
- 单图模式 (`single`) 等价于 1 格，逻辑相同。

## C 组默认

- 延迟 0/4/12 s 阶梯；**四宫格** + 非匹配**改 1 格**；匹配比例 50%。

## Trial JSON 字段（节选）

| 字段 | 含义 |
|------|------|
| `gridMode` | `single` / `grid4` / `grid9` |
| `nonMatchDifficulty` | `oneCell` / `twoCells` |
| `sampleCells` / `testCells` | 每格 `{shape, color, pattern}` 数组 |
| `isMatch` | 真 =  multiset 相同（仅位置变） |
| `fixationOnset` / `sampleOnset` / `testOnset` / `responseOnset` / `trialEnd` | 时间戳 |
| `paradigmFamily` | `CANTAB_DMS_GRID` |

兼容字段 `sampleShape` / `testShape` 仍为首格形状名，供旧报表脚本使用。

## 预设

| 预设 | 布局 | 用途 |
|------|------|------|
| 行为学标准(C组) | 四宫格 · 改 1 格 | 文献对标 |
| ERP前额探索 | 四宫格 · 改 1 格 | 前额 ERP，试次更密 |
| 快速调试 | 四宫格 | 开发联调 |

配置页 **图案布局** ExpansionTile 可改为单图 / 九宫格或「改 2 格」提高难度。

## 自测清单

- [ ] Config：单图 / 四宫 / 九宫 + 改 1 格 / 改 2 格 各跑 2～3 试  
- [ ] 匹配试次：仅位置变化，图形集合一致  
- [ ] 非匹配：肉眼可见 1～2 格不同  
- [ ] Tutorial → Game 跑通；Block 停录 / manifest  
- [ ] JSON `sampleCells`/`testCells` 与 CSV 抽检


---

## 综合报告（行为 + 脑电）

> **更新**：2026-08-16 · 总览见 [PARADIGM_REPORT_README.md](PARADIGM_REPORT_README.md)

- 任务正常结束后进入对应 `*CombinedReportView`（Go/No-Go 为独立 `gonogo_rpt.dart`）。
- 共享壳：雷达 5 维、口语化智能解读、结局条、**可切换行为图表2**、前额 EEG。
- 参数/图表设计依据：[范式报告参数设计表.md](范式报告参数设计表.md)；原始调研备份：[参考资料.md](参考资料.md)。

- 本范式报告构建：`lib/Pages/dms_combined_rpt.dart`（`DmsCombinedReportView`）
- 行为图表2类型：LineSeries 延迟准确率
