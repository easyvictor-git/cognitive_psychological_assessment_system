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

col = 15  # O列

igt = [
    "Iowa Gambling Task (IGT)",
    "冒险决策",
    "测量在奖惩不确定情境下的决策能力，模拟真实生活中的风险选择。核心考察被试能否通过经验学习从高风险/高回报的不利策略转向低风险/低但稳定回报的有利策略，是评估 vmPFC/OFC 热执行功能的金标准。",
    "屏幕上有四副牌（A、B、C、D）。每次选一张牌，可以获得奖励，但有时也会遭受惩罚。你的目标是在整个游戏中赚尽可能多的钱。四副牌的规律不同，需要你自己摸索。",
    # 5 基础固定参数
    (
        "【总试次】100 次（标准版：A/B 各 40 次上限，C/D 各 40 次上限）\n"
        "【奖惩结构】\n"
        "   牌堆 A（不利）：每次 +100，每 10 次中有 5 次罚款 -150~-350，净期望值 -250\n"
        "   牌堆 B（不利）：每次 +100，每 10 次中偶发 1 次大额罚款 -1250，净期望值 -250\n"
        "   牌堆 C（有利）：每次 +50，每 10 次中有 5 次小额罚款 -25~-75，净期望值 +250\n"
        "   牌堆 D（有利）：每次 +50，每 10 次中偶发 1 次罚款 -250，净期望值 +250\n"
        "【初始资本】2000 元（虚拟货币）\n"
        "【反应方式】点击四个牌堆之一（鼠标/触屏）\n"
        "【反馈】每次选牌后立即显示本次奖惩金额和当前总额\n"
        "【无时间限制】标准版无反应截止；可选设置 10 s 提醒\n"
        "【练习阶段】无（不提供任何提示，直接开始摸索）\n"
        "依据：Bechara et al. (1994, Cognition); Bechara et al. (1997, Science)"
    ),
    # 6 主要可调参数 C组
    (
        "① 总试次数\n"
        "   C组推荐值：100 次（标准版）\n"
        "   依据：Bechara et al. (1994) 原版；100 次可观测到从不利向有利牌堆的转换\n"
        "   （通常在第 40-60 次后显现学习效应）\n"
        "\n"
        "② 初始资本\n"
        "   C组推荐值：2000 单位虚拟货币\n"
        "   依据：Bechara et al. (1994) 原版；足够支撑约 20 次连续不利选择而不破产\n"
        "\n"
        "③ 奖惩比例（保持原版结构）\n"
        "   C组推荐值：维持原版 A/B/C/D 奖惩比例，不建议修改\n"
        "   依据：任何比例修改都会影响任务的生态效度和与标准常模的可比性\n"
        "\n"
        "④ 反应时间限制\n"
        "   C组推荐值：无限制（自定步调）\n"
        "   依据：决策任务强制时间限制会切换为速度优先策略，\n"
        "   破坏 somatic marker 积累过程"
    ),
    # 7 有效性注意事项
    (
        "1. 不得向被试透露牌堆结构：IGT 测量内隐学习，若被试事先知道规律，\n"
        "   任务将测量外显推理而非情绪引导的直觉决策\n"
        "2. 分块分析是解读关键：将 100 次分为 5 个 block（各 20 次），\n"
        "   观察有利牌堆（C+D）选择比例随 block 的变化曲线；\n"
        "   不能只看总分，因为初期不利选择是正常学习过程\n"
        "3. 破产处理：若被试资本归零，需提供应急补贴（如额外 +1000）并记录发生次数\n"
        "4. 年龄与风险偏好差异：青少年和老年人风险偏好与成人不同，\n"
        "   解读结果时需参照年龄对应常模\n"
        "5. 儿童版（SCIGT/CGT）有专用简化奖惩结构：标准 IGT 对儿童过于复杂，\n"
        "   不可直接用于 12 岁以下被试\n"
        "6. 文化与金钱感知影响：虚拟货币金额需在被试熟悉的量级内，\n"
        "   金额过大或过小都会改变情绪卷入程度"
    ),
    # 8 关注结果指标
    (
        "① 净得分（Net Score，核心指标）\n"
        "   = (C+D 选择次数) - (A+B 选择次数)\n"
        "   正值越大表示决策越有利；正常成人通常 > 10\n"
        "\n"
        "② 各 block 净得分变化曲线\n"
        "   5 个 block（B1-B5）的净得分趋势，\n"
        "   健康被试应呈 V 型或单调上升（初期学习后逐渐趋利）\n"
        "\n"
        "③ 各牌堆选择频次分布（A/B/C/D 各被选百分比）\n"
        "\n"
        "④ 高风险偏好指数\n"
        "   = B 堆选择率（高奖低频大罚款，反映对大额奖励的风险追逐）\n"
        "\n"
        "⑤ 总赢得金额（terminal balance）\n"
        "\n"
        "⑥（可选）皮肤电反应（SCR）：在大额罚款前的预期 SCR 是\n"
        "   somatic marker 假说的核心测量"
    ),
    # 9 参考文献
    (
        "Bechara, A., Damasio, H., Tranel, D., & Damasio, A. R. (1997).\n"
        "Deciding advantageously before knowing the advantageous strategy.\n"
        "Science, 275(5304), 1293-1295.\n"
        "\n"
        "关键内容摘要：\n"
        "• 经典论文，证明 vmPFC 损伤患者无法学习有利策略，\n"
        "  验证了 IGT 对情绪-决策整合功能的特异性\n"
        "• 提出 somatic marker 假说：有利决策依赖于内隐情绪信号，\n"
        "  而非单纯的外显推理计算\n"
        "• 明确分块分析方法（20 次/block）的必要性\n"
        "• 指出净得分（C+D）-（A+B）为核心行为指标\n"
        "• 为不同人群（成瘾/焦虑/额叶损伤）的 IGT 差异提供解释框架"
    ),
]

ws.column_dimensions["O"].width = 64
for i, val in enumerate(igt, 1):
    c = ws.cell(row=i, column=col)
    c.value = val
    c.font = body_font
    c.border = border
    c.alignment = wrap_top if i >= 3 else wrap_center

wb.save(path)
print("IGT done -> col O")
