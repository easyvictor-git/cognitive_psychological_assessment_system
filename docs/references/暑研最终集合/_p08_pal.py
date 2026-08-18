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

col = 9  # I列

pal = [
    "Paired Associates Learning (PAL)",
    "记忆翻牌",
    "测量视觉-空间联结记忆的编码与提取能力，是海马体依赖型情景记忆的经典范式。对早期阿尔茨海默症诊断高度敏感，也广泛用于正常老化研究。",
    "屏幕上显示若干翻扣的图案框，系统依次翻开每个框，里面藏有不同的图形（或空）。记住图形和它所在的位置，之后系统会单独展示一个图形，你需要点击它原来所在的框。",
    # 5 基础固定参数
    (
        "【难度级别】逐步递增：1 对 / 2 对 / 3 对 / 6 对 / 8 对（标准 5 级）\n"
        "【图形类型】抽象几何图形（CANTAB 标准 6 种：扇形/十字/菱形等）\n"
        "【框数量】与当前级别图形对数一致\n"
        "【学习阶段】每级按序依次翻开所有框（每个翻开时间 3 s）\n"
        "【测试阶段】图形出现在屏幕中央，被试点击其对应位置框\n"
        "【错误处理】错误后重新展示正确位置（corrective feedback），\n"
        "   同一配对最多提示 3 次\n"
        "【最大尝试次数】每个配对对最多答 5 次（5 次全错则结束该级别）\n"
        "【练习阶段】1 对练习，确认被试理解任务\n"
        "依据：Owen et al. (1995, Neuropsychologia); CANTAB 标准手册"
    ),
    # 6 主要可调参数 C组
    (
        "① 最大配对对数（难度上限）\n"
        "   C组推荐值：8 对（完整 5 级）\n"
        "   依据：CANTAB 标准版；8 对是成人情景记忆容量的高负荷测试\n"
        "\n"
        "② 学习阶段每框呈现时间\n"
        "   C组推荐值：3000 ms/框\n"
        "   依据：Owen et al. (1995) 原版参数；足以完成视觉-空间编码\n"
        "\n"
        "③ 测试阶段响应时间限制\n"
        "   C组推荐值：无时间限制（自定步调）\n"
        "   依据：PAL 测量记忆提取而非速度，时间压力会引入额外的焦虑干扰\n"
        "\n"
        "④ 错误后重学次数上限\n"
        "   C组推荐值：每配对最多 5 次尝试（5 错则终止该级并记录错误数）\n"
        "   依据：CANTAB 标准配置"
    ),
    # 7 有效性注意事项
    (
        "1. 任务说明需强调空间位置而非图形识别：被试容易误解为只需辨认图形，\n"
        "   正确理解是图形与位置的绑定，否则位置点击将出现大量随机误差\n"
        "2. 校正反馈（corrective feedback）是效度保障：若被试无从知晓正确位置，\n"
        "   则错误数将无法区分记忆失败与随机猜测\n"
        "3. 注意与纯空间记忆的区分：PAL 测量的是图形-位置联结（联结记忆），\n"
        "   不同于空间工作记忆（SWM）的纯位置保持\n"
        "4. 触屏点击精度影响：框间距须足够大以避免误触（建议相邻框中心距 > 100 px）\n"
        "5. 图形数量对难度的非线性影响：从 6 对跳至 8 对难度急剧上升，\n"
        "   正常老年组通常在 6 对处出现明显下降\n"
        "6. 结果解释需结合年龄常模：PAL 错误数在老年组与早期 MCI/AD 的重叠度高，\n"
        "   需对照 CANTAB 年龄校正常模才能避免误判"
    ),
    # 8 关注结果指标
    (
        "① 总调整错误数（Total Adjusted Errors，核心指标）\n"
        "   各级别错误数按级别权重调整求和；AD 诊断最敏感指标\n"
        "\n"
        "② 首次尝试记忆得分（First Attempt Memory Score）\n"
        "   第一次尝试即正确的配对比例；反映纯编码-提取效率\n"
        "\n"
        "③ 完成阶段数（Stages Completed）\n"
        "   成功通过的难度级别数（0-5）\n"
        "\n"
        "④ 各级别错误数分布\n"
        "   定位个体配对联结记忆的容量断点\n"
        "\n"
        "⑤ 尝试次数（Total Trials）\n"
        "   完成所有测试所需的总尝试次数，反映学习效率"
    ),
    # 9 参考文献
    (
        "Owen, A. M., Morris, R. G., Sahakian, B. J., Polkey, C. E., &\n"
        "Robbins, T. W. (1996). Double dissociations of memory and executive\n"
        "functions in working memory tasks following frontal lobe excisions,\n"
        "temporal lobe excisions, or amygdalo-hippocampectomy in man.\n"
        "Brain, 119(5), 1597-1615.\n"
        "\n"
        "关键内容摘要：\n"
        "• 通过病灶研究证明 PAL 对海马体依赖型联结记忆的特异性\n"
        "• 建立 PAL 与空间工作记忆的双重分离，明确各自神经基础\n"
        "• 讨论图形-位置联结编码的操作规范及校正反馈的必要性\n"
        "• 为 CANTAB PAL 的临床应用（尤其 AD 早期诊断）提供理论依据\n"
        "• 提供各级别错误数的正常范围参考值"
    ),
]

ws.column_dimensions["I"].width = 64
for i, val in enumerate(pal, 1):
    c = ws.cell(row=i, column=col)
    c.value = val
    c.font = body_font
    c.border = border
    c.alignment = wrap_top if i >= 3 else wrap_center

wb.save(path)
print("PAL done -> col I")
