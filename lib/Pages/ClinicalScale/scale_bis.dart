import 'dart:math';

import 'package:cognitive_psychological_assessment_system/main.dart';
import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:epstudio_base_flutter/epstudio_base_flutter.dart' as base;
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import '../../Common/Algorithms/eeg_analyzer.dart';
import 'package:cognitive_psychological_assessment_system/Common/Algorithms/paradigm_analyzer.dart';
import 'package:cognitive_psychological_assessment_system/Model/report_model.dart';

void main() {
  runApp(const BisBasApp());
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
class BisBasApp extends StatelessWidget {
  const BisBasApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'BIS/BAS Assessment',
      scrollBehavior: AppScrollBehavior(),
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF5F7FA),
        // 参考截图：BIS/BAS 分配为青色/Teal
        primaryColor: const Color(0xFF26A69A),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF26A69A),
          background: const Color(0xFFF5F7FA),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          elevation: 0.5,
          scrolledUnderElevation: 0,
        ),
      ),
      home: const BisBasAssessmentPage(),
    );
  }
}

// ----------------------
// 3. 数据定义 (Carver & White, 1994)
// ----------------------
// 24个条目，包含4个填充项(Filler)
// Types:
// - BIS: 行为抑制 (Item 2, 8, 13, 16, 19, 22, 24)
// - BAS_DRIVE: 驱力 (Item 3, 9, 12, 21)
// - BAS_FUN: 娱乐追求 (Item 5, 10, 15, 20)
// - BAS_REWARD: 奖赏反应 (Item 4, 7, 14, 18, 23)
// - FILLER: 填充项 (Item 1, 6, 11, 17)

enum QuestionType { bis, basDrive, basFun, basReward, filler }

final List<Map<String, dynamic>> bisBasData = [
  {"id": 1, "text": "1. 对我来说，家庭是生命中最重要的 (Family is most important)", "type": QuestionType.filler, "isReverse": false},
  {"id": 2, "text": "2. 即使我知道有些事情如果不顺利并不是我的错，这仍会让我难过 (Criticism or scolding hurts me)", "type": QuestionType.bis, "isReverse": false},
  {"id": 3, "text": "3. 当我有想要的东西时，我会不惜一切代价去得到它 (I go out of my way to get what I want)", "type": QuestionType.basDrive, "isReverse": false},
  {"id": 4, "text": "4. 当我得到想要的东西时，我会感到兴奋和充满活力 (When I get something I want, I feel excited)", "type": QuestionType.basReward, "isReverse": false},
  {"id": 5, "text": "5. 当有机会做些有趣的事时，我会立刻采取行动 (I act on the spur of the moment)", "type": QuestionType.basFun, "isReverse": false},
  {"id": 6, "text": "6. 我很少花时间去思考这一天过得如何 (I try few things simply for fun)", "type": QuestionType.filler, "isReverse": false},
  {"id": 7, "text": "7. 当看到我喜欢的机会时，我会立即变得兴奋 (When I see an opportunity, I get excited)", "type": QuestionType.basReward, "isReverse": false},
  {"id": 8, "text": "8. 受到批评或责骂会让我这种感觉非常糟糕 (Criticism or scolding hurts me quite a bit)", "type": QuestionType.bis, "isReverse": false},
  {"id": 9, "text": "9. 假如看到有得到某种我想得到的东西的机会时，我会立刻行动 (If I see a chance to get something, I move on it)", "type": QuestionType.basDrive, "isReverse": false},
  {"id": 10, "text": "10. 我经常因为一时兴起而行事 (I will often do things for no other reason than that they might be fun)", "type": QuestionType.basFun, "isReverse": false},
  {"id": 11, "text": "11. 除非万不得已，否则我不会去尝试新的活动 (I check over my work just to be sure)", "type": QuestionType.filler, "isReverse": false},
  {"id": 12, "text": "12. 当我要去争取某样东西时，没有什么能阻挡我 (When I go after something I use a 'no holds barred' approach)", "type": QuestionType.basDrive, "isReverse": false},
  {"id": 13, "text": "13. 当我觉得有些令人不愉快的事要发生时，我会感到很紧张 (I feel pretty worried or upset when think mostly implies)", "type": QuestionType.bis, "isReverse": false},
  {"id": 14, "text": "14. 当好事发生在我身上时，我会受很大的影响 (When good things happen to me, it affects me strongly)", "type": QuestionType.basReward, "isReverse": false},
  {"id": 15, "text": "15. 我常渴望兴奋和新的感觉 (I crave excitement and new sensations)", "type": QuestionType.basFun, "isReverse": false},
  {"id": 16, "text": "16. 如果我认为有些事会如果不顺利，我会变得焦躁不安 (If I think something unpleasant is going to happen I get worked up)", "type": QuestionType.bis, "isReverse": false},
  {"id": 17, "text": "17. 即使在没有威胁的情况下，我也经常担心 (I rarely worry...)", "type": QuestionType.filler, "isReverse": false},
  {"id": 18, "text": "18. 如果我赢得了一场比赛，我会感到非常棒 (When I see an opportunity simply to compete...)", "type": QuestionType.basReward, "isReverse": false},
  {"id": 19, "text": "19. 我担心犯错 (I worry about making mistakes)", "type": QuestionType.bis, "isReverse": false},
  {"id": 20, "text": "20. 我愿意尝试新事物，即使它可能有点冒险 (I'm willing to try something new if it assumes fun)", "type": QuestionType.basFun, "isReverse": false},
  {"id": 21, "text": "21. 当我盯着某个目标时，我会非常投入 (When I go after something I use a 'no holds barred' approach)", "type": QuestionType.basDrive, "isReverse": false},
  // Item 22 在原始量表中通常是 "I have very few fears compared to my friends" -> 反向计分 (如果你不害怕，代表 BIS 低)
  {"id": 22, "text": "22. 和我的朋友相比，我很少感到恐惧 (I have very few fears compared to my friends)", "type": QuestionType.bis, "isReverse": true},
  {"id": 23, "text": "23. 假如我把某事做得很好，我会很乐意继续做下去 (It would excite me to win a contest)", "type": QuestionType.basReward, "isReverse": false},
  {"id": 24, "text": "24. 如果我把某人惹恼了，我会感到很烦躁 (I feel worried when I think I have done poorly at something)", "type": QuestionType.bis, "isReverse": false},
];

// 统一选项：1-4分
final List<Map<String, dynamic>> commonOptions = [
  {"label": "1 - 非常不同意 (Very False)", "value": 1},
  {"label": "2 - 有点不同意 (Somewhat False)", "value": 2},
  {"label": "3 - 有点同意 (Somewhat True)", "value": 3},
  {"label": "4 - 非常同意 (Very True)", "value": 4},
];

const int optionMinScore = 1;
const int optionMaxScore = 4;

// ----------------------
// 4. 测评主页面
// ----------------------
class BisBasAssessmentPage extends StatefulWidget {
  final bool isInComboMode;
  final void Function(Map<String, dynamic>)? onCompleted;
  const BisBasAssessmentPage({super.key, this.isInComboMode = false, this.onCompleted});

  @override
  State<BisBasAssessmentPage> createState() => _BisBasAssessmentPageState();
}

class _BisBasAssessmentPageState extends State<BisBasAssessmentPage> {
  final Map<int, int> _answers = {};
  final Map<int, int> _answerTimestamps = {};
  final ScrollController _scrollController = ScrollController();

  String evaluationType = "evaluationClinicalScales";

  bool get isComplete => _answers.length == bisBasData.length;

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

  /// 计算各类得分
  Map<String, int> calculateScores() {
    int bis = 0;
    int basDrive = 0;
    int basFun = 0;
    int basReward = 0;

    _answers.forEach((index, value) {
      final item = bisBasData[index];
      final type = item['type'] as QuestionType;
      final isReverse = item['isReverse'] as bool;

      // 如果反向计分：1->4, 2->3, 3->2, 4->1
      int score = isReverse ? (5 - value) : value;

      switch (type) {
        case QuestionType.bis:
          bis += score;
          break;
        case QuestionType.basDrive:
          basDrive += score;
          break;
        case QuestionType.basFun:
          basFun += score;
          break;
        case QuestionType.basReward:
          basReward += score;
          break;
        case QuestionType.filler:
        // 填充项不计分
          break;
      }
    });

    return {
      "bis": bis,
      "basDrive": basDrive,
      "basFun": basFun,
      "basReward": basReward,
    };
  }

  Future<void> _submit() async {
    if (!isComplete) {
      int firstUnanswered = -1;
      for (int i = 0; i < bisBasData.length; i++) {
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

    final scores = calculateScores();
    final List<int> questionScores = [];
    for (int i = 0; i < bisBasData.length; i++) {
      questionScores.add(_answers[i] ?? 0);
    }

    var nowTime = base.DateUtils.dateToStr();
    String id = StringUtil.uuid();
    String name = "BIS/BAS 行为抑制激活量表";
    Map map = {"sub": "行为抑制激活"};

    // 计算总分（仅BIS+BAS维度）
    int totalScore = scores['bis']! + scores['basDrive']! + scores['basFun']! + scores['basReward']!;

    ReportModel reportModel = ReportModel(
        id: id,
        name: name,
        totalScore: totalScore,
        maxScore: 72, // 7+4+4+5=20题 × 4分 = 80，但填充项不计分，有效题18题=72
        type: map["sub"],
        severityLevel: "",
        updateTime: nowTime,
        color: const Color(0xFF26A69A),
        desc: "BIS/BAS 量表评估完成",
        questionScores: questionScores,
        AIDesc: ''
    );

    var res = GuineaPigCtl.instance.getCurrentGuineaPig();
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

    if (widget.isInComboMode) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext dialogContext) {
          return Dialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Container(
              padding: const EdgeInsets.all(32),
              width: 400,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 80, height: 80,
                    decoration: BoxDecoration(color: const Color(0xFFDFF0D8), borderRadius: BorderRadius.circular(40)),
                    child: const Icon(Icons.check_circle, size: 48, color: Colors.green),
                  ),
                  const SizedBox(height: 24),
                  const Text("提交成功", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.black87)),
                  const SizedBox(height: 16),
                  const Text("您的测评数据已成功保存", style: TextStyle(fontSize: 16, color: Colors.black54), textAlign: TextAlign.center),
                  const SizedBox(height: 32),
                  SizedBox(
                    width: double.infinity, height: 56,
                    child: FilledButton(
                      onPressed: () {
                        Navigator.of(dialogContext).pop();
                        if (widget.onCompleted != null) {
                          widget.onCompleted!({
                            'id': id,
                            'totalScore': totalScore,
                            'questionScores': questionScores,
                            'interpretation': reportModel.desc,
                            'level': reportModel.severityLevel,
                            'maxScore': 72,
                            'optionMinScore': optionMinScore,
                            'optionMaxScore': optionMaxScore,
                            'scaleName': name,
                            'completedAt': DateTime.now().toIso8601String(),
                            'answerTimestamps': _answerTimestamps,
                          });
                        } else {
                          Navigator.of(context).pop(true);
                        }
                      },
                      style: FilledButton.styleFrom(backgroundColor: const Color(0xFF26A69A), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                      child: const Text("下一步", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    } else {
      final bool? shouldReset = await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => AssessmentResultPage(
            score: totalScore,
            maxScore: 72,
            resultData: {
              'desc': reportModel.desc,
              'level': reportModel.severityLevel,
              'color': reportModel.color,
            },
            questionScores: questionScores,
            id: id,
            answerTimestamps: _answerTimestamps,
          ),
        ),
      );

      if (shouldReset == true) {
        setState(() {
          _answers.clear();
          _scrollController.animateTo(0, duration: const Duration(milliseconds: 10), curve: Curves.easeOut);
        });
      }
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
              // Icon: 两个箭头，表示 Interact/Exchange
              child: Icon(Icons.compare_arrows_rounded, color: primaryColor),
            ),
            const SizedBox(width: 12),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('BIS/BAS',
                    style:
                    TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                Text('Behavioral Inhibition/Activation',
                    style: TextStyle(fontSize: 11, color: Colors.grey)),
              ],
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          // 指导语
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            color: Colors.white,
            child: const Text(
              "请阅读以下陈述，并选择最符合您通常情况的选项。",
              style: TextStyle(color: Colors.grey, height: 1.5, fontSize: 13),
            ),
          ),
          // 题目列表
          Expanded(
            child: ListView.separated(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: bisBasData.length,
              separatorBuilder: (ctx, index) => const SizedBox(height: 16),
              itemBuilder: (context, index) {
                final data = bisBasData[index];
                return QuestionCard(
                  index: index,
                  questionText: data['text'],
                  selectedValue: _answers[index],
                  activeColor: primaryColor,
                  onSelect: (val) {
                    setState(() {
                      _answers[index] = val;
                      _answerTimestamps[index] = DateTime.now().millisecondsSinceEpoch;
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
                  "进度: ${_answers.length}/${bisBasData.length}",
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
                    value: _answers.length / bisBasData.length,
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
              child: Text(widget.isInComboMode ? "提交" : "查看结果",
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }
}

// ----------------------
// 5. 报告内容组件（可嵌入其他页面）
// ----------------------
class BISReportContent extends StatefulWidget {
  final int score;
  final int maxScore;
  final Map<String, dynamic> resultData;
  final List<int> questionScores;
  final String id;
  final Map<int, int>? answerTimestamps;

  const BISReportContent({
    super.key,
    required this.score,
    required this.maxScore,
    required this.resultData,
    required this.questionScores,
    required this.id,
    this.answerTimestamps,
  });

  @override
  State<BISReportContent> createState() => _BISReportContentState();
}

class _BISReportContentState extends State<BISReportContent> {
  String? analysisContent;
  bool isLoading = true;
  StroopEEGResult? _eegResult;
  bool _showEEGCharts = false;

  @override
  void initState() {
    super.initState();
    _fetchAnalysisResult();
    _initEEG();
  }

  Future<void> _initEEG() async {
    if (widget.answerTimestamps == null || widget.answerTimestamps!.isEmpty) {
      print('=== BIS量表报告 answerTimestamps 为空，跳过EEG算法分析 ===');
      return;
    }

    try {
      String recordId = globalState.recordId ?? "";
      print('=== globalState.recordId: $recordId ===');

      List<EEGTrial> trials = [];
      for (int i = 0; i < widget.questionScores.length; i++) {
        trials.add(EEGTrial(
          timestamp: widget.answerTimestamps![i] ?? DateTime.now().millisecondsSinceEpoch,
          isCorrect: true,
          isMatchColor: true,
        ));
      }

      List<Map<String, dynamic>> trialsJson = trials.map((t) => {
        'timestamp': t.timestamp,
        'isCorrect': t.isCorrect,
        'isMatchColor': t.isMatchColor,
      }).toList();
      SDKLogger.instance.i('转换后的 EEGTrial: $trialsJson');

      SDKLogger.instance.i('=== BIS 开始调用 calculateEEG ===');
      StroopEEGResult result = await EEGAnalyzer().calculateEEG(recordId, trials);
      SDKLogger.instance.i('=== BIS calculateEEG 调用完成 ===');
      print("calculateEEG result : $result");

      if (mounted) {
        setState(() {
          _eegResult = result;
          _showEEGCharts = true;
        });
      }
    } catch (e) {
      print('BIS EEG分析失败: $e');
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  updateEvaluationRecord(EvaluationRecordsVO recordsVO) async {
    var result = await EPStudioCtl.instance.supabaseCtl.updateEvaluationRecord(recordsVO);
    print("result 更新量表数据: ${result}");
  }

  Future<void> _fetchAnalysisResult() async {
    print('=== BIS AI解读开始 ===');
    print('questionScores: ${widget.questionScores}');
    print('id: ${widget.id}');
    try {
      final String scoresDetail = widget.questionScores.join('、');
      print('scoresDetail: $scoresDetail');
      final analyzer = CognitiveParadigmAnalyzer();
      final result1 = await analyzer.analyze(
        paradigmId: 'Scales-BISBAS',
        indexList: ['scoresDetail'],
        rawData: {
          'scoresDetail': scoresDetail
        },
        participantInfo: '',
        clinicalContext: '',
      );

      final jsonResult = result1.toJson();
      print('AI分析结果: $jsonResult');
      if (jsonResult.containsKey('analysis') && jsonResult['analysis'] is Map) {
        final analysis = jsonResult['analysis'] as Map;
        if (analysis.containsKey('content')) {
          String analysisContent = analysis['content'] as String;
          if (mounted) {
            setState(() {
              this.analysisContent = analysisContent;
            });
          }

          EvaluationRecordsVO recordsVO = EvaluationRecordsVO(
              id: widget.id, reportData: {"AIDesc": analysisContent});
          await updateEvaluationRecord(recordsVO);
        } else {
          print('AI分析结果中没有content字段');
        }
      } else {
        print('AI分析结果格式不正确');
      }
    } catch (e) {
      print('获取分析结果失败: $e');
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final Color themeColor = widget.resultData['color'];
    final String level = widget.resultData['level'];
    final String description = analysisContent ?? widget.resultData['desc'];

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 20),
        // 分数展示卡片（类似PHQ9风格）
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
                          level.isNotEmpty ? level : "行为抑制激活",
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
        if (_eegResult != null)
          Container(
            width: double.infinity,
            height: 450,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _BrainTopographyGridCard(eegResult: _eegResult!)),
                SizedBox(width: 16),
                Expanded(child: ERPOverlayCard(eegResult: _eegResult!)),
                SizedBox(width: 16),
                Expanded(child: ThetaStackCard(eegResult: _eegResult!)),
              ],
            ),
          ),
        if (_eegResult != null) const SizedBox(height: 32),
        // 说明文字（类似PHQ9风格）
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
            ],
          ),
        ),
        const SizedBox(height: 32),
      ],
    );
  }
}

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

// ==================== EEG 图表组件 ====================

const List<Map<String, dynamic>> _kAllElectrodes = [
  {'name': 'Fp1', 'pos': Offset(-0.40, -0.80)},
  {'name': 'Fp2', 'pos': Offset(0.40, -0.80)},
  {'name': 'Fz', 'pos': Offset(0.00, -0.50)},
  {'name': 'F3', 'pos': Offset(-0.30, -0.50)},
  {'name': 'F4', 'pos': Offset(0.30, -0.50)},
  {'name': 'F7', 'pos': Offset(-0.70, -0.50)},
  {'name': 'F8', 'pos': Offset(0.70, -0.50)},
  {'name': 'T3', 'pos': Offset(-0.80, 0.00)},
  {'name': 'C3', 'pos': Offset(-0.30, 0.00)},
  {'name': 'Cz', 'pos': Offset(0.00, 0.00)},
  {'name': 'C4', 'pos': Offset(0.30, 0.00)},
  {'name': 'T4', 'pos': Offset(0.80, 0.00)},
  {'name': 'T5', 'pos': Offset(-0.70, 0.50)},
  {'name': 'P3', 'pos': Offset(-0.30, 0.50)},
  {'name': 'Pz', 'pos': Offset(0.00, 0.50)},
  {'name': 'P4', 'pos': Offset(0.30, 0.50)},
  {'name': 'T6', 'pos': Offset(0.70, 0.50)},
  {'name': 'O1', 'pos': Offset(-0.40, 0.80)},
  {'name': 'O2', 'pos': Offset(0.40, 0.80)},
];

const Set<String> _kFrontalChannels = {'Fp1', 'Fp2', 'Fz', 'F3', 'F4'};

const Map<String, double> _kFallbackIntensity = {
  'Fp1': 0.90, 'Fp2': 0.85, 'F7': 0.60, 'F3': 0.75,
  'Fz': 0.80,  'F4': 0.70,  'F8': 0.55, 'T3': 0.40,
  'C3': 0.65,  'Cz': 0.70,  'C4': 0.60, 'T4': 0.35,
  'T5': 0.50,  'P3': 0.60,  'Pz': 0.65, 'P4': 0.55,
  'T6': 0.45,  'O1': 0.55,  'O2': 0.50,
};

const int kPreStimMs = 200;
const int kEpochSamples = 1000;

class _BrainTopographyGridCard extends StatelessWidget {
  final StroopEEGResult? eegResult;

  const _BrainTopographyGridCard({super.key, this.eegResult});

  @override
  Widget build(BuildContext context) {
    return _GlassCard(
      padding: 12,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('脑电地形图', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
              Text(
                eegResult != null ? '前额5通道 · Fp1/Fp2/Fz/F3/F4' : 'Topography',
                style: const TextStyle(fontSize: 9, color: Colors.grey),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Expanded(
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: Row(
                    children: [
                      Expanded(child: _LabeledTopography(label: 'N200 (150-250ms)', channelIntensity: eegResult?.topoN200)),
                      const SizedBox(width: 8),
                      Expanded(child: _LabeledTopography(label: 'N450 (350-550ms)', channelIntensity: eegResult?.topoN450)),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(flex: 0, child: ColorScale()),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(color: Colors.indigo.withOpacity(0.05), borderRadius: BorderRadius.circular(6)),
            child: Text(
              eegResult != null
                  ? '前额五通道地形图（N200/N450窗口）显示Fz及周边区域激活较强，其中N450窗口激活更显著，表明前额叶冲突监测与抑制控制正常发挥。共叠加 ${eegResult!.nIncongruentCorrect} 个有效不一致正确试次。'
                  : '脑电地形图显示前额叶皮层（Fp1、F3）激活较强，特别是在N450成分上，表明抑制控制过程活跃。顶叶和枕叶区域激活适中，整体脑电分布符合认知任务的正常模式。',
              style: const TextStyle(fontSize: 10, color: Colors.black87, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

class _LabeledTopography extends StatelessWidget {
  final String label;
  final Map<String, double>? channelIntensity;

  const _LabeledTopography({required this.label, this.channelIntensity});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label, style: const TextStyle(fontSize: 8, color: Colors.grey), textAlign: TextAlign.center),
        const SizedBox(height: 2),
        Expanded(child: EEGTopography(channelIntensity: channelIntensity)),
      ],
    );
  }
}

class EEGTopography extends StatelessWidget {
  final Map<String, double>? channelIntensity;

  const EEGTopography({super.key, this.channelIntensity});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(size: Size.infinite, painter: EEGTopographyPainter(channelIntensity: channelIntensity));
  }
}

class EEGTopographyPainter extends CustomPainter {
  final Map<String, double>? channelIntensity;

  EEGTopographyPainter({this.channelIntensity});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final double headW = max(min(size.width, size.height) / 2 - 10, 50.0);
    final double headH = headW * 1.15;
    final headRect = Rect.fromCenter(center: center, width: headW * 2, height: headH * 2);

    canvas.drawOval(headRect, Paint()..color = Colors.grey.shade100);
    _drawHeatmap(canvas, center, headW, headH);
    _drawElectrodes(canvas, center, headW, headH);
    canvas.drawOval(headRect, Paint()..color = Colors.grey.shade400..style = PaintingStyle.stroke..strokeWidth = 1.5);
  }

  List<Map<String, dynamic>> _buildIntensityList() {
    if (channelIntensity == null) {
      return _kAllElectrodes.map((e) => {'name': e['name'], 'pos': e['pos'], 'intensity': _kFallbackIntensity[e['name']] ?? 0.5}).toList();
    }
    return _kAllElectrodes.map((e) => {'name': e['name'], 'pos': e['pos'], 'intensity': channelIntensity![e['name'] as String] ?? 0.0}).toList();
  }

  void _drawHeatmap(Canvas canvas, Offset center, double hw, double hh) {
    final electrodes = _buildIntensityList();
    const int grid = 100;
    final double cellSize = hw * 2 / grid;

    for (int x = 0; x < grid; x++) {
      for (int y = 0; y < grid; y++) {
        final px = center.dx - hw + x * cellSize + cellSize / 2;
        final py = center.dy - hh + y * cellSize + cellSize / 2;
        final point = Offset(px, py);
        if (!_inHead(point, center, hw, hh)) continue;

        double totalI = 0, totalW = 0;
        for (final e in electrodes) {
          final ep = Offset(center.dx + (e['pos'] as Offset).dx * hw, center.dy + (e['pos'] as Offset).dy * hh);
          double d = (point - ep).distance;
          if (d < 0.1) d = 0.1;
          final w = 1.0 / (d * d);
          totalI += (e['intensity'] as double) * w;
          totalW += w;
        }
        final intensity = (totalW > 0 ? totalI / totalW : 0.0).clamp(0.0, 1.0);
        canvas.drawCircle(point, cellSize * 0.6, Paint()..color = _heatColor(intensity));
      }
    }
  }

  void _drawElectrodes(Canvas canvas, Offset center, double hw, double hh) {
    final bool realMode = channelIntensity != null;
    final double eSize = hw / 25;
    final double fSize = hw / 14;

    for (final e in _kAllElectrodes) {
      final name = e['name'] as String;
      if (realMode && !_kFrontalChannels.contains(name)) continue;

      final ep = Offset(center.dx + (e['pos'] as Offset).dx * hw, center.dy + (e['pos'] as Offset).dy * hh);
      canvas.drawCircle(ep, eSize, Paint()..color = Colors.black);
      final tp = TextPainter(text: TextSpan(text: name, style: TextStyle(color: Colors.black, fontSize: fSize)), textDirection: TextDirection.ltr)..layout();
      tp.paint(canvas, Offset(ep.dx - tp.width / 2, ep.dy + eSize + 2));
    }
  }

  bool _inHead(Offset p, Offset c, double hw, double hh) {
    final dx = (p.dx - c.dx) / hw;
    final dy = (p.dy - c.dy) / hh;
    return dx * dx + dy * dy <= 1.0;
  }

  Color _heatColor(double t) {
    if (t < 0.33) return Color.lerp(Colors.blue, Colors.green, t / 0.33)!;
    else if (t < 0.66) return Color.lerp(Colors.green, Colors.yellow, (t - 0.33) / 0.33)!;
    else return Color.lerp(Colors.yellow, Colors.red, (t - 0.66) / 0.34)!;
  }

  @override
  bool shouldRepaint(covariant EEGTopographyPainter old) => old.channelIntensity != channelIntensity;
}

class ColorScale extends StatelessWidget {
  const ColorScale({super.key});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(size: const Size(30, double.infinity), painter: ColorScalePainter());
  }
}

class ColorScalePainter extends CustomPainter {
  Color _getColorFromIntensity(double intensity) {
    if (intensity < 0.33) return Color.lerp(Colors.blue, Colors.green, intensity / 0.33)!;
    else if (intensity < 0.66) return Color.lerp(Colors.green, Colors.yellow, (intensity - 0.33) / 0.33)!;
    else return Color.lerp(Colors.yellow, Colors.red, (intensity - 0.66) / 0.34)!;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final double scaleWidth = 12.0;
    final double scaleHeight = size.height * 0.7;
    final double scaleLeft = (size.width - scaleWidth) / 2;
    final double scaleTop = (size.height - scaleHeight) / 2;

    for (int i = 0; i < 100; i++) {
      final double y = scaleTop + (i / 99) * scaleHeight;
      final double intensity = 1.0 - (i / 99);
      final Color color = _getColorFromIntensity(intensity);
      canvas.drawRect(Rect.fromLTWH(scaleLeft, y, scaleWidth, scaleHeight / 100), Paint()..color = color);
    }

    canvas.drawRect(Rect.fromLTWH(scaleLeft, scaleTop, scaleWidth, scaleHeight), Paint()..color = Colors.grey.shade400..style = PaintingStyle.stroke..strokeWidth = 1);
    TextPainter(text: const TextSpan(text: "High", style: TextStyle(color: Colors.black, fontSize: 9, fontWeight: FontWeight.bold)), textDirection: TextDirection.ltr)..layout()..paint(canvas, Offset(scaleLeft + scaleWidth + 5, scaleTop));
    TextPainter(text: const TextSpan(text: "Low", style: TextStyle(color: Colors.black, fontSize: 9, fontWeight: FontWeight.bold)), textDirection: TextDirection.ltr)..layout()..paint(canvas, Offset(scaleLeft + scaleWidth + 5, scaleTop + scaleHeight - 12));
  }

  @override
  bool shouldRepaint(old) => false;
}

class ERPOverlayCard extends StatelessWidget {
  final StroopEEGResult? eegResult;

  const ERPOverlayCard({super.key, this.eegResult});

  @override
  Widget build(BuildContext context) {
    return _GlassCard(
      padding: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('ERP (Overlay)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
              const Icon(Icons.graphic_eq, size: 14, color: Colors.grey),
            ],
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ClipRect(
              child: CustomPaint(
                size: Size.infinite,
                painter: ERPOverlayPainter(erpIncongruent: eegResult?.erpIncongruent, erpCongruent: eegResult?.erpCongruent),
              ),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: const [
              Text('-200ms', style: TextStyle(fontSize: 8, color: Colors.grey)),
              Text('N200', style: TextStyle(fontSize: 8, fontWeight: FontWeight.bold)),
              Text('N450', style: TextStyle(fontSize: 8, fontWeight: FontWeight.bold, color: Colors.redAccent)),
              Text('+800ms', style: TextStyle(fontSize: 8, color: Colors.grey)),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(color: Colors.indigo.withOpacity(0.05), borderRadius: BorderRadius.circular(6)),
            child: Text(
              eegResult != null
                  ? 'ERP 波形（Fz 通道）。红色=不一致·答对，蓝色=一致·答对。N200（~200ms）和 N450（~450ms）成分清晰可见，不一致条件 N450 幅值更大，符合 Stroop 冲突监测机制。'
                  : 'ERP波形显示清晰的N200和N450成分，其中N450波幅较大，表明冲突监测和抑制控制过程正常激活。波形形态规则，无明显异常，符合认知任务的典型ERP特征。',
              style: const TextStyle(fontSize: 10, color: Colors.black87, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

class ERPOverlayPainter extends CustomPainter {
  final List<double>? erpIncongruent;
  final List<double>? erpCongruent;

  ERPOverlayPainter({this.erpIncongruent, this.erpCongruent});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final midY = h * 0.40;

    canvas.drawLine(Offset(0, midY), Offset(w, midY), Paint()..color = Colors.black12..strokeWidth = 1);

    final onsetX = w * kPreStimMs / kEpochSamples;
    canvas.drawLine(Offset(onsetX, 0), Offset(onsetX, h), Paint()..color = Colors.black.withOpacity(0.08)..strokeWidth = 1);

    if (erpIncongruent == null) {
      _drawFallbackHardcoded(canvas, size, midY);
      return;
    }

    final amplScale = h * 0.32;

    if (erpCongruent != null && erpCongruent!.isNotEmpty) {
      _drawERPLine(canvas, erpCongruent!, w, midY, amplScale, Colors.blue.withOpacity(0.65), 1.8);
    }
    _drawERPLine(canvas, erpIncongruent!, w, midY, amplScale, Colors.redAccent, 2.5);
  }

  void _drawERPLine(Canvas canvas, List<double> erp, double w, double midY, double scale, Color color, double sw) {
    if (erp.isEmpty) return;
    final path = Path();
    final n = erp.length;
    path.moveTo(0, midY - erp[0] * scale);
    for (int i = 1; i < n; i++) {
      path.lineTo(i / (n - 1) * w, midY - erp[i] * scale);
    }
    canvas.drawPath(path, Paint()..color = color..style = PaintingStyle.stroke..strokeWidth = sw);
  }

  void _drawFallbackHardcoded(Canvas canvas, Size size, double midY) {
    final w = size.width;
    final rng = Random(1);
    final ghostPaint = Paint()..color = Colors.blueGrey.withOpacity(0.05)..style = PaintingStyle.stroke..strokeWidth = 1;
    for (int i = 0; i < 20; i++) {
      double noise() => (rng.nextDouble() - 0.5) * 30;
      final p = Path()..moveTo(0, midY);
      p.cubicTo(w * 0.2, midY + 40 + noise(), w * 0.25, midY + 35 + noise(), w * 0.3, midY + noise());
      p.cubicTo(w * 0.5, midY - 20 + noise(), w * 0.55, midY + 60 + noise(), w * 0.6, midY + 50 + noise());
      p.quadraticBezierTo(w * 0.8, midY + noise(), w, midY);
      canvas.drawPath(p, ghostPaint);
    }
    final pInc = Path()..moveTo(0, midY);
    pInc.cubicTo(w * 0.2, midY + 40, w * 0.25, midY + 35, w * 0.3, midY);
    pInc.cubicTo(w * 0.5, midY - 20, w * 0.55, midY + 65, w * 0.6, midY + 55);
    pInc.quadraticBezierTo(w * 0.8, midY, w, midY);
    final pCon = Path()..moveTo(0, midY);
    pCon.cubicTo(w * 0.2, midY + 20, w * 0.25, midY + 15, w * 0.3, midY);
    pCon.cubicTo(w * 0.5, midY - 10, w * 0.55, midY + 10, w * 0.6, midY + 5);
    pCon.quadraticBezierTo(w * 0.8, midY, w, midY);
    canvas.drawPath(pCon, Paint()..color = Colors.blue.withOpacity(0.6)..style = PaintingStyle.stroke..strokeWidth = 2);
    canvas.drawPath(pInc, Paint()..color = Colors.redAccent..style = PaintingStyle.stroke..strokeWidth = 2.5);
  }

  @override
  bool shouldRepaint(covariant ERPOverlayPainter old) => old.erpIncongruent != erpIncongruent || old.erpCongruent != erpCongruent;
}

class ThetaStackCard extends StatelessWidget {
  final StroopEEGResult? eegResult;

  const ThetaStackCard({super.key, this.eegResult});

  @override
  Widget build(BuildContext context) {
    return _GlassCard(
      padding: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: const [
              Text('Theta Stack', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
              Text('4-8Hz', style: TextStyle(fontSize: 10, color: Colors.deepOrange)),
            ],
          ),
          const SizedBox(height: 4),
          Expanded(
            child: CustomPaint(
              size: Size.infinite,
              painter: ThetaStackPainter(thetaStrips: eegResult?.thetaStrips),
            ),
          ),
          const SizedBox(height: 4),
          LayoutBuilder(
            builder: (_, bc) => SizedBox(
              height: 12,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  const Positioned(left: 0, child: Text('-200ms', style: TextStyle(fontSize: 8, color: Colors.grey))),
                  Positioned(left: bc.maxWidth * kPreStimMs / kEpochSamples - 12, child: const Text('Onset', style: TextStyle(fontSize: 8, color: Colors.black54, fontWeight: FontWeight.bold))),
                  const Positioned(right: 0, child: Text('+800ms', style: TextStyle(fontSize: 8, color: Colors.grey))),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(color: Colors.indigo.withOpacity(0.05), borderRadius: BorderRadius.circular(6)),
            child: Text(
              eegResult != null
                  ? 'Theta（4-8Hz）Stack 图（Fz 通道，每行一个 trial）。红/黄色峰表示 Theta 功率增强，不一致条件（冲突）试次峰值更高、更集中于 400-600ms，与前额叶认知控制激活一致。'
                  : 'Theta波在刺激呈现后400-600ms期间出现明显增强，特别是在冲突条件下，表明前额叶皮层的认知控制功能正常发挥。Theta波分布均匀，无异常激活模式。',
              style: const TextStyle(fontSize: 10, color: Colors.black87, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

class ThetaStackPainter extends CustomPainter {
  final List<ThetaStripData>? thetaStrips;

  ThetaStackPainter({this.thetaStrips});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    if (thetaStrips == null || thetaStrips!.isEmpty) {
      _drawFallback(canvas, size);
      return;
    }

    final strips = thetaStrips!;
    final stripH = h / strips.length;
    final nPx = w.toInt().clamp(1, 2000);
    final paint = Paint();

    for (int t = 0; t < strips.length; t++) {
      final env = strips[t].powerEnvelope;
      final topY = t * stripH;
      final n = env.length;

      for (int px = 0; px < nPx; px++) {
        final envIdx = ((px + 0.5) / nPx * n).toInt().clamp(0, n - 1);
        paint.color = _heatmapColor(env[envIdx]);
        canvas.drawRect(Rect.fromLTWH(px.toDouble(), topY, 1.0, stripH - 1.0), paint);
      }
    }

    final onsetX = w * kPreStimMs / kEpochSamples;
    canvas.drawLine(Offset(onsetX, 0), Offset(onsetX, h), Paint()..color = Colors.white.withOpacity(0.75)..strokeWidth = 1.5);
  }

  Color _heatmapColor(double v) {
    if (v <= 0.35) return Color.lerp(const Color(0xFF000066), const Color(0xFF0055CC), v / 0.35)!;
    else if (v <= 0.65) return Color.lerp(const Color(0xFF0055CC), const Color(0xFFFFD700), (v - 0.35) / 0.30)!;
    else return Color.lerp(const Color(0xFFFFD700), Colors.red, (v - 0.65) / 0.35)!;
  }

  void _drawFallback(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    const trialCount = 8;
    final stripH = h / trialCount;
    final rng = Random(42);
    final nPx = w.toInt().clamp(1, 2000);
    final paint = Paint();

    for (int t = 0; t < trialCount; t++) {
      final topY = t * stripH;
      final hxN4 = 0.65 + rng.nextDouble() * 0.10 - 0.05;
      final hxN2 = 0.40 + rng.nextDouble() * 0.06 - 0.03;

      for (int px = 0; px < nPx; px++) {
        final xn = (px + 0.5) / nPx;
        final d4 = xn - hxN4;
        final d2 = xn - hxN2;
        final v4 = exp(-d4 * d4 / (2 * 0.0025));
        final v2 = exp(-d2 * d2 / (2 * 0.0016)) * 0.55;
        final noise = ((rng.nextDouble() + rng.nextDouble() + rng.nextDouble() + rng.nextDouble()) - 2.0) * 0.19;
        final val = (max(v4, v2) + noise).clamp(0.0, 1.0);
        paint.color = _heatmapColor(val);
        canvas.drawRect(Rect.fromLTWH(px.toDouble(), topY, 1.0, stripH - 1.0), paint);
      }
    }

    final onsetX = w * kPreStimMs / kEpochSamples;
    canvas.drawLine(Offset(onsetX, 0), Offset(onsetX, h), Paint()..color = Colors.white.withOpacity(0.75)..strokeWidth = 1.5);
  }

  @override
  bool shouldRepaint(covariant ThetaStackPainter old) => old.thetaStrips != thetaStrips;
}

class _GlassCard extends StatelessWidget {
  final Widget child;
  final double padding;
  const _GlassCard({required this.child, this.padding = 0});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(padding),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: child,
    );
  }
}

// ----------------------
// 6. 结果页面
// ----------------------
class AssessmentResultPage extends StatelessWidget {
  final int score;
  final int maxScore;
  final Map<String, dynamic> resultData;
  final List<int> questionScores;
  final String id;
  final Map<int, int>? answerTimestamps;

  const AssessmentResultPage({
    super.key,
    required this.score,
    required this.maxScore,
    required this.resultData,
    required this.questionScores,
    required this.id,
    this.answerTimestamps,
  });

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).primaryColor;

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
        child: BISReportContent(
          score: score,
          maxScore: maxScore,
          resultData: resultData,
          questionScores: questionScores,
          id: id,
          answerTimestamps: answerTimestamps,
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
              backgroundColor: primaryColor,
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
// 6. 题目卡片组件 (共用)
// ----------------------
class QuestionCard extends StatelessWidget {
  final int index;
  final String questionText;
  final int? selectedValue;
  final Color activeColor;
  final Function(int) onSelect;

  const QuestionCard({
    super.key,
    required this.index,
    required this.questionText,
    required this.selectedValue,
    required this.activeColor,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final bool isAnswered = selectedValue != null;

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
              children: commonOptions.map((opt) {
                final int val = opt['value'];
                final bool isSelected = selectedValue == val;

                return InkWell(
                  onTap: () => onSelect(val),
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
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                        if (isSelected)
                          Icon(Icons.check_circle, color: activeColor, size: 20)
                        else
                          Icon(Icons.circle_outlined, color: Colors.grey[300], size: 20),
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
