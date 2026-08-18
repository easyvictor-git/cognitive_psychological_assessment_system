# -*- coding: utf-8 -*-
from openpyxl import load_workbook
from openpyxl.styles import Font, Alignment, Border, Side
from openpyxl.utils import get_column_letter

path = '范式参数表.xlsx'
wb = load_workbook(path)
ws = wb['Sheet2']

thin = Side(style="thin", color="BFBFBF")
border = Border(left=thin, right=thin, top=thin, bottom=thin)
body_font = Font(size=10)
wrap_top    = Alignment(horizontal="left", vertical="top", wrap_text=True)
wrap_center = Alignment(horizontal="center", vertical="center", wrap_text=True)

col = 16  # P列

cgt = [
    "Cambridge Gambling Task (CGT)",
    "赌注博弈",
    "测量在概率已知条件下的风险决策与下注策略，是评估 vmPFC/OFC 风险评估能力的系统化工具。与 IGT 不同，CGT 直接呈现概率信息，测量的是外显的风险偏好与下注冲动性，而非内隐学习。",
    "屏幕上方有一排红蓝方块（比例随机变化），你需要判断代币藏在红色还是蓝色一侧，然后决定押注多少（10%-90% 的当前积分）。选对颜色按比例赢钱，选错则亏损押注金额。",
    # 5 基础固定参数
    (
        "【总试次】108 试次（9 种概率比例 × 2 种颜色多数 × 6 次重复）\n"
        "【方块比例组合】9 种：红:蓝 = 9:1 / 8:2 / 7:3 / 6:4（左右互换共 8 种）\n"
        "   + 5:5 各 4 次（等概率条件）\n"
        "【下注比例选项】5 级：10% / 25% / 50% / 75% / 90% 当前积分\n"
        "【初始积分】100 点（每对赌注以百分比方式计算）\n"
        "【反馈】每次赌注结束后即时显示赢/亏金额和当前总积分\n"
        "【决策流程】先选颜色（红/蓝），再选下注比例（升序或降序呈现）\n"
        "   或可调整为同时选择颜色和比例\n"
        "【练习阶段】6 次练习（3 种概率条件各 2 次）\n"
        "【无时间限制】标准版自定步调；可选设置 10 s 截止时间版本\n"
        "依据：Rogers et al. (1999, Neuropsychopharmacology); CANTAB 标准手册"
    ),
    # 6 主要可调参数 C组
    (
        "① 下注呈现顺序（升序 vs 降序）\n"
        "   C组推荐值：随机每试次升降序（50:50 交替）\n"
        "   依据：Rogers et al. (1999) 使用随机升降序以抵消序列偏向；\n"
        "   若固定升序，被试会系统偏向选最低下注\n"
        "\n"
        "② 有利概率阈值（定义风险决策的起点）\n"
        "   C组推荐值：维持标准 9 种比例（6:4 即 60% 为有利判断最低阈值）\n"
        "   依据：Rogers et al. (1999) 原版配置\n"
        "\n"
        "③ 下注截止时间\n"
        "   C组推荐值：无时间限制（标准版）\n"
        "   依据：时间压力显著改变下注冲动性评估，不适合常规认知功能研究\n"
        "\n"
        "④ 初始积分\n"
        "   C组推荐值：100 点（以百分比形式标准化，Rogers 原版）\n"
        "   依据：百分比设计消除了绝对金额对风险感知的影响"
    ),
    # 7 有效性注意事项
    (
        "1. CGT 与 IGT 的本质区别须向被试讲明：CGT 中概率是外显已知的（屏幕可见），\n"
        "   测量的是有意识的风险权衡，而非内隐学习；混淆二者会导致错误解读\n"
        "2. 下注呈现顺序的控制：升序呈现倾向于产生保守下注（低金额先呈现），\n"
        "   降序倾向于冒险下注；必须随机化或在分析中纳入为协变量\n"
        "3. 5:5 等概率条件的处理：等概率条件下选择无优劣之分，\n"
        "   这些试次应单独分析或排除出主要分析\n"
        "4. 积分破产的处理：若被试积分归零，需中止该试次并提供补贴，\n"
        "   破产次数应记录为额外指标\n"
        "5. 颜色偏向检查：部分被试对红色或蓝色有固定偏好，\n"
        "   需在结果分析中控制颜色选择偏向\n"
        "6. 年龄相关风险偏好的解读：老年人通常表现出风险规避，\n"
        "   这不一定是功能障碍，需参照年龄对应常模"
    ),
    # 8 关注结果指标
    (
        "① 整体风险决策准确率（Quality of Decision Making，核心）\n"
        "   = 选择多数颜色（概率 > 50% 一侧）的比例；反映外显概率推理能力\n"
        "\n"
        "② 冒险下注分数（Risk Adjustment / Risk Taking）\n"
        "   高概率条件（如 9:1）下高下注，低概率条件（如 6:4）下低下注，\n"
        "   说明具有理性风险调整能力\n"
        "\n"
        "③ 整体下注水平（Mean Bet）\n"
        "   反映个体的一般风险偏好/冒险倾向\n"
        "\n"
        "④ 延迟规避（Delay Aversion）（若有时间压力版本）\n"
        "\n"
        "⑤ 决策时间（Deliberation Time）\n"
        "   颜色选择的反应时；越短越冲动；在时间压力版本中更有意义\n"
        "\n"
        "⑥ 各概率条件下的下注曲线\n"
        "   理性被试的下注量应随概率优势增大而增大"
    ),
    # 9 参考文献
    (
        "Rogers, R. D., Everitt, B. J., Baldacchino, A., Blackshaw, A. J.,\n"
        "Swainson, R., Wynne, K., ... & Robbins, T. W. (1999). Dissociable\n"
        "deficits in the decision-making cognition of chronic amphetamine\n"
        "abusers, opiate abusers, patients with focal damage to prefrontal\n"
        "cortex, and tryptophan-depleted normal volunteers.\n"
        "Neuropsychopharmacology, 20(4), 322-339.\n"
        "\n"
        "关键内容摘要：\n"
        "• 首次建立 CGT 并系统验证其对 vmPFC/OFC 风险决策功能的特异性\n"
        "• 明确质量决策（Quality of Decision）与下注冒险性（Risk Taking）的双指标体系\n"
        "• 证明下注呈现顺序（升/降序）对行为指标的影响，建立随机化规范\n"
        "• 区分 CGT（外显概率）与 IGT（内隐学习）的测量机制差异\n"
        "• 提供正常成人各指标参考范围"
    ),
]

ws.column_dimensions["P"].width = 64
for i, val in enumerate(cgt, 1):
    c = ws.cell(row=i, column=col)
    c.value = val
    c.font = body_font
    c.border = border
    c.alignment = wrap_top if i >= 3 else wrap_center

wb.save(path)
print("CGT done -> col P")
