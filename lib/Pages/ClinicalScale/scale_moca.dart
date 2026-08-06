import 'package:cognitive_psychological_assessment_system/Enums/Scale/scale.dart';
import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:epstudio_base_flutter/epstudio_base_flutter.dart' as base;
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:math';
import 'package:cognitive_psychological_assessment_system/Model/report_model.dart';
import '../../main.dart';
import 'Components/ScaleReportContent/scale_report_content.dart';

const int optionMaxScore = 6;

// 用于在切换词组时保存/恢复题目状态
class _QuestionState {
  bool? boolResult;
  int? selectedScore;
  Map<int, bool> subTaskResults;
  _QuestionState({this.boolResult, this.selectedScore, this.subTaskResults = const {}});
}

void main() {
  runApp(const MoCAApp());
}

// ==========================================
// 1. 基础配置
// ==========================================
class MoCAApp extends StatelessWidget {
  const MoCAApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'MoCA Pro',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF5F7FA),
        primaryColor: Colors.deepPurple, // Deep Purple
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.deepPurple,
          background: const Color(0xFFF5F7FA),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          centerTitle: true,
          elevation: 0.5,
          titleTextStyle: TextStyle(
            color: Colors.black87,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
          iconTheme: IconThemeData(color: Colors.black87),
        ),
      ),
      home: const MoCAAssessmentPage(),
    );
  }
}

// ==========================================
// 2. 数据与逻辑模型
// ==========================================

enum QType {
  boolean,
  subTasks,
  scoreSelector,
  recordOnly,
  subtract7,
  booleanWithTimer,
  delayedRecall,
}

class MoCAQuestion {
  final int id;
  final String category;
  final String title;
  String? description;
  final QType type;

  final int maxScale;
  final List<String>? subTaskLabels;

  final Widget Function(BuildContext)? toolBuilder;
  final String? toolLabel;
  final bool showInlineTimer;

  // 状态
  bool? boolResult;
  Map<int, bool> subTaskResults = {};
  int? selectedScore;
  bool? recorded;
  List<int?>? subtract7Inputs;
  bool? isPromptUsed;
  int? promptedRecallCount;

  MoCAQuestion({
    required this.id,
    required this.category,
    required this.title,
    this.description,
    this.type = QType.boolean,
    this.maxScale = 1,
    this.subTaskLabels,
    this.toolBuilder,
    this.toolLabel,
    this.showInlineTimer = false,
  });

  int getScore() {
    switch (type) {
      case QType.boolean:
        return (boolResult == true) ? 1 : 0;
      case QType.subTasks:
        int s = 0;
        subTaskResults.forEach((k, v) => s += (v ? 1 : 0));
        return s;
      case QType.scoreSelector:
        return selectedScore ?? 0;
      case QType.recordOnly:
        return 0;
      case QType.subtract7:
        return _calcSubtract7Score();
      case QType.booleanWithTimer:
        return (boolResult == true) ? 1 : 0;
      case QType.delayedRecall:
        return selectedScore ?? 0;
    }
  }

  int _calcSubtract7Score() {
    if (subtract7Inputs == null) return 0;
    final correctAnswers = [93, 86, 79, 72, 65];
    int correctMatches = 0;
    for (int i = 0; i < 5; i++) {
      if (subtract7Inputs![i] != null && subtract7Inputs![i] == correctAnswers[i]) {
        correctMatches++;
      }
    }
    if (correctMatches >= 4) return 3;
    if (correctMatches >= 2) return 2;
    if (correctMatches >= 1) return 1;
    return 0;
  }

  bool isCompleted() {
    switch (type) {
      case QType.boolean:
        return boolResult != null;
      case QType.subTasks:
        return subTaskResults.isNotEmpty;
      case QType.scoreSelector:
        return selectedScore != null;
      case QType.recordOnly:
        return recorded == true;
      case QType.subtract7:
        return subtract7Inputs != null && subtract7Inputs!.every((v) => v != null);
      case QType.booleanWithTimer:
        return boolResult != null;
      case QType.delayedRecall:
        return selectedScore != null;
    }
  }
}

// ==========================================
// 3. 主测评页面
// ==========================================
class MoCAAssessmentPage extends StatefulWidget {
  final bool isInComboMode;
  final bool canBack;
  final void Function(Map<String, dynamic>)? onCompleted;

  const MoCAAssessmentPage({
    super.key,
    this.isInComboMode = false,
    this.canBack = true,
    this.onCompleted,
  });

  @override
  State<MoCAAssessmentPage> createState() => _MoCAAssessmentPageState();
}

class _MoCAAssessmentPageState extends State<MoCAAssessmentPage> {
  // ---------- 准备页状态 ----------
  bool _hasPrepared = false;
  final TextEditingController _educationController = TextEditingController();
  String? _educationError;
  int _educationYears = 0;

  // ---------- 答题状态 ----------
  late List<MoCAQuestion> questions;
  final Map<int, int> _answerTimestamps = {};

  @override
  void initState() {
    super.initState();
    _initQuestions();
  }

  void _initQuestions() {
    questions = [
      // Q1 交替连线
      MoCAQuestion(
        id: 1,
        category: '视空间/执行',
        title: '请按顺序用线连接',
        description: '1 – A – 2 – B – 3 – C – 4 – D – 5 – E',
        toolLabel: '打开连线板',
        toolBuilder: (_) => const TrailMakingTool(),
      ),
      // Q2 临摹立方体
      MoCAQuestion(
        id: 2,
        category: '视空间/执行',
        title: '请照着这个图形，在下面空白处画一个一模一样的',
        toolLabel: '打开画板',
        toolBuilder: (_) => const BaseDrawingTool(
          title: '请画一个和左侧图片中一样的图形',
          leftContent: _CubeWidget(),
        ),
      ),
      // Q3 画钟
      MoCAQuestion(
        id: 3,
        category: '视空间/执行',
        title: '请您画一个钟表，标出所有数字，并画出指针，显示时间为 11点10分',
        type: QType.subTasks,
        subTaskLabels: ['轮廓完整', '数字正确', '指针正确'],
        toolLabel: '打开画板',
        toolBuilder: (_) => const BaseDrawingTool(
          title: '画钟',
          leftContent: null,
        ),
      ),
      // Q4 命名（狮子、犀牛、骆驼）
      MoCAQuestion(
        id: 4,
        category: '命名',
        title: '请说出这些动物的名称（每种1分，共3分）',
        type: QType.scoreSelector,
        maxScale: 3,
        toolLabel: '查看图片',
        toolBuilder: (_) => const AnimalNamingTool(),
      ),
      // Q5 记忆（不计分，仅记录已施测）
      MoCAQuestion(
        id: 5,
        category: '记忆',
        title: '请仔细听以下5个词语，稍后需要您回忆',
        description: '面孔、天鹅绒、教堂、菊花、红色',
        type: QType.recordOnly,
      ),
      // Q6 数字顺背
      MoCAQuestion(
        id: 6,
        category: '注意',
        title: '请听数字，我念完后请您重复',
        description: '2 - 1 - 8 - 5 - 4',
      ),
      // Q7 数字倒背
      MoCAQuestion(
        id: 7,
        category: '注意',
        title: '请听数字，我念完后请您倒序重复',
        description: '7 - 4 - 2',
      ),
      // Q8 警觉性
      MoCAQuestion(
        id: 8,
        category: '注意',
        title: '我会读一串字母，每当听到"A"时，请您拍一下手',
        description: 'F B A C M N A A J K L B O P D A，错误 ≤ 2 个通过',
      ),
      // Q9 连续减7（逐次录入5次答案）
      MoCAQuestion(
        id: 9,
        category: '注意',
        title: '从100开始，每次减7，连续做五次',
        description: '请依次录入患者的每次回答（正确个数自动映射得分）',
        type: QType.subtract7,
        maxScale: 5,
      ),
      // Q10 句子复述（0-2分）
      MoCAQuestion(
        id: 10,
        category: '语言',
        title: '请复述以下句子（每句1分，共2分）',
        description: '① 我只知道今天张亮是来帮过忙的人\n② 狗在房间的时候，猫总是躲在沙发下面',
        type: QType.scoreSelector,
        maxScale: 2,
      ),
      // Q11 词语流畅性（带计时器 + 对/错判定）
      MoCAQuestion(
        id: 11,
        category: '语言',
        title: '请说出尽可能多的动物名称（1分钟内≥11个得1分）',
        description: '点击计时器开始计时，结束后判定是否合格',
        type: QType.booleanWithTimer,
        showInlineTimer: true,
      ),
      // Q12 抽象
      MoCAQuestion(
        id: 12,
        category: '抽象',
        title: '请说出以下每对词语的相似之处（每题1分，共2分）',
        description: '① 火车 - 自行车\n② 手表 - 尺子',
        type: QType.scoreSelector,
        maxScale: 2,
      ),
      // Q13 延迟回忆（固定词表 + 提示标记）
      MoCAQuestion(
        id: 13,
        category: '延迟回忆',
        title: '请回忆刚才学习的5个词语（未经提示每词1分，共5分）',
        description: '面孔、天鹅绒、教堂、菊花、红色',
        type: QType.delayedRecall,
        maxScale: 5,
      ),
      // Q14 定向
      MoCAQuestion(
        id: 14,
        category: '定向',
        title: '请回答以下问题（每项1分，共6分）',
        description: '① 今天是几号？\n② 这个月是几月？\n③ 今年是哪一年？\n④ 今天是星期几？\n⑤ 这是什么地方？\n⑥ 我们在哪个城市？',
        type: QType.scoreSelector,
        maxScale: 6,
      ),
    ];
  }

  // ==========================================
  // 3. 计分逻辑
  // ==========================================

  int get rawTotalScore {
    int s = 0;
    for (var q in questions) {
      s += q.getScore();
    }
    return s > 30 ? 30 : s;
  }

  int get totalScore {
    int raw = rawTotalScore;
    if (_educationYears <= 12) {
      raw += 1;
    }
    return raw > 30 ? 30 : raw;
  }

  bool get hasEducationCorrection => _educationYears <= 12;

  int get completedItems {
    int count = 0;
    for (var q in questions) {
      if (q.isCompleted()) count++;
    }
    return count;
  }

  int get totalItems => questions.length;

  String getEvaluationLevel(int score) {
    if (score >= 26) return '认知功能正常';
    if (score >= 18) return '提示轻度认知损害（MCI）可能';
    if (score >= 10) return '提示中度认知障碍可能';
    return '提示重度认知障碍可能';
  }

  Color getLevelColor(int score) {
    if (score >= 26) return const Color(0xFF388E3C);
    if (score >= 18) return const Color(0xFFFF8F00);
    if (score >= 10) return const Color(0xFFE65100);
    return const Color(0xFFD32F2F);
  }

  // ==========================================
  // 4. 准备页
  // ==========================================

  Widget _buildPreparationPage() {
    return Scaffold(
      appBar: AppBar(
        title: const Text('MoCA 认知评估'),
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: Colors.black87,
        automaticallyImplyLeading: widget.canBack,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey[50],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey[200]!),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, color: Colors.grey[600], size: 18),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      '本量表为他评量表，由经过培训的测评者逐项施测并判定计分。',
                      style: TextStyle(color: Colors.grey, fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 40),
            const Text(
              '患者受教育年限',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _educationController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      hintText: '请输入受教育年数',
                      errorText: _educationError,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    ),
                    onChanged: (_) => setState(() => _educationError = null),
                  ),
                ),
                const SizedBox(width: 12),
                const Text('年', style: TextStyle(fontSize: 16, color: Colors.grey)),
              ],
            ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              height: 54,
              child: FilledButton(
                onPressed: _startAssessment,
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.deepPurple,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text('开始测评', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
              ),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  void _startAssessment() {
    final text = _educationController.text.trim();
    if (text.isEmpty) {
      setState(() => _educationError = '请填写患者受教育年限');
      return;
    }
    final years = int.tryParse(text);
    if (years == null || years < 0 || years > 30) {
      setState(() => _educationError = '请输入有效年限（0-30）');
      return;
    }
    setState(() {
      _educationYears = years;
      _hasPrepared = true;
    });
  }

  // ==========================================
  // 5. build
  // ==========================================

  @override
  Widget build(BuildContext context) {
    if (!_hasPrepared) {
      return _buildPreparationPage();
    }
    return _buildAssessmentPage();
  }

  // ==========================================
  // 6. 答题页
  // ==========================================

  Widget _buildAssessmentPage() {
    const primaryColor = Colors.deepPurple;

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
              child: Icon(Icons.menu_book, color: primaryColor),
            ),
            const SizedBox(width: 12),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'MoCA 认知评估',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                Text(
                  'Montreal Cognitive Assessment',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
          ],
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: Colors.black87,
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            color: Colors.grey[50],
            child: Row(
              children: [
                Icon(Icons.info_outline, color: Colors.grey[600], size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '本量表为他评量表，由经过培训的测评者逐项施测并判定计分。'
                        '${hasEducationCorrection ? ' 受教育年限${_educationYears}年≤12年，总分将+1校正。' : ''}',
                    style: TextStyle(color: Colors.grey[600], fontSize: 12, height: 1.4),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: questions.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (ctx, index) {
                final q = questions[index];
                return _buildQuestionCard(q);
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
                  '进度: ${completedItems > totalItems ? totalItems : completedItems}/$totalItems',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: completedItems == totalItems ? primaryColor : Colors.grey[700],
                  ),
                ),
                const SizedBox(height: 4),
                SizedBox(
                  width: 100,
                  height: 4,
                  child: LinearProgressIndicator(
                    value: (completedItems > totalItems ? totalItems : completedItems) / totalItems,
                    backgroundColor: Colors.grey[200],
                    valueColor: AlwaysStoppedAnimation<Color>(primaryColor),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ],
            ),
            const Spacer(),
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${rawTotalScore}分',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: primaryColor,
                  ),
                ),
                if (hasEducationCorrection)
                  Text(
                    '校正后 +1',
                    style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                  ),
              ],
            ),
            const SizedBox(width: 16),
            ElevatedButton(
              onPressed: _allRequiredCompleted ? _submitAssessment : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
              child: Text(
                widget.isInComboMode ? '提交' : '查看结果',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // 7. 题目卡片构建
  // ==========================================

  Widget _buildQuestionCard(MoCAQuestion q) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.08),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
        border: Border.all(color: Colors.grey[100]!),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: Colors.deepPurple.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                alignment: Alignment.center,
                child: Text(
                  '${q.id}',
                  style: TextStyle(
                    color: Colors.deepPurple,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      q.category,
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.deepPurple[300],
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      q.title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        height: 1.3,
                      ),
                    ),
                    if (q.description != null && q.type != QType.delayedRecall)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          q.description!,
                          style: TextStyle(
                            fontSize: 13,
                            color: q.id == 5 ? Colors.deepPurple : Colors.grey[600],
                            height: 1.4,
                            fontWeight: q.id == 5 ? FontWeight.w500 : FontWeight.normal,
                          ),
                        ),
                      ),
                    if (q.type == QType.delayedRecall)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.deepPurple.withOpacity(0.06),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: Colors.deepPurple.withOpacity(0.1)),
                          ),
                          child: Text(
                            q.description ?? '',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: Colors.deepPurple[700],
                              letterSpacing: 1,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (q.showInlineTimer && q.type == QType.booleanWithTimer)
                const InlineTimerWidget(),
            ],
          ),

          if (q.toolBuilder != null)
            Container(
              margin: const EdgeInsets.only(top: 12),
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => q.toolBuilder!(context)),
                ),
                icon: Icon(
                  q.id == 1 ? Icons.timeline : Icons.draw,
                  color: Colors.deepPurple,
                  size: 18,
                ),
                label: Text(q.toolLabel ?? '打开工具'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.deepPurple,
                  side: BorderSide(color: Colors.deepPurple.withOpacity(0.3)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                ),
              ),
            ),

          const Divider(height: 20, thickness: 0.5),

          switch (q.type) {
            QType.boolean => _buildBooleanControls(q),
            QType.subTasks => _buildSubTasksControls(q),
            QType.scoreSelector => _buildScoreSelector(q),
            QType.recordOnly => _buildRecordOnly(q),
            QType.subtract7 => _buildSubtract7Controls(q),
            QType.booleanWithTimer => _buildBooleanWithTimer(q),
            QType.delayedRecall => _buildDelayedRecall(q),
          },
        ],
      ),
    );
  }

  // ==========================================
  // 8. 各题型UI组件
  // ==========================================

  Widget _buildBooleanControls(MoCAQuestion q) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        const Text('评分:', style: TextStyle(color: Colors.grey, fontSize: 13)),
        const SizedBox(width: 16),
        _buildIconBtn(
          icon: Icons.close,
          color: Colors.red,
          isSelected: q.boolResult == false,
          onTap: () => setState(() {
            q.boolResult = false;
            _answerTimestamps[q.id] = DateTime.now().millisecondsSinceEpoch;
          }),
        ),
        const SizedBox(width: 20),
        _buildIconBtn(
          icon: Icons.check,
          color: Colors.deepPurple,
          isSelected: q.boolResult == true,
          onTap: () => setState(() {
            q.boolResult = true;
            _answerTimestamps[q.id] = DateTime.now().millisecondsSinceEpoch;
          }),
        ),
      ],
    );
  }

  Widget _buildBooleanWithTimer(MoCAQuestion q) {
    return Column(
      children: [
        // const InlineTimerWidget(),
        // const SizedBox(height: 12),
        _buildBooleanControls(q),
      ],
    );
  }

  Widget _buildSubTasksControls(MoCAQuestion q) {
    return Column(
      children: List.generate(q.subTaskLabels!.length, (index) {
        return CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(q.subTaskLabels![index]),
          value: q.subTaskResults[index] ?? false,
          activeColor: Colors.deepPurple,
          onChanged: (v) => setState(() {
            q.subTaskResults[index] = v!;
            _answerTimestamps[q.id] = DateTime.now().millisecondsSinceEpoch;
          }),
        );
      }),
    );
  }

  Widget _buildScoreSelector(MoCAQuestion q) {
    return CircularScoreSelector(
      maxScore: q.maxScale,
      currentScore: q.selectedScore,
      onChanged: (val) => setState(() {
        q.selectedScore = val;
        _answerTimestamps[q.id] = DateTime.now().millisecondsSinceEpoch;
      }),
    );
  }

  Widget _buildRecordOnly(MoCAQuestion q) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Checkbox(
          value: q.recorded == true,
          onChanged: (v) => setState(() {
            q.recorded = v;
            _answerTimestamps[q.id] = DateTime.now().millisecondsSinceEpoch;
          }),
          activeColor: Colors.deepPurple,
        ),
        Text(
          q.recorded == true ? '已施测 ✓' : '标记已施测',
          style: TextStyle(
            color: q.recorded == true ? Colors.deepPurple : Colors.grey[500],
            fontWeight: q.recorded == true ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
        if (q.recorded == true)
          Container(
            margin: const EdgeInsets.only(left: 12),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              color: Colors.grey[200],
              borderRadius: BorderRadius.circular(4),
            ),
            child: const Text('不计分', style: TextStyle(fontSize: 11, color: Colors.grey)),
          ),
      ],
    );
  }

  Widget _buildSubtract7Controls(MoCAQuestion q) {
    final correctAnswers = [93, 86, 79, 72, 65];
    q.subtract7Inputs ??= List<int?>.filled(5, null);
    final inputs = q.subtract7Inputs!;

    int correctMatches = 0;
    for (int i = 0; i < 5; i++) {
      if (inputs[i] != null && inputs[i] == correctAnswers[i]) {
        correctMatches++;
      }
    }
    int score = q.getScore();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ...List.generate(5, (index) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              children: [
                SizedBox(
                  width: 54,
                  child: Text(
                    '第${index + 1}次',
                    style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                  ),
                ),
                SizedBox(
                  width: 70,
                  child: TextField(
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      hintText: '?',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(6),
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                      isDense: true,
                    ),
                    onChanged: (text) => setState(() {
                      inputs[index] = text.isEmpty ? null : int.tryParse(text);
                      _answerTimestamps[q.id] = DateTime.now().millisecondsSinceEpoch;
                    }),
                  ),
                ),
                const SizedBox(width: 8),
                if (inputs[index] != null)
                  Icon(
                    inputs[index] == correctAnswers[index]
                        ? Icons.check_circle
                        : Icons.cancel,
                    color: inputs[index] == correctAnswers[index]
                        ? Colors.green
                        : Colors.red,
                    size: 18,
                  ),
                const SizedBox(width: 8),
                if (inputs[index] != null)
                  Text(
                    '(${correctAnswers[index]})',
                    style: TextStyle(fontSize: 11, color: Colors.grey[400]),
                  ),
              ],
            ),
          );
        }),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.grey[50],
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              const Text('答对个数：', style: TextStyle(fontWeight: FontWeight.w500, fontSize: 13)),
              Text(
                '$correctMatches / 5',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              const SizedBox(width: 24),
              const Text('得分：', style: TextStyle(fontWeight: FontWeight.w500, fontSize: 13)),
              Text(
                '$score',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  color: score > 0 ? Colors.deepPurple : Colors.grey[400],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDelayedRecall(MoCAQuestion q) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '未经提示回忆的词语数（计分）',
          style: TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
        ),
        const SizedBox(height: 8),
        CircularScoreSelector(
          maxScore: 5,
          currentScore: q.selectedScore,
          onChanged: (val) => setState(() {
            q.selectedScore = val;
            _answerTimestamps[q.id] = DateTime.now().millisecondsSinceEpoch;
          }),
        ),
        const SizedBox(height: 16),
        Divider(color: Colors.grey[200]),
        const SizedBox(height: 12),
        Row(
          children: [
            Checkbox(
              value: q.isPromptUsed == true,
              onChanged: (v) => setState(() => q.isPromptUsed = v),
              activeColor: Colors.deepPurple,
            ),
            const Text('已使用提示'),
            if (q.isPromptUsed == true) ...[
              const SizedBox(width: 16),
              const Text('提示后回忆数：', style: TextStyle(fontSize: 13)),
              const SizedBox(width: 8),
              SizedBox(
                width: 50,
                child: TextField(
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(6),
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    isDense: true,
                  ),
                  onChanged: (text) => setState(() {
                    q.promptedRecallCount = int.tryParse(text) ?? 0;
                  }),
                ),
              ),
            ],
          ],
        ),
        if (q.isPromptUsed == true)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              '提示后回忆不计分，仅记录备查',
              style: TextStyle(fontSize: 12, color: Colors.grey[500]),
            ),
          ),
      ],
    );
  }

  Widget _buildIconBtn({
    required IconData icon,
    required Color color,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(30),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: isSelected ? color : Colors.transparent,
          shape: BoxShape.circle,
          border: Border.all(
            color: isSelected ? color : Colors.grey[300]!,
            width: 2,
          ),
        ),
        child: Icon(
          icon,
          color: isSelected ? Colors.white : Colors.grey[400],
          size: 24,
        ),
      ),
    );
  }

  // ==========================================
  // 9. 提交（保持你原来的样子，只新增了rawScore传参）
  // ==========================================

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

  Map<String, dynamic> getResultInterpretation(int score) {
    bool isNormal = score >= 26;
    return {
      "level": isNormal ? "认知功能正常" : "存在认知损害风险",
      "desc": isNormal ? "您的认知功能评估得分正常，表明您的注意力、记忆力、语言能力等认知领域表现良好。" : "您的认知功能评估得分低于正常范围，建议进一步进行专业的认知评估和干预。",
      "color": isNormal ? const Color(0xFF388E3C) : const Color(0xFFD32F2F),
    };
  }

  void _submitAssessment() {
    final resultInfo = getResultInterpretation(totalScore);

    final List<int> questionScores = [];
    for (var q in questions) {
      if (q.id != 5) {
        questionScores.add(q.getScore());
      }
    }

    var nowTime = base.DateUtils.dateToStr();
    String id = StringUtil.uuid();
    String name = "MoCA 认知评估";
    ReportModel reportModel = ReportModel(
        id: id,
        name: name,
        totalScore: totalScore,
        maxScore: 30,
        type: Scale.moca.toString(),
        severityLevel: resultInfo['level'],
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
                            'maxScore': reportModel.maxScore,
                            'optionMaxScore': optionMaxScore,
                            'scaleName': name,
                            'completedAt': DateTime.now().toIso8601String(),
                            'answerTimestamps': _answerTimestamps,
                            'educationYears': _educationYears,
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
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) =>
              MoCAReportPage(totalScore: totalScore, questions: questions, id: id),
        ),
      );
    }
  }

  // 判断是否所有题目已完成
  bool get _allRequiredCompleted {
    return questions.every((q) {
      // Q5 记忆题不计分，不强制完成
      if (q.id == 5) return true;
      return q.isCompleted();
    });
  }
}

// ==========================================
// 4. 报告内容组件（可嵌入其他页面）
// ==========================================
class MoCAReportContent extends StatelessWidget {
  final int totalScore;
  final int maxScore;
  final Map<String, dynamic> resultData;
  final List<int> questionScores;
  final String? id;
  final Map<int, int>? answerTimestamps;

  const MoCAReportContent({
    super.key,
    required this.totalScore,
    required this.maxScore,
    required this.resultData,
    required this.questionScores,
    this.id,
    this.answerTimestamps,
  });

  // MoCA 20 题(跳过 id=5 记忆词组) → 8 个认知域映射
  static const List<({String category, int max})> _domainMapping = [
    (category: '视空间/执行', max: 1),  // Q1 连线
    (category: '视空间/执行', max: 1),  // Q2 立方体
    (category: '视空间/执行', max: 3),  // Q3 画钟
    (category: '命名', max: 3),          // Q4 命名
    (category: '注意', max: 1),          // Q6 数字正背
    (category: '注意', max: 1),          // Q7 数字倒背
    (category: '注意', max: 1),          // Q8 字母A
    (category: '注意', max: 3),          // Q9 连续减7 (4-5 correct → 3 pts)
    (category: '语言', max: 2),          // Q10 句子复述
    (category: '语言', max: 1),          // Q11 词汇流畅性
    (category: '抽象', max: 2),          // Q12 抽象
    (category: '延迟回忆', max: 5),      // Q13 延迟回忆
    (category: '定向', max: 6),          // Q14 定向
  ];

  Map<String, ({int score, int max})> _getDomainScores() {
    Map<String, ({int score, int max})> result = {};
    for (int i = 0; i < _domainMapping.length && i < questionScores.length; i++) {
      final m = _domainMapping[i];
      final entry = result.putIfAbsent(m.category, () => (score: 0, max: 0));
      result[m.category] = (score: entry.score + questionScores[i], max: entry.max + m.max);
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final domainScores = _getDomainScores();
    final themeColor = resultData['color'] as Color? ?? Colors.deepPurple;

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
            paradigmId: 'Scales-MoCA',
            scaleName: 'MoCA',
            defaultDesc: resultData['desc'] ?? '',
            themeColor: themeColor,
          ),
        ),
        const SizedBox(height: 16),
        // MoCA 特有：认知域分项详情
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "  分项详情",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              ...domainScores.entries.map((entry) {
                final info = entry.value;
                return Card(
                  elevation: 0,
                  margin: const EdgeInsets.only(bottom: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: Colors.grey.withOpacity(0.2)),
                  ),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: themeColor.withOpacity(0.1),
                      child: Icon(Icons.analytics, color: themeColor, size: 20),
                    ),
                    title: Text(entry.key, style: const TextStyle(fontWeight: FontWeight.w600)),
                    trailing: Text(
                      "${info.score} / ${info.max} 分",
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.grey[800]),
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
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("量表说明：", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              SizedBox(height: 4),
              Text(
                "MoCA（Montreal Cognitive Assessment）是一种用于快速筛查认知功能障碍的工具，涵盖视空间/执行、命名、记忆、注意力、语言、抽象思维和定向等多个认知领域。",
                style: TextStyle(fontSize: 12, color: Colors.grey, height: 1.4),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ==========================================
// 5. 评估报告结果页
// ==========================================
class MoCAReportPage extends StatelessWidget {
  final int totalScore;
  final List<MoCAQuestion> questions;
  final String id;

  const MoCAReportPage({
    super.key,
    required this.totalScore,
    required this.questions,
    required this.id,
  });

  Map<String, dynamic> getResultInterpretation() {
    bool isNormal = totalScore >= 26;
    return {
      "level": isNormal ? "认知功能正常" : "存在认知损害风险",
      "desc": isNormal ? "您的认知功能评估得分正常，表明您的注意力、记忆力、语言能力等认知领域表现良好。" : "您的认知功能评估得分低于正常范围，建议进一步进行专业的认知评估和干预。",
      "color": isNormal ? const Color(0xFF388E3C) : const Color(0xFFD32F2F),
    };
  }

  List<int> getQuestionScores() {
    List<int> scores = [];
    for (var q in questions) {
      if (q.id != 5) {
        scores.add(q.getScore());
      }
    }
    return scores;
  }

  @override
  Widget build(BuildContext context) {
    final resultInfo = getResultInterpretation();
    final questionScores = getQuestionScores();

    return Scaffold(
      appBar: AppBar(title: const Text("评估报告"), elevation: 0),
      body: SingleChildScrollView(
        child: MoCAReportContent(
          totalScore: totalScore,
          maxScore: 30,
          resultData: resultInfo,
          questionScores: questionScores,
          id: id,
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
              backgroundColor: Colors.deepPurple,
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

// ==========================================
// 6. 自定义 UI 组件
// ==========================================

class InlineTimerWidget extends StatefulWidget {
  const InlineTimerWidget({super.key});

  @override
  State<InlineTimerWidget> createState() => _InlineTimerWidgetState();
}

class _InlineTimerWidgetState extends State<InlineTimerWidget> {
  int _seconds = 60;
  Timer? _timer;
  bool _isRunning = false;

  void _startTimer() {
    if (_isRunning) return;
    setState(() => _isRunning = true);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_seconds > 0) {
        setState(() => _seconds--);
      } else {
        _stopTimer();
      }
    });
  }

  void _stopTimer() {
    _timer?.cancel();
    setState(() => _isRunning = false);
  }

  void _resetTimer() {
    _stopTimer();
    setState(() => _seconds = 60);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: _isRunning ? Colors.red[50] : Colors.grey[100],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _isRunning ? Colors.red : Colors.grey[300]!),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.timer_outlined,
            size: 16,
            color: _isRunning ? Colors.red : Colors.black87,
          ),
          const SizedBox(width: 4),
          Container(
            constraints: const BoxConstraints(
              minWidth: 30,
            ),
            child: Center(
              child: Text(
                '$_seconds',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: _isRunning ? Colors.red : Colors.black87,
                ),
              ),
            ),
          ),
          const Text('s', style: TextStyle(fontSize: 12, color: Colors.grey)),
          const SizedBox(width: 4),
          if (!_isRunning && _seconds == 60)
            IconButton(
              icon: const Icon(Icons.play_circle_fill, color: Colors.green),
              constraints: const BoxConstraints(),
              padding: const EdgeInsets.all(2),
              iconSize: 20,
              onPressed: _startTimer,
            )
          else
            IconButton(
              icon: const Icon(Icons.refresh, color: Colors.blueGrey),
              constraints: const BoxConstraints(),
              padding: const EdgeInsets.all(2),
              iconSize: 18,
              onPressed: _resetTimer,
            ),
        ],
      ),
    );
  }
}

class CircularScoreSelector extends StatelessWidget {
  final int maxScore;
  final int? currentScore;
  final Function(int) onChanged;

  const CircularScoreSelector({
    super.key,
    required this.maxScore,
    required this.currentScore,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: List.generate(maxScore + 1, (index) {
          final isSelected = currentScore == index;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () => onChanged(index),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isSelected ? Colors.deepPurple : Colors.white,
                  border: Border.all(
                    color: isSelected ? Colors.deepPurple : Colors.grey[300]!,
                    width: isSelected ? 2 : 1,
                  ),
                ),
                child: Center(
                  child: Text(
                    '$index',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: isSelected ? Colors.white : Colors.grey[600],
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class TrailMakingTool extends StatefulWidget {
  const TrailMakingTool({super.key});

  @override
  State<TrailMakingTool> createState() => _TrailMakingToolState();
}

class _TrailMakingToolState extends State<TrailMakingTool> {
  final List<String> nodes = ['1', 'A', '2', 'B', '3', 'C', '4', 'D', '5', 'E'];
  final Random _rnd = Random();
  List<Offset> nodePositions = [];
  bool isLayoutReady = false;
  List<List<Offset>> strokes = [];
  List<Offset> currentStroke = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _generateRandomPositions(MediaQuery.of(context).size);
    });
  }

  void _generateRandomPositions(Size size) {
    final double w = size.width;
    final double h = size.height - 150;
    final double margin = 40.0;
    nodePositions.clear();

    for (int i = 0; i < nodes.length; i++) {
      int attempts = 0;
      Offset pos;
      bool overlap;
      do {
        overlap = false;
        pos = Offset(
          margin + _rnd.nextDouble() * (w - 2 * margin),
          margin + _rnd.nextDouble() * (h - 2 * margin),
        );
        for (var existing in nodePositions) {
          if ((pos - existing).distance < 80) {
            overlap = true;
            break;
          }
        }
        attempts++;
      } while (overlap && attempts < 100);
      nodePositions.add(pos);
    }
    setState(() => isLayoutReady = true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('交替连线测试'),
        actions: [
          TextButton(
            onPressed: () => setState(() {
              strokes.clear();
              currentStroke.clear();
            }),
            child: const Text('清除', style: TextStyle(color: Colors.deepPurple)),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.deepPurple,
              foregroundColor: Colors.white,
            ),
            child: const Text('完成'),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: !isLayoutReady
          ? const Center(child: CircularProgressIndicator())
          : Stack(
        children: [
          ...List.generate(nodes.length, (index) {
            return Positioned(
              left: nodePositions[index].dx - 20,
              top: nodePositions[index].dy - 20,
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.deepPurple, width: 2),
                ),
                alignment: Alignment.center,
                child: Text(
                  nodes[index],
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.deepPurple,
                  ),
                ),
              ),
            );
          }),
          Positioned.fill(
            child: GestureDetector(
              onPanStart: (d) => setState(() {
                currentStroke = [d.localPosition];
                strokes.add(currentStroke);
              }),
              onPanUpdate: (d) => setState(() {
                currentStroke.add(d.localPosition);
              }),
              child: CustomPaint(
                painter: _StrokePainter(strokes),
                size: Size.infinite,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class BaseDrawingTool extends StatefulWidget {
  final Widget? leftContent;
  final String title;
  const BaseDrawingTool({super.key, this.leftContent, required this.title});

  @override
  State<BaseDrawingTool> createState() => _BaseDrawingToolState();
}

class _BaseDrawingToolState extends State<BaseDrawingTool> {
  List<List<Offset>> strokes = [];
  List<Offset> currentStroke = [];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete, color: Colors.red),
            onPressed: () => setState(() => strokes.clear()),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.deepPurple,
              foregroundColor: Colors.white,
            ),
            child: const Text('完成'),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: Row(
        children: [
          if (widget.leftContent != null)
            Expanded(
              flex: 1,
              child: Container(
                color: Colors.grey[100],
                child: Center(child: widget.leftContent!),
              ),
            ),
          if (widget.leftContent != null) const VerticalDivider(width: 1),
          Expanded(
            flex: 2,
            child: GestureDetector(
              onPanStart: (d) => setState(() {
                currentStroke = [d.localPosition];
                strokes.add(currentStroke);
              }),
              onPanUpdate: (d) => setState(() {
                currentStroke.add(d.localPosition);
              }),
              child: CustomPaint(
                painter: _StrokePainter(strokes),
                size: Size.infinite,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StrokePainter extends CustomPainter {
  final List<List<Offset>> strokes;
  _StrokePainter(this.strokes);

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = Colors.deepPurple
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    for (var stroke in strokes) {
      if (stroke.length > 1) {
        Path path = Path();
        path.moveTo(stroke[0].dx, stroke[0].dy);
        for (int i = 1; i < stroke.length; i++) {
          path.lineTo(stroke[i].dx, stroke[i].dy);
        }
        canvas.drawPath(path, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class AnimalNamingTool extends StatelessWidget {
  const AnimalNamingTool({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('命名测试 - 请说出动物名称'),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.deepPurple,
              foregroundColor: Colors.white,
            ),
            child: const Text('完成'),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: Center(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            Expanded(
              child: _buildAnimalImage('', 'assets/images/lion.jpg'),
            ),
            Expanded(
              child: _buildAnimalImage('', 'assets/images/rhinoceros.jpg'),
            ),
            Expanded(
              child: _buildAnimalImage('', 'assets/images/camel.jpg'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAnimalImage(String name, String assetPath) {
    return Center(
      child: Container(
        width: 300,
        height: 300,
        decoration: BoxDecoration(
          color: Colors.grey[100],
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey[200]!),
        ),
        clipBehavior: Clip.hardEdge,
        child: Image.asset(
          assetPath,
          width: 300,
          height: 300,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.image_not_supported, size: 40, color: Colors.grey[400]),
              const SizedBox(height: 4),
              Text(name, style: TextStyle(color: Colors.grey[500])),
            ],
          ),
        ),
      ),
    );
  }
}

class _CubeWidget extends StatelessWidget {
  const _CubeWidget();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 100,
      height: 100,
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey[300]!),
        borderRadius: BorderRadius.circular(8),
      ),
      child: CustomPaint(
        painter: _CubePainter(),
        size: Size.infinite,
      ),
    );
  }
}

class _CubePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.black
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final centerX = size.width / 2;
    final centerY = size.height / 2;
    final halfSize = 30.0;
    final offset = 15.0;

    final points = [
      Offset(centerX - halfSize, centerY - halfSize),
      Offset(centerX + halfSize, centerY - halfSize),
      Offset(centerX + halfSize, centerY + halfSize),
      Offset(centerX - halfSize, centerY + halfSize),
      Offset(centerX - halfSize + offset, centerY - halfSize - offset),
      Offset(centerX + halfSize + offset, centerY - halfSize - offset),
      Offset(centerX + halfSize + offset, centerY + halfSize - offset),
      Offset(centerX - halfSize + offset, centerY + halfSize - offset),
    ];

    canvas.drawLine(points[0], points[1], paint);
    canvas.drawLine(points[1], points[2], paint);
    canvas.drawLine(points[2], points[3], paint);
    canvas.drawLine(points[3], points[0], paint);
    canvas.drawLine(points[0], points[4], paint);
    canvas.drawLine(points[4], points[5], paint);
    canvas.drawLine(points[5], points[1], paint);
    canvas.drawLine(points[1], points[5], paint);
    canvas.drawLine(points[5], points[6], paint);
    canvas.drawLine(points[6], points[2], paint);

    _drawDashedLine(canvas, points[4], points[7], paint);
    _drawDashedLine(canvas, points[7], points[3], paint);
    _drawDashedLine(canvas, points[6], points[7], paint);
  }

  void _drawDashedLine(Canvas canvas, Offset start, Offset end, Paint paint) {
    final path = Path()..moveTo(start.dx, start.dy)..lineTo(end.dx, end.dy);
    final metrics = path.computeMetrics(forceClosed: false);
    for (final metric in metrics) {
      double distance = 0;
      const dashLength = 6.0;
      const gapLength = 4.0;
      while (distance < metric.length) {
        final endDist = distance + dashLength;
        final segment = metric.extractPath(distance, endDist > metric.length ? metric.length : endDist);
        canvas.drawPath(segment, paint);
        distance = endDist + gapLength;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
