import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:epstudio_base_flutter/epstudio_base_flutter.dart' as base;
import 'package:flutter/material.dart';

import '../../Common/Algorithms/eeg_analyzer.dart';
import '../../Common/Algorithms/paradigm_analyzer.dart';
import '../../Model/report_model.dart';
import '../../main.dart';
import 'Components/CommonChartsGroup/common_charts_group.dart';

void main() {
  runApp(const MChatApp());
}

// ==========================================
// 1. 应用基础配置
// ==========================================
class MChatApp extends StatelessWidget {
  const MChatApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'M-CHAT-R 筛查',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF5F7FA), // 统一浅灰背景
        primaryColor: Colors.pink[300], // Pink 色调
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.pink[300]!,
          background: const Color(0xFFF5F7FA),
          surface: Colors.white,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          centerTitle: true,
          elevation: 0,
          titleTextStyle: TextStyle(color: Colors.black87, fontSize: 18, fontWeight: FontWeight.bold),
          iconTheme: IconThemeData(color: Colors.black87),
        ),
      ),
      home: const MChatAssessmentPage(),
    );
  }
}

// ==========================================
// 2. 数据模型 (M-CHAT-R)
// ==========================================

class MChatItem {
  final String text;
  final String? description;
  // 风险判定逻辑：大多数题选No是风险，但2,5,12选Yes是风险
  final bool isRiskIfYes;

  const MChatItem({
    required this.text,
    this.description,
    this.isRiskIfYes = false, // 默认为 "No" 是风险
  });
}

// ==========================================
// 3. 题目数据源
// ==========================================
const List<MChatItem> mChatQuestions = [
  MChatItem(text: "如果您指着房间另一头的东西，您的孩子会看它吗？", description: "例如：指着玩具或动物"),
  MChatItem(text: "您曾经怀疑过您的孩子听力有问题吗？", isRiskIfYes: true), // 反向
  MChatItem(text: "您的孩子会玩“假装”游戏吗？", description: "例如：假装打电话，喂娃娃吃东西"),
  MChatItem(text: "您的孩子喜欢爬上爬下吗？", description: "例如：爬家具、游乐场设施"),
  MChatItem(text: "您的孩子会在眼睛附近做一些奇怪的手指动作吗？", isRiskIfYes: true), // 反向
  MChatItem(text: "如果您指着某个东西，您的孩子会用手指指着它吗？", description: "为了表示想要某个东西"),
  MChatItem(text: "如果为了引起您的注意，您的孩子会指着某个有趣的东西吗？", description: "例如：指着飞机给你看"),
  MChatItem(text: "您的孩子对其他的孩子感兴趣吗？"),
  MChatItem(text: "您的孩子会把东西拿给您看吗？", description: "不是寻求帮助，只是分享"),
  MChatItem(text: "当您叫您孩子的名字时，他/她会有反应吗？"),
  MChatItem(text: "当您对着孩子笑的时候，他/她会对着您笑吗？"),
  MChatItem(text: "您的孩子会对日常噪音感到不安吗？", description: "例如：吸尘器、大声音乐", isRiskIfYes: true), // 反向
  MChatItem(text: "您的孩子会走路吗？"),
  MChatItem(text: "当您说话或做手势时，您的孩子会看着您的眼睛吗？"),
  MChatItem(text: "您的孩子会模仿您做的事情吗？", description: "例如：再见、鼓掌"),
  MChatItem(text: "如果您转头看某个东西，您的孩子会转过头来看您在看什么吗？"),
  MChatItem(text: "您的孩子会试图让您看他/她正在做的事情吗？", description: "例如：说“看我”"),
  MChatItem(text: "当您告诉孩子做某事时，如果不做手势他能理解吗？", description: "例如：“把书放在椅子上”"),
  MChatItem(text: "如果发生新鲜事，您的孩子会看您的脸来观察您的反应吗？"),
  MChatItem(text: "您的孩子喜欢动个不停吗？"),
];

int optionMaxScore = 1;

// ==========================================
// 4. 主测评页面
// ==========================================
class MChatAssessmentPage extends StatefulWidget {
  final bool isInComboMode;
  final Function(Map<String, dynamic>)? onCompleted;
  const MChatAssessmentPage({super.key, this.isInComboMode = false, this.onCompleted});

  @override
  State<MChatAssessmentPage> createState() => _MChatAssessmentPageState();
}

class _MChatAssessmentPageState extends State<MChatAssessmentPage> {
  final Map<int, int> _answers = {};
  final Map<int, int> _answerTimestamps = {};  // 记录每道题的答题时间戳
  final ScrollController _scrollController = ScrollController();

  int get totalScore => _answers.values.fold(0, (sum, score) => sum + score);
  bool get isComplete => _answers.length == mChatQuestions.length;

  int get riskScore {
    int score = 0;
    _answers.forEach((index, answer) {
      final item = mChatQuestions[index];
      if (item.isRiskIfYes && answer == 1) {
        score++;
      } else if (!item.isRiskIfYes && answer == 0) {
        score++;
      }
    });
    return score;
  }

  double get progress => mChatQuestions.isEmpty ? 0 : _answers.length / mChatQuestions.length;

  Map<String, dynamic> getResultInterpretation(int score) {
    if (score <= 2) {
      return {
        "level": "低风险",
        "color": Colors.green,
        "desc": "筛查通过。您的孩子目前未表现出明显的自闭症谱系特征。建议继续保持观察和互动，如有任何疑虑随时咨询专业人士。"
      };
    }
    if (score <= 7) {
      return {
        "level": "中等风险",
        "color": Colors.orange,
        "desc": "建议进行随访面谈(Follow-up)。您的孩子表现出一些需要关注的行为特征。我们建议在未来1-3个月内进行复查，或咨询发育行为儿科医生进行进一步评估。"
      };
    }
    return {
      "level": "高风险",
      "color": Colors.red,
      "desc": "建议立即转诊进行诊断评估。您的孩子表现出较多的自闭症谱系相关特征。强烈建议尽快联系专业机构进行全面的诊断评估，早期干预对改善预后至关重要。",
    };
  }

  void _submit() {
    final resultData = getResultInterpretation(totalScore);

    // 提取题目得分数据
    final List<int> questionScores = [];
    for (int i = 0; i < mChatQuestions.length; i++) {
      questionScores.add(_answers[i] ?? 0);
    }

    var nowTime = base.DateUtils.dateToStr();
    String id = StringUtil.uuid();
    String name = "M-CHAT 婴幼儿孤独症筛查";
    Map map = scaleItems.where((element) => element["title"] == "M-CHAT").first;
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
                      onPressed: () { Navigator.of(context).pop(); if (widget.onCompleted != null) {
                        print('=== M-CHAT提交 ===');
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
                          'color': reportModel.color,
                          'maxScore': 27,
                          'optionMaxScore': optionMaxScore,
                          'scaleName': name,
                          'completedAt': DateTime.now().toIso8601String(),
                          'answerTimestamps': Map.from(_answerTimestamps),
                        });
                      } else { Navigator.of(context).pop(true); } },
                      style: FilledButton.styleFrom(backgroundColor: Colors.pink, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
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
      Map<String, dynamic> resultData = {
        'desc': reportModel.desc,
        'level': reportModel.severityLevel,
        'color': reportModel.color,
      };

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => MChatReportPage(
            totalScore: totalScore,
            maxScore: 27,
            resultData: resultData,
            questionScores: questionScores,
            id: id,
            answerTimestamps: Map.from(_answerTimestamps),
          ),
        ),
      );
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
    Color? primaryColor = Colors.pink[300];

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: primaryColor!.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(Icons.child_friendly, color: primaryColor),
            ),
            const SizedBox(width: 12),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'M-CHAT-R 评估',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                Text(
                  'Modified Checklist for Autism in Toddlers',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
          ],
        ),
        automaticallyImplyLeading: false,
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            color: Colors.white,
            child: const Text(
              "请根据孩子的实际表现回答以下问题，确保评估结果的准确性。",
              style: TextStyle(color: Colors.grey, height: 1.5),
            ),
          ),
          Expanded(
            child: ListView.separated(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: mChatQuestions.length,
              separatorBuilder: (ctx, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                return MChatCompactCard(
                  index: index,
                  item: mChatQuestions[index],
                  answer: _answers[index],
                  activeColor: primaryColor,
                  onAnswer: (val) => setState(() {
                    _answers[index] = val;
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
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "进度: ${_answers.length}/${mChatQuestions.length}",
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
                    value: progress,
                    backgroundColor: Colors.grey[200],
                    valueColor: AlwaysStoppedAnimation<Color>(primaryColor),
                    borderRadius: BorderRadius.circular(2),
                  ),
                )
              ],
            ),
            const Spacer(),
            ElevatedButton(
              onPressed: _answers.length == mChatQuestions.length ? _submit : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                disabledBackgroundColor: Colors.grey[300],
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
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
// 5. 核心修改：紧凑型题目卡片 (参考 MMSE 截图)
// ==========================================
class MChatCompactCard extends StatelessWidget {
  final int index;
  final MChatItem item;
  final int? answer; // 1=是(Check), 0=否(Close)
  final Color activeColor;
  final Function(int) onAnswer;

  const MChatCompactCard({
    super.key,
    required this.index,
    required this.item,
    required this.answer,
    required this.activeColor,
    required this.onAnswer,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        // 淡淡的阴影，增加层次感
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2))],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center, // 垂直居中
        children: [
          // 1. 题号
          Text(
            "${index + 1}.",
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.grey[500]),
          ),
          const SizedBox(width: 12),

          // 2. 题目文本区 (自适应宽度)
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min, // 包裹内容
              children: [
                Text(
                  item.text,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.black87),
                ),
                // 如果有描述，显示在下方，字体稍小
                if (item.description != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      item.description!,
                      style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(width: 12),

          // 3. 右侧按钮区 (仿照 MMSE 截图)
          // 左边是 X (否)，右边是 √ (是)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // "否" 按钮 (False)
              _buildSquareBtn(
                value: 0,
                icon: Icons.close,
                // 选中时给一点红色提示，未选中灰色
                activeBgColor: Colors.grey[700]!,
              ),
              const SizedBox(width: 12),
              // "是" 按钮 (True)
              _buildSquareBtn(
                value: 1,
                icon: Icons.check,
                // 选中时使用主题色 (Pink)
                activeBgColor: activeColor,
              ),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildSquareBtn({required int value, required IconData icon, required Color activeBgColor}) {
    final isSelected = answer == value;

    return GestureDetector(
      onTap: () => onAnswer(value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 48, // 固定宽度，确保正方形
        height: 48,
        decoration: BoxDecoration(
          color: isSelected ? activeBgColor : Colors.grey[100],
          borderRadius: BorderRadius.circular(8), // 方形圆角
          border: Border.all(
            color: isSelected ? activeBgColor : Colors.grey[300]!,
            width: 1,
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
}

// ==========================================
// 6. 报告内容组件（可嵌入其他页面）
// ==========================================
class MCHATRReportContent extends StatefulWidget {
  final int totalScore;
  final int maxScore;
  final Map<String, dynamic> resultData;
  final List<int> questionScores;
  final String id;
  final Map<int, int>? answerTimestamps;  // 答题时间戳（可选）

  const MCHATRReportContent({
    super.key,
    required this.totalScore,
    required this.maxScore,
    required this.resultData,
    required this.questionScores,
    required this.id,
    this.answerTimestamps,  // 可选参数
  });

  @override
  State<MCHATRReportContent> createState() => _MCHATRReportContentState();
}

class _MCHATRReportContentState extends State<MCHATRReportContent> {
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
        paradigmId: 'Scales-MCHATR',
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
      print('=== M-CHAT量表报告 answerTimestamps 为空，跳过算法分析 ===');
      return;
    }

    print('=== M-CHAT量表报告 初始化算法分析 ===');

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

      SDKLogger.instance.i('=== M-CHAT 开始调用 calculateEEG ===');
      StroopEEGResult result = await EEGAnalyzer().calculateEEG(recordId, trials);
      SDKLogger.instance.i('=== M-CHAT calculateEEG 调用完成 ===');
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
      print('M-CHAT EEG分析失败: $e');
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

        CommonChartsGroup(
          score: widget.totalScore,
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
                  Icon(Icons.child_friendly, color: Colors.pink[300]),
                  const SizedBox(width: 8),
                  const Text("筛查结果解读", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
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
              Text(description, style: const TextStyle(fontSize: 16, height: 1.5), textAlign: TextAlign.center),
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
                    Icon(Icons.medical_services_outlined, color: Colors.red, size: 20),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        "医疗免责声明：M-CHAT-R 仅为筛查工具，不能作为诊断依据。若筛查结果为高风险或您对孩子的发育有任何担忧，请咨询儿科医生或发育行为专家进行全面评估。",
                        style: TextStyle(fontSize: 13, color: Color(0xFFC62828), height: 1.4),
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

// ==========================================
// 7. 报告页面
// ==========================================
class MChatReportPage extends StatelessWidget {
  final int totalScore;
  final int maxScore;
  final Map<String, dynamic> resultData;
  final List<int> questionScores;
  final String id;
  final Map<int, int>? answerTimestamps;  // 答题时间戳（可选）

  const MChatReportPage({
    super.key,
    required this.totalScore,
    required this.maxScore,
    required this.resultData,
    required this.questionScores,
    required this.id,
    this.answerTimestamps,  // 可选参数
  });

  Map<String, dynamic> getRiskStatus(int score) {
    if (score <= 2) return {"level": "低风险", "color": Colors.green, "desc": "筛查通过。您的孩子目前未表现出明显的自闭症谱系特征。建议继续保持观察和互动，如有任何疑虑随时咨询专业人士。"};
    if (score <= 7) return {"level": "中等风险", "color": Colors.orange, "desc": "建议进行随访面谈(Follow-up)。您的孩子表现出一些需要关注的行为特征。我们建议在未来1-3个月内进行复查，或咨询发育行为儿科医生进行进一步评估。"};
    return {"level": "高风险", "color": Colors.red, "desc": "建议立即转诊进行诊断评估。您的孩子表现出较多的自闭症谱系相关特征。强烈建议尽快联系专业机构进行全面的诊断评估，早期干预对改善预后至关重要。"};
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("筛查报告")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: MCHATRReportContent(
          totalScore: totalScore,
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
          child: OutlinedButton(
            onPressed: () => Navigator.pop(context),
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: Colors.pink[300]!),
              foregroundColor: Colors.pink[300],
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text("关闭"),
          ),
        ),
      ),
    );
  }
}
