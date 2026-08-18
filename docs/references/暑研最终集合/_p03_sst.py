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

col = 4  # D列

sst = [
    # 1 测评名称
    "Stop Signal Task",
    # 2 显示名称
    "紧急制动",
    # 3 游戏说明
    "测量个体在启动运动反应后将其中止的能力（即动作抑制速度），是评估执行控制与冲动性的经典工具。与 Go/No-Go 不同，停止信号在反应已启动后才出现，难度更高。",
    # 4 规则说明
    "屏幕上出现方向箭头（左/右），请尽快按对应方向键。但若随后听到一声提示音（停止信号），请立刻停止不要按键。提示音出现的时机每次不同，越来越难。",
    # 5 基础固定参数
    (
        "【试次总数】256 试次（Go 192 次 / Stop 64 次，比例 75:25）\n"
        "【练习阶段】32 次练习（24 Go + 8 Stop），SSD 从固定 250 ms 开始\n"
        "【Go 刺激】左右方向箭头，屏幕中央呈现\n"
        "【停止信号】听觉音调（800 Hz，200 ms）或视觉闪光，需与 Go 刺激通道不同\n"
        "【Go 刺激呈现时间】1000 ms 或直到反应（whichever first）\n"
        "【刺激间隔 ITI】1000 ms 空屏（固定）\n"
        "【SSD 动态调整】采用 tracking 法：Stop 成功则 SSD +50 ms，失败则 -50 ms；\n"
        "   目标使 Stop 成功率收敛于 50%\n"
        "【分组结构】4 个 block，每 block 64 次，block 间休息\n"
        "依据：Logan et al. (1984); Verbruggen & Logan (2008); ABCD Study protocol"
    ),
    # 6 主要可调参数 C组
    (
        "① 初始停止信号延迟（Initial SSD）\n"
        "   C组推荐值：250 ms\n"
        "   依据：Verbruggen & Logan (2008)；成人平均 SSRT 约 200-250 ms，\n"
        "   初始 SSD=250 ms 可使首试次 Stop 成功率约 50%\n"
        "\n"
        "② SSD 步进量（tracking step）\n"
        "   C组推荐值：50 ms\n"
        "   依据：Logan et al. (1984) 经典阶梯法；步进过小收敛慢，过大估计噪声大\n"
        "\n"
        "③ Go 刺激最大呈现时间（Go deadline）\n"
        "   C组推荐值：1000 ms\n"
        "   依据：成人漏报率在 1000 ms 截止时可控制在 5% 以内\n"
        "\n"
        "④ 停止信号类型\n"
        "   C组推荐值：听觉音调（800 Hz，200 ms）\n"
        "   依据：听觉信号比视觉信号干扰主任务视觉通道更少，SSRT 估计更稳定\n"
        "   (Verbruggen & Logan, 2008)"
    ),
    # 7 有效性注意事项
    (
        "1. 必须使用动态 SSD tracking 法：固定 SSD 无法保证 50% Stop 成功率，\n"
        "   导致 SSRT 无法被 horse-race 模型有效估计\n"
        "2. Stop 成功率需收敛于 50%±10%：若偏离此范围，SSRT 估计偏差显著，数据无效\n"
        "3. 独立双赛道模型（horse-race model）假设前提：Go 与 Stop 过程相互独立，\n"
        "   被试不得预判 Stop 信号（防止速度换准确度）\n"
        "4. 检查 Go-RT on Stop trials 是否显著慢于 Pure Go-RT：若慢超过 50 ms，\n"
        "   说明被试在 Stop 试次中放慢策略，数据需标记\n"
        "5. 停止信号通道与 Go 通道分离：听觉 Stop + 视觉 Go 是最优组合\n"
        "6. 不可向被试强调停止任务：强调后被试会放慢 Go 反应来保证 Stop 成功，\n"
        "   破坏范式核心假设"
    ),
    # 8 关注结果指标
    (
        "① 停止信号反应时（SSRT，核心指标）\n"
        "   = 估计值，由 integration method 计算：\n"
        "   SSRT = Go-RT 分布第 50 百分位数 - 平均 SSD\n"
        "   SSRT 越短，抑制能力越强；正常成人参考值约 200-250 ms\n"
        "\n"
        "② 平均停止信号延迟（mean SSD）\n"
        "   反映任务收敛后被试的整体抑制速度水平\n"
        "\n"
        "③ Stop 成功率（P(respond|signal)的补集）\n"
        "   应收敛于 50%；偏离则 SSRT 估计失效\n"
        "\n"
        "④ Go 条件平均反应时（Go-RT mean 和 SD）\n"
        "\n"
        "⑤ Go 漏报率（Omission Rate）\n"
        "   应 < 10%，过高说明被试等待停止信号而非正常反应\n"
        "\n"
        "⑥（可选）ERP：N200 潜伏期与右侧下额回激活（fMRI/fNIRS）"
    ),
    # 9 参考文献
    (
        "Verbruggen, F., & Logan, G. D. (2008). Response inhibition in the\n"
        "stop-signal paradigm. Trends in Cognitive Sciences, 12(11), 418-424.\n"
        "\n"
        "关键内容摘要：\n"
        "• 系统综述停止信号范式的理论基础（horse-race 模型）与操作规范\n"
        "• 明确 dynamic tracking SSD 为估计 SSRT 的必要前提\n"
        "• 强调 Stop 成功率必须收敛于 50% 才能保证 SSRT 估计有效\n"
        "• 提示听觉停止信号优于视觉，减少通道干扰\n"
        "• 讨论被试速度换准确度策略对效度的威胁及检验方法"
    ),
]

ws.column_dimensions["D"].width = 64
for i, val in enumerate(sst, 1):
    c = ws.cell(row=i, column=col)
    c.value = val
    c.font = body_font
    c.border = border
    c.alignment = wrap_top if i >= 3 else wrap_center

wb.save(path)
print("Stop Signal Task done -> col D")
