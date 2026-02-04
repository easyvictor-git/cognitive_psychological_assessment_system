import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';

void main() {
  runApp(const SAIApp());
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
class SAIApp extends StatelessWidget {
  const SAIApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'S-AI Assessment',
      scrollBehavior: AppScrollBehavior(),
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF5F7FA),
        // 参考截图：S-AI 分配为柔和的浅红色/鲑鱼红
        primaryColor: const Color(0xFFEF5350),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFEF5350),
          background: const Color(0xFFF5F7FA),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          elevation: 0.5,
          scrolledUnderElevation: 0,
        ),
      ),
      home: const SAIAssessmentPage(),
    );
  }
}

// ----------------------
// 3. 数据定义 (S-AI STAI Form Y-1)
// ----------------------
// S-AI 包含20个条目。
// isReverse: true 表示该题为反向计分题（如"我感到心情平静"，选"非常明显"得分应低）。
// 选项统一：1=完全没有, 2=有些, 3=中等程度, 4=非常明显
final List<Map<String, dynamic>> saiData = [
  {"id": 1, "text": "1. 我感到心情平静 (I feel calm)", "isReverse": true},
  {"id": 2, "text": "2. 我感到安全 (I feel secure)", "isReverse": true},
  {"id": 3, "text": "3. 我是紧张的 (I am tense)", "isReverse": false},
  {"id": 4, "text": "4. 我感到甚至要把自己弄垮了 (I feel strained)", "isReverse": false},
  {"id": 5, "text": "5. 我感到放心 (I feel at ease)", "isReverse": true},
  {"id": 6, "text": "6. 我感到烦乱 (I feel upset)", "isReverse": false},
  {"id": 7, "text": "7. 我目前正为可能发生的倒霉事而烦恼 (I am presently worrying over possible misfortunes)", "isReverse": false},
  {"id": 8, "text": "8. 我感到满意 (I feel satisfied)", "isReverse": true},
  {"id": 9, "text": "9. 我感到害怕 (I feel frightened)", "isReverse": false},
  {"id": 10, "text": "10. 我感到舒服 (I feel comfortable)", "isReverse": true},
  {"id": 11, "text": "11. 我感到自信 (I feel self-confident)", "isReverse": true},
  {"id": 12, "text": "12. 我觉得神经过敏 (I feel nervous)", "isReverse": false},
  {"id": 13, "text": "13. 我极度神经过敏 (I am jittery)", "isReverse": false},
  {"id": 14, "text": "14. 我感到优柔寡断 (I feel indecisive)", "isReverse": false},
  {"id": 15, "text": "15. 我是轻松的 (I am relaxed)", "isReverse": true},
  {"id": 16, "text": "16. 我感到满足 (I feel content)", "isReverse": true},
  {"id": 17, "text": "17. 我是担心的 (I am worried)", "isReverse": false},
  {"id": 18, "text": "18. 我感到慌乱 (I feel confused)", "isReverse": false},
  {"id": 19, "text": "19. 我感到情绪稳定 (I feel steady)", "isReverse": true},
  {"id": 20, "text": "20. 我感到愉快 (I feel pleasant)", "isReverse": true},
];

// S-AI 的统一选项
final List<Map<String, dynamic>> commonOptions = [
  {"label": "1 - 完全没有", "value": 1},
  {"label": "2 - 有些", "value": 2},
  {"label": "3 - 中等程度", "value": 3},
  {"label": "4 - 非常明显", "value": 4},
];

// ----------------------
// 4. 测评主页面
// ----------------------
class SAIAssessmentPage extends StatefulWidget {
  const SAIAssessmentPage({super.key});

  @override
  State<SAIAssessmentPage> createState() => _SAIAssessmentPageState();
}

class _SAIAssessmentPageState extends State<SAIAssessmentPage> {
  // 存储原始选项值 (1-4)
  final Map<int, int> _answers = {};
  final ScrollController _scrollController = ScrollController();

  bool get isComplete => _answers.length == saiData.length;

  /// S-AI 计分逻辑
  /// 正向题：分数 = 选项值 (1,2,3,4)
  /// 反向题：分数 = 5 - 选项值 (即 1->4, 4->1)
  /// 总分范围：20 - 80
  int calculateTotalScore() {
    int total = 0;
    _answers.forEach((index, value) {
      bool isReverse = saiData[index]['isReverse'] as bool;
      if (isReverse) {
        total += (5 - value);
      } else {
        total += value;
      }
    });
    return total;
  }

  // 结果解读 (参考 STAI 用于成人的一般常模大致划分)
  Map<String, dynamic> getResultInterpretation(int score) {
    if (score <= 39) {
      return {
        "text": "无或低焦虑",
        "desc": "您当前心态平和，没有明显的焦虑情绪。",
        "color": const Color(0xFF388E3C), // Green
      };
    } else if (score <= 59) {
      return {
        "text": "中度焦虑",
        "desc": "您当前感到一定程度的紧张或不安，属于常见的应激反应。",
        "color": const Color(0xFFF9A825), // Yellow/Orange
      };
    } else {
      return {
        "text": "重度焦虑",
        "desc": "您当前处于高度紧张、恐惧或焦虑的状态，建议进行放松训练或寻求帮助。",
        "color": const Color(0xFFC62828), // Red
      };
    }
  }

  Future<void> _submit() async {
    if (!isComplete) {
      int firstUnanswered = -1;
      for (int i = 0; i < saiData.length; i++) {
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

    final bool? shouldReset = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AssessmentResultPage(
          score: totalScore,
          resultInfo: resultInfo,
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
                color: primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              // Icon: 计时器/秒表，暗示 "Current State"
              child: Icon(Icons.timer_outlined, color: primaryColor),
            ),
            const SizedBox(width: 12),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('S-AI',
                    style:
                    TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                Text('State Anxiety Inventory',
                    style: TextStyle(fontSize: 11, color: Colors.grey)),
              ],
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          // 指导语区域
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            color: Colors.white,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline, size: 18, color: Colors.grey[600]),
                const SizedBox(width: 8),
                Expanded(
                  child: RichText(
                    text: TextSpan(
                      style: const TextStyle(color: Colors.grey, height: 1.5, fontSize: 13),
                      children: [
                        const TextSpan(text: "请阅读下列条目，并选择最能代表您"),
                        TextSpan(
                            text: " 此时此刻、现在 ",
                            style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: primaryColor,
                                fontSize: 14
                            )
                        ),
                        const TextSpan(text: "的感觉的选项。请不要花太多时间思考，依靠直觉回答。"),
                      ],
                    ),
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
              itemCount: saiData.length,
              separatorBuilder: (ctx, index) => const SizedBox(height: 16),
              itemBuilder: (context, index) {
                final data = saiData[index];
                return QuestionCard(
                  index: index,
                  questionText: data['text'],
                  isReverse: data['isReverse'],
                  selectedValue: _answers[index],
                  activeColor: primaryColor,
                  onSelect: (val) {
                    setState(() {
                      _answers[index] = val;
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
                  "进度: ${_answers.length}/${saiData.length}",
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
                    value: _answers.length / saiData.length,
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
class AssessmentResultPage extends StatelessWidget {
  final int score;
  final Map<String, dynamic> resultInfo;

  const AssessmentResultPage({
    super.key,
    required this.score,
    required this.resultInfo,
  });

  @override
  Widget build(BuildContext context) {
    final Color themeColor = resultInfo['color'] ?? const Color(0xFFEF5350);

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
          children: [
            const SizedBox(height: 10),
            // 分数卡片
            Container(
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
                          value: (score - 20) / (80 - 20), // S-AI 从20分起步，最高80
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
                            "$score",
                            style: TextStyle(
                              fontSize: 56,
                              fontWeight: FontWeight.bold,
                              color: themeColor,
                              height: 1.0,
                            ),
                          ),
                          Text(
                            "总分 (20-80)",
                            style: TextStyle(
                              fontSize: 14,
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
                      resultInfo['text'],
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
                  Text(
                    resultInfo['desc'],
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
                          "S-AI（Status Anxiety Inventory）旨在评估受试者当前的焦虑感受（如紧张、忧虑、神经质）。系统已自动处理反向计分题项。",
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
                            "本测试仅用于反映当前状态，并非临床诊断。如您感到强烈的恐慌或身体不适（心悸、呼吸困难），请立即就医。",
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
// 6. 题目卡片组件
// ----------------------
class QuestionCard extends StatelessWidget {
  final int index;
  final String questionText;
  final bool isReverse;
  final int? selectedValue;
  final Color activeColor;
  final Function(int) onSelect;

  const QuestionCard({
    super.key,
    required this.index,
    required this.questionText,
    required this.isReverse,
    required this.selectedValue,
    required this.activeColor,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final bool isAnswered = selectedValue != null;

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
              children: commonOptions.map((opt) {
                final int val = opt['value'];
                final bool isSelected = selectedValue == val;

                return InkWell(
                  onTap: () => onSelect(val),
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
                          Icon(Icons.check_circle, color: activeColor, size: 20)
                        else
                          Icon(Icons.circle_outlined, color: Colors.grey[300], size: 20),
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