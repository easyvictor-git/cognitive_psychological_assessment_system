# -*- coding: utf-8 -*-
"""Refresh project docs: references index, master README, report README, per-paradigm pointers."""
from __future__ import annotations

from pathlib import Path
from datetime import date

ROOT = Path(__file__).resolve().parents[1]
DOCS = ROOT / "docs"
REFS = DOCS / "references"
TODAY = date.today().isoformat()

PARADIGMS = [
    ("STROOP", "色词干扰", "stroop", "StroopCombinedReportView", "rtTrend"),
    ("GONOGO", "快速刹车", "gonogo", "GonogoCombinedReportView（独立壳）", "本地 RT 趋势"),
    ("SST", "停止信号", "sst", "SstCombinedReportView", "rtTrend"),
    ("FLANKER", "箭头冲突", "flanker", "FlankerCombinedReportView", "rtTrend"),
    ("WCST", "威斯康星分类", "wcst", "WcstCombinedReportView", "LineSeries 滚动准确率"),
    ("NBACK", "工作记忆", "nback", "NbackCombinedReportView", "CategoryStat RT 分布"),
    ("SWM", "空间工作记忆", "swm", "SwmCombinedReportView", "LineSeries 负荷错误"),
    ("PAL", "配对联结学习", "pal", "PalCombinedReportView", "LineSeries 负荷准确率"),
    ("DMS", "延迟匹配", "dms", "DmsCombinedReportView", "LineSeries 延迟准确率"),
    ("RVP", "数字哨兵", "rvp", "RvpCombinedReportView", "LineSeries Block 命中率"),
    ("MOT", "多目标追踪", "mot", "MotCombinedReportView", "LineSeries 负荷 F1"),
    ("DOTPROBE", "点探测", "dotprobe", "DotProbeCombinedReportView", "rtTrend"),
    ("TMT", "连线任务", "tmt", "TmtCombinedReportView", "rtTrend"),
    ("IGT", "爱荷华赌博", "igt", "IgtCombinedReportView", "Sequence 选牌+余额"),
    ("CGT", "剑桥赌博", "cgt", "CgtCombinedReportView", "Sequence 输赢+积分"),
    ("RT", "反应时间", "rt", "RtCombinedReportView", "rtTrend"),
    ("MOTOR", "运动控制", "motor", "MotorCombinedReportView", "rtTrend"),
    ("SOC", "剑桥袜袋", "soc", "SocCombinedReportView", "LineSeries 双轴难度"),
    ("RAVEN", "瑞文矩阵", "raven", "RavenCombinedReportView", "LineSeries 双轴难度"),
]


def write(path: Path, text: str) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text.lstrip("\n"), encoding="utf-8", newline="\n")
    print("wrote", path.relative_to(ROOT))


def build_references_md() -> str:
    lines = [
        "# 参考资料索引与本地备份",
        "",
        f"> **更新**：{TODAY}  ",
        "> **目的**：把暑研调研原始材料、报告设计表等集中备份到仓库内，避免只依赖 `D:\\暑研分夹\\...` 外置路径。",
        "",
        "## 1. 本地备份位置",
        "",
        "| 目录 | 内容 | 来源 |",
        "|------|------|------|",
        "| [`docs/references/暑研最终集合/`](references/暑研最终集合/) | 19 范式最终说明 md、`范式参数表.xlsx`、去重分析、映射表、生成脚本等 | `D:\\暑研分夹\\范式调研\\最终集合\\` |",
        "| [`docs/references/暑研调研补充/`](references/暑研调研补充/) | 参数表副本、功能分解/纪要、问卷、文献 PDF 等 | `D:\\暑研分夹\\范式调研\\` |",
        "| [`docs/references/报告设计表/`](references/报告设计表/) | 范式报告参数设计表（含完整版）、工时评估 docx、Stroop 报告移植说明 | 本仓库 `docs/` 既有产物 |",
        "",
        "清单快照：[`docs/references/_inventory.tsv`](references/_inventory.tsv)",
        "",
        "## 2. 金标准文件（最常查）",
        "",
        "| 文件 | 用途 |",
        "|------|------|",
        "| `references/暑研最终集合/范式参数表.xlsx` | C 组 / ERP 预设参数金标准 |",
        "| `references/暑研最终集合/范式可调参数全年龄组推荐值.txt` | 全年龄组推荐值 |",
        "| `references/暑研最终集合/*_最终范式说明.md` | 各范式暑研说明 |",
        "| `references/报告设计表/范式报告参数设计表_完整版.xlsx` | 雷达 5 维 + 行为图 1/2 + EEG 三类图设计 |",
        "| [`范式报告参数设计表.md`](范式报告参数设计表.md) | 设计表说明与生成脚本 |",
        "| [`PARADIGM_REPORT_README.md`](PARADIGM_REPORT_README.md) | **当前 App 综合报告实现总览** |",
        "",
        "## 3. 原路径对照",
        "",
        "| 原路径 | 本地备份 |",
        "|--------|----------|",
        "| `D:\\暑研分夹\\范式调研\\最终集合\\` | `docs/references/暑研最终集合/` |",
        "| `D:\\暑研分夹\\范式调研\\`（xlsx/docx/pdf） | `docs/references/暑研调研补充/` |",
        "| 仓库内报告设计 xlsx/docx | `docs/references/报告设计表/`（另留 originals 于 `docs/`） |",
        "",
        "## 4. 重新备份命令",
        "",
        "在项目根目录执行（需本机仍有 `D:\\暑研分夹\\...`）：",
        "",
        "```bash",
        "python tool/sync_reference_materials.py",
        "```",
        "",
        f"*生成日期：{TODAY}*",
        "",
    ]
    return "\n".join(lines)


def build_report_readme() -> str:
    rows = []
    for pid, title, code, view, chart2 in PARADIGMS:
        code_file = (
            f"`lib/Pages/{code}_rpt.dart`"
            if code == "gonogo"
            else f"`lib/Pages/{code}_combined_rpt.dart`"
        )
        rows.append(
            f"| {title} | {code_file} | `{view}` | {chart2} |"
        )

    return f"""# 认知范式综合报告说明（行为 + 脑电）

> **更新**：{TODAY}  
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
{chr(10).join(rows)}

**标杆 UX（优先参考）**：Go/No-Go、Flanker、Stroop、SST、N-back。

**Debug 路由**：`/{{id}}_rpt_debug`（见 `lib/Routers/router.dart`），如 `/igt_rpt_debug`、`/flanker_rpt_debug`。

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
- PAL 图表2 设计为热图，当前实现为负荷准确率折线。
- Go/No-Go 仍为独立报告壳，图表2 尚未迁到共享 `behaviorChart2`。
- CGT「冲动控制 / Delay Aversion」任务未支持时用非遗漏率近似。

---

## 5. 相关文档

- 总手册：[PARADIGMS_MASTER_README.md](PARADIGMS_MASTER_README.md)
- 文档索引：[README.md](README.md)
- 参考资料备份：[参考资料.md](参考资料.md)
- Stroop 历史移植笔记：[stroop_report.md](stroop_report.md)（部分内容已过时，以本文与共享壳为准）

*生成日期：{TODAY}*
"""


def build_master() -> str:
    status = "行为+EEG综合报告已接线"
    index_rows = []
    for i, (pid, title, code, view, chart2) in enumerate(PARADIGMS, 1):
        route = f"/{code if code != 'dotprobe' else 'dot_probe'}_configuration_view"
        if code == "dotprobe":
            route = "/dot_probe_configuration_view"
        trial = f"[{pid}_TRIAL_README.md]({pid}_TRIAL_README.md)"
        clin = f"[{pid}_CLINICIAN_GUIDE.md]({pid}_CLINICIAN_GUIDE.md)"
        index_rows.append(
            f"| {i} | {title} | `{route}` | {trial} | {clin} | {status} |"
        )

    return f"""# 认知范式总手册（19 项 · C 组 · 前额 ERP）

> **读者**：医生、研究负责人、开发联调  
> **更新**：{TODAY}  
> **参数金标准（本地备份）**：[参考资料.md](参考资料.md) → `references/暑研最终集合/范式参数表.xlsx`  
> **原路径（可选）**：`D:\\暑研分夹\\范式调研\\最终集合\\范式参数表.xlsx`  
> **单项技术文档**：`docs/{{ID}}_TRIAL_README.md`  
> **单项医生指南**：`docs/{{ID}}_CLINICIAN_GUIDE.md`  
> **综合报告总览**：[PARADIGM_REPORT_README.md](PARADIGM_REPORT_README.md)

---

## 1. 统一流程

1. 评估中心选范式 → `*_configuration_view`  
2. 预设：**行为学标准(C组)** 或 **ERP前额探索**（部分范式评估中心可跳过配置直达说明）  
3. 说明页 → 连接设备 → **开始测评**（Block 录制）  
4. 行为 JSON + EEG CSV 同文件夹  
5. 任务结束 → **行为 + 脑电综合报告**（雷达 / 行为图 / 前额 EEG）

详见 [PARADIGM_BUILD_GUIDE.md](PARADIGM_BUILD_GUIDE.md)、[EEG_TRIAL_ALIGNMENT_README.md](EEG_TRIAL_ALIGNMENT_README.md)、[PARADIGM_REPORT_README.md](PARADIGM_REPORT_README.md)。

---

## 2. 范式索引（19）

| # | 范式 | 路由 | Trial | 医生指南 | 状态 |
|---|------|------|-------|----------|------|
{chr(10).join(index_rows)}

---

## 3. 前额 5 导 ERP 对比总表

| 范式 | 主要对齐点 | 行为学预设要点 | ERP 预设差异（相对 C 组） |
|------|------------|----------------|---------------------------|
| 色词干扰 | 词 onset | 4 色；不一致 50%；反应窗 1500 ms；梯度试次见配置。 | 试次 ×1.2 |
| 快速刹车 | Go/No-Go 刺激 onset | 刺激 300 ms；ISI 700 ms；反应截止 500 ms。 | No-Go 比例不变，试次 +30% |
| 停止信号 | Go onset；Stop 信号 onset | Go 75%；SSD 追踪；200 试 / 2 Block。 | 同 C 组，Block 2 |
| 箭头冲突 | 箭头阵列 onset | 中央箭头；不一致比例可调；反应窗 C 组。 | 试次 +25% |
| 威斯康星分类 | 反应卡片 onset | 64 张；6 连续正确换规则；反馈 750 ms。 | 试次同 C 组 |
| 工作记忆 | 字母 onset | 1→2→3-back 梯度；SOA/窗 C 组。 | 2-back 试次 +30% |
| 空间工作记忆 | 搜索 onset（首次开箱） | CANTAB：箱搜索+代币列；within/between/策略。 | 箱数阶梯 +1 级试次 |
| 配对联结学习 | 编码/回忆 onset | 配对 1→2→3→6→8；编码 3 s/框。 | 阶梯多 1 重复 |
| 延迟匹配 | 样本/测试图 onset | 延迟 0/4/12 s；相似度阶梯。 | 每延迟 +5 试 |
| 数字哨兵 | 数字 onset；目标第三位 | SOA 1000 ms；每 30 数字 1 目标；420 数字/7 min。 | 每 10 数字 1 目标 |
| 多目标追踪 | cue / 运动 / 确认 | 8 球；负荷 2→5；追踪 8 s。 | 2→4 级，每级 +5 试 |
| 点探测 | 探测点 onset | 情绪-中性配对；探测点；SOA C 组。 | 试次 +30% |
| 连线任务 | 节点点击 onset | A/B 或 B-A；限时 C 组。 | 节点数同 C 组 |
| 爱荷华赌博 | 选牌 onset | 4 副牌；100 选；起始 $2000。 | 选择数 +20 |
| 剑桥赌博 | 决策/结果 onset | 红蓝盒；赌注比例 C 组。 | 轮数 +25% |
| 反应时间 | 刺激 onset | 简单/选择反应；随机 foreperiod。 | 试次 80→120 |
| 运动控制 | 目标出现 onset | 触屏点击目标；RT 分布。 | 试次 +30% |
| 剑桥袜袋 | 问题呈现 onset | 球塔最少步；时限 C 组。 | 问题数 +2 |
| 瑞文矩阵 | 矩阵 onset | 矩阵推理；逐级难度。 | 题量 +20% |

**说明**：本系统为 **前额连续 EEG**，不替代后部高密度 ERP 范式；成分解释宜结合 Theta/Alpha 功率、FRN/Pe 等前额相关指标，并在方法中写明电极布局。

---

## 4. 额外任务（不在 19 项正式报告设计表）

- 恐惧图片 `/fear_image`
- 闭眼/睁眼静息、四角眼动等基线范式（评估中心有入口；**不在**报告参数设计表 19 项内）

---

## 5. 联调 / 冒烟建议

1. 综合报告路径：IGT（序列图）→ N-back（分类 RT）→ Flanker（RT 趋势回归）
2. 再抽 DMS / CGT / Stroop 看折线与遗漏着色
3. Go/No-Go 仍为独立报告页（见报告总览）

---

## 6. 文档与备份

| 文档 | 用途 |
|------|------|
| [README.md](README.md) | docs 分区索引 |
| [参考资料.md](参考资料.md) | 暑研 xlsx/docx **本地备份**索引 |
| [PARADIGM_REPORT_README.md](PARADIGM_REPORT_README.md) | 综合报告实现 |
| [EEG_TRIAL_ALIGNMENT_README.md](EEG_TRIAL_ALIGNMENT_README.md) | Trial–CSV 对齐 |

*上次结构生成：`dart run tool/generate_paradigm_deliverables.dart`（若脚本仍存在）· 本文手工同步于 {TODAY}*
"""


def build_docs_readme() -> str:
    trial_rows = []
    for pid, title, *_ in PARADIGMS:
        trial_rows.append(
            f"| [{pid}_TRIAL_README.md]({pid}_TRIAL_README.md) / [{pid}_CLINICIAN_GUIDE.md]({pid}_CLINICIAN_GUIDE.md) | {title} |"
        )

    return f"""# 项目文档索引

> **更新**：{TODAY}  
> 按用途分区；**Trial 级 EEG 对齐**以 [EEG_TRIAL_ALIGNMENT_README.md](EEG_TRIAL_ALIGNMENT_README.md) 为准。  
> **综合报告**以 [PARADIGM_REPORT_README.md](PARADIGM_REPORT_README.md) 为准。  
> **暑研/设计表备份**见 [参考资料.md](参考资料.md)。

---

## 入门

| 文件 | 何时读 |
|------|--------|
| [architecture_overview.md](architecture_overview.md) | 刚接手：技术栈、目录结构、模块关系 |
| [UI_STRUCTURE_README.md](UI_STRUCTURE_README.md) | 改页面/路由：界面树、功能耦合点、路由速查 |

---

## 范式总览与构建

| 文件 | 何时读 |
|------|--------|
| **[PARADIGMS_MASTER_README.md](PARADIGMS_MASTER_README.md)** | **19 范式总手册**（路由、医生指南、ERP 对比、报告状态） |
| **[PARADIGM_REPORT_README.md](PARADIGM_REPORT_README.md)** | **行为+脑电综合报告**（共享壳、图表2、各范式入口） |
| **[参考资料.md](参考资料.md)** | 参数表 xlsx / 报告设计表 / 暑研说明 **本地备份** |
| [PARADIGM_BUILD_GUIDE.md](PARADIGM_BUILD_GUIDE.md) | 规划 → 脚手架 → 实现 |
| [PARADIGM_COPY_CHECKLIST.md](PARADIGM_COPY_CHECKLIST.md) | 实现时逐项勾选 |
| [PARADIGM_ROLLOUT_PLAN.md](PARADIGM_ROLLOUT_PLAN.md) | 上线/联调计划（历史） |
| [tool/README.md](../tool/README.md) | 脚手架与报告设计脚本 |

---

## 数据与对齐

| 文件 | 何时读 |
|------|--------|
| **[EEG_TRIAL_ALIGNMENT_README.md](EEG_TRIAL_ALIGNMENT_README.md)** | JSON + CSV 对齐、多 Block 索引 |
| [DATA_STORAGE_README.md](DATA_STORAGE_README.md) | 本地/云端/录制目录、上传路径 |

---

## 报告设计

| 文件 | 何时读 |
|------|--------|
| [范式报告参数设计表.md](范式报告参数设计表.md) | 设计表说明与生成脚本 |
| `范式报告参数设计表_完整版.xlsx` | 19 范式雷达/行为图/EEG 设计（亦备份于 references） |
| [stroop_report.md](stroop_report.md) | Stroop EEG 报告历史移植笔记（部分过时） |

---

## 单范式（实现契约 + 医生指南）

| 文件 | 范式 |
|------|------|
{chr(10).join(trial_rows)}
| [MOT_PRESETS.csv](MOT_PRESETS.csv) | MOT 预设参数表 |

---

## 硬件

| 文件 | 何时读 |
|------|--------|
| [OSCILLOSCOPE_README.md](OSCILLOSCOPE_README.md) | 蓝牙页示波器、实时波形、Mock |

---

## 快速导航

| 我想… | 读 |
|--------|-----|
| 查 19 范式总表 | [PARADIGMS_MASTER_README](PARADIGMS_MASTER_README.md) |
| 查综合报告 / 图表2 | [PARADIGM_REPORT_README](PARADIGM_REPORT_README.md) |
| 找暑研 xlsx 备份 | [参考资料](参考资料.md) |
| 新建认知范式 | [PARADIGM_BUILD_GUIDE](PARADIGM_BUILD_GUIDE.md) → Checklist |
| EEG 与 trial 对齐 | [EEG_TRIAL_ALIGNMENT_README](EEG_TRIAL_ALIGNMENT_README.md) |
| 数据存哪 | [DATA_STORAGE_README](DATA_STORAGE_README.md) |

*索引更新：{TODAY}*
"""


def build_design_table_md() -> str:
    return f"""# 范式报告参数设计表

> **更新**：{TODAY}  
> **实现总览**：[PARADIGM_REPORT_README.md](PARADIGM_REPORT_README.md)  
> **本地备份**：[参考资料.md](参考资料.md) → `references/报告设计表/`

## 表格文件

| 文件 | 说明 |
|------|------|
| [`范式报告参数设计表_完整版.xlsx`](./范式报告参数设计表_完整版.xlsx) | **当前主表**（19 范式已填） |
| [`范式报告参数设计表.xlsx`](./范式报告参数设计表.xlsx) | 空框架/早期版 |
| [`范式报告参数设计表_SST更新版.xlsx`](./范式报告参数设计表_SST更新版.xlsx) | SST 单独更新过程稿 |
| [`认知范式报告开发工时评估.docx`](./认知范式报告开发工时评估.docx) | 工时评估 |

绝对路径示例：

`{{REPO}}/docs/范式报告参数设计表_完整版.xlsx`

## 范围

含主菜单 **19** 个范式；已排除：恐惧图片、闭眼/睁眼静息、四角眼动。

## 表结构

| 大类 | 设计项 |
|------|--------|
| 雷达图 | 维度1–5（前端名称 / 指标名称） |
| 行为学 | 行为图表1、行为图表2 |
| 脑电 | 地形图、ERP Overlay、时频功率热力条带 |

布局以共享报告壳（原 Stroop 风格）为准。前额五点不可外推全头皮。

## 与当前 App 实现的关系

- 雷达与解读：各 `*_combined_rpt.dart` + `paradigm_insight_copy.dart`
- 行为图表2：共享 `behaviorChart2`（RT 趋势 / 折线 / 分类分布 / 序列）；详见 [PARADIGM_REPORT_README.md](PARADIGM_REPORT_README.md)
- EEG：`paradigm_display_eeg.dart` 的 `ParadigmDisplayEegProfile.*`

## 生成脚本

```bash
python tool/generate_paradigm_report_design_xlsx.py   # 重建空框架（慎用，会覆盖）
python tool/fill_sst_report_design.py                 # 仅 SST
python tool/fill_all_paradigm_report_design.py        # 填充完整版
```

*更新：{TODAY}*
"""


REPORT_SECTION = f"""

---

## 综合报告（行为 + 脑电）

> **更新**：{TODAY} · 总览见 [PARADIGM_REPORT_README.md](PARADIGM_REPORT_README.md)

- 任务正常结束后进入对应 `*CombinedReportView`（Go/No-Go 为独立 `gonogo_rpt.dart`）。
- 共享壳：雷达 5 维、口语化智能解读、结局条、**可切换行为图表2**、前额 EEG。
- 参数/图表设计依据：[范式报告参数设计表.md](范式报告参数设计表.md)；原始调研备份：[参考资料.md](参考资料.md)。
"""


def patch_paradigm_docs() -> None:
    for pid, title, code, view, chart2 in PARADIGMS:
        for suffix in ("TRIAL_README", "CLINICIAN_GUIDE"):
            path = DOCS / f"{pid}_{suffix}.md"
            if not path.exists():
                print("missing", path.name)
                continue
            text = path.read_text(encoding="utf-8")
            marker = "## 综合报告（行为 + 脑电）"
            extra = (
                REPORT_SECTION
                + f"\n- 本范式报告构建：`lib/Pages/{'gonogo_rpt' if code == 'gonogo' else code + '_combined_rpt'}.dart`（`{view}`）\n"
                + f"- 行为图表2类型：{chart2}\n"
            )
            if marker in text:
                # replace from marker to end-ish: keep content before marker
                pre = text.split(marker)[0].rstrip()
                text = pre + "\n" + extra
            else:
                text = text.rstrip() + "\n" + extra
            write(path, text)


def build_sync_script() -> str:
    return r'''# -*- coding: utf-8 -*-
"""Copy summer-research and report-design references into docs/references/."""
from pathlib import Path
import shutil

ROOT = Path(__file__).resolve().parents[1]
REFS = ROOT / "docs" / "references"
SRC_FINAL = Path(r"D:\暑研分夹\范式调研\最终集合")
SRC_PARENT = Path(r"D:\暑研分夹\范式调研")


def main() -> None:
    REFS.mkdir(parents=True, exist_ok=True)
    if SRC_FINAL.exists():
        dst = REFS / "暑研最终集合"
        if dst.exists():
            shutil.rmtree(dst)
        shutil.copytree(SRC_FINAL, dst)
        print("synced", dst)
    else:
        print("skip missing", SRC_FINAL)

    if SRC_PARENT.exists():
        dst = REFS / "暑研调研补充"
        dst.mkdir(exist_ok=True)
        for p in SRC_PARENT.iterdir():
            if p.is_file() and p.suffix.lower() in {".xlsx", ".docx", ".pdf", ".txt", ".md"} and not p.name.startswith("~$"):
                shutil.copy2(p, dst / p.name)
                print("copied", p.name)

    rep = REFS / "报告设计表"
    rep.mkdir(exist_ok=True)
    docs = ROOT / "docs"
    for p in docs.iterdir():
        if p.is_file() and (
            "范式报告参数设计表" in p.name
            or "认知范式报告开发工时评估" in p.name
            or p.name == "stroop_report.md"
        ):
            shutil.copy2(p, rep / p.name)
            print("report", p.name)

    inv = []
    for p in sorted(REFS.rglob("*")):
        if p.is_file() and p.name != "_inventory.tsv":
            inv.append(f"{p.relative_to(REFS).as_posix()}\t{p.stat().st_size}")
    (REFS / "_inventory.tsv").write_text("\n".join(inv), encoding="utf-8")
    print("files", len(inv))


if __name__ == "__main__":
    main()
'''


def patch_stroop_report_banner() -> None:
    path = DOCS / "stroop_report.md"
    if not path.exists():
        return
    text = path.read_text(encoding="utf-8")
    banner = (
        f"> **{TODAY} 状态说明**：正式结束页已迁到共享壳 "
        f"`StroopCombinedReportView`（`stroop_combined_rpt.dart` + "
        f"`ParadigmDisplayEegProfile.stroop`）。下文部分路径指向历史 "
        f"`stroop_rpt` / 专用 adapter，移植时请同时对照 "
        f"[PARADIGM_REPORT_README.md](PARADIGM_REPORT_README.md)。\n\n"
    )
    if "正式结束页已迁到共享壳" in text:
        return
    # insert after first title block
    if text.startswith("#"):
        first_nl = text.find("\n")
        text = text[: first_nl + 1] + "\n" + banner + text[first_nl + 1 :]
    else:
        text = banner + text
    write(path, text)


def main() -> None:
    write(DOCS / "参考资料.md", build_references_md())
    write(DOCS / "PARADIGM_REPORT_README.md", build_report_readme())
    write(DOCS / "PARADIGMS_MASTER_README.md", build_master())
    write(DOCS / "README.md", build_docs_readme())
    write(DOCS / "范式报告参数设计表.md", build_design_table_md())
    write(ROOT / "tool" / "sync_reference_materials.py", build_sync_script())
    patch_paradigm_docs()
    patch_stroop_report_banner()
    # touch root README pointer if short
    root_readme = ROOT / "README.md"
    if root_readme.exists():
        t = root_readme.read_text(encoding="utf-8")
        if "PARADIGMS_MASTER_README" not in t:
            t = t.rstrip() + (
                f"\n\n## 文档\n\n"
                f"- 索引：`docs/README.md`\n"
                f"- 19 范式总手册：`docs/PARADIGMS_MASTER_README.md`\n"
                f"- 综合报告：`docs/PARADIGM_REPORT_README.md`\n"
                f"- 参考资料备份：`docs/参考资料.md`\n"
            )
            write(root_readme, t)
    print("done")


if __name__ == "__main__":
    main()
