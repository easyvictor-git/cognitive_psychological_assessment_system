import 'package:cognitive_psychological_assessment_system/main.dart';
import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:epstudio_base_flutter/epstudio_base_flutter.dart' as base;
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:cognitive_psychological_assessment_system/Model/report_model.dart';

import '../../Common/Algorithms/eeg_analyzer.dart';
import '../../Common/Algorithms/paradigm_analyzer.dart';
import 'Components/CommonChartsGroup/common_charts_group.dart';

void main() {
  runApp(const AQ50App());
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
class AQ50App extends StatelessWidget {
  const AQ50App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'AQ50 Assessment',
      scrollBehavior: AppScrollBehavior(),
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF8FAFC), // Slate 50
        primaryColor: Colors.orange[600], // Orange 600
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.orange[600]!,
          background: const Color(0xFFF8FAFC),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          elevation: 0.5,
          scrolledUnderElevation: 0,
        ),
      ),
      home: const AQ50AssessmentPage(),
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

// 完整的50道题目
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
  "我觉得社交场合让我很轻松自在。", // 11
  "我往往会注意到其他人忽略的细节。", // 12
  "我还是那种要么完全专注于一件事，要么完全不看的状态（很难一心二用）。", // 13
  "我觉得编一个故事来哄别人开心是件容易的事。", // 14
  "我很容易被人吸引（无论是性格还是外貌，指会对该人产生兴趣）。", // 15
  "即便我该做这种事情，但我还是倾向于不过多地跟人闲聊。", // 16
  "当我在听别人说话时，我很难听出别人的言外之意。", // 17
  "当我做事情的时候，如果不按照固定程序来做，我会感到很难受。", // 18
  "我可以将数字和图案这类的东西联系起来。", // 19
  "当我在读故事的时候，我发现即使故事还没讲完，这其中的人物意图我也能很难懂。", // 20
  "我并不怎么爱看小说。", // 21
  "我很难在那交新朋友。", // 22
  "我总是会注意到事物的规律。", // 23
  "我更愿意去剧院看戏，而不是去博物馆。", // 24
  "哪怕我的生活常规被打乱，我也不会感到不安。", // 25
  "我经常发现我在跟别人聊天时，不知道该怎么把天继续聊下去。", // 26
  "跟我沟通的人如果能把话说明白，那我跟他沟通起来就很容易（该题指能理解直接的意思，不能理解含糊）。", // 27
  "我通常更关注大局，而不是细节。", // 28
  "我不善于记电话号码。", // 29
  "我通常不会注意到这环境或人的细微变化。", // 30
  "我能察觉到谁听我的谈话听烦了。", // 31
  "我觉得要在同一时间做超过一件事是很容易的。", // 32
  "当我在跟别人通电话时，我不知道什么时候该我说话，什么时候该对方说话。", // 33
  "我很喜欢做那种即兴的、随心所欲的事情。", // 34
  "经常有人跟我说，我总是讲同样的事情，以此来折磨别人。", // 35
  "哪怕是有很多人在，我也能很容易地把注意力集中在我想做的事情上。", // 36
  "当我跟别人聊天时，我不能很好地结合语境来理解别人的意思（即只会被动听，不会结合语境上下文）。", // 37
  "我很擅长社交闲聊（social chit-chat）。", // 38
  "人们经常告诉我，我都一直在说同样的事情。", // 39
  "当我还小的时候，我喜欢跟别的孩子一起玩需要假装的游戏（如过家家）。", // 40
  "我很喜欢收集关于某种特定事物的信息（比如汽车、鸟类、火车、植物等）。", // 41
  "我很难想象要是我是别人的话，我会是什么样子的。", // 42
  "我很喜欢仔细地计划我要做的任何事情。", // 43
  "我很喜欢社交场合。", // 44
  "我很难理解别人的意图。", // 45
  "新环境会让我感到焦虑。", // 46
  "我很喜欢去认识新朋友。", // 47
  "我是个很注重礼貌的人（指善于处理社交关系）。", // 48
  "我很不擅长记别人的生日。", // 49
  "对我来说，跟孩子玩假装游戏很容易。", // 50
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
class AQ50AssessmentPage extends StatefulWidget {
  final bool isInComboMode;
  final void Function(Map<String, dynamic>)? onCompleted;
  const AQ50AssessmentPage({super.key, this.isInComboMode = false, this.onCompleted});

  @override
  State<AQ50AssessmentPage> createState() => _AQ50AssessmentPageState();
}

class _AQ50AssessmentPageState extends State<AQ50AssessmentPage> {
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
    if (score <= 10) {
      return {
        "level": "无自闭特质",
        "desc": "您的得分非常低，未表现出明显的自闭症谱系特征。",
        "color": Colors.green,
      };
    } else if (score <= 21) {
      return {
        "level": "平均水平",
        "desc": "您的得分处于普通人群的平均范围内（普通人群均分约为16-17分）。",
        "color": Colors.blue,
      };
    } else if (score <= 31) {
      return {
        "level": "高于平均",
        "desc": "您的得分高于平均水平，表现出部分自闭特质，但这并不一定意味着临床诊断。",
        "color": Colors.orangeAccent,
      };
    } else {
      return {
        "level": "显著的自闭特质",
        "desc": "您的得分较高（≥32分）。研究显示，80%被确诊为自闭症谱系障碍（如阿斯伯格综合征）的成年人得分在此范围内。强烈建议寻求专业诊断。",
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
    String name = "AQ50 孤独症谱系评估(完整版)";
    Map map = {"sub": "孤独症谱系(完整版)"};
    ReportModel reportModel = ReportModel(
        id: id,
        name: name,
        totalScore: totalScore,
        maxScore: 50,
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
                        // 先关闭对话框
                        Navigator.of(dialogContext).pop();
                        // 使用保存的回调引用，确保在正确的上下文中执行
                        if (widget.onCompleted != null) {
                          widget.onCompleted!({
                            'id': id,
                            'totalScore': totalScore,
                            'questionScores': questionScores,
                            'interpretation': resultData['desc'],
                            'level': resultData['level'],
                            'color': resultData['color'],
                            'maxScore': 50,
                            'optionMaxScore': optionMaxScore,
                            'scaleName': name,
                            'completedAt': DateTime.now().toIso8601String(),
                            'answerTimestamps': _answerTimestamps,
                          });
                        } else {
                          Navigator.of(context).pop(true);
                        }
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
          builder: (context) => AQ50AssessmentResultPage(
            score: totalScore,
            maxScore: 50,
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
                  'AQ50 量表自测',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                Text(
                  'Autism-Spectrum Quotient',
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
class AQ50ReportContent extends StatefulWidget {
  final int score;
  final int maxScore;
  final Map<String, dynamic> resultData;
  final List<int> questionScores;
  final String id;
  final Map<int, int>? answerTimestamps;

  const AQ50ReportContent({
    super.key,
    required this.score,
    required this.maxScore,
    required this.resultData,
    required this.questionScores,
    required this.id,
    this.answerTimestamps,
  });

  @override
  State<AQ50ReportContent> createState() => _AQ50ReportContentState();
}

class _AQ50ReportContentState extends State<AQ50ReportContent> {
  String? analysisContent;
  bool isLoading = true;
  StroopEEGResult? _eegResult;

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
      print('=== AQ50量表报告 answerTimestamps 为空，跳过算法分析 ===');
      return;
    }

    print('=== AQ50量表报告 初始化算法分析 ===');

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

      SDKLogger.instance.i('=== AQ50 开始调用 calculateEEG ===');
      StroopEEGResult result = await EEGAnalyzer().calculateEEG(recordId, trials);
      SDKLogger.instance.i('=== AQ50 calculateEEG 调用完成 ===');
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
        paradigmId: 'Scales-AQ50',
        indexList: ['scoresDetail'],
        rawData: {'scoresDetail': scoresDetail},
        participantInfo: '',
        clinicalContext: '',
      );
      final jsonResult = result1.toJson();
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
              id: widget.id!, reportData: {"AIDesc": analysisContent});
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
                      "AQ50 量表仅用于筛查自闭症特质的倾向性，**不能**作为自闭症谱系障碍（ASD）的正式诊断依据。许多非自闭症人群（如极度内向者）也可能获得高分。如果您因这些特质在社交或工作中感到痛苦，请务必前往精神科或心理专科进行综合评估。",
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
class AQ50AssessmentResultPage extends StatelessWidget {
  final int score;
  final int maxScore;
  final Map<String, dynamic> resultData;
  final List<int> questionScores;
  final String id;
  final Map<int, int>? answerTimestamps;

  const AQ50AssessmentResultPage({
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
        child: AQ50ReportContent(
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

// ----------------------
// 7. 分数折线图组件
// ----------------------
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

    // AQ50 分数范围是0-1，所以Y轴刻度为0-1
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
    final List<int> xLabels = [1, 10, 20, 30, 40, 50];
    for (int label in xLabels) {
      final int index = label - 1; // 转换为0-based索引
      if (index >= 0 && index < scores.length) {
        final double x = padding + (index / (scores.length - 1)) * chartWidth;
        canvas.drawLine(
          Offset(x, height - padding),
          Offset(x, height - padding + 5),
          axisPaint,
        );

        textPainter.text = TextSpan(
          text: "$label",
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

    // 绘制数据点（每道题都显示一个点）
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
