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

col = 19  # S列

soc = [
    "Stockings of Cambridge (SOC)",
    "彩球规划",
    "测量空间计划能力和问题解决能力，是经典的 Tower of London 任务的改良版。要求被试预先规划一系列步骤将彩球从初始排列移动到目标排列，考察 dlPFC 与前极皮层的高级计划功能。",
    "屏幕上有两组袜袋，每个袋子里装着不同颜色的球。下方是初始状态，上方是目标状态。请通过最少步骤，将下方的球移动到与上方完全一致的排列。每次只能移动最顶端的一个球，且必须先在心里想好步骤再开始移动。",
    # 5 基础固定参数
    (
        "【难度级别】逐步递增：2 步 / 3 步 / 4 步 / 5 步解法（4 级）\n"
        "【每级试次】每个步数级别 6 次（总 24 次）\n"
        "【袋子数量】3 个袋子（容量从上到下：3/2/1 个球）\n"
        "【彩球颜色】3 种（红、蓝、绿）\n"
        "【思考阶段】计时呈现题目，被试思考完毕后点击开始执行\n"
        "【执行阶段】点击球后点击目标袋，系统执行移动；不可撤销\n"
        "【最小步数提示】不提供最优步数（被试需自己计算）\n"
        "【练习阶段】2 步题 4 次练习，演示界面操作\n"
        "【时间记录】分别记录思考时间（Initial Thinking Time）\n"
        "   和执行时间（Subsequent Thinking Time）\n"
        "依据：Owen et al. (1990, Neuropsychologia); Shallice (1982, Phil Trans)"
    ),
    # 6 主要可调参数 C组
    (
        "① 最大步数级别（难度上限）\n"
        "   C组推荐值：5 步（完整 4 级：2/3/4/5 步）\n"
        "   依据：Owen et al. (1990) 标准版；5 步问题是成人 dlPFC 计划能力的高负荷点\n"
        "\n"
        "② 每级重复次数\n"
        "   C组推荐值：每级 6 次（总 24 次）\n"
        "   依据：CANTAB 标准配置；6 次提供足够的统计可靠性（约 60-80% 正确率下）\n"
        "\n"
        "③ 思考时间是否计时限制\n"
        "   C组推荐值：无时间限制（自定步调）\n"
        "   依据：计划能力的测量需要充分思考时间；强制截止会混淆计划质量与速度\n"
        "\n"
        "④ 是否允许撤销操作\n"
        "   C组推荐值：不允许撤销（标准版）\n"
        "   依据：允许撤销会改变任务性质（从前瞻性计划变为反应性调整），\n"
        "   不再测量事前计划能力"
    ),
    # 7 有效性注意事项
    (
        "1. 思考阶段与执行阶段的分离是核心设计：Initial Thinking Time（ITT）\n"
        "   测量前瞻性计划，Subsequent Thinking Time（STT）测量执行中监控；\n"
        "   混淆二者会丢失关键信息\n"
        "2. 最小步数问题的准确率定义：只有用最小步数完成才算正确；\n"
        "   多步完成即使最终排列正确也记为错误\n"
        "3. 逐步难度递增的施测顺序不可打乱：低难度建立操作规则理解，\n"
        "   不可直接从高难度开始\n"
        "4. 球的颜色辨别要求：需确认被试可正确区分 3 种颜色（筛查色觉异常）\n"
        "5. 不允许口头推理辅助：被试不得用语言标注辅助记忆，\n"
        "   否则任务测量的是语言工作记忆而非纯空间计划\n"
        "6. 年龄差异显著：SOC 对额叶功能退化极敏感，\n"
        "   老年人 4 步和 5 步成功率显著低于成人"
    ),
    # 8 关注结果指标
    (
        "① 最小步数问题准确率（Problems Solved in Minimum Moves，核心指标）\n"
        "   按步数分级报告；5 步问题对 dlPFC 功能最敏感\n"
        "\n"
        "② 初始思考时间（Initial Thinking Time，ITT）\n"
        "   = 题目呈现到首次移动的时间（ms）；反映前瞻性计划深度\n"
        "\n"
        "③ 后续思考时间（Subsequent Thinking Time，STT）\n"
        "   = 各步移动之间的等待时间之和；反映执行中监控调整\n"
        "\n"
        "④ 完成步数（Moves Used）\n"
        "   实际使用步数与最小步数之比；越接近 1 越好\n"
        "\n"
        "⑤ 各难度级别完成时间（分布）\n"
        "\n"
        "⑥（EEG/fNIRS 推荐）额极区激活：ITT 高负荷时\n"
        "   前额极（BA10）呈现 Theta-Gamma 耦合增强"
    ),
    # 9 参考文献
    (
        "Owen, A. M., Doyon, J., Petrides, M., & Evans, A. C. (1996).\n"
        "Planning and spatial working memory: A positron emission\n"
        "tomography study in humans.\n"
        "European Journal of Neuroscience, 8(2), 353-364.\n"
        "\n"
        "关键内容摘要：\n"
        "• PET 研究确认 SOC 任务选择性激活 dlPFC 和前额极（BA10/46）\n"
        "• 明确 ITT 作为前瞻性计划的操作性测量及其神经底物\n"
        "• 建立最小步数完成率作为核心效度指标的规范\n"
        "• 量化步数难度对 dlPFC/前额极激活的剂量-效应关系\n"
        "• 为 CANTAB SOC 标准化实现提供神经影像学依据"
    ),
]

ws.column_dimensions["S"].width = 64
for i, val in enumerate(soc, 1):
    c = ws.cell(row=i, column=col)
    c.value = val
    c.font = body_font
    c.border = border
    c.alignment = wrap_top if i >= 3 else wrap_center

wb.save(path)
print("SOC done -> col S")
