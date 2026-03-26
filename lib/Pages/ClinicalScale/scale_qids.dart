import 'dart:math';
import 'package:cognitive_psychological_assessment_system/main.dart';
import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:epstudio_base_flutter/epstudio_base_flutter.dart' as base;
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:cognitive_psychological_assessment_system/Common/Algorithms/paradigm_analyzer.dart';
import 'package:cognitive_psychological_assessment_system/Model/report_model.dart';

void main() {
  runApp(const QIDSSR16App());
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
class QIDSSR16App extends StatelessWidget {
  const QIDSSR16App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'QIDS-SR16 Assessment',
      scrollBehavior: AppScrollBehavior(),
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF5F7FA),
        // 参考截图：QIDS-SR16 分配为淡靛青色/矢车菊蓝
        primaryColor: const Color(0xFF5C6BC0),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF5C6BC0),
          background: const Color(0xFFF5F7FA),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          elevation: 0.5,
          scrolledUnderElevation: 0,
        ),
      ),
      home: const QIDSAssessmentPage(),
    );
  }
}

// ----------------------
// 3. 数据定义 (QIDS-SR16)
// ----------------------
// 选项通常比较长，这里为了代码简洁进行了适当概括，实际使用可展开
final List<Map<String, dynamic>> qidsData = [
  {
    "id": 0,
    "category": "Sleep",
    "question": "1. 入睡困难 (Falling Asleep)",
    "options": [
      {"label": "0 - 这种问题从未出现，入睡时间少于30分钟", "score": 0},
      {"label": "1 - 这种问题有些时候出现 (至少需30分钟入睡)", "score": 1},
      {"label": "2 - 这种问题经常出现 (一半以上时间需30分钟入睡)", "score": 2},
      {"label": "3 - 这种问题大部分时间出现 (入睡需60分钟以上)", "score": 3},
    ]
  },
  {
    "id": 1,
    "category": "Sleep",
    "question": "2. 睡眠维持困难 (Sleep During the Night)",
    "options": [
      {"label": "0 - 这种问题从未出现，我不曾于夜间醒来", "score": 0},
      {"label": "1 - 夜间睡眠有些不安宁、受到干扰 (醒来几次)，但能重新入睡", "score": 1},
      {"label": "2 - 夜间醒来至少一次，之后入睡困难 (需20分钟以上)", "score": 2},
      {"label": "3 - 这是一个重要的问题，醒来多次，总共数小时", "score": 3},
    ]
  },
  {
    "id": 2,
    "category": "Sleep",
    "question": "3. 早醒 (Waking Up Too Early)",
    "options": [
      {"label": "0 - 这种问题从未出现，大部分时间能睡到闹钟响", "score": 0},
      {"label": "1 - 这种问题有些时候出现 (早醒30分钟以上，但能回去睡)", "score": 1},
      {"label": "2 - 这种问题经常出现 (早醒30分钟以上，无法再入睡)", "score": 2},
      {"label": "3 - 这是一个重要的问题 (早醒60分钟以上，无法再入睡)", "score": 3},
    ]
  },
  {
    "id": 3,
    "category": "Sleep",
    "question": "4. 睡眠过多 (Sleeping Too Much)",
    "options": [
      {"label": "0 - 这种问题从未出现，每晚睡7-8小时", "score": 0},
      {"label": "1 - 这种问题有些时候出现 (24小时内睡10小时左右)", "score": 1},
      {"label": "2 - 这种问题经常出现 (24小时内睡12小时即以上)", "score": 2},
      {"label": "3 - 这是一个重要的问题 (24小时内睡15小时及以上)", "score": 3},
    ]
  },
  {
    "id": 4,
    "category": "Mood",
    "question": "5. 感到悲伤 (Feeling Sad)",
    "options": [
      {"label": "0 - 这种问题从未出现，我不感到悲伤", "score": 0},
      {"label": "1 - 这种问题有些时候出现 (感到悲伤，但比平常不严重)", "score": 1},
      {"label": "2 - 这种问题经常出现 (感到悲伤，且比平常频繁、深刻)", "score": 2},
      {"label": "3 - 这是一个重要的问题 (大部分时间感到极其悲伤)", "score": 3},
    ]
  },
  {
    "id": 5,
    "category": "Appetite", // 食欲减退
    "question": "6. 食欲下降 (Decreased Appetite)",
    "options": [
      {"label": "0 - 这种问题从未出现，平时食欲正常", "score": 0},
      {"label": "1 - 这种问题有些时候出现 (比平常吃得少或不频繁)", "score": 1},
      {"label": "2 - 这种问题经常出现 (几乎没胃光，吃得很费力)", "score": 2},
      {"label": "3 - 这是一个重要的问题 (24小时内几乎不想吃饭，需强迫进食)", "score": 3},
    ]
  },
  {
    "id": 6,
    "category": "Appetite", // 食欲增加
    "question": "7. 食欲增加 (Increased Appetite)",
    "options": [
      {"label": "0 - 这种问题从未出现，平时食欲正常", "score": 0},
      {"label": "1 - 这种问题有些时候出现 (比起平时更频繁地感到饥饿)", "score": 1},
      {"label": "2 - 这种问题经常出现 (比较平时吃得更多或更频繁)", "score": 2},
      {"label": "3 - 这是一个重要的问题 (冲动性暴食)", "score": 3},
    ]
  },
  {
    "id": 7,
    "category": "Appetite", // 体重下降
    "question": "8. 过去两周体重下降 (Decreased Weight)",
    "options": [
      {"label": "0 - 这种问题从未出现，体重没有改变", "score": 0},
      {"label": "1 - 这种问题有些时候出现 (感觉衣服变宽松了)", "score": 1},
      {"label": "2 - 这种问题经常出现 (体重下降了近2磅/1公斤)", "score": 2},
      {"label": "3 - 这是一个重要的问题 (体重下降了5磅/2公斤以上)", "score": 3},
    ]
  },
  {
    "id": 8,
    "category": "Appetite", // 体重增加
    "question": "9. 过去两周体重增加 (Increased Weight)",
    "options": [
      {"label": "0 - 这种问题从未出现，体重没有改变", "score": 0},
      {"label": "1 - 这种问题有些时候出现 (感觉衣服变紧了)", "score": 1},
      {"label": "2 - 这种问题经常出现 (体重增加了近2磅/1公斤)", "score": 2},
      {"label": "3 - 这是一个重要的问题 (体重增加了5磅/2公斤以上)", "score": 3},
    ]
  },
  {
    "id": 9,
    "category": "Concentration",
    "question": "10. 专注力/决断力 (Concentration/Decision Making)",
    "options": [
      {"label": "0 - 这种问题从未出现，能正常集中注意力", "score": 0},
      {"label": "1 - 这种问题有些时候出现 (有时走神或犹豫不决)", "score": 1},
      {"label": "2 - 这种问题经常出现 (大部分时间难以集中，做简单决定也困难)", "score": 2},
      {"label": "3 - 这是一个重要的问题 (甚至无法去读完一篇文章或进行完整对话)", "score": 3},
    ]
  },
  {
    "id": 10,
    "category": "SelfView",
    "question": "11. 自我评价 (View of Myself)",
    "options": [
      {"label": "0 - 这种问题从未出现，自我感觉与平时一样", "score": 0},
      {"label": "1 - 这种问题有些时候出现 (比该有的更为自责)", "score": 1},
      {"label": "2 - 这种问题经常出现 (经常自责)", "score": 2},
      {"label": "3 - 这是一个重要的问题 (认为自己完全没有价值)", "score": 3},
    ]
  },
  {
    "id": 11,
    "category": "Suicide",
    "question": "12. 死亡或自杀念头 (Thoughts of Death/Suicide)",
    "options": [
      {"label": "0 - 这种问题从未出现", "score": 0},
      {"label": "1 - 这种问题有些时候出现 (感到活着是空虚的，或者想到了死)", "score": 1},
      {"label": "2 - 这种问题经常出现 (想到自杀，思考如何去做)", "score": 2},
      {"label": "3 - 这是一个重要的问题 (有了具体的自杀计划，并真的想死)", "score": 3},
    ]
  },
  {
    "id": 12,
    "category": "Interest",
    "question": "13. 兴趣水平 (General Interest)",
    "options": [
      {"label": "0 - 这种问题从未出现，对平时的事物仍有兴趣", "score": 0},
      {"label": "1 - 这种问题有些时候出现 (比起平时，对人们或活动兴致减低)", "score": 1},
      {"label": "2 - 这种问题经常出现 (只对一两项以前喜欢的活动感兴趣)", "score": 2},
      {"label": "3 - 这是一个重要的问题 (对任何活动都没有兴趣)", "score": 3},
    ]
  },
  {
    "id": 13,
    "category": "Energy",
    "question": "14. 精力水平 (Energy Level)",
    "options": [
      {"label": "0 - 这种问题从未出现，精力充沛", "score": 0},
      {"label": "1 - 这种问题有些时候出现 (比平时容易疲累)", "score": 1},
      {"label": "2 - 这种问题经常出现 (日常活动如购物、工作需花费很大力气)", "score": 2},
      {"label": "3 - 这是一个重要的问题 (由于缺乏精力，如果不推动自己则无法完成日常事务)", "score": 3},
    ]
  },
  {
    "id": 14,
    "category": "Psychomotor", // 迟缓
    "question": "15. 反应迟缓 (Feeling Slowed Down)",
    "options": [
      {"label": "0 - 这种问题从未出现，思维、语速、动作正常", "score": 0},
      {"label": "1 - 这种问题有些时候出现 (感到思维缓慢)", "score": 1},
      {"label": "2 - 这种问题经常出现 (回答问题需数秒，思维变慢)", "score": 2},
      {"label": "3 - 这是一个重要的问题 (完全的木僵)", "score": 3},
    ]
  },
  {
    "id": 15,
    "category": "Psychomotor", // 激越
    "question": "16. 坐立不安 (Feeling Restless)",
    "options": [
      {"label": "0 - 这种问题从未出现", "score": 0},
      {"label": "1 - 这种问题有些时候出现 (有些坐立不安，有些犹豫)", "score": 1},
      {"label": "2 - 这种问题经常出现 (冲动、搓手、坐不住)", "score": 2},
      {"label": "3 - 这是一个重要的问题 (不能静坐，需不断来回走动)", "score": 3},
    ]
  },
];


// ----------------------
// 4. 测评主页面
// ----------------------
class QIDSAssessmentPage extends StatefulWidget {
  const QIDSAssessmentPage({super.key});

  @override
  State<QIDSAssessmentPage> createState() => _QIDSAssessmentPageState();
}

class _QIDSAssessmentPageState extends State<QIDSAssessmentPage> {
  final Map<int, int> _answers = {};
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

  bool get isComplete => _answers.length == qidsData.length;

  /// QIDS-SR16 计分逻辑
  /// 总分范围 0-27。
  /// 某些项目需要取最大值（睡眠、食欲/体重、精神运动改变）。
  int calculateTotalScore() {
    int getScore(int index) => _answers[index] ?? 0;

    // 1. 睡眠 (Items 1-4):取最高分
    int sleep = [getScore(0), getScore(1), getScore(2), getScore(3)].reduce(max);

    // 2. 悲伤 (Item 5)
    int mood = getScore(4);

    // 3. 食欲/体重 (Items 6-9):取最高分
    int appetiteWeight = [getScore(5), getScore(6), getScore(7), getScore(8)].reduce(max);

    // 4. 专注力 (Item 10)
    int concentration = getScore(9);

    // 5. 自我评价 (Item 11)
    int selfView = getScore(10);

    // 6. 自杀观念 (Item 12)
    int suicide = getScore(11);

    // 7. 兴趣 (Item 13)
    int interest = getScore(12);

    // 8. 精力 (Item 14)
    int energy = getScore(13);

    // 9. 精神运动 (Items 15-16): 取最高分 (迟缓 vs 激越)
    int psychomotor = [getScore(14), getScore(15)].reduce(max);

    return sleep + mood + appetiteWeight + concentration + selfView + suicide + interest + energy + psychomotor;
  }

  // 结果解读
  Map<String, dynamic> getResultInterpretation(int score) {
    if (score <= 5) {
      return {
        "text": "无抑郁症状",
        "desc": "您的情绪状态正常。",
        "color": const Color(0xFF388E3C), // Green
      };
    } else if (score <= 10) {
      return {
        "text": "轻度抑郁",
        "desc": "您可能存在轻微的抑郁症状。",
        "color": const Color(0xFFFBC02D), // Yellow
      };
    } else if (score <= 15) {
      return {
        "text": "中度抑郁",
        "desc": "您存在中度的抑郁症状，建议咨询医生。",
        "color": const Color(0xFFF57C00), // Orange
      };
    } else if (score <= 20) {
      return {
        "text": "重度抑郁",
        "desc": "您存在严重的抑郁症状，请尽快寻求医疗帮助。",
        "color": const Color(0xFFE64A19), // Deep Orange
      };
    } else {
      return {
        "text": "极重度抑郁",
        "desc": "您的抑郁症状非常严重，请立即就医。",
        "color": const Color(0xFFD32F2F), // Red
      };
    }
  }

  Future<void> _submit() async {
    if (!isComplete) {
      int firstUnanswered = -1;
      for (int i = 0; i < qidsData.length; i++) {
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

    int totalScore = calculateTotalScore();
    final resultInfo = getResultInterpretation(totalScore);
    
    final List<int> questionScores = [];
    for (int i = 0; i < qidsData.length; i++) {
      questionScores.add(_answers[i] ?? 0);
    }

    var nowTime = base.DateUtils.dateToStr();
    String id = StringUtil.uuid();
    String name = "QIDS-SR16 抑郁症状快速量表";
    Map map = {"sub": "抑郁症状快速"};
    ReportModel reportModel = ReportModel(
        id: id,
        name: name,
        totalScore: totalScore,
        maxScore: 27,
        type: map["sub"],
        severityLevel: resultInfo['text'],
        updateTime: nowTime,
        color: resultInfo['color'],
        desc: resultInfo['desc'],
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

    final bool? shouldReset = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AssessmentResultPage(
          score: totalScore,
          maxScore: 27, // QIDS 总分最高27
          resultInfo: resultInfo,
          questionScores: questionScores,
          id: id,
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
                // 使用 withValues
                color: primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              // Icon: 勾选清单
              child: Icon(Icons.fact_check_outlined, color: primaryColor),
            ),
            const SizedBox(width: 12),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('QIDS-SR16',
                    style:
                    TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                Text('Depressive Symptomatology',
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
              "请在下列项目中选出最能描述您**过去7天内**感觉的一项。",
              style: TextStyle(color: Colors.grey, height: 1.5, fontSize: 13),
            ),
          ),
          Expanded(
            child: ListView.separated(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: qidsData.length,
              separatorBuilder: (ctx, index) => const SizedBox(height: 16),
              itemBuilder: (context, index) {
                final data = qidsData[index];
                return QuestionCard(
                  index: index,
                  questionText: data['question'],
                  options: List<Map<String, dynamic>>.from(data['options']),
                  selectedScore: _answers[index],
                  activeColor: primaryColor,
                  onSelect: (score) {
                    setState(() {
                      _answers[index] = score;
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
                  "进度: ${_answers.length}/${qidsData.length}",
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
                    value: _answers.length / qidsData.length,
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
              child: const Text("查看结果",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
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
  final Map<String, dynamic> resultInfo;
  final List<int> questionScores;
  final String id;

  const AssessmentResultPage({
    super.key,
    required this.score,
    required this.maxScore,
    required this.resultInfo,
    required this.questionScores,
    required this.id
  });

  @override
  State<AssessmentResultPage> createState() => _AssessmentResultPageState();
}

class _AssessmentResultPageState extends State<AssessmentResultPage> {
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
    // if (result.result) {
    //   ScaffoldMessenger.of(context).showSnackBar(
    //     const SnackBar(content: Text('更新成功')),
    //   );
    // } else {
    //   ScaffoldMessenger.of(context).showSnackBar(
    //     const SnackBar(content: Text('更新失败')),
    //   );
    // }
  }

  Future<void> _fetchAnalysisResult() async {
    try {
      final String scoresDetail = widget.questionScores.join('、');
      final analyzer = CognitiveParadigmAnalyzer();
      final result1 = await analyzer.analyze(
        paradigmId: 'Scales-QIDS-SR16',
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
          setState(() {
            description = analysisContent;
          });

          EvaluationRecordsVO recordsVO = EvaluationRecordsVO(
              id: widget.id, reportData: {"AIDesc": analysisContent});
          await updateEvaluationRecord(recordsVO);
        }
      }
    } catch (e) {
      print('获取分析结果失败: $e');
      setState(() {
        description = widget.resultInfo['desc'];
      });
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final Color themeColor = widget.resultInfo['color'];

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
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            // 分数卡片和折线图
            Row(
              children: [
                Expanded(
                  flex: 1,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(32),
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
                        Stack(
                          alignment: Alignment.center,
                          children: [
                            SizedBox(
                              width: 150,
                              height: 150,
                              child: CircularProgressIndicator(
                                value: widget.score / widget.maxScore,
                                strokeWidth: 14,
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
                                    fontSize: 56,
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
                        const SizedBox(height: 24),
                        Container(
                          padding:
                          const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                          decoration: BoxDecoration(
                            color: themeColor,
                            borderRadius: BorderRadius.circular(50),
                          ),
                          child: Text(
                            widget.resultInfo['text'],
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
                const SizedBox(width: 16),
                Expanded(
                  flex: 1,
                  child: Container(
                    width: double.infinity,
                    height: 280,
                    padding: const EdgeInsets.all(32),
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
                        Expanded(
                          child: Container(
                            width: double.infinity,
                            child: ScoreLineChart(themeColor: themeColor, questionScores: widget.questionScores),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),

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
                      Icon(Icons.feed_outlined,
                          color: Theme.of(context).primaryColor),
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
                        Text("评分细则：", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                        SizedBox(height: 4),
                        Text(
                          "QIDS-SR16 将 16 个项目归纳为 9 个症候群维度进行计分（睡眠、食欲、精神运动激越/迟滞等维度仅取最高分项）。总分 0-27 分。",
                          style: TextStyle(fontSize: 12, color: Colors.grey, height: 1.4),
                        ),
                      ],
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
                            "本测试结果仅供初步筛查，无法替代专业临床诊断。若您或您身边的人有自伤或自杀倾向，请立即寻求专业医生的帮助。",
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
          ],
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
// 6. 分数连线图组件
// ----------------------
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

    // QIDS-SR16 分数范围是0-3，所以Y轴刻度为0-3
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

// ----------------------
// 6. 题目卡片组件
// ----------------------
class QuestionCard extends StatelessWidget {
  final int index;
  final String questionText;
  final List<Map<String, dynamic>> options;
  final int? selectedScore;
  final Color activeColor;
  final Function(int) onSelect;

  const QuestionCard({
    super.key,
    required this.index,
    required this.questionText,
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
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 选项指示器
                        Container(
                          margin: const EdgeInsets.only(top: 2),
                          width: 20, height: 20,
                          decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: isSelected ? activeColor : Colors.grey[300]!, width: isSelected ? 5 : 1.5)
                          ),
                        ),
                        const SizedBox(width: 12),
                        // 文本
                        Expanded(
                          child: Text(
                            opt['label'],
                            style: TextStyle(
                              fontSize: 14,
                              height: 1.3,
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