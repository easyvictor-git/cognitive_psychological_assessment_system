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

col = 13  # M列

dp = [
    "Dot-Probe Task",
    "注意偏向探测",
    "测量个体对特定类别刺激（尤其是情绪性或威胁性刺激）的注意偏向程度。通过探测点出现位置与线索刺激位置的一致性，间接推断被试的注意自动朝向，是评估情绪注意偏向与早期视觉注意的标准范式。",
    "屏幕左右两侧同时出现两张图片（一张情绪性/威胁性，一张中性）。图片消失后，一个小点（探测点）出现在其中一侧。请尽快按键报告探测点的形状（如圆点/方点）。你对情绪图片那侧反应更快，说明你的注意力被那侧吸引了。",
    # 5 基础固定参数
    (
        "【试次总数】240 试次（一致 120 次 / 不一致 120 次，左右各半）\n"
        "【线索刺激类型】成对图片：1 张情绪/威胁性 + 1 张中性\n"
        "   （典型使用 NimStim 或 IAPS 标准化图库）\n"
        "【线索呈现时间】500 ms（短 SOA，测量自动注意偏向）\n"
        "   可选 1000 ms（长 SOA，测量策略性注意维持）\n"
        "【探测点类型】上下方向箭头或 E/F 字母（需判断类型/方向，防止猜测）\n"
        "【探测点呈现时间】直到被试反应或最大 1000 ms\n"
        "【ITI（图片消失到探测点出现）】0 ms（探测点紧接线索消失后出现）\n"
        "【试次间隔 ITI】500 ms 空屏 + 500 ms 注视点\n"
        "【图片平衡】情绪图片出现在左/右侧各 50%；探测点与情绪图同侧/对侧各 50%\n"
        "【练习阶段】20 次（使用中性图片对，熟悉按键反应）\n"
        "依据：MacLeod et al. (1986, JEP:General); Bar-Haim et al. (2007, Psych Bull)"
    ),
    # 6 主要可调参数 C组
    (
        "① 线索刺激呈现时间（SOA）\n"
        "   C组推荐值：500 ms\n"
        "   依据：MacLeod et al. (1986) 原版参数；500 ms 捕获自动/前注意偏向；\n"
        "   1000 ms 以上则测量策略性注意维持，性质不同\n"
        "\n"
        "② 情绪刺激类别\n"
        "   C组推荐值：愤怒/恐惧面孔（或威胁性场景图），配合中性面孔/场景\n"
        "   依据：Bar-Haim et al. (2007) meta 分析确认恐惧/愤怒刺激诱发偏向效应量最大\n"
        "\n"
        "③ 探测点反应类型\n"
        "   C组推荐值：辨别任务（判断箭头方向或字母 E/F）\n"
        "   依据：辨别任务比检测任务更稳定，个体差异更小 (MacLeod et al., 1986)\n"
        "\n"
        "④ 总试次数\n"
        "   C组推荐值：240 试次（一致 120 + 不一致 120）\n"
        "   依据：Bar-Haim et al. (2007)；240 次内部一致性 Cronbach alpha 约 0.6-0.7，\n"
        "   低于此数量信度不足"
    ),
    # 7 有效性注意事项
    (
        "1. 刺激材料标准化是效度核心：必须使用经过效价和唤醒度验证的标准化图库\n"
        "   （如 IAPS、NimStim），自制图片效度无法保证\n"
        "2. 注意偏向分数（AB score）的信度问题：单次施测的 AB score 内部一致性较低\n"
        "   （r ≈ 0.2-0.5），需报告置信区间；建议采用组水平而非个体水平分析\n"
        "3. 刺激呈现时间的理论假设不同：500 ms SOA 测量的是前注意/自动偏向，\n"
        "   1000+ ms 测量的是注意维持；两者机制不同，不可互换\n"
        "4. 情绪内容的伦理控制：若使用极端威胁性图片（如伤害画面），\n"
        "   需通过伦理审查，并向被试提供情感缓冲材料\n"
        "5. 探测点位置需完全随机且平衡：情绪图同侧/对侧比例必须精确 50:50，\n"
        "   否则被试会习得位置预期\n"
        "6. 反应时异常值：< 150 ms（预期反应）和 > 1000 ms 的试次需剔除"
    ),
    # 8 关注结果指标
    (
        "① 注意偏向分数（Attentional Bias Score，核心指标）\n"
        "   AB = RT(探测点在情绪对侧) - RT(探测点在情绪同侧)\n"
        "   正值代表趋近偏向（注意被情绪刺激吸引）\n"
        "\n"
        "② 各条件平均反应时（一致/不一致，分左右侧）\n"
        "\n"
        "③ 准确率（Accuracy）\n"
        "   若探测辨别任务准确率低于 90%，数据可靠性存疑\n"
        "\n"
        "④ 偏向稳定性分析\n"
        "   将试次分前/后半段计算 AB 变化，检验偏向是否持续\n"
        "\n"
        "⑤（可选）眼动数据：首次注视方向与注视时长分布\n"
        "   是比 RT 更直接的注意偏向测量"
    ),
    # 9 参考文献
    (
        "Bar-Haim, Y., Lamy, D., Pergamin, L., Bakermans-Kranenburg, M. J.,\n"
        "& van IJzendoorn, M. H. (2007). Threat-related attentional bias\n"
        "in anxious and nonanxious individuals: A meta-analytic study.\n"
        "Psychological Bulletin, 133(1), 1-24.\n"
        "\n"
        "关键内容摘要：\n"
        "• 对 172 项研究的 meta 分析，系统评估 Dot-Probe 的效度与影响因素\n"
        "• 确认恐惧/愤怒面孔是诱发注意偏向效应量最大的刺激类型\n"
        "• 明确 500 ms SOA 的理论定位（自动偏向）及方法规范\n"
        "• 指出 AB score 的信度局限，建议报告效应量与置信区间\n"
        "• 强调标准化图库使用对跨研究可比性的重要性"
    ),
]

ws.column_dimensions["M"].width = 64
for i, val in enumerate(dp, 1):
    c = ws.cell(row=i, column=col)
    c.value = val
    c.font = body_font
    c.border = border
    c.alignment = wrap_top if i >= 3 else wrap_center

wb.save(path)
print("Dot-Probe done -> col M")
