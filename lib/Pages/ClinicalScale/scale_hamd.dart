import 'package:cognitive_psychological_assessment_system/main.dart';
import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:epstudio_base_flutter/epstudio_base_flutter.dart' as base;
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import '../../Common/Algorithms/paradigm_analyzer.dart';
import '../../Model/report_model.dart';

void main() {
  runApp(const HAMDApp());
}

// ----------------------
// 1. 基础配置
// ----------------------
class AppScrollBehavior extends MaterialScrollBehavior {
  @override
  Set<PointerDeviceKind> get dragDevices => {
    PointerDeviceKind.touch,
    PointerDeviceKind.mouse,
    PointerDeviceKind.trackpad,
  };
}

// ----------------------
// 2. 应用入口
// ----------------------
class HAMDApp extends StatelessWidget {
  const HAMDApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'HAMD Assessment',
      scrollBehavior: AppScrollBehavior(),
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF4F6F8),
        // 参考截图：HAMD 分配为沉稳的蓝色
        primaryColor: const Color(0xFF1976D2),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1976D2),
          background: const Color(0xFFF4F6F8),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          elevation: 0.5,
          scrolledUnderElevation: 0,
        ),
      ),
      home: const HAMDAssessmentPage(),
    );
  }
}

// ----------------------
// 3. 数据定义 (HAMD-17 标准数据)
// ----------------------
// HAMD 的特殊性在于不同题目有不同的选项分值（有的0-4，有的0-2）
final List<Map<String, dynamic>> hamdData = [
  {
    "question": "1. 抑郁情绪 (Depressed Mood)",
    "desc": "（悲观、沮丧、无助、无望感）",
    "options": [
      {"label": "无：无相关情绪", "score": 0},
      {"label": "轻度：只在问到时才诉述", "score": 1},
      {"label": "中度：在言语中自发表达", "score": 2},
      {"label": "重度：不用言语也可以从表情、姿势、声音或哭泣中流露", "score": 3},
      {"label": "极重度：病人的自发语言和非语言均表现出极端的情绪低落", "score": 4},
    ]
  },
  {
    "question": "2. 有罪感 (Guilt)",
    "desc": null,
    "options": [
      {"label": "无", "score": 0},
      {"label": "轻度：责备自己，感到自己已连累他人", "score": 1},
      {"label": "中度：认为自己犯了罪，或反复思考过去的错误", "score": 2},
      {"label": "重度：现在的病是惩罚，或有妄想性罪恶观念", "score": 3},
      {"label": "极重度：听到指责或谴责的声音和幻视（幻觉）", "score": 4},
    ]
  },
  {
    "question": "3. 自杀 (Suicide)",
    "desc": null,
    "options": [
      {"label": "无", "score": 0},
      {"label": "轻度：觉得活着没有意义", "score": 1},
      {"label": "中度：希望自己已经死去，或常有与死有关的念头", "score": 2},
      {"label": "重度：有自杀观念或动作", "score": 3},
      {"label": "极重度：有严重的自杀企图", "score": 4},
    ]
  },
  {
    "question": "4. 入睡困难 (Insomnia Early)",
    "desc": "（初段失眠）",
    "options": [
      {"label": "无：入睡不困难", "score": 0},
      {"label": "轻度：主诉有时有入睡困难（超过30分钟）", "score": 1},
      {"label": "重度：每夜均有入睡困难", "score": 2},
    ]
  },
  {
    "question": "5. 睡眠不深 (Insomnia Middle)",
    "desc": "（中段失眠）",
    "options": [
      {"label": "无", "score": 0},
      {"label": "轻度：睡眠浅多梦，易醒", "score": 1},
      {"label": "重度：半夜醒来（任何一次），如起床活动（不包括如厕）", "score": 2},
    ]
  },
  {
    "question": "6. 早醒 (Insomnia Late)",
    "desc": "（末段失眠）",
    "options": [
      {"label": "无", "score": 0},
      {"label": "轻度：早醒，但能重新入睡", "score": 1},
      {"label": "重度：早醒后无法重新入睡", "score": 2},
    ]
  },
  {
    "question": "7. 工作和兴趣 (Work and Activities)",
    "desc": null,
    "options": [
      {"label": "无", "score": 0},
      {"label": "轻度：提不起劲，感觉疲乏无力或不能从中得到乐趣", "score": 1},
      {"label": "中度：对于日常活动或兴趣丧失", "score": 2},
      {"label": "重度：工作效率下降或停止工作", "score": 3},
      {"label": "极重度：因病无法进行任何工作或生活自理", "score": 4},
    ]
  },
  {
    "question": "8. 迟滞 (Retardation)",
    "desc": "（指思维和语言缓慢，注意力难以集中，甚至运动迟缓）",
    "options": [
      {"label": "无", "score": 0},
      {"label": "轻度：精神检查中发现轻度迟缓", "score": 1},
      {"label": "中度：精神检查中发现明显迟缓", "score": 2},
      {"label": "重度：精神检查进行困难", "score": 3},
      {"label": "极重度：完全木僵", "score": 4},
    ]
  },
  {
    "question": "9. 激越 (Agitation)",
    "desc": "（焦虑不安、坐立不宁）",
    "options": [
      {"label": "无", "score": 0},
      {"label": "轻度：检查时有些心神不定", "score": 1},
      {"label": "中度：明显的心神不定或摆弄手", "score": 2},
      {"label": "重度：不能静坐", "score": 3},
      {"label": "极重度：搓手，咬手指，扯头发，咬嘴唇", "score": 4},
    ]
  },
  {
    "question": "10. 精神性焦虑 (Anxiety Psychic)",
    "desc": null,
    "options": [
      {"label": "无", "score": 0},
      {"label": "轻度：主观紧张易激惹", "score": 1},
      {"label": "中度：为小事担心", "score": 2},
      {"label": "重度：表情忧虑或从谈话中流露", "score": 3},
      {"label": "极重度：显著的惊恐", "score": 4},
    ]
  },
  {
    "question": "11. 躯体性焦虑 (Anxiety Somatic)",
    "desc": "（指焦虑的生理伴随症状，如口干、腹胀、腹泻、打嗝、腹绞痛、心悸等）",
    "options": [
      {"label": "无", "score": 0},
      {"label": "轻度", "score": 1},
      {"label": "中度：症状肯定存在", "score": 2},
      {"label": "重度：症状严重，影响生活", "score": 3},
      {"label": "极重度：功能严重受损", "score": 4},
    ]
  },
  {
    "question": "12. 胃肠道症状 (Somatic Symptoms GI)",
    "desc": null,
    "options": [
      {"label": "无", "score": 0},
      {"label": "轻度：食欲减退，但能进食", "score": 1},
      {"label": "重度：进食需人强迫或请求", "score": 2},
    ]
  },
  {
    "question": "13. 全身症状 (Somatic Symptoms General)",
    "desc": "（如四肢沉重，背部、头部、肌肉疼痛，易疲劳）",
    "options": [
      {"label": "无", "score": 0},
      {"label": "轻度：四肢沉重，背痛，头痛，肌痛，乏力", "score": 1},
      {"label": "重度：症状明显", "score": 2},
    ]
  },
  {
    "question": "14. 性症状 (Genital Symptoms)",
    "desc": "（如性欲减退、月经紊乱等）",
    "options": [
      {"label": "无", "score": 0},
      {"label": "轻度：轻度减退", "score": 1},
      {"label": "重度：完全缺乏/无", "score": 2},
    ]
  },
  {
    "question": "15. 疑病 (Hypochondriasis)",
    "desc": null,
    "options": [
      {"label": "无", "score": 0},
      {"label": "轻度：对身体过分关注", "score": 1},
      {"label": "中度：反复考虑健康问题", "score": 2},
      {"label": "重度：有疑病妄想", "score": 3},
      {"label": "极重度：伴有幻觉的疑病妄想", "score": 4},
    ]
  },
  {
    "question": "16. 体重减轻 (Loss of Weight)",
    "desc": null,
    "options": [
      {"label": "无", "score": 0},
      {"label": "轻度：一周内体重减轻 >0.5kg", "score": 1},
      {"label": "重度：一周内体重减轻 >1kg", "score": 2},
    ]
  },
  {
    "question": "17. 自知力 (Insight)",
    "desc": null,
    "options": [
      {"label": "无：知道自己病了，并承认", "score": 0},
      {"label": "轻度：承认病了，但归咎于吃坏东西、劳累等非精神原因", "score": 1},
      {"label": "重度：完全否认有病", "score": 2},
    ]
  },
];

// ----------------------
// 4. 测评主页面
// ----------------------
class HAMDAssessmentPage extends StatefulWidget {
  const HAMDAssessmentPage({super.key});

  @override
  State<HAMDAssessmentPage> createState() => _HAMDAssessmentPageState();
}

class _HAMDAssessmentPageState extends State<HAMDAssessmentPage> {
  final Map<int, int> _answers = {};
  final ScrollController _scrollController = ScrollController();

  String evaluationType = "evaluationClinicalScales";

  addEvaluationRecord(EvaluationRecordsVO recordsVO) async {
    var result = await EPStudioCtl.instance.supabaseCtl.addEvaluationRecord(recordsVO);
    print("result 添加评估报告: ${result}");
    if (result.result) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('报告已上传')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('报告上传失败')),
      );
    }
  }

  int get totalScore => _answers.values.fold(0, (sum, score) => sum + score);
  bool get isComplete => _answers.length == hamdData.length;

  // HAMD-17 评分标准 (一般参考标准)
  Map<String, dynamic> getResultInterpretation(int score) {
    if (score < 8) {
      return {
        "level": "无抑郁",
        "desc": "您的精神状态良好，处于正常范围内。",
        "color": Colors.green
      };
    } else if (score <= 17) {
      return {
        "level": "轻度抑郁",
        "desc": "可能存在轻度抑郁症状。建议关注近期压力源，保持规律作息。",
        "color": Colors.blue
      };
    } else if (score <= 24) {
      return {
        "level": "中度抑郁",
        "desc": "您的症状已达中度抑郁水平。建议尽快寻求心理咨询或精神科医生的帮助。",
        "color": Colors.orange
      };
    } else {
      return {
        "level": "重度抑郁",
        "desc": "您的各种症状均比较严重。强烈建议立即前往医院精神科就诊，进行药物或心理治疗。",
        "color": Colors.red
      };
    }
  }

  // 提交并跳转到结果页
  Future<void> _submit() async {
    if (!isComplete) {
      // 找到第一个没填的题目索引
      int firstUnanswered = -1;
      for (int i = 0; i < hamdData.length; i++) {
        if (!_answers.containsKey(i)) {
          firstUnanswered = i;
          break;
        }
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("请完成第 ${firstUnanswered + 1} 题"),
          backgroundColor: Colors.red.shade400,
          behavior: SnackBarBehavior.floating,
        ),
      );
      // 也可以加上自动滚动到未答题目位置的逻辑
      return;
    }

    final resultData = getResultInterpretation(totalScore);

    // 计算满分 (注意：HAMD不同题目满分不同，需动态计算)
    int maxScore = 0;
    for (var item in hamdData) {
      List opts = item['options'];
      int itemMax = 0;
      for(var opt in opts) {
        if(opt['score'] > itemMax) itemMax = opt['score'];
      }
      maxScore += itemMax;
    }

    // 提取题目得分数据
    final List<int> questionScores = [];
    for (int i = 0; i < hamdData.length; i++) {
      questionScores.add(_answers[i] ?? 0);
    }

    var nowTime = base.DateUtils.dateToStr();
    String id = StringUtil.uuid();
    String name = "HAMD 汉密尔顿抑郁量表";
    Map map = {"sub": "汉密尔顿抑郁"};
    ReportModel reportModel = ReportModel(
        id: id,
        name: name,
        totalScore: totalScore,
        maxScore: maxScore,
        type: map["sub"],
        severityLevel: resultData['level'],
        updateTime: nowTime,
        color: resultData['color'],
        desc: resultData['desc'],
        questionScores: questionScores,
        AIDesc: ''
    );
    var res = GuineaPigCtl.instance.getCurrentGuineaPig();
    // print("res getCurrentGuineaPig : ${res}");
    GuineaPig? guineaPig;
    if (res.data != null) {
      guineaPig = res.data;
    }
    EvaluationRecordsVO recordsVO = EvaluationRecordsVO(
        id: id,
        evaluationName : name,
        evaluationType: evaluationType,
        subjects: {guineaPig?.id ?? "" : {}},
        reportData : reportModel.toJson(),
        startTime: nowTime,
        endTime: nowTime
    );
    addEvaluationRecord(recordsVO);

    final bool? shouldReset = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AssessmentResultPage(
          score: totalScore,
          maxScore: maxScore,
          resultData: resultData,
          questionScores: questionScores,
          id: id,
        ),
      ),
    );

    if (shouldReset == true) {
      setState(() {
        _answers.clear();
        _scrollController.animateTo(0,
            duration: const Duration(milliseconds: 10), curve: Curves.easeOut);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).primaryColor;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              // 参考截图：HAMD 使用类似 User/Form 的 Icon (Assignment Ind)
              child: Icon(Icons.assignment_ind, color: primaryColor),
            ),
            const SizedBox(width: 12),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('HAMD 汉密尔顿抑郁量表',
                    style:
                    TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                Text('Hamilton Depression Rating Scale',
                    style: TextStyle(fontSize: 11, color: Colors.grey)),
              ],
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            color: Colors.white,
            child: const Text(
              "该量表通常由经过培训的专业人员进行评定。如果是自评，请根据过去一周内您的情况，选择最符合的一项。",
              style: TextStyle(color: Colors.grey, height: 1.5, fontSize: 13),
            ),
          ),
          Expanded(
            child: ListView.separated(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: hamdData.length,
              separatorBuilder: (ctx, index) => const SizedBox(height: 16),
              itemBuilder: (context, index) {
                final data = hamdData[index];
                return QuestionCard(
                  index: index,
                  questionText: data['question'],
                  description: data['desc'], // HAMD 有额外的描述
                  options: List<Map<String, dynamic>>.from(data['options']),
                  selectedScore: _answers[index],
                  activeColor: primaryColor,
                  onSelect: (score) {
                    setState(() {
                      _answers[index] = score;
                    });
                  },
                );
              },
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: Row(
          children: [
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "进度: ${_answers.length}/${hamdData.length}",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: isComplete ? primaryColor : Colors.grey,
                  ),
                ),
                const SizedBox(height: 4),
                SizedBox(
                  width: 100,
                  height: 4,
                  child: LinearProgressIndicator(
                    value: _answers.length / hamdData.length,
                    backgroundColor: Colors.grey[200],
                    valueColor: AlwaysStoppedAnimation<Color>(primaryColor),
                    borderRadius: BorderRadius.circular(2),
                  ),
                )
              ],
            ),
            const Spacer(),
            ElevatedButton(
              onPressed: _submit,
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
                padding:
                const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
              child: const Text("查看结果",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }
}

// ----------------------
// 5. 结果页面 (复用风格)
// ----------------------
class AssessmentResultPage extends StatefulWidget {
  final int score;
  final int maxScore;
  final Map<String, dynamic> resultData;
  final List<int> questionScores;
  final String id;

  const AssessmentResultPage({
    super.key,
    required this.score,
    required this.maxScore,
    required this.resultData,
    required this.questionScores,
    required this.id
  });

  @override
  State<AssessmentResultPage> createState() => _AssessmentResultPageState();
}

class _AssessmentResultPageState extends State<AssessmentResultPage> {
  String? analysisContent;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    // 异步获取大模型分析结果
    _fetchAnalysisResult();
  }

  updateEvaluationRecord(EvaluationRecordsVO recordsVO) async {
    var result = await EPStudioCtl.instance.supabaseCtl.updateEvaluationRecord(recordsVO);
    print("result 更新量表数据: ${result}");
    // if (result.result) {
    //   ScaffoldMessenger.of(context).showSnackBar(
    //     const SnackBar(content: Text('更新成功')),
    //   );
    // } else {
    //   ScaffoldMessenger.of(context).showSnackBar(
    //     const SnackBar(content: Text('更新失败')),
    //   );
    // }
  }

  // 调用大模型获取分析结果
  Future<void> _fetchAnalysisResult() async {
    try {
      // 构建scoresDetail字符串
      final String scoresDetail = widget.questionScores.join('、');
      
      final analyzer = CognitiveParadigmAnalyzer();
      final result1 = await analyzer.analyze(
        paradigmId: 'Scales-HAMD',
        indexList: ['scoresDetail'],
        rawData: {
          'scoresDetail': scoresDetail
        },
        participantInfo: '',
        clinicalContext: '',
      );
      
      // 提取analysis.content
      final jsonResult = result1.toJson();
      if (jsonResult.containsKey('analysis') && jsonResult['analysis'] is Map) {
        final analysis = jsonResult['analysis'] as Map;
        if (analysis.containsKey('content')) {
          String analysisContent = analysis['content'] as String;
          setState(() {
            this.analysisContent = analysisContent;
          });

          EvaluationRecordsVO recordsVO = EvaluationRecordsVO(
              id: widget.id, reportData: {"AIDesc": analysisContent});
          await updateEvaluationRecord(recordsVO);
        }
      }
    } catch (e) {
      print('获取分析结果失败: $e');
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final Color themeColor = widget.resultData['color'];
    final String level = widget.resultData['level'];
    final String description = analysisContent ?? widget.resultData['desc'];

    return Scaffold(
      appBar: AppBar(
        title: const Text("评估报告"),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 20),
            // 分数展示卡片
            Container(
              width: double.infinity,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 左侧分数展示卡片
                  Expanded(
                    flex: 1,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: themeColor.withOpacity(0.1),
                            blurRadius: 20,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          Text(
                            "总得分",
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey[800],
                            ),
                          ),
                          const SizedBox(height: 20),
                          Stack(
                            alignment: Alignment.center,
                            children: [
                              SizedBox(
                                width: 140,
                                height: 140,
                                child: CircularProgressIndicator(
                                  value: widget.score / widget.maxScore,
                                  strokeWidth: 12,
                                  backgroundColor: Colors.grey[100],
                                  valueColor: AlwaysStoppedAnimation<Color>(themeColor),
                                  strokeCap: StrokeCap.round,
                                ),
                              ),
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    "${widget.score}",
                                    style: TextStyle(
                                      fontSize: 48,
                                      fontWeight: FontWeight.bold,
                                      color: themeColor,
                                      height: 1.0,
                                    ),
                                  ),
                                  Text(
                                    "/${widget.maxScore}",
                                    style: TextStyle(
                                      fontSize: 16,
                                      color: Colors.grey[500],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          Container(
                            padding:
                            const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                            decoration: BoxDecoration(
                              color: themeColor,
                              borderRadius: BorderRadius.circular(50),
                            ),
                            child: Text(
                              level,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 20),
                  // 右侧坐标图
                  Expanded(
                    flex: 1,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: themeColor.withOpacity(0.1),
                            blurRadius: 20,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          Text(
                            "题目得分分布",
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey[800],
                            ),
                          ),
                          const SizedBox(height: 20),
                          Container(
                            width: double.infinity,
                            height: 200,
                            child: ScoreLineChart(themeColor: themeColor, questionScores: widget.questionScores),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),

            // 说明文字
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey[200]!),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.assignment_ind_rounded,
                          color: Colors.grey[700]),
                      const SizedBox(width: 8),
                      Text("结果解读",
                          style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey[800])),
                    ],
                  ),
                  const SizedBox(height: 12),
                  isLoading ? 
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircularProgressIndicator(color: themeColor),
                      const SizedBox(width: 12),
                      const Text("正在生成专业分析...", style: TextStyle(color: Colors.grey)),
                    ],
                  ) :
                  Text(
                    description,
                    style: TextStyle(
                      fontSize: 16,
                      height: 1.6,
                      color: Colors.grey[800],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.red.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.red.withOpacity(0.2)),
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.medical_services_outlined,
                            color: Colors.red, size: 20),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            "医疗免责声明：此 HAMD 量表结果仅供参考筛查，不能作为临床诊断依据。心理/精神类疾病的诊断需要专业医生综合评估。若您有自伤风险，请立即求医。",
                            style: TextStyle(
                                fontSize: 13,
                                color: Color(0xFFC62828),
                                height: 1.4),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Color(0xFFEEEEEE))),
        ),
        child: SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton(
            onPressed: () {
              Navigator.pop(context, true);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).primaryColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text(
              "重新评估",
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white),
            ),
          ),
        ),
      ),
    );
  }
}

// ----------------------
// 5. 分数连线图组件
// ----------------------
class ScoreLineChart extends StatelessWidget {
  final Color themeColor;
  final List<int> questionScores;

  const ScoreLineChart({super.key, required this.themeColor, required this.questionScores});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      child: CustomPaint(
        painter: LineChartPainter(
          scores: questionScores,
          themeColor: themeColor,
        ),
      ),
    );
  }
}

class LineChartPainter extends CustomPainter {
  final List<int> scores;
  final Color themeColor;

  LineChartPainter({required this.scores, required this.themeColor});

  @override
  void paint(Canvas canvas, Size size) {
    final double width = size.width;
    final double height = size.height;
    final double padding = 40;
    final double chartWidth = width - padding * 2;
    final double chartHeight = height - padding * 2;

    // 绘制坐标轴
    final Paint axisPaint = Paint()
      ..color = Colors.grey[300]!
      ..strokeWidth = 2;

    // X轴
    canvas.drawLine(
      Offset(padding, height - padding),
      Offset(width - padding, height - padding),
      axisPaint,
    );

    // Y轴
    canvas.drawLine(
      Offset(padding, padding),
      Offset(padding, height - padding),
      axisPaint,
    );

    // 绘制Y轴刻度和标签
    final TextPainter textPainter = TextPainter(
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    );

    // 计算最大分数值用于Y轴刻度
    int maxScoreValue = scores.isNotEmpty ? scores.reduce((a, b) => a > b ? a : b) : 4;
    if (maxScoreValue < 4) maxScoreValue = 4; // 确保至少显示到4分

    for (int i = 0; i <= maxScoreValue; i++) {
      final double y = height - padding - (i / maxScoreValue) * chartHeight;
      canvas.drawLine(
        Offset(padding - 5, y),
        Offset(padding, y),
        axisPaint,
      );

      textPainter.text = TextSpan(
        text: "$i",
        style: TextStyle(
          color: Colors.grey[600],
          fontSize: 12,
        ),
      );
      textPainter.layout();
      textPainter.paint(
        canvas,
        Offset(padding - 25, y - textPainter.height / 2),
      );
    }

    // 绘制X轴刻度和标签
    for (int i = 0; i < scores.length; i++) {
      final double x = padding + (i / (scores.length - 1)) * chartWidth;
      canvas.drawLine(
        Offset(x, height - padding),
        Offset(x, height - padding + 5),
        axisPaint,
      );

      textPainter.text = TextSpan(
        text: "${i + 1}",
        style: TextStyle(
          color: Colors.grey[600],
          fontSize: 12,
        ),
      );
      textPainter.layout();
      textPainter.paint(
        canvas,
        Offset(x - textPainter.width / 2, height - padding + 10),
      );
    }

    // 绘制Y轴单位标签
    textPainter.text = TextSpan(
      text: "分数",
      style: TextStyle(
        color: Colors.grey[600],
        fontSize: 12,
        fontWeight: FontWeight.bold,
      ),
    );
    textPainter.layout();
    textPainter.paint(
      canvas,
      Offset(padding - 30, padding - 30),
    );

    // 绘制X轴单位标签
    textPainter.text = TextSpan(
      text: "题目数量",
      style: TextStyle(
        color: Colors.grey[600],
        fontSize: 12,
        fontWeight: FontWeight.bold,
      ),
    );
    textPainter.layout();
    textPainter.paint(
      canvas,
      Offset(width - padding - textPainter.width / 2, height - padding + 30),
    );

    // 绘制数据线
    final Paint linePaint = Paint()
      ..color = themeColor
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;

    // 绘制点
    final Paint pointPaint = Paint()
      ..color = themeColor
      ..style = PaintingStyle.fill;

    final double pointRadius = 4;

    // 绘制连线
    for (int i = 0; i < scores.length - 1; i++) {
      final double x1 = padding + (i / (scores.length - 1)) * chartWidth;
      final double y1 = height - padding - (scores[i] / maxScoreValue) * chartHeight;
      final double x2 = padding + ((i + 1) / (scores.length - 1)) * chartWidth;
      final double y2 = height - padding - (scores[i + 1] / maxScoreValue) * chartHeight;

      canvas.drawLine(Offset(x1, y1), Offset(x2, y2), linePaint);
    }

    // 绘制数据点
    for (int i = 0; i < scores.length; i++) {
      final double x = padding + (i / (scores.length - 1)) * chartWidth;
      final double y = height - padding - (scores[i] / maxScoreValue) * chartHeight;

      canvas.drawCircle(Offset(x, y), pointRadius, pointPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return false;
  }
}

// ----------------------
// 6. 题目卡片组件 (增强版，支持不同选项)
// ----------------------
class QuestionCard extends StatelessWidget {
  final int index;
  final String questionText;
  final String? description;
  final List<Map<String, dynamic>> options;
  final int? selectedScore;
  final Color activeColor;
  final Function(int) onSelect;

  const QuestionCard({
    super.key,
    required this.index,
    required this.questionText,
    this.description,
    required this.options, // 通过参数传入当前题目的选项
    required this.selectedScore,
    required this.activeColor,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final bool isAnswered = selectedScore != null;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 题目头部
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isAnswered
                        ? activeColor.withOpacity(0.1)
                        : Colors.grey[100],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    "${index + 1}",
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      color: isAnswered ? activeColor : Colors.grey,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        questionText,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          height: 1.4,
                          color: Color(0xFF1F2937),
                        ),
                      ),
                      if(description != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          description!,
                          style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey[600],
                              fontStyle: FontStyle.italic
                          ),
                        ),
                      ]
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, thickness: 1, color: Color(0xFFF3F4F6)),

          // 选项区域
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Column(
              children: options.map((opt) {
                final int score = opt['score'];
                final bool isSelected = selectedScore == score;

                return InkWell(
                  onTap: () => onSelect(score),
                  borderRadius: BorderRadius.circular(8),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin:
                    const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                    padding: const EdgeInsets.symmetric(
                        vertical: 12, horizontal: 16),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? activeColor.withOpacity(0.08)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: isSelected ? activeColor : Colors.transparent,
                        width: 1.5,
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start, // 允许换行对齐
                      children: [
                        Expanded(
                          child: Text(
                            opt['label'],
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              color: isSelected ? activeColor : Colors.black87,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (isSelected)
                          Icon(Icons.check_circle_rounded,
                              color: activeColor, size: 20)
                        else
                          Icon(Icons.circle_outlined,
                              color: Colors.grey[300], size: 20),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}