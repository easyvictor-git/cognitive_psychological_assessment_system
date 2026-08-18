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

col = 17  # Q列

rt = [
    "Reaction Time Task (RTT)",
    "反应速度测试",
    "测量基础感知-运动反应速度，不涉及复杂认知加工。作为认知测试管线中的基线任务，用于提取个体纯运动反应延迟，在后续高级认知任务（如 Stroop、N-Back）分析中可将基础运动成分从认知信号中剔除。",
    "屏幕中央会出现一个圆圈。当圆圈从灰色变成黄色时，请尽快按下空格键（或屏幕中央）。注意：必须等颜色变化后再按，提前按下会记为错误。",
    # 5 基础固定参数
    (
        "【任务类型】简单反应时（Simple RT）：单一刺激-单一反应\n"
        "   可选含选择反应时（Choice RT）：2 色对应 2 键\n"
        "【总试次】简单 RT：60 次；选择 RT：80 次\n"
        "【前期准备期（foreperiod）】随机 1000-3000 ms（均匀随机，防止预期）\n"
        "【目标刺激持续时间】直到被试反应或最大 2000 ms（超时记为遗漏）\n"
        "【刺激间隔 ITI】1000 ms 空屏（反应后）\n"
        "【练习阶段】10 次练习，确认被试理解等待变色\n"
        "【预警刺激】注视点 (+) 在变色前 500-1500 ms 出现（可选）\n"
        "【假阳性处理】前期准备期内提前按键记为抢答（False Start），\n"
        "   连续 3 次抢答暂停并重新讲解规则\n"
        "依据：Donders (1969/1868 translation); Luce (1986, Response Times)"
    ),
    # 6 主要可调参数 C组
    (
        "① 前期准备期时长范围（foreperiod）\n"
        "   C组推荐值：1000-3000 ms 均匀随机\n"
        "   依据：随机 foreperiod 防止时间预期，确保测量的是真实感知-运动速度\n"
        "   (Luce, 1986)；固定 foreperiod 会使 RT 缩短约 30-50 ms\n"
        "\n"
        "② 任务类型（简单 RT vs 选择 RT）\n"
        "   C组推荐值：两者均测（简单 RT 60 次 + 选择 RT 80 次）\n"
        "   依据：简单 RT 提供纯运动延迟基线；选择 RT 提供认知决策成分基线；\n"
        "   两者之差（Hick-Donders 差值）是纯认知加工时间的估计\n"
        "\n"
        "③ 目标刺激颜色变化幅度\n"
        "   C组推荐值：灰色(#808080) -> 黄色(#FFFF00)（高对比度变化）\n"
        "   依据：高对比度确保物理感知时间最小，不引入额外视觉搜索成分\n"
        "\n"
        "④ 总试次数\n"
        "   C组推荐值：简单 RT 60 次（稳定估计均值和标准差的最低要求）\n"
        "   依据：Ratcliff (1993) 建议至少 40-50 次以获得稳定 RT 分布估计"
    ),
    # 7 有效性注意事项
    (
        "1. 随机 foreperiod 不可省略：固定 foreperiod 下被试会预测刺激出现时机，\n"
        "   RT 缩短反映时间预期而非纯感知-运动速度\n"
        "2. 抢答剔除标准：< 100 ms 的反应视为抢答（运动系统反应时下限），\n"
        "   应在分析前剔除；> 1000 ms 为反应过慢，同样标记\n"
        "3. 作为基线任务的施测时机：应在认知任务组合中最先或最后施测，\n"
        "   避免认知疲劳污染基础运动反应\n"
        "4. 警觉水平影响：睡眠剥夺、咖啡因、镇静药物会显著改变简单 RT，\n"
        "   记录施测时间和被试状态\n"
        "5. 设备延迟校准：屏幕刷新率和输入设备延迟会系统性影响 RT 测量，\n"
        "   需在实验前校准并在报告中说明（通常 10-20 ms 设备延迟）\n"
        "6. 简单 RT 用于后处理：将每个被试的简单 RT 均值作为基础运动延迟，\n"
        "   在 Stroop/N-Back 等任务 RT 分析中扣除"
    ),
    # 8 关注结果指标
    (
        "① 简单 RT 均值（核心基线指标）\n"
        "   正常成人参考值：约 200-250 ms；女性通常快约 10-15 ms\n"
        "\n"
        "② 简单 RT 标准差（RT 变异性）\n"
        "   SD 越大表示反应一致性越差；疲劳、注意涣散时 SD 显著升高\n"
        "\n"
        "③ 选择 RT 均值（若施测选择版本）\n"
        "   正常成人参考值：约 350-450 ms（含认知决策成分）\n"
        "\n"
        "④ Hick-Donders 效应\n"
        "   = 选择 RT - 简单 RT；纯认知决策时间估计，约 100-200 ms\n"
        "\n"
        "⑤ 抢答率（False Start Rate）\n"
        "   反映冲动性；正常成人 < 5%\n"
        "\n"
        "⑥ 遗漏率（Miss Rate）：超时未反应比例，反映警觉水平"
    ),
    # 9 参考文献
    (
        "Luce, R. D. (1986). Response Times: Their Role in Inferring\n"
        "Elementary Mental Organization. Oxford University Press.\n"
        "\n"
        "关键内容摘要：\n"
        "• 系统综述反应时测量的方法论基础，覆盖简单 RT 到选择 RT\n"
        "• 明确随机 foreperiod 设计对防止时间预期效应的必要性\n"
        "• 讨论 RT 异常值剔除标准（< 100 ms 为抢答下限）\n"
        "• 阐述 Ex-Gaussian 分布在 RT 数据建模中的优势\n"
        "• 为 RT 作为高级认知任务基线扣除提供理论框架"
    ),
]

ws.column_dimensions["Q"].width = 64
for i, val in enumerate(rt, 1):
    c = ws.cell(row=i, column=col)
    c.value = val
    c.font = body_font
    c.border = border
    c.alignment = wrap_top if i >= 3 else wrap_center

wb.save(path)
print("RT done -> col Q")
