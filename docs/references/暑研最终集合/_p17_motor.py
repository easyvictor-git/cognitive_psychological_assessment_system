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

col = 18  # R列

motor = [
    "Motor Control Task",
    "运动精度控制",
    "测量精确运动执行与视觉-运动协调能力，主要激活初级运动皮层（M1）和基底节。作为运动基线任务，用于提取纯运动执行成分，为后续需要按键反应的认知任务提供运动效率参照，并检测运动系统是否对认知测试结果产生干扰。",
    "屏幕上出现一个目标圆圈，请用鼠标（或手指）尽快且准确地点击/触碰圆圈中心。圆圈的大小和距离会变化，记录你的点击精度和速度。",
    # 5 基础固定参数
    (
        "【任务类型】Fitts 定律点击任务（目标大小 x 目标距离的组合）\n"
        "【目标大小组合】4 种：直径 20px / 40px / 60px / 80px\n"
        "【目标距离组合】4 种：100px / 200px / 300px / 400px（屏幕中央到目标中心）\n"
        "【试次总数】64 次（4 大小 x 4 距离 x 4 重复）\n"
        "【目标出现时间】无限制（等待被试点击）\n"
        "【试次间隔 ITI】500 ms（点击后到下一目标出现）\n"
        "【练习阶段】8 次（各大小各 2 次）\n"
        "【反馈】即时点击精度反馈（命中：绿色闪烁；偏离：显示偏移距离）\n"
        "【响应记录】记录点击位置坐标、点击时间（ms）、是否命中\n"
        "依据：Fitts (1954, JEP); Mackenzie (1992, Human Factors)"
    ),
    # 6 主要可调参数 C组
    (
        "① 目标大小范围\n"
        "   C组推荐值：20-80 px（4 级，1080p 屏幕）\n"
        "   依据：Fitts (1954) 原版参数；此范围涵盖精细到粗略运动控制的完整谱\n"
        "\n"
        "② 目标距离范围\n"
        "   C组推荐值：100-400 px（4 级）\n"
        "   依据：Mackenzie (1992) 建议难度指数（ID = log2(2D/W)）覆盖 1-6 bit 范围\n"
        "\n"
        "③ 每个大小-距离组合的重复次数\n"
        "   C组推荐值：每组合 4 次（总 64 次）\n"
        "   依据：4 次重复可获得稳定的 MT（运动时间）均值估计\n"
        "\n"
        "④ 响应设备类型\n"
        "   C组推荐值：鼠标（桌面）或手指触屏（移动端）\n"
        "   依据：两种设备 MT 有差异，需在报告中注明；\n"
        "   触屏通常比鼠标快 20-30 ms"
    ),
    # 7 有效性注意事项
    (
        "1. Fitts 定律线性关系是效度检验标准：MT 与 ID（难度指数）应呈线性关系\n"
        "   （R^2 > 0.90）；若线性不佳，说明被试未充分理解任务或存在运动障碍\n"
        "2. 速度-准确性权衡控制：需向被试明确要求同时注重速度和准确性，\n"
        "   不允许牺牲精度换取速度（点中率需 > 85%）\n"
        "3. 设备分辨率与刷新率标准化：不同设备的像素密度不同，\n"
        "   需将目标大小和距离转换为视角度（°）而非像素进行跨设备比较\n"
        "4. 疲劳效应监控：精细运动控制对手部疲劳敏感，\n"
        "   建议任务总时长不超过 10 分钟\n"
        "5. 与认知任务的施测顺序：运动控制任务应在认知任务前施测，\n"
        "   避免认知疲劳污染运动基线数据\n"
        "6. 年龄相关运动退化：老年人精细运动控制下降，\n"
        "   需使用更大目标以避免任务不可行"
    ),
    # 8 关注结果指标
    (
        "① 运动时间（MT，核心基线指标）\n"
        "   = 从目标出现到点击完成的时间（ms）\n"
        "   按难度指数（ID）分组报告\n"
        "\n"
        "② Fitts 定律拟合参数（a 和 b）\n"
        "   MT = a + b*ID；b 值（斜率）反映运动系统效率\n"
        "\n"
        "③ 空间误差（Spatial Error）\n"
        "   = 点击位置与目标中心的距离（px 或 °）；反映运动精度\n"
        "\n"
        "④ 命中率（Hit Rate）\n"
        "   点击落在目标范围内的比例；应 > 85%\n"
        "\n"
        "⑤ 运动时间变异性（MT 标准差）\n"
        "   反映运动一致性；老年人和帕金森患者 SD 显著升高\n"
        "\n"
        "⑥（工程用途）各个被试的 MT 均值可作为后续认知任务 RT 分析中的\n"
        "   运动成分扣除基准"
    ),
    # 9 参考文献
    (
        "Fitts, P. M. (1954). The information capacity of the human motor\n"
        "system in controlling the amplitude of movement.\n"
        "Journal of Experimental Psychology, 47(6), 381-391.\n"
        "\n"
        "关键内容摘要：\n"
        "• 奠定 Fitts 定律（MT = a + b*ID）的经典论文，是运动控制任务设计的理论基础\n"
        "• 明确难度指数（ID）与运动时间的线性关系作为效度检验标准\n"
        "• 为目标大小和距离的参数空间提供系统性设计框架\n"
        "• 讨论速度-准确性权衡在运动任务中的处理原则\n"
        "• 为提取个体运动效率基线并用于认知研究提供方法论依据"
    ),
]

ws.column_dimensions["R"].width = 64
for i, val in enumerate(motor, 1):
    c = ws.cell(row=i, column=col)
    c.value = val
    c.font = body_font
    c.border = border
    c.alignment = wrap_top if i >= 3 else wrap_center

wb.save(path)
print("Motor Control done -> col R")
