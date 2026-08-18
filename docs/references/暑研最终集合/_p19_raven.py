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

col = 20  # T列

raven = [
    "Raven's Progressive Matrices (RPM)",
    "图形推理",
    "测量抽象推理和流体智力（Gf），要求被试识别视觉矩阵中的规律并选出缺失部分。不依赖语言和文化背景，是最广泛使用的非语言智力测量工具。与前极皮层（BA10）及顶叶的跨频带同步高度相关，是高阶认知整合的经典诱发范式。",
    "屏幕上显示一个由图案组成的矩阵（如 3x3 方格），右下角缺少一个图案。请从下方 6-8 个选项中选出最符合矩阵规律的那一个。",
    # 5 基础固定参数
    (
        "【版本】标准渐进矩阵（SPM）：60 题（5 组 A-E，每组 12 题，由易到难）\n"
        "   或高级渐进矩阵（APM）：36 题（用于高智力水平人群）\n"
        "【矩阵尺寸】3x3 阵列（标准版）\n"
        "【选项数量】6 个（A-E 组）或 8 个（APM 组）\n"
        "【施测方式】不限时（标准版）或限时（研究版，通常 20-40 分钟）\n"
        "【试题顺序】固定顺序，从简单到复杂（不可打乱）\n"
        "【练习阶段】A 组前 3 题作为练习，确认被试理解矩阵规律\n"
        "【反馈】标准版无即时反馈（事后计分）\n"
        "【分组结构】可分 2-3 次施测，每次完成 20-30 题（疲劳控制）\n"
        "依据：Raven (1938); Raven, Court & Raven (1998) 手册"
    ),
    # 6 主要可调参数 C组
    (
        "① 版本选择（SPM vs APM）\n"
        "   C组推荐值：SPM（标准版）完整 60 题\n"
        "   对高教育水平被试（大学及以上）推荐 APM 36 题以避免天花板效应\n"
        "   依据：Raven et al. (1998) 版本选择指南\n"
        "\n"
        "② 时间限制\n"
        "   C组推荐值：不限时（自定步调）\n"
        "   若研究需控制时间：SPM 推荐 20 分钟限时版；APM 推荐 40 分钟\n"
        "   依据：限时版与不限时版测量的构念有差异，需在论文中注明\n"
        "\n"
        "③ 数字化版本的选项呈现方式\n"
        "   C组推荐值：6-8 个选项随机分布于屏幕下方，大小一致\n"
        "   依据：选项位置固定会产生位置偏向，需随机化\n"
        "\n"
        "④ 题目难度级别（施测题目范围）\n"
        "   C组推荐值：A-E 全部 5 组（60 题），确保涵盖从易到极难的完整范围\n"
        "   依据：仅施测部分组别会截断个体差异分布"
    ),
    # 7 有效性注意事项
    (
        "1. 试题顺序必须从易到难固定呈现：瑞文矩阵的题目难度经过精心校准，\n"
        "   随机顺序会破坏难度梯度，影响测量精度和常模适用性\n"
        "2. 天花板效应管理：对受教育程度高的青年群体（尤其大学生），\n"
        "   SPM 正确率可达 95% 以上，需换用 APM；若只有 SPM，\n"
        "   至少保留 E 组高难度题目的分析\n"
        "3. 文化无关性的限制：虽然设计为文化无关，但不同文化群体在 SPM 上仍存在\n"
        "   系统性差异（Flynn 效应）；使用本地化常模进行解释\n"
        "4. 数字化版本的等值性：电子版与纸版 SPM 相关性约 r=0.80-0.90，\n"
        "   不可直接使用纸版常模解释电子版分数；需使用数字化版本的独立常模\n"
        "5. 测试顺序效应：瑞文矩阵对疲劳高度敏感，建议在认知测试组合中\n"
        "   安排在较早位置（非最末）\n"
        "6. 猜测策略：选项数过少时（如 4 选 1）被试猜测收益高；\n"
        "   维持 6-8 选项可有效压低猜测基线"
    ),
    # 8 关注结果指标
    (
        "① 总正确题数（Total Score，核心指标）\n"
        "   SPM：0-60 分；APM：0-36 分\n"
        "   使用年龄对应常模转换为百分位数\n"
        "\n"
        "② 各组得分（A/B/C/D/E 组分别得分）\n"
        "   各组代表不同复杂度的推理规律；\n"
        "   D/E 组得分对高级认知最敏感\n"
        "\n"
        "③ 平均每题解题时间（Total Time / 60）\n"
        "   反映推理效率；与前极皮层激活相关\n"
        "\n"
        "④ 百分位数排名（依据年龄+教育程度常模）\n"
        "\n"
        "⑤ 错误模式分析\n"
        "   系统性错误（如总选同一位置选项）vs 随机错误，\n"
        "   系统性错误可能提示特定推理子策略缺陷\n"
        "\n"
        "⑥（EEG/fNIRS 推荐）前额极与顶叶之间的 Theta-Gamma 耦合强度，\n"
        "   是高阶逻辑规则整合的特征神经信号"
    ),
    # 9 参考文献
    (
        "Raven, J., Raven, J. C., & Court, J. H. (1998). Manual for\n"
        "Raven's Progressive Matrices and Vocabulary Scales.\n"
        "Harcourt Assessment, San Antonio, TX.\n"
        "\n"
        "关键内容摘要：\n"
        "• 瑞文矩阵官方标准化手册，提供 SPM/APM/CPM 的施测规范\n"
        "• 包含 5-65 岁分年龄组常模（国际多中心数据）\n"
        "• 明确版本选择（SPM vs APM）的适用人群标准\n"
        "• 讨论数字化版本的等值性校准方法\n"
        "• 提供天花板效应评估和 Flynn 效应校正建议"
    ),
]

ws.column_dimensions["T"].width = 64
for i, val in enumerate(raven, 1):
    c = ws.cell(row=i, column=col)
    c.value = val
    c.font = body_font
    c.border = border
    c.alignment = wrap_top if i >= 3 else wrap_center

wb.save(path)
print("Raven done -> col T")
