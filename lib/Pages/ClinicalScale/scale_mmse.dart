import 'package:epstudio_ctl_flutter/controller/guinea_pig_controller.dart';
import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:epstudio_base_flutter/epstudio_base_flutter.dart' as base;
import 'package:flutter/material.dart';
import 'dart:ui' as ui;

import '../../Common/Algorithms/paradigm_analyzer.dart';
import '../../Model/report_model.dart';

void main() {
  runApp(const MMSEApp());
}

// ----------------------
// 1. 应用入口
// ----------------------
class MMSEApp extends StatelessWidget {
  const MMSEApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'MMSE 认知功能检查',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF4F6F8),
        primaryColor: Colors.teal,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.teal,
          primary: Colors.teal,
          background: const Color(0xFFF4F6F8),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          elevation: 0.5,
          scrolledUnderElevation: 0,
        ),
      ),
      home: const MMSEAssessmentPage(),
    );
  }
}

// ==========================================
// 2. 数据模型定义
// ==========================================
enum QuestionType { binary, countSelection, memoryGroup }
enum VisualAidType { none, images, text, canvasWriting, canvasDrawing }

// 增加 domain 字段，用于报告页面的维度分析
enum CognitiveDomain { orientation, registration, attention, recall, language }

class MMSEItem {
  final String category;
  final String prompt;
  final String? subDetail;
  final int maxScore;
  final QuestionType type;
  final VisualAidType visualAidType;
  final String? visualAidContent;
  final List<List<String>>? wordGroups;

  // 用于报告分组
  final CognitiveDomain domain;

  const MMSEItem({
    required this.category,
    required this.prompt,
    required this.maxScore,
    required this.type,
    required this.domain,
    this.subDetail,
    this.visualAidType = VisualAidType.none,
    this.visualAidContent,
    this.wordGroups,
  });
}

// ==========================================
// 3. 题目数据源
// ==========================================
const List<MMSEItem> mmseQuestions = [
  // --- 定向力 (10分) ---
  MMSEItem(category: "时间定向", prompt: "今年的年份", maxScore: 1, type: QuestionType.binary, domain: CognitiveDomain.orientation),
  MMSEItem(category: "时间定向", prompt: "现在的季节", maxScore: 1, type: QuestionType.binary, domain: CognitiveDomain.orientation),
  MMSEItem(category: "时间定向", prompt: "现在的月份", maxScore: 1, type: QuestionType.binary, domain: CognitiveDomain.orientation),
  MMSEItem(category: "时间定向", prompt: "今天是几号", maxScore: 1, type: QuestionType.binary, domain: CognitiveDomain.orientation),
  MMSEItem(category: "时间定向", prompt: "今天是星期几", maxScore: 1, type: QuestionType.binary, domain: CognitiveDomain.orientation),
  MMSEItem(category: "地点定向", prompt: "我们所在的国家叫什么", maxScore: 1, type: QuestionType.binary, domain: CognitiveDomain.orientation),
  MMSEItem(category: "地点定向", prompt: "我们所在的省叫什么", maxScore: 1, type: QuestionType.binary, domain: CognitiveDomain.orientation),
  MMSEItem(category: "地点定向", prompt: "我们所在的城市叫什么", maxScore: 1, type: QuestionType.binary, domain: CognitiveDomain.orientation),
  MMSEItem(category: "地点定向", prompt: "我们所在的医院叫什么", maxScore: 1, type: QuestionType.binary, domain: CognitiveDomain.orientation),
  MMSEItem(category: "地点定向", prompt: "我们现在在几楼", maxScore: 1, type: QuestionType.binary, domain: CognitiveDomain.orientation),

  // --- 即时记忆 (3分) ---
  MMSEItem(
    category: "即时记忆",
    prompt: "请选择一组词语告知受测者，记录第一遍做对数。",
    maxScore: 3,
    type: QuestionType.memoryGroup,
    domain: CognitiveDomain.registration,
    wordGroups: [["皮球", "国旗", "树木"], ["苹果", "报纸", "火车"], ["诚实", "和平", "甚至"]],
  ),

  // --- 注意力 (5分) ---
  MMSEItem(
    category: "注意力与计算",
    prompt: "100连续减7 (93, 86, 79, 72, 65)",
    maxScore: 5,
    type: QuestionType.countSelection,
    domain: CognitiveDomain.attention,
  ),

  // --- 延迟回忆 (3分) ---
  MMSEItem(
    category: "延迟回忆",
    prompt: "请回忆刚才记住的那3个词语。",
    maxScore: 3,
    type: QuestionType.countSelection,
    domain: CognitiveDomain.recall,
  ),

  // --- 语言与视空间 (9分) ---
  MMSEItem(
    category: "语言 - 命名",
    prompt: "展示“手表”和“铅笔”让其辨认。",
    maxScore: 2,
    type: QuestionType.countSelection,
    visualAidType: VisualAidType.images,
    domain: CognitiveDomain.language,
  ),
  MMSEItem(
    category: "语言 - 复述",
    prompt: "复述：四十四只石狮子",
    maxScore: 1,
    type: QuestionType.countSelection,
    visualAidType: VisualAidType.text,
    visualAidContent: "四十四只石狮子",
    domain: CognitiveDomain.language,
  ),
  MMSEItem(
    category: "语言 - 三步指令",
    prompt: "1.用右手拿这张纸 2.把它对折 3.放在大腿上",
    maxScore: 3,
    type: QuestionType.countSelection,
    domain: CognitiveDomain.language,
  ),
  MMSEItem(
    category: "语言 - 阅读",
    prompt: "出示卡片：闭上您的眼睛",
    maxScore: 1,
    type: QuestionType.countSelection,
    visualAidType: VisualAidType.text,
    visualAidContent: "闭上您的眼睛",
    domain: CognitiveDomain.language,
  ),

  // Q18: 书写
  MMSEItem(
    category: "语言 - 书写",
    prompt: "写一句完整的句子。",
    maxScore: 1,
    type: QuestionType.countSelection,
    visualAidType: VisualAidType.canvasWriting,
    domain: CognitiveDomain.language,
  ),

  // Q19: 绘图
  MMSEItem(
    category: "视空间",
    prompt: "临摹交叉五边形。",
    maxScore: 1,
    type: QuestionType.countSelection,
    visualAidType: VisualAidType.canvasDrawing,
    domain: CognitiveDomain.language, // MMSE通常归类在语言/视空间操作中
  ),
];

// ==========================================
// 4. 主测评页面
// ==========================================
class MMSEAssessmentPage extends StatefulWidget {
  final bool isInComboMode;
  final bool canBack;
  final void Function(Map<String, dynamic>)? onCompleted;
  const MMSEAssessmentPage({
    super.key,
    this.isInComboMode = false,
    this.canBack = true,
    this.onCompleted,
  });

  @override
  State<MMSEAssessmentPage> createState() => _MMSEAssessmentPageState();
}

class _MMSEAssessmentPageState extends State<MMSEAssessmentPage> {
  final Map<int, int> _scores = {};
  int _selectedWordGroupIndex = 0;
  final ScrollController _scrollController = ScrollController();

  int get totalScore {
    int sum = 0;
    _scores.forEach((key, value) => sum += value);
    return sum;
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

  void _submitAssessment() {
    final resultInfo = getResultInterpretation(totalScore);

    final List<int> questionScores = [];
    for (int i = 0; i < mmseQuestions.length; i++) {
      questionScores.add(_scores[i] ?? 0);
    }

    var nowTime = base.DateUtils.dateToStr();
    String id = StringUtil.uuid();
    String name = "MMSE 认知功能检查";
    Map map = {"sub": "认知评估"};
    ReportModel reportModel = ReportModel(
        id: id,
        name: name,
        totalScore: totalScore,
        maxScore: 30,
        type: map["sub"],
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
        evaluationName: name,
        evaluationType: "SCALE",
        subjects: {guineaPig?.id ?? "" : {}},
        reportData: reportModel.toJson(),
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
                        Navigator.of(context).pop();
                        if (widget.onCompleted != null) {
                          widget.onCompleted!({
                            'id': id,
                            'totalScore': totalScore,
                            'questionScores': questionScores,
                            'interpretation': reportModel.desc,
                            'level': reportModel.severityLevel,
                            'color': reportModel.color,
                            'maxScore': 10,
                            // 'optionMaxScore': optionMaxScore,
                            'scaleName': name,
                            'completedAt': DateTime.now().toIso8601String(),
                            // 'answerTimestamps': _answerTimestamps,
                          });
                        } else {
                          Navigator.of(context).pop(true);
                        }
                      },
                      style: FilledButton.styleFrom(backgroundColor: Colors.teal, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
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
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => MMSEReportPage(
            totalScore: totalScore,
            scores: _scores,
            id: id,
          ),
        ),
      );
    }
  }

  Map<String, dynamic> getResultInterpretation(int score) {
    if (score >= 27) {
      return {'text': '认知功能正常', 'color': const Color(0xFF22c55e), 'desc': '受测者认知功能处于最佳状态。'};
    } else if (score >= 24) {
      return {'text': '正常范围/可疑', 'color': const Color(0xFF84cc16), 'desc': '分数在正常范围，但处于边缘，建议关注。'};
    } else if (score >= 21) {
      return {'text': '轻度认知障碍', 'color': const Color(0xFFf97316), 'desc': '存在轻度认知功能受损，建议定期随访。'};
    } else if (score >= 10) {
      return {'text': '中度认知障碍', 'color': const Color(0xFFea580c), 'desc': '存在明显认知功能受损，需要医疗干预。'};
    } else {
      return {'text': '重度认知障碍', 'color': const Color(0xFFdc2626), 'desc': '重度受损，需要专人护理。'};
    }
  }

  @override
  Widget build(BuildContext context) {
    // 直接使用Colors.teal，确保颜色正确
    final primaryColor = Colors.teal;
    print('MMSE Theme Color: $primaryColor');
    print('MMSE Primary Color Value: ${primaryColor.value}');
    print('Expected Teal Value: ${Colors.teal.value}');

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: widget.canBack,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(Icons.psychology, color: primaryColor),
            ),
            const SizedBox(width: 12),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'MMSE 认知功能检查',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                Text(
                  'Mini-Mental State Examination',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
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
              "请根据患者的实际表现进行评分，确保评估环境安静舒适。",
              style: TextStyle(color: Colors.grey, height: 1.5),
            ),
          ),
          Expanded(
            child: ListView.separated(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: mmseQuestions.length,
              separatorBuilder: (ctx, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final item = mmseQuestions[index];

                if (item.type == QuestionType.binary) {
                  return MMSECompactCard(
                    index: index, item: item, currentScore: _scores[index], activeColor: primaryColor,
                    onScoreSelect: (s) => setState(() => _scores[index] = s),
                  );
                }
                return MMSERichCard(
                  index: index, item: item, currentScore: _scores[index], activeColor: primaryColor,
                  selectedGroupIndex: _selectedWordGroupIndex,
                  onGroupChanged: (val) => setState(() => _selectedWordGroupIndex = val),
                  onScoreSelect: (s) => setState(() => _scores[index] = s),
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
                  "进度: ${_scores.length}/${mmseQuestions.length}",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: _scores.length == mmseQuestions.length ? primaryColor : Colors.grey,
                  ),
                ),
                const SizedBox(height: 4),
                SizedBox(
                  width: 100,
                  height: 4,
                  child: LinearProgressIndicator(
                    value: _scores.length / mmseQuestions.length,
                    backgroundColor: Colors.grey[200],
                    valueColor: AlwaysStoppedAnimation<Color>(primaryColor),
                    borderRadius: BorderRadius.circular(2),
                  ),
                )
              ],
            ),
            const Spacer(),
            ElevatedButton(
              onPressed: _submitAssessment,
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

// ==========================================
// 5. 报告内容组件（可嵌入其他页面）
// ==========================================
class MMSEReportContent extends StatefulWidget {
  final int totalScore;
  final int maxScore;
  final Map<String, dynamic> resultData;
  final List<int> questionScores;
  final List<String> domainLabels;
  final String? id;

  const MMSEReportContent({
    super.key,
    required this.totalScore,
    required this.maxScore,
    required this.resultData,
    required this.questionScores,
    required this.domainLabels,
    this.id,
  });

  @override
  State<MMSEReportContent> createState() => _MMSEReportContentState();
}

class _MMSEReportContentState extends State<MMSEReportContent> {
  String description = "";
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchAnalysisResult();
  }

  updateEvaluationRecord(EvaluationRecordsVO recordsVO) async {
    var result = await EPStudioCtl.instance.supabaseCtl.updateEvaluationRecord(recordsVO);
    print("result 更新量表数据: ${result}");
  }

  Future<void> _fetchAnalysisResult() async {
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
        paradigmId: 'Scales-MMSE',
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

  Map<CognitiveDomain, List<int>> _getDomainScores() {
    Map<CognitiveDomain, List<int>> result = {
      CognitiveDomain.orientation: [0, 0],
      CognitiveDomain.registration: [0, 0],
      CognitiveDomain.attention: [0, 0],
      CognitiveDomain.recall: [0, 0],
      CognitiveDomain.language: [0, 0],
    };

    for (int i = 0; i < mmseQuestions.length; i++) {
      final item = mmseQuestions[i];
      final itemScore = widget.questionScores[i] ?? 0;

      result[item.domain]![0] += itemScore;
      result[item.domain]![1] += item.maxScore;
    }
    return result;
  }

  String _getDomainName(CognitiveDomain d) {
    switch (d) {
      case CognitiveDomain.orientation: return "定向力";
      case CognitiveDomain.registration: return "记忆力 (即时)";
      case CognitiveDomain.attention: return "注意力与计算";
      case CognitiveDomain.recall: return "回忆力 (延迟)";
      case CognitiveDomain.language: return "语言与视空间";
    }
  }

  @override
  Widget build(BuildContext context) {
    final Color themeColor = widget.resultData['color'] ?? Colors.teal;
    final domainScores = _getDomainScores();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // 头部总分卡片
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: const BorderRadius.only(
              bottomLeft: Radius.circular(30),
              bottomRight: Radius.circular(30),
            ),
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
              const Text(
                "MMSE 总分",
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
              const SizedBox(height: 16),
              Text(
                "${widget.totalScore} / ${widget.maxScore}",
                style: TextStyle(
                  fontSize: 48,
                  fontWeight: FontWeight.bold,
                  color: themeColor,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: themeColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  widget.resultData['level'],
                  style: TextStyle(
                    color: themeColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),

        // 详细得分列表
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "认知维度分析",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              ...domainScores.entries.map((entry) {
                final domainName = _getDomainName(entry.key);
                final score = entry.value[0];
                final max = entry.value[1];
                final pct = max == 0 ? 0.0 : score / max;

                return Card(
                  elevation: 0,
                  margin: const EdgeInsets.only(bottom: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: Colors.grey.withOpacity(0.2)),
                  ),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Colors.teal.withOpacity(0.1),
                      child: Icon(
                        Icons.analytics,
                        color: Colors.teal,
                        size: 20,
                      ),
                    ),
                    title: Text(
                      domainName,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          "$score / $max",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey[800],
                          ),
                        ),
                        const SizedBox(height: 4),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: Container(
                            width: 60,
                            height: 4,
                            child: LinearProgressIndicator(
                              value: pct,
                              backgroundColor: Colors.grey[200],
                              color: pct < 0.6 ? Colors.orange : Colors.teal,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ],
          ),
        ),

        const SizedBox(height: 32),

        // 结果解读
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
                      "MMSE（Mini-Mental State Examination）是一种常用的认知功能筛查工具，涵盖定向力、记忆力、注意力、语言能力和视空间能力等多个认知领域，总分30分，得分越高表示认知功能越好。",
                      style: TextStyle(fontSize: 12, color: Colors.grey, height: 1.4),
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

// ==========================================
// 6. 评估报告结果页
// ==========================================
class MMSEReportPage extends StatelessWidget {
  final int totalScore;
  final Map<int, int> scores;
  final String? id;

  const MMSEReportPage({super.key, required this.totalScore, required this.scores, this.id});

  Map<String, dynamic> _getStatus(int score) {
    if (score >= 27) return {'text': '认知功能正常', 'color': const Color(0xFF22c55e), 'desc': '受测者认知功能处于最佳状态。'};
    if (score >= 24) return {'text': '正常范围/可疑', 'color': const Color(0xFF84cc16), 'desc': '分数在正常范围，但处于边缘，建议关注。'};
    if (score >= 21) return {'text': '轻度认知障碍', 'color': const Color(0xFFf97316), 'desc': '存在轻度认知功能受损，建议定期随访。'};
    if (score >= 10) return {'text': '中度认知障碍', 'color': const Color(0xFFea580c), 'desc': '存在明显认知功能受损，需要医疗干预。'};
    return {'text': '重度认知障碍', 'color': const Color(0xFFdc2626), 'desc': '重度受损，需要专人护理。'};
  }

  List<int> _getQuestionScores() {
    List<int> questionScores = [];
    for (int i = 0; i < mmseQuestions.length; i++) {
      questionScores.add(scores[i] ?? 0);
    }
    return questionScores;
  }

  @override
  Widget build(BuildContext context) {
    final resultInfo = _getStatus(totalScore);
    final questionScores = _getQuestionScores();

    return Scaffold(
      appBar: AppBar(title: const Text("评估结果报告")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: MMSEReportContent(
          totalScore: totalScore,
          maxScore: 30,
          resultData: resultInfo,
          questionScores: questionScores,
          domainLabels: ["定向力", "记忆力 (即时)", "注意力与计算", "回忆力 (延迟)", "语言与视空间"],
          id: id,
        ),
      ),
    );
  }
}

// ==========================================
// 7. 题目卡片组件
// ==========================================
class MMSECompactCard extends StatelessWidget {
  final int index;
  final MMSEItem item;
  final int? currentScore;
  final Color activeColor;
  final Function(int) onScoreSelect;

  const MMSECompactCard({super.key, required this.index, required this.item, required this.currentScore, required this.activeColor, required this.onScoreSelect});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Text("${index + 1}.", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
          const SizedBox(width: 12),
          Expanded(child: Text(item.prompt, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500))),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildBtn(0, Icons.close, Colors.redAccent),
              const SizedBox(width: 12),
              _buildBtn(1, Icons.check, activeColor),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildBtn(int val, IconData icon, Color color) {
    final isSelected = currentScore == val;
    return GestureDetector(
      onTap: () => onScoreSelect(val),
      child: Container(
        width: 44, height: 44,
        decoration: BoxDecoration(
          color: isSelected ? color : Colors.grey[100],
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: isSelected ? color : Colors.grey[200]!),
        ),
        child: Icon(icon, color: isSelected ? Colors.white : Colors.grey[400]),
      ),
    );
  }
}

class MMSERichCard extends StatelessWidget {
  final int index;
  final MMSEItem item;
  final int? currentScore;
  final Color activeColor;
  final Function(int) onScoreSelect;
  final int selectedGroupIndex;
  final Function(int)? onGroupChanged;

  const MMSERichCard({super.key, required this.index, required this.item, required this.currentScore, required this.activeColor, required this.onScoreSelect, required this.selectedGroupIndex, this.onGroupChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2))]),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text("${index + 1}. ${item.category}", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey[700])),
              const Spacer(),
              Text("满分: ${item.maxScore}", style: TextStyle(fontSize: 12, color: Colors.grey[500])),
            ],
          ),
          const SizedBox(height: 8),
          Text(item.prompt, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),

          if (item.subDetail != null)
            Container(margin: const EdgeInsets.only(top: 8), padding: const EdgeInsets.all(12), width: double.infinity, decoration: BoxDecoration(color: Colors.grey[50], borderRadius: BorderRadius.circular(8)), child: Text(item.subDetail!)),

          if (item.type == QuestionType.memoryGroup)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Wrap(spacing: 8, children: List.generate(item.wordGroups!.length, (i) => ChoiceChip(label: Text(item.wordGroups![i].join(" ")), selected: selectedGroupIndex == i, onSelected: (v) => onGroupChanged?.call(i), selectedColor: activeColor.withOpacity(0.15), labelStyle: TextStyle(color: selectedGroupIndex == i ? activeColor : Colors.black)))),
            ),

          if (item.visualAidType != VisualAidType.none)
            Container(
              margin: const EdgeInsets.symmetric(vertical: 16),
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (c) => InteractiveTaskPage(item: item))),
                icon: Icon(_getIconForAid(item.visualAidType), size: 18),
                label: Text(item.visualAidType == VisualAidType.canvasDrawing ? "打开绘图板 (PAD给患者)" : item.visualAidType == VisualAidType.canvasWriting ? "打开书写板 (PAD给患者)" : "展示题目卡片 (PAD给患者)"),
                style: OutlinedButton.styleFrom(foregroundColor: activeColor, side: BorderSide(color: activeColor), padding: const EdgeInsets.symmetric(vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
              ),
            ),

          const Divider(height: 24),
          Text("得分:", style: TextStyle(fontSize: 12, color: Colors.grey[600])),
          const SizedBox(height: 8),
          Wrap(spacing: 12, runSpacing: 8, children: List.generate(item.maxScore + 1, (val) => GestureDetector(onTap: () => onScoreSelect(val), child: Container(width: 44, height: 44, decoration: BoxDecoration(color: currentScore == val ? activeColor : Colors.white, shape: BoxShape.circle, border: Border.all(color: currentScore == val ? activeColor : Colors.grey[300]!, width: 2)), alignment: Alignment.center, child: Text("$val", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: currentScore == val ? Colors.white : Colors.grey[600]))))))
        ],
      ),
    );
  }

  IconData _getIconForAid(VisualAidType type) => type == VisualAidType.canvasDrawing || type == VisualAidType.canvasWriting ? Icons.draw : Icons.visibility;
}

// ==========================================
// 8. 交互任务页面 (白板、绘图等)
// ==========================================
class InteractiveTaskPage extends StatelessWidget {
  final MMSEItem item;
  const InteractiveTaskPage({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    Widget content;
    switch (item.visualAidType) {
      case VisualAidType.images:
        content = Center(child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: const [
          _MockImg(icon: Icons.watch, txt: "手表"), _MockImg(icon: Icons.edit, txt: "铅笔")
        ])); break;
      case VisualAidType.text:
        content = Center(child: Text(item.visualAidContent ?? "", textAlign: TextAlign.center, style: const TextStyle(fontSize: 56, fontWeight: FontWeight.w900))); break;
      case VisualAidType.canvasWriting:
        content = const HandwritingCanvas(isSplitScreen: false); break;
      case VisualAidType.canvasDrawing:
        content = Row(children: [
          Expanded(flex: 4, child: Container(color: Colors.grey[50], child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [const Text("请临摹此图", style: TextStyle(color: Colors.grey, fontSize: 18)), const SizedBox(height: 20), SizedBox(width: 250, height: 200, child: CustomPaint(painter: IntersectingPentagonsPainter()))]))),
          VerticalDivider(width: 1, color: Colors.grey[300]),
          const Expanded(flex: 6, child: HandwritingCanvas(isSplitScreen: true))
        ]); break;
      default: content = const SizedBox();
    }

    const primaryColor = Colors.teal;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
          title: const Text("请患者进行操作"),
          backgroundColor: primaryColor.withOpacity(0.1),
          titleTextStyle: TextStyle(color: primaryColor, fontSize: 16, fontWeight: FontWeight.bold),
          automaticallyImplyLeading: false,
          actions: [
            Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: ElevatedButton.icon(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.check, size: 16),
                    label: const Text("完成/返回"),
                    style: ElevatedButton.styleFrom(
                        backgroundColor: primaryColor,
                        foregroundColor: Colors.white
                    )
                )
            )
          ]
      ),
      body: content,
    );
  }
}

class _MockImg extends StatelessWidget {
  final IconData icon; final String txt;
  const _MockImg({required this.icon, required this.txt});
  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, children: [Icon(icon, size: 140, color: Colors.black87), const SizedBox(height: 10), Text("($txt)", style: const TextStyle(color: Colors.grey))]);
}

// ==========================================
// 9. 核心绘制工具
// ==========================================
class HandwritingCanvas extends StatefulWidget {
  final bool isSplitScreen;
  const HandwritingCanvas({super.key, required this.isSplitScreen});
  @override
  State<HandwritingCanvas> createState() => _HandwritingCanvasState();
}

class _HandwritingCanvasState extends State<HandwritingCanvas> {
  final List<List<Offset>> _strokes = [];
  List<Offset> _currentStroke = [];

  @override
  Widget build(BuildContext context) {
    const primaryColor = Colors.teal;
    return Stack(children: [
      GestureDetector(
        onPanStart: (d) => setState(() { _currentStroke = [d.localPosition]; _strokes.add(_currentStroke); }),
        onPanUpdate: (d) => setState(() => _currentStroke.add(d.localPosition)),
        child: Container(color: Colors.transparent, width: double.infinity, height: double.infinity, child: CustomPaint(painter: _StrokePainter(_strokes))),
      ),
      if (_strokes.isEmpty) Center(child: Text(widget.isSplitScreen ? "在此处绘图" : "请在此处书写...", style: TextStyle(color: Colors.grey[300], fontSize: 32, fontWeight: FontWeight.bold))),
      Positioned(bottom: 20, right: 20, child: FloatingActionButton.extended(onPressed: () => setState(() => _strokes.clear()), icon: const Icon(Icons.refresh), label: const Text("重写"), backgroundColor: primaryColor.withOpacity(0.1), foregroundColor: primaryColor))
    ]);
  }
}

class _StrokePainter extends CustomPainter {
  final List<List<Offset>> strokes;
  _StrokePainter(this.strokes);
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.black..strokeCap = StrokeCap.round..strokeWidth = 3.0..style = PaintingStyle.stroke;
    for (var s in strokes) {
      if (s.length > 1) { final path = Path()..moveTo(s[0].dx, s[0].dy); for (int i = 1; i < s.length; i++) path.lineTo(s[i].dx, s[i].dy); canvas.drawPath(path, paint); }
      else if (s.isNotEmpty) canvas.drawPoints(ui.PointMode.points, s, paint);
    }
  }
  @override
  bool shouldRepaint(covariant CustomPainter old) => true;
}

class IntersectingPentagonsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.black..style = PaintingStyle.stroke..strokeWidth = 2.0;
    canvas.translate(size.width / 2, size.height / 2); canvas.scale(1.2);
    final p1 = Path()..moveTo(-40, -50)..lineTo(-90, -10)..lineTo(-60, 60)..lineTo(10, 60)..lineTo(40, -10)..close();
    canvas.drawPath(p1, paint);
    final p2 = Path()..moveTo(50+0, -50)..lineTo(50+50, -10)..lineTo(50+20, 60)..lineTo(50-50, 60)..lineTo(50-20, -10)..close();
    canvas.drawPath(p2, paint);
  }
  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}
