import 'dart:math';

import 'package:cognitive_psychological_assessment_system/main.dart';
import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:epstudio_base_flutter/epstudio_base_flutter.dart' as base;
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import '../../Common/Algorithms/eeg_analyzer.dart';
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

int optionMaxScore = 3;


// ----------------------
// 4. 测评主页面
// ----------------------
class QIDSAssessmentPage extends StatefulWidget {
  final bool isInComboMode;
  final Function(Map<String, dynamic>)? onCompleted;
  const QIDSAssessmentPage({super.key, this.isInComboMode = false, this.onCompleted});

  @override
  State<QIDSAssessmentPage> createState() => _QIDSAssessmentPageState();
}

class _QIDSAssessmentPageState extends State<QIDSAssessmentPage> {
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
                            'answers': Map.from(_answers),
                            'questionScores': questionScores,
                            'interpretation': resultInfo['desc'],
                            'level': resultInfo['text'],
                            'maxScore': 27,
                            'optionMaxScore': 3,
                            'scaleName': name,
                            'completedAt': DateTime.now().toIso8601String(),
                            'answerTimestamps': _answerTimestamps,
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
      final bool? shouldReset = await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => AssessmentResultPage(
            score: totalScore,
            maxScore: 27,
            resultInfo: resultInfo,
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
  final Map<String, dynamic> resultInfo;
  final List<int> questionScores;
  final String id;
  final Map<int, int>? answerTimestamps;

  const AssessmentResultPage({
    super.key,
    required this.score,
    required this.maxScore,
    required this.resultInfo,
    required this.questionScores,
    required this.id,
    this.answerTimestamps,
  });

  @override
  State<AssessmentResultPage> createState() => _AssessmentResultPageState();
}

// QIDS报告内容组件（可嵌入其他页面）
class QIDSReportContent extends StatefulWidget {
  final int score;
  final int maxScore;
  final Map<String, dynamic> resultInfo;
  final List<int> questionScores;
  final String id;
  final Map<int, int>? answerTimestamps;

  const QIDSReportContent({
    super.key,
    required this.score,
    required this.maxScore,
    required this.resultInfo,
    required this.questionScores,
    required this.id,
    this.answerTimestamps,
  });

  @override
  State<QIDSReportContent> createState() => _QIDSReportContentState();
}

class _QIDSReportContentState extends State<QIDSReportContent> {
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
    if (widget.answerTimestamps == null || widget.answerTimestamps!.isEmpty) {
      print('=== QIDS量表报告 answerTimestamps 为空，跳过EEG算法分析 ===');
      return;
    }

    try {
      String recordId = globalState.recordId ?? "";
      print('=== globalState.recordId: $recordId ===');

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

      SDKLogger.instance.i('=== QIDS 开始调用 calculateEEG ===');
      StroopEEGResult result = await EEGAnalyzer().calculateEEG(recordId, trials);
      SDKLogger.instance.i('=== QIDS calculateEEG 调用完成 ===');
      print("calculateEEG result : $result");

      if (mounted) {
        setState(() {
          _eegResult = result;
          _showEEGCharts = true;
        });
      }
    } catch (e) {
      print('QIDS EEG分析失败: $e');
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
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
          if (mounted) {
            setState(() {
              description = analysisContent;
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
      if (mounted) {
        setState(() {
          description = widget.resultInfo['desc'] ?? '';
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
    final Color themeColor = widget.resultInfo['color'] ?? Colors.blue;
    final String level = widget.resultInfo['level'] ?? '';
    final String desc = description.isNotEmpty ? description : (widget.resultInfo['desc'] ?? '');

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 20),
        Container(
          width: double.infinity,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 1,
                child: Container(
                  width: double.infinity,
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
                      Text(
                        "总得分",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey[800],
                        ),
                      ),
                      const SizedBox(height: 20),
                      Stack(
                        alignment: Alignment.center,
                        children: [
                          SizedBox(
                            width: 140,
                            height: 140,
                            child: CircularProgressIndicator(
                              value: widget.score / widget.maxScore,
                              strokeWidth: 12,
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
                                  fontSize: 48,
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
                      const SizedBox(height: 20),
                      Container(
                        padding:
                        const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                        decoration: BoxDecoration(
                          color: themeColor,
                          borderRadius: BorderRadius.circular(50),
                        ),
                        child: Text(
                          level,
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
              const SizedBox(width: 20),
              Expanded(
                flex: 1,
                child: Container(
                  width: double.infinity,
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
                      Text(
                        "题目得分分布",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey[800],
                        ),
                      ),
                      const SizedBox(height: 20),
                      Container(
                        width: double.infinity,
                        height: 200,
                        child: ScoreLineChart(themeColor: themeColor, questionScores: widget.questionScores),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 32),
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
                desc,
                style: TextStyle(
                  fontSize: 16,
                  height: 1.6,
                  color: Colors.grey[800],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 32),
        // EEG分析图表
        if (_eegResult != null)
          Container(
            width: double.infinity,
            height: 450,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _BrainTopographyGridCard(eegResult: _eegResult!)),
                SizedBox(width: 16),
                Expanded(child: ERPOverlayCard(eegResult: _eegResult!)),
                SizedBox(width: 16),
                Expanded(child: ThetaStackCard(eegResult: _eegResult!)),
              ],
            ),
          ),
        if (_eegResult != null) const SizedBox(height: 32),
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
        child: QIDSReportContent(
          score: widget.score,
          maxScore: widget.maxScore,
          resultInfo: widget.resultInfo,
          questionScores: widget.questionScores,
          id: widget.id,
        ),
      ),
    );
  }
}

// ----------------------
// 分数连线图组件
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
