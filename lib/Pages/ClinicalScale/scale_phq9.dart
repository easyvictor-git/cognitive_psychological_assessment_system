import 'package:cognitive_psychological_assessment_system/main.dart';
import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:epstudio_base_flutter/epstudio_base_flutter.dart' as base;
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import '../../Common/Algorithms/eeg_analyzer.dart';
import '../../Common/Algorithms/paradigm_analyzer.dart';
import '../../Model/report_model.dart';
import 'Components/CommonChartsGroup/common_charts_group.dart';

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

const optionMaxScore = 3;

// ----------------------
// 4. 测评主页面
// ----------------------
class PHQ9AssessmentPage extends StatefulWidget {
  final bool isInComboMode;
  final Function(Map<String, dynamic>)? onCompleted;
  const PHQ9AssessmentPage({super.key, this.isInComboMode = false, this.onCompleted});

  @override
  State<PHQ9AssessmentPage> createState() => _PHQ9AssessmentPageState();
}

class _PHQ9AssessmentPageState extends State<PHQ9AssessmentPage> {
  final Map<int, int> _answers = {};
  final Map<int, int> _answerTimestamps = {};  // 记录每道题的答题时间戳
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

    if (widget.isInComboMode) {
      // 组合模式：显示提交成功弹窗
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
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: const Color(0xFFDFF0D8),
                      borderRadius: BorderRadius.circular(40),
                    ),
                    child: const Icon(
                      Icons.check_circle,
                      size: 48,
                      color: Colors.green,
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    "提交成功",
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    "您的测评数据已成功保存",
                    style: TextStyle(fontSize: 16, color: Colors.black54),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 32),
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: FilledButton(
                      onPressed: () {
                        Navigator.of(context).pop();
                        // 如果有回调函数，传递完整报告数据；否则返回上一级页面
                        if (widget.onCompleted != null) {
                          print('=== PHQ9提交 ===');
                          print('id: $id');
                          print('totalScore: $totalScore');
                          print('scaleName: $name');
                          widget.onCompleted!({
                            'id': id,
                            'totalScore': totalScore,
                            'answers': Map.from(_answers),
                            'questionScores': questionScores,
                            'interpretation': reportModel.desc,
                            'level': reportModel.severityLevel,
                            'maxScore': 27,
                            'optionMaxScore': optionMaxScore,
                            'scaleName': name,
                            'completedAt': DateTime.now().toIso8601String(),
                            'answerTimestamps': Map.from(_answerTimestamps),
                          });
                        } else {
                          Navigator.of(context).pop(true);
                        }
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF4338CA),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        "下一步",
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    } else {
      // 单独模式：跳转到结果页面
      final bool? shouldReset = await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => AssessmentResultPage(
            score: totalScore,
            maxScore: 27,
            resultData: resultData,
            questionScores: questionScores,
            id: id,
            answerTimestamps: Map.from(_answerTimestamps),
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
// 5. 结果页面
// ----------------------
class AssessmentResultPage extends StatefulWidget {
  final int score;
  final int maxScore;
  final Map<String, dynamic> resultData;
  final List<int> questionScores;
  final String id;
  final Map<int, int>? answerTimestamps;  // 改为可选参数

  const AssessmentResultPage({
    super.key,
    required this.score,
    required this.maxScore,
    required this.resultData,
    required this.questionScores,
    required this.id,
    this.answerTimestamps,  // 可选参数
  });

  @override
  State<AssessmentResultPage> createState() => _AssessmentResultPageState();
}

// PHQ9报告内容组件（可嵌入其他页面）
class PHQ9ReportContent extends StatefulWidget {
  final int score;
  final int maxScore;
  final Map<String, dynamic> resultData;
  final List<int> questionScores;
  final String id;
  final Map<int, int>? answerTimestamps;  // 答题时间戳（可选）

  const PHQ9ReportContent({
    super.key,
    required this.score,
    required this.maxScore,
    required this.resultData,
    required this.questionScores,
    required this.id,
    this.answerTimestamps,  // 可选参数
  });

  @override
  State<PHQ9ReportContent> createState() => _PHQ9ReportContentState();
}

class _PHQ9ReportContentState extends State<PHQ9ReportContent> {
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

  Future<void> _fetchAnalysisResult() async {
    try {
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
              id: widget.id, reportData: {"AIDesc": analysisContent});
          var result = await EPStudioCtl.instance.supabaseCtl.updateEvaluationRecord(recordsVO);
          print("result 更新量表数据: ${result}");
        }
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

  void _init() async {
    // 只有当 answerTimestamps 有值时才调用算法分析
    if (widget.answerTimestamps == null || widget.answerTimestamps!.isEmpty) {
      print('=== PHQ9量表报告 answerTimestamps 为空，跳过算法分析 ===');
      return;
    }

    print('=== PHQ9量表报告 初始化算法分析 ===');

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

      SDKLogger.instance.i('=== PHQ9 开始调用 calculateEEG ===');
      StroopEEGResult result = await EEGAnalyzer().calculateEEG(recordId, trials);
      SDKLogger.instance.i('=== PHQ9 calculateEEG 调用完成 ===');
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
      print('PHQ9 EEG分析失败: $e');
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
        // 分数展示卡片
        CommonChartsGroup(
          score: widget.score,
          totalMaxScore: widget.maxScore,
          optionMaxScore: optionMaxScore,
          resultData: widget.resultData,
          questionScores: widget.questionScores,
          id: widget.id,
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
        const SizedBox(height: 32),
      ],
    );
  }
}

// 原有的AssessmentResultPage保持不变
class _AssessmentResultPageState extends State<AssessmentResultPage> {
  @override
  Widget build(BuildContext context) {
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
        child: PHQ9ReportContent(
          score: widget.score,
          maxScore: widget.maxScore,
          resultData: widget.resultData,
          questionScores: widget.questionScores,
          id: widget.id,
          answerTimestamps: widget.answerTimestamps,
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
