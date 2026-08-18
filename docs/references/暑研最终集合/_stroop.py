# -*- coding: utf-8 -*-
from openpyxl import load_workbook
from openpyxl.styles import Font, PatternFill, Alignment, Border, Side

path = '范式参数表.xlsx'
wb = load_workbook(path)
ws = wb['Sheet2']

for rng in list(ws.merged_cells.ranges):
    ws.unmerge_cells(str(rng))

thin = Side(style="thin", color="BFBFBF")
border = Border(left=thin, right=thin, top=thin, bottom=thin)
label_fill = PatternFill("solid", fgColor="D9EAF7")
label_font = Font(bold=True, color="1F4E78", size=10)
body_font  = Font(size=10)
wrap_center = Alignment(horizontal="center", vertical="center", wrap_text=True)
wrap_top    = Alignment(horizontal="left",   vertical="top",    wrap_text=True)

labels = [
    "测评名称",
    "显示名称",
    "游戏说明",
    "规则说明",
    "基础固定参数",
    "主要可调参数\n(C组推荐值\n青年18-35岁)",
    "范式有效性\n注意事项",
    "关注结果指标",
    "主要参考文献",
]
row_heights = [22, 22, 60, 80, 210, 190, 210, 200, 160]

for i, (label, h) in enumerate(zip(labels, row_heights), 1):
    c = ws.cell(row=i, column=1)
    c.value = label
    c.fill = label_fill
    c.font = label_font
    c.alignment = wrap_center
    c.border = border
    ws.row_dimensions[i].height = h

ws.column_dimensions["A"].width = 16

stroop = [
    "Stroop",
    "颜色密码",
    "测量个体在冲突情境下的选择性注意与抑制控制能力，常用于评估执行功能。",
    "屏幕上显示一个颜色词（如红色），但用另一种颜色书写（如绿色字体）。被试需尽快按键报告字体颜色，而非词语本身。",
    (
        "【试次总数】72 试次（一致 36 次 / 不一致 36 次）\n"
        "【练习阶段】正式前完成 16 次练习试次，通过后方可进入正式测试\n"
        "【颜色词集合】4 种（红、蓝、绿、黄）\n"
        "【字体大小】48-60 pt，屏幕中央呈现\n"
        "【背景颜色】中性灰 (#808080) 或纯白\n"
        "【反应方式】键盘按键，4 颜色对应 4 个固定按键\n"
        "【刺激呈现间隔 ISI】500 ms 空屏\n"
        "【超时处理】超过最大响应窗口记为遗漏 (Miss)\n"
        "【试次随机化】每 block 内完全随机，避免连续不一致超过 3 次\n"
        "依据：MacLeod (1991); Scarpina & Tagini (2017)"
    ),
    (
        "① 题目持续时间（最大响应窗口）\n"
        "   C组推荐值：1500 ms\n"
        "   依据：Scarpina & Tagini (2017) 成人标准化推荐\n"
        "\n"
        "② 干扰维度（颜色种类数）\n"
        "   C组推荐值：4 种颜色\n"
        "   依据：标准 4 色在成人中区分度最佳 (MacLeod, 1991)\n"
        "\n"
        "③ 字色不一致概率（incongruent ratio）\n"
        "   C组推荐值：50%（36/72 试次为不一致）\n"
        "   依据：Golden (1978)；50% 为经典标准，确保干扰效应稳定"
    ),
    (
        "1. 练习阶段不可省略：正式前至少 16 次练习，确认被试理解报告字体颜色而非词义\n"
        "2. 颜色屏幕校准：显示器需校色，确保颜色物理可分辨；色觉异常被试需筛查排除\n"
        "3. 比例一致性效应（Proportion Congruence Effect）：不一致比例若超过 75%，"
        "被试会切换默认策略，削弱效度；建议固定在 50%\n"
        "4. 反应时异常值剔除：< 200 ms（抢答）或 > 2000 ms（走神）须在分析前剔除或单独标记\n"
        "5. 按键-颜色映射全程固定：同一被试整个测试使用同一套按键方案，避免学习效应污染\n"
        "6. 不一致试次硬性要求：颜色词的词义与其字体颜色绝对不得相同"
    ),
    (
        "① Stroop 干扰效应（核心指标）\n"
        "   = RT(不一致) - RT(一致)，单位 ms\n"
        "   正值越大表示抑制控制越弱\n"
        "\n"
        "② 准确率干扰效应\n"
        "   = Accuracy(一致) - Accuracy(不一致)\n"
        "\n"
        "③ 各条件平均反应时（RT_congruent、RT_incongruent）\n"
        "\n"
        "④ 错误率（Error Rate）：重点关注不一致条件\n"
        "\n"
        "⑤ 遗漏率（Miss Rate）：超时未反应比例，反映注意维持水平\n"
        "\n"
        "⑥（可选）个体试次 RT 分布：可拟合 Ex-Gaussian 分布，分离速度与控制成分"
    ),
    (
        "MacLeod, C. M. (1991). Half a century of research on the Stroop\n"
        "effect: An integrative review.\n"
        "Psychological Bulletin, 109(2), 163-203.\n"
        "\n"
        "关键内容摘要：\n"
        "• 综述 400+ 篇文献，系统梳理范式有效性操作规范\n"
        "• 明确试次随机化、不一致比例控制、练习阶段的必要性\n"
        "• 核心指标应为干扰量 (interference score) 而非单独 RT 绝对值\n"
        "• 年龄与工作记忆容量对效应量影响显著，需在报告中控制"
    ),
]

ws.column_dimensions["B"].width = 64
for i, val in enumerate(stroop, 1):
    c = ws.cell(row=i, column=2)
    c.value = val
    c.font = body_font
    c.border = border
    c.alignment = wrap_top if i >= 3 else wrap_center

for col in range(3, 17):
    for row in range(1, 10):
        ws.cell(row=row, column=col).value = None

wb.save(path)
print("done")
