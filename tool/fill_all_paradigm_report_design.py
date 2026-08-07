from pathlib import Path

from openpyxl import load_workbook
from openpyxl.comments import Comment
from openpyxl.styles import Alignment, Border, Font, PatternFill, Side


DOCS = Path("docs")
SOURCE_CANDIDATES = [
    DOCS / "范式报告参数设计表_SST更新版.xlsx",
    DOCS / "范式报告参数设计表.xlsx",
]
source_path = next((path for path in SOURCE_CANDIDATES if path.exists()), None)
if source_path is None:
    raise FileNotFoundError("未找到范式报告参数设计表")

output_path = DOCS / "范式报告参数设计表_完整版.xlsx"
wb = load_workbook(source_path)
ws = wb["范式报告参数设计"]


def radar(frontend: str, indicator: str, calculation: str, support: str) -> str:
    return (
        f"前端名称：{frontend}\n"
        f"指标名称：{indicator}\n"
        f"计算与方向：{calculation}\n"
        f"实现状态：{support}"
    )


designs = {
    "Stroop": [
        radar("干扰抑制", "Stroop RT 干扰效应", "正确试次 RT 中位数：不一致−一致；越小越好。", "原始 trial 可派生；需排除错误与漏答。"),
        radar("冲突准确", "准确率干扰效应", "一致准确率−不一致准确率；越小越好。", "原始 trial 可派生；漏答计错。"),
        radar("反应速度", "正确反应时中位数", "全部正式正确试次 RT 中位数；越短越好。", "现有数据支持派生。"),
        radar("反应稳定", "反应时个体内变异", "MAD/median 或 CV；越低越好。", "现有数据支持派生。"),
        radar("综合效率", "Inverse Efficiency Score", "正确 RT 均值÷总体准确率；越低越好。", "可派生；准确率过低时不评分。"),
        "条件表现图\n图型：分组柱线组合图\nX：一致/不一致；左Y：正确RT中位数及CI；右Y：准确率\n用途：同时呈现速度与正确性的 Stroop 代价。",
        "过程稳定图\n图型：试次散点＋滚动中位线\nX：正式试次/Block；Y：RT；颜色：条件；错误/漏答单独标记\n用途：识别学习、疲劳和异常试次。",
        "N450 冲突效应前额分布\n条件：不一致正确−一致正确；窗口：350–550 ms\n通道：Fz 为主，F3/F4 辅助；预期差值更负\n限制：5导仅能描述前额分布。",
        "首选 ERP：N450\n刺激锁定；不一致正确 vs 一致正确；Fz主图\nEpoch：−200～800 ms；基线：−200～0 ms\n指标：350–550 ms均幅、50%面积潜伏期；不做条件内归一化。",
        "额中 Theta 冲突热条\n锁时：色词 onset；不一致正确−一致正确\n频段：4–8 Hz；重点：200–600 ms；基线：−600～−200 ms\n展示：Fz dB差值；建议提取窗 −1000～1200 ms。",
    ],
    "Go/No-Go": [
        radar("抑制控制", "No-Go 正确拒绝率", "正确拒绝/No-Go试次；越高越好。", "现有数据支持。"),
        radar("执行可靠", "Go 命中率", "有效Go反应/Go试次；越高越好。", "现有数据支持；漏答计错。"),
        radar("辨别能力", "信号检测 d′", "Z(Go命中率)−Z(No-Go虚报率)；越高越好。", "需派生；极端比例用0.5校正。"),
        radar("反应速度", "Go正确反应时中位数", "正确Go试次 RT 中位数；越短越好。", "现有数据支持派生。"),
        radar("持续稳定", "Go反应时变异", "MAD/median 或 CV；越低越好。", "现有数据支持派生。"),
        "反应结局图\n图型：100%堆叠柱图\nX：Go/No-Go；Y：试次比例\nGo分命中/遗漏，No-Go分正确拒绝/冲动错误。",
        "抑制负荷图\n图型：双轴折线图\nX：No-Go比例或时间窗；左Y：虚报率；右Y：Go RT中位数\n固定比例时按等长试次窗口展示。",
        "NoGo N2/P3 前额分布\n条件：正确拒绝No-Go−正确Go\nN2：200–350 ms负向；P3：300–500 ms正向；Fz主导\n说明：成分同时受稀有性与冲突影响。",
        "首选 ERP：NoGo-P3\n刺激锁定；正确拒绝No-Go vs 正确Go；Fz\nEpoch：−200～800 ms；基线：−200～0 ms\n报告N2/P3窗口均幅与面积潜伏期，并检查前序试次构成。",
        "NoGo Theta/Delta 热条\n锁时：刺激 onset；No-Go正确拒绝−正确Go\nTheta 4–8 Hz、Delta 1–4 Hz；200–600 ms\n基线：−600～−200 ms；Fz显示dB差值。",
    ],
    "Flanker": [
        radar("冲突抑制", "Flanker RT干扰效应", "正确试次：不一致−一致 RT中位数；越小越好。", "原始数据可派生；需排除错误。"),
        radar("抗干扰准确", "准确率干扰效应", "一致准确率−不一致准确率；越小越好。", "可派生；漏答计错。"),
        radar("选择准确", "目标反应准确率", "正式正确数/全部正式数；越高越好。", "现有数据支持。"),
        radar("反应速度", "正确反应时中位数", "全部正式正确试次 RT中位数；越短越好。", "现有数据支持派生。"),
        radar("反应稳定", "反应时个体内变异", "MAD/median 或 CV；越低越好。", "现有数据支持派生。"),
        "条件效应图\n图型：分组柱线组合图\nX：一致/不一致；左Y：正确RT中位数及CI；右Y：准确率\n用途：呈现速度—准确双重冲突代价。",
        "干扰趋势图\n图型：折线图\nX：Block/试次窗口；Y：RT干扰效应与准确率干扰效应\n若存在多前期时长，可按 fixation/前期时长分组。",
        "冲突 N2 前额分布\n条件：不一致正确−一致正确；窗口：200–350 ms\n通道：Fz主导，F3/F4辅助；预期差值更负\n限制：缺少FCz/Cz及后部导联。",
        "首选 ERP：N2\n刺激锁定；不一致正确 vs 一致正确；Fz\nEpoch：−200～800 ms；基线：−200～0 ms\n指标：200–350 ms均幅与面积潜伏期；不做峰值对齐。",
        "额中 Theta 冲突热条\n锁时：箭头阵列 onset；不一致正确−一致正确\n频段：4–8 Hz；重点：150–600 ms；基线：−600～−200 ms\n展示：Fz单条件dB及差值。",
    ],
    "WCST": [
        radar("规则达成", "完成类别数", "达到连续正确阈值的类别数；越高越好。", "现有计数需排除练习，不能直接套标准WCST常模。"),
        radar("转换灵活", "固着错误率", "固着错误/正式反应数；越低越好。", "需按明确规则重算；当前定义为简化版。"),
        radar("概念形成", "首类别完成试次数", "完成首个类别所需试次；越少越好。", "顺序数据可派生。"),
        radar("定势维持", "Failure to Maintain Set", "连续正确≥5后、完成类别前出错次数；越低越好。", "需由顺序 trial 派生。"),
        radar("学习效率", "非固着错误率", "非固着错误/正式反应数；越低越好。", "可派生，但受固着错误定义影响。"),
        "规则学习轨迹\n图型：试次序列状态带\nX：正式试次；Y：正确/错误；颜色：推定规则/类别\n标记固着错误与类别完成；需校正规则边界标签。",
        "错误结构图\n图型：分阶段堆叠柱＋RT点线\nX：类别阶段；左Y：固着/非固着错误率；右Y：正确RT中位数\n用途：区分转换困难与一般学习错误。",
        "反馈相关负波 FRN 前额分布\n条件：负反馈−正反馈；反馈后250–350 ms\n通道：Fz/F3/F4；可附350–550 ms P300\n需新增/校准独立 feedback onset。",
        "首选 ERP：FRN\n反馈锁定；负反馈 vs 正反馈；Fz\nEpoch：−200～1000 ms；基线：−200～0 ms\n报告250–350 ms FRN及350–550 ms P300；按错误类型分层。",
        "反馈 Theta 热条\n锁时：feedback onset；负反馈−正反馈\n频段：4–7 Hz；重点：200–700 ms；基线：−600～−200 ms\n当前若仅response onset，只能作为探索性近似。",
    ],
    "N-back": [
        radar("更新能力", "N-back d′", "Z(命中率)−Z(虚报率)；越高越好。", "现有字段可派生；极端比例需校正。"),
        radar("目标识别", "目标命中率", "目标有反应数/目标数；越高越好。", "现有数据支持。"),
        radar("抗干扰", "正确拒绝率", "非目标未反应数/非目标数；越高越好。", "现有数据支持。"),
        radar("反应速度", "正确目标RT中位数", "正式正确目标试次 RT中位数；越短越好。", "现有数据支持派生。"),
        radar("负荷耐受", "N负荷 d′斜率", "d′随N水平增加的下降幅度；下降越小越好。", "至少两个N水平时可派生。"),
        "负荷表现图\n图型：折线＋点图\nX：N水平；左Y：d′；右Y：命中率/虚报率；系列：Block\n用途：观察负荷上升后的辨别力变化。",
        "反应时分布图\n图型：箱线/小提琴图\nX：N水平；Y：正确目标RT；系列：Block\n叠加中位数、IQR及准确率，识别速度—准确权衡。",
        "P3/负荷效应前额分布\n条件：target−non-target；并比较高负荷−低负荷\n窗口：300–600 ms；Fz主通道，F3/F4辅助\n限制：经典后顶P3无法由5导覆盖。",
        "首选 ERP：目标 P3\n刺激锁定；target vs non-target，按N水平叠加；Fz\nEpoch：−200～800 ms；基线：−200～0 ms\n指标：300–600 ms均幅、50%面积潜伏期。",
        "工作记忆 Theta/Alpha 热条\n锁时：stimulus onset；高负荷−低负荷、target−non-target\nTheta 4–7 Hz、Alpha 8–12 Hz；−0.5～1.5 s\n基线：−0.4～−0.1 s；Fz及F3/F4均值dB。",
    ],
    "SWM": [
        radar("位置记忆", "SWM Between Errors", "重复点击曾找到代币的箱子；按负荷校正后越低越好。", "现有betweenErrors/touches支持。"),
        radar("搜索监控", "SWM Within Errors", "同轮重复点击已确认空箱；越低越好。", "现有数据支持。"),
        radar("搜索策略", "CANTAB SWM Strategy", "各轮搜索首箱一致性；越低越好。", "需按标准定义重算；当前strategyScore口径不同。"),
        radar("搜索效率", "Excess Touch Ratio", "(总点击−理论最少点击)/总点击；越低越好。", "现有touches/tokens可派生。"),
        radar("完成效能", "完成校正搜索率", "完成率×找到代币数/分钟；越高越好。", "现有完成、超时、时长字段可派生。"),
        "负荷错误图\n图型：堆叠柱＋折线\nX：boxCount；Y：平均错误数；堆叠：within/between；折线：完成率\n用途：观察容量增加后的错误类型变化。",
        "触摸序列轨迹\n图型：序列点阵图\nX：点击序号/相对时间；Y：boxIndex；颜色：空箱/代币/within/between\n用途：识别重复搜索、固定起点和策略崩溃。",
        "搜索显示锁定 N2/P3 探索分布\n条件：高负荷箱数−低负荷箱数\nN2：200–350 ms；P3/慢波：350–700 ms；Fz/F3/F4\n任务特异ERP证据较弱，视觉复杂度与负荷混杂。",
        "首选 ERP：负荷相关前额慢波\n锁时：search display onset；高负荷 vs 低负荷；Fz\nEpoch：−200～900 ms；基线：−200～0 ms\n使用预定义窗口均幅，并剔除过早点击试次。",
        "搜索负荷 Theta/Alpha 热条\n锁时：每轮搜索 onset；高负荷−低负荷\nTheta 4–7 Hz、Alpha 8–12 Hz；−0.5～1.5 s\n基线：−0.4～−0.1 s；Fz dB热条并标记首次触摸。",
    ],
    "PAL": [
        radar("一次记住", "PAL First Attempt Memory Score", "各阶段首轮首次回忆正确数/可回忆数；越高越好。", "需可靠记录attemptIndex后派生。"),
        radar("配对准确", "Recall Accuracy", "正确回忆/全部正式回忆；漏答计错；越高越好。", "现有数据可派生，需修正漏答口径。"),
        radar("学习效率", "Trials to Stage Mastery", "达到整阶段全对所需学习轮数；越少越好。", "需实现stage-attempt分组。"),
        radar("记忆容量", "Pair-load Accuracy Slope", "准确率随pairCount增加的下降；下降越小越好。", "现有数据支持派生。"),
        radar("回忆速度", "正确回忆RT中位数", "正确回忆的响应时中位数；越短越好。", "现有数据支持派生。"),
        "学习曲线\n图型：折线图\nX：stage attempt；Y：回忆正确率；系列：pairCount\n标记首次全对轮次，区分一次编码和重学获益。",
        "位置混淆图\n图型：热图\nX：correctBoxIndex；Y：selectedBoxIndex；分面：pairCount\n单元格为选择比例，漏答单列。",
        "编码后续记忆效应前额分布\n锁时：encoding box onset；随后正确−随后错误\nP3：450–650 ms；慢波：1000–1600 ms；Fz/F3/F4\n限制：缺少顶颞导联，属于前额探索。",
        "首选 ERP：回忆 P3\n锁时：recall onset；正确 vs 错误/漏答；Fz及F3/F4均值\nEpoch：−200～1000 ms；基线：−200～0 ms\n报告300–600 ms P3及600–900 ms慢波；错误不足时不输出。",
        "编码 Theta/Alpha 后续记忆热条\n锁时：encoding box onset；随后正确−错误，按负荷分层\nTheta 4–7 Hz、Alpha 8–12 Hz；−0.5～2.0 s\n基线：−0.4～−0.1 s；Fz/F3 dB热条。",
    ],
    "DMS": [
        radar("识别准确", "DMS Percent Correct All Delays", "正确数/全部正式试次；漏答计错；越高越好。", "现有数据支持派生。"),
        radar("记忆保持", "Delay Retention Index", "0秒准确率−长延迟准确率；衰减越小越好。", "现有delay字段可派生。"),
        radar("辨别能力", "Match/Non-match d′", "Z(match命中)−Z(non-match虚报)；越高越好。", "现有字段可派生。"),
        radar("判断速度", "正确测试RT中位数", "正确试次 test onset→response 中位数；越短越好。", "现有数据支持派生。"),
        radar("错误恢复", "错误后正确概率", "1−P(当前错误|前一试错误)；越高越好。", "可派生；排除跨Block。"),
        "延迟保持曲线\n图型：折线图\nX：delaySec；Y：正确率；系列：match/non-match\n按难度分面，呈现延迟衰减和条件偏倚。",
        "延迟反应时图\n图型：箱线/小提琴图\nX：delaySec；Y：正确RT；系列：match/non-match\n叠加错误率，观察保持时长导致的决策减慢。",
        "测试刺激 P3 匹配效应前额分布\n锁时：test onset；non-match−match；按长延迟−0秒分层\n窗口：300–600 ms；Fz/F3/F4\n限制：经典后部P3无法覆盖。",
        "首选 ERP：匹配 P3\n锁时：test onset；match vs non-match；Fz\nEpoch：−200～800 ms；基线：−200～0 ms\n报告300–600 ms均幅及面积潜伏期；检查反应电位重叠。",
        "保持期 Theta/Alpha 热条\n锁时：sample offset；长延迟 vs 短延迟\nTheta 4–7 Hz、Alpha 8–12 Hz；显示共同0～4 s保持窗\n基线取sample onset前−500～−200 ms；Fz/F3/F4平均dB。",
    ],
    "RVP": [
        radar("辨别能力", "RVP A′", "按非参数A′分段公式计算；0.5为机会，越高越好。", "需重写当前近似公式并定义非目标机会数。"),
        radar("目标捕获", "Target Hit Rate", "hit/(hit+miss)；越高越好。", "当前数据直接支持。"),
        radar("反应抑制", "False-Alarm Probability", "FA/非目标机会；越低越好。", "FA已有，需建立正确分母。"),
        radar("加工速度", "正确检测RT中位数", "正式命中 RT中位数；越短越好。", "现有数据支持派生。"),
        radar("注意稳定", "Reaction-Time Variability", "命中RT的MAD/median或CV；越低越好。", "可派生；命中太少时标不可靠。"),
        "分段警觉曲线\n图型：折线图\nX：数字流时间四分位；Y：命中率；系列：Block/SOA\n同步标注漏报率和FA，展示 vigilance decrement。",
        "速度—稳定性图\n图型：箱线/小提琴图\nX：Block/时间四分位；Y：正确RT；系列：SOA\n指标：median、IQR、P90。",
        "目标 P3 前额残余分布\n条件：目标第三位−匹配非目标；窗口：250–600 ms\n通道：Fz/F3/F4；经典Pz/Cz无法覆盖\n需新增全部非目标 onset；属于CPT外推。",
        "首选 ERP：目标 P3\n锁时：目标第三位 vs 匹配非目标；Fz\nEpoch：−200～800 ms；基线：−100～0 ms\n报告250–600 ms均幅及面积潜伏期；按Block/SOA匹配。",
        "目标 Theta/Delta 热条\n锁时：第三位数字；目标−匹配非目标\nTheta 4–7 Hz、Delta 1–3 Hz；−0.2～0.8 s\n基线：−0.2～−0.05 s；需新增非目标事件。",
    ],
    "MOT": [
        radar("追踪准确", "Selection F1 Score", "2×precision×recall/(precision+recall)；越高越好。", "当前accuracy实际为F1，应更名。"),
        radar("目标找回", "Target Recall", "correctCount/targetLoad；越高越好。", "现有字段支持派生。"),
        radar("选择精度", "Target Selection Precision", "correctCount/选择数；越高越好。", "现有数据支持派生。"),
        radar("确认速度", "追踪后选择潜伏期", "motion offset→confirm onset 中位RT；越短越好。", "现有RT支持，需按负荷分层。"),
        radar("负荷韧性", "Tracking Load Slope", "F1随targetLoad增加的下降斜率；下降越小越好。", "至少3个负荷级时可派生。"),
        "负荷绩效曲线\n图型：双轴折线图\nX：目标负荷2–5；左Y：F1/Recall；右Y：RT中位数\n用途：定位容量拐点与速度—准确权衡。",
        "逐试表现图\n图型：气泡散点图\nX：trialIndex；Y：F1；颜色：targetLoad；气泡：RT\n标记漏选/误选，展示疲劳和高负荷波动。",
        "运动期前额慢波探索分布\n条件：高负荷−低负荷；motion onset后300–1500 ms\n通道：F3/Fz/F4\n经典N2pc/CDA需后部侧化导联，本设备不支持。",
        "首选 ERP：提示锁定负荷慢波\n锁时：cue onset；高负荷 vs 低负荷；Fz及F3/F4均值\nEpoch：−200～2500 ms；基线：−200～0 ms\n比较300–800及800–1800 ms均幅；标记motion onset。",
        "追踪负荷时频热条\n锁时：motion onset；高负荷−低负荷\nTheta 4–7、Alpha 8–12、Beta 13–30 Hz；−1～8 s\n基线：cue前−0.5～−0.1 s；分0–2/2–5/5–8 s展示。",
    ],
    "Dot-Probe": [
        radar("偏向方向", "Traditional Attention-Bias Score", "RT非一致−RT一致；正=趋向、负=回避，不按越高越好。", "建议用正确试次中位数及置信区间。"),
        radar("定位准确", "Probe Localization Accuracy", "正确/全部正式试次；越高越好。", "现有数据支持。"),
        radar("反应速度", "Correct Probe RT", "正确非漏答试次RT中位数；越短越好。", "现有数据支持派生。"),
        radar("注意稳定", "Probe RT Variability", "MAD/median；越低越好。", "现有数据支持派生。"),
        radar("漏答控制", "Omission Rate", "漏答/正式试次；越低越好。", "现有isMiss支持。"),
        "条件对比图\n图型：分组点图/柱线图\nX：一致/非一致；Y：RT中位数；系列：刺激时长/Block\n附准确率与bootstrap CI；提示个体偏向分信度有限。",
        "偏向时间进程\n图型：滚动折线图\nX：Block或连续20试窗口；Y：RT非一致−一致\n系列：刺激时长；同步显示有效试次数。",
        "探索性前额 P2 分布\n锁时：probe onset；非一致−一致；140–240 ms\n通道：F3/Fz/F4\n经典情绪N2pc需P7/P8，5导不支持，必须明确限制。",
        "首选 ERP：probe-locked frontal P2\n一致 vs 非一致；Fz及F3/F4均值\nEpoch：−200～600 ms；基线：−100～0 ms；窗口：140–240 ms\n按stimDuration分层，并做刺激前基线敏感性分析。",
        "Probe Theta/Alpha 热条\n锁时：probe onset；非一致−一致\nTheta 4–7 Hz、Alpha 8–12 Hz；−0.3～0.8 s\n基线：−0.2～−0.05 s；前额证据较弱，标为探索性。",
    ],
    "TMT": [
        radar("基础速度", "TMT-A Seconds per Link", "A总时长/(节点数−1)；越低越好。", "现有时长与节点数支持派生。"),
        radar("交替速度", "TMT-B Seconds per Link", "B总时长/(节点数−1)；越低越好。", "现有数据支持派生。"),
        radar("切换成本", "TMT B−A Difference", "B时长−A时长；越低越好。", "A/B节点数一致时可派生。"),
        radar("执行准确", "Sequence Error Rate", "错误点击/(正确+错误点击)；越低越好。", "现有错误点击支持。"),
        radar("连接流畅", "Inter-Link Time Variability", "相邻正确点击间隔MAD/median；越低越好。", "可派生；错误后的纠错时间需单列。"),
        "A/B综合对比\n图型：分组柱点图\nX：Part A/B；左Y：总时长或秒/连接；右Y：错误数\n附B−A与B/A，区分基础速度和切换负担。",
        "节点进程曲线\n图型：折线图\nX：目标序号；Y：相邻正确点击间隔；系列：A/B\n错误点击红色标记，峰值显示搜索/切换/纠错停顿。",
        "点击锁定前额 P3-like 分布\n条件：Part B−Part A；300–600 ms；F3/Fz/F4\nTMT是连续搜索与运动任务，点击混合运动和画面更新\n仅作探索性前额分布。",
        "首选 ERP：正确点击锁定 P3-like\nPart B vs Part A；Fz及F3/F4均值\nEpoch：−300～800 ms；基线：−200～−50 ms\n剔除错误前后及相邻点击<1 s的epoch。",
        "任务切换 Theta/Alpha 热条\n锁时：正确点击；Part B−Part A\nTheta 4–7 Hz、Alpha 8–12 Hz；−0.5～1.0 s\n重叠严重时改用整段A/B功率条。",
    ],
    "IGT": [
        radar("长期决策", "IGT总净分", "(C+D)−(A+B)；越高越好。", "现有deck与好/坏牌字段可派生。"),
        radar("学习进步", "分段净分增益", "末五分位净分−首五分位净分；越高越好。", "现有试次顺序支持派生。"),
        radar("优势选择", "优势牌选择率", "C/D选择数/正式有效选择；越高越好。", "现有数据支持派生。"),
        radar("收益表现", "单位试次净收益", "总netChange/正式试次数；越高越好。", "现有收益字段支持。"),
        radar("反馈调整", "不利损失后转向率", "不利损失后下一试转选C/D的比例；越高越好。", "现有顺序数据支持派生。"),
        "风险学习曲线\n图型：折线图\nX：五等分试次段；Y：优势选择数−不利选择数\n可叠加累计净收益，显示学习拐点。",
        "逐次选牌—反馈轨迹\n图型：点阵/气泡＋余额折线\nX：trialIndex；Y：A/B/C/D；颜色：盈亏；大小：|netChange|\n用途：观察策略转换与损失后调整。",
        "反馈 P3 前额分布\n锁时：真实feedback onset；损失−获益；300–500 ms\n通道：Fz/F3/F4\n当前反馈标记需校准到视觉呈现时刻。",
        "首选 ERP：FRN/Reward Positivity\n反馈锁定；损失 vs 获益；Fz\nEpoch：−200～800 ms；基线：−200～0 ms；窗口：230–350 ms\n按净额/预期值匹配并校准帧级事件时间。",
        "反馈中额 Theta 热条\n锁时：feedback onset；损失−获益\nTheta 3–7 Hz，可附Delta 0–3 Hz；0–700 ms\n基线：−400～−100 ms；Fz按试次结果排序。",
    ],
    "CGT": [
        radar("决策质量", "Quality of Decision-Making", "选择多数颜色的有效试次比例；越高越好。", "现有颜色与数量字段可派生；排除5:5。"),
        radar("风险承担", "Risk Taking", "正确多数选择时的下注/下注前积分；按常模适度区间评分。", "可近似派生；当前固定金额非标准比例下注。"),
        radar("风险调节", "Risk Adjustment", "下注比例随多数概率增加的斜率；越高越好。", "可近似派生，需注明非标准CGT。"),
        radar("决策效率", "Deliberation Time", "多数颜色有效试次RT中位数；越短越好。", "当前RT包含选色和下注全过程。"),
        radar("冲动控制", "Delay Aversion", "降序下注−升序下注，越接近0越好。", "当前不支持；需序列式下注及betAscending持久化。"),
        "赔率—行为校准图\n图型：双折线/分面图\nX：多数颜色概率；Y1：多数选择率；Y2：平均下注比例\n5:5单列为无信息条件。",
        "积分与下注轨迹\n图型：余额折线＋下注气泡\nX：trialIndex；Y：pointsAfter；气泡：下注比例；颜色：赢/输\n用途：显示财富效应和连续损失后的风险变化。",
        "反馈 FRN 前额分布\n锁时：outcome onset；损失−获益；230–350 ms\n通道：Fz主导，F3/F4辅助\n标准CGT专属ERP证据较弱，按一般概率赌博解释。",
        "首选 ERP：FRN\n损失 vs 获益；Fz及前额平均\nEpoch：−200～800 ms；基线：−200～0 ms\n报告230–350 ms FRN及300–550 ms P3；匹配下注比例和概率。",
        "反馈 Theta/Delta 热条\n锁时：outcome onset；损失−获益\nTheta 3–7 Hz、Delta 0–3 Hz；0–700 ms\n基线：−400～−100 ms；CGT特异解释标为探索性。",
    ],
    "RT ": [
        radar("反应速度", "Correct RT Median", "SRT/CRT正确正式试次RT中位数；越短越好。", "现有difficulty、rt与错误字段可派生。"),
        radar("选择成本", "CRT Choice Cost", "median RT_CRT−median RT_SRT；越小越好。", "混合SRT/CRT预设时可派生。"),
        radar("反应准确", "CRT Response Accuracy", "正确CRT/有效CRT；越高越好。", "现有刺激位与响应位支持。"),
        radar("表现稳定", "RT Intra-individual CV", "正确RT的SD/mean或MAD/median；越低越好。", "现有数据支持派生。"),
        radar("等待控制", "Premature Response Control", "1−抢跑率；越高越好。", "现有isPremature支持。"),
        "SRT/CRT反应时分布\n图型：雨云/小提琴＋箱线图\nX：SRT/CRT；Y：正确RT\n展示中位数、IQR、CV及样本数。",
        "前期间效应图\n图型：散点＋平滑线\nX：foreperiodMs；Y：正确RT；系列：SRT/CRT\n错误、漏答和抢跑用边缘标记。",
        "晚期 CNV 前额分布\n刺激前−300～0 ms；长前期间 vs 短前期间；Fz/F3/F4\n当前缺少可靠waiting/home-down onset\n需新增等待起始标记，现阶段只作终末CNV探索。",
        "首选 ERP：刺激 P3\n锁时：stimulus onset；CRT vs SRT；Fz及F3/F4\nEpoch：−200～800 ms；基线：−200～0 ms；窗口：300–600 ms\n需匹配RT或做残差校正；经典后顶P3无法覆盖。",
        "选择负荷 Theta 热条\n锁时：stimulus onset；CRT−SRT；Fz\n频段：4–8 Hz；0–600 ms；基线：−500～−300 ms\n按试次RT排序；注意基线可能受CNV污染。",
    ],
    "Motor": [
        radar("反应速度", "目标刺激反应时中位数", "正式试次median(rt)；越低越好。", "现有时间字段支持派生。"),
        radar("点击精度", "目标中心欧氏误差", "median(distancePx/目标直径)；越低越好。", "现有distancePx支持；跨设备须归一化。"),
        radar("反应稳定", "反应时变异系数", "IQR/median或SD/mean；越低越好。", "现有试次RT支持。"),
        radar("完成情况", "有效响应率", "有响应正式试次/全部正式试次；越高越好。", "需由responseOnset/超时派生；不能用当前hitRate替代。"),
        radar("左右均衡", "左右目标侧反应不对称", "左右目标RT及误差差的绝对值；越低越好。", "可由targetNormX派生；不能解释为左右手差异。"),
        "左右速度—精度图\n图型：分组雨云/箱线图\nX：目标侧/象限；Y1：RT；Y2：归一化空间误差\n用途：观察单侧迟缓、偏指和速度—精度权衡。",
        "试次轨迹图\n图型：双轴折线/散点\nX：正式试次；左Y：RT；右Y：归一化误差；系列：左右目标\n用途：识别热身、疲劳和精度漂移。",
        "运动相关负波前额分布\n响应锁定；左目标 vs 右目标；−500～0 ms及0～200 ms\n通道：F3/Fz/F4\n缺少C3/C4，且左右目标并非左右手，仅作探索。",
        "首选 ERP：响应锁定 MRCP\n左目标、右目标及全部有效响应；F3/Fz/F4\nEpoch：−1000～500 ms；基线：−800～−600 ms\n优先phaseMarkers.response_onset；触摸晚于真实运动起始。",
        "运动 Beta-ERD/反弹热条\n响应锁定；左右目标及全部响应\nMu 8–13 Hz、Beta 13–30 Hz；−1000～1000 ms\n基线：−1000～−700 ms；中央导联缺失，效应可能较弱。",
    ],
    "SOC": [
        radar("解题成功", "规划题解决率", "已解决正式题/全部正式题；越高越好。", "现有solved/timedOut支持。"),
        radar("规划效率", "最优步数比", "已解决题minMoves/moveCount均值；越高越好。", "现有字段支持派生。"),
        radar("规则控制", "非法移动抑制率", "1/(1+非法尝试/有效步数)；越高越好。", "现有非法尝试与步数支持。"),
        radar("执行速度", "难度校正解决时间", "solveTime/minMoves中位数；越低越好。", "现有时长与难度支持派生。"),
        radar("难题保持", "高步数问题解决率", "最少4–5步题解决率；越高越好。", "高难题数量足够时可派生。"),
        "难度表现曲线\n图型：组合折线图\nX：minMoves；左Y：解决率；右Y：平均额外步数\n附非法移动率，展示难度上升后的衰减。",
        "规划—执行分解\n图型：堆叠柱/区间图\nX：minMoves；Y：时间\n分段：首步思考时间、后续执行时间；标注步数效率。",
        "规划慢波前额分布\n问题呈现锁定；难题−易题；500–2000 ms\n通道：Fz/F3/F4；偏负\nSOC为自定步持续任务，成分仅作探索。",
        "首选 ERP：问题呈现规划慢波\n难题 vs 易题；Fz及F3/F4均值\nEpoch：−500～3000 ms；基线：−300～−50 ms\n排除首步<800 ms或按首步潜伏期分层。",
        "规划 Theta/Alpha 热条\n锁时：problem onset；难题−易题\nTheta 4–7 Hz、Alpha 8–13 Hz；0～3000 ms\n基线：−500～−100 ms；Fz显示难−易dB并延伸至首步前。",
    ],
    "Raven": [
        radar("推理正确", "矩阵推理正确率", "正确正式题/全部正式题；超时计错；越高越好。", "现有isCorrect/isMiss支持；需修正当前排除超时口径。"),
        radar("正确速度", "正确反应时中位数", "正确非遗漏题median(rt)，按难度校正；越低越好。", "现有字段支持派生。"),
        radar("综合效率", "单位时间正确产出率", "正确题数/有效作答分钟；越高越好。", "现有正确性与RT支持。"),
        radar("作答完整", "非遗漏率", "1−isMiss比例；越高越好。", "现有字段直接支持。"),
        radar("难题保持", "难度—正确率衰减", "准确率随难度增加的下降斜率；下降越小越好。", "现有difficulty支持；logicRules尚未入trial。"),
        "难度双曲线\n图型：双轴折线图\nX：难度分位；左Y：正确率；右Y：正确题RT中位数\n系列：正确/错误/遗漏。",
        "速度—准确轨迹\n图型：散点/气泡图\nX：RT；Y：难度；颜色：正确/错误/遗漏；连线：试次顺序\n用途：识别冲动作答、长时错误和疲劳。",
        "晚期正成分前额探索分布\n矩阵呈现锁定；困难−容易或随后正确−错误；300–800 ms\n通道：Fz/F3/F4\n推理持续且缺少顶枕导联，不宜强命名为经典P3。",
        "首选 ERP：响应锁定 ERN/CRN\n错误 vs 正确；Fz，辅以F3/F4\nEpoch：−500～800 ms；基线：−300～−100 ms\n关注−50～150 ms负波及200～500 ms正波；匹配难度与RT。",
        "推理负荷 Theta/Alpha 热条\n矩阵呈现锁定；困难−容易\nTheta 4–7 Hz、Alpha 8–13 Hz；0～4000 ms\n基线：−500～−100 ms；Fz/前额均值dB，Alpha解释需谨慎。",
    ],
}


sources = {
    "Stroop": "West & Alain (2000), DOI 10.1016/S0926-6410(99)00017-8；Coderre et al. (2011), DOI 10.1016/j.neubiorev.2010.11.003。",
    "Go/No-Go": "Nieuwenhuis et al. (2003), DOI 10.3758/CABN.3.1.17；Bokura et al. (2001), DOI 10.1016/S1388-2457(01)00691-5。",
    "Flanker": "Kopp et al. (1996), DOI 10.1111/j.1469-8986.1996.tb00425.x；Cavanagh & Frank (2014), DOI 10.1016/j.tics.2014.04.012。",
    "WCST": "Nyhus & Barceló (2009), DOI 10.1016/j.brainresrev.2009.03.001；Li et al. (2018), DOI 10.3389/fpsyg.2018.00057。",
    "N-back": "Owen et al. (2005), DOI 10.1002/hbm.20131；Scharinger et al. (2017), DOI 10.3389/fnhum.2017.00006。",
    "SWM": "Cambridge Cognition SWM；Owen et al. (1996), DOI 10.1093/cercor/6.1.31。",
    "PAL": "Cambridge Cognition PAL；Kim et al. (2009), DOI 10.1016/j.neuropsychologia.2009.07.015。",
    "DMS": "Cambridge Cognition DMS；Morgan et al. (2008), DOI 10.1002/hbm.20409。",
    "RVP": "Cambridge Cognition RVP；Coull et al. (1996), DOI 10.1016/0028-3932(96)00029-2。",
    "MOT": "Drew & Vogel (2008), DOI 10.1523/JNEUROSCI.0556-08.2008；Sternshein et al. (2011), DOI 10.1371/journal.pone.0022660。",
    "Dot-Probe": "Kappenman et al. (2014), DOI 10.1093/scan/nsu098；DOI 10.1177/21677026241253826（个体信度限制）。",
    "TMT": "Lin et al. (2021), DOI 10.3389/fnhum.2021.663463；DOI 10.1093/arclin/acz025。",
    "IGT": "Bechara et al. (1994), DOI 10.1016/0010-0277(94)90018-3；Cui et al. (2013), DOI 10.3389/fnhum.2013.00776。",
    "CGT": "Rogers et al. (1999), DOI 10.1016/S0893-133X(98)00091-8；Cambridge Cognition CGT。",
    "RT ": "Dykiert et al. (2012), DOI 10.1371/journal.pone.0045759；van Rijn et al. (2011), DOI 10.3389/fnint.2011.00091。",
    "Motor": "Cambridge Cognition Motor Screening；Tzagarakis et al. (2010), DOI 10.1523/JNEUROSCI.6026-09.2010。",
    "SOC": "Cambridge Cognition SOC；Domic-Siede et al. (2021), DOI 10.1016/j.neuroimage.2020.117557。",
    "Raven": "Friedman et al. (2019), DOI 10.3389/fnhum.2019.00191；Perfetti et al. (2009), DOI 10.1002/hbm.20519。",
}


thin = Border(
    left=Side(style="thin", color="B0B8C4"),
    right=Side(style="thin", color="B0B8C4"),
    top=Side(style="thin", color="B0B8C4"),
    bottom=Side(style="thin", color="B0B8C4"),
)
font = Font(name="Microsoft YaHei", size=9)
alignment = Alignment(horizontal="left", vertical="top", wrap_text=True)
fills = {
    "radar": PatternFill("solid", fgColor="E8F1FB"),
    "behavior": PatternFill("solid", fgColor="E2F0D9"),
    "eeg": PatternFill("solid", fgColor="E4DFEC"),
}

matched = set()
for column in range(3, ws.max_column + 1):
    header = str(ws.cell(1, column).value or "")
    key = next((candidate for candidate in designs if candidate in header), None)
    if key is None:
        continue
    values = designs[key]
    if len(values) != 10:
        raise RuntimeError(f"{key} 设计项不是10项")
    matched.add(key)
    for row, value in enumerate(values, start=2):
        cell = ws.cell(row, column)
        cell.value = value
        cell.font = font
        cell.alignment = alignment
        cell.border = thin
        cell.fill = fills["radar" if row <= 6 else "behavior" if row <= 8 else "eeg"]
        if row in (2, 9):
            cell.comment = Comment(sources[key], "Cursor")
    ws.column_dimensions[ws.cell(1, column).column_letter].width = 41

missing = set(designs) - matched
if missing:
    raise RuntimeError(f"未匹配到表头：{sorted(missing)}")

for index, row in enumerate(range(2, 7), start=1):
    ws.cell(row, 2).value = f"维度{index}（前端名称 / 指标名称）"

for row, height in {
    2: 94,
    3: 94,
    4: 94,
    5: 94,
    6: 94,
    7: 118,
    8: 118,
    9: 125,
    10: 145,
    11: 145,
}.items():
    ws.row_dimensions[row].height = max(ws.row_dimensions[row].height or 0, height)

ws.freeze_panes = "C2"
ws.sheet_view.zoomScale = 65

sheet_name = "参数依据与实现提醒"
if sheet_name in wb.sheetnames:
    del wb[sheet_name]
notes = wb.create_sheet(sheet_name)
notes.append(["范式", "文献依据", "实现与解释提醒"])
reminders = {
    "Stroop": "现有干扰RT需改为仅正确试次；漏答应进入准确率分母。",
    "Go/No-Go": "N2/P3并非纯抑制指标，还受刺激概率和冲突影响。",
    "Flanker": "现有soaMs实际可能是注视前期时长，命名需核对。",
    "WCST": "当前固着错误为简化定义；新增准确feedback onset后再做正式FRN。",
    "N-back": "前额5导不能覆盖经典后顶P3；多N水平才可计算负荷斜率。",
    "SWM": "当前strategyScore不等同标准CANTAB策略分，需重算。",
    "PAL": "建议显式记录attemptIndex；准确率分母必须包含漏答。",
    "DMS": "保持期时频基线应取样本呈现前，0秒条件不参与保持窗比较。",
    "RVP": "当前A′实现并非标准非参数A′；需补充非目标数字onset。",
    "MOT": "当前accuracy实际为F1；经典N2pc/CDA因缺少后部导联不可测。",
    "Dot-Probe": "偏向分无单一好坏方向且个体信度偏低；N2pc无法由前额5导测量。",
    "TMT": "连续点击导致epoch重叠，重叠严重时改用整段功率而非事件ERP。",
    "IGT": "需校准真实视觉feedback onset，当前字段不宜直接作为正式锁时点。",
    "CGT": "当前为固定金额同时呈现，不等同标准序列式CGT；Delay Aversion暂不可算。",
    "RT ": "完整CNV需新增等待起始标记；仅有刺激时刻只能分析终末准备期。",
    "Motor": "左右目标侧不等于左右手；缺少C3/C4，运动皮层结论不成立。",
    "SOC": "自定步持续规划更适合时频分析，ERP慢波仅作探索。",
    "Raven": "当前准确率排除超时需修正；logicRules未写入trial，暂不能做规则分型。",
}
for key in designs:
    notes.append([key.strip(), sources[key], reminders[key]])

header_fill = PatternFill("solid", fgColor="1F4E78")
for cell in notes[1]:
    cell.font = Font(name="Microsoft YaHei", size=10, bold=True, color="FFFFFF")
    cell.fill = header_fill
    cell.alignment = alignment
    cell.border = thin
for row in notes.iter_rows(min_row=2):
    for cell in row:
        cell.font = Font(name="Microsoft YaHei", size=9)
        cell.alignment = alignment
        cell.border = thin
notes.column_dimensions["A"].width = 20
notes.column_dimensions["B"].width = 62
notes.column_dimensions["C"].width = 72
notes.freeze_panes = "A2"
notes.auto_filter.ref = notes.dimensions
notes.sheet_view.zoomScale = 80
for row in range(2, notes.max_row + 1):
    notes.row_dimensions[row].height = 48

wb.save(output_path)
print(output_path.resolve())
print(f"filled_paradigms={len(matched)}, filled_cells={len(matched) * 10}")
