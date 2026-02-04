import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';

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
  {"word": "1. 感兴趣的 (Interested)", "type": "PA", "options": panasOptions},
  {"word": "2. 心烦意乱的 (Distressed)", "type": "NA", "options": panasOptions},
  {"word": "3. 兴奋的 (Excited)", "type": "PA", "options": panasOptions},
  {"word": "4. 难过的 (Upset)", "type": "NA", "options": panasOptions},
  {"word": "5. 坚强的 (Strong)", "type": "PA", "options": panasOptions},
  {"word": "6. 内疚的 (Guilty)", "type": "NA", "options": panasOptions},
  {"word": "7. 害怕的 (Scared)", "type": "NA", "options": panasOptions},
  {"word": "8. 敌意的 (Hostile)", "type": "NA", "options": panasOptions},
  {"word": "9. 热情的 (Enthusiastic)", "type": "PA", "options": panasOptions},
  {"word": "10. 自豪的 (Proud)", "type": "PA", "options": panasOptions},
  {"word": "11. 易怒的 (Irritable)", "type": "NA", "options": panasOptions},
  {"word": "12. 警觉的 (Alert)", "type": "PA", "options": panasOptions},
  {"word": "13. 羞愧的 (Ashamed)", "type": "NA", "options": panasOptions},
  {"word": "14. 受鼓舞的 (Inspired)", "type": "PA", "options": panasOptions},
  {"word": "15. 紧张的 (Nervous)", "type": "NA", "options": panasOptions},
  {"word": "16. 坚定的 (Determined)", "type": "PA", "options": panasOptions},
  {"word": "17. 专注的 (Attentive)", "type": "PA", "options": panasOptions},
  {"word": "18. 设计不安的 (Jittery)", "type": "NA", "options": panasOptions},
  {"word": "19. 活跃的 (Active)", "type": "PA", "options": panasOptions},
  {"word": "20. 恐惧的 (Afraid)", "type": "NA", "options": panasOptions},
];

// PANAS 使用 5 点量表 (1-5)
final List<Map<String, dynamic>> panasOptions = [
  {"label": "1 - 几乎没有 (Very slightly or not at all)", "score": 1},
  {"label": "2 - 比较少 (A little)", "score": 2},
  {"label": "3 - 中等程度 (Moderately)", "score": 3},
  {"label": "4 - 比较多 (Quite a bit)", "score": 4},
  {"label": "5 - 极其多 (Extremely)", "score": 5},
];

// ----------------------
// 4. 测评主页面
// ----------------------
class PANASAssessmentPage extends StatefulWidget {
  const PANASAssessmentPage({super.key});

  @override
  State<PANASAssessmentPage> createState() => _PANASAssessmentPageState();
}

class _PANASAssessmentPageState extends State<PANASAssessmentPage> {
  final Map<int, int> _answers = {};
  final ScrollController _scrollController = ScrollController();

  bool get isComplete => _answers.length == panasData.length;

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

    _answers.forEach((index, score) {
      String type = panasData[index]['type'];
      if (type == 'PA') {
        paScore += score;
      } else {
        naScore += score;
      }
    });

    final bool? shouldReset = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AssessmentResultPage(
          paScore: paScore,
          naScore: naScore,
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
  final int paScore;
  final int naScore;

  const AssessmentResultPage({
    super.key,
    required this.paScore,
    required this.naScore,
  });

  @override
  Widget build(BuildContext context) {
    // PANAS 没有绝对的临床分割点，通常与常模比较
    // 假设的常模参考（基于一般人群）：PA平均约 30-35，NA平均约 15-20

    final primaryColor = Theme.of(context).primaryColor;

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
        child: Column(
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
                    color: primaryColor.withOpacity(0.1),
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
                        context: context,
                        label: "正性情感 (PA)",
                        score: paScore,
                        maxScore: 50,
                        color: const Color(0xFF388E3C), // Green for positive
                        icon: Icons.add_circle_outline,
                      ),
                      Container(width: 1, height: 80, color: Colors.grey[200]),
                      // 负性分数展示
                      _buildScoreColumn(
                        context: context,
                        label: "负性情感 (NA)",
                        score: naScore,
                        maxScore: 50,
                        color: const Color(0xFFD32F2F), // Red for negative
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
                      _getInterpretationSummary(paScore, naScore),
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 14, color: Colors.black87),
                    ),
                  )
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
                      Icon(Icons.info_outline_rounded,
                          color: primaryColor),
                      const SizedBox(width: 8),
                      Text("指标解读",
                          style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey[800])),
                    ],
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
                  Divider(color: Colors.grey[200]),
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
              backgroundColor: primaryColor,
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

  Widget _buildScoreColumn({
    required BuildContext context,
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

  String _getInterpretationSummary(int pa, int na) {
    // 简易解读逻辑
    String paText = pa > 35 ? "较高" : (pa < 25 ? "较低" : "平均水平");
    String naText = na > 25 ? "较高" : (na < 15 ? "较低" : "平均水平");

    return "您的结果显示：正性情感(PA)处于**$paText**，负性情感(NA)处于**$naText**。";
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