import 'package:cognitive_psychological_assessment_system/main.dart';
import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:epstudio_base_flutter/epstudio_base_flutter.dart' as base;
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:cognitive_psychological_assessment_system/Common/Algorithms/paradigm_analyzer.dart';
import 'package:cognitive_psychological_assessment_system/Model/report_model.dart';

void main() {
  runApp(const AQ10App());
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
class AQ10App extends StatelessWidget {
  const AQ10App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'AQ10 Assessment',
      scrollBehavior: AppScrollBehavior(),
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF8FAFC), // Slate 50
        primaryColor: Colors.orange[800], // Orange 800
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.orange[800]!,
          background: const Color(0xFFF8FAFC),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          elevation: 0.5,
          scrolledUnderElevation: 0,
        ),
      ),
      home: const AQ10AssessmentPage(),
    );
  }
}

// ----------------------
// 3. 数据定义
// ----------------------

// AQ 计分逻辑定义：
// 以下题目如果回答"同意"（选项0或1），得1分。
// 其他未列出的题目如果回答"不同意"（选项2或3），得1分。
const Set<int> agreeScoreQuestions = {
  2,
  4,
  5,
  6,
  9,
  12,
  13,
  16,
  18,
  19,
  20,
  21,
  22,
  23,
  26,
  33,
  35,
  39,
  41,
  42,
  43,
  45,
  46,
};

// 完整的10道题目
const List<String> questionsData = [
  "我更喜欢和别人一起做事情，而不是独自一人。", // 1 (反向)
  "我总是喜欢用同一种方法反复做事情。", // 2 (正向)
  "如果我试着去想象某件事，我能在脑海中很清晰地构想出图像。", // 3
  "我经常全神贯注于做一件事，以至于忽略了其他事物。", // 4
  "我经常注意到别人没注意到的细微声音。", // 5
  "我通常会注意到车牌号或类似的一串信息。", // 6
  "当别人出于礼貌跟我说些什么时，我往往能意识到。", // 7
  "当我在读故事的时候，我可以很轻松地想象出书中角色的模样。", // 8
  "我对日期很着迷（比如喜欢记日子、年份等）。", // 9
  "在社交场合，我可以轻松地跟上不同人之间的对话。", // 10
];

const List<String> optionsData = [
  "完全同意", // index 0
  "大部分同意", // index 1
  "大部分不同意", // index 2
  "完全不同意", // index 3
];

// ----------------------
// 4. 测评主页面
// ----------------------
class AQ10AssessmentPage extends StatefulWidget {
  const AQ10AssessmentPage({super.key});

  @override
  State<AQ10AssessmentPage> createState() => _AQ10AssessmentPageState();
}

class _AQ10AssessmentPageState extends State<AQ10AssessmentPage> {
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

  // AQ 特定计分逻辑
  int get totalScore {
    int score = 0;
    _answers.forEach((index, optionIndex) {
      int questionId = index + 1; // 题目编号从1开始
      bool isAgreeGroup = agreeScoreQuestions.contains(questionId);

      // AQ规则：
      // 如果题目属于"同意得分组"，且用户选了 0(完全同意)或1(部分同意) -> +1分
      // 如果题目属于"不同意得分组"，且用户选了 2(部分不同意)或3(完全不同意) -> +1分
      if (isAgreeGroup) {
        if (optionIndex <= 1) score++;
      } else {
        if (optionIndex >= 2) score++;
      }
    });
    return score;
  }

  bool get isComplete => _answers.length == questionsData.length;

  // 结果文案配置
  Map<String, dynamic> getResultInterpretation(int score) {
    if (score <= 2) {
      return {
        "level": "无自闭特质",
        "desc": "您的得分非常低，未表现出明显的自闭症谱系特征。",
        "color": Colors.green,
      };
    } else if (score <= 5) {
      return {
        "level": "平均水平",
        "desc": "您的得分处于普通人群的平均范围内。",
        "color": Colors.blue,
      };
    } else if (score <= 7) {
      return {
        "level": "高于平均",
        "desc": "您的得分高于平均水平，表现出部分自闭特质，但这并不一定意味着临床诊断。",
        "color": Colors.orangeAccent,
      };
    } else {
      return {
        "level": "显著的自闭特质",
        "desc": "您的得分较高。研究显示，被确诊为自闭症谱系障碍（如阿斯伯格综合征）的成年人得分在此范围内。强烈建议寻求专业诊断。",
        "color": Colors.red,
      };
    }
  }

  Future<void> _submit() async {
    if (!isComplete) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            "还有 ${questionsData.length - _answers.length} 道题目未完成，请继续作答",
          ),
          backgroundColor: Colors.red.shade400,
          behavior: SnackBarBehavior.floating,
        ),
      );
      // 自动滚动到第一个未答题目（可选优化）
      return;
    }

    final resultData = getResultInterpretation(totalScore);
    final List<int> questionScores = [];
    for (int i = 0; i < questionsData.length; i++) {
      int questionId = i + 1;
      bool isAgreeGroup = agreeScoreQuestions.contains(questionId);
      int optionIndex = _answers[i] ?? 0;
      int score = 0;
      if (isAgreeGroup) {
        if (optionIndex <= 1) score = 1;
      } else {
        if (optionIndex >= 2) score = 1;
      }
      questionScores.add(score);
    }

    var nowTime = base.DateUtils.dateToStr();
    String id = StringUtil.uuid();
    String name = "AQ10 孤独症谱系评估(简版)";
    Map map = {"sub": "孤独症谱系(简版)"};
    ReportModel reportModel = ReportModel(
        id: id,
        name: name,
        totalScore: totalScore,
        maxScore: 10,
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
        builder: (context) => AQ10AssessmentResultPage(
          score: totalScore,
          maxScore: 10,
          resultData: resultData,
          questionScores: questionScores,
          id: id,
        ),
      ),
    );

    if (shouldReset == true) {
      setState(() {
        _answers.clear();
        _scrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 10),
          curve: Curves.easeOut,
        );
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
              child: Icon(Icons.extension, color: primaryColor),
            ),
            const SizedBox(width: 12),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'AQ10 量表自测',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                Text(
                  'Autism-Spectrum Quotient (Short)',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          // 顶部提示条
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            color: Colors.white,
            child: Row(
              children: [
                // Icon(
                //   Icons.lightbulb_outline,
                //   size: 18,
                //   color: Colors.amber[700],
                // ),
                // const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    "请根据您的实际情况，选择最符合的一项。",
                    style: TextStyle(color: Colors.grey, fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
          // const Divider(height: 1),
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
                  selectedOptionIndex: _answers[index],
                  activeColor: primaryColor,
                  onSelect: (optIndex) {
                    setState(() {
                      _answers[index] = optIndex;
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
                  width: 120,
                  height: 6,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(
                      value: _answers.length / questionsData.length,
                      backgroundColor: Colors.grey[200],
                      valueColor: AlwaysStoppedAnimation<Color>(primaryColor),
                    ),
                  ),
                ),
              ],
            ),
            const Spacer(),
            ElevatedButton(
              onPressed: _submit,
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 16,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 1,
              ),
              child: const Text(
                "查看结果",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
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
class AQ10AssessmentResultPage extends StatefulWidget {
  final int score;
  final int maxScore;
  final Map<String, dynamic> resultData;
  final List<int> questionScores;
  final String id;

  const AQ10AssessmentResultPage({
    super.key,
    required this.score,
    required this.maxScore,
    required this.resultData,
    required this.questionScores,
    required this.id
  });

  @override
  State<AQ10AssessmentResultPage> createState() => _AQ10AssessmentResultPageState();
}

class _AQ10AssessmentResultPageState extends State<AQ10AssessmentResultPage> {
  String analysisContent = '';
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchAnalysisResult();
  }

  Future<void> _fetchAnalysisResult() async {
    try {
      final String scoresDetail = widget.questionScores.join('、');
      final analyzer = CognitiveParadigmAnalyzer();
      final result1 = await analyzer.analyze(
        paradigmId: 'Scales-AQ10',
        indexList: ['scoresDetail'],
        rawData: {'scoresDetail': scoresDetail},
        participantInfo: '',
        clinicalContext: '',
      );
      final jsonResult = result1.toJson();
      if (jsonResult.containsKey('analysis') && jsonResult['analysis'] is Map) {
        final analysis = jsonResult['analysis'] as Map;
        if (analysis.containsKey('content')) {

          setState(() {
            analysisContent = analysis['content'] as String;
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

  @override
  Widget build(BuildContext context) {
    final Color themeColor = widget.resultData['color'];
    final String level = widget.resultData['level'];
    final String description = widget.resultData['desc'];

    return Scaffold(
      appBar: AppBar(
        title: const Text("自测结果分析"),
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
            const SizedBox(height: 10),
            // 分数展示卡片和折线图
            Row(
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
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 8,
                          ),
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
                const SizedBox(width: 16),
                // 右侧题目得分分布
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
                          child: ScoreLineChart(widget.questionScores, themeColor: themeColor),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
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
                      Icon(Icons.analytics_outlined, color: Colors.grey[800]),
                      const SizedBox(width: 8),
                      Text(
                        "结果解读",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey[800],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (isLoading)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircularProgressIndicator(color: themeColor),
                        const SizedBox(width: 12),
                        const Text("正在生成专业分析...", style: TextStyle(color: Colors.grey)),
                      ],
                    )
                  else if (analysisContent.isNotEmpty)
                    Text(
                      analysisContent,
                      style: TextStyle(
                        fontSize: 16,
                        height: 1.6,
                        color: Colors.grey[800],
                      ),
                    )
                  else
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
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF7ED), // Orange 50
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFFFCC80)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(
                              Icons.warning_amber_rounded,
                              color: Color(0xFFEA580C),
                              size: 20,
                            ),
                            SizedBox(width: 8),
                            Text(
                              "重要免责声明",
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Color(0xFFEA580C),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          "AQ10 量表仅用于筛查自闭症特质的倾向性，**不能**作为自闭症谱系障碍（ASD）的正式诊断依据。许多非自闭症人群（如极度内向者）也可能获得高分。如果您因这些特质在社交或工作中感到痛苦，请务必前往精神科或心理专科进行综合评估。",
                          style: TextStyle(
                            fontSize: 13,
                            color: Color(0xFF9A3412), // Orange 900
                            height: 1.5,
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
          height: 52,
          child: ElevatedButton(
            onPressed: () {
              Navigator.pop(context, true);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).primaryColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 0,
            ),
            child: const Text(
              "重新测试",
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// 分数折线图组件
class ScoreLineChart extends StatelessWidget {
  final List<int> scores;
  final Color themeColor;

  const ScoreLineChart(this.scores, {super.key, required this.themeColor});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      child: CustomPaint(
        painter: LineChartPainter(
          scores: scores,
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

    // AQ10 分数范围是0-1，所以Y轴刻度为0-1
    for (int i = 0; i <= 1; i++) {
      final double y = height - padding - (i / 1) * chartHeight;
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
      final double y1 = height - padding - (scores[i] / 1) * chartHeight;
      final double x2 = padding + ((i + 1) / (scores.length - 1)) * chartWidth;
      final double y2 = height - padding - (scores[i + 1] / 1) * chartHeight;

      canvas.drawLine(Offset(x1, y1), Offset(x2, y2), linePaint);
    }

    // 绘制数据点
    for (int i = 0; i < scores.length; i++) {
      final double x = padding + (i / (scores.length - 1)) * chartWidth;
      final double y = height - padding - (scores[i] / 1) * chartHeight;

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
  final int? selectedOptionIndex; // 0, 1, 2, 3
  final Color activeColor;
  final Function(int) onSelect;

  const QuestionCard({
    super.key,
    required this.index,
    required this.questionText,
    required this.selectedOptionIndex,
    required this.activeColor,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final bool isAnswered = selectedOptionIndex != null;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: isAnswered
            ? Border.all(color: activeColor.withOpacity(0.5), width: 1)
            : Border.all(color: Colors.transparent),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 题目头部
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 序号徽章
                Container(
                  width: 32,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isAnswered ? activeColor : Colors.grey[100],
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    "${index + 1}",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: isAnswered ? Colors.white : Colors.grey[500],
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                // 题目文本
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      questionText,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        height: 1.4,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // 选项区域
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
            child: Column(
              children: List.generate(optionsData.length, (optIndex) {
                final bool isSelected = selectedOptionIndex == optIndex;
                return _buildOption(context, optIndex, isSelected);
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOption(BuildContext context, int optionIndex, bool isSelected) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => onSelect(optionIndex),
          borderRadius: BorderRadius.circular(10),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
            decoration: BoxDecoration(
              color: isSelected
                  ? activeColor.withOpacity(0.08)
                  : Colors.grey[50]!.withOpacity(0.5),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isSelected ? activeColor : Colors.grey[200]!,
                width: isSelected ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: [
                // 选项文字
                Expanded(
                  child: Text(
                    optionsData[optionIndex],
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: isSelected
                          ? FontWeight.w600
                          : FontWeight.normal,
                      color: isSelected ? activeColor : Colors.grey[700],
                    ),
                  ),
                ),
                // 选中状态图标
                if (isSelected)
                  Icon(Icons.check_circle, color: activeColor, size: 22)
                else
                  Icon(
                    Icons.circle_outlined,
                    color: Colors.grey[300],
                    size: 22,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
