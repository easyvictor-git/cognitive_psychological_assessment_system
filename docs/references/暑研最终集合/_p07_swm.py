# -*- coding: utf-8 -*-
from openpyxl import load_workbook
from openpyxl.styles import Font, Alignment, Border, Side

path = '范式参数表.xlsx'
wb = load_workbook(path)
ws = wb['Sheet2']

thin = Side(style="thin", color="BFBFBF")
border = Border(left=thin, right=thin, top=thin, bottom=thin)
body_font = Font(size=10)
wrap_top    = Alignment(horizontal="left", vertical="top", wrap_text=True)
wrap_center = Alignment(horizontal="center", vertical="center", wrap_text=True)

col = 8  # H列

swm = [
    "Spatial Working Memory",
    "空间寻宝",
    "测量个体在空间位置上保持和更新信息的能力，反映空间工作记忆容量与组织策略。是 CANTAB 标准测试中评估 dlPFC 空间记忆功能的核心范式。",
    "屏幕上出现若干彩色方块。你的任务是在这些方块中找出隐藏的蓝色代币——每个方块里只隐藏一枚，每找到一枚后继续找下一个。关键规则：已经找到过代币的方块里不会再次出现代币。",
    # 5 基础固定参数
    (
        "【难度级别】逐步递增：2 格、3 格、4 格、6 格、8 格空间（标准 5 级）\n"
        "【每级试次】4 格以下各 6 次；6 格、8 格各 8 次\n"
        "【方块布局】随机分布于屏幕固定区域（避免方块重叠）\n"
        "【代币总数】与当前级别方块数一致（N 格 = N 枚代币）\n"
        "【练习阶段】从最简单的 2 格开始，自动过渡到正式测试\n"
        "【反应方式】触屏点击或鼠标点击方块\n"
        "【无时间限制】标准版无时间压力；可选启用 15 s/次超时警报\n"
        "【反馈机制】找到代币：方块短暂变色；错误重复同方块：给出提示音\n"
        "依据：Owen et al. (1990, Neuropsychologia); CANTAB 标准手册"
    ),
    # 6 主要可调参数 C组
    (
        "① 最大空间级别（方块数上限）\n"
        "   C组推荐值：8 格（完整 5 级：2/3/4/6/8）\n"
        "   依据：Owen et al. (1990) 标准版；8 格是成人容量上限的高负荷测试\n"
        "\n"
        "② 每级重复测试次数（trials per level）\n"
        "   C组推荐值：6 格和 8 格各 8 次，其余各 6 次\n"
        "   依据：CANTAB 标准配置，平衡测试时长与统计可靠性\n"
        "\n"
        "③ 方块间距（视觉分离度）\n"
        "   C组推荐值：方块间距不低于方块宽度的 0.5 倍（避免混淆相邻位置）\n"
        "   依据：Owen et al. (1990) 操作规范\n"
        "\n"
        "④ 是否启用策略评分\n"
        "   C组推荐值：启用（记录被试搜索顺序，计算策略得分）\n"
        "   依据：搜索策略（系统性 vs 随机）是独立于准确率的额外认知指标"
    ),
    # 7 有效性注意事项
    (
        "1. 核心规则讲解必须充分：被试必须理解已找到代币的方块不会再有代币；\n"
        "   不理解此规则将导致大量返回错误（Between Errors），污染指标\n"
        "2. 区分两类错误：返回错误（Between Errors，同一试次内重复搜索已开过的方块）\n"
        "   vs 试次间错误（Within Errors，对同一个方块位置重复开始新的搜索）\n"
        "3. 策略指标的价值：高容量成人倾向系统性搜索（从固定起点顺序访问），\n"
        "   策略得分与额叶功能直接相关，是纯记忆指标之外的补充\n"
        "4. 触屏 vs 鼠标的影响：触屏反应更自然，鼠标可能增加运动负担，\n"
        "   需在报告中注明反应方式\n"
        "5. 不同空间级别的测试时间差异较大：8 格试次耗时显著长于 2 格，\n"
        "   完整测试约 15-20 分钟，注意疲劳效应\n"
        "6. 儿童和老年人可在 4-6 格处停止：若某级别错误率超过 80% 则终止测试"
    ),
    # 8 关注结果指标
    (
        "① 总错误数（Total Errors，核心指标）\n"
        "   包含所有级别的返回错误之和\n"
        "\n"
        "② 返回错误（Between Errors）\n"
        "   在同一试次中重访已找到代币的方块的次数；最能反映工作记忆失败\n"
        "\n"
        "③ 策略得分（Strategy Score）\n"
        "   0-8 分；越低表示越系统化（从固定起点按序搜索）；\n"
        "   额叶损伤患者策略得分显著升高\n"
        "\n"
        "④ 各难度级别的错误数分布\n"
        "   可绘制容量-错误曲线，定位个体记忆容量上限\n"
        "\n"
        "⑤ 搜索时间（各级别平均完成时间）\n"
        "   反映信息提取与决策速度"
    ),
    # 9 参考文献
    (
        "Owen, A. M., Downes, J. J., Sahakian, B. J., Polkey, C. E., &\n"
        "Robbins, T. W. (1990). Planning and spatial working memory\n"
        "following frontal lobe lesions in man.\n"
        "Neuropsychologia, 28(10), 1021-1034.\n"
        "\n"
        "关键内容摘要：\n"
        "• 首次建立空间工作记忆范式并验证其对额叶功能的敏感性\n"
        "• 明确区分两类错误（返回错误 vs 试次间错误）的神经认知含义\n"
        "• 引入策略评分，证明额叶损伤患者策略效率显著下降\n"
        "• 建立从 2 格到 8 格的逐级递增测试方案\n"
        "• 为 CANTAB 标准化实现提供理论基础"
    ),
]

ws.column_dimensions["H"].width = 64
for i, val in enumerate(swm, 1):
    c = ws.cell(row=i, column=col)
    c.value = val
    c.font = body_font
    c.border = border
    c.alignment = wrap_top if i >= 3 else wrap_center

wb.save(path)
print("SWM done -> col H")
