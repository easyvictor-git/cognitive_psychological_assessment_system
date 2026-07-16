import 'package:cognitive_psychological_assessment_system/main.dart';
import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:epstudio_base_flutter/epstudio_base_flutter.dart' as base;
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import '../../Model/report_model.dart';
import 'Components/ScaleReportContent/scale_report_content.dart';

// 1. MAUQ 量表数据定义
const List<String> mauqQuestions = [
  "该应用程序是容易使用的",
  "对我来说，学习使用该应用程序是容易的",
  "我喜欢该应用程序的界面",
  "该应用程序里的信息非常具有条理性，我可以很容易找到我需要的信息",
  "我在各种公共场合都能自在的使用该应用程序",
  "使用该应用程序不会占用我太多时间",
  "我会再次使用该应用程序",
  "总体来说，我对该应用程序是满意的",
  "每当我在使用该应用程序有一个错误操作时，我可以轻易并且很快的修正过来",
  "这款移动医疗应用提供医疗保健服务的方式易于让用户接受",
  "该应用程序给出足够的反馈和信息，以便让我知道我的步骤所处的进度",
  "页面切换的方式和过程是统一的",
  "该应用程序的界面允许我使用它提供的所有功能(比如输入信息，回应提醒，和阅读信息）",
  "该应用程序拥有我所期待的所有功能和处理能力",
  "该应用程序对我的健康有益",
  "该应用程序改善了我获得医疗服务的途径",
  "该应用程序有助于我更有效的管理我的健康状况",
  "该应用程序使我与我的医护人员的交流变得方便",
  "使用该应用程序，让我有了更多和我的医护人员互相交流的机会",
  "我相信我的医护人员能收到我使用该应用程序发送的任何信息",
  "我感觉使用该应用程序与我的医护人员交流很舒服",
];

// MAUQ 选项（7级李克特量表）
const List<Map<String, dynamic>> mauqOptions = [
  {"label": "非常同意", "score": 1},
  {"label": "同意", "score": 2},
  {"label": "有些同意", "score": 3},
  {"label": "一般", "score": 4},
  {"label": "有些不同意", "score": 5},
  {"label": "不同意", "score": 6},
  {"label": "非常不同意", "score": 7},
];

// 2. MAUQ 评分解读（基于平均分）
Map<String, dynamic> getMauqInterpretation(double avgScore) {
  if (avgScore <= 2.0) {
    return {
      "level": "高可用性",
      "desc": "该应用程序具有优秀的可用性，用户体验良好，能够有效支持您的健康管理需求。",
      "color": Colors.green,
    };
  } else if (avgScore <= 3.5) {
    return {
      "level": "良好可用性",
      "desc": "该应用程序整体可用性较好，但在某些方面仍有改进空间。建议继续使用并关注体验优化。",
      "color": Colors.blue,
    };
  } else if (avgScore <= 4.5) {
    return {
      "level": "中等可用性",
      "desc": "该应用程序可用性处于中等水平。建议评估具体使用中的痛点，考虑是否需要调整使用方式或寻找替代方案。",
      "color": Colors.orange,
    };
  } else {
    return {
      "level": "低可用性",
      "desc": "该应用程序的可用性较差，可能影响使用体验和健康管理效果。建议考虑更换其他更易用的应用程序。",
      "color": Colors.red,
    };
  }
}

const optionMaxScore = 7;

// 3. MAUQ 测评主页面
class MAUQAssessmentPage extends StatefulWidget {
  final bool isInComboMode;
  final bool canBack;
  final Function(Map<String, dynamic>)? onCompleted;

  const MAUQAssessmentPage({
    super.key,
    this.isInComboMode = false,
    this.canBack = true,
    this.onCompleted,
  });

  @override
  State<MAUQAssessmentPage> createState() => _MAUQAssessmentPageState();
}

class _MAUQAssessmentPageState extends State<MAUQAssessmentPage> {
  final Map<int, int> _answers = {};
  final Map<int, int> _answerTimestamps = {};
  final ScrollController _scrollController = ScrollController();

  // 主色调：紫色系（区别于 PHQ-9 的蓝色系）
  static const Color primaryColor = Color(0xFF7B1FA2);

  int get totalScore => _answers.values.fold(0, (sum, score) => sum + score);
  bool get isComplete => _answers.length == mauqQuestions.length;

  // 计算平均分
  double get averageScore {
    if (_answers.isEmpty) return 0.0;
    return totalScore / _answers.length;
  }

  Future<void> _submit() async {
    if (!isComplete) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("请完成所有 ${mauqQuestions.length} 道题目"),
          backgroundColor: Colors.red.shade400,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final avgScore = averageScore;
    final resultData = getMauqInterpretation(avgScore);

    // 提取题目得分数据
    final List<int> questionScores = [];
    for (int i = 0; i < mauqQuestions.length; i++) {
      questionScores.add(_answers[i] ?? 7);
    }

    final nowTime = base.DateUtils.dateToStr();
    final id = StringUtil.uuid();
    final name = "MAUQ 移动应用可用性问卷";
    Map map = scaleItems.where((element) => element["title"] == "MAUQ").first;

    final reportModel = ReportModel(
      id: id,
      name: name,
      totalScore: avgScore.round(), // MAUQ 使用平均分
      maxScore: 7,
      type: map["sub"],
      severityLevel: resultData['level'],
      updateTime: nowTime,
      color: resultData['color'],
      desc: resultData['desc'],
      questionScores: questionScores,
      AIDesc: '',
    );

    final res = GuineaPigCtl.instance.getCurrentGuineaPig();
    GuineaPig? guineaPig;
    if (res.data != null) {
      guineaPig = res.data;
    }

    final recordsVO = EvaluationRecordsVO(
      id: id,
      evaluationName: name,
      evaluationType: "evaluationClinicalScales",
      subjects: {guineaPig?.id ?? "" : {}},
      reportData: reportModel.toJson(),
      startTime: nowTime,
      endTime: nowTime,
    );

    await addEvaluationRecord(recordsVO);

    if (widget.isInComboMode) {
      _showSuccessDialog(id, questionScores, resultData, avgScore);
    } else {
      final bool? shouldReset = await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => MAUQResultPage(
            score: avgScore.round(),  // 平均分取整
            maxScore: 7,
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
          _answerTimestamps.clear();
          _scrollController.animateTo(
            0,
            duration: const Duration(milliseconds: 10),
            curve: Curves.easeOut,
          );
        });
      }
    }
  }

  void _showSuccessDialog(String id, List<int> questionScores, Map<String, dynamic> resultData, double avgScore) {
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
                      if (widget.onCompleted != null) {
                        widget.onCompleted!({
                          'id': id,
                          'totalScore': avgScore.round(),
                          'answers': Map.from(_answers),
                          'questionScores': questionScores,
                          'interpretation': resultData['desc'],
                          'level': resultData['level'],
                          'color': resultData['color'],
                          'maxScore': 7,
                          'optionMaxScore': optionMaxScore,
                          'scaleName': 'MAUQ',
                          'completedAt': DateTime.now().toIso8601String(),
                          'answerTimestamps': Map.from(_answerTimestamps),
                        });
                      } else {
                        Navigator.of(context).pop(true);
                      }
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: primaryColor,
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
  }

  Future<void> addEvaluationRecord(EvaluationRecordsVO recordsVO) async {
    final result = await EPStudioCtl.instance.supabaseCtl.addEvaluationRecord(recordsVO);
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
              child: Icon(Icons.phone_android, color: primaryColor),
            ),
            const SizedBox(width: 12),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'MAUQ 移动健康应用可用性问卷',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                Text(
                  'mHealth App Usability Questionnaire',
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
            padding: const EdgeInsets.all(16),
            color: Colors.white,
            child: const Text(
              "请根据您使用该应用程序的实际体验，选择最符合您感受的选项。",
              style: TextStyle(color: Colors.grey, height: 1.5),
            ),
          ),
          Expanded(
            child: ListView.separated(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: mauqQuestions.length,
              separatorBuilder: (ctx, index) => const SizedBox(height: 16),
              itemBuilder: (context, index) {
                return MauqQuestionCard(
                  index: index,
                  questionText: mauqQuestions[index],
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
                  "进度: ${_answers.length}/${mauqQuestions.length}",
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
                    value: _answers.length / mauqQuestions.length,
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

// 4. MAUQ 题目卡片（7级李克特量表，基于 QuestionCard 修改）
class MauqQuestionCard extends StatelessWidget {
  final int index;
  final String questionText;
  final int? selectedScore;
  final Color activeColor;
  final Function(int) onSelect;

  const MauqQuestionCard({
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

          // 选项区域 - 7级李克特量表
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Wrap(
              spacing: 4,
              runSpacing: 4,
              children: mauqOptions.map((opt) {
                final int score = opt['score'];
                final bool isSelected = selectedScore == score;

                return SizedBox(
                  width: (MediaQuery.of(context).size.width - 48) / 7 - 4,
                  child: InkWell(
                    onTap: () => onSelect(score),
                    borderRadius: BorderRadius.circular(8),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(
                        vertical: 10,
                        horizontal: 4,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? activeColor.withOpacity(0.08)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isSelected ? activeColor : Colors.grey[200]!,
                          width: isSelected ? 2 : 1,
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(
                            opt['label'],
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              color: isSelected ? activeColor : Colors.black87,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            "${score}",
                            style: TextStyle(
                              fontSize: 10,
                              color: isSelected ? activeColor : Colors.grey[400],
                            ),
                          ),
                          if (isSelected)
                            Icon(
                              Icons.check_circle,
                              color: activeColor,
                              size: 14,
                            )
                          else
                            const SizedBox(height: 14),
                        ],
                      ),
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

// 5. MAUQ 报告内容组件（可嵌入其他页面）
class MAUQReportContent extends StatelessWidget {
  final int score;  // 改为 int，与 PHQ9ReportContent 一致
  final int maxScore;
  final Map<String, dynamic> resultData;
  final List<int> questionScores;
  final String id;
  final Map<int, int>? answerTimestamps;

  const MAUQReportContent({
    super.key,
    required this.score,
    required this.maxScore,
    required this.resultData,
    required this.questionScores,
    required this.id,
    this.answerTimestamps,
  });

  static const Color primaryColor = Color(0xFF7B1FA2);

  @override
  Widget build(BuildContext context) {
    return ScaleReportContent(
      score: score,
      maxScore: maxScore,
      optionMaxScore: optionMaxScore,
      resultData: resultData,
      questionScores: questionScores,
      id: id,
      answerTimestamps: answerTimestamps,
      config: ScaleReportConfig(
        paradigmId: 'Scales-MAUQ',
        scaleName: 'MAUQ',
        defaultDesc: resultData['desc'],
        themeColor: resultData['color'],
        disclaimerWidget: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.amber.withOpacity(0.05),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.amber.withOpacity(0.2)),
          ),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.info_outline, color: Colors.amber, size: 20),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  "使用说明：MAUQ 量表用于评估移动健康应用的可用性，结果反映用户的主观使用体验。本评估仅作为参考，不构成对任何应用的推荐或否定。",
                  style: TextStyle(
                    fontSize: 13,
                    color: Color(0xFF8D6E63),
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// 6. MAUQ 结果页面
class MAUQResultPage extends StatelessWidget {
  final int score;  // 平均分取整
  final int maxScore;
  final Map<String, dynamic> resultData;
  final List<int> questionScores;
  final String id;
  final Map<int, int>? answerTimestamps;

  const MAUQResultPage({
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
        title: const Text("MAUQ 评估报告"),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: MAUQReportContent(
          score: score,
          maxScore: maxScore,
          resultData: resultData,
          questionScores: questionScores,
          id: id,
          answerTimestamps: answerTimestamps,
        ),
      ),
    );
  }
}
