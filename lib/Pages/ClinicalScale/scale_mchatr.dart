import 'package:flutter/material.dart';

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

// ==========================================
// 4. 主测评页面
// ==========================================
class MChatAssessmentPage extends StatefulWidget {
  const MChatAssessmentPage({super.key});

  @override
  State<MChatAssessmentPage> createState() => _MChatAssessmentPageState();
}

class _MChatAssessmentPageState extends State<MChatAssessmentPage> {
  final Map<int, bool> _answers = {};
  final ScrollController _scrollController = ScrollController();

  int get riskScore {
    int score = 0;
    _answers.forEach((index, answer) {
      final item = mChatQuestions[index];
      if (item.isRiskIfYes && answer == true) score++;
      else if (!item.isRiskIfYes && answer == false) score++;
    });
    return score;
  }

  double get progress => mChatQuestions.isEmpty ? 0 : _answers.length / mChatQuestions.length;

  void _submit() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => MChatReportPage(totalScore: riskScore, answers: _answers),
      ),
    );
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
                  onAnswer: (val) => setState(() => _answers[index] = val),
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
                    color: _answers.length == mChatQuestions.length ? primaryColor : Colors.grey,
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
              child: const Text(
                "查看结果",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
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
  final bool? answer; // true=是(Check), false=否(Close)
  final Color activeColor;
  final Function(bool) onAnswer;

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
                value: false,
                icon: Icons.close,
                // 选中时给一点红色提示，未选中灰色
                activeBgColor: Colors.grey[700]!,
              ),
              const SizedBox(width: 12),
              // "是" 按钮 (True)
              _buildSquareBtn(
                value: true,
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

  Widget _buildSquareBtn({required bool value, required IconData icon, required Color activeBgColor}) {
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
// 6. 报告页面 (保持不变，用于展示结果)
// ==========================================
class MChatReportPage extends StatelessWidget {
  final int totalScore;
  final Map<int, bool> answers;

  const MChatReportPage({super.key, required this.totalScore, required this.answers});

  Map<String, dynamic> getRiskStatus(int score) {
    if (score <= 2) return {"level": "低风险", "color": Colors.green, "desc": "筛查通过。"};
    if (score <= 7) return {"level": "中等风险", "color": Colors.orange, "desc": "建议进行随访面谈(Follow-up)。"};
    return {"level": "高风险", "color": Colors.red, "desc": "建议立即转诊进行诊断评估。"};
  }

  @override
  Widget build(BuildContext context) {
    final status = getRiskStatus(totalScore);
    return Scaffold(
      appBar: AppBar(title: const Text("筛查报告")),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(30),
              decoration: BoxDecoration(
                color: status['color'],
                borderRadius: BorderRadius.circular(20),
                boxShadow: [BoxShadow(color: status['color'].withOpacity(0.4), blurRadius: 10, offset: const Offset(0, 5))],
              ),
              child: Column(
                children: [
                  const Text("筛查得分 (异常项)", style: TextStyle(color: Colors.white70)),
                  Text("$totalScore / 20", style: const TextStyle(color: Colors.white, fontSize: 48, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    decoration: BoxDecoration(color: Colors.black12, borderRadius: BorderRadius.circular(20)),
                    child: Text(status['level'], style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                  )
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text(status['desc'], style: const TextStyle(fontSize: 16, height: 1.5), textAlign: TextAlign.center),
            const Spacer(),
            SizedBox(width: double.infinity, height: 50, child: OutlinedButton(onPressed: ()=>Navigator.pop(context), child: const Text("关闭")))
          ],
        ),
      ),
    );
  }
}