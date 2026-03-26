import 'package:cognitive_psychological_assessment_system/main.dart';
import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:epstudio_base_flutter/epstudio_base_flutter.dart' as base;
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import '../../Common/Algorithms/paradigm_analyzer.dart';
import '../../Model/report_model.dart';

void main() {
  runApp(const HAMAApp());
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
class HAMAApp extends StatelessWidget {
  const HAMAApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'HAMA Assessment',
      scrollBehavior: AppScrollBehavior(),
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF5F7FA), // Dashboard 背景色
        // 参考截图：HAMA 分配为暖橙色/珊瑚色
        primaryColor: const Color(0xFFFF7043),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFFF7043),
          background: const Color(0xFFF5F7FA),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          elevation: 0.5,
          scrolledUnderElevation: 0,
        ),
      ),
      home: const HAMAAssessmentPage(),
    );
  }
}

// ----------------------
// 3. 数据定义 (HAMA 标准 14 项)
// ----------------------
// 评分标准：0=无，1=轻度，2=中度，3=重度，4=极重度
final List<Map<String, dynamic>> hamaData = [
  {
    "question": "1. 焦虑心境 (Anxious Mood)",
    "desc": "表现：担忧、对未来感到恐惧、容易被激惹等。",
    "options": hamaOptions
  },
  {
    "question": "2. 紧张 (Tension)",
    "desc": "表现：易疲劳、易惊跳、易流泪、颤抖、坐立不安、不能放松等。",
    "options": hamaOptions
  },
  {
    "question": "3. 害怕 (Fears)",
    "desc": "表现：怕黑、怕陌生人、怕独处、怕动物、怕拥挤或交通繁忙的地方等。",
    "options": hamaOptions
  },
  {
    "question": "4. 失眠 (Insomnia)",
    "desc": "表现：入睡困难、易醒、多梦、梦魇、夜惊、睡醒后有疲劳感等。",
    "options": hamaOptions
  },
  {
    "question": "5. 认知功能 (Intellectual)",
    "desc": "表现：注意力难以集中、记忆力减退（所谓的“脑子变成了浆糊”）。",
    "options": hamaOptions
  },
  {
    "question": "6. 抑郁心境 (Depressed Mood)",
    "desc": "表现：丧失兴趣、对平时爱好的活动缺乏快感、忧郁、早醒、症状昼重夜轻等。",
    "options": hamaOptions
  },
  {
    "question": "7. 躯体性焦虑：肌肉系统 (Somatic - Muscular)",
    "desc": "表现：肌肉酸痛、抽动、肢体僵硬、磨牙、声音不稳、肌肉张力增高等。",
    "options": hamaOptions
  },
  {
    "question": "8. 躯体性焦虑：感觉系统 (Somatic - Sensory)",
    "desc": "表现：耳鸣、视物模糊、冷热感、软弱无力感、刺痛感等。",
    "options": hamaOptions
  },
  {
    "question": "9. 心血管系统症状 (Cardiovascular)",
    "desc": "表现：心动过速、心悸、胸痛、血管跳动感、昏倒感、心搏脱漏等。",
    "options": hamaOptions
  },
  {
    "question": "10. 呼吸系统症状 (Respiratory)",
    "desc": "表现：胸闷、窒息感、叹息、呼吸困难等。",
    "options": hamaOptions
  },
  {
    "question": "11. 胃肠道症状 (Gastrointestinal)",
    "desc": "表现：吞咽困难、嗳气、消化不良、恶心、腹胀、腹痛、腹泻、便秘、体重减轻等。",
    "options": hamaOptions
  },
  {
    "question": "12. 生殖泌尿系统症状 (Genitourinary)",
    "desc": "表现：尿频、尿急、性欲减退、月经紊乱、勃起功能障碍等。",
    "options": hamaOptions
  },
  {
    "question": "13. 植物神经系统症状 (Autonomic)",
    "desc": "表现：口干、潮红、苍白、易出汗、头晕、紧张性头痛、毛发竖起等。",
    "options": hamaOptions
  },
  {
    "question": "14. 会谈时行为表现 (Behavior at Interview)",
    "desc": "表现：表现紧张、坐立不安、搓手、咬手指、吞咽动作、面色苍白、皱眉、腱反射亢进等。",
    "options": hamaOptions
  },
];

final List<Map<String, dynamic>> hamaOptions = [
  {"label": "0 - 无 (None)", "score": 0},
  {"label": "1 - 轻度 (Mild)", "score": 1},
  {"label": "2 - 中度 (Moderate)", "score": 2},
  {"label": "3 - 重度 (Severe)", "score": 3},
  {"label": "4 - 极重度 (Very severe)", "score": 4},
];

// ----------------------
// 4. 测评主页面
// ----------------------
class HAMAAssessmentPage extends StatefulWidget {
  const HAMAAssessmentPage({super.key});

  @override
  State<HAMAAssessmentPage> createState() => _HAMAAssessmentPageState();
}

class _HAMAAssessmentPageState extends State<HAMAAssessmentPage> {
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
  bool get isComplete => _answers.length == hamaData.length;

  // HAMA 结果解读逻辑
  // 分数越高，焦虑越重
  Map<String, dynamic> getResultInterpretation(int score) {
    if (score < 7) {
      return {
        "level": "无焦虑症状",
        "desc": "您的精神状态良好，未检测到明显的焦虑症状。",
        "color": const Color(0xFF388E3C) // Green
      };
    } else if (score < 14) {
      return {
        "level": "可能存在焦虑",
        "desc": "您可能存在轻微的焦虑迹象，建议保持观察，适当调整生活节奏。",
        "color": const Color(0xFFFBC02D) // Yellow
      };
    } else if (score < 21) {
      return {
        "level": "肯定有焦虑",
        "desc": "您目前处于中度焦虑状态，可能会感到明显的紧张不安，建议咨询心理咨询师。",
        "color": const Color(0xFFF57C00) // Orange
      };
    } else if (score < 29) {
      return {
        "level": "明显焦虑",
        "desc": "您存在明显的焦虑症状，对日常生活已造成影响，建议寻求专业医疗帮助。",
        "color": const Color(0xFFE64A19) // Deep Orange
      };
    } else {
      return {
        "level": "严重焦虑",
        "desc": "您的焦虑症状非常严重，可能伴有惊恐发作或显著躯体不适，请立即就医。",
        "color": const Color(0xFFD32F2F) // Red
      };
    }
  }

  Future<void> _submit() async {
    if (!isComplete) {
      int firstUnanswered = -1;
      for (int i = 0; i < hamaData.length; i++) {
        if (!_answers.containsKey(i)) {
          firstUnanswered = i;
          break;
        }
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("请完成第 ${firstUnanswered + 1} 题"),
          backgroundColor: Theme.of(context).primaryColor,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final resultData = getResultInterpretation(totalScore);
    int maxScore = hamaData.length * 4; // 14 * 4 = 56

    // 提取题目得分数据
    final List<int> questionScores = [];
    for (int i = 0; i < hamaData.length; i++) {
      questionScores.add(_answers[i] ?? 0);
    }

    var nowTime = base.DateUtils.dateToStr();
    String id = StringUtil.uuid();
    String name = "HAMA 汉密尔顿焦虑量表";
    Map map = {"sub": "汉密尔顿焦虑"};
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
                // 使用 withOpacity 设置透明度
                color: primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              // HAMA Icon: 警告三角形
              child: Icon(Icons.warning_amber_rounded, color: primaryColor),
            ),
            const SizedBox(width: 12),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('HAMA 汉密尔顿焦虑量表',
                    style:
                    TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                Text('Hamilton Anxiety Rating Scale',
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
              "本量表包含14个项目，请根据您**过去一周**的情况，选择最适合您当下状态的描述。",
              style: TextStyle(color: Colors.grey, height: 1.5, fontSize: 13),
            ),
          ),
          Expanded(
            child: ListView.separated(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: hamaData.length,
              separatorBuilder: (ctx, index) => const SizedBox(height: 16),
              itemBuilder: (context, index) {
                final data = hamaData[index];
                return QuestionCard(
                  index: index,
                  questionText: data['question'],
                  description: data['desc'],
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
                  "进度: ${_answers.length}/${hamaData.length}",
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
                    value: _answers.length / hamaData.length,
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
// 5. 结果页面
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
        paradigmId: 'Scales-HAMA',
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
        title: const Text("HAMA 评估报告"),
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
                      Icon(Icons.warning_amber_rounded,
                          color: Theme.of(context).primaryColor),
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
                  const SizedBox(height: 12),
                  Text(
                    "注：HAMA 总分 0-56 分。分数越高，表示焦虑症状越严重。总分若超过 14 分，应引起注意。",
                    style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey[500],
                        fontStyle: FontStyle.italic),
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
                            "医疗免责声明：此 HAMA 量表结果仅供自测参考，不能作为临床诊断依据。焦虑症的诊断需要专业医生结合临床访谈进行确认。",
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
// 6. 题目卡片组件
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
    required this.options,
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
                      if (description != null)
                        Container(
                          margin: const EdgeInsets.only(bottom: 6),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.grey[100],
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            description!,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey[600],
                            ),
                          ),
                        ),
                      Text(
                        questionText,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          height: 1.4,
                          color: Color(0xFF1F2937),
                        ),
                      ),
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
                          ? activeColor.withOpacity(0.1)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: isSelected ? activeColor : Colors.transparent,
                        width: 1.5,
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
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