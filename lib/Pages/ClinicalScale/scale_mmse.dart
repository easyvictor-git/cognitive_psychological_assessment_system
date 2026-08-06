import 'package:cognitive_psychological_assessment_system/Enums/Scale/scale.dart';
import 'package:epstudio_ctl_flutter/controller/guinea_pig_controller.dart';
import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:epstudio_base_flutter/epstudio_base_flutter.dart' as base;
import 'package:flutter/material.dart';
import 'dart:ui' as ui;

import '../../Common/Algorithms/paradigm_analyzer.dart';
import '../../Model/report_model.dart';
import '../../main.dart';
import 'Components/ScaleReportContent/scale_report_content.dart';

const int optionMaxScore = 5;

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
enum QuestionType { binary, countSelection }
enum VisualAidType { none, images, text, canvasWriting, canvasDrawing }
enum CognitiveDomain { orientation, registration, attention, recall, language }
enum EducationLevel {
  illiterate('文盲'),
  primary('小学'),
  secondary('初中及以上');

  final String label;

  const EducationLevel(this.label);

  String getLabel() => label;

  static EducationLevel fromLabel(String label) {
    return EducationLevel.values.firstWhere(
          (e) => e.label == label,
      orElse: () => throw ArgumentError('未知的教育水平: $label'),
    );
  }
}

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

// Q12 专用数据结构
class Q12Answer {
  final String method; // 'subtract' 或 'recite'
  final List<int?> answers; // 5次答案，null表示未作答
  final int score;

  Q12Answer({
    required this.method,
    required this.answers,
    required this.score,
  });
}

// ==========================================
// 3. 题目数据源
// ==========================================
const List<MMSEItem> mmseQuestions = [
  // --- 时间定向 (5分) ---
  MMSEItem(category: "时间定向", prompt: "今年的年份", maxScore: 1, type: QuestionType.binary, domain: CognitiveDomain.orientation),
  MMSEItem(category: "时间定向", prompt: "现在的季节", maxScore: 1, type: QuestionType.binary, domain: CognitiveDomain.orientation),
  MMSEItem(category: "时间定向", prompt: "现在的月份", maxScore: 1, type: QuestionType.binary, domain: CognitiveDomain.orientation),
  MMSEItem(category: "时间定向", prompt: "今天是几号", maxScore: 1, type: QuestionType.binary, domain: CognitiveDomain.orientation),
  MMSEItem(category: "时间定向", prompt: "今天是星期几", maxScore: 1, type: QuestionType.binary, domain: CognitiveDomain.orientation),

  // --- 地点定向 (5分) ---
  MMSEItem(category: "地点定向", prompt: "我们所在的国家叫什么", maxScore: 1, type: QuestionType.binary, domain: CognitiveDomain.orientation),
  MMSEItem(category: "地点定向", prompt: "我们所在的省叫什么", maxScore: 1, type: QuestionType.binary, domain: CognitiveDomain.orientation),
  MMSEItem(category: "地点定向", prompt: "我们所在的城市叫什么", maxScore: 1, type: QuestionType.binary, domain: CognitiveDomain.orientation),
  MMSEItem(category: "地点定向", prompt: "我们所在的医院叫什么", maxScore: 1, type: QuestionType.binary, domain: CognitiveDomain.orientation),
  MMSEItem(category: "地点定向", prompt: "我们现在在几楼", maxScore: 1, type: QuestionType.binary, domain: CognitiveDomain.orientation),

  // --- Q11 即时记忆 (3分) ---
  MMSEItem(
    category: "即时记忆",
    prompt: "请选择一组词语告知受测者，记录第一遍做对数",
    subDetail: "可重复教学最多6遍，但按第一遍计分",
    maxScore: 3,
    type: QuestionType.countSelection,
    domain: CognitiveDomain.registration,
    wordGroups: [["皮球", "国旗", "树木"], ["苹果", "报纸", "火车"], ["诚实", "和平", "甚至"]],
  ),

  // --- Q12 注意与计算 (5分) ---
  MMSEItem(
    category: "注意力与计算",
    prompt: "请患者从 100 连续减 7，共减 5 次；若患者不能计算，可切换为倒背\"瑞雪兆丰年\"",
    maxScore: 5,
    type: QuestionType.countSelection,
    domain: CognitiveDomain.attention,
  ),

  // --- Q13 延迟回忆 (3分) ---
  MMSEItem(
    category: "延迟回忆",
    prompt: "请回忆刚才记住的那3个词语（期间不得提示）",
    maxScore: 3,
    type: QuestionType.countSelection,
    domain: CognitiveDomain.recall,
  ),

  // --- Q14 命名 (2分) ---
  MMSEItem(
    category: "语言 - 命名",
    prompt: "展示“手表”和“铅笔”让其辨认。",
    maxScore: 2,
    type: QuestionType.countSelection,
    visualAidType: VisualAidType.images,
    domain: CognitiveDomain.language,
  ),

  // --- Q15 复述 (1分) ---
  MMSEItem(
    category: "语言 - 复述",
    prompt: "请复述：四十四只石狮子",
    maxScore: 1,
    type: QuestionType.countSelection,
    visualAidType: VisualAidType.text,
    visualAidContent: "四十四只石狮子",
    domain: CognitiveDomain.language,
  ),

  // --- Q16 三步指令 (3分) ---
  MMSEItem(
    category: "语言 - 三步指令",
    prompt: "请按指令操作：①用右手拿这张纸 ②把它对折 ③放在大腿上",
    maxScore: 3,
    type: QuestionType.countSelection,
    domain: CognitiveDomain.language,
  ),

  // --- Q17 阅读理解 (1分) ---
  MMSEItem(
    category: "语言 - 阅读",
    prompt: "出示卡片：闭上您的眼睛",
    maxScore: 1,
    type: QuestionType.countSelection,
    visualAidType: VisualAidType.text,
    visualAidContent: "闭上您的眼睛",
    domain: CognitiveDomain.language,
  ),

  // --- Q18 书写 (1分) ---
  MMSEItem(
    category: "语言 - 书写",
    prompt: "请写一句完整、有意义的句子（须有主语、谓语）",
    maxScore: 1,
    type: QuestionType.countSelection,
    visualAidType: VisualAidType.canvasWriting,
    domain: CognitiveDomain.language,
  ),

  // --- Q19 视空间 (1分) ---
  MMSEItem(
    category: "视空间",
    prompt: "请临摹这个图形（须为10个角、相交形成四边形）",
    maxScore: 1,
    type: QuestionType.countSelection,
    visualAidType: VisualAidType.canvasDrawing,
    domain: CognitiveDomain.language,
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
  // ===== 施测前准备状态 =====
  bool _hasStarted = false;
  EducationLevel? _educationLevel;

  // ===== 测评状态 =====
  final Map<int, int> _scores = {};
  final Map<int, int> _answerTimestamps = {};
  int _selectedWordGroupIndex = 0;

  // Q12 专用状态
  int _q12Mode = 0; // 0: 连减7, 1: 倒背
  final List<TextEditingController> _q12Controllers = List.generate(5, (_) => TextEditingController());
  final List<bool> _q12Correct = List.filled(5, false);
  final List<int> _correctAnswers = [93, 86, 79, 72, 65];

  final ScrollController _scrollController = ScrollController();

  // ===== 计算属性 =====
  int get completedItems {
    int count = 0;
    for (int i = 0; i < 19; i++) {
      if (_scores.containsKey(i)) count++;
    }
    return count;
  }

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

  // ===== Q12 自动判分 =====
  void _checkQ12Subtract() {
    int score = 0;
    for (int i = 0; i < 5; i++) {
      final text = _q12Controllers[i].text.trim();
      if (text.isNotEmpty) {
        final int? input = int.tryParse(text);
        _q12Correct[i] = input == _correctAnswers[i];
        if (_q12Correct[i]) score++;
      } else {
        _q12Correct[i] = false;
      }
    }
    setState(() {
      _scores[11] = score;
      _answerTimestamps[11] = DateTime.now().millisecondsSinceEpoch;
    });
  }

  // ===== 结果判定 =====
  int _getCutoff() {
    switch (_educationLevel) {
      case EducationLevel.illiterate:
        return 17;
      case EducationLevel.primary:
        return 20;
      case EducationLevel.secondary:
        return 24;
      default:
        return 24;
    }
  }

  Map<String, dynamic> getResultInterpretation(int score) {
    final cutoff = _getCutoff();
    final bool isImpaired = score <= cutoff;

    String severity;
    Color color;
    String desc;

    if (score >= 27) {
      severity = '认知功能正常';
      color = const Color(0xFF22c55e);
      desc = '认知功能处于正常水平。';
    } else if (score >= 21) {
      severity = '轻度认知障碍';
      color = const Color(0xFFf97316);
      desc = '存在轻度认知功能受损，建议定期随访。';
    } else if (score >= 10) {
      severity = '中度认知障碍';
      color = const Color(0xFFea580c);
      desc = '存在明显认知功能受损，需要医疗干预。';
    } else {
      severity = '重度认知障碍';
      color = const Color(0xFFdc2626);
      desc = '重度受损，需要专人护理。';
    }

    return {
      'text': isImpaired ? '提示认知功能损害 · $severity' : '未见明显认知损害',
      'color': isImpaired ? color : const Color(0xFF22c55e),
      'desc': desc,
      'isImpaired': isImpaired,
      'severity': severity,
      'cutoff': cutoff,
      'educationLevel': _educationLevel?.name ?? 'unknown',
    };
  }

  // ===== 提交测评 =====
  void _submitAssessment() {
    final resultInfo = getResultInterpretation(totalScore);

    final List<int> questionScores = [];
    for (int i = 0; i < mmseQuestions.length; i++) {
      questionScores.add(_scores[i] ?? 0);
    }

    var nowTime = base.DateUtils.dateToStr();
    String id = StringUtil.uuid();
    String name = "MMSE 认知功能检查";
    ReportModel reportModel = ReportModel(
        id: id,
        name: name,
        totalScore: totalScore,
        maxScore: 30,
        type: Scale.mmse.toString(),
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
                    child: const Icon(Icons.check_circle, size: 48, color: Colors.green),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    "提交成功",
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.black87),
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
                        if (widget.onCompleted != null) {
                          widget.onCompleted!({
                            'id': id,
                            'totalScore': totalScore,
                            'questionScores': questionScores,
                            'interpretation': reportModel.desc,
                            'level': reportModel.severityLevel,
                            'color': reportModel.color,
                            'maxScore': 30,
                            'optionMaxScore': optionMaxScore,
                            'scaleName': name,
                            'completedAt': DateTime.now().toIso8601String(),
                            'answerTimestamps': _answerTimestamps,
                            'educationLevel': _educationLevel?.label,
                          });
                        } else {
                          Navigator.of(context).pop(true);
                        }
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.teal,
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

  @override
  void dispose() {
    for (var c in _q12Controllers) {
      c.dispose();
    }
    _scrollController.dispose();
    super.dispose();
  }

  // ===== 构建 =====
  @override
  Widget build(BuildContext context) {
    final primaryColor = Colors.teal;

    // 如果还未开始，显示准备页
    if (!_hasStarted) {
      return _buildPreparationPage(primaryColor);
    }

    // 已开始，显示测评页
    return _buildAssessmentPage(primaryColor);
  }

  // ==========================================
  // 3.1 施测前准备页
  // ==========================================
  Widget _buildPreparationPage(Color primaryColor) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text('MMSE 认知功能检查'),
        centerTitle: false,
        automaticallyImplyLeading: widget.canBack,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 施测说明
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue[50],
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.blue[200]!),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, color: Colors.blue[700]),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      '本量表为他评量表，由经过训练的测评者逐项提问并判定计分。',
                      style: TextStyle(fontWeight: FontWeight.w500),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            const Text(
              '请选择患者教育程度',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            const Text(
              '此字段将决定结果判定界值档',
              style: TextStyle(fontSize: 14, color: Colors.grey),
            ),
            const SizedBox(height: 16),
            _buildEducationOption('文盲', EducationLevel.illiterate),
            _buildEducationOption('小学', EducationLevel.primary),
            _buildEducationOption('初中及以上', EducationLevel.secondary),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: FilledButton(
                onPressed: _educationLevel == null ? null : _startAssessment,
                style: FilledButton.styleFrom(
                  backgroundColor: primaryColor,
                  disabledBackgroundColor: Colors.grey[300],
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  '开始测评',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: _educationLevel == null ? Colors.grey[600] : Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEducationOption(String label, EducationLevel value) {
    final isSelected = _educationLevel == value;
    return GestureDetector(
      onTap: () => setState(() => _educationLevel = value),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          border: Border.all(
            color: isSelected ? Colors.teal : Colors.grey[300]!,
            width: isSelected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(12),
          color: isSelected ? Colors.teal[50] : Colors.white,
        ),
        child: Row(
          children: [
            Radio<EducationLevel>(
              value: value,
              groupValue: _educationLevel,
              onChanged: (v) => setState(() => _educationLevel = v),
              activeColor: Colors.teal,
            ),
            Text(
              label,
              style: TextStyle(
                fontSize: 16,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
            const Spacer(),
            if (isSelected)
              Icon(Icons.check_circle, color: Colors.teal, size: 20),
          ],
        ),
      ),
    );
  }

  void _startAssessment() {
    if (_educationLevel == null) return;
    setState(() {
      _hasStarted = true;
    });
  }

  // ==========================================
  // 3.2 测评页
  // ==========================================
  Widget _buildAssessmentPage(Color primaryColor) {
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
          // 顶部状态栏
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            color: Colors.grey[50],
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.teal[50],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '教育程度: ${_getEducationLabel()}',
                    style: TextStyle(fontSize: 13, color: Colors.teal[700], fontWeight: FontWeight.w500),
                  ),
                ),
                const Spacer(),
                Text(
                  '进度: $completedItems/19',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: completedItems == 19 ? primaryColor : Colors.grey,
                  ),
                ),
              ],
            ),
          ),
          // 题目列表
          Expanded(
            child: ListView.separated(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: mmseQuestions.length,
              separatorBuilder: (ctx, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final item = mmseQuestions[index];
                final isQ12 = index == 11;

                if (item.type == QuestionType.binary) {
                  return MMSEBinaryCard(
                    index: index,
                    item: item,
                    currentScore: _scores[index],
                    activeColor: primaryColor,
                    onScoreSelect: (s) => setState(() {
                      _scores[index] = s;
                      _answerTimestamps[index] = DateTime.now().millisecondsSinceEpoch;
                    }),
                  );
                }

                if (isQ12) {
                  return _buildQ12Card(primaryColor);
                }

                return MMSEChoiceCard(
                  index: index,
                  item: item,
                  currentScore: _scores[index],
                  activeColor: primaryColor,
                  selectedGroupIndex: _selectedWordGroupIndex,
                  onGroupChanged: (val) => setState(() => _selectedWordGroupIndex = val),
                  onScoreSelect: (s) => setState(() {
                    _scores[index] = s;
                    _answerTimestamps[index] = DateTime.now().millisecondsSinceEpoch;
                  }),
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
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        "进度: $completedItems/19",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: completedItems == 19 ? Colors.teal : Colors.grey,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '总分: $totalScore/30',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey[600],
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  SizedBox(
                    width: double.infinity,
                    height: 4,
                    child: LinearProgressIndicator(
                      value: completedItems / 19,
                      backgroundColor: Colors.grey[200],
                      valueColor: const AlwaysStoppedAnimation<Color>(Colors.teal),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            ElevatedButton(
              onPressed: completedItems == 19 ? _submitAssessment : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.teal,
                foregroundColor: Colors.white,
                disabledBackgroundColor: Colors.grey[300],
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
              child: Text(
                completedItems == 19 ? (widget.isInComboMode ? "提交" : "查看结果") : "请完成全部题目",
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getEducationLabel() {
    switch (_educationLevel) {
      case EducationLevel.illiterate:
        return '文盲';
      case EducationLevel.primary:
        return '小学';
      case EducationLevel.secondary:
        return '初中及以上';
      default:
        return '未选择';
    }
  }

  // ==========================================
  // 3.3 Q12 特殊卡片
  // ==========================================
  Widget _buildQ12Card(Color primaryColor) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2))],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                "12. 注意与计算",
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey[700]),
              ),
              const Spacer(),
              Text("满分: 5", style: TextStyle(fontSize: 12, color: Colors.grey[500])),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            "从100连续减7，共减5次；若患者不能计算，可切换为倒背\"瑞雪兆丰年\"。",
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _buildQ12ModeChip("100连续减7", 0, Icons.calculate, primaryColor),
              const SizedBox(width: 8),
              _buildQ12ModeChip("倒背「瑞雪兆丰年」", 1, Icons.record_voice_over, primaryColor),
            ],
          ),
          const Divider(height: 24),
          if (_q12Mode == 0) ...[
            const Text(
              '请依次录入患者5次口算答案：',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: List.generate(5, (i) {
                return SizedBox(
                  width: 60,
                  child: Column(
                    children: [
                      Text('第${i + 1}次', style: TextStyle(fontSize: 11, color: Colors.grey[500])),
                      TextField(
                        controller: _q12Controllers[i],
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.center,
                        decoration: InputDecoration(
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(color: Colors.grey[300]!),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(color: Colors.grey[300]!),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(color: primaryColor),
                          ),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                        ),
                        onChanged: (_) => _checkQ12Subtract(),
                      ),
                      if (_q12Controllers[i].text.isNotEmpty)
                        Text(
                          _q12Correct[i] ? '✓ 正确' : '✗ 错误',
                          style: TextStyle(
                            fontSize: 11,
                            color: _q12Correct[i] ? Colors.green : Colors.red,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                    ],
                  ),
                );
              }),
            ),
            const SizedBox(height: 8),
            Text(
              '标准答案：93 → 86 → 79 → 72 → 65',
              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
            ),
          ] else ...[
            const Text(
              '请录入倒背「瑞雪兆丰年」的正确字数（0-5分）',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              children: List.generate(6, (val) {
                final isSelected = _scores[11] == val;
                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _scores[11] = val;
                      _answerTimestamps[11] = DateTime.now().millisecondsSinceEpoch;
                    });
                  },
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: isSelected ? primaryColor : Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isSelected ? primaryColor : Colors.grey[300]!,
                        width: 2,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      "$val",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: isSelected ? Colors.white : Colors.grey[600],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ],
          const SizedBox(height: 8),
          if (_scores[11] != null)
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  '当前得分: ${_scores[11]}/5',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: primaryColor,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildQ12ModeChip(String label, int mode, IconData icon, Color activeColor) {
    final isSelected = _q12Mode == mode;
    return GestureDetector(
      onTap: () {
        setState(() {
          _q12Mode = mode;
          _scores.remove(11);
          _answerTimestamps.remove(11);
          if (mode == 1) {
            for (var c in _q12Controllers) {
              c.clear();
            }
            _q12Correct.fillRange(0, _q12Correct.length, false);
          }
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? activeColor : Colors.grey[100],
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? activeColor : Colors.grey[300]!,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: isSelected ? Colors.white : Colors.grey[600]),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                color: isSelected ? Colors.white : Colors.grey[700],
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
class MMSEReportContent extends StatelessWidget {
  final int totalScore;
  final int maxScore;
  final Map<String, dynamic> resultData;
  final List<int> questionScores;
  final String? id;
  final Map<int, int>? answerTimestamps;

  const MMSEReportContent({
    super.key,
    required this.totalScore,
    required this.maxScore,
    required this.resultData,
    required this.questionScores,
    this.id,
    this.answerTimestamps,
  });

  Map<CognitiveDomain, List<int>> _getDomainScores() {
    Map<CognitiveDomain, List<int>> result = {
      for (var d in CognitiveDomain.values) d: [0, 0],
    };
    for (int i = 0; i < mmseQuestions.length && i < questionScores.length; i++) {
      final item = mmseQuestions[i];
      final score = questionScores[i];
      result[item.domain]![0] += score;
      result[item.domain]![1] += item.maxScore;
    }
    return result;
  }

  String _getDomainName(CognitiveDomain d) => switch (d) {
    CognitiveDomain.orientation => '定向力',
    CognitiveDomain.registration => '记忆力 (即时)',
    CognitiveDomain.attention => '注意力与计算',
    CognitiveDomain.recall => '回忆力 (延迟)',
    CognitiveDomain.language => '语言与视空间',
  };

  @override
  Widget build(BuildContext context) {
    final domainScores = _getDomainScores();
    final themeColor = resultData['color'] as Color? ?? Colors.teal;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // 共用报告组件
        ScaleReportContent(
          score: totalScore,
          maxScore: maxScore,
          optionMaxScore: optionMaxScore,
          resultData: resultData,
          questionScores: questionScores,
          id: id ?? '',
          answerTimestamps: answerTimestamps,
          config: ScaleReportConfig(
            paradigmId: 'Scales-MMSE',
            scaleName: 'MMSE',
            defaultDesc: resultData['desc'] ?? '',
            themeColor: themeColor,
          ),
        ),
        const SizedBox(height: 16),
        // MMSE 特有：认知维度分析
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('认知维度分析', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              ...domainScores.entries.map((entry) {
                final name = _getDomainName(entry.key);
                final score = entry.value[0];
                final max = entry.value[1];
                final pct = max == 0 ? 0.0 : score / max;
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: themeColor.withOpacity(0.1),
                      child: Icon(Icons.analytics, color: themeColor, size: 20),
                    ),
                    title: Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('$score / $max',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.grey[800])),
                        const SizedBox(height: 4),
                        SizedBox(
                          width: 60, height: 4,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: pct,
                              backgroundColor: Colors.grey[200],
                              color: pct < 0.6 ? Colors.orange : themeColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: 24),
        // 量表说明
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.grey[100],
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Text(
            'MMSE（Mini-Mental State Examination）是一种常用的认知功能筛查工具，涵盖定向力、记忆力、注意力、语言能力和视空间能力等多个认知领域，总分30分，得分越高表示认知功能越好。',
            style: TextStyle(fontSize: 12, color: Colors.grey, height: 1.4),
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
    if (score >= 27) return {'level': '认知功能正常', 'color': const Color(0xFF22c55e), 'desc': '受测者认知功能处于最佳状态。'};
    if (score >= 24) return {'level': '正常范围/可疑', 'color': const Color(0xFF84cc16), 'desc': '分数在正常范围，但处于边缘，建议关注。'};
    if (score >= 21) return {'level': '轻度认知障碍', 'color': const Color(0xFFf97316), 'desc': '存在轻度认知功能受损，建议定期随访。'};
    if (score >= 10) return {'level': '中度认知障碍', 'color': const Color(0xFFea580c), 'desc': '存在明显认知功能受损，需要医疗干预。'};
    return {'level': '重度认知障碍', 'color': const Color(0xFFdc2626), 'desc': '重度受损，需要专人护理。'};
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
          id: id,
        ),
      ),
    );
  }
}

// ==========================================
// 7. 题目卡片组件
// ==========================================
class MMSEBinaryCard extends StatelessWidget {
  final int index;
  final MMSEItem item;
  final int? currentScore;
  final Color activeColor;
  final Function(int) onScoreSelect;

  const MMSEBinaryCard({
    super.key,
    required this.index,
    required this.item,
    required this.currentScore,
    required this.activeColor,
    required this.onScoreSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2))],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Text(
            "${index + 1}.",
            style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.grey),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.prompt,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
                ),
                if (item.subDetail != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      item.subDetail!,
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    ),
                  ),
              ],
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildBtn(0, Icons.close, Colors.redAccent),
              const SizedBox(width: 12),
              _buildBtn(1, Icons.check, activeColor),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBtn(int val, IconData icon, Color color) {
    final isSelected = currentScore == val;
    return GestureDetector(
      onTap: () => onScoreSelect(val),
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: isSelected ? color : Colors.grey[100],
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: isSelected ? color : Colors.grey[200]!),
        ),
        child: Icon(
          icon,
          color: isSelected ? Colors.white : Colors.grey[400],
          size: 24,
        ),
      ),
    );
  }
}

// 0-N 计分器卡片
class MMSEChoiceCard extends StatelessWidget {
  final int index;
  final MMSEItem item;
  final int? currentScore;
  final Color activeColor;
  final Function(int) onScoreSelect;
  final int selectedGroupIndex;
  final Function(int)? onGroupChanged;

  const MMSEChoiceCard({
    super.key,
    required this.index,
    required this.item,
    required this.currentScore,
    required this.activeColor,
    required this.onScoreSelect,
    required this.selectedGroupIndex,
    this.onGroupChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2))],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                "${index + 1}. ${item.category}",
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey[700]),
              ),
              const Spacer(),
              Text("满分: ${item.maxScore}", style: TextStyle(fontSize: 12, color: Colors.grey[500])),
            ],
          ),
          const SizedBox(height: 8),
          Text(item.prompt, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          if (item.subDetail != null) ...[
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.all(10),
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.orange[50],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.orange[200]!),
              ),
              child: Text(
                item.subDetail!,
                style: TextStyle(fontSize: 13, color: Colors.orange[700]),
              ),
            ),
          ],
          if (item.wordGroups != null) ...[
            const SizedBox(height: 12),
            const Text(
              '选择要使用的词语组：',
              style: TextStyle(fontSize: 13, color: Colors.grey),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: List.generate(
                item.wordGroups!.length,
                    (i) => ChoiceChip(
                  label: Text(item.wordGroups![i].join('、')),
                  selected: selectedGroupIndex == i,
                  onSelected: (v) => onGroupChanged?.call(i),
                  selectedColor: activeColor.withOpacity(0.15),
                  labelStyle: TextStyle(
                    color: selectedGroupIndex == i ? activeColor : Colors.black87,
                    fontWeight: selectedGroupIndex == i ? FontWeight.w600 : FontWeight.normal,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                    side: BorderSide(
                      color: selectedGroupIndex == i ? activeColor : Colors.grey[300]!,
                    ),
                  ),
                ),
              ),
            ),
          ],
          if (item.visualAidType != VisualAidType.none) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (c) => InteractiveTaskPage(item: item),
                  ),
                ),
                icon: Icon(_getIconForAid(item.visualAidType), size: 18),
                label: Text(
                  item.visualAidType == VisualAidType.canvasDrawing
                      ? "打开绘图板 (PAD给患者)"
                      : item.visualAidType == VisualAidType.canvasWriting
                      ? "打开书写板 (PAD给患者)"
                      : "展示题目卡片 (PAD给患者)",
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: activeColor,
                  side: BorderSide(color: activeColor),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ),
          ],
          const Divider(height: 24),
          const Text("得分:", style: TextStyle(fontSize: 12, color: Colors.grey)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: List.generate(
              item.maxScore + 1,
                  (val) => _buildScoreChip(val, currentScore == val),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScoreChip(int val, bool isSelected) {
    return GestureDetector(
      onTap: () => onScoreSelect(val),
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: isSelected ? activeColor : Colors.white,
          shape: BoxShape.circle,
          border: Border.all(
            color: isSelected ? activeColor : Colors.grey[300]!,
            width: 2,
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          "$val",
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: isSelected ? Colors.white : Colors.grey[600],
          ),
        ),
      ),
    );
  }

  IconData _getIconForAid(VisualAidType type) {
    return (type == VisualAidType.canvasDrawing || type == VisualAidType.canvasWriting)
        ? Icons.draw
        : Icons.visibility;
  }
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
          _MockImg(icon: Icons.watch,), _MockImg(icon: Icons.edit,)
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
  final IconData icon;
  const _MockImg({required this.icon,});
  @override
  Widget build(BuildContext context) => Icon(icon, size: 140, color: Colors.black87);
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
