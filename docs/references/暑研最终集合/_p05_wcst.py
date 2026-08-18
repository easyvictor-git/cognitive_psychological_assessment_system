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

col = 6  # F列

wcst = [
    "Wisconsin Card Sorting Test (WCST)",
    "规则解码",
    "测量个体根据反馈动态更新分类规则的能力，是评估认知灵活性、规则转换与执行控制的金标准工具。",
    "屏幕上出现一张卡片，你需要将它匹配到四张参考卡中的一张。系统会告诉你每次对或错，但不告诉你规则是什么——你需要自己从反馈中摸索规则，规则会在你连续答对几次后悄悄改变。",
    # 5 基础固定参数
    (
        "【卡片总数】128 张（标准版；简化版为 64 张）\n"
        "【参考卡】4 张固定（1 个红三角、2 个绿五角星、3 个黄十字、4 个蓝圆形）\n"
        "【分类维度】颜色、形状、数量（3 个维度循环切换）\n"
        "【规则切换标准】连续答对 10 次后切换到下一个维度\n"
        "【最大完成类别数】6 个类别（即完成所有 3 个维度各 2 轮）\n"
        "【练习阶段】正式前 12 张练习卡，实验者讲解规则反馈机制\n"
        "【反馈】每次反应后立即给出正确/错误提示（1000 ms）\n"
        "【无时间限制】WCST 标准版无反应时间限制；可选加 30 s 超时提醒\n"
        "【刺激间隔 ITI】500 ms 空屏\n"
        "依据：Heaton et al. (1993) WCST 标准化手册; Grant & Berg (1948)"
    ),
    # 6 主要可调参数 C组
    (
        "① 卡片总数（完整版 vs 简化版）\n"
        "   C组推荐值：128 张（完整版）\n"
        "   依据：Heaton et al. (1993) 标准版；128 张提供充分的规则转换采样\n"
        "\n"
        "② 规则切换标准（连续答对次数）\n"
        "   C组推荐值：连续答对 10 次切换\n"
        "   依据：原版 Grant & Berg (1948) 及 Heaton et al. (1993) 标准\n"
        "\n"
        "③ 反馈呈现时间\n"
        "   C组推荐值：1000 ms\n"
        "   依据：足以让被试利用反馈更新规则假设，不显拖沓\n"
        "\n"
        "④ 最大尝试次数上限\n"
        "   C组推荐值：128 次（即完整版卡片用尽）\n"
        "   若采用 64 张简化版，可将完成类别数目标降至 4 个"
    ),
    # 7 有效性注意事项
    (
        "1. 练习讲解不可省略：被试必须理解只有反馈能指导规则，不存在外显提示；\n"
        "   若被试不理解此机制，整个测试的持续错误分数（perseverative errors）将失去意义\n"
        "2. 持续错误（Perseverative Errors）是核心指标而非总错误：区分持续错误\n"
        "   （仍按旧规则匹配）与非持续错误（随机错误），前者才能反映认知灵活性\n"
        "3. 环境控制：测试需安静、无干扰；WCST 对焦虑与压力高度敏感\n"
        "4. 不提示规则切换：若被试问到是否换了规则，标准回答是继续按照反馈判断\n"
        "5. 适用人群限制：需要基本颜色、形状、数量识别能力；6 岁以下儿童慎用\n"
        "6. 计算机版与纸版的差异：计算机版自动记分，但被试熟悉度影响交互效率，\n"
        "   首次使用需充分练习"
    ),
    # 8 关注结果指标
    (
        "① 持续错误数（Perseverative Errors，核心指标）\n"
        "   仍按已改变的旧规则匹配的次数；反映规则转换失败\n"
        "\n"
        "② 完成类别数（Categories Completed）\n"
        "   成功完成的分类维度数（0-6）；反映整体执行功能水平\n"
        "\n"
        "③ 首次类别完成所需试次数（Trials to First Category）\n"
        "   反映规则学习速度\n"
        "\n"
        "④ 非持续错误数（Non-Perseverative Errors）\n"
        "   随机错误，与注意力和工作记忆相关\n"
        "\n"
        "⑤ 概念化水平反应百分比（Conceptual Level Responses %）\n"
        "   连续 3 次及以上正确的试次比例，反映稳定规则掌握\n"
        "\n"
        "⑥（可选）各维度转换后首次错误率，分析哪个维度转换最困难"
    ),
    # 9 参考文献
    (
        "Heaton, R. K., Chelune, G. J., Talley, J. L., Kay, G. G., &\n"
        "Curtiss, G. (1993). Wisconsin Card Sorting Test manual: Revised\n"
        "and expanded. Psychological Assessment Resources.\n"
        "\n"
        "关键内容摘要：\n"
        "• WCST 标准化手册，提供完整的施测、计分和解释规范\n"
        "• 明确区分持续错误与非持续错误的计分方法及临床意义\n"
        "• 提供 6.5-89 岁的年龄校正常模，可用于各年龄组结果解释\n"
        "• 讨论练习讲解充分性对测试效度的影响\n"
        "• 指出焦虑、抑郁等情绪因素对 WCST 表现的干扰效应"
    ),
]

ws.column_dimensions["F"].width = 64
for i, val in enumerate(wcst, 1):
    c = ws.cell(row=i, column=col)
    c.value = val
    c.font = body_font
    c.border = border
    c.alignment = wrap_top if i >= 3 else wrap_center

wb.save(path)
print("WCST done -> col F")
