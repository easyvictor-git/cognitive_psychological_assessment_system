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

col = 12  # L列

mot = [
    "Multiple Object Tracking (MOT)",
    "多目标追踪",
    "测量同时追踪多个运动目标的动态视觉注意分配能力，反映顶叶与额叶协同控制的注意资源容量。是评估运动预测、注意分配与视觉工作记忆的综合范式。",
    "屏幕上出现若干圆球，其中一部分会短暂闪烁标记为目标。之后所有球都开始随机运动，你需要始终用眼睛盯住那些目标球（不能点击，只用注视）。运动停止后，请点击出你认为是目标的球。",
    # 5 基础固定参数
    (
        "【总球数】8 个（4 目标 + 4 干扰）\n"
        "【目标标记时间】2000 ms（目标球闪烁标记）\n"
        "【追踪时长】每试次 8 秒\n"
        "【球体运动速度】约 7-9 度/秒（视角速度）\n"
        "【球体大小】约 1.5 视角度直径\n"
        "【运动边界】屏幕内反弹，不超出边界\n"
        "【球间最小间距】不小于 2 个球体直径（防止遮挡混淆）\n"
        "【试次数】每难度级别 10 次，共 4 级（目标数 2/3/4/5），共 40 试次\n"
        "【练习阶段】目标数 = 2 的 5 次练习\n"
        "【反应方式】追踪结束后点击鼠标/触屏选出目标球\n"
        "依据：Pylyshyn & Storm (1988, Spatial Vision); Cavanagh & Alvarez (2005)"
    ),
    # 6 主要可调参数 C组
    (
        "① 同时追踪目标数量（target load）\n"
        "   C组推荐值：4 个目标（配合总 8 球）\n"
        "   依据：Pylyshyn & Storm (1988) 证明正常成人追踪上限约 4-5 个；\n"
        "   4 目标处于挑战但可完成的最优区间\n"
        "\n"
        "② 球体运动速度\n"
        "   C组推荐值：7-9 度/秒\n"
        "   依据：Alvarez & Franconeri (2007, PNAS) 在此速度区间注意追踪\n"
        "   容量与速度的权衡曲线最陡，区分度最大\n"
        "\n"
        "③ 每试次追踪时长\n"
        "   C组推荐值：8 秒\n"
        "   依据：8 s 是疲劳效应可控且注意维持有意义考验的标准时长\n"
        "\n"
        "④ 总球数与目标/干扰比例\n"
        "   C组推荐值：总 8 球，4 目标：4 干扰（50:50）\n"
        "   依据：标准 8 球配置是研究最多的参数点 (Cavanagh & Alvarez, 2005)"
    ),
    # 7 有效性注意事项
    (
        "1. 球间遮挡是追踪失败的主要来源：若球体过于密集导致频繁遮挡，\n"
        "   实验者无法区分追踪失败是能力限制还是刺激设计缺陷；\n"
        "   需在代码中确保球间最小间距约束\n"
        "2. 速度一致性：所有球（目标和干扰）的速度分布需相同，\n"
        "   不得让目标球运动更慢或更规律，否则被试可利用速度线索作弊\n"
        "3. 任务指令明确眼动策略：告知被试用注意力追踪而非头部或手指辅助，\n"
        "   理想情况下使用眼动仪监控注视模式\n"
        "4. 反馈机制需谨慎：若提供正确/错误反馈，确保反馈内容不泄露目标位置，\n"
        "   否则被试会回溯策略而非真实追踪\n"
        "5. 速度与容量的权衡：提高速度会降低追踪容量，不能将速度和目标数同时提升，\n"
        "   否则任务难度失控；建议固定一个参数，只调另一个\n"
        "6. 试次间休息：8 s 持续高强度追踪后需 1-2 s 间隔，防止疲劳累积"
    ),
    # 8 关注结果指标
    (
        "① 追踪准确率（核心指标）\n"
        "   = 正确识别目标球数 / 目标总数，按难度级别分别报告\n"
        "\n"
        "② 各目标数下的准确率曲线\n"
        "   从 2 目标到 5 目标的准确率下降趋势，\n"
        "   曲线斜率反映追踪容量的个体差异\n"
        "\n"
        "③ 追踪容量估计值（Tracking Capacity）\n"
        "   使用 d' 或概率模型估计被试实际追踪的平均目标数\n"
        "\n"
        "④ 反应时（点击确认时间）\n"
        "   过长 RT 可能反映追踪结束后的不确定性\n"
        "\n"
        "⑤（可选）眼动数据：注视点密度分布是否集中在目标球区域"
    ),
    # 9 参考文献
    (
        "Cavanagh, P., & Alvarez, G. A. (2005). Tracking multiple targets\n"
        "with multifocal attention. Trends in Cognitive Sciences, 9(7), 349-354.\n"
        "\n"
        "关键内容摘要：\n"
        "• 综述多目标追踪的认知神经机制，建立注意容量理论框架\n"
        "• 明确速度-容量权衡曲线及其对参数设计的指导意义\n"
        "• 区分追踪任务中的注意维持、运动预测和空间记忆三个子成分\n"
        "• 讨论球体遮挡、速度均匀性对测试效度的影响\n"
        "• 提供 4 目标作为成人追踪能力标准测试的依据"
    ),
]

ws.column_dimensions["L"].width = 64
for i, val in enumerate(mot, 1):
    c = ws.cell(row=i, column=col)
    c.value = val
    c.font = body_font
    c.border = border
    c.alignment = wrap_top if i >= 3 else wrap_center

wb.save(path)
print("MOT done -> col L")
