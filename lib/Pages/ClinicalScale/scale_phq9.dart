import 'package:cognitive_psychological_assessment_system/main.dart';
import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:epstudio_base_flutter/epstudio_base_flutter.dart' as base;
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import '../../Common/Algorithms/paradigm_analyzer.dart';
import '../../Model/report_model.dart';

void main() {
  runApp(const PHQ9App());
}

// ----------------------
// 1. 基础配置 (滚动行为修复)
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
class PHQ9App extends StatelessWidget {
  const PHQ9App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'PHQ-9 Assessment',
      scrollBehavior: AppScrollBehavior(),
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF4F6F8),
        // 修改为靛蓝色 (Indigo)，更适合情绪/抑郁主题
        primaryColor: const Color(0xFF4338CA),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF4338CA),
          background: const Color(0xFFF4F6F8),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          elevation: 0.5,
          scrolledUnderElevation: 0,
        ),
      ),
      home: const PHQ9AssessmentPage(),
    );
  }
}

// ----------------------
// 3. 数据定义 (PHQ-9 标准问题)
// ----------------------
const List<String> questionsData = [
  "做事时提不起劲或没有兴趣",
  "感到心情低落、抑郁或绝望",
  "入睡困难、睡不安稳或睡眠过多",
  "感到疲倦或没有活力",
  "食欲不振或吃得太多",
  "觉得自己很失败，或让自己、家人失望",
  "对事物专注困难（如看报纸或看电视时）",
  "动作或说话缓慢到引起他人注意；或者相反，烦躁不安、坐立不宁",
  "有不如死掉或用某种方式伤害自己的念头",
];

const List<Map<String, dynamic>> optionsData = [
  {"label": "完全不会", "score": 0},
  {"label": "好几天", "score": 1},
  {"label": "一半以上的天数", "score": 2},
  {"label": "几乎每天", "score": 3},
];

// ----------------------
// 4. 测评主页面
// ----------------------
class PHQ9AssessmentPage extends StatefulWidget {
  const PHQ9AssessmentPage({super.key});

  @override
  State<PHQ9AssessmentPage> createState() => _PHQ9AssessmentPageState();
}

class _PHQ9AssessmentPageState extends State<PHQ9AssessmentPage> {
  final Map<int, int> _answers = {};
  final ScrollController _scrollController = ScrollController();

  int get totalScore => _answers.values.fold(0, (sum, score) => sum + score);
  bool get isComplete => _answers.length == questionsData.length;

  // PHQ-9 评分标准
  Map<String, dynamic> getResultInterpretation(int score) {
    if (score <= 4) {
      return {
        "level": "无抑郁症状",
        "desc": "您的情绪状态很健康，未发现抑郁迹象。请继续保持良好的生活习惯。",
        "color": Colors.green
      };
    } else if (score <= 9) {
      return {
        "level": "轻度抑郁",
        "desc": "您可能存在轻微的情绪低落。建议规律作息，增加运动，尝试向亲友倾诉压力。",
        "color": Colors.blue
      };
    } else if (score <= 14) {
      return {
        "level": "中度抑郁",
        "desc": "您的抑郁症状已值得关注。建议寻求心理咨询师的帮助，进行情绪疏导。",
        "color": Colors.orange
      };
    } else if (score <= 19) {
      return {
        "level": "中重度抑郁",
        "desc": "您的身心状态可能已受到明显影响。强烈建议前往医院或专业机构进行进一步评估和治疗。",
        "color": Colors.deepOrange
      };
    } else {
      return {
        "level": "重度抑郁",
        "desc": "您的症状可能非常严重，需立即就医。请务必寻求精神科医生的专业帮助。",
        "color": Colors.red
      };
    }
  }

  // 提交并跳转到结果页
  Future<void> _submit() async {
    if (!isComplete) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("请完成所有 ${questionsData.length} 道题目"),
          backgroundColor: Colors.red.shade400,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final resultData = getResultInterpretation(totalScore);
    
    // 提取题目得分数据
    final List<int> questionScores = [];
    for (int i = 0; i < questionsData.length; i++) {
      questionScores.add(_answers[i] ?? 0);
    }

    var nowTime = base.DateUtils.dateToStr();
    String id = StringUtil.uuid();
    String name = "PHQ-9 抑郁症筛查";
    Map map = scaleItems.where((element) => element["title"] == "PHQ-9").first;
    ReportModel reportModel = ReportModel(
        id: id,
        name: name,
        totalScore: totalScore,
        maxScore: 27,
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
          maxScore: 27, // PHQ-9 满分是 27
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

  @override
  Widget build(BuildContext context) {
    const primaryColor = Colors.indigo;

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
              child: Icon(Icons.assignment, color: primaryColor),
            ),
            const SizedBox(width: 12),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('PHQ-9 抑郁症筛查',
                    style:
                    TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                Text('Depression Screening',
                    style: TextStyle(fontSize: 12, color: Colors.grey)),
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
              "在过去两周内，您被以下问题困扰的频率如何？",
              style: TextStyle(color: Colors.grey, height: 1.5),
            ),
          ),
          Expanded(
            child: ListView.separated(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: questionsData.length,
              separatorBuilder: (ctx, index) => const SizedBox(height: 16),
              itemBuilder: (context, index) {
                return QuestionCard(
                  index: index,
                  questionText: questionsData[index],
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
                  "进度: ${_answers.length}/${questionsData.length}",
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
                    value: _answers.length / questionsData.length,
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
        paradigmId: 'Scales-PHQ9',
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
                            "医疗免责声明：此结果仅基于 PHQ-9 量表的初步筛查，不替代专业医疗诊断。如果您有自伤或自杀念头，请立即拨打紧急求助电话或前往最近的医院。",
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
              backgroundColor: Colors.indigo,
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
// 6. 分数连线图组件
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

    for (int i = 0; i <= 3; i++) {
      final double y = height - padding - (i / 3) * chartHeight;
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
      final double y1 = height - padding - (scores[i] / 3) * chartHeight;
      final double x2 = padding + ((i + 1) / (scores.length - 1)) * chartWidth;
      final double y2 = height - padding - (scores[i + 1] / 3) * chartHeight;

      canvas.drawLine(Offset(x1, y1), Offset(x2, y2), linePaint);
    }

    // 绘制数据点
    for (int i = 0; i < scores.length; i++) {
      final double x = padding + (i / (scores.length - 1)) * chartWidth;
      final double y = height - padding - (scores[i] / 3) * chartHeight;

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
  final int? selectedScore;
  final Color activeColor;
  final Function(int) onSelect;

  const QuestionCard({
    super.key,
    required this.index,
    required this.questionText,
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
                  child: Text(
                    questionText,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      height: 1.4,
                      color: Color(0xFF1F2937),
                    ),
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
              children: optionsData.map((opt) {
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
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          opt['label'],
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.normal,
                            color: isSelected ? activeColor : Colors.black87,
                          ),
                        ),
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