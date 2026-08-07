from pathlib import Path

from openpyxl import Workbook
from openpyxl.styles import Alignment, Border, Font, PatternFill, Side
from openpyxl.utils import get_column_letter

paradigms = [
    "Stroop 色词干扰",
    "Go/No-Go 快速刹车",
    "停止信号 (SST)",
    "Flanker 干扰排除",
    "WCST 规则解码",
    "N-back 工作记忆",
    "SWM 空间寻宝",
    "PAL 记忆翻牌",
    "DMS 图形记忆",
    "RVP 数字哨兵",
    "MOT 多目标追踪",
    "点探测 Dot-Probe",
    "TMT 连线任务",
    "IGT 爱荷华赌博",
    "CGT 剑桥赌博",
    "RT 反应时间",
    "Motor 运动筛查",
    "SOC 计划任务",
    "Raven 瑞文矩阵",
]

row_defs = [
    ("雷达图", "维度1"),
    ("雷达图", "维度2"),
    ("雷达图", "维度3"),
    ("雷达图", "维度4"),
    ("雷达图", "维度5"),
    ("行为学参数表", "行为图表1"),
    ("行为学参数表", "行为图表2"),
    ("脑电相关图", "脑电地形图（叠加时刻/波段/ERP成分）"),
    ("脑电相关图", "ERP Overlay（关注波形/锁时/时间窗/矫正调整）"),
    ("脑电相关图", "时频功率热力条带（频段/锁时/展示规则）"),
]

wb = Workbook()
ws = wb.active
ws.title = "范式报告参数设计"

thin = Border(
    left=Side(style="thin", color="B0B8C4"),
    right=Side(style="thin", color="B0B8C4"),
    top=Side(style="thin", color="B0B8C4"),
    bottom=Side(style="thin", color="B0B8C4"),
)
header_fill = PatternFill("solid", fgColor="1F4E79")
header_font = Font(name="Microsoft YaHei", bold=True, color="FFFFFF", size=10)
section_fills = {
    "雷达图": PatternFill("solid", fgColor="D6EAF8"),
    "行为学参数表": PatternFill("solid", fgColor="D5F5E3"),
    "脑电相关图": PatternFill("solid", fgColor="FCF3CF"),
}
section_font = Font(name="Microsoft YaHei", bold=True, size=10)
item_font = Font(name="Microsoft YaHei", size=9)
cell_font = Font(name="Microsoft YaHei", size=9)
center = Alignment(horizontal="center", vertical="center", wrap_text=True)
left = Alignment(horizontal="left", vertical="center", wrap_text=True)

ws.cell(1, 1, "大类").font = header_font
ws.cell(1, 1).fill = header_fill
ws.cell(1, 1).alignment = center
ws.cell(1, 1).border = thin

ws.cell(1, 2, "设计项").font = header_font
ws.cell(1, 2).fill = header_fill
ws.cell(1, 2).alignment = center
ws.cell(1, 2).border = thin

for i, name in enumerate(paradigms):
    cell = ws.cell(1, 3 + i, name)
    cell.font = header_font
    cell.fill = header_fill
    cell.alignment = center
    cell.border = thin

for r, (section, item) in enumerate(row_defs, start=2):
    c1 = ws.cell(r, 1, section)
    c1.font = section_font
    c1.fill = section_fills[section]
    c1.alignment = center
    c1.border = thin

    c2 = ws.cell(r, 2, item)
    c2.font = item_font
    c2.fill = section_fills[section]
    c2.alignment = left
    c2.border = thin

    for i in range(len(paradigms)):
        cell = ws.cell(r, 3 + i, "")
        cell.font = cell_font
        cell.alignment = center
        cell.border = thin

ws.merge_cells(start_row=2, start_column=1, end_row=6, end_column=1)
ws.merge_cells(start_row=7, start_column=1, end_row=8, end_column=1)
ws.merge_cells(start_row=9, start_column=1, end_row=11, end_column=1)

ws2 = wb.create_sheet("填写说明")
notes = [
    "本表为范式报告参数设计空框架（布局已定型为 Stroop 报告样式）。",
    "已排除：恐惧图片、闭眼静息、睁眼静息、四角眼动。",
    "列 = 范式；行 = 三大块设计项。",
    "1) 雷达图：五个维度名称/定义（后续填写）。",
    "2) 行为学参数表：每个范式两种行为学图表的指标与图型说明。",
    "3) 脑电相关图：",
    "   - 脑电地形图：关注叠加时刻、波段、ERP 成分（布局同 Stroop）。",
    "   - ERP Overlay：每个范式选一个最值得关注的 ERP；注明锁时、时间窗，以及 ERP 矫正是否/如何随该 ERP 调整。",
    "   - 时频功率热力条带：不默认某一固定频段；频段由各范式自填。",
    "后续阶段：参数设计（本表）→ 代码实现 → 调试。",
]
for i, text in enumerate(notes, start=1):
    cell = ws2.cell(i, 1, text)
    cell.font = Font(name="Microsoft YaHei", size=10)
    cell.alignment = left
ws2.column_dimensions["A"].width = 110

ws.column_dimensions["A"].width = 14
ws.column_dimensions["B"].width = 42
for i in range(len(paradigms)):
    ws.column_dimensions[get_column_letter(3 + i)].width = 16

ws.row_dimensions[1].height = 36
for r in range(2, 12):
    ws.row_dimensions[r].height = 28

ws.freeze_panes = "C2"

out = Path("docs") / "范式报告参数设计表.xlsx"
out.parent.mkdir(parents=True, exist_ok=True)
wb.save(out)
print(out.resolve())
print(f"paradigms={len(paradigms)}")
