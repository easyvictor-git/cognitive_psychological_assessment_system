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

col = 11  # K列

rvp = [
    "Rapid Visual Information Processing (RVP)",
    "数字哨兵",
    "测量持续性注意与序列监控能力。被试需在高速连续呈现的数字流中实时监控并识别特定目标序列（如 3-5-7），而非简单检测单一目标。是诱发额顶网络持续警觉的核心范式，对注意疲劳和镇静类药物高度敏感。",
    "屏幕中央会快速连续出现数字（每秒 1 个）。当你看到指定的 3 个连续数字序列（例如 3、5、7 依次出现）时，立刻按键。注意：必须是紧挨着的 3 个数字，中间不能有间隔。",
    # 5 基础固定参数
    (
        "【任务时长】7 分钟（标准版）\n"
        "【数字呈现速率】每秒 1 个数字（100 ms 显示 + 900 ms ISI，SOA=1000 ms）\n"
        "【目标序列】3 个连续数字组成的特定序列，如 2-4-6 或 3-5-7\n"
        "   （注意：必须判断序列连续性，而非单个数字出现）\n"
        "【目标序列出现频率】每 30 个数字中约出现 1 次（约 3.3%）\n"
        "【数字范围】2-9（排除 0 和 1 以减少混淆）\n"
        "【伪随机分布】目标序列在整个序列中均匀分布，不集中在开头或结尾\n"
        "【练习阶段】1 分钟练习（目标频率适当提高至约 10% 以熟悉任务）\n"
        "【反应方式】单键（空格或鼠标左键），在最后一个目标数字出现后 1500 ms 内有效\n"
        "【反馈】练习阶段给反馈；正式阶段无反馈（避免干扰持续注意节奏）\n"
        "依据：Wesnes & Warburton (1983, Psychopharmacology); CANTAB 标准手册"
    ),
    # 6 主要可调参数 C组
    (
        "① 数字呈现速率（SOA）\n"
        "   C组推荐值：1000 ms（100 ms 显示 + 900 ms 间隔）\n"
        "   依据：Wesnes & Warburton (1983) 标准版；1000 ms 速率是持续注意\n"
        "   与认知负荷的最优平衡点，低于 800 ms 则错误率急剧上升\n"
        "\n"
        "② 目标序列出现频率\n"
        "   C组推荐值：约 3.3%（每 30 个数字 1 次目标序列）\n"
        "   依据：低目标频率是维持警觉任务（vigilance task）的核心设计要求；\n"
        "   过高频率（>10%）会使任务退化为一般反应任务\n"
        "\n"
        "③ 目标序列选择\n"
        "   C组推荐值：2-4-6 或 3-5-7（奇数或偶数递增序列）\n"
        "   依据：等差序列比随机序列更能防止被试采用数字识别捷径策略\n"
        "\n"
        "④ 任务持续时间\n"
        "   C组推荐值：7 分钟\n"
        "   依据：CANTAB 标准版；7 分钟足以观测到注意疲劳效应\n"
        "   （后半段命中率通常低于前半段 5-15%）"
    ),
    # 7 有效性注意事项
    (
        "1. 序列判断是核心，而非单数字检测：必须确保被试理解需要识别连续 3 个数字\n"
        "   组成的序列，而非任意一个数字出现即反应；这是与普通 CPT 任务的本质区别\n"
        "2. 低目标频率不可提高：若目标频率超过 10%，任务性质发生改变，\n"
        "   不再测量持续警觉，而退化为普通检测任务\n"
        "3. 正式阶段严禁反馈：反馈会中断被试的持续注意节律，\n"
        "   导致注意重新定向，破坏疲劳衰减曲线的完整性\n"
        "4. 时间段分析是关键：将 7 分钟分为 3-4 段分析命中率变化，\n"
        "   持续注意的下降趋势比平均命中率更能反映警觉水平\n"
        "5. 假阳性率的有效区间：正常成人 FA 率应在 5-20%；\n"
        "   过低（<3%）说明反应过于保守，准确率虚高\n"
        "6. 环境噪音控制：持续注意任务对环境干扰极度敏感，必须在安静且\n"
        "   无突发干扰的环境下进行"
    ),
    # 8 关注结果指标
    (
        "① A'（信号检测灵敏度，核心指标）\n"
        "   非参数版 d'，适用于低目标频率任务；值越高灵敏度越好\n"
        "\n"
        "② 命中率（Hit Rate）\n"
        "   正确识别目标序列的比例\n"
        "\n"
        "③ 虚报率（False Alarm Rate）\n"
        "   对非目标刺激的错误反应率\n"
        "\n"
        "④ 反应时均值和标准差（RT mean & SD for hits）\n"
        "   RT 标准差升高是注意不稳定的灵敏指标\n"
        "\n"
        "⑤ 时间段内命中率变化（vigilance decrement）\n"
        "   将任务分前/中/后段，观察命中率下降趋势；\n"
        "   下降幅度反映持续注意的维持能力\n"
        "\n"
        "⑥（EEG 推荐）额区 Theta/Alpha 比值：随注意疲劳升高，\n"
        "   是持续警觉下降的神经标志物"
    ),
    # 9 参考文献
    (
        "Wesnes, K., & Warburton, D. M. (1983). Effects of smoking on\n"
        "rapid information processing performance.\n"
        "Neuropsychobiology, 9(4), 223-229.\n"
        "\n"
        "（综述推荐）\n"
        "Parasuraman, R., & Warm, J. S. (1995). Sustained attention in\n"
        "humans. In R. Parasuraman (Ed.), The Attentive Brain (pp. 3-32).\n"
        "MIT Press.\n"
        "\n"
        "关键内容摘要：\n"
        "• 奠定 RVP 作为持续注意测量工具的参数基础（速率/频率/序列设计）\n"
        "• 证明低目标频率（< 5%）是维持警觉任务有效性的必要条件\n"
        "• 明确 A' 而非简单命中率作为核心灵敏度指标的依据\n"
        "• 指出时间段分析（vigilance decrement）是任务独特价值所在\n"
        "• 强调正式阶段无反馈对保持注意疲劳自然衰减曲线的重要性"
    ),
]

ws.column_dimensions["K"].width = 64
for i, val in enumerate(rvp, 1):
    c = ws.cell(row=i, column=col)
    c.value = val
    c.font = body_font
    c.border = border
    c.alignment = wrap_top if i >= 3 else wrap_center

wb.save(path)
print("RVP done -> col K")
