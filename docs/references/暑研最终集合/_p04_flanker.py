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

col = 5  # E列

flanker = [
    # 1
    "Adaptive Flanker Task",
    # 2
    "干扰排除者",
    # 3
    "测量个体在干扰刺激存在时聚焦目标、抑制无关信息的选择性注意能力，并通过自适应难度持续维持最优挑战水平。",
    # 4
    "屏幕中央显示一排箭头（如 <<<<<），请判断中间那个箭头的方向并按对应键。周围箭头可能与中间方向一致（一致条件）或相反（冲突条件）。任务难度会根据你的表现自动调整。",
    # 5 基础固定参数
    (
        "【试次总数】120 试次（一致 60 次 / 冲突 60 次，比例 50:50）\n"
        "【练习阶段】20 次练习（10 一致 + 10 冲突），通过 80% 正确率后进入正式\n"
        "【刺激类型】5 个箭头横向排列，判断中间第 3 个箭头方向\n"
        "【反应方式】左右方向键，对应左/右箭头\n"
        "【刺激呈现位置】屏幕中央，字符大小约 1.5 视角度\n"
        "【ITI（试次间隔）】500 ms 空屏\n"
        "【反馈】每次反应后给予正确/错误的即时反馈（200 ms）\n"
        "【自适应机制】连续 3 次正确则难度升级（缩短刺激呈现时间）；\n"
        "   连续 2 次错误则难度降级（延长呈现时间）\n"
        "依据：Eriksen & Eriksen (1974); Zelazo et al. (2013, NIH Toolbox)"
    ),
    # 6 主要可调参数 C组
    (
        "① 初始刺激呈现时间（onset SOA）\n"
        "   C组推荐值：200 ms\n"
        "   依据：成人在 200 ms SOA 时冲突效应显著且任务可行\n"
        "   (Eriksen & Eriksen, 1974; Zelazo et al., 2013)\n"
        "\n"
        "② 自适应步进量（难度调节单位，ms）\n"
        "   C组推荐值：每级 ±17 ms（约 5 个难度级别跨度 100 ms）\n"
        "   依据：NIH Toolbox Flanker 实现；步进过大导致难度跳跃，过小收敛慢\n"
        "\n"
        "③ 一致/冲突试次比例\n"
        "   C组推荐值：50:50\n"
        "   依据：等比例最大化冲突效应估计的统计功效 (Eriksen & Eriksen, 1974)\n"
        "\n"
        "④ 反应截止时间（response deadline）\n"
        "   C组推荐值：1500 ms\n"
        "   依据：成人极少出现超过 1200 ms 的反应，1500 ms 留有充分余量"
    ),
    # 7 有效性注意事项
    (
        "1. 自适应算法须基于连续正确/错误次数而非单试次：单试次噪声大，连续反应更稳健\n"
        "2. 冲突效应（Flanker Effect）是核心指标而非绝对 RT：需始终报告 RT(冲突)-RT(一致)\n"
        "3. 练习阶段的刺激-反应映射需与正式阶段完全一致，不可在正式阶段改变按键方案\n"
        "4. 刺激视角一致性：5 个箭头须在物理大小和间距上标准化，避免视觉偏心率影响\n"
        "5. 反馈的双重作用：即时反馈有助于维持动机但也可能改变策略，需报告是否启用\n"
        "6. 一致比例效应（Congruency Proportion Effect）：若冲突比例过高，被试会采用\n"
        "   中央优先策略，降低侧翼干扰；保持 50:50 是标准做法"
    ),
    # 8 关注结果指标
    (
        "① Flanker 冲突效应（核心指标）\n"
        "   = RT(冲突) - RT(一致)，ms；值越大注意过滤能力越弱\n"
        "\n"
        "② 准确率冲突效应\n"
        "   = Accuracy(一致) - Accuracy(冲突)\n"
        "\n"
        "③ 各条件平均 RT（RT_congruent、RT_incongruent）\n"
        "\n"
        "④ 自适应算法收敛后的稳定难度级别（difficulty level）\n"
        "   反映个体的基础处理速度上限\n"
        "\n"
        "⑤ 错误率（Error Rate）及错误后减慢（post-error slowing）\n"
        "   post-error slowing 反映认知控制的监测与调整机制\n"
        "\n"
        "⑥（可选）ERP：N2 成分波幅反映冲突检测，P3 反映冲突解决"
    ),
    # 9 参考文献
    (
        "Zelazo, P. D., Anderson, J. E., Richler, J., Wallner-Allen, K.,\n"
        "Beaumont, J. L., & Weintraub, S. (2013). II. NIH Toolbox Cognition\n"
        "Battery (CB): measuring executive function and attention.\n"
        "Monographs of the Society for Research in Child Development,\n"
        "78(4), 16-33.\n"
        "\n"
        "关键内容摘要：\n"
        "• NIH Toolbox 对 Flanker 的标准化实现与年龄校准规范\n"
        "• 自适应机制的算法描述及跨年龄组的等值化方法\n"
        "• 明确冲突效应（而非绝对 RT）作为核心效度指标\n"
        "• 提供 3-85 岁常模数据，可用于结果对照"
    ),
]

ws.column_dimensions["E"].width = 64
for i, val in enumerate(flanker, 1):
    c = ws.cell(row=i, column=col)
    c.value = val
    c.font = body_font
    c.border = border
    c.alignment = wrap_top if i >= 3 else wrap_center

wb.save(path)
print("Adaptive Flanker done -> col E")
