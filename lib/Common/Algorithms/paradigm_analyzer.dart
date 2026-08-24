// lib/paradigm_analyzer.dart
import 'package:langchain/langchain.dart';
import 'package:langchain_openai/langchain_openai.dart';

/// 认知测评范式分析工具类
class CognitiveParadigmAnalyzer {
  final ChatOpenAI _chatModel;
  final Map<String, CognitiveParadigm> _paradigms = {};

  /// 构造函数
  CognitiveParadigmAnalyzer()
      : _chatModel = ChatOpenAI(
      apiKey: 'sk-0d7ecff2312c4762b59661c4662e72ee', // 🔴 必须替换为你的真实API Key
      baseUrl: 'https://dashscope.aliyuncs.com/compatible-mode/v1',
      model: 'qwen3-omni-flash-2025-12-01', // 模型：qwen-max, qwen-plus, qwen-turbo 等
      temperature: 0.7
  ) {
    _initCognitiveParadigms();
  }

  /// 初始化所有认知范式配置
  void _initCognitiveParadigms() {
    // 1. Stroop范式（斯特鲁普效应）
    _paradigms['Paradigms-Stroop'] = CognitiveParadigm(
      id: 'Paradigms-Stroop',
      chineseName: '斯特鲁普任务',
      category: '注意力/抑制控制',
      scientificDescription: '''
Stroop范式是经典的认知冲突任务，评估认知控制和选择性注意力。
核心机制：颜色词意义（如"红"字）与书写颜色（如蓝色墨水）冲突时产生的干扰效应。

关键认知成分：
- 反应抑制：抑制自动化阅读反应的能力
- 认知灵活性：在不同任务要求间切换的能力
- 冲突监控：检测和处理冲突信息的能力

标准化指标：
1. 一致试次反应时：颜色与词义一致时的平均反应时间
2. 不一致试次反应时：颜色与词义冲突时的平均反应时间
3. Stroop效应量：不一致 vs 一致试次反应时差值
4. 错误率：特别是冲突试次中的错误选择
5. 效应量变异性：个体内反应时稳定性的指标
''',
      indexDescriptions: {
        'RT_Congruent': '一致试次平均反应时(ms)：反映基础加工速度',
        'RT_Incongruent': '不一致试次平均反应时(ms)：反映冲突解决能力',
        'Stroop_Effect': 'Stroop效应量(ms)：不一致-一致反应时差，值越大抑制控制越差',
        'ErrorRate_Total': '总错误率(%)：整体表现准确性',
        'ErrorRate_Incongruent': '冲突试次错误率(%)：特异性抑制失败',
        'RT_Variability': '反应时变异系数：注意力稳定性指标',
        'Practice_Effect': '练习效应：前后半程表现改善程度',
        'Fatigue_Index': '疲劳指数：后半程反应时增长百分比',
      },
      interpretationGuidelines: {
        '优秀': 'Stroop效应量 < 80ms, 错误率 < 5%, 表现稳定',
        '正常': 'Stroop效应量 80-150ms, 错误率 5-10%',
        '关注': 'Stroop效应量 150-250ms, 错误率 10-20%',
        '异常': 'Stroop效应量 > 250ms, 错误率 > 20%',
      },
    );

    // 2. Dot-Probe范式（点探测任务）
    _paradigms['Paradigms-Dot-Probe'] = CognitiveParadigm(
      id: 'Paradigms-Dot-Probe',
      chineseName: '闪电定位器',
      category: '注意偏向',
      scientificDescription: '''
用于评估对特定刺激（如情绪面孔）的注意偏向。
实验流程：先呈现情绪-中性刺激对，随后在其中一个位置出现探测点。

注意偏向类型：
- 警觉偏向：更快注意到情绪刺激
- 回避偏向：更快离开情绪刺激
- 脱离困难：难以从情绪刺激转移注意力

计算方式：
注意偏向分数 = RT(情绪一致) - RT(情绪不一致)
正值表示警觉，负值表示回避
''',
      indexDescriptions: {
        'Bias_Score_Overall': '总体注意偏向分数(ms)：正值=警觉，负值=回避',
        'Bias_Score_Threat': '威胁刺激偏向分数',
        'Bias_Score_Positive': '积极刺激偏向分数',
        'RT_Neutral': '中性试次基线反应时',
        'Validity_Effect': '有效性效应：有效 vs 无效线索反应时差',
        'Attention_Disengagement': '注意脱离指数：从情绪刺激转移的困难程度',
        'Trial_Consistency': '试次间一致性：反应模式的稳定性',
      },
      interpretationGuidelines: {
        '警觉模式': '偏向分数 > 30ms，对特定刺激过度警觉',
        '回避模式': '偏向分数 < -30ms，对特定刺激主动回避',
        '正常范围': '偏向分数 ±30ms内',
        '脱离困难': '注意脱离指数 > 50ms',
      },
    );

    // 3. PAL（配对关联学习）
    _paradigms['Paradigms-PAL'] = CognitiveParadigm(
      id: 'Paradigms-PAL',
      chineseName: '图形位置配对联结学习',
      category: '陈述性记忆/海马功能',
      scientificDescription: '''
评估海马介导的联想记忆能力。
任务要求：学习特定刺激-位置配对，随后回忆位置。

认知过程：
1. 编码阶段：形成新的刺激-位置关联
2. 巩固阶段：记忆痕迹的稳定化
3. 提取阶段：基于线索回忆目标位置

神经基础：主要依赖海马及内侧颞叶系统
''',
      indexDescriptions: {
        'Total_Errors': '总错误数：所有试次的错误选择总和',
        'Memory_Score': '记忆得分：正确配对的比例',
        'Learning_Slope': '学习曲线斜率：随试次表现的改善速率',
        'First_Trial_Memory': '首次学习成功率：第一次接触即正确',
        'Forgetting_Rate': '遗忘率：延迟测试中的记忆保持',
        'Strategy_Use': '策略使用指数：是否使用有效记忆策略',
        'Intrusion_Errors': '侵入错误：选择之前学过但非目标的位置',
      },
      interpretationGuidelines: {
        '优秀记忆': '记忆得分 > 90%, 学习斜率陡峭',
        '轻度损伤': '记忆得分 70-85%, 学习缓慢',
        '中度损伤': '记忆得分 50-70%, 错误模式随机',
        '重度损伤': '记忆得分 < 50%, 持续侵入错误',
      },
    );

    // 4. 记忆翻牌（Memory Card Flip）
    _paradigms['Paradigms-记忆翻牌'] = CognitiveParadigm(
      id: 'Paradigms-记忆翻牌',
      chineseName: '记忆翻牌任务',
      category: '工作记忆/视觉空间记忆',
      scientificDescription: '''
经典的视觉空间工作记忆任务，评估短时记忆保持和更新能力。
任务变式：N-back、延迟匹配等。

核心认知负荷：
- 记忆负荷：同时保持的项目数量
- 干扰抵抗：抑制无关信息干扰
- 记忆更新：用新信息替换旧记忆内容
''',
      indexDescriptions: {
        'Span_Score': '记忆广度：能正确回忆的最大项目数',
        'Accuracy_Total': '总准确率：所有试次的正确比例',
        'Load_Sensitivity': '负荷敏感性：随项目数增加准确率下降程度',
        'Proactive_Interference': '前摄干扰：先前试次对当前表现的负面影响',
        'Retention_Interval': '保持间隔效应：不同延迟下的记忆衰减',
        'Spatial_Error_Pattern': '空间错误模式：系统性位置偏差',
      },
      interpretationGuidelines: {
        '正常广度': '成人平均广度 7±2个项目',
        '负荷敏感': '每增加1个项目准确率下降 < 15%',
        '干扰易感': '前摄干扰效应 > 20%准确率下降',
      },
    );

    // 5. IGT 爱荷华赌博任务
    _paradigms['Paradigms-IGT'] = CognitiveParadigm(
      id: 'Paradigms-IGT',
      chineseName: '爱荷华赌博任务',
      category: '决策/情感决策',
      scientificDescription: '''
评估情感决策和未来结果预见能力。
四副纸牌：两副高风险高回报（长期不利），两副低风险低回报（长期有利）。

核心机制：躯体标记假说
- 早期阶段：直觉和情感反应引导决策
- 后期阶段：外显知识影响选择

前额叶（尤其是腹内侧前额叶）关键区域
''',
      indexDescriptions: {
        'Net_Score': '净得分：有利选择数 - 不利选择数',
        'Learning_Phase': '学习阶段划分：何时开始偏好有利牌组',
        'Risk_Preference': '风险偏好指数：高风险选择的比例',
        'Feedback_Sensitivity': '反馈敏感性：损失后调整策略的速度',
        'Deck_Preference': '牌组偏好模式：对各牌组的系统性偏好',
        'Final_Block_Performance': '最终组块表现：最后20-40试次的决策质量',
        'Anticipatory_SCR': '预期皮肤电反应：决策前的生理唤醒',
      },
      interpretationGuidelines: {
        '优势决策者': '净得分 > 10, 快速学习有利牌组',
        '风险寻求者': '持续偏好高风险牌组',
        '决策受损': '净得分 < 0, 无学习曲线',
        '情感扁平': '缺乏预期的生理反应',
      },
    );

    // 6. Go/No-Go范式
    _paradigms['Paradigms-Go/No-Go'] = CognitiveParadigm(
      id: 'Paradigms-Go/No-Go',
      chineseName: '反应抑制任务',
      category: '抑制控制/冲动性',
      scientificDescription: '''
评估反应抑制能力，特别是冲动控制。
高频Go试次（需反应）和低频No-Go试次（需抑制）。

关键指标：
- 遗漏错误：Go试次未反应
- 冲动错误：No-Go试次错误反应

前扣带回和右侧下额叶关键区域
''',
      indexDescriptions: {
        'Commission_Errors': '冲动错误率：No-Go试次错误反应比例',
        'Omission_Errors': '遗漏错误率：Go试次未反应比例',
        'RT_Go': 'Go试次反应时：基础加工速度',
        'RT_Variability_Go': 'Go反应时变异性：注意力波动',
        'Inhibition_Success_Rate': '抑制成功率：No-Go试次正确抑制比例',
        'Post_Error_Slowing': '错误后减慢：冲动错误后反应时增加',
        'Signal_Detection_dprime': '信号检测d\'值：辨别力指标',
      },
      interpretationGuidelines: {
        '优秀抑制': '冲动错误率 < 10%, 稳定的反应模式',
        '轻度冲动': '冲动错误率 10-25%',
        '中度冲动': '冲动错误率 25-40%',
        '重度冲动': '冲动错误率 > 40%, 缺乏错误后调整',
      },
    );

    // 7. N-Back任务（九宫格版本）
    _paradigms['Paradigms-九宫格N-Back'] = CognitiveParadigm(
      id: 'Paradigms-九宫格N-Back',
      chineseName: '空间N-Back任务',
      category: '工作记忆/更新',
      scientificDescription: '''
工作记忆的经典范式，评估信息更新和监控能力。
N表示当前刺激与前面第N个刺激比较。

认知负荷：
- 1-back：低负荷，简单匹配
- 2-back：中等负荷，需要持续更新
- 3-back：高负荷，工作记忆极限挑战

前额叶-顶叶网络核心参与
''',
      indexDescriptions: {
        'Accuracy_1back': '1-back准确率：低负荷工作记忆',
        'Accuracy_2back': '2-back准确率：典型工作记忆负荷',
        'Accuracy_3back': '3-back准确率：高负荷挑战',
        'Load_Sensitivity_Index': '负荷敏感性指数：准确率随N增加下降程度',
        'RT_Nback': 'N-back反应时：决策速度',
        'False_Alarm_Rate': '虚报率：非匹配试次错误反应',
        'Working_Memory_Capacity': '工作记忆容量估计',
      },
      interpretationGuidelines: {
        '优秀': '2-back准确率 > 80%, 负荷敏感性低',
        '正常': '2-back准确率 60-80%',
        '轻度受损': '2-back准确率 40-60%',
        '明显受损': '2-back准确率 < 40%',
      },
    );

    // 8. 颜色密码任务
    _paradigms['Paradigms-颜色密码'] = CognitiveParadigm(
      id: 'Paradigms-颜色密码',
      chineseName: '颜色-数字/形状编码任务',
      category: '认知灵活性/转换',
      scientificDescription: '''
评估任务转换和认知灵活性。
需要根据线索在不同规则间切换（如颜色→数字→形状）。

转换成本 = RT(转换试次) - RT(重复试次)
反映认知控制资源的消耗
''',
      indexDescriptions: {
        'Switch_Cost_RT': '转换成本反应时(ms)：转换vs重复试次反应时差',
        'Switch_Cost_Accuracy': '转换成本准确率：转换试次准确率下降',
        'Mixing_Cost': '混合成本：混合块vs纯块表现差异',
        'Rule_Learning_Rate': '规则学习速率：新规则掌握速度',
        'Perseveration_Errors': '持续错误：继续使用先前规则',
        'Task_Maintenance': '任务维持能力：规则保持稳定性',
      },
      interpretationGuidelines: {
        '灵活': '转换成本 < 150ms, 准确率成本 < 10%',
        '正常': '转换成本 150-300ms',
        '转换困难': '转换成本 > 300ms, 高持续错误',
        '混合成本高': '混合成本 > 200ms',
      },
    );

    // 9. 闪电定位器
    _paradigms['Paradigms-闪电定位器'] = CognitiveParadigm(
      id: 'Paradigms-闪电定位器',
      chineseName: '快速视觉定位任务',
      category: '视觉注意力/瞬时记忆',
      scientificDescription: '''
评估瞬时视觉注意和快速定位能力。
短暂呈现多个刺激，要求报告特定目标位置。

涉及认知过程：
- 瞬时注意捕获
- 视觉空间扫描
- 快速决策反应
''',
      indexDescriptions: {
        'Localization_Accuracy': '定位准确率：正确报告目标位置',
        'Search_Slope': '搜索斜率：随干扰物增加反应时增长速率',
        'Set_Size_Effect': '集合大小效应：项目数对准确率影响',
        'Attentional_Blink': '注意瞬脱效应：快速序列中的目标遗漏',
        'Spatial_Cueing_Effect': '空间线索效应：有效线索的促进量',
      },
      interpretationGuidelines: {
        '高效搜索': '搜索斜率 < 10ms/项目',
        '容量有限': '集合大小效应明显',
        '瞬脱敏感': '注意瞬脱期内表现显著下降',
      },
    );

    // 10. 记忆寻宝图
    _paradigms['Paradigms-记忆寻宝图'] = CognitiveParadigm(
      id: 'Paradigms-记忆寻宝图',
      chineseName: '空间导航记忆任务',
      category: '空间记忆/情景记忆',
      scientificDescription: '''
评估空间学习和导航记忆。
在虚拟环境中学习地标-位置关联，随后进行导航。

依赖海马的空间细胞和位置细胞系统
''',
      indexDescriptions: {
        'Path_Efficiency': '路径效率：实际路径与最优路径比率',
        'Learning_Trials': '学习试次数：达到标准所需的尝试次数',
        'Place_Recognition': '位置再认准确率',
        'Heading_Direction': '航向方向准确性',
        'Shortcut_Use': '捷径使用：是否发现并利用捷径',
        'Landmark_Use': '地标使用策略：依赖何种导航策略',
      },
      interpretationGuidelines: {
        '优秀导航者': '路径效率 > 0.8, 快速学习',
        '地标依赖型': '严重依赖具体地标',
        '空间策略型': '使用环境几何关系',
        '导航障碍': '路径效率 < 0.5, 反复迷路',
      },
    );

    // 11. 幸运挑战
    _paradigms['Paradigms-幸运挑战'] = CognitiveParadigm(
      id: 'Paradigms-幸运挑战',
      chineseName: '概率学习与风险评估',
      category: '概率推理/风险决策',
      scientificDescription: '''
评估概率学习和不确定性下的决策。
在部分可观测的随机环境中做选择，需要推断潜在概率结构。

涉及前额叶和纹状体的强化学习系统
''',
      indexDescriptions: {
        'Win_Stay_Lose_Shift': '赢留输转策略使用比例',
        'Probability_Matching': '概率匹配程度：选择比例反映奖励概率',
        'Risk_Adjustment': '风险调整：根据结果调整风险偏好的速度',
        'Exploration_Exploitation': '探索-利用平衡',
        'Model_Based_Learning': '模型依赖学习：使用环境结构知识',
        'Model_Free_Learning': '模型自由学习：基于简单强化',
      },
      interpretationGuidelines: {
        '适应性学习': '快速调整策略，良好概率匹配',
        '过度探索': '探索过多，不利用已知信息',
        '过度利用': '过早固定策略，忽视环境变化',
        '强化学习受损': '缺乏从反馈中学习的能力',
      },
    );

    // 12. 信号守卫
    _paradigms['Paradigms-信号守卫'] = CognitiveParadigm(
      id: 'Paradigms-信号守卫',
      chineseName: '持续注意力任务',
      category: '警觉性/持续注意',
      scientificDescription: '''
评估长时间持续注意和警觉保持能力。
低频目标信号检测任务，容易出现漏报。

典型表现：随时间增加漏报率上升（警觉递减）
''',
      indexDescriptions: {
        'Vigilance_Decrement': '警觉递减率：后半程vs前半程表现下降',
        'Hit_Rate': '击中率：正确检测目标比例',
        'False_Alarms': '虚警率：对非目标错误反应',
        'Response_Criterion': '反应标准：保守vs冒险反应倾向',
        'Time_on_Task_Effect': '任务时间效应：表现随时间变化模式',
        'Arousal_Maintenance': '唤醒维持能力：持续注意稳定性',
      },
      interpretationGuidelines: {
        '稳定警觉': '警觉递减 < 15%, 低虚警',
        '早期疲劳': '前30分钟即明显递减',
        '反应保守': '高漏报低虚警',
        '反应冒险': '高虚警低漏报',
      },
    );

    // 13. 时空回响
    _paradigms['Paradigms-时空回响'] = CognitiveParadigm(
      id: 'Paradigms-时空回响',
      chineseName: '时间顺序记忆任务',
      category: '时序记忆/情景重建',
      scientificDescription: '''
评估时间顺序记忆和情景重建能力。
学习一系列事件，随后重建发生顺序或时间关系。

依赖海马和前额叶的时序编码网络
''',
      indexDescriptions: {
        'Temporal_Order_Accuracy': '时间顺序准确率',
        'Recency_Judgment': '新旧判断：时间距离估计',
        'Source_Memory': '来源记忆：事件上下文绑定',
        'Temporal_Clustering': '时间聚类：回忆时的时序组织',
        'Prospective_Timing': '预期计时：时间间隔估计',
        'Retrospective_Timing': '回顾计时：已流逝时间估计',
      },
      interpretationGuidelines: {
        '精确时序': '顺序准确率 > 80%, 良好时间估计',
        '顺序混乱': '正确但顺序错误',
        '时间压缩': '系统性地低估时间间隔',
        '时间扩张': '系统性地高估时间间隔',
      },
    );

    // PHQ9 临床量表
    _paradigms['Scales-PHQ9'] = CognitiveParadigm(
      id: 'Scales-PHQ9',
      chineseName: '患者健康问卷-9项',
      category: '临床量表',
      scientificDescription: '''
患者做了PHQ-9标准量表，9道题的顺序是
1. 做事提不起劲或没有兴趣
2. 感到心情低落、沮丧或绝望
3. 入睡困难、睡不着或睡得太多
4. 感到疲倦或没有活力
5. 胃口不好或吃得太多
6. 觉得自己很糟糕，或者是失败者，让自己或家人失望（自我评价低）
7. 对事物专注有困难（如看报纸或看电视）
8. 动作或说话缓慢到别人已经察觉；或者相反，烦躁不安、坐立难安
9. 有不如死掉或用某种方式伤害自己的念头
打分原则
完全不会 = 0 分
好几天 = 1 分
一半以上的天数 = 2 分
几乎每天 = 3 分
现在患者9道题依次得分：{scoresDetail}
患者总得分：{totalScore}
请根据患者的测评结果，写300字的分析
''',
      indexDescriptions: {
        'scoresDetail': '每道题的得分,用顿号分隔'
      },
      interpretationGuidelines: {
      },
    );

    // ----------------------
    // GAD-7 量表提示词
    // ----------------------
    _paradigms['Scales-GAD7'] = CognitiveParadigm(
      id: 'Scales-GAD7',
      chineseName: '广泛性焦虑障碍量表-7项',
      category: '临床量表',
      scientificDescription: '''
    患者完成了GAD-7标准量表，7道题的顺序是：
    1. 感觉紧张、焦虑或急切
    2. 不能停止或控制担忧
    3. 对各种事情的担忧过多
    4. 很难放松下来
    5. 由于不安而无法静坐
    6. 变得容易烦恼或急躁
    7. 感到害怕，好像会发生可怕的事情

    评分标准：
    完全不会 = 0分
    好几天 = 1分
    一半以上的天数 = 2分
    几乎每天 = 3分

    患者7道题依次得分：{scoresDetail}
    患者总得分：{totalScore}

    临床分级：
    0-4分：无焦虑症状
    5-9分：轻度焦虑
    10-14分：中度焦虑
    15-21分：重度焦虑

    请根据患者的测评结果，撰写一份300字的临床分析报告，包括：
    1. 总体严重程度评估
    2. 主要症状特征分析
    3. 对日常生活功能的影响推测
    4. 专业建议方向
    ''',
      indexDescriptions: {
        'scoresDetail': '每道题的得分，用顿号分隔'
      },
      interpretationGuidelines: {
        '轻度焦虑': '可能表现为间歇性紧张，但对日常功能影响有限',
        '中度焦虑': '症状较频繁，已开始影响工作或社交',
        '重度焦虑': '症状持续存在，严重影响生活质量，需专业干预'
      },
    );

    // ----------------------
    // AQ-10 量表提示词
    // ----------------------
    _paradigms['Scales-AQ10'] = CognitiveParadigm(
      id: 'Scales-AQ10',
      chineseName: '自闭症谱系商数量表-10项',
      category: '临床量表',
      scientificDescription: '''
    患者完成了AQ-10标准量表，10道题的顺序是：
    1. 我更喜欢和别人一起做事情，而不是独自一人
    2. 我总是喜欢用同一种方法反复做事情
    3. 如果我试着去想象某件事，我能在脑海中很清晰地构想出图像
    4. 我经常全神贯注于做一件事，以至于忽略了其他事物
    5. 我经常注意到别人没注意到的细微声音
    6. 我通常会注意到车牌号或类似的一串信息
    7. 当别人出于礼貌跟我说些什么时，我往往能意识到
    8. 当我在读故事的时候，我可以很轻松地想象出书中角色的模样
    9. 我对日期很着迷（比如喜欢记日子、年份等）
    10. 在社交场合，我可以轻松地跟上不同人之间的对话

    评分规则（特殊计分）：
    第2、4、5、6、9题为正向计分题（选择"完全同意"或"大部分同意"得1分）
    其余为反向计分题（选择"大部分不同意"或"完全不同意"得1分）

    患者10道题依次得分：{scoresDetail}
    患者总得分：{totalScore}

    临床分级：
    0-2分：无自闭特质
    3-5分：平均水平
    6-7分：高于平均，可能有自闭特质
    8-10分：显著自闭特质，建议专业评估

    请根据患者的测评结果，撰写一份300字的临床分析报告，包括：
    1. 自闭谱系特征表现分析
    2. 社会交往与沟通模式评估
    3. 重复刻板行为特征分析
    4. 专业转诊建议（如需要）
    ''',
      indexDescriptions: {
        'scoresDetail': '每道题的得分（0或1），用顿号分隔，如：1、0、0、1、0、1、0、1、1、0'
      },
      interpretationGuidelines: {
        '低于平均': '社会认知功能良好，无显著自闭特质',
        '平均水平': '在普通人群中常见，无需特别关注',
        '高于平均': '可能具有部分自闭特质，但不一定达到诊断标准',
        '显著特质': '高度提示自闭症谱系障碍可能，建议专科评估'
      },
    );

    // ----------------------
    // AQ-50 量表提示词
    // ----------------------
    _paradigms['Scales-AQ50'] = CognitiveParadigm(
      id: 'Scales-AQ50',
      chineseName: '自闭症谱系商数量表-50项',
      category: '临床量表',
      scientificDescription: '''
    患者完成了AQ-50标准量表，共50道题，计分规则如下：

    正向计分题（23题，选择"完全同意"或"大部分同意"得1分）：
    第2、4、5、6、9、12、13、16、18、19、20、21、22、23、26、33、35、39、41、42、43、45、46题

    反向计分题（27题，选择"大部分不同意"或"完全不同意"得1分）：
    除上述23题外的所有题目

    患者50道题依次得分：{scoresDetail}
    患者总得分：{totalScore}

    临床分级（总分范围0-50分）：
    0-10分：无自闭特质
    11-21分：平均水平（普通人群均分约为16-17分）
    22-31分：高于平均，可能有自闭特质
    32-50分：显著自闭特质，强烈建议专业评估（80%确诊ASD的成年人得分在此范围）

    请根据患者的测评结果，撰写一份300字的临床分析报告，包括：
    1. 自闭谱系特征表现分析（社交、沟通、想象、注意、感觉等方面）
    2. 社会交往与沟通模式评估
    3. 重复刻板行为特征分析
    4. 专业转诊建议（如需要）
    ''',
      indexDescriptions: {
        'scoresDetail': '每道题的得分（0或1），用顿号分隔，共50个，顺序与标准AQ-50问卷一致'
      },
      interpretationGuidelines: {
        '无自闭特质': '社会认知功能良好，未表现出明显的自闭症谱系特征',
        '平均水平': '在普通人群中常见，无需特别关注',
        '高于平均': '表现出部分自闭特质，但未达到临床诊断标准，建议观察和随访',
        '显著特质': '高度提示自闭症谱系障碍可能，强烈建议专科评估和综合诊断'
      },
    );

    // ----------------------
    // AD8 早期痴呆筛查量表提示词
    // ----------------------
    _paradigms['Scales-AD8'] = CognitiveParadigm(
      id: 'Scales-AD8',
      chineseName: '早期痴呆筛查量表-8项',
      category: '临床量表',
      scientificDescription: '''
    患者完成了AD8早期痴呆筛查量表，8道题的顺序是：
    1. 过去几年中，您是否注意到问题（例如：做决定困难、记忆力下降、经常迷路）
    2. 对比以前的记忆或思考能力
    3. 重复相同的问题、故事或陈述
    4. 学习使用小工具或设备有困难（例如：遥控器、手机、电脑）
    5. 忘记正确的月份或年份
    6. 处理复杂的事情有困难（例如：在这个人以前可以做的情况下，现在却无法核对账单、找零钱、付账单）
    7. 记不住约会或安排好的事情
    8. 有显著的语言和/或理解方面的问题

    评分标准：
    是，有改变 = 1分
    否，无改变 或 不知道/不适用 = 0分

    患者8道题依次得分：{scoresDetail}
    患者总得分：{totalScore}

    临床分级：
    0-1分：认知功能正常
    ≥2分：可能存在认知障碍，需要进一步评估

    请根据患者的测评结果，撰写一份300字的临床分析报告，包括：
    1. 认知功能改变程度评估
    2. 主要受损认知领域分析（如记忆、执行功能、语言等）
    3. 对日常生活功能的影响程度
    4. 专业建议（是否建议专科就诊、进一步检查等）
    ''',
      indexDescriptions: {
        'scoresDetail': '每道题的得分（0或1），用顿号分隔，如：1、0、0、1、1、0、0、1'
      },
      interpretationGuidelines: {
        '认知功能正常': '属于正常老化范围，无明显认知功能下降迹象',
        '可能存在认知障碍': '提示早期认知功能改变，需要专科进一步评估排除痴呆'
      },
    );

    // ----------------------
    // DARS 快感缺失评定量表提示词
    // ----------------------
    _paradigms['Scales-DARS'] = CognitiveParadigm(
      id: 'Scales-DARS',
      chineseName: '快感缺失评定量表',
      category: '临床量表',
      scientificDescription: '''
    患者完成了DARS快感缺失评定量表，17道题的顺序是：
    （注：DARS评估四个维度的快感缺失：业余爱好、饮食、社交、感官体验）

    第1-4题：业余爱好维度
    1. 过去这周，对于您平时喜欢的爱好（如阅读、看电影、听音乐等）：您有多大兴趣？
    2. 您是否计划在近期从事这些爱好的活动？
    3. 当您从事这些爱好活动时，您能感觉到多少快乐？
    4. 您是否期待下次再做这些事？

    第5-8题：饮食维度
    5. 过去这周，对于您平时喜欢的食物或饮料：您有多大兴趣或食欲？
    6. 您是否会为了吃到喜欢的食物而特意去安排？
    7. 当您吃到喜欢的食物时，您能感觉到多少快乐？
    8. 您是否期待下一次享用美餐？

    第9-13题：社交维度
    9. 过去这周，对于与家人或朋友相处：您有多大兴趣？
    10. 您是否主动计划或参与社交互动？
    11. 当您与亲友在一起时，您能感觉到多少快乐？
    12. 您是否期待下一次与人的聚会或交流？
    13. 您对他人的表情或情感反应（如微笑）有多大感觉？

    第14-17题：感官体验维度
    14. 过去这周，对于令人舒适的感官体验（如晒太阳、闻花香、洗热水澡等）：您有多大兴趣？
    15. 您是否会去寻找这种感官上的舒适感？
    16. 当您体验这些感官刺激时，您能感觉到多少舒适或快乐？
    17. 您是否期待再次体验这种感觉？

    评分标准（0-4分五级评分）：
    0分：一点也不 (Not at all)
    1分：稍微 (Slightly)
    2分：中等程度 (Moderately)
    3分：非常 (Very much)
    4分：极其 (Extremely)

    患者17道题依次得分：{scoresDetail}
    患者总得分：{totalScore}

    总分范围：0-68分
    临床分级：
    <20分：重度快感缺失
    20-34分：中度快感缺失
    35-49分：轻度快感缺失
    ≥50分：无明显快感缺失

    请根据患者的测评结果，撰写一份300字的临床分析报告，包括：
    1. 快感缺失总体严重程度评估
    2. 各维度受损情况分析（爱好、饮食、社交、感官）
    3. 对生活质量的影响程度
    4. 可能的病因方向（如抑郁、精神分裂症阴性症状、药物影响等）
    5. 专业建议（是否建议专科就诊、进一步评估等）
    ''',
      indexDescriptions: {
        'scoresDetail': '每道题的得分（0-4），用顿号分隔'
      },
      interpretationGuidelines: {
        '重度快感缺失': '快感体验能力显著降低，可能严重影响生活质量',
        '中度快感缺失': '快感体验能力明显下降，影响部分生活功能',
        '轻度快感缺失': '快感体验能力轻度下降，可能需要关注',
        '无明显快感缺失': '享乐能力在正常范围内'
      },
    );

    // ----------------------
    // PANAS 情感量表提示词
    // ----------------------
    _paradigms['Scales-PANAS'] = CognitiveParadigm(
      id: 'Scales-PANAS',
      chineseName: '正性负性情感量表',
      category: '临床量表',
      scientificDescription: '''
    患者完成了PANAS（正性负性情感量表），包含20个情感词汇，分为2个维度：

    正性情感维度（PA，Positive Affect）包括以下10个词汇：
    1. 感兴趣的 (Interested)
    2. 兴奋的 (Excited)
    3. 坚强的 (Strong)
    4. 热情的 (Enthusiastic)
    5. 自豪的 (Proud)
    6. 警觉的 (Alert)
    7. 受鼓舞的 (Inspired)
    8. 坚定的 (Determined)
    9. 专注的 (Attentive)
    10. 活跃的 (Active)

    负性情感维度（NA，Negative Affect）包括以下10个词汇：
    11. 心烦意乱的 (Distressed)
    12. 难过的 (Upset)
    13. 内疚的 (Guilty)
    14. 害怕的 (Scared)
    15. 敌意的 (Hostile)
    16. 易怒的 (Irritable)
    17. 羞愧的 (Ashamed)
    18. 紧张的 (Nervous)
    19. 设计不安的 (Jittery)
    20. 恐惧的 (Afraid)

    评分标准（1-5分五级评分）：
    1分 - 几乎没有 (Very slightly or not at all)
    2分 - 比较少 (A little)
    3分 - 中等程度 (Moderately)
    4分 - 比较多 (Quite a bit)
    5分 - 极其多 (Extremely)

    患者20道题依次得分：{scoresDetail}
    患者总得分：{totalScore}
    患者正性情感(PA)总得分：{paScore}
    患者负性情感(NA)总得分：{naScore}

    计算方式：
    PA总分：第1、3、5、9、10、12、14、16、17、19题的得分之和（范围10-50）
    NA总分：第2、4、6、7、8、11、13、15、18、20题的得分之和（范围10-50）

    常模参考（基于一般人群）：
    PA平均值：约29-35分
    NA平均值：约15-18分

    请根据患者的测评结果，撰写一份300字的临床分析报告，包括：
    1. 正性情感(PA)和负性情感(NA)水平评估
    2. 情感调节模式分析（如：高PA高NA为高唤醒，低PA低NA为低唤醒等）
    3. 与心理健康的相关性分析（如抑郁、焦虑症状）
    4. 对日常生活功能的影响
    ''',
      indexDescriptions: {
        'scoresDetail': '每道题的得分（1-5），用顿号分隔'
      },
      interpretationGuidelines: {
        '高PA': '精力充沛、全神贯注和快乐，可能表明积极情感状态良好',
        '低PA': '可能表示悲伤、倦怠或抑郁倾向',
        '高NA': '主观痛苦和不愉快情感，包含愤怒、蔑视、厌恶、内疚等，可能表示焦虑或抑郁',
        '低NA': '平静和安宁，情感调节良好'
      },
    );

    // ----------------------
    // QIDS-SR16 抑郁症状量表提示词
    // ----------------------
    _paradigms['Scales-QIDS-SR16'] = CognitiveParadigm(
      id: 'Scales-QIDS-SR16',
      chineseName: '抑郁症状快速自评量表-16项',
      category: '临床量表',
      scientificDescription: '''
    患者完成了QIDS-SR16（抑郁症状快速自评量表），16道题目的顺序和计分规则如下：

    特殊计分规则：以下维度只取该维度中最高分项计入总分
    1. 睡眠维度（第1-4题）：取最高分
    2. 食欲/体重维度（第6-9题）：取最高分
    3. 精神运动维度（第15-16题）：取最高分

    题目顺序：
    1. 入睡困难 (Falling Asleep) - 睡眠维度
    2. 睡眠维持困难 (Sleep During the Night) - 睡眠维度
    3. 早醒 (Waking Up Too Early) - 睡眠维度
    4. 睡眠过多 (Sleeping Too Much) - 睡眠维度
    5. 感到悲伤 (Feeling Sad) - 情绪维度
    6. 食欲下降 (Decreased Appetite) - 食欲/体重维度
    7. 食欲增加 (Increased Appetite) - 食欲/体重维度
    8. 过去两周体重下降 (Decreased Weight) - 食欲/体重维度
    9. 过去两周体重增加 (Increased Weight) - 食欲/体重维度
    10. 专注力/决断力 (Concentration/Decision Making) - 认知维度
    11. 自我评价 (View of Myself) - 自我认知维度
    12. 死亡或自杀念头 (Thoughts of Death/Suicide) - 自杀观念维度
    13. 兴趣水平 (General Interest) - 兴趣维度
    14. 精力水平 (Energy Level) - 精力维度
    15. 反应迟缓 (Feeling Slowed Down) - 精神运动维度
    16. 坐立不安 (Feeling Restless) - 精神运动维度

    评分标准（0-3分四级评分）：
    0分 - 这种问题从未出现
    1分 - 这种问题有些时候出现
    2分 - 这种问题经常出现
    3分 - 这是一个重要的问题

    患者16道题依次得分：{scoresDetail}
    患者总得分：{totalScore}

    总分范围：0-27分
    临床分级：
    0-5分：无抑郁症状
    6-10分：轻度抑郁
    11-15分：中度抑郁
    16-20分：重度抑郁
    21-27分：极重度抑郁

    请根据患者的测评结果，撰写一份300字的临床分析报告，包括：
    1. 抑郁严重程度总体评估
    2. 核心症状分析（如情绪低落、兴趣减退、精力下降等）
    3. 自杀风险评估（重点关注第12题得分）
    4. 睡眠、食欲、精神运动等伴随症状分析
    5. 对社交和职业功能的影响评估
    6. 紧急程度评估和专业建议（如需要立即干预、专科转诊等）
    ''',
      indexDescriptions: {
        'scoresDetail': '每道题的得分（0-3），用顿号分隔'
      },
      interpretationGuidelines: {
        '无抑郁症状': '情绪状态正常，无明显抑郁症状',
        '轻度抑郁': '可能存在轻微抑郁症状，影响有限',
        '中度抑郁': '存在明确抑郁症状，已影响功能，建议专业干预',
        '重度抑郁': '抑郁症状严重，显著影响生活，需要积极治疗',
        '极重度抑郁': '抑郁症状极其严重，需要紧急医疗干预'
      },
    );

    // ----------------------
    // S-AI 状态焦虑量表提示词
    // ----------------------
    _paradigms['Scales-SAI'] = CognitiveParadigm(
      id: 'Scales-SAI',
      chineseName: '状态焦虑量表',
      category: '临床量表',
      scientificDescription: '''
    患者完成了S-AI（状态焦虑量表，STAI Form Y-1），包含20个条目，评估患者当前的焦虑感受。

    题目顺序和计分规则：
    反向计分题（isReverse为true）：分数 = 5 - 选项值
    正向计分题（isReverse为false）：分数 = 选项值

    具体题目：
    1. 我感到心情平静 (I feel calm) [反向]
    2. 我感到安全 (I feel secure) [反向]
    3. 我是紧张的 (I am tense) [正向]
    4. 我感到甚至要把自己弄垮了 (I feel strained) [正向]
    5. 我感到放心 (I feel at ease) [反向]
    6. 我感到烦乱 (I feel upset) [正向]
    7. 我目前正为可能发生的倒霉事而烦恼 (I am presently worrying over possible misfortunes) [正向]
    8. 我感到满意 (I feel satisfied) [反向]
    9. 我感到害怕 (I feel frightened) [正向]
    10. 我感到舒服 (I feel comfortable) [反向]
    11. 我感到自信 (I feel self-confident) [反向]
    12. 我觉得神经过敏 (I feel nervous) [正向]
    13. 我极度神经过敏 (I am jittery) [正向]
    14. 我感到优柔寡断 (I feel indecisive) [正向]
    15. 我是轻松的 (I am relaxed) [反向]
    16. 我感到满足 (I feel content) [反向]
    17. 我是担心的 (I am worried) [正向]
    18. 我感到慌乱 (I feel confused) [正向]
    19. 我感到情绪稳定 (I feel steady) [反向]
    20. 我感到愉快 (I feel pleasant) [反向]

    评分标准（原始选项值1-4）：
    1分 - 完全没有
    2分 - 有些
    3分 - 中等程度
    4分 - 非常明显

    患者20道题依次得分：{scoresDetail}
    患者总得分：{totalScore}

    总分范围：20-80分（系统自动处理反向计分后计算）
    临床分级（基于成人常模）：
    ≤39分：无或低焦虑
    40-59分：中度焦虑
    ≥60分：重度焦虑

    请根据患者的测评结果，撰写一份300字的临床分析报告，包括：
    1. 当前焦虑水平总体评估
    2. 焦虑的核心特征分析（如紧张、担忧、恐惧等）
    3. 对当前功能状态的影响
    4. 可能的触发因素分析
    5. 缓解建议（如放松技巧、专业干预等）
    ''',
      indexDescriptions: {
        'scoresDetail': '每道题的原始选项值（1-4），用顿号分隔'
      },
      interpretationGuidelines: {
        '无或低焦虑': '当前心态平和，没有明显的焦虑情绪',
        '中度焦虑': '感到一定程度的紧张或不安，属于常见的应激反应',
        '重度焦虑': '处于高度紧张、恐惧或焦虑的状态，需要关注和干预'
      },
    );

    // ----------------------
    // BIS/BAS 行为抑制/激活系统量表提示词
    // ----------------------
    _paradigms['Scales-BISBAS'] = CognitiveParadigm(
      id: 'Scales-BISBAS',
      chineseName: '行为抑制/激活系统量表',
      category: '人格特质量表',
      scientificDescription: '''
    患者完成了BIS/BAS量表（Carver & White, 1994），包含24个条目，分为5个维度：
    - BIS（行为抑制系统）：7个条目
    - BAS_DRIVE（驱力）：4个条目
    - BAS_FUN（娱乐追求）：4个条目
    - BAS_REWARD（奖赏反应）：5个条目
    - FILLER（填充项）：4个条目（不计分）

    特殊计分规则：22题为反向计分
    反向计分转换：分数 = 5 - 原始选项值

    具体题目和维度：
    1. 对我来说，家庭是生命中最重要的 [填充项]
    2. 即使我知道有些事情如果不顺利并不是我的错，这仍会让我难过 [BIS]
    3. 当我有想要的东西时，我会不惜一切代价去得到它 [BAS_DRIVE]
    4. 当我得到想要的东西时，我会感到兴奋和充满活力 [BAS_REWARD]
    5. 当有机会做些有趣的事时，我会立刻采取行动 [BAS_FUN]
    6. 我很少花时间去思考这一天过得如何 [填充项]
    7. 当看到我喜欢的机会时，我会立即变得兴奋 [BAS_REWARD]
    8. 受到批评或责骂会让我这种感觉非常糟糕 [BIS]
    9. 假如看到有得到某种我想得到的东西的机会时，我会立刻行动 [BAS_DRIVE]
    10. 我经常因为一时兴起而行事 [BAS_FUN]
    11. 除非万不得已，否则我不会去尝试新的活动 [填充项]
    12. 当我要去争取某样东西时，没有什么能阻挡我 [BAS_DRIVE]
    13. 当我觉得有些令人不愉快的事要发生时，我会感到很紧张 [BIS]
    14. 当好事发生在我身上时，我会受很大的影响 [BAS_REWARD]
    15. 我常渴望兴奋和新的感觉 [BAS_FUN]
    16. 如果我认为有些事会如果不顺利，我会变得焦躁不安 [BIS]
    17. 即使在没有威胁的情况下，我也经常担心 [填充项]
    18. 如果我赢得了一场比赛，我会感到非常棒 [BAS_REWARD]
    19. 我担心犯错 [BIS]
    20. 我愿意尝试新事物，即使它可能有点冒险 [BAS_FUN]
    21. 当我盯着某个目标时，我会非常投入 [BAS_DRIVE]
    22. 和我的朋友相比，我很少感到恐惧 [BIS，反向计分]
    23. 假如我把某事做得很好，我会很乐意继续做下去 [BAS_REWARD]
    24. 如果我把某人惹恼了，我会感到很烦躁 [BIS]

    评分标准（原始选项值1-4）：
    1分 - 非常不同意 (Very False)
    2分 - 有点不同意 (Somewhat False)
    3分 - 有点同意 (Somewhat True)
    4分 - 非常同意 (Very True)

    患者24道题依次得分：{scoresDetail}
    患者总得分：{totalScore}
    bis得分：{scoreBis}
    basDrive得分：{scoreBasDrive}
    basFun得分：{scoreBasFun}
    basReward得分：{scoreBasReward}

    各维度分数范围：
    BIS（行为抑制系统）：7-28分（7个条目）
    BAS_DRIVE（驱力）：4-16分（4个条目）
    BAS_FUN（娱乐追求）：4-16分（4个条目）
    BAS_REWARD（奖赏反应）：5-20分（5个条目）

    请根据患者的测评结果，撰写一份300字的临床分析报告，包括：
    1. BIS（行为抑制系统）水平评估：反映对惩罚、新异刺激或无奖赏信号的敏感性
    2. BAS（行为激活系统）各维度评估：驱力、娱乐追求、奖赏反应
    3. 人格特质模式分析（如高BIS高BAS、高BIS低BAS等）
    4. 与心理健康的相关性（如焦虑、抑郁、冲动控制等）
    5. 对行为决策和风险偏好的影响
    ''',
      indexDescriptions: {
        'scoresDetail': '每道题的原始选项值（1-4），用顿号分隔'
      },
      interpretationGuidelines: {
        '高BIS': '对负面信号敏感，易产生焦虑、恐惧、沮丧',
        '低BIS': '对负面信号不敏感，可能表现为冒险行为',
        '高BAS_DRIVE': '目标导向性强，坚持不懈追求奖赏',
        '高BAS_FUN': '渴望新奇刺激，冲动性高',
        '高BAS_REWARD': '对积极奖赏信号反应强烈'
      },
    );

    // ----------------------
    // HAMA 汉密尔顿焦虑量表提示词
    // ----------------------
    _paradigms['Scales-HAMA'] = CognitiveParadigm(
      id: 'Scales-HAMA',
      chineseName: '汉密尔顿焦虑量表',
      category: '临床量表',
      scientificDescription: '''
    患者完成了HAMA（汉密尔顿焦虑量表），包含14个项目，评估焦虑症状的严重程度。

    题目顺序和评分标准（0-4分五级评分）：
    0分 - 无
    1分 - 轻度
    2分 - 中度
    3分 - 重度
    4分 - 极重度

    具体题目：
    1. 焦虑心境 (Anxious Mood) - 表现：担忧、对未来感到恐惧、容易被激惹等
    2. 紧张 (Tension) - 表现：易疲劳、易惊跳、易流泪、颤抖、坐立不安、不能放松等
    3. 害怕 (Fears) - 表现：怕黑、怕陌生人、怕独处、怕动物、怕拥挤或交通繁忙的地方等
    4. 失眠 (Insomnia) - 表现：入睡困难、易醒、多梦、梦魇、夜惊、睡醒后有疲劳感等
    5. 认知功能 (Intellectual) - 表现：注意力难以集中、记忆力减退
    6. 抑郁心境 (Depressed Mood) - 表现：丧失兴趣、对平时爱好的活动缺乏快感、忧郁、早醒、症状昼重夜轻等
    7. 躯体性焦虑：肌肉系统 (Somatic - Muscular) - 表现：肌肉酸痛、抽动、肢体僵硬、磨牙、声音不稳、肌肉张力增高等
    8. 躯体性焦虑：感觉系统 (Somatic - Sensory) - 表现：耳鸣、视物模糊、冷热感、软弱无力感、刺痛感等
    9. 心血管系统症状 (Cardiovascular) - 表现：心动过速、心悸、胸痛、血管跳动感、昏倒感、心搏脱漏等
    10. 呼吸系统症状 (Respiratory) - 表现：胸闷、窒息感、叹息、呼吸困难等
    11. 胃肠道症状 (Gastrointestinal) - 表现：吞咽困难、嗳气、消化不良、恶心、腹胀、腹痛、腹泻、便秘、体重减轻等
    12. 生殖泌尿系统症状 (Genitourinary) - 表现：尿频、尿急、性欲减退、月经紊乱、勃起功能障碍等
    13. 植物神经系统症状 (Autonomic) - 表现：口干、潮红、苍白、易出汗、头晕、紧张性头痛、毛发竖起等
    14. 会谈时行为表现 (Behavior at Interview) - 表现：表现紧张、坐立不安、搓手、咬手指、吞咽动作、面色苍白、皱眉、腱反射亢进等

    患者14道题依次得分：{scoresDetail}
    患者总得分：{totalScore}

    总分范围：0-56分
    临床分级：
    <7分：无焦虑症状
    7-13分：可能存在焦虑
    14-20分：肯定有焦虑（中度焦虑）
    21-28分：明显焦虑（中重度焦虑）
    ≥29分：严重焦虑

    请根据患者的测评结果，撰写一份300字的临床分析报告，包括：
    1. 焦虑总体严重程度评估
    2. 精神性焦虑症状分析（如焦虑心境、紧张、害怕等）
    3. 躯体性焦虑症状分析（如肌肉系统、感觉系统、心血管、呼吸等）
    4. 对社交和职业功能的影响评估
    5. 是否需要药物治疗或心理治疗的建议
    6. 紧急程度评估（如需要立即干预、专科转诊等）
    ''',
      indexDescriptions: {
        'scoresDetail': '每道题的得分（0-4），用顿号分隔'
      },
      interpretationGuidelines: {
        '无焦虑症状': '精神状态良好，未检测到明显的焦虑症状',
        '可能存在焦虑': '存在轻微的焦虑迹象，建议保持观察，适当调整生活节奏',
        '肯定有焦虑': '处于中度焦虑状态，感到明显的紧张不安，建议专业咨询',
        '明显焦虑': '存在明显的焦虑症状，对日常生活已造成影响，需要专业干预',
        '严重焦虑': '焦虑症状非常严重，可能伴有惊恐发作，需要立即就医'
      },
    );

    // ----------------------
    // HAMD 汉密尔顿抑郁量表提示词
    // ----------------------
    _paradigms['Scales-HAMD'] = CognitiveParadigm(
      id: 'Scales-HAMD',
      chineseName: '汉密尔顿抑郁量表-17项',
      category: '临床量表',
      scientificDescription: '''
      患者完成了HAMD-17（汉密尔顿抑郁量表），包含17个项目，评估抑郁症状的严重程度。

      特殊计分规则：不同题目有不同的选项分值范围
      - 第1-3题、7-11题、15题：0-4分（5个选项）
      - 第4-6题、12-14题、16-17题：0-2分（3个选项）

      具体题目：
      1. 抑郁情绪 (Depressed Mood) - （悲观、沮丧、无助、无望感）[0-4分]
      2. 有罪感 (Guilt) [0-4分]
      3. 自杀 (Suicide) [0-4分]
      4. 入睡困难 (Insomnia Early) - （初段失眠）[0-2分]
      5. 睡眠不深 (Insomnia Middle) - （中段失眠）[0-2分]
      6. 早醒 (Insomnia Late) - （末段失眠）[0-2分]
      7. 工作和兴趣 (Work and Activities) [0-4分]
      8. 迟滞 (Retardation) - （指思维和语言缓慢，注意力难以集中，甚至运动迟缓）[0-4分]
      9. 激越 (Agitation) - （焦虑不安、坐立不宁）[0-4分]
      10. 精神性焦虑 (Anxiety Psychic) [0-4分]
      11. 躯体性焦虑 (Anxiety Somatic) - （指焦虑的生理伴随症状）[0-4分]
      12. 胃肠道症状 (Somatic Symptoms GI) [0-2分]
      13. 全身症状 (Somatic Symptoms General) - （如四肢沉重，背部、头部、肌肉疼痛，易疲劳）[0-2分]
      14. 性症状 (Genital Symptoms) - （如性欲减退、月经紊乱等）[0-2分]
      15. 疑病 (Hypochondriasis) [0-4分]
      16. 体重减轻 (Loss of Weight) [0-2分]
      17. 自知力 (Insight) [0-2分]

      患者17道题依次得分：{scoresDetail}
      患者总得分：{totalScore}

      总分范围：0-52分（不同题目满分不同，不是简单的17×4）
      临床分级：
      <8分：无抑郁
      8-17分：轻度抑郁
      18-24分：中度抑郁
      ≥25分：重度抑郁

      请根据患者的测评结果，撰写一份300字的临床分析报告，包括：
      1. 抑郁总体严重程度评估
      2. 核心抑郁症状分析（如情绪低落、兴趣减退、精力下降等）
      3. 自杀风险评估（重点关注第3题得分）
      4. 睡眠障碍类型分析（初段、中段、末段失眠）
      5. 伴随焦虑症状分析（如有）
      6. 对社交和职业功能的影响评估
      7. 紧急程度评估和专业建议（是否需要药物治疗、心理治疗、住院治疗等）
      ''',
      indexDescriptions: {
        'scoresDetail': '每道题的得分，用顿号分隔'
      },
      interpretationGuidelines: {
        '无抑郁': '精神状态良好，处于正常范围内',
        '轻度抑郁': '可能存在轻度抑郁症状，建议关注近期压力源，保持规律作息',
        '中度抑郁': '症状已达中度抑郁水平，建议尽快寻求心理咨询或精神科医生的帮助',
        '重度抑郁': '各种症状均比较严重，强烈建议立即前往医院精神科就诊'
      },
    );

    // ----------------------
    // MoCA 量表提示词
    // ----------------------
    _paradigms['Scales-MoCA'] = CognitiveParadigm(
      id: 'Scales-MoCA',
      chineseName: '蒙特利尔认知评估量表',
      category: '神经心理认知评估',
      scientificDescription: '''
        患者完成了 MoCA（Montreal Cognitive Assessment）中文版认知评估，总分 30 分，覆盖 7 个核心认知域：
        
        【视空间与执行功能】（共 5 分）
        包含三项任务：交替连线（按 1—甲—2—乙—3—丙—4—丁—5—戊 顺序连线）、立方体临摹、画钟测试（轮廓、数字、指针各 1 分）。该模块评估视空间建构能力、执行计划与视觉注意分配，对顶叶-额叶环路功能高度敏感。画钟是额叶执行功能受损的常用筛查指标，临摹表现则反映右侧顶叶的视空间加工完整性。
        
        【命名】（共 3 分）
        出示三张动物图片（狮子、犀牛、骆驼），要求患者说出名称。该任务评估语义记忆提取与词汇产出能力，对左侧颞叶前部及颞极皮层的语义加工功能具有提示意义。
        
        【注意】（共 6 分）
        涵盖四项子任务：数字顺背（2-1-8-5-4）、数字倒背（7-4-2）、警觉性字母敲击任务（听到"A"时敲击桌面，错误≤2 个得 1 分）、连续减 7（100—93—86—79—72—65，答对 4—5 次得 3 分，2—3 次得 2 分，1 次得 1 分）。该模块综合评估选择性注意、工作记忆维持、认知灵活性与计算能力，对前额叶背外侧皮层及前扣带回功能敏感。其中连续减 7 的阶梯赋分（0/1/2/3）比传统对错判定更能反映注意功能的梯度性损害。
        
        【语言】（共 3 分）
        包含句子复述（准确复述两句复杂句，每句 1 分）和词语流畅性（1 分钟内说出≥11 个动物名称得 1 分）。复述任务评估语言理解和表达通路的功能完整性，对左侧颞叶-额叶语言网络敏感；词语流畅性则反映执行功能驱动的语义检索策略与词汇储备量，对额叶及颞叶功能的协同状态具有提示意义。
        
        【抽象思维】（共 2 分）
        要求患者概括两对词语的共性（火车与自行车——均为交通工具；手表与尺子——均为测量/计时工具）。该任务评估概念形成与逻辑抽象能力，对前额叶皮层功能高度依赖，是区分皮质性痴呆与皮质下痴呆的重要参考指标。
        
        【延迟回忆】（共 5 分）
        在前述干扰任务（连续减 7 和字母警觉）后，要求患者自由回忆先前学习的 5 个词语（面孔、天鹅绒、教堂、菊花、红色），仅统计未经提示的回忆数。该指标是阿尔茨海默病的核心筛查维度，反映海马及内侧颞叶的记忆巩固与长时提取功能。如患者经分类提示后仍能回忆，提示信息存储可能保留（支持皮质下病变特征）。
        
        【定向】（共 6 分）
        询问当前日期（年/月/日/星期）和地点（城市/所在位置），每项 1 分。定向障碍是认知损害晚期的敏感指标，对意识清晰度和环境知觉的整体状态具有快速筛评价值。
        
        患者各计分项得分：{scoresDetail}
        患者最终总分（已按规则执行教育校正）：{totalScore} / 30
        患者受教育年限：{educationYears} 年
        
        重要：{totalScore} 是本次评估的最终报告总分，已包含所有必要的教育校正处理（若适用），请直接基于此分数进行临床判读，无需再自行推算或调整任何校正值。
        
        临床分级参考（原始文献以 ≥26 分为正常界值，以下分级供临床参考）：
        • 26—30 分：认知功能正常
        • 18—25 分：提示轻度认知损害（MCI）可能
        • 10—17 分：提示中度认知障碍可能
        • 0—9 分：提示重度认知障碍可能
        
        请根据测评结果撰写 300 字临床分析报告，内容包括：整体认知水平定位、各认知域强弱项分布、可能的认知损害模式推测（如阿尔茨海默病型——延迟回忆显著受损；血管性——执行/注意受损突出；额颞叶型——语言/抽象损害为主），以及结合教育年限校正的解读和进一步检查建议（如神经心理学成套评估、头颅 MRI、生物标志物检测等）。
      ''',
      indexDescriptions: {
        'scoresDetail': '各计分项得分，按 MoCA 30 个计分点顺序排列，各项之间用中文顿号分隔。顺序为：连线 1、临摹 1、画钟轮廓 1、画钟数字 1、画钟指针 1、命名狮子 1、命名犀牛 1、命名骆驼 1、数字顺背 1、数字倒背 1、警觉性 1、连续减 7 得分（0—3）、复述句一 1、复述句二 1、词语流畅性 1、抽象火车-自行车 1、抽象手表-尺子 1、延迟回忆 5 个词各 1 分、定向 6 项各 1 分。例如“1、1、1、1、1、1、1、1、1、1、1、3、1、1、1、1、1、1、1、1、1、1、1、1、1、1、1、1、1、1”共 30 项'
      },
      interpretationGuidelines: {
        '正常': '认知功能在正常年龄预期范围内，无需进一步干预，建议保持认知活跃生活方式并定期健康随访',
        '轻度损害': '符合轻度认知损害（MCI）临床筛查特征，建议完善神经心理学全套评估及病因学检查，3—6 个月后复查追踪认知动态变化',
        '中度损害': '符合中度认知障碍筛查特征，需全面病因学评估（神经退行性/血管性/代谢性等），制定药物与非药物综合干预方案',
        '重度损害': '符合重度认知障碍筛查特征，认知功能显著衰退，需启动全面照护计划及多学科团队管理，重点关注安全防护与生活质量维持'
      },
    );

    // ----------------------
    // M-CHAT-R 量表提示词
    // ----------------------
    _paradigms['Scales-MCHATR'] = CognitiveParadigm(
      id: 'Scales-MCHATR',
      chineseName: '幼儿自闭症改良筛查量表（修订版）',
      category: '儿童发育筛查',
      scientificDescription: '''
      患者完成了M-CHAT-R（Modified Checklist for Autism in Toddlers, Revised）标准筛查，共20题。

      评分规则（风险判定）：
      第2、5、12题：回答“是”为风险项，计1分（反向计分）
      其余17题：回答“否”为风险项，计1分（正向计分）

      患者20道题依次得分：{scoresDetail}
      患者总得分：{totalScore}

      临床分级标准（总分20分）：
      0-2分：低风险 → 筛查通过，建议常规发育监测
      3-7分：中等风险 → 建议进行M-CHAT-R随访面谈（Follow-up Interview）
      8-20分：高风险 → 强烈建议立即转诊进行全面的自闭症谱系障碍诊断评估

      请根据患者的测评结果，撰写一份300字的临床分析报告，包括：
      1. 自闭症谱系障碍风险等级评估
      2. 社交互动与共同注意能力分析（如指向、分享兴趣、眼神接触）
      3. 沟通与象征性游戏能力评估
      4. 重复刻板行为与感觉异常表现
      5. 专业转诊与早期干预建议
      ''',
      indexDescriptions: {
        'scoresDetail': '每道题的得分（0或1），用顿号分隔，共20个，顺序与标准M-CHAT-R问卷一致'
      },
      interpretationGuidelines: {
        '低风险': '自闭症特征不明显，建议常规发育监测',
        '中等风险': '存在部分自闭症特征，需进一步面谈确认',
        '高风险': '高度提示自闭症谱系障碍可能，需立即专业评估'
      },
    );


    // ----------------------
    // MMSE 量表提示词
    // ----------------------
    _paradigms['Scales-MMSE'] = CognitiveParadigm(
      id: 'Scales-MMSE',
      chineseName: '简易精神状态检查量表',
      category: '老年认知评估',
      scientificDescription: '''
        患者完成了 MMSE（Mini-Mental State Examination）标准认知评估，总分 30 分，覆盖 5 个核心认知域：
        
        【定向力】（共 10 分）
        评估患者对时间和地点的感知能力。时间定向询问年份、季节、月份、日期、星期；地点定向询问国家、省份、城市、当前所在地及楼层。该维度反映患者对外部环境的意识清晰度，是筛查意识混浊和谵妄的基础指标。
        
        【即刻记忆】（共 3 分）
        要求患者立即复述 3 个不相关词语（皮球、国旗、树木），记录第一遍正确回忆数。该任务评估短时听觉言语记忆的编码与即时提取能力，对颞叶内侧（特别是海马）功能敏感。
        
        【注意力与计算力】（共 5 分）
        要求患者从 100 连续减 7，共 5 次（93—86—79—72—65）。该任务同时涉及工作记忆维持、算术运算和注意持续性，对前额叶-顶叶环路功能依赖较高。若患者无法完成，可切换为倒背“瑞雪兆丰年”，按正确字数计分。
        
        【延迟回忆】（共 3 分）
        在干扰任务（连续减 7）后，要求患者回忆先前学习的 3 个词语。该指标反映记忆巩固与长时提取能力，是区分正常老化与病理性遗忘的关键指标，对海马及内侧颞叶功能高度敏感。
        
        【语言与视空间能力】（共 9 分）
        涵盖命名（手表、铅笔）、复述（“四十四只石狮子”）、三步指令（拿纸→对折→放大腿）、阅读理解（“闭上您的眼睛”并执行）、自发书写（完整句子）以及交叉五边形临摹。该综合模块评估语言理解、表达、执行功能及视空间建构能力，对左侧半球语言区、前额叶执行系统及右侧顶叶视空间功能均有涉及。
        
        患者各题目得分：{scoresDetail}
        患者总得分：{totalScore} / 30
        患者教育程度：{educationLevel}
        
        临床分级参考（总分 30 分）：
        • 27—30 分：认知功能正常
        • 24—26 分：可疑认知损害
        • 20—23 分：轻度认知损害
        • 10—19 分：中度认知损害
        • 0—9 分：重度认知损害
        
        教育程度校正界值（张明园修订版，低于界值提示认知损害）：
        • 文盲 ≤ 17 分
        • 小学 ≤ 20 分
        • 初中及以上 ≤ 24 分
        
        请根据测评结果撰写 300 字临床分析报告，内容包括：整体认知水平定位、各认知域强弱项分析、可能的认知损害类型提示（如阿尔茨海默病、血管性痴呆等）、教育程度对结果的校正解读，以及后续检查建议（如影像学、神经心理学专科评估）。
      ''',
      indexDescriptions: {
        'scoresDetail': '各计分项得分，按 MMSE 19 个计分项顺序排列（时间定向 5 项、地点定向 5 项、即刻记忆 1 项、注意与计算 1 项、延迟回忆 1 项、命名 2 项、复述 1 项、三步指令 3 项、阅读理解 1 项、书写 1 项、临摹 1 项），各项之间用中文顿号分隔，例如“1、1、1、1、1、1、1、1、1、1、3、5、3、2、1、3、1、1、1”'
      },
      interpretationGuidelines: {
        '正常': '各认知域功能均在正常范围，无需特殊干预，建议定期随访',
        '可疑损害': '存在临界水平认知波动，建议 3—6 个月内复查或进行更详细神经心理评估',
        '轻度损害': '符合轻度认知障碍（MCI）临床标准，建议完善病因学检查并定期追踪',
        '中度损害': '符合痴呆综合征诊断标准，需全面评估病因（神经退行性、血管性等），制定综合干预方案',
        '重度损害': '严重认知功能衰退，需启动全面照护计划及多学科团队管理'
      },
    );

    // ----------------------
    // MAUQ 量表提示词
    // ----------------------
    _paradigms['Scales-MAUQ'] = CognitiveParadigm(
      id: 'Scales-MAUQ',
      chineseName: '移动应用可用性问卷',
      category: '临床量表',
      scientificDescription: '''
        用户完成了 MAUQ（mHealth App Usability Questionnaire）量表，该量表用于评估移动健康应用的可用性，共21道题，采用7级李克特量表：
        1 = 非常同意
        2 = 同意
        3 = 有些同意
        4 = 一般
        5 = 有些不同意
        6 = 不同意
        7 = 非常不同意
        
        21道题的顺序是：
        1. 该应用程序是容易使用的
        2. 对我来说，学习使用该应用程序是容易的
        3. 我喜欢该应用程序的界面
        4. 该应用程序里的信息非常具有条理性，我可以很容易找到我需要的信息
        5. 我在各种公共场合都能自在的使用该应用程序
        6. 使用该应用程序不会占用我太多时间
        7. 我会再次使用该应用程序
        8. 总体来说，我对该应用程序是满意的
        9. 每当我在使用该应用程序有一个错误操作时，我可以轻易并且很快的修正过来
        10. 这款移动医疗应用提供医疗保健服务的方式易于让用户接受
        11. 该应用程序给出足够的反馈和信息，以便让我知道我的步骤所处的进度
        12. 页面切换的方式和过程是统一的
        13. 该应用程序的界面允许我使用它提供的所有功能(比如输入信息，回应提醒，和阅读信息）
        14. 该应用程序拥有我所期待的所有功能和处理能力
        15. 该应用程序对我的健康有益
        16. 该应用程序改善了我获得医疗服务的途径
        17. 该应用程序有助于我更有效的管理我的健康状况
        18. 该应用程序使我与我的医护人员的交流变得方便
        19. 使用该应用程序，让我有了更多和我的医护人员互相交流的机会
        20. 我相信我的医护人员能收到我使用该应用程序发送的任何信息
        21. 我感觉使用该应用程序与我的医护人员交流很舒服
        
        打分原则：
        非常同意 = 1分
        同意 = 2分
        有些同意 = 3分
        一般 = 4分
        有些不同意 = 5分
        不同意 = 6分
        非常不同意 = 7分
        
        MAUQ 量表采用平均分进行评估（总分/21），分数越低代表可用性越高：
        - 平均分 ≤ 2.0：高可用性
        - 平均分 ≤ 3.5：良好可用性
        - 平均分 ≤ 4.5：中等可用性
        - 平均分 > 4.5：低可用性
        
        现在用户21道题依次得分：{scoresDetail}
        用户平均得分：{averageScore}（总分：{totalScore}）
        请根据用户的测评结果，写300字的分析，包括：
        1. 总体可用性评估
        2. 各维度的优劣势分析（易用性、信息与界面、满意度、反馈与恢复、功能完整性、有用性、医患沟通）
        3. 具体改进建议或使用建议
        ''',
      indexDescriptions: {
        'scoresDetail': '每道题的得分，用顿号分隔',
        'averageScore': '平均分（总分/21）',
        'totalScore': '总分'
      },
      interpretationGuidelines: {
      },
    );
  }

  /// 注册新范式
  void registerParadigm(CognitiveParadigm paradigm) {
    _paradigms[paradigm.id] = paradigm;
  }

  /// 获取所有可用范式
  List<CognitiveParadigm> getAvailableParadigms() {
    return _paradigms.values.toList();
  }

  /// 核心分析函数
  Future<CognitiveAnalysisResult> analyze({
    required String paradigmId,
    required List<String> indexList,
    Map<String, dynamic>? rawData, // 原始数据（可选）
    String? participantInfo, // 被试信息
    String? clinicalContext, // 临床背景
  }) async {
    final paradigm = _paradigms[paradigmId];
    if (paradigm == null) {
      throw Exception('未找到范式: $paradigmId');
    }

    final prompt = _buildCognitiveAnalysisPrompt(
      paradigm: paradigm,
      indexList: indexList,
      rawData: rawData,
      participantInfo: participantInfo,
      clinicalContext: clinicalContext,
    );

    try {
      final messages = [ChatMessage.humanText(prompt)];
      final response = await _chatModel.invoke(PromptValue.chat(messages));

      return CognitiveAnalysisResult(
        paradigmId: paradigmId,
        paradigmName: paradigm.chineseName,
        category: paradigm.category,
        analyzedIndices: indexList,
        rawAnalysis: response.firstOutputAsString,
        interpretationGuidelines: paradigm.interpretationGuidelines,
        timestamp: DateTime.now(),
      );
    } catch (e) {
      print('分析失败: $e');
      rethrow;
    }
  }

  String _buildCognitiveAnalysisPrompt({
    required CognitiveParadigm paradigm,
    required List<String> indexList,
    Map<String, dynamic>? rawData,
    String? participantInfo,
    String? clinicalContext,
  }) {
    // 临床量表
    if(paradigm.id.startsWith("Scales-")){
      // paradigm.scientificDescription 中是带占位符( ${indexKey} )的描述, rawData 中是实际数据(indexKey: 指标值),需要用 rawData 替换占位符
      return paradigm.scientificDescription.replaceAllMapped(RegExp(r'\{([^}]+)\}'), (match) {
        final indexKey = match.group(1);
        if (indexKey != null && rawData != null && rawData.containsKey(indexKey)) {
          return rawData[indexKey].toString();
        }
        return match.group(0)!;
      });
    }

    // 认知范式
    final selectedIndices = indexList.map((id) {
      final desc = paradigm.indexDescriptions[id];
      return desc != null ? '• $id: $desc' : '• $id: 未定义指标';
    }).join('\n');

    return '''
# 认知测评分析报告生成

## 范式信息
- **范式ID**: ${paradigm.id}
- **范式名称**: ${paradigm.chineseName}
- **所属领域**: ${paradigm.category}

## 科学背景
${paradigm.scientificDescription}

## 待分析指标
${selectedIndices}

## 分析数据${rawData != null ? '\n${_formatRawData(rawData)}' : ''}

## 被试信息${participantInfo != null ? '\n$participantInfo' : ''}

## 临床背景${clinicalContext != null ? '\n$clinicalContext' : ''}

## 分析要求
作为认知神经科学专家，请基于以上信息生成专业分析报告：

### 1. 整体认知功能评估
- 主要优势领域
- 潜在认知缺陷
- 整体功能水平判断

### 2. 分维度详细分析
对每个分析指标进行解释：
- 该指标的认知意义
- 当前表现水平（基于常规常模）
- 可能的认知机制解释

### 3. 认知模式识别
- 是否存在特征性认知模式？
- 各指标间的一致性/矛盾性？
- 与常见认知障碍模式的匹配度？

### 4. 神经机制推论
- 可能涉及的脑区/网络
- 神经递质系统推测

### 5. 临床/应用建议
- 干预训练重点
- 进一步的评估建议
- 日常功能影响预估

请使用专业但清晰的学术语言，引用相关研究证据，避免过度解读。
''';
  }

  String _formatRawData(Map<String, dynamic> data) {
    return data.entries.map((e) => '- ${e.key}: ${e.value}').join('\n');
  }
}

/// 认知范式数据结构
class CognitiveParadigm {
  final String id;
  final String chineseName;
  final String category; // 注意力、记忆、决策等
  final String scientificDescription;
  final Map<String, String> indexDescriptions;
  final Map<String, String> interpretationGuidelines;

  CognitiveParadigm({
    required this.id,
    required this.chineseName,
    required this.category,
    required this.scientificDescription,
    required this.indexDescriptions,
    required this.interpretationGuidelines,
  });
}

/// 分析结果
class CognitiveAnalysisResult {
  final String paradigmId;
  final String paradigmName;
  final String category;
  final List<String> analyzedIndices;
  final String rawAnalysis;
  final Map<String, String> interpretationGuidelines;
  final DateTime timestamp;

  CognitiveAnalysisResult({
    required this.paradigmId,
    required this.paradigmName,
    required this.category,
    required this.analyzedIndices,
    required this.rawAnalysis,
    required this.interpretationGuidelines,
    required this.timestamp,
  });

  String formatReport() {
    return '''
==================================================
认知测评分析报告
==================================================
范式：$paradigmName ($paradigmId)
领域：$category
分析时间：${timestamp.toLocal()}
分析指标：${analyzedIndices.join(', ')}

解读指南：
${_formatGuidelines()}

详细分析：
--------------------------------------------------
$rawAnalysis
--------------------------------------------------
''';
  }

  String _formatGuidelines() {
    return interpretationGuidelines.entries
        .map((e) => '- ${e.key}: ${e.value}')
        .join('\n');
  }

  Map<String, dynamic> toJson() {
    return {
      'paradigm': {
        'id': paradigmId,
        'name': paradigmName,
        'category': category,
      },
      'analysis': {
        'indices': analyzedIndices,
        'content': rawAnalysis,
        'timestamp': timestamp.toIso8601String(),
      },
      'guidelines': interpretationGuidelines,
    };
  }
}
