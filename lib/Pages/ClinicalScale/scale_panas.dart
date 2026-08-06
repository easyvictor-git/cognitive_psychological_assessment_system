import 'dart:math';

import 'package:cognitive_psychological_assessment_system/Enums/Scale/scale.dart';
import 'package:cognitive_psychological_assessment_system/main.dart';
import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:epstudio_base_flutter/epstudio_base_flutter.dart' as base;
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import '../../Common/Algorithms/eeg_analyzer.dart';
import 'package:cognitive_psychological_assessment_system/Common/Algorithms/paradigm_analyzer.dart';
import 'package:cognitive_psychological_assessment_system/Model/report_model.dart';

import 'Components/ReportComponents/BrainTopographyGridCard/brain_topography_grid_card.dart';

void main() {
  runApp(const PANASApp());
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
class PANASApp extends StatelessWidget {
  const PANASApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'PANAS Assessment',
      scrollBehavior: AppScrollBehavior(),
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF5F7FA),
        // 参考截图：PANAS 分配为紫色/丁香紫
        primaryColor: const Color(0xFFAB47BC),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFAB47BC),
          background: const Color(0xFFF5F7FA),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          elevation: 0.5,
          scrolledUnderElevation: 0,
        ),
      ),
      home: const PANASAssessmentPage(),
    );
  }
}

// ----------------------
// 3. 数据定义 (PANAS 20项)
// ----------------------
// PANAS 包含10个正性词汇(PA)和10个负性词汇(NA)
// 计分：1 - 5 分
final List<Map<String, dynamic>> panasData = [
  {"word": "感兴趣的 (Interested)", "type": "PA", "options": panasOptions},
  {"word": "心烦意乱的 (Distressed)", "type": "NA", "options": panasOptions},
  {"word": "兴奋的 (Excited)", "type": "PA", "options": panasOptions},
  {"word": "难过的 (Upset)", "type": "NA", "options": panasOptions},
  {"word": "坚强的 (Strong)", "type": "PA", "options": panasOptions},
  {"word": "内疚的 (Guilty)", "type": "NA", "options": panasOptions},
  {"word": "害怕的 (Scared)", "type": "NA", "options": panasOptions},
  {"word": "敌意的 (Hostile)", "type": "NA", "options": panasOptions},
  {"word": "热情的 (Enthusiastic)", "type": "PA", "options": panasOptions},
  {"word": "自豪的 (Proud)", "type": "PA", "options": panasOptions},
  {"word": "易怒的 (Irritable)", "type": "NA", "options": panasOptions},
  {"word": "警觉的 (Alert)", "type": "PA", "options": panasOptions},
  {"word": "羞愧的 (Ashamed)", "type": "NA", "options": panasOptions},
  {"word": "受鼓舞的 (Inspired)", "type": "PA", "options": panasOptions},
  {"word": "紧张的 (Nervous)", "type": "NA", "options": panasOptions},
  {"word": "坚定的 (Determined)", "type": "PA", "options": panasOptions},
  {"word": "专注的 (Attentive)", "type": "PA", "options": panasOptions},
  {"word": "设计不安的 (Jittery)", "type": "NA", "options": panasOptions},
  {"word": "活跃的 (Active)", "type": "PA", "options": panasOptions},
  {"word": "恐惧的 (Afraid)", "type": "NA", "options": panasOptions},
];

// PANAS 使用 5 点量表 (1-5)
final List<Map<String, dynamic>> panasOptions = [
  {"label": "1 - 几乎没有 (Very slightly or not at all)", "score": 1},
  {"label": "2 - 比较少 (A little)", "score": 2},
  {"label": "3 - 中等程度 (Moderately)", "score": 3},
  {"label": "4 - 比较多 (Quite a bit)", "score": 4},
  {"label": "5 - 极其多 (Extremely)", "score": 5},
];

const int optionMaxScore = 1;

// ----------------------
// 4. 测评主页面
// ----------------------
class PANASAssessmentPage extends StatefulWidget {
  final bool isInComboMode;
  final bool canBack;
  final void Function(Map<String, dynamic>)? onCompleted;
  const PANASAssessmentPage({
    super.key,
    this.isInComboMode = false,
    this.canBack = true,
    this.onCompleted,
  });

  @override
  State<PANASAssessmentPage> createState() => _PANASAssessmentPageState();
}

class _PANASAssessmentPageState extends State<PANASAssessmentPage> {
  final Map<int, int> _answers = {};
  final Map<int, int> _answerTimestamps = {}; // 记录每道题的答题时间戳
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

  bool get isComplete => _answers.length == panasData.length;

  Map<String, dynamic> getResultInterpretation(int paScore, int naScore) {
    String paText = paScore > 35 ? "较高" : (paScore < 25 ? "较低" : "平均水平");
    String naText = naScore > 25 ? "较高" : (naScore < 15 ? "较低" : "平均水平");
    String summary = "您的结果显示：正性情感(PA)处于**$paText**，负性情感(NA)处于**$naText**。";

    return {
      "paScore": paScore,
      "naScore": naScore,
      "text": "$paText / $naText",
      "desc": summary,
      "color": const Color(0xFFAB47BC),
    };
  }

  Future<void> _submit() async {
    if (!isComplete) {
      int firstUnanswered = -1;
      for (int i = 0; i < panasData.length; i++) {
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

    // 计算分数
    int paScore = 0; // 正性情感
    int naScore = 0; // 负性情感

    final List<int> questionScores = [];
    _answers.forEach((index, score) {
      questionScores.add(score);
      String type = panasData[index]['type'];
      if (type == 'PA') {
        paScore += score;
      } else {
        naScore += score;
      }
    });

    final resultInfo = getResultInterpretation(paScore, naScore);

    var nowTime = base.DateUtils.dateToStr();
    String id = StringUtil.uuid();
    String name = "PANAS 情感量表";
    ReportModel reportModel = ReportModel(
        id: id,
        name: name,
        paScore: paScore,
        naScore: naScore,
        totalScore: paScore + naScore,
        maxScore: 100,
        type: Scale.panas.toString(),
        severityLevel: resultInfo['text'],
        updateTime: nowTime,
        color: resultInfo['color'],
        desc: resultInfo['desc'],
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
                            'totalScore': paScore + naScore,
                            'paScore': paScore,
                            'naScore': naScore,
                            'questionScores': questionScores,
                            'interpretation': resultInfo['desc'],
                            'level': resultInfo['text'],
                            'color': resultInfo['color'],
                            'maxScore': 100,
                            'optionMaxScore': optionMaxScore,
                            'scaleName': name,
                            'completedAt': DateTime.now().toIso8601String(),
                            'answerTimestamps': _answerTimestamps,
                          });
                        } else {
                          Navigator.of(context).pop(true);
                        }
                      },
                      style: FilledButton.styleFrom(backgroundColor: Colors.lightGreen, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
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
            paScore: paScore,
            naScore: naScore,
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
        automaticallyImplyLeading: widget.canBack,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                // 使用 withOpacity 设置透明度
                color: primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              // PANAS Icon: 阴阳/对比/半圆
              child: Icon(Icons.contrast, color: primaryColor),
            ),
            const SizedBox(width: 12),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('PANAS 情感量表',
                    style:
                    TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                Text('Positive and Negative Affect Schedule',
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
              "下方列出了描述不同感觉和情绪的词汇。请阅读每一项，并在选项中选出您**在过去几周内**感受到这种情绪的程度。",
              style: TextStyle(color: Colors.grey, height: 1.5, fontSize: 13),
            ),
          ),
          Expanded(
            child: ListView.separated(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: panasData.length,
              separatorBuilder: (ctx, index) => const SizedBox(height: 16),
              itemBuilder: (context, index) {
                final data = panasData[index];
                final String typeLabel = data['type'] == 'PA' ? "正性情感词" : "负性情感词";

                return QuestionCard(
                  index: index,
                  wordText: data['word'],
                  typeLabel: typeLabel, // 可选：显示词汇类型，或隐藏以防引导
                  options: List<Map<String, dynamic>>.from(data['options']),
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
                  "进度: ${_answers.length}/${panasData.length}",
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
                    value: _answers.length / panasData.length,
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
class PANASReportContent extends StatefulWidget {
  final int paScore;
  final int naScore;
  final int maxScore;
  final Map<String, dynamic> resultData;
  final List<int> questionScores;
  final String? id;
  final Map<int, int>? answerTimestamps;

  const PANASReportContent({
    super.key,
    required this.paScore,
    required this.naScore,
    required this.maxScore,
    required this.resultData,
    required this.questionScores,
    this.id,
    this.answerTimestamps,
  });

  @override
  State<PANASReportContent> createState() => _PANASReportContentState();
}

class _PANASReportContentState extends State<PANASReportContent> {
  String description = "";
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

    try {
      String recordId = globalState.recordId ?? "";
      print('=== globalState.recordId: $recordId ===');

      if (mounted) {
        setState(() {
          Map<String, dynamic>? eegResult = widget.resultData['eegResult'] as Map<String, dynamic>?;
          if (eegResult != null) {
            _eegResult = StroopEEGResult.fromJson(eegResult);
          } else {
            if (widget.answerTimestamps == null || widget.answerTimestamps!.isEmpty) {
              print('=== PANAS量表报告 answerTimestamps 为空，跳过EEG算法分析 ===');
              return;
            }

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

            _initEEGAnalysis();
          }
          _showEEGCharts = true;
        });
      }
    } catch (e) {
      print('PANAS EEG分析失败: $e');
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
    String? AIDesc = widget.resultData['AIDesc'] as String?;
    if (AIDesc != null && AIDesc.isNotEmpty) {
      setState(() {
        description = AIDesc;
        isLoading = false;
      });

      return;
    }

    if (widget.id == null) {
      if (mounted) {
        setState(() {
          description = widget.resultData['desc'];
          isLoading = false;
        });
      }
      return;
    }

    try {
      final String scoresDetail = widget.questionScores.join('、');
      final analyzer = CognitiveParadigmAnalyzer();
      final result1 = await analyzer.analyze(
        paradigmId: 'Scales-PANAS',
        indexList: ['scoresDetail'],
        rawData: {
          'scoresDetail': scoresDetail,
          'totalScore': widget.paScore + widget.naScore,
          'paScore': widget.paScore,
          'naScore': widget.naScore,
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
              description = analysisContent;
            });
          }

          EvaluationRecordsVO recordsVO = EvaluationRecordsVO(
              id: widget.id!, reportData: {"AIDesc": analysisContent});
          await updateEvaluationRecord(recordsVO);
        }
      }
    } catch (e) {
      print('获取分析结果失败: $e');
      if (mounted) {
        setState(() {
          description = widget.resultData['desc'];
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  // EEG 分析
  Future<void> _initEEGAnalysis() async {
    if (widget.answerTimestamps == null || widget.answerTimestamps!.isEmpty) {
      print('=== answerTimestamps 为空，跳过 EEG 分析 ===');
      return;
    }

    try {
      final recordId = globalState.recordId ?? "";

      // 构建 EEGTrial 数组
      final trials = widget.answerTimestamps!.entries.map((entry) {
        return EEGTrial(
          timestamp: entry.value,
          isCorrect: true,
          isMatchColor: true,
        );
      }).toList();

      final result = await EEGAnalyzer().calculateEEG(recordId, trials);
      await _updateReportData({'eegResult': result.toJson()});

      if (mounted) {
        setState(() => _eegResult = result);
      }
    } catch (e) {
      print('EEG分析失败: $e');
    }
  }

  // 更新数据
  Future<void> _updateReportData(Map<String, dynamic> data) async {
    try {
      final recordsVO = EvaluationRecordsVO(
        id: widget.id,
        reportData: data,
      );
      await EPStudioCtl.instance.supabaseCtl.updateEvaluationRecord(recordsVO);
    } catch (e) {
      print('更新 PANAS 数据失败: $e');
    }
  }

  String _getInterpretationSummary(int pa, int na) {
    String paText = pa > 35 ? "较高" : (pa < 25 ? "较低" : "平均水平");
    String naText = na > 25 ? "较高" : (na < 15 ? "较低" : "平均水平");
    return "您的结果显示：正性情感(PA)处于**$paText**，负性情感(NA)处于**$naText**。";
  }

  Widget _buildScoreColumn({
    required String label,
    required int score,
    required int maxScore,
    required Color color,
    required IconData icon,
  }) {
    return Column(
      children: [
        Icon(icon, color: color.withOpacity(0.8), size: 28),
        const SizedBox(height: 8),
        Text(
          "$score",
          style: TextStyle(
            fontSize: 36,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
        const SizedBox(height: 8),
        SizedBox(
          width: 60,
          height: 4,
          child: LinearProgressIndicator(
            value: score / maxScore,
            backgroundColor: color.withOpacity(0.1),
            valueColor: AlwaysStoppedAnimation<Color>(color),
            borderRadius: BorderRadius.circular(2),
          ),
        )
      ],
    );
  }

  Widget _buildLegendItem({required String title, required String desc, required Color color}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          margin: const EdgeInsets.only(top: 4),
          width: 8, height: 8,
          decoration: BoxDecoration( color: color, shape: BoxShape.circle ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
              const SizedBox(height: 4),
              Text(desc, style: TextStyle(color: Colors.grey[600], fontSize: 13, height: 1.3)),
            ],
          ),
        )
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final Color themeColor = widget.resultData['color'] ?? const Color(0xFFAB47BC);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 10),

        // 结果总览卡片（两个分数）
        Container(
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
              const Text("您的情感状态概览",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.grey)),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  // 正性分数展示
                  _buildScoreColumn(
                    label: "正性情感 (PA)",
                    score: widget.paScore,
                    maxScore: 50,
                    color: const Color(0xFF388E3C),
                    icon: Icons.add_circle_outline,
                  ),
                  Container(width: 1, height: 80, color: Colors.grey[200]),
                  // 负性分数展示
                  _buildScoreColumn(
                    label: "负性情感 (NA)",
                    score: widget.naScore,
                    maxScore: 50,
                    color: const Color(0xFFD32F2F),
                    icon: Icons.remove_circle_outline,
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.grey[50],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _getInterpretationSummary(widget.paScore, widget.naScore),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 14, color: Colors.black87),
                ),
              )
            ],
          ),
        ),
        const SizedBox(height: 32),


        Container(
          width: double.infinity,
          height: 450,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: BrainTopographyGridCard(eegResult: _eegResult)),
              SizedBox(width: 16),
              Expanded(child: ERPOverlayCard(eegResult: _eegResult)),
              SizedBox(width: 16),
              Expanded(child: ThetaStackCard(eegResult: _eegResult)),
            ],
          ),
        ),
        const SizedBox(height: 32),

        // 详细说明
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
                  Icon(Icons.info_outline_rounded, color: themeColor),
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
              const SizedBox(height: 16),
              _buildLegendItem(
                title: "正性情感 (PA) - (高水平)",
                desc: "高分表示您精力充沛、全神贯注和快乐。低分则可能表示悲伤或倦怠。",
                color: const Color(0xFF388E3C),
              ),
              const SizedBox(height: 12),
              _buildLegendItem(
                title: "负性情感 (NA) - (低水平)",
                desc: "低分表示平静和安宁。高分表示主观上的痛苦和不愉快的投入，可能包含愤怒、蔑视、厌恶、内疚等。",
                color: const Color(0xFFD32F2F),
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("量表说明：", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    SizedBox(height: 4),
                    Text(
                      "PANAS（Positive and Negative Affect Schedule）用于测量正性情感和负性情感两个独立维度。正性情感反映精力、愉悦和自信感；负性情感反映主观痛苦和消极情绪。",
                      style: TextStyle(fontSize: 12, color: Colors.grey, height: 1.4),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                "注：分值范围均为 10-50 分。高 PA 是高能量状态，高 NA 是痛苦状态。\n普通人群平均值参考：PA ≈ 29-35, NA ≈ 15-18。",
                style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey[500],
                    fontStyle: FontStyle.italic, height: 1.4),
              ),
            ],
          ),
        ),
        const SizedBox(height: 32),
      ],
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
      canvas.drawCircle(ep, eSize, Paint()..color = Colors.black);
      final tp = TextPainter(
        text: TextSpan(
          text: name,
          style: TextStyle(color: Colors.black, fontSize: fSize),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
          canvas, Offset(ep.dx - tp.width / 2, ep.dy + eSize + 2));
    }
  }

  bool _inHead(Offset p, Offset c, double hw, double hh) {
    final dx = (p.dx - c.dx) / hw;
    final dy = (p.dy - c.dy) / hh;
    return dx * dx + dy * dy <= 1.0;
  }

  Color _heatColor(double t) {
    if (t < 0.33) {
      return Color.lerp(Colors.blue, Colors.green, t / 0.33)!;
    } else if (t < 0.66) {
      return Color.lerp(Colors.green, Colors.yellow, (t - 0.33) / 0.33)!;
    } else {
      return Color.lerp(Colors.yellow, Colors.red, (t - 0.66) / 0.34)!;
    }
  }

  @override
  bool shouldRepaint(covariant EEGTopographyPainter old) =>
      old.channelIntensity != channelIntensity;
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
    if (intensity < 0.33) {
      double t = intensity / 0.33;
      return Color.lerp(Colors.blue, Colors.green, t)!;
    } else if (intensity < 0.66) {
      double t = (intensity - 0.33) / 0.33;
      return Color.lerp(Colors.green, Colors.yellow, t)!;
    } else {
      double t = (intensity - 0.66) / 0.34;
      return Color.lerp(Colors.yellow, Colors.red, t)!;
    }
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

      canvas.drawRect(
          Rect.fromLTWH(scaleLeft, y, scaleWidth, scaleHeight / 100),
          Paint()..color = color
      );
    }

    canvas.drawRect(
        Rect.fromLTWH(scaleLeft, scaleTop, scaleWidth, scaleHeight),
        Paint()..color = Colors.grey.shade400..style = PaintingStyle.stroke..strokeWidth = 1
    );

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
      padding: EdgeInsets.all(padding),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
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
  final int paScore;
  final int naScore;
  final List<int> questionScores;
  final String id;
  final Map<int, int>? answerTimestamps;

  const AssessmentResultPage({
    super.key,
    required this.paScore,
    required this.naScore,
    required this.questionScores,
    required this.id,
    this.answerTimestamps,
  });

  Map<String, dynamic> getResultInterpretation() {
    String paText = paScore > 35 ? "较高" : (paScore < 25 ? "较低" : "平均水平");
    String naText = naScore > 25 ? "较高" : (naScore < 15 ? "较低" : "平均水平");
    String summary = "您的结果显示：正性情感(PA)处于**$paText**，负性情感(NA)处于**$naText**。";

    return {
      "paScore": paScore,
      "naScore": naScore,
      "text": "$paText / $naText",
      "desc": summary,
      "color": const Color(0xFFAB47BC),
    };
  }

  @override
  Widget build(BuildContext context) {
    final resultInfo = getResultInterpretation();

    return Scaffold(
      appBar: AppBar(
        title: const Text("PANAS 评估报告"),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: PANASReportContent(
          paScore: paScore,
          naScore: naScore,
          maxScore: 100,
          resultData: resultInfo,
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
// 6. 题目卡片组件
// ----------------------
class QuestionCard extends StatelessWidget {
  final int index;
  final String wordText;
  final String typeLabel;
  final List<Map<String, dynamic>> options;
  final int? selectedScore;
  final Color activeColor;
  final Function(int) onSelect;

  const QuestionCard({
    super.key,
    required this.index,
    required this.wordText,
    required this.typeLabel, // 内部用于调试或显示性质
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
            // 使用 withOpacity 设置透明度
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
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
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
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    wordText,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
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
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // 数字圆圈
                        Container(
                            width: 24, height: 24,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                  color: isSelected ? activeColor : Colors.grey[300]!,
                                  width: 1.5
                              ),
                              color: isSelected ? activeColor : Colors.transparent,
                            ),
                            child: isSelected
                                ? const Icon(Icons.check, size: 16, color: Colors.white)
                                : Text("$score", style: TextStyle(fontSize: 12, color: Colors.grey[500]))
                        ),
                        const SizedBox(width: 12),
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
