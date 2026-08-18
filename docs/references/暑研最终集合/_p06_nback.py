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

col = 7  # G列

nback = [
    "N-Back",
    "记忆守门人",
    "测量工作记忆的持续刷新与保持能力。通过要求被试判断当前刺激是否与 N 步之前的刺激相同，持续更新记忆内容，是评估 dlPFC 工作记忆负荷的核心范式。",
    "屏幕上每隔一段时间出现一个字母（或图形）。当你看到的内容与前面第 N 个完全相同时，按键作答。N 等于几，就要记住往前数几个——2-Back 代表要记住前 2 个。",
    # 5 基础固定参数
    (
        "【N 值】标准版为 2-Back；完整测试包含 0-Back（控制条件）+ 2-Back\n"
        "【试次总数】每个 N 水平 30 试次（目标 9 次 / 非目标 21 次，目标率 30%）\n"
        "【刺激类型】单个字母（A-J 共 10 个）或空间位置（九宫格版）\n"
        "【刺激呈现时间】500 ms\n"
        "【刺激间隔（ISI）】1500 ms 空屏\n"
        "【SOA（刺激起始异步）】2000 ms（500 ms 刺激 + 1500 ms ISI）\n"
        "【练习阶段】每个 N 水平正式前完成 12 次练习\n"
        "【分组结构】0-Back 与 2-Back 交替 block，每 block 30 次\n"
        "【超时处理】超过 SOA 记为遗漏（Miss）\n"
        "依据：Kirchner (1958); Owen et al. (2005, Neuron); Kane & Engle (2002)"
    ),
    # 6 主要可调参数 C组
    (
        "① N 值（任务难度）\n"
        "   C组推荐值：2-Back 为主（配合 0-Back 或 1-Back 控制条件）\n"
        "   依据：Owen et al. (2005) meta 分析显示 2-Back 激活 dlPFC 效应量最大；\n"
        "   3-Back 难度过高导致天花板效应，正常成人准确率低于 60%\n"
        "\n"
        "② 刺激呈现时间\n"
        "   C组推荐值：500 ms\n"
        "   依据：Kirchner (1958) 经典参数；500 ms 足以辨别刺激且不拖慢节奏\n"
        "\n"
        "③ 刺激间隔（ISI）\n"
        "   C组推荐值：1500 ms\n"
        "   依据：SOA=2000 ms 时工作记忆负荷稳定，EEG Theta 功率最显著\n"
        "   (Gevins & Smith, 2003, Neuropsychologia)\n"
        "\n"
        "④ 目标率（target ratio）\n"
        "   C组推荐值：30%（9/30 试次为目标）\n"
        "   依据：目标率 25-33% 是经典标准，避免过高导致记忆策略偏移"
    ),
    # 7 有效性注意事项
    (
        "1. 必须包含 0-Back 或 1-Back 控制条件：2-Back 单独使用无法区分工作记忆负荷\n"
        "   与基础注意力；对比分数（2-Back minus 0-Back）才是有效指标\n"
        "2. 练习直至稳定：被试在练习阶段准确率需达到 70% 以上再进入正式测试，\n"
        "   否则正式数据反映的是规则学习而非工作记忆容量\n"
        "3. 目标率控制在 25-33%：过高会使被试猜测策略获益，过低导致目标试次过少\n"
        "   统计功效不足\n"
        "4. 相邻目标间隔：两个目标之间至少间隔 2 个非目标刺激，避免序列效应\n"
        "5. 反应偏向检查：若被试对目标的命中率和对非目标的正确拒绝率严重不平衡，\n"
        "   需报告 d' 而非单独准确率\n"
        "6. 疲劳效应：N-Back 认知负荷高，建议总时长不超过 15 分钟；block 间强制休息"
    ),
    # 8 关注结果指标
    (
        "① d'（信号检测灵敏度，核心指标）\n"
        "   = Z(命中率 Hit Rate) - Z(虚报率 False Alarm Rate)\n"
        "   综合反映工作记忆辨别能力，优于单独使用准确率\n"
        "\n"
        "② 命中率（Hit Rate）和虚报率（False Alarm Rate）\n"
        "\n"
        "③ 2-Back vs 0-Back 准确率差值（工作记忆负荷效应）\n"
        "\n"
        "④ 平均反应时（RT_target）及其标准差\n"
        "\n"
        "⑤ 遗漏率（Miss Rate）：反映工作记忆保持失败频率\n"
        "\n"
        "⑥（EEG 推荐）额区 Theta 功率（4-8 Hz）：随 N 值升高而增大，\n"
        "   是 dlPFC 工作记忆负荷的经典神经指标"
    ),
    # 9 参考文献
    (
        "Owen, A. M., McMillan, K. M., Laird, A. R., & Bullmore, E. (2005).\n"
        "N-back working memory paradigm: A meta-analysis of normative functional\n"
        "neuroimaging studies. Human Brain Mapping, 25(1), 46-59.\n"
        "\n"
        "关键内容摘要：\n"
        "• 对 24 项 fMRI 研究的 meta 分析，确立 2-Back 为激活 dlPFC 的最优负荷\n"
        "• 明确 0-Back 作为控制条件的必要性，以分离工作记忆成分\n"
        "• 讨论 N 值、刺激类型（语言/空间）对激活模式的影响\n"
        "• 指出 d' 优于准确率作为行为指标，并提供计算说明\n"
        "• 提示目标率和 SOA 对任务难度与神经信号的系统性影响"
    ),
]

ws.column_dimensions["G"].width = 64
for i, val in enumerate(nback, 1):
    c = ws.cell(row=i, column=col)
    c.value = val
    c.font = body_font
    c.border = border
    c.alignment = wrap_top if i >= 3 else wrap_center

wb.save(path)
print("N-Back done -> col G")
