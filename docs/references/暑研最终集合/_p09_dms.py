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

col = 10  # J列

dms = [
    "Delayed Matching to Sample (DMS)",
    "图形记忆",
    "测量短时视觉记忆的编码、保持与识别能力。通过在样本刺激消失后设置不同长度的延迟期，系统性地考察记忆随时间衰减的规律，是评估颞叶与海马记忆功能的经典工具。",
    "屏幕中央先呈现一个目标图形（样本），消失后出现短暂空白期，随后屏幕下方出现 4 个备选图形。请找出与刚才看到的目标图形完全一致的那一个并点击。",
    # 5 基础固定参数
    (
        "【刺激类型】抽象彩色图形（颜色 x 形状 x 填充的组合，CANTAB 标准集）\n"
        "【试次总数】96 试次（每种延迟条件各 24 次）\n"
        "【延迟条件】4 个级别：0 s（同时匹配）/ 4 s / 12 s / 0 s（重复，末尾校验）\n"
        "【样本呈现时间】4500 ms\n"
        "【干扰刺激数量】3 个干扰项 + 1 个目标，共 4 个备选\n"
        "【干扰项设计】相似度不同：同形异色 / 同色异形 / 全异（3 种干扰难度）\n"
        "【练习阶段】8 次练习（0 s 延迟，熟悉界面）\n"
        "【试次间隔 ITI】1000 ms 空屏\n"
        "【无时间限制】测试阶段不设响应截止时间（自定步调）\n"
        "依据：Sahakian et al. (1988, Brain); CANTAB 标准手册"
    ),
    # 6 主要可调参数 C组
    (
        "① 延迟时间组合\n"
        "   C组推荐值：0 s / 4 s / 12 s（三级延迟）\n"
        "   依据：Sahakian et al. (1988) 原版参数；3 种延迟可绘制记忆衰减曲线，\n"
        "   12 s 延迟已超过视觉短时记忆缓冲区，有效测量巩固过程\n"
        "\n"
        "② 样本呈现时间\n"
        "   C组推荐值：4500 ms\n"
        "   依据：足以完成视觉编码且不诱导语义加工策略\n"
        "\n"
        "③ 干扰项相似度\n"
        "   C组推荐值：混合（包含高/中/低相似度干扰项）\n"
        "   依据：混合相似度可同时评估感知辨别力与记忆精度\n"
        "\n"
        "④ 每种延迟条件的试次数\n"
        "   C组推荐值：各延迟 24 次（总计 72 次正式试次）\n"
        "   依据：每条件 24 次可达到可靠的准确率估计（SE < 5%）"
    ),
    # 7 有效性注意事项
    (
        "1. 干扰项与目标的相似度设计是效度核心：若干扰项过于明显，任务退化为\n"
        "   简单视觉辨别；需确保干扰项在至少一个维度（颜色/形状）上与目标相似\n"
        "2. 延迟期活动控制：延迟期间需呈现中性注视点而非空白屏，\n"
        "   避免被试主动复述（verbal rehearsal）策略干扰纯视觉记忆测量\n"
        "3. 零延迟条件作为基线：0 s 条件测量纯视觉辨别能力，\n"
        "   记忆效应 = 各延迟条件准确率 - 0 s 基线准确率\n"
        "4. 刺激新颖性：正式测试中同一图形不应重复出现，避免跨试次的再认\n"
        "5. 排除语义编码策略：刺激必须为纯抽象图形，若使用物体图片，\n"
        "   被试可能通过语言标签而非视觉记忆完成任务\n"
        "6. 个体视力：需确保被试矫正视力正常，图形辨别不受视觉模糊干扰"
    ),
    # 8 关注结果指标
    (
        "① 各延迟条件准确率（核心指标）\n"
        "   分别报告 0 s / 4 s / 12 s 的正确率，绘制记忆衰减曲线\n"
        "\n"
        "② 记忆衰减指数（Forgetting Rate）\n"
        "   = Accuracy(0 s) - Accuracy(12 s)；越大表示记忆越快衰减\n"
        "\n"
        "③ 总正确率（Overall Accuracy）\n"
        "\n"
        "④ 平均反应时（RT 各延迟条件）\n"
        "   延迟越长 RT 通常越慢，反映记忆提取难度\n"
        "\n"
        "⑤ 干扰类型错误分析\n"
        "   区分被试在高相似度 vs 低相似度干扰项上的错误率，\n"
        "   高相似度错误多说明感知辨别力下降"
    ),
    # 9 参考文献
    (
        "Sahakian, B. J., Morris, R. G., Evenden, J. L., Heald, A.,\n"
        "Levy, R., Philpot, M., & Robbins, T. W. (1988). A comparative\n"
        "study of visuospatial memory and learning in Alzheimer-type\n"
        "dementia and Parkinson's disease. Brain, 111(3), 695-718.\n"
        "\n"
        "关键内容摘要：\n"
        "• 首次建立 DMS 并验证其对颞叶/海马型记忆损害的特异性\n"
        "• 明确零延迟条件作为视觉辨别基线的必要性\n"
        "• 描述干扰项相似度梯度设计方法及其对测试灵敏度的影响\n"
        "• 提供正常对照组的各延迟准确率参考范围\n"
        "• 证明延迟期语义编码抑制对纯视觉记忆测量的重要性"
    ),
]

ws.column_dimensions["J"].width = 64
for i, val in enumerate(dms, 1):
    c = ws.cell(row=i, column=col)
    c.value = val
    c.font = body_font
    c.border = border
    c.alignment = wrap_top if i >= 3 else wrap_center

wb.save(path)
print("DMS done -> col J")
