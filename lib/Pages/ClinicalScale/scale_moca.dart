import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:epstudio_base_flutter/epstudio_base_flutter.dart' as base;
import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:math';
import 'package:cognitive_psychological_assessment_system/Common/Algorithms/paradigm_analyzer.dart';
import 'package:cognitive_psychological_assessment_system/Model/report_model.dart';

const int optionMaxScore = 5;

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
  boolean, // 钩/叉
  subTasks, // 子任务 (画钟)
  scoreSelector, // 圆形数字评分 (0,1,2,3...)
  wordSelection, // 特殊题型：词语组选择
}

class MoCAQuestion {
  final int id;
  final String category;
  final String title;
  String? description;
  final QType type;

  // 逻辑控制
  final int maxScale;
  final List<String>? subTaskLabels;

  // 工具与特殊显示
  final Widget Function(BuildContext)? toolBuilder;
  final String? toolLabel; // 按钮上显示的文字
  final bool showInlineTimer;

  // 状态保存
  bool? boolResult;
  Map<int, bool> subTaskResults = {};
  int? selectedScore;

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

  // 计算得分逻辑
  int getScore() {
    if (type == QType.boolean) return (boolResult == true) ? 1 : 0;
    if (type == QType.subTasks) {
      int s = 0;
      subTaskResults.forEach((k, v) => s += (v ? 1 : 0));
      return s;
    }
    if (type == QType.scoreSelector) {
      int val = selectedScore ?? 0;
      if (title.contains("连续减7")) {
        // 特殊计分逻辑
        if (val >= 4) return 3;
        if (val >= 2) return 2;
        if (val == 1) return 1;
        return 0;
      }
      return val;
    }
    return 0;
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
  late List<MoCAQuestion> questions;

  // 答题记录
  final Map<int, int> _answers = {}; // 记录每道题的选项index
  final Map<int, int> _answerTimestamps = {}; // 记录每道题的答题时间戳

  // 词语组数据
  final List<List<String>> _wordGroupOptions = [
    ["面孔", "天鹅绒", "教堂", "菊花", "红色"],
    ["手", "丝绸", "学校", "玫瑰", "蓝色"],
    ["骆驼", "吉他", "寡妇", "便士", "橘色"],
  ];
  final List<String> _fullWordLists = [
    "面孔、天鹅绒、教堂、菊花、红色",
    "手、丝绸、学校、玫瑰、蓝色",
    "骆驼、吉他、寡妇、便士、橘色",
  ];

  int _selectedGroupIndex = 0;

  @override
  void initState() {
    super.initState();
    _initQuestions();
  }

  void _updateWordGroup(int index) {
    setState(() {
      _selectedGroupIndex = index;
      _initQuestions();
    });
  }

  void _initQuestions() {
    String currentWords = _fullWordLists[_selectedGroupIndex];

    questions = [
      // 1. 连线
      MoCAQuestion(
        id: 1,
        category: "视空间/执行",
        title: "请按顺序用线连接",
        description: "1–A–2–B–3–C–4–D–5",
        toolLabel: "打开连线板 (患者操作)",
        toolBuilder: (ctx) => const TrailMakingTool(),
      ),
      // 2. 立方体
      MoCAQuestion(
        id: 2,
        category: "视空间/执行",
        title: "请照着这个图形，在下面空白处画一个一模一样的",
        toolLabel: "打开画板",
        toolBuilder: (ctx) => const BaseDrawingTool(
          title: "请画一个和左侧的图片中一样的图形",
          leftContent: _CubeWidget(),
        ),
      ),
      // 3. 画钟
      MoCAQuestion(
        id: 3,
        category: "视空间/执行",
        title: "请您画一个钟表，标出所有数字，并画出指针，显示时间为 11点10分",
        type: QType.subTasks,
        subTaskLabels: ["轮廓完整", "数字正确", "指针正确"],
        toolLabel: "打开画板",
        toolBuilder: (ctx) => const BaseDrawingTool(
          title: "画钟",
          leftContent: null,
        ),
      ),
      // 4. 命名
      MoCAQuestion(
        id: 4,
        category: "命名",
        title: "请说出这些动物的名称",
        type: QType.scoreSelector,
        maxScale: 3,
        toolLabel: "查看图片",
        toolBuilder: (ctx) => const AnimalNamingTool(),
      ),
      // 5. 立即回忆
      MoCAQuestion(
        id: 5,
        category: "记忆",
        title: "我会读五个词，请您仔细听，稍后要您回忆。我说完后，请您重复一遍",
        type: QType.wordSelection,
        description: "请选择一组词语告知受测者，记录第一遍做对数。",
      ),
      // 6-8. 注意力
      MoCAQuestion(
        id: 6,
        category: "注意",
        title: "请听数字，我念完后请您重复",
        description: "2 - 1 - 8 - 5 - 4",
      ),
      MoCAQuestion(
        id: 7,
        category: "注意",
        title: "请听数字，我念完后请您倒序重复",
        description: "7 - 4 - 2",
      ),
      MoCAQuestion(
        id: 8,
        category: "注意",
        title: "我会读一串字母，每当听到‘A’时，请您拍一下手",
        description: "F B A C M N A A J K L B O P D A，错误 ≤ 2 个通过",
      ),
      // 9. 连续减 7
      MoCAQuestion(
        id: 9,
        category: "注意",
        title: "从100开始，每次减7，连续做五次",
        description: "93, 86, 79, 72, 65\n请选择算对的【个数】 (系统自动转为分数)",
        type: QType.scoreSelector,
        maxScale: 5,
      ),
      // 10. 句子复述
      MoCAQuestion(
        id: 10,
        category: "语言",
        title: "请跟我重复这句话：‘四十四只石狮子是死的",
        toolLabel: "查看句子",
        toolBuilder: (ctx) => const SentenceTool(),
      ),
      // 11. 词汇流畅性
      MoCAQuestion(
        id: 11,
        category: "语言",
        title: "请说出尽可能多的动物的名称",
        showInlineTimer: true,
        description: "请点击右侧按钮开始计时，记录说出的动物名称数量，1分钟内多于10个算合格。",
      ),
      // 12-13. 抽象
      MoCAQuestion(
        id: 12,
        category: "抽象",
        title: "‘火车’和‘自行车’有什么相同的地方？",
        showInlineTimer: false,
        description: "正确回答如“都是交通工具”、“都能载人”、“都有轮子”",
      ),
      MoCAQuestion(
        id: 13,
        category: "抽象",
        title: "抽象 (手表-尺子)",
        showInlineTimer: false,
        description: "正确回答如“都是用来测量的”、“都是工具”",
      ),
      // 14. 延迟回忆
      MoCAQuestion(
        id: 14,
        category: "延迟回忆",
        title: "刚才我让您记了五个词，现在请尽量回忆，说出那些词",
        description: "请回忆刚才学习的词语，内容如下：\n$currentWords",
        type: QType.scoreSelector,
        maxScale: 5,
      ),
      // 15-20. 定向
      MoCAQuestion(id: 15, category: "定向", title: "今天是几号?"),
      MoCAQuestion(id: 16, category: "定向", title: "这个月是几月?"),
      MoCAQuestion(id: 17, category: "定向", title: "今年是哪一年?"),
      MoCAQuestion(id: 18, category: "定向", title: "今天是星期几?"),
      MoCAQuestion(id: 19, category: "定向", title: "这是什么地方?"),
      MoCAQuestion(id: 20, category: "定向", title: "我们在哪个城市?"),
    ];
  }

  int get totalScore {
    int s = 0;
    for (var q in questions) {
      if (q.id != 5) s += q.getScore();
    }
    return s > 30 ? 30 : s;
  }

  int get _completedQuestions {
    int count = 0;
    for (var q in questions) {
      bool isCompleted = false;
      switch (q.type) {
        case QType.boolean:
          isCompleted = q.boolResult != null;
          break;
        case QType.subTasks:
          isCompleted = q.subTaskResults.isNotEmpty;
          break;
        case QType.scoreSelector:
          isCompleted = q.selectedScore != null;
          break;
        case QType.wordSelection:
        // 词语组选择题型，这里假设选择了词语组就算完成
          isCompleted = true;
          break;
      }
      if (isCompleted) count++;
    }
    return count;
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

  Map<String, dynamic> getResultInterpretation(int score) {
    bool isNormal = score >= 26;
    return {
      "text": isNormal ? "认知功能正常" : "存在认知损害风险",
      "desc": isNormal ? "您的认知功能评估得分正常，表明您的注意力、记忆力、语言能力等认知领域表现良好。" : "您的认知功能评估得分低于正常范围，建议进一步进行专业的认知评估和干预。",
      "color": isNormal ? const Color(0xFF388E3C) : const Color(0xFFD32F2F),
    };
  }

  // >>>>>> 修改点：跳转到报告页 <<<<<<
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

  @override
  Widget build(BuildContext context) {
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
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            color: Colors.white,
            child: const Text(
              "请根据患者的实际表现进行评估，确保评估环境安静舒适。",
              style: TextStyle(color: Colors.grey, height: 1.5),
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: questions.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (ctx, index) {
                final q = questions[index];
                if (q.type == QType.wordSelection) {
                  return _buildWordSelectionCard(q);
                }
                return _buildStandardCard(q);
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
                  "进度: ${_completedQuestions}/${questions.length}",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: _completedQuestions == questions.length ? primaryColor : Colors.grey,
                  ),
                ),
                const SizedBox(height: 4),
                SizedBox(
                  width: 100,
                  height: 4,
                  child: LinearProgressIndicator(
                    value: _completedQuestions / questions.length,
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

  Widget _buildStandardCard(MoCAQuestion q) {
    bool hasToolButton = q.toolBuilder != null;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "${q.id}.",
                style: TextStyle(
                  color: Colors.grey[500],
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      q.category,
                      style: const TextStyle(
                        fontSize: 10,
                        color: Colors.deepPurple,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      q.title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (q.description != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          q.description!,
                          style: TextStyle(
                            fontSize: 13,
                            color: q.id == 14
                                ? Colors.blue[800]
                                : Colors.grey[600],
                            height: 1.3,
                            fontWeight: q.id == 14
                                ? FontWeight.w500
                                : FontWeight.normal,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (q.showInlineTimer)
                const InlineTimerWidget()
              else if (hasToolButton)
                IconButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (c) => q.toolBuilder!(c)),
                  ),
                  icon: const Icon(Icons.open_in_new),
                  color: Colors.deepPurple,
                  tooltip: q.toolLabel ?? "打开辅助工具",
                ),
            ],
          ),

          if (hasToolButton && (q.id == 1 || q.id == 2 || q.id == 3))
            Container(
              margin: const EdgeInsets.only(top: 12),
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (c) => q.toolBuilder!(c)),
                ),
                icon: const Icon(
                  Icons.touch_app,
                  color: Colors.deepPurple,
                ),
                label: Text(q.toolLabel ?? "打开辅助工具"),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.deepPurple,
                  side: BorderSide(
                    color: Colors.deepPurple.withOpacity(0.5),
                  ),
                ),
              ),
            ),

          const Divider(height: 24, thickness: 0.5),

          if (q.type == QType.boolean) _buildCheckCrossActions(q),

          if (q.type == QType.scoreSelector)
            CircularScoreSelector(
              maxScore: q.maxScale,
              currentScore: q.selectedScore,
              onChanged: (val) => setState(() => q.selectedScore = val),
            ),

          if (q.type == QType.subTasks) _buildSubTasks(q),
        ],
      ),
    );
  }

  Widget _buildCheckCrossActions(MoCAQuestion q) {
    final isWrong = q.boolResult == false;
    final isRight = q.boolResult == true;

    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        const Text(
          "评分:",
          style: TextStyle(
            color: Colors.grey,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(width: 16),
        _buildIconBtn(
          icon: Icons.close,
          color: Colors.red,
          isSelected: isWrong,
          onTap: () => setState(() => q.boolResult = isWrong ? null : false),
        ),
        const SizedBox(width: 20),
        _buildIconBtn(
          icon: Icons.check,
          color: Colors.deepPurple,
          isSelected: isRight,
          onTap: () => setState(() => q.boolResult = isRight ? null : true),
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
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: isSelected ? color : Colors.white,
          shape: BoxShape.circle,
          border: Border.all(
            color: isSelected ? color : Colors.grey[300]!,
            width: 2,
          ),
        ),
        child: Icon(
          icon,
          color: isSelected ? Colors.white : Colors.grey[400],
          size: 26,
        ),
      ),
    );
  }

  Widget _buildSubTasks(MoCAQuestion q) {
    return Column(
      children: List.generate(q.subTaskLabels!.length, (index) {
        return CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(q.subTaskLabels![index]),
          value: q.subTaskResults[index] ?? false,
          activeColor: Colors.deepPurple,
          onChanged: (v) => setState(() => q.subTaskResults[index] = v!),
        );
      }),
    );
  }

  Widget _buildWordSelectionCard(MoCAQuestion q) {
    const primaryColor = Colors.deepPurple;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "${q.id}. ${q.category}",
            style: TextStyle(
              color: Colors.grey[500],
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            q.title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Text(q.description!, style: const TextStyle(fontSize: 14)),
          const SizedBox(height: 16),

          SegmentedGroupSelector(
            options: _wordGroupOptions,
            selectedIndex: _selectedGroupIndex,
            onChanged: _updateWordGroup, // 关键：更新选择后，触发词表更新
            activeColor: primaryColor,
          ),
          if (q.toolBuilder != null)
            const SizedBox(height: 20),
          if (q.toolBuilder != null)
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.visibility),
                label: Text(q.toolLabel ?? "显示词表"),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (c) => q.toolBuilder!(c)),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ==========================================
// 4. 报告内容组件（可嵌入其他页面）
// ==========================================
class MoCAReportContent extends StatefulWidget {
  final int totalScore;
  final int maxScore;
  final Map<String, dynamic> resultData;
  final List<int> questionScores;
  final List<String> categoryLabels;
  final String? id;

  const MoCAReportContent({
    super.key,
    required this.totalScore,
    required this.maxScore,
    required this.resultData,
    required this.questionScores,
    required this.categoryLabels,
    this.id,
  });

  @override
  State<MoCAReportContent> createState() => _MoCAReportContentState();
}

class _MoCAReportContentState extends State<MoCAReportContent> {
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
        paradigmId: 'Scales-MoCA',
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

  @override
  Widget build(BuildContext context) {
    final Color themeColor = widget.resultData['color'] ?? Colors.deepPurple;
    final bool isNormal = widget.totalScore >= 26;

    // 计算各分类得分
    Map<String, int> categoryScores = {};
    List<String> categories = ["视空间/执行", "命名", "记忆", "注意", "语言", "抽象", "延迟回忆", "定向"];
    int qIndex = 0;
    for (int i = 0; i < categories.length; i++) {
      String cat = categories[i];
      categoryScores[cat] = widget.questionScores[qIndex++] ?? 0;
    }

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
                blurRadius: 10,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            children: [
              const Text(
                "总评分",
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
              const SizedBox(height: 16),
              Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 120,
                    height: 120,
                    child: CircularProgressIndicator(
                      value: widget.totalScore / widget.maxScore,
                      strokeWidth: 10,
                      backgroundColor: Colors.grey[200],
                      valueColor: AlwaysStoppedAnimation<Color>(themeColor),
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        "${widget.totalScore}",
                        style: TextStyle(
                          fontSize: 36,
                          fontWeight: FontWeight.bold,
                          color: themeColor,
                        ),
                      ),
                      Text(
                        "/ ${widget.maxScore}",
                        style: const TextStyle(fontSize: 14, color: Colors.grey),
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
              const SizedBox(height: 8),
              Text(
                isNormal ? "得分 ≥ 26 分" : "得分 < 26 分 (提示需进一步检查)",
                style: TextStyle(color: Colors.grey[500], fontSize: 12),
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
                "  分项详情",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              ...categoryScores.entries.map((entry) {
                return Card(
                  elevation: 0,
                  margin: const EdgeInsets.only(bottom: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: Colors.grey.withOpacity(0.2)),
                  ),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Colors.deepPurple.withOpacity(0.1),
                      child: Icon(
                        Icons.analytics,
                        color: Colors.deepPurple,
                        size: 20,
                      ),
                    ),
                    title: Text(
                      entry.key,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    trailing: Text(
                      "${entry.value} 分",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey[800],
                      ),
                    ),
                  ),
                );
              }),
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
                      "MoCA（Montreal Cognitive Assessment）是一种用于快速筛查认知功能障碍的工具，涵盖视空间/执行、命名、记忆、注意力、语言、抽象思维和定向等多个认知领域。",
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
      "text": isNormal ? "认知功能正常" : "存在认知损害风险",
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
          categoryLabels: ["视空间/执行", "命名", "记忆", "注意", "语言", "抽象", "延迟回忆", "定向"],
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
// 6. 自定义 UI 组件 (保持不变)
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
            size: 18,
            color: _isRunning ? Colors.red : Colors.black87,
          ),
          const SizedBox(width: 6),
          Text(
            "$_seconds s",
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: _isRunning ? Colors.red : Colors.black87,
            ),
          ),
          const SizedBox(width: 4),
          if (!_isRunning && _seconds == 60)
            IconButton(
              icon: const Icon(Icons.play_circle_fill, color: Colors.green),
              constraints: const BoxConstraints(),
              padding: const EdgeInsets.all(4),
              onPressed: _startTimer,
            )
          else
            IconButton(
              icon: const Icon(Icons.refresh, color: Colors.blueGrey),
              constraints: const BoxConstraints(),
              padding: const EdgeInsets.all(4),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "得分:",
          style: TextStyle(
            color: Colors.grey,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 42,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: maxScore + 1,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final isSelected = currentScore == index;
              return GestureDetector(
                onTap: () => onChanged(index),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isSelected
                        ? Colors.deepPurple
                        : Colors.white,
                    border: Border.all(
                      color: isSelected
                          ? Colors.deepPurple
                          : Colors.grey[300]!,
                      width: 1,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      "$index",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: isSelected ? Colors.white : Colors.grey[600],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class SegmentedGroupSelector extends StatelessWidget {
  final List<List<String>> options;
  final int selectedIndex;
  final Function(int) onChanged;
  final Color activeColor;

  const SegmentedGroupSelector({
    super.key,
    required this.options,
    required this.selectedIndex,
    required this.onChanged,
    required this.activeColor,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: List.generate(options.length, (index) {
          final isSelected = selectedIndex == index;
          return Padding(
            padding: const EdgeInsets.only(right: 12),
            child: InkWell(
              onTap: () => onChanged(index),
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: isSelected ? activeColor.withOpacity(0.1) : Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isSelected ? activeColor : Colors.grey[300]!,
                    width: isSelected ? 1.5 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    if (isSelected)
                      Icon(Icons.check, size: 16, color: activeColor),
                    if (isSelected) const SizedBox(width: 8),
                    Text(
                      options[index].join(" "),
                      style: TextStyle(
                        color: isSelected ? activeColor : Colors.black87,
                        fontWeight: isSelected
                            ? FontWeight.w600
                            : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

// ==========================================
// 6. 辅助工具 (Q1 连线板 / 画图 等)
// ==========================================

class TrailMakingTool extends StatefulWidget {
  const TrailMakingTool({super.key});

  @override
  State<TrailMakingTool> createState() => _TrailMakingToolState();
}

class _TrailMakingToolState extends State<TrailMakingTool> {
  final List<String> nodes = ["1", "A", "2", "B", "3", "C", "4", "D", "5", "E"];
  final Random _rnd = Random();
  List<Offset> nodePositions = [];
  bool isLayoutReady = false;
  List<List<Offset>> strokes = [];
  List<Offset> currentStroke = [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!isLayoutReady) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _generateRandomPositions(MediaQuery.of(context).size);
      });
    }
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
        title: const Text(""),
        actions: [
          TextButton(
            onPressed: () => setState(() {
              strokes.clear();
              currentStroke.clear();
            }),
            child: const Text("重画", style: TextStyle(color: Colors.deepPurple)),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.deepPurple,
              foregroundColor: Colors.white,
            ),
            child: const Text("完成"),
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
                  border: Border.all(color: Colors.black87),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black12,
                      blurRadius: 2,
                      offset: Offset(1, 1),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: Text(
                  nodes[index],
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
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
                painter: BoardPainter(strokes),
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
              onPanUpdate: (d) =>
                  setState(() => currentStroke.add(d.localPosition)),
              child: CustomPaint(
                painter: BoardPainter(strokes),
                size: Size.infinite,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class BoardPainter extends CustomPainter {
  final List<List<Offset>> s;
  BoardPainter(this.s);
  @override
  void paint(Canvas c, Size z) {
    Paint p = Paint()
      ..color = Colors.blue[800]!
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    ;
    for (var l in s) {
      if (l.length > 1) {
        Path path = Path();
        path.moveTo(l[0].dx, l[0].dy);
        for (int i = 1; i < l.length; i++) path.lineTo(l[i].dx, l[i].dy);
        c.drawPath(path, p);
      }
    }
  }

  @override
  bool shouldRepaint(old) => true;
}

class AnimalNamingTool extends StatelessWidget {
  const AnimalNamingTool({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("命名测试")),
      body: Center(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            Column(
              children: [
                Container(
                  width: 150,
                  height: 150,
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Center(
                    child: Image.asset(
                      "assets/images/lion.jpg",
                      width: 140,
                      height: 140,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        print('Failed to load lion.jpg: $error');
                        return Text('图片加载失败', style: TextStyle(fontSize: 12));
                      },
                    ),
                  ),
                ),
                SizedBox(height: 8),
                // Text("狮子"),
              ],
            ),
            Column(
              children: [
                Container(
                  width: 150,
                  height: 150,
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Center(
                    child: Image.asset(
                      "assets/images/camel.jpg",
                      width: 140,
                      height: 140,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        print('Failed to load camel.jpg: $error');
                        return const Text('图片加载失败', style: TextStyle(fontSize: 12));
                      },
                    ),
                  ),
                ),
                SizedBox(height: 8),
                // Text("骆驼"),
              ],
            ),
            Column(
              children: [
                Container(
                  width: 150,
                  height: 150,
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Center(
                    child: Image.asset(
                      "assets/images/tiger.jpg",
                      width: 140,
                      height: 140,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        print('Failed to load tiger.jpg: $error');
                        return Text('图片加载失败', style: TextStyle(fontSize: 12));
                      },
                    ),
                  ),
                ),
                SizedBox(height: 8),
                // Text("老虎"),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class SentenceTool extends StatelessWidget {
  const SentenceTool({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: const Center(
        child: Text("狗在房间里的时候，猫总是躲在沙发下面。", style: TextStyle(fontSize: 24)),
      ),
    );
  }
}

class WordReadingTool extends StatelessWidget {
  final String text;
  const WordReadingTool({super.key, required this.text});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("词语学习")),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(30),
          child: Text(
            text,
            style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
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
      width: 80,
      height: 80,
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
    final cubeSize = 60.0;
    final halfSize = cubeSize / 2;
    final offset = cubeSize * 0.25;

    // 定义立方体的8个顶点
    final points = [
      // 前面
      Offset(centerX - halfSize, centerY - halfSize),     // 左上
      Offset(centerX + halfSize, centerY - halfSize),     // 右上
      Offset(centerX + halfSize, centerY + halfSize),     // 右下
      Offset(centerX - halfSize, centerY + halfSize),     // 左下
      // 后面
      Offset(centerX - halfSize + offset, centerY - halfSize - offset), // 左上
      Offset(centerX + halfSize + offset, centerY - halfSize - offset), // 右上
      Offset(centerX + halfSize + offset, centerY + halfSize - offset), // 右下
      Offset(centerX - halfSize + offset, centerY + halfSize - offset), // 左下
    ];

    // 绘制前面（实线）
    canvas.drawLine(points[0], points[1], paint); // 前面上边
    canvas.drawLine(points[1], points[2], paint); // 前面右边
    canvas.drawLine(points[2], points[3], paint); // 前面下边
    canvas.drawLine(points[3], points[0], paint); // 前面左边

    // 绘制上面（实线）
    canvas.drawLine(points[0], points[4], paint); // 上面左边
    canvas.drawLine(points[4], points[5], paint); // 上面后边
    canvas.drawLine(points[5], points[1], paint); // 上面右边

    // 绘制右面（实线）
    canvas.drawLine(points[1], points[5], paint); // 右面上边
    canvas.drawLine(points[5], points[6], paint); // 右面后边
    canvas.drawLine(points[6], points[2], paint); // 右面下边

    // 绘制被遮挡的线（虚线）
    _drawDashedLine(canvas, points[4], points[7], paint); // 后面左边（被遮挡）
    _drawDashedLine(canvas, points[7], points[3], paint); // 左边下边（被遮挡）
    _drawDashedLine(canvas, points[6], points[7], paint); // 后面下边（被遮挡）
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return false;
  }

  void _drawDashedLine(Canvas canvas, Offset start, Offset end, Paint paint) {
    final path = Path()..moveTo(start.dx, start.dy)..lineTo(end.dx, end.dy);
    final pathMetrics = path.computeMetrics(forceClosed: false);
    for (final metric in pathMetrics) {
      double distance = 0.0;
      const dashLength = 5.0;
      const gapLength = 3.0;
      while (distance < metric.length) {
        final endDistance = distance + dashLength;
        final segmentPath = metric.extractPath(distance, endDistance > metric.length ? metric.length : endDistance);
        canvas.drawPath(segmentPath, paint);
        distance = endDistance + gapLength;
      }
    }
  }
}
