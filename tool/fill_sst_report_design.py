from pathlib import Path

from openpyxl import load_workbook
from openpyxl.comments import Comment
from openpyxl.styles import Alignment, Border, Font, PatternFill, Side


path = Path("docs") / "范式报告参数设计表.xlsx"
wb = load_workbook(path)
ws = wb["范式报告参数设计"]

sst_column = None
for column in range(3, ws.max_column + 1):
    if ws.cell(1, column).value == "停止信号 (SST)":
        sst_column = column
        break

if sst_column is None:
    raise RuntimeError("未找到“停止信号 (SST)”列")

values = {
    2: (
        "前端名称：抑制速度\n"
        "指标名称：停止抑制速度（SSRT）\n"
        "核心参数：SSRT（ms）\n"
        "方向：越短越好；采用反向标准化。\n"
        "说明：优先使用 integration method，并替换 Go omission。"
    ),
    3: (
        "前端名称：准确性\n"
        "指标名称：Go 反应准确性\n"
        "核心参数：Go Accuracy、Go omission、错向率\n"
        "方向：正确率越高越好；遗漏/错向越低越好。"
    ),
    4: (
        "前端名称：反应速度\n"
        "指标名称：Go 反应速度\n"
        "核心参数：Go RT 中位数/均值（ms）\n"
        "方向：在正确率合格前提下越短越好。\n"
        "说明：避免把主动放慢误判为抑制能力强。"
    ),
    5: (
        "前端名称：稳定性\n"
        "指标名称：反应稳定性\n"
        "核心参数：Go RT SD/CV、Block 漂移\n"
        "方向：离散度与跨 Block 漂移越低越好。\n"
        "当前字段：goRtSd、isDriftWarning。"
    ),
    6: (
        "前端名称：抑制平衡\n"
        "指标名称：阶梯收敛质量\n"
        "核心参数：Stop 成功率距 50% 的偏差、SSD 边界命中/轨迹稳定性\n"
        "方向：成功率越接近 50% 且阶梯不过度触边越好。\n"
        "注意：这是数据效度维度，不等同于“成功率越高能力越强”。"
    ),
    7: (
        "SSD 阶梯轨迹与停止结果\n"
        "图型：折线 + 成功/失败散点\n"
        "X：Stop 试次序号；Y：SSD（ms）\n"
        "编码：成功抑制/失败抑制；标出 50–700 ms 边界、最终 SSD、总体 Stop 成功率。\n"
        "用途：检查 tracking 是否稳定收敛及是否频繁触边。"
    ),
    8: (
        "Go RT 分布与 SSRT Integration\n"
        "图型：Go RT 直方图或累积分布（CDF）+ SSRT 标记\n"
        "标记：p(respond|signal) 对应的第 n 个 Go RT、mean SSD、SSRT = nth RT − mean SSD。\n"
        "补充：按 Block 对照 RT 漂移；Go omission 用最大 RT 替换。\n"
        "实现提醒：当前代码为 meanGoRt − meanSuccessfulSSD，正式实现前应调整。"
    ),
    9: (
        "Stop 信号锁时的前额地形图（仅 5 导）\n"
        "条件：成功停止 vs 失败停止；可显示 Success−Failure 差异。\n"
        "窗口1：N2，180–280 ms；窗口2：P3，300–500 ms（相对 triggerTime）。\n"
        "通道：Fp1/F3/Fz/F4/Fp2；重点 Fz/F4。\n"
        "限制：5 导只能描述前额分布，不能外推全头经典 FCz/Cz 地形。"
    ),
    10: (
        "首选 ERP：Stop-P3（成功停止 vs 失败停止）\n"
        "锁时：真实停止信号 onset（triggerTime）；通道：Fz，辅看 F4。\n"
        "Epoch：−200～+800 ms；基线：−200～0 ms；关注 P3 300–500 ms（峰值/起始潜伏期/幅值）。\n"
        "算法调整：把 Stroop 的负向 N450 演示模板改为约 350 ms 的正向 P3模板"
        "（σ约60–90 ms），成功停止幅值较大；可保留约220 ms负向N2作辅助。\n"
        "正式实测处理不得注入模板；模板仅限 Mock/演示增强。"
    ),
    11: (
        "首选频段：右前额/额中 Beta，13–20 Hz（可扩展 13–30 Hz）\n"
        "锁时：triggerTime；时间轴：−200～+800 ms；重点：停止信号后约 100–350 ms、个体 SSRT 前窗口。\n"
        "条带：每行一个 Stop 试次，成功与失败分组，并可按 SSD 排序；显示瞬时功率/β-burst 包络。\n"
        "通道：F4、Fz；成功停止预计出现更早/更强的 Beta burst。\n"
        "备选：若前额 Beta 信噪不足，再评估 4–8 Hz 额中 Theta；注意肌电伪迹。"
    ),
}

source_comments = {
    2: (
        "依据：Verbruggen et al. (2019), eLife, A consensus guide to the "
        "stop-signal task；推荐 integration method 并替换 Go omissions。"
    ),
    6: (
        "Stop 成功率在 adaptive staircase 下目标约为 50%；该值主要用于检查 "
        "horse-race 模型与阶梯效度，不应按越高越好评分。"
    ),
    9: (
        "SST 文献常见 stop-signal-locked N2/P3。P3 对抑制的特异性存在争议，"
        "因此报告应描述为停止相关/表现监测成分，避免直接诊断。"
    ),
    10: (
        "P3 通常位于约 300–500 ms，成功/失败停止可形成条件对照；"
        "其与 SSRT 的关系并非抑制专属指标，应保留解释边界。"
    ),
    11: (
        "Wessel et al.：成功停止相关右前额/额中 β burst 常在停止信号后、SSRT结束前增强；"
        "5导设备优先使用 F4/Fz 作探索性描述。"
    ),
}

thin = Border(
    left=Side(style="thin", color="B0B8C4"),
    right=Side(style="thin", color="B0B8C4"),
    top=Side(style="thin", color="B0B8C4"),
    bottom=Side(style="thin", color="B0B8C4"),
)
fill = PatternFill("solid", fgColor="E8F1FB")
warning_fill = PatternFill("solid", fgColor="FFF2CC")
font = Font(name="Microsoft YaHei", size=9)
alignment = Alignment(horizontal="left", vertical="top", wrap_text=True)

for row, value in values.items():
    cell = ws.cell(row, sst_column)
    cell.value = value
    cell.font = font
    cell.alignment = alignment
    cell.border = thin
    cell.fill = warning_fill if row == 8 else fill
    if row in source_comments:
        cell.comment = Comment(source_comments[row], "Cursor")

for index, row in enumerate(range(2, 7), start=1):
    ws.cell(row, 2).value = f"维度{index}（前端名称 / 指标名称）"

row_heights = {
    2: 92,
    3: 78,
    4: 86,
    5: 82,
    6: 104,
    7: 105,
    8: 120,
    9: 115,
    10: 150,
    11: 145,
}
for row, height in row_heights.items():
    ws.row_dimensions[row].height = max(ws.row_dimensions[row].height or 0, height)

column_letter = ws.cell(1, sst_column).column_letter
ws.column_dimensions[column_letter].width = 39

# Add a concise review note to the instructions sheet without changing other paradigms.
notes = wb["填写说明"]
for row in range(1, notes.max_row + 1):
    value = notes.cell(row, 1).value
    if isinstance(value, str) and value.startswith("1) 雷达图："):
        notes.cell(
            row,
            1,
            "1) 雷达图：五个维度均需同时填写“前端名称”（面向用户）和"
            "“指标名称”（实际专业含义/参数定义）。",
        )

next_row = next(
    (
        row
        for row in range(1, notes.max_row + 1)
        if notes.cell(row, 1).value == "SST 初稿审核提示"
    ),
    notes.max_row + 2,
)
notes.cell(next_row, 1, "SST 初稿审核提示")
notes.cell(next_row, 1).font = Font(
    name="Microsoft YaHei", size=11, bold=True, color="1F4E79"
)
notes.cell(
    next_row + 1,
    1,
    "黄色单元格表示当前代码与推荐参数存在实现差异："
    "现有 ssrtEstimated 使用 meanGoRt − meanSuccessfulSSD；"
    "设计建议改为 integration method（含 Go omission replacement）。",
)
notes.cell(next_row + 1, 1).font = Font(name="Microsoft YaHei", size=10)
notes.cell(next_row + 1, 1).alignment = Alignment(wrap_text=True, vertical="top")

saved_path = path
try:
    wb.save(path)
except PermissionError:
    saved_path = path.with_name("范式报告参数设计表_SST更新版.xlsx")
    wb.save(saved_path)
print(saved_path.resolve())
print(f"SST column={column_letter}, filled={len(values)} cells")
