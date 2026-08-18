# -*- coding: utf-8 -*-
from openpyxl import load_workbook
from openpyxl.styles import Font, PatternFill, Alignment, Border, Side

path = '范式参数表.xlsx'
wb = load_workbook(path)
ws = wb['Sheet2']

thin = Side(style="thin", color="BFBFBF")
border = Border(left=thin, right=thin, top=thin, bottom=thin)
body_font = Font(size=10)
wrap_top    = Alignment(horizontal="left", vertical="top", wrap_text=True)
wrap_center = Alignment(horizontal="center", vertical="center", wrap_text=True)

col = 3  # C列

gonogo = [
    # 1 测评名称
    "Go/No-Go",
    # 2 显示名称
    "快速刹车",
    # 3 游戏说明
    "测量个体在高速反应压力下准确抑制不适当动作的能力，是评估反应抑制与执行控制的核心工具。",
    # 4 规则说明
    "屏幕上持续出现刺激：见到目标刺激（Go信号）时尽快按键；见到非目标刺激（No-Go信号）时保持不动不按键。任务要求又快又准。",
    # 5 基础固定参数
    (
        "【试次总数】200 试次（Go 150 次 / No-Go 50 次，比例 75:25）\n"
        "【练习阶段】正式前完成 24 次练习（Go 18 次 / No-Go 6 次），达到 75% 正确率后进入正式\n"
        "【刺激类型】简单几何形状或字母（X=Go，K=No-Go 为经典方案）\n"
        "【刺激呈现位置】屏幕中央\n"
        "【背景颜色】纯黑或中性灰\n"
        "【反应方式】空格键或鼠标左键（单键反应）\n"
        "【超时处理】超过反应截止时间记为漏报（Omission）\n"
        "【试次随机化】Go/No-Go 随机穿插，避免连续 No-Go 超过 2 次\n"
        "【分组结构】可分 4 个 block，每 block 50 次，block 间休息 30 s\n"
        "依据：Nieuwenhuis et al. (2003); Aron & Poldrack (2006)"
    ),
    # 6 主要可调参数 C组
    (
        "① 刺激呈现时间\n"
        "   C组推荐值：300 ms\n"
        "   依据：Aron & Poldrack (2006) 成人标准；足够辨别刺激且不显太慢\n"
        "\n"
        "② 试次间隔（ISI）\n"
        "   C组推荐值：700 ms（固定）或 500-1000 ms（均匀随机）\n"
        "   依据：Nieuwenhuis et al. (2003)；随机 ISI 可减少时间预期效应\n"
        "\n"
        "③ No-Go 比例\n"
        "   C组推荐值：25%（50/200 试次为 No-Go）\n"
        "   依据：Aron & Poldrack (2006)；高 Go 比例建立足够预置反应倾向，才能真正测量抑制\n"
        "\n"
        "④ 反应截止时间（response deadline）\n"
        "   C组推荐值：500 ms\n"
        "   依据：成人平均 Go-RT 约 280-350 ms，500 ms 给予合理余量"
    ),
    # 7 有效性注意事项
    (
        "1. Go 比例必须高（>=75%）：这是建立预置反应倾向的核心，比例不足则 No-Go 不具挑战性，范式失效\n"
        "2. 虚报率（False Alarm Rate）的合理区间：正常成人 FA 率应在 5%-25%；"
        "过低（<5%）说明任务太简单或被试过度谨慎，过高（>35%）说明抑制严重受损或注意力涣散\n"
        "3. 速度-准确性权衡（SAT）必须同时报告 RT 与准确率，单独看其一会导致误判\n"
        "4. 刺激类型的一致性：Go/No-Go 刺激在物理特征上须对等（大小、亮度相同），只有语义/类别区分\n"
        "5. 避免连续 No-Go 超过 2 次：否则被试会切换为保守等待策略而非反应抑制\n"
        "6. 练习通过标准需明确：建议 75% 正确率方可进入正式，否则补充练习"
    ),
    # 8 关注结果指标
    (
        "① 虚报率/委托错误率（Commission Error Rate，核心指标）\n"
        "   = No-Go 试次中错误按键次数 / 总 No-Go 次数\n"
        "   反映反应抑制失败频率，是范式最核心输出\n"
        "\n"
        "② 漏报率（Omission Error Rate）\n"
        "   = Go 试次中未反应次数 / 总 Go 次数\n"
        "   反映注意维持与警觉水平\n"
        "\n"
        "③ Go 条件平均反应时（RT_go）\n"
        "   正常成人参考范围：250-400 ms\n"
        "\n"
        "④ 辨别力指数 d'（信号检测理论）\n"
        "   d' = Z(命中率) - Z(虚报率)；综合反映敏感性\n"
        "\n"
        "⑤ 反应时变异性（RT_go 的标准差）\n"
        "   高变异性提示注意稳定性差\n"
        "\n"
        "⑥（可选）ERP 成分：N200、P300 潜伏期与波幅\n"
        "   N200 反映抑制启动，P300 反映认知评估"
    ),
    # 9 参考文献
    (
        "Nieuwenhuis, S., Yeung, N., van den Wildenberg, W., &\n"
        "Ridderinkhof, K. R. (2003). Electrophysiological correlates of\n"
        "anterior cingulate function in a Go/No-go task: effects of\n"
        "response conflict and trial type frequency.\n"
        "Cognitive, Affective, & Behavioral Neuroscience, 3(1), 17-26.\n"
        "\n"
        "关键内容摘要：\n"
        "• 明确 No-Go 比例对 N200/P300 及行为指标的影响\n"
        "• 指出 Go 比例需 >= 75% 方可产生有效预置反应倾向\n"
        "• 强调同时报告 RT 和准确率以评估速度-准确性权衡\n"
        "• 提示练习阶段与被试理解是效度保障的基础"
    ),
]

ws.column_dimensions[chr(64 + col)].width = 64
for i, val in enumerate(gonogo, 1):
    c = ws.cell(row=i, column=col)
    c.value = val
    c.font = body_font
    c.border = border
    c.alignment = wrap_top if i >= 3 else wrap_center

wb.save(path)
print("Go/No-Go done -> col C")
