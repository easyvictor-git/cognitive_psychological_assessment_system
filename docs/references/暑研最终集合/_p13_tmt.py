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

col = 14  # N列

tmt = [
    "Trail Making Test (TMT)",
    "连线任务",
    "测量视觉搜索速度（TMT-A）和认知灵活性/注意转换能力（TMT-B）。TMT-B 要求被试在数字和字母序列之间交替切换，是评估额叶执行控制与加工速度的经典纸笔/数字化测试。",
    "屏幕上散布着带数字或字母的圆圈。TMT-A：请按顺序连接数字 1-2-3...25。TMT-B：请按数字和字母交替顺序连接：1-A-2-B-3-C...。尽量又快又准，连错了会有提示，请立即纠正后继续。",
    # 5 基础固定参数
    (
        "【TMT-A 元素数】25 个数字圆圈（1-25），随机散布于屏幕\n"
        "【TMT-B 元素数】25 个元素（13 个数字 1-13 + 12 个字母 A-L），随机散布\n"
        "【圆圈大小】直径约 1.5-2 视角度，内含文字清晰可辨\n"
        "【元素间距】所有圆圈圆心间距不小于 1 个圆圈直径（防止重叠）\n"
        "【错误处理】点击错误元素后立即显示红色提示，不前进，被试需纠正\n"
        "【计时方式】从第一次点击开始计时，直到最后一个元素完成\n"
        "【施测顺序】必须先完成 TMT-A 再进行 TMT-B\n"
        "【练习阶段】TMT-A 练习 8 个元素；TMT-B 练习 8 个元素（各自独立练习）\n"
        "【无时间限制】标准版无截止时间；可设置 3 分钟最大时间预警\n"
        "依据：Reitan (1958); Tombaugh (2004, Archives of Clinical Neuropsychology)"
    ),
    # 6 主要可调参数 C组
    (
        "① TMT-B 字母集范围\n"
        "   C组推荐值：A-L（12 个字母，配合 13 个数字 1-13）\n"
        "   依据：Reitan (1958) / Tombaugh (2004) 标准版；总元素 25 个是最广泛使用配置\n"
        "\n"
        "② 元素随机分布范围（屏幕使用面积）\n"
        "   C组推荐值：占屏幕 80% 面积均匀随机（避免所有元素集中角落）\n"
        "   依据：分布过于集中会降低视觉搜索难度，分布过于稀疏增加眼动负担\n"
        "\n"
        "③ 错误反馈方式\n"
        "   C组推荐值：即时红色提示 + 轻微震动（触屏）或提示音，不扣时\n"
        "   依据：Tombaugh (2004) 建议错误需纠正但计时不中断\n"
        "\n"
        "④ 最大允许时间\n"
        "   C组推荐值：TMT-A 不限时（通常 30-90 s 完成）；\n"
        "   TMT-B 不限时（通常 60-180 s 完成）\n"
        "   依据：设置截止时间会改变任务性质，影响与纸版的可比性"
    ),
    # 7 有效性注意事项
    (
        "1. TMT-A 必须先于 TMT-B 施测：TMT-A 是 TMT-B 的前提基础；\n"
        "   若被试未完成 TMT-A 即进入 TMT-B，序列学习和规则理解不充分\n"
        "2. 核心指标是 TMT-B/A 比值而非绝对时间：TMT-B 耗时受加工速度（A）影响，\n"
        "   B/A 比值才能纯化为认知灵活性成分\n"
        "3. 错误计数的规范性：需记录每次错误及错误的具体元素，\n"
        "   区分序列错误（跳跃）与重复错误（重访）\n"
        "4. 电子版与纸版的可比性：电子版用鼠标拖拉 vs 纸版用铅笔，\n"
        "   运动成分不同；电子版完成时间通常比纸版略短；需报告施测形式\n"
        "5. 文化与教育水平的影响：TMT-B 需要字母知识；\n"
        "   低教育程度或非字母文化背景被试需使用替代版本（如数字-颜色版）\n"
        "6. 练习效果：TMT 对反复测试敏感，重测间隔建议不低于 4 周"
    ),
    # 8 关注结果指标
    (
        "① TMT-A 完成时间（核心：加工速度基线）\n"
        "   正常成人参考值：约 20-50 秒 (Tombaugh, 2004)\n"
        "\n"
        "② TMT-B 完成时间（核心：执行控制综合指标）\n"
        "   正常成人参考值：约 45-120 秒\n"
        "\n"
        "③ TMT-B/A 比值（核心：纯化认知灵活性）\n"
        "   排除加工速度差异后的灵活性指标；正常成人约 1.5-2.5\n"
        "\n"
        "④ TMT-B 减 TMT-A 差值（B-A）\n"
        "   与比值类似，但对异常值更敏感\n"
        "\n"
        "⑤ 错误总数（A 和 B 分别记录）\n"
        "\n"
        "⑥ 各段完成时间（将 TMT 分前/后半段）\n"
        "   检测是否有疲劳性减速"
    ),
    # 9 参考文献
    (
        "Tombaugh, T. N. (2004). Trail Making Test A and B: Normative\n"
        "data stratified by age and education.\n"
        "Archives of Clinical Neuropsychology, 19(2), 203-214.\n"
        "\n"
        "关键内容摘要：\n"
        "• 提供 18-89 岁按年龄和教育程度分层的完整常模数据\n"
        "• 明确 B/A 比值而非 B 绝对时间作为认知灵活性核心指标的依据\n"
        "• 讨论教育程度、性别、年龄对 TMT-A/B 成绩的影响及校正方法\n"
        "• 提供错误计分规范及异常值判定标准\n"
        "• 为电子化施测提供与纸版对照的参考数据"
    ),
]

ws.column_dimensions["N"].width = 64
for i, val in enumerate(tmt, 1):
    c = ws.cell(row=i, column=col)
    c.value = val
    c.font = body_font
    c.border = border
    c.alignment = wrap_top if i >= 3 else wrap_center

wb.save(path)
print("TMT done -> col N")
