import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';

void main() {
  runApp(const BisBasApp());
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
class BisBasApp extends StatelessWidget {
  const BisBasApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'BIS/BAS Assessment',
      scrollBehavior: AppScrollBehavior(),
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF5F7FA),
        // 参考截图：BIS/BAS 分配为青色/Teal
        primaryColor: const Color(0xFF26A69A),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF26A69A),
          background: const Color(0xFFF5F7FA),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          elevation: 0.5,
          scrolledUnderElevation: 0,
        ),
      ),
      home: const BisBasAssessmentPage(),
    );
  }
}

// ----------------------
// 3. 数据定义 (Carver & White, 1994)
// ----------------------
// 24个条目，包含4个填充项(Filler)
// Types:
// - BIS: 行为抑制 (Item 2, 8, 13, 16, 19, 22, 24)
// - BAS_DRIVE: 驱力 (Item 3, 9, 12, 21)
// - BAS_FUN: 娱乐追求 (Item 5, 10, 15, 20)
// - BAS_REWARD: 奖赏反应 (Item 4, 7, 14, 18, 23)
// - FILLER: 填充项 (Item 1, 6, 11, 17)

enum QuestionType { bis, basDrive, basFun, basReward, filler }

final List<Map<String, dynamic>> bisBasData = [
  {"id": 1, "text": "1. 对我来说，家庭是生命中最重要的 (Family is most important)", "type": QuestionType.filler, "isReverse": false},
  {"id": 2, "text": "2. 即使我知道有些事情如果不顺利并不是我的错，这仍会让我难过 (Criticism or scolding hurts me)", "type": QuestionType.bis, "isReverse": false},
  {"id": 3, "text": "3. 当我有想要的东西时，我会不惜一切代价去得到它 (I go out of my way to get what I want)", "type": QuestionType.basDrive, "isReverse": false},
  {"id": 4, "text": "4. 当我得到想要的东西时，我会感到兴奋和充满活力 (When I get something I want, I feel excited)", "type": QuestionType.basReward, "isReverse": false},
  {"id": 5, "text": "5. 当有机会做些有趣的事时，我会立刻采取行动 (I act on the spur of the moment)", "type": QuestionType.basFun, "isReverse": false},
  {"id": 6, "text": "6. 我很少花时间去思考这一天过得如何 (I try few things simply for fun)", "type": QuestionType.filler, "isReverse": false},
  {"id": 7, "text": "7. 当看到我喜欢的机会时，我会立即变得兴奋 (When I see an opportunity, I get excited)", "type": QuestionType.basReward, "isReverse": false},
  {"id": 8, "text": "8. 受到批评或责骂会让我这种感觉非常糟糕 (Criticism or scolding hurts me quite a bit)", "type": QuestionType.bis, "isReverse": false},
  {"id": 9, "text": "9. 假如看到有得到某种我想得到的东西的机会时，我会立刻行动 (If I see a chance to get something, I move on it)", "type": QuestionType.basDrive, "isReverse": false},
  {"id": 10, "text": "10. 我经常因为一时兴起而行事 (I will often do things for no other reason than that they might be fun)", "type": QuestionType.basFun, "isReverse": false},
  {"id": 11, "text": "11. 除非万不得已，否则我不会去尝试新的活动 (I check over my work just to be sure)", "type": QuestionType.filler, "isReverse": false},
  {"id": 12, "text": "12. 当我要去争取某样东西时，没有什么能阻挡我 (When I go after something I use a 'no holds barred' approach)", "type": QuestionType.basDrive, "isReverse": false},
  {"id": 13, "text": "13. 当我觉得有些令人不愉快的事要发生时，我会感到很紧张 (I feel pretty worried or upset when think mostly implies)", "type": QuestionType.bis, "isReverse": false},
  {"id": 14, "text": "14. 当好事发生在我身上时，我会受很大的影响 (When good things happen to me, it affects me strongly)", "type": QuestionType.basReward, "isReverse": false},
  {"id": 15, "text": "15. 我常渴望兴奋和新的感觉 (I crave excitement and new sensations)", "type": QuestionType.basFun, "isReverse": false},
  {"id": 16, "text": "16. 如果我认为有些事会如果不顺利，我会变得焦躁不安 (If I think something unpleasant is going to happen I get worked up)", "type": QuestionType.bis, "isReverse": false},
  {"id": 17, "text": "17. 即使在没有威胁的情况下，我也经常担心 (I rarely worry...)", "type": QuestionType.filler, "isReverse": false},
  {"id": 18, "text": "18. 如果我赢得了一场比赛，我会感到非常棒 (When I see an opportunity simply to compete...)", "type": QuestionType.basReward, "isReverse": false},
  {"id": 19, "text": "19. 我担心犯错 (I worry about making mistakes)", "type": QuestionType.bis, "isReverse": false},
  {"id": 20, "text": "20. 我愿意尝试新事物，即使它可能有点冒险 (I'm willing to try something new if it assumes fun)", "type": QuestionType.basFun, "isReverse": false},
  {"id": 21, "text": "21. 当我盯着某个目标时，我会非常投入 (When I go after something I use a 'no holds barred' approach)", "type": QuestionType.basDrive, "isReverse": false},
  // Item 22 在原始量表中通常是 "I have very few fears compared to my friends" -> 反向计分 (如果你不害怕，代表 BIS 低)
  {"id": 22, "text": "22. 和我的朋友相比，我很少感到恐惧 (I have very few fears compared to my friends)", "type": QuestionType.bis, "isReverse": true},
  {"id": 23, "text": "23. 假如我把某事做得很好，我会很乐意继续做下去 (It would excite me to win a contest)", "type": QuestionType.basReward, "isReverse": false},
  {"id": 24, "text": "24. 如果我把某人惹恼了，我会感到很烦躁 (I feel worried when I think I have done poorly at something)", "type": QuestionType.bis, "isReverse": false},
];

// 统一选项：1-4分
final List<Map<String, dynamic>> commonOptions = [
  {"label": "1 - 非常不同意 (Very False)", "value": 1},
  {"label": "2 - 有点不同意 (Somewhat False)", "value": 2},
  {"label": "3 - 有点同意 (Somewhat True)", "value": 3},
  {"label": "4 - 非常同意 (Very True)", "value": 4},
];

// ----------------------
// 4. 测评主页面
// ----------------------
class BisBasAssessmentPage extends StatefulWidget {
  const BisBasAssessmentPage({super.key});

  @override
  State<BisBasAssessmentPage> createState() => _BisBasAssessmentPageState();
}

class _BisBasAssessmentPageState extends State<BisBasAssessmentPage> {
  final Map<int, int> _answers = {};
  final ScrollController _scrollController = ScrollController();

  bool get isComplete => _answers.length == bisBasData.length;

  /// 计算各类得分
  Map<String, int> calculateScores() {
    int bis = 0;
    int basDrive = 0;
    int basFun = 0;
    int basReward = 0;

    _answers.forEach((index, value) {
      final item = bisBasData[index];
      final type = item['type'] as QuestionType;
      final isReverse = item['isReverse'] as bool;

      // 如果反向计分：1->4, 2->3, 3->2, 4->1
      int score = isReverse ? (5 - value) : value;

      switch (type) {
        case QuestionType.bis:
          bis += score;
          break;
        case QuestionType.basDrive:
          basDrive += score;
          break;
        case QuestionType.basFun:
          basFun += score;
          break;
        case QuestionType.basReward:
          basReward += score;
          break;
        case QuestionType.filler:
        // 填充项不计分
          break;
      }
    });

    return {
      "bis": bis,
      "basDrive": basDrive,
      "basFun": basFun,
      "basReward": basReward,
    };
  }

  Future<void> _submit() async {
    if (!isComplete) {
      int firstUnanswered = -1;
      for (int i = 0; i < bisBasData.length; i++) {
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

    final scores = calculateScores();

    final bool? shouldReset = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AssessmentResultPage(scores: scores),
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
              // Icon: 两个箭头，表示 Interact/Exchange
              child: Icon(Icons.compare_arrows_rounded, color: primaryColor),
            ),
            const SizedBox(width: 12),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('BIS/BAS',
                    style:
                    TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                Text('Behavioral Inhibition/Activation',
                    style: TextStyle(fontSize: 11, color: Colors.grey)),
              ],
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          // 指导语
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            color: Colors.white,
            child: const Text(
              "请阅读以下陈述，并选择最符合您通常情况的选项。",
              style: TextStyle(color: Colors.grey, height: 1.5, fontSize: 13),
            ),
          ),
          // 题目列表
          Expanded(
            child: ListView.separated(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: bisBasData.length,
              separatorBuilder: (ctx, index) => const SizedBox(height: 16),
              itemBuilder: (context, index) {
                final data = bisBasData[index];
                return QuestionCard(
                  index: index,
                  questionText: data['text'],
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
                  "进度: ${_answers.length}/${bisBasData.length}",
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
                    value: _answers.length / bisBasData.length,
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
  final Map<String, int> scores;

  const AssessmentResultPage({
    super.key,
    required this.scores,
  });

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).primaryColor;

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
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "您的多维度得分",
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1F2937)),
            ),
            const SizedBox(height: 16),

            // BIS Card (抑制系统)
            _buildResultCard(
              context,
              title: "BIS - 行为抑制系统",
              score: scores['bis']!,
              range: "7 - 28", // 7 items * 4
              desc: "反映对惩罚、新异刺激或无奖赏信号的敏感性。高分者易产生焦虑、恐惧、沮丧。",
              color: Colors.indigo,
              icon: Icons.back_hand_outlined,
            ),

            const SizedBox(height: 24),
            const Text(
              "BAS - 行为激活系统 (三维度)",
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1F2937)),
            ),
            const SizedBox(height: 16),

            // BAS Drive
            _buildResultCard(
              context,
              title: "BAS - 驱力 (Drive)",
              score: scores['basDrive']!,
              range: "4 - 16", // 4 items * 4
              desc: "反映对目标的坚持不懈和追求奖赏的动力。",
              color: const Color(0xFFEF5350), // Red specific for Drive
              icon: Icons.directions_run,
            ),
            const SizedBox(height: 12),

            // BAS Reward
            _buildResultCard(
              context,
              title: "BAS - 奖赏反应 (Reward)",
              score: scores['basReward']!,
              range: "5 - 20", // 5 items * 4
              desc: "反映对积极奖赏信号的预期或获得奖赏时的反应/兴奋程度。",
              color: const Color(0xFFFFCA28), // Amber
              icon: Icons.emoji_events_outlined,
            ),
            const SizedBox(height: 12),

            // BAS Fun
            _buildResultCard(
              context,
              title: "BAS - 娱乐追求 (Fun Seeking)",
              score: scores['basFun']!,
              range: "4 - 16", // 4 items * 4
              desc: "反映对新奇事物、冲动性奖赏的渴望和自发性。",
              color: const Color(0xFF66BB6A), // Green
              icon: Icons.celebration_outlined,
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
                      Icon(Icons.feed_outlined, color: primaryColor),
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
                    "BIS/BAS 理论认为人格建立在两个独立的动机系统之上。BAS 调节食欲性动机（趋向），BIS 调节厌恶性动机（回避）。\n由于该量表没有绝对的临床“诊断线”，请将得分与您过去的基线或同龄人群体进行相对比较。",
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.6,
                      color: Colors.grey[800],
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

  Widget _buildResultCard(BuildContext context,
      {required String title,
        required int score,
        required String range,
        required String desc,
        required Color color,
        required IconData icon}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.08),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border(left: BorderSide(color: color, width: 4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Icon(icon, color: color, size: 22),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  "$score 分",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: color,
                    fontSize: 16,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            desc,
            style: TextStyle(fontSize: 13, color: Colors.grey[700], height: 1.4),
          ),
          const SizedBox(height: 8),
          Text("得分范围: $range", style: TextStyle(fontSize: 12, color: Colors.grey[400])),
        ],
      ),
    );
  }
}

// ----------------------
// 6. 题目卡片组件 (共用)
// ----------------------
class QuestionCard extends StatelessWidget {
  final int index;
  final String questionText;
  final int? selectedValue;
  final Color activeColor;
  final Function(int) onSelect;

  const QuestionCard({
    super.key,
    required this.index,
    required this.questionText,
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