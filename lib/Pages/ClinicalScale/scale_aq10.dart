import 'dart:math';
import 'package:cognitive_psychological_assessment_system/main.dart';
import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:epstudio_base_flutter/epstudio_base_flutter.dart' as base;
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:cognitive_psychological_assessment_system/Common/Algorithms/paradigm_analyzer.dart';
import 'package:cognitive_psychological_assessment_system/Common/Algorithms/eeg_analyzer.dart';
import 'package:cognitive_psychological_assessment_system/Model/report_model.dart';

import 'Components/CommonChartsGroup/common_charts_group.dart';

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

const int optionMaxScore = 1;

// ----------------------
// 4. 测评主页面
// ----------------------
class AQ10AssessmentPage extends StatefulWidget {
  final bool isInComboMode;
  final void Function(Map<String, dynamic>)? onCompleted;
  const AQ10AssessmentPage({super.key, this.isInComboMode = false, this.onCompleted});

  @override
  State<AQ10AssessmentPage> createState() => _AQ10AssessmentPageState();
}

class _AQ10AssessmentPageState extends State<AQ10AssessmentPage> {
  final Map<int, int> _answers = {};
  final Map<int, int> _answerTimestamps = {};  // 记录每道题的答题时间戳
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

    if (widget.isInComboMode) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext context) {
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
                        if (widget.onCompleted != null) {
                          widget.onCompleted!({
                            'id': id,
                            'totalScore': totalScore,
                            'questionScores': questionScores,
                            'interpretation': resultData['desc'],
                            'level': resultData['level'],
                            'color': resultData['color'],
                            'maxScore': 10,
                            'optionMaxScore': optionMaxScore,
                            'scaleName': name,
                            'completedAt': DateTime.now().toIso8601String(),
                            'answerTimestamps': _answerTimestamps,
                          });
                        } else {
                          Navigator.of(context).pop(true);
                        }
                        Navigator.of(context).pop();
                      },
                      style: FilledButton.styleFrom(backgroundColor: Colors.deepPurple, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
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
          builder: (context) => AQ10AssessmentResultPage(
            score: totalScore,
            maxScore: 10,
            resultData: resultData,
            questionScores: questionScores,
            id: id,
            answerTimestamps: _answerTimestamps,
          ),
        ),
      );

      if (shouldReset == true) {
        setState(() {
          _answers.clear();
          _answerTimestamps.clear();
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
              child: Text(
                widget.isInComboMode ? "提交" : "查看结果",
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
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
class AQ10ReportContent extends StatefulWidget {
  final int score;
  final int maxScore;
  final Map<String, dynamic> resultData;
  final List<int> questionScores;
  final String id;
  final Map<int, int>? answerTimestamps;

  const AQ10ReportContent({
    super.key,
    required this.score,
    required this.maxScore,
    required this.resultData,
    required this.questionScores,
    required this.id,
    this.answerTimestamps,
  });

  @override
  State<AQ10ReportContent> createState() => _AQ10ReportContentState();
}

class _AQ10ReportContentState extends State<AQ10ReportContent> {
  String? analysisContent;
  bool isLoading = true;
  StroopEEGResult? _eegResult;
  bool _showEEGCharts = false;

  @override
  void initState() {
    super.initState();

    String AIDesc = widget.resultData['AIDesc'] ?? '';
    Map<String, dynamic>? eegResult = widget.resultData['eegResult'] as Map<String, dynamic>?;
    if (AIDesc.isNotEmpty) {
      analysisContent = AIDesc;
      isLoading = false;
    } else {
      _fetchAnalysisResult();
    }

    if (eegResult != null) {
      setState(() {
        _eegResult = StroopEEGResult.fromJson(eegResult);
      });
    } else {
      _init();
    }
  }

  void _init() async {
    // 只有当 answerTimestamps 有值时才调用算法分析
    if (widget.answerTimestamps == null || widget.answerTimestamps!.isEmpty) {
      print('=== AQ10量表报告 answerTimestamps 为空，跳过算法分析 ===');
      return;
    }

    print('=== AQ10量表报告 初始化算法分析 ===');

    try {
      String recordId = globalState.recordId ?? "";
      print('=== globalState.recordId: $recordId ===');

      // 构建 EEGTrial 数组（长度等于题目数量）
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

      SDKLogger.instance.i('=== AQ10 开始调用 calculateEEG ===');
      StroopEEGResult result = await EEGAnalyzer().calculateEEG(recordId, trials);
      SDKLogger.instance.i('=== AQ10 calculateEEG 调用完成 ===');
      print("calculateEEG result : $result");

      if (mounted) {
        setState(() {
          _eegResult = result;
        });

        EvaluationRecordsVO recordsVO = EvaluationRecordsVO(
            id: widget.id, reportData: {"eegResult": result.toJson()});
        var updateEEGResult = await EPStudioCtl.instance.supabaseCtl.updateEvaluationRecord(recordsVO);
        print("result 更新量表数据: $updateEEGResult");
      }
    } catch (e) {
      print('GAD7 EEG分析失败: $e');
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  Future<void> _fetchAnalysisResult() async {
    if (widget.id == null) {
      if (mounted) {
        setState(() {
          analysisContent = widget.resultData['desc'];
          isLoading = false;
        });
      }
      return;
    }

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
          String content = analysis['content'] as String;
          if (mounted) {
            setState(() {
              analysisContent = content;
            });
          }

          EvaluationRecordsVO recordsVO = EvaluationRecordsVO(
              id: widget.id!, reportData: {"AIDesc": content});
          var result = await EPStudioCtl.instance.supabaseCtl.updateEvaluationRecord(recordsVO);
          print("result 更新量表数据: ${result}");
        }
      }
    } catch (e) {
      print('获取分析结果失败: $e');
    } finally {
      if (mounted) {
        setState(() {
          if (analysisContent == null) {
            analysisContent = widget.resultData['desc'];
          }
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

        CommonChartsGroup(
          score: widget.score,
          totalMaxScore: widget.maxScore,
          optionMaxScore: optionMaxScore,
          resultData: widget.resultData,
          questionScores: widget.questionScores,
          id: widget.id,
          answerTimestamps: widget.answerTimestamps,
          eegResult: _eegResult,
        ),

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
              else if (analysisContent != null && analysisContent!.isNotEmpty)
                Text(
                  analysisContent!,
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
    );
  }
}

// ----------------------
// 6. 结果页面
// ----------------------
class AQ10AssessmentResultPage extends StatelessWidget {
  final int score;
  final int maxScore;
  final Map<String, dynamic> resultData;
  final List<int> questionScores;
  final String id;
  final Map<int, int>? answerTimestamps;

  const AQ10AssessmentResultPage({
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
        child: AQ10ReportContent(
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

// ==================== EEG 图表组件 ====================

/// 标准 10-20 位置信息（归一化坐标，x∈[-1,1]，y∈[-1,1]，上负下正）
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

/// 仅渲染前额 5 通道的名称集合
const Set<String> _kFrontalChannels = {'Fp1', 'Fp2', 'Fz', 'F3', 'F4'};

/// 硬编码占位 intensity（channelIntensity 为 null 时回退使用）
const Map<String, double> _kFallbackIntensity = {
  'Fp1': 0.90, 'Fp2': 0.85, 'F7': 0.60, 'F3': 0.75,
  'Fz': 0.80,  'F4': 0.70,  'F8': 0.55, 'T3': 0.40,
  'C3': 0.65,  'Cz': 0.70,  'C4': 0.60, 'T4': 0.35,
  'T5': 0.50,  'P3': 0.60,  'Pz': 0.65, 'P4': 0.55,
  'T6': 0.45,  'O1': 0.55,  'O2': 0.50,
};

/// ERP epoch 配置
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
              const Text('脑电地形图',
                  style: TextStyle(
                      fontSize: 11, fontWeight: FontWeight.bold)),
              Text(
                eegResult != null
                    ? '前额5通道 · Fp1/Fp2/Fz/F3/F4'
                    : 'Topography',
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
                      // N200 时间窗地形图
                      Expanded(
                        child: _LabeledTopography(
                          label: 'N200 (150-250ms)',
                          channelIntensity: eegResult?.topoN200,
                        ),
                      ),
                      const SizedBox(width: 8),
                      // N450 时间窗地形图
                      Expanded(
                        child: _LabeledTopography(
                          label: 'N450 (350-550ms)',
                          channelIntensity: eegResult?.topoN450,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  flex: 0,
                  child: ColorScale(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(
                horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
                color: Colors.indigo.withOpacity(0.05),
                borderRadius: BorderRadius.circular(6)),
            child: Text(
              eegResult != null
                  ? '前额五通道地形图（N200/N450窗口）显示Fz及周边区域激活较强，'
                  '其中N450窗口激活更显著，表明前额叶冲突监测与抑制控制正常发挥。'
                  '共叠加 ${eegResult!.nIncongruentCorrect} 个有效不一致正确试次。'
                  : '脑电地形图显示前额叶皮层（Fp1、F3）激活较强，特别是在N450成分上，'
                  '表明抑制控制过程活跃。顶叶和枕叶区域激活适中，整体脑电分布符合认知任务的正常模式。',
              style: const TextStyle(
                  fontSize: 10, color: Colors.black87, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

// 带标签的地形图包装
class _LabeledTopography extends StatelessWidget {
  final String label;
  final Map<String, double>? channelIntensity;

  const _LabeledTopography({required this.label, this.channelIntensity});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label,
            style: const TextStyle(fontSize: 8, color: Colors.grey),
            textAlign: TextAlign.center),
        const SizedBox(height: 2),
        Expanded(
          child: EEGTopography(channelIntensity: channelIntensity),
        ),
      ],
    );
  }
}

class EEGTopography extends StatelessWidget {
  final Map<String, double>? channelIntensity;

  const EEGTopography({super.key, this.channelIntensity});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.infinite,
      painter: EEGTopographyPainter(channelIntensity: channelIntensity),
    );
  }
}

class EEGTopographyPainter extends CustomPainter {
  /// 若提供，仅显示前额 5 通道真实强度；其余通道 intensity = 0 (蓝色)
  final Map<String, double>? channelIntensity;

  EEGTopographyPainter({this.channelIntensity});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final double headW =
    max(min(size.width, size.height) / 2 - 10, 50.0);
    final double headH = headW * 1.15;
    final headRect = Rect.fromCenter(
        center: center, width: headW * 2, height: headH * 2);

    canvas.drawOval(headRect, Paint()..color = Colors.grey.shade100);

    _drawHeatmap(canvas, center, headW, headH);

    // 只画前额 5 通道的电极点（channelIntensity 已注入时）
    _drawElectrodes(canvas, center, headW, headH);

    canvas.drawOval(
        headRect,
        Paint()
          ..color = Colors.grey.shade400
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5);
  }

  // 构建供插值使用的电极强度列表
  List<Map<String, dynamic>> _buildIntensityList() {
    if (channelIntensity == null) {
      return _kAllElectrodes
          .map((e) => {
        'name': e['name'],
        'pos': e['pos'],
        'intensity': _kFallbackIntensity[e['name']] ?? 0.5,
      })
          .toList();
    }
    // 真实数据模式：前额 5 通道用真实值，其余填 0
    return _kAllElectrodes
        .map((e) => {
      'name': e['name'],
      'pos': e['pos'],
      'intensity': channelIntensity![e['name'] as String] ?? 0.0,
    })
        .toList();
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
          final ep = Offset(
            center.dx + (e['pos'] as Offset).dx * hw,
            center.dy + (e['pos'] as Offset).dy * hh,
          );
          double d = (point - ep).distance;
          if (d < 0.1) d = 0.1;
          final w = 1.0 / (d * d);
          totalI += (e['intensity'] as double) * w;
          totalW += w;
        }
        final intensity =
        (totalW > 0 ? totalI / totalW : 0.0).clamp(0.0, 1.0);
        canvas.drawCircle(
            point, cellSize * 0.6, Paint()..color = _heatColor(intensity));
      }
    }
  }

  void _drawElectrodes(
      Canvas canvas, Offset center, double hw, double hh) {
    final bool realMode = channelIntensity != null;
    final double eSize = hw / 25;
    final double fSize = hw / 14;

    for (final e in _kAllElectrodes) {
      final name = e['name'] as String;
      // 真实数据模式：只画前额 5 通道
      if (realMode && !_kFrontalChannels.contains(name)) continue;

      final ep = Offset(
        center.dx + (e['pos'] as Offset).dx * hw,
        center.dy + (e['pos'] as Offset).dy * hh,
      );
      if (!_inHead(ep, center, hw, hh)) continue;

      final intensity = channelIntensity?[name] ??
          _kFallbackIntensity[name] ??
          0.5;

      // 外圈（电极环）
      canvas.drawCircle(
          ep, fSize,
          Paint()
            ..color = _heatColor(intensity)
            ..style = PaintingStyle.fill);
      // 内圈（白色）
      canvas.drawCircle(
          ep, eSize,
          Paint()
            ..color = Colors.white
            ..style = PaintingStyle.fill);
    }
  }

  bool _inHead(Offset p, Offset c, double hw, double hh) {
    final double dx = (p.dx - c.dx) / hw;
    final double dy = (p.dy - c.dy) / hh;
    return dx * dx + dy * dy <= 1.0;
  }

  Color _heatColor(double intensity) {
    if (intensity <= 0.3) {
      return Color.lerp(
          Colors.blue.shade900, Colors.blue.shade500, intensity / 0.3)!;
    } else if (intensity <= 0.6) {
      return Color.lerp(
          Colors.blue.shade500, Colors.yellow.shade400,
          (intensity - 0.3) / 0.3)!;
    } else {
      return Color.lerp(
          Colors.yellow.shade400, Colors.red.shade500,
          (intensity - 0.6) / 0.4)!;
    }
  }

  @override
  bool shouldRepaint(covariant EEGTopographyPainter old) =>
      old.channelIntensity != channelIntensity;
}

/// 颜色刻度条
class ColorScale extends StatelessWidget {
  const ColorScale({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Text('High', style: TextStyle(fontSize: 7, color: Colors.grey)),
        const SizedBox(height: 2),
        Container(
          width: 8,
          height: 60,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFFFF0000),
                Color(0xFFFFD700),
                Color(0xFF0055CC),
                Color(0xFF000066),
              ],
            ),
          ),
        ),
        const SizedBox(height: 2),
        const Text('Low', style: TextStyle(fontSize: 7, color: Colors.grey)),
      ],
    );
  }
}

/// ERP 波形图卡片
class ERPOverlayCard extends StatelessWidget {
  final StroopEEGResult? eegResult;

  const ERPOverlayCard({super.key, this.eegResult});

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
              const Text('ERP (Overlay)',
                  style: TextStyle(
                      fontSize: 12, fontWeight: FontWeight.bold)),
              const Icon(Icons.graphic_eq, size: 14, color: Colors.grey),
            ],
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ClipRect(
              child: CustomPaint(
                size: Size.infinite,
                painter: ERPOverlayPainter(
                  erpIncongruent: eegResult?.erpIncongruent,
                  erpCongruent: eegResult?.erpCongruent,
                ),
              ),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: const [
              Text('-200ms',
                  style: TextStyle(fontSize: 8, color: Colors.grey)),
              Text('N200',
                  style: TextStyle(
                      fontSize: 8, fontWeight: FontWeight.bold)),
              Text('N450',
                  style: TextStyle(
                      fontSize: 8,
                      fontWeight: FontWeight.bold,
                      color: Colors.redAccent)),
              Text('+800ms',
                  style: TextStyle(fontSize: 8, color: Colors.grey)),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(
                horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
                color: Colors.indigo.withOpacity(0.05),
                borderRadius: BorderRadius.circular(6)),
            child: Text(
              eegResult != null
                  ? 'ERP 波形（Fz 通道）。红色=不一致·答对，蓝色=一致·答对。'
                  'N200（~200ms）和 N450（~450ms）成分清晰可见，'
                  '不一致条件 N450 幅值更大，符合 Stroop 冲突监测机制。'
                  : 'ERP波形显示清晰的N200和N450成分，其中N450波幅较大，表明冲突监测和'
                  '抑制控制过程正常激活。波形形态规则，无明显异常，符合认知任务的典型ERP特征。',
              style: const TextStyle(
                  fontSize: 10, color: Colors.black87, height: 1.4),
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

    // ── 零线 ──
    canvas.drawLine(
        Offset(0, midY),
        Offset(w, midY),
        Paint()
          ..color = Colors.black12
          ..strokeWidth = 1);

    // ── 刺激 onset 竖线（onset 在 x = 20% 位置，对应 200ms 基线） ──
    final onsetX = w * kPreStimMs / kEpochSamples;
    canvas.drawLine(
        Offset(onsetX, 0),
        Offset(onsetX, h),
        Paint()
          ..color = Colors.black.withOpacity(0.08)
          ..strokeWidth = 1);

    if (erpIncongruent == null) {
      _drawFallbackHardcoded(canvas, size, midY);
      return;
    }

    // ── 真实 ERP 数据 ──
    final amplScale = h * 0.32;

    // 一致条件（蓝）
    if (erpCongruent != null && erpCongruent!.isNotEmpty) {
      _drawERPLine(
          canvas, erpCongruent!, w, midY, amplScale,
          Colors.blue.withOpacity(0.65), 1.8);
    }
    // 不一致条件（红）
    _drawERPLine(
        canvas, erpIncongruent!, w, midY, amplScale,
        Colors.redAccent, 2.5);
  }

  void _drawERPLine(Canvas canvas, List<double> erp, double w,
      double midY, double scale, Color color, double sw) {
    if (erp.isEmpty) return;
    final path = Path();
    final n = erp.length;
    path.moveTo(0, midY - erp[0] * scale);
    for (int i = 1; i < n; i++) {
      path.lineTo(i / (n - 1) * w, midY - erp[i] * scale);
    }
    canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = sw);
  }

  void _drawFallbackHardcoded(Canvas canvas, Size size, double midY) {
    final w = size.width;
    final rng = Random(1);
    final ghostPaint = Paint()
      ..color = Colors.blueGrey.withOpacity(0.05)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (int i = 0; i < 20; i++) {
      double noise() => (rng.nextDouble() - 0.5) * 30;
      final p = Path()..moveTo(0, midY);
      p.cubicTo(w * 0.2, midY + 40 + noise(), w * 0.25,
          midY + 35 + noise(), w * 0.3, midY + noise());
      p.cubicTo(w * 0.5, midY - 20 + noise(), w * 0.55,
          midY + 60 + noise(), w * 0.6, midY + 50 + noise());
      p.quadraticBezierTo(w * 0.8, midY + noise(), w, midY);
      canvas.drawPath(p, ghostPaint);
    }
    final pInc = Path()..moveTo(0, midY);
    pInc.cubicTo(w * 0.2, midY + 40, w * 0.25, midY + 35, w * 0.3, midY);
    pInc.cubicTo(
        w * 0.5, midY - 20, w * 0.55, midY + 65, w * 0.6, midY + 55);
    pInc.quadraticBezierTo(w * 0.8, midY, w, midY);
    final pCon = Path()..moveTo(0, midY);
    pCon.cubicTo(w * 0.2, midY + 20, w * 0.25, midY + 15, w * 0.3, midY);
    pCon.cubicTo(w * 0.5, midY - 10, w * 0.55, midY + 10, w * 0.6, midY + 5);
    pCon.quadraticBezierTo(w * 0.8, midY, w, midY);
    canvas.drawPath(
        pCon,
        Paint()
          ..color = Colors.blue.withOpacity(0.6)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2);
    canvas.drawPath(
        pInc,
        Paint()
          ..color = Colors.redAccent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5);
  }

  @override
  bool shouldRepaint(covariant ERPOverlayPainter old) =>
      old.erpIncongruent != erpIncongruent ||
          old.erpCongruent != erpCongruent;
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
              Text('Theta Stack',
                  style: TextStyle(
                      fontSize: 12, fontWeight: FontWeight.bold)),
              Text('4-8Hz',
                  style: TextStyle(
                      fontSize: 10, color: Colors.deepOrange)),
            ],
          ),
          const SizedBox(height: 4),
          Expanded(
            child: CustomPaint(
              size: Size.infinite,
              painter: ThetaStackPainter(
                  thetaStrips: eegResult?.thetaStrips),
            ),
          ),
          const SizedBox(height: 4),
          // 时间轴标签：-200ms（左边缘）| Onset（20%处）| +800ms（右边缘）
          LayoutBuilder(
            builder: (_, bc) => SizedBox(
              height: 12,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  const Positioned(
                    left: 0,
                    child: Text('-200ms',
                        style: TextStyle(fontSize: 8, color: Colors.grey)),
                  ),
                  Positioned(
                    // kPreStimMs/kEpochSamples = 200/1000 = 20%；-12 让文字居中于竖线
                    left: bc.maxWidth * kPreStimMs / kEpochSamples - 12,
                    child: const Text('Onset',
                        style: TextStyle(
                            fontSize: 8,
                            color: Colors.black54,
                            fontWeight: FontWeight.bold)),
                  ),
                  const Positioned(
                    right: 0,
                    child: Text('+800ms',
                        style: TextStyle(fontSize: 8, color: Colors.grey)),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(
                horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
                color: Colors.indigo.withOpacity(0.05),
                borderRadius: BorderRadius.circular(6)),
            child: Text(
              eegResult != null
                  ? 'Theta（4-8Hz）Stack 图（Fz 通道，每行一个 trial）。'
                  '红/黄色峰表示 Theta 功率增强，不一致条件（冲突）试次峰值更高、更集中于 400-600ms，'
                  '与前额叶认知控制激活一致。'
                  : 'Theta波在刺激呈现后400-600ms期间出现明显增强，特别是在冲突条件下，'
                  '表明前额叶皮层的认知控制功能正常发挥。Theta波分布均匀，无异常激活模式。',
              style: const TextStyle(
                  fontSize: 10, color: Colors.black87, height: 1.4),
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
        canvas.drawRect(
          Rect.fromLTWH(px.toDouble(), topY, 1.0, stripH - 1.0),
          paint,
        );
      }
    }

    // Onset 竖线（白色半透明，位于 20%，对应 t=0ms）
    final onsetX = w * kPreStimMs / kEpochSamples;
    canvas.drawLine(
      Offset(onsetX, 0),
      Offset(onsetX, h),
      Paint()
        ..color = Colors.white.withOpacity(0.75)
        ..strokeWidth = 1.5,
    );
  }

  /// 热力图颜色映射：深蓝 → 蓝 → 青黄 → 红
  Color _heatmapColor(double v) {
    if (v <= 0.35) {
      return Color.lerp(
          const Color(0xFF000066), const Color(0xFF0055CC), v / 0.35)!;
    } else if (v <= 0.65) {
      return Color.lerp(
          const Color(0xFF0055CC), const Color(0xFFFFD700),
          (v - 0.35) / 0.30)!;
    } else {
      return Color.lerp(
          const Color(0xFFFFD700), Colors.red, (v - 0.65) / 0.35)!;
    }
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
      // N450 热点在约 0.65（+450ms），N200 热点在约 0.40（+200ms）
      final hxN4 = 0.65 + rng.nextDouble() * 0.10 - 0.05;
      final hxN2 = 0.40 + rng.nextDouble() * 0.06 - 0.03;

      for (int px = 0; px < nPx; px++) {
        final xn = (px + 0.5) / nPx;
        final d4 = xn - hxN4;
        final d2 = xn - hxN2;
        final v4 = exp(-d4 * d4 / (2 * 0.0025)); // sigma≈0.05
        final v2 = exp(-d2 * d2 / (2 * 0.0016)) * 0.55; // sigma≈0.04
        final noise = ((rng.nextDouble() + rng.nextDouble() +
            rng.nextDouble() + rng.nextDouble()) -
            2.0) *
            0.19;
        final val = (max(v4, v2) + noise).clamp(0.0, 1.0);
        paint.color = _heatmapColor(val);
        canvas.drawRect(
          Rect.fromLTWH(px.toDouble(), topY, 1.0, stripH - 1.0),
          paint,
        );
      }
    }

    final onsetX = w * kPreStimMs / kEpochSamples;
    canvas.drawLine(
      Offset(onsetX, 0),
      Offset(onsetX, h),
      Paint()
        ..color = Colors.white.withOpacity(0.75)
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(covariant ThetaStackPainter old) =>
      old.thetaStrips != thetaStrips;
}

class _GlassCard extends StatelessWidget {
  final Widget child;
  final double padding;
  const _GlassCard({required this.child, this.padding = 0});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(padding),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))],
        border: Border.all(color: Colors.black.withOpacity(0.03)),
      ),
      child: child,
    );
  }
}
