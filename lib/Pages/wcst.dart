import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:math';
import 'package:cognitive_psychological_assessment_system/Common/Utils/record_manager.dart';
import 'package:epstudio_sdk_flutter/epstudio_sdk_flutter.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import '../Colors/app_style.dart';
import '../States/global_state.dart';

// 初始化全局状态
final GlobalState globalState = GlobalState.getInstance();

// 初始化通用参数和设备ID
Future<Map> initCommonParamsDeviceId() async {
  final defaultParams = {
    'deviceId': "",
  };
  final params = await globalState.loadGameParams('common_params_deviceId', defaultParams);
  return params;
}

// ---------------------------------------------------------------------------
// 1. 数据模型与枚举
// ---------------------------------------------------------------------------

enum AttributeColor { red, green, yellow, blue }
enum AttributeShape { triangle, star, cross, circle }
enum Rule { color, shape, number }
enum AppState { welcome, playing, result }

class CardModel {
  final AttributeColor color;
  final AttributeShape shape;
  final int number;

  CardModel({required this.color, required this.shape, required this.number});

  bool matches(CardModel other, Rule rule) {
    switch (rule) {
      case Rule.color: return color == other.color;
      case Rule.shape: return shape == other.shape;
      case Rule.number: return number == other.number;
    }
  }
}

// 记录每一次点击
class InteractionRecord {
  final int cardIndex;
  final bool isCorrect;
  final int reactionTimeMs;

  InteractionRecord(this.cardIndex, this.isCorrect, this.reactionTimeMs);
}

// ---------------------------------------------------------------------------
// 2. 主程序入口
// ---------------------------------------------------------------------------

void main() {
  runApp(const WCSTApp());
}

class WCSTApp extends StatelessWidget {
  const WCSTApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'WCST Pro',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        // 使用更鲜亮的蓝色作为主色调
        primaryColor: const Color(0xFF0F62FE),
        scaffoldBackgroundColor: const Color(0xFFF4F7FB),
        fontFamily: 'Roboto',
      ),
      home: const WCSTMainController(),
    );
  }
}

// ---------------------------------------------------------------------------
// 3. 全局控制器
// ---------------------------------------------------------------------------

class WCSTMainController extends StatefulWidget {
  final bool fromSetting;
  const WCSTMainController({super.key, this.fromSetting = false});

  @override
  State<WCSTMainController> createState() => _WCSTMainControllerState();
}

class _WCSTMainControllerState extends State<WCSTMainController> {
  AppState _currentState = AppState.welcome;
  Map<String, dynamic> _gameResults = {};

  void _startGame() {
    setState(() {
      _currentState = AppState.playing;
    });
  }

  void _endGame(Map<String, dynamic> results) {
    setState(() {
      _gameResults = results;
      _currentState = AppState.result;
    });
  }

  void _quitGame() {
    setState(() {
      _currentState = AppState.welcome;
    });
  }

  Widget _buildInstructionRow(IconData icon, String title, String desc) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: const Color(0xFFEFF6FF), borderRadius: BorderRadius.circular(8)),
            child: Icon(icon, color: const Color(0xFF0F62FE), size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(desc, style: const TextStyle(fontSize: 13, color: AppStyle.textSub)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.fromSetting) {
      bool fromSetting = context.select((GlobalState globalState) => globalState.fromSetting);
      return Scaffold(
        backgroundColor: AppStyle.bg,
        body: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      children: [
                        fromSetting ? Column(
                          children: [
                            // 信息卡片
                            Container(
                              padding: const EdgeInsets.all(24),
                              decoration: AppStyle.cardDecoration,
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(color: Colors.teal[50], borderRadius: BorderRadius.circular(12)),
                                    child: const Icon(Icons.category, color: Colors.teal, size: 32),
                                  ),
                                  const SizedBox(width: 16),
                                  const Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text("秘密规则分类测验", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                                        SizedBox(height: 4),
                                        Text("测量认知灵活性与规则转换能力，前额叶功能的重要指标。\n"
                                            "屏幕上会显示卡片，您需要根据隐含规则将卡片分类，系统会给予反馈但不会告知规则。",
                                            style: TextStyle(color: AppStyle.textSub, fontSize: 13, height: 1.4)),
                                      ],
                                    ),
                                  )
                                ],
                              ),
                            ),
                            const SizedBox(height: 20),
                            // 游戏说明卡片
                            Container(
                              padding: const EdgeInsets.all(24),
                              decoration: AppStyle.cardDecoration,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text("游戏说明", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                                  const SizedBox(height: 16),
                                  _buildInstructionRow(Icons.touch_app, "操作说明", "将下方的卡片与上方4张示例卡片中的一张进行匹配。"),
                                  _buildInstructionRow(Icons.lightbulb, "规则提示", "系统不会告诉你匹配规则（颜色、形状或数量），但会告诉你对错。"),
                                  _buildInstructionRow(Icons.change_circle, "注意变化", "请根据反馈推断规则。规则会在测试过程中突然改变。"),
                                ],
                              ),
                            ),
                            // const SizedBox(height: 20),
                            // // 全局参数说明
                            // Container(
                            //   padding: const EdgeInsets.all(24),
                            //   decoration: AppStyle.cardDecoration,
                            //   child: Column(
                            //     crossAxisAlignment: CrossAxisAlignment.start,
                            //     children: [
                            //       const Text("参数说明", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                            //       const SizedBox(height: 16),
                            //       const Text("该游戏无需额外配置参数，使用全局设置即可：", style: TextStyle(fontSize: 14, color: AppStyle.textSub)),
                            //       const SizedBox(height: 12),
                            //       const Text("• 总时间：从全局设置获取", style: TextStyle(fontSize: 14, color: AppStyle.textSub)),
                            //       const Text("• 总题目：从全局设置获取", style: TextStyle(fontSize: 14, color: AppStyle.textSub)),
                            //       const Text("• 难度进阶：从全局设置获取", style: TextStyle(fontSize: 14, color: AppStyle.textSub)),
                            //     ],
                            //   ),
                            // ),
                          ],
                        ) : Container(),
                      ],
                    ),
                  ),
                ),
              );
            }
        ),
      );
    }

    switch (_currentState) {
      case AppState.welcome:
        return WelcomeScreen(onStart: _startGame);
      case AppState.playing:
        return GameScreen(onGameOver: _endGame, onQuit: _quitGame);
      case AppState.result:
        return ResultScreen(results: _gameResults, onRestart: _quitGame);
    }
  }
}

// ---------------------------------------------------------------------------
// 4. 欢迎页面
// ---------------------------------------------------------------------------

class WelcomeScreen extends StatelessWidget {
  final VoidCallback onStart;

  const WelcomeScreen({super.key, required this.onStart});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Container(
          // constraints: const BoxConstraints(maxWidth: 700),
          padding: const EdgeInsets.all(40),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 120, height: 120,
                decoration: BoxDecoration(color: AppStyle.secondaryBlue, borderRadius: BorderRadius.circular(60)),
                child: const Icon(Icons.category, size: 60, color: Colors.teal),
              ),
              const SizedBox(height: 32),
              const Text("任务说明: 秘密规则", style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
              const SizedBox(height: 24),
              const Text(
                "本次测试中，屏幕上会显示不同的卡片。\n\n" 
                    "请根据隐含规则将下方的卡片与上方4张示例卡片中的一张进行匹配。\n\n" 
                    "系统会告诉你对错，但不会告诉你匹配规则（颜色、形状或数量）。\n\n" 
                    "请根据反馈推断规则，注意：规则会在测试过程中突然改变。",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, height: 1.6, color: Colors.black87),
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: () async {
                    Map params = await initCommonParamsDeviceId();
                    if (params['deviceId'] != '') {
                      if (globalState.isDeviceConnected(params['deviceId'])) {
                        // 使用安全的录制方法，处理底层状态机异常
                        bool success = await RecordManager.instance.safeStartRecord();
                        if (!success) {
                          EasyLoading.showToast("录制启动失败");
                          return;
                        }
                        onStart();
                      } else {
                        EasyLoading.showToast("请连接设备");
                        return;
                      }
                    } else {
                      EasyLoading.showToast("请添加设备");
                      return;
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppStyle.primaryBlue,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 10,
                  ),
                  child: const Text("开始测评", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 5. 游戏主界面
// ---------------------------------------------------------------------------

class GameScreen extends StatefulWidget {
  final Function(Map<String, dynamic>) onGameOver;
  final VoidCallback onQuit;

  const GameScreen({super.key, required this.onGameOver, required this.onQuit});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  final int _targetConsecutive = 10;
  final int _maxCategories = 6;
  final int _maxCards = 128;

  late List<CardModel> _keyCards;
  late List<CardModel> _deck;
  CardModel? _currentCard;

  Rule _currentRule = Rule.color;
  Rule? _prevRule;

  int _consecutiveCorrect = 0;
  int _categoriesCompleted = 0;
  int _cardsUsed = 0;
  int _totalCorrect = 0;
  int _totalErrors = 0;
  int _perseverativeErrors = 0;

  List<InteractionRecord> _history = [];
  DateTime? _cardAppearTime;

  String _feedbackMsg = " ";
  Color _feedbackColor = Colors.transparent;
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    _initGame();
  }

  void _initGame() {
    _keyCards = [
      CardModel(color: AttributeColor.red, shape: AttributeShape.triangle, number: 1),
      CardModel(color: AttributeColor.green, shape: AttributeShape.star, number: 2),
      CardModel(color: AttributeColor.yellow, shape: AttributeShape.cross, number: 3),
      CardModel(color: AttributeColor.blue, shape: AttributeShape.circle, number: 4),
    ];
    _deck = _generateDeck(128);
    _dealNext();
  }

  List<CardModel> _generateDeck(int count) {
    var rng = Random();
    return List.generate(count, (_) => CardModel(
      color: AttributeColor.values[rng.nextInt(4)],
      shape: AttributeShape.values[rng.nextInt(4)],
      number: rng.nextInt(4) + 1,
    ));
  }

  void _dealNext() {
    if (_cardsUsed >= _maxCards || _deck.isEmpty) {
      _finish("卡片耗尽");
      return;
    }
    setState(() {
      _currentCard = _deck.removeAt(0);
      _cardsUsed++;
      _cardAppearTime = DateTime.now();
      _isProcessing = false;
      _feedbackMsg = " ";
    });
  }

  void _handleSelect(int keyIndex) {
    if (_isProcessing || _currentCard == null) return;

    int reactionTime = DateTime.now().difference(_cardAppearTime!).inMilliseconds;

    setState(() { _isProcessing = true; });

    CardModel keyCard = _keyCards[keyIndex];
    bool correct = _currentCard!.matches(keyCard, _currentRule);

    _history.add(InteractionRecord(_cardsUsed, correct, reactionTime));

    if (correct) {
      _totalCorrect++;
      _consecutiveCorrect++;
      _feedbackMsg = "正确!";
      _feedbackColor = Colors.green[700]!;

      if (_consecutiveCorrect >= _targetConsecutive) {
        _categoriesCompleted++;
        _prevRule = _currentRule;
        _consecutiveCorrect = 0;
        if (_currentRule == Rule.color) _currentRule = Rule.shape;
        else if (_currentRule == Rule.shape) _currentRule = Rule.number;
        else _currentRule = Rule.color;
      }
    } else {
      _totalErrors++;
      _consecutiveCorrect = 0;
      _feedbackMsg = "错误!";
      _feedbackColor = Colors.red[700]!;
      if (_prevRule != null && _currentCard!.matches(keyCard, _prevRule!)) {
        _perseverativeErrors++;
      }
    }

    if (_categoriesCompleted >= _maxCategories) {
      Future.delayed(const Duration(milliseconds: 500), () => _finish("任务完成"));
      return;
    }

    Future.delayed(const Duration(milliseconds: 700), _dealNext);
  }

  void _finish(String reason) async {
    int score = 400 + (_categoriesCompleted * 500) - (_totalErrors * 5) - (_perseverativeErrors * 15);
    if (score < 0) score = 0;
    if (score > 4800) score = 4892;

    // ===== 关键修复：无条件停止录制 =====
    // 只要有录制在进行，就必须停止，不管设备是否还连接
    print('🛑 [WCST] _finish 被调用，准备停止录制');
    await RecordManager.instance.safeStopRecord();

    widget.onGameOver({
      'score': score.toInt(),
      'accuracy': _cardsUsed == 0 ? 0.0 : (_totalCorrect / _cardsUsed),
      'perseverative': _perseverativeErrors,
      'history': _history,
    });
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        return false;
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.black54),
            onPressed: () {
              showDialog(context: context, builder: (c) => AlertDialog(
                title: const Text("确认退出"),
                content: const Text("当前测评进度将丢失。"),
                actions: [
                  TextButton(onPressed: ()=>Navigator.pop(c), child: const Text("取消")),
                  TextButton(onPressed: () async {
                    // ===== 关键修复：无条件停止录制 =====
                    print('🛑 [WCST] 退出游戏，准备停止录制');
                    await RecordManager.instance.safeStopRecord();
                    Navigator.pop(c);
                    widget.onQuit();
                  }, child: const Text("退出", style: TextStyle(color: Colors.red))),
                ],
              ));
            },
          ),
          title: Text("进度 $_cardsUsed/$_maxCards", style: const TextStyle(color: Colors.black87, fontSize: 16)),
          centerTitle: true,
          backgroundColor: Colors.white,
          elevation: 1,
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(child: Text("阶段: $_categoriesCompleted", style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.bold))),
            )
          ],
        ),
        body: LayoutBuilder(
            builder: (context, constraints) {
              bool isSmall = constraints.maxHeight < 550;
              double topSize = isSmall ? 50 : 65;
              double bottomSize = isSmall ? 85 : 110;

              return Column(
                children: [
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: List.generate(4, (i) => GestureDetector(
                      onTap: () => _handleSelect(i),
                      child: PlayingCard(model: _keyCards[i], size: topSize),
                    )),
                  ),
                  const Spacer(),
                  Text(_feedbackMsg, style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: _feedbackColor)),
                  const Spacer(),
                  if (_currentCard != null)
                    PlayingCard(model: _currentCard!, size: bottomSize, isActive: true)
                  else
                    SizedBox(height: bottomSize * 1.4),
                  const Spacer(),
                  const SizedBox(height: 10),
                ],
              );
            }
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 6. 结果页面 (关键修复：布局)
// ---------------------------------------------------------------------------

class ResultScreen extends StatelessWidget {
  final Map<String, dynamic> results;
  final VoidCallback onRestart;

  const ResultScreen({super.key, required this.results, required this.onRestart});

  @override
  Widget build(BuildContext context) {
    int score = results['score'];
    double accuracy = results['accuracy'];
    int pe = results['perseverative'];
    List<InteractionRecord> history = results['history'];

    double avgTime = 0;
    if (history.isNotEmpty) {
      avgTime = history.map((e) => e.reactionTimeMs).reduce((a, b) => a + b) / history.length;
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FB),
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.black),
        onPressed: () async {
            // ===== 关键修复：无条件停止录制 =====
            print('🛑 [WCST] 返回主页，准备停止录制');
            await RecordManager.instance.safeStopRecord();
            onRestart();
          }
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text("测评报告", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // 顶部总分卡片
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 24),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF0F62FE), Color(0xFF0043CE)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(color: Colors.blue.withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 5))
                ],
              ),
              child: Column(
                children: [
                  const Text("认知综合评分", style: TextStyle(color: Colors.white70, fontSize: 13)),
                  const SizedBox(height: 5),
                  Text("$score", style: const TextStyle(color: Colors.white, fontSize: 48, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      score > 4000 ? "表现优秀" : (score > 2500 ? "表现良好" : "一般水平"),
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  )
                ],
              ),
            ),

            const SizedBox(height: 16),

            // 统计指标行 (修复了溢出Bug)
            Row(
              children: [
                _buildStatCard(Icons.check_circle, Colors.green, "${(accuracy * 100).toInt()}%", "正确率"),
                const SizedBox(width: 10),
                _buildStatCard(Icons.timer, Colors.orange, "${avgTime.toInt()}ms", "平均反应"),
                const SizedBox(width: 10),
                _buildStatCard(Icons.warning_rounded, Colors.purple, "$pe", "固着错误"),
              ],
            ),

            const SizedBox(height: 16),

            // 图表
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("反应趋势 (RT Trace)", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 150,
                    width: double.infinity,
                    child: CustomPaint(painter: ChartPainter(history)),
                  ),
                  const SizedBox(height: 8),
                  const Center(child: Text("试次序列", style: TextStyle(color: Colors.grey, fontSize: 10))),
                ],
              ),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  // 修复版：增加了高度(110)并减小了Padding(10)，防止溢出
  Widget _buildStatCard(IconData icon, Color color, String value, String label) {
    return Expanded(
      child: Container(
        height: 110, // 增加高度
        padding: const EdgeInsets.all(10), // 减小内边距
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 6), // 减小间距
            FittedBox( // 防止文字过大溢出
              fit: BoxFit.scaleDown,
              child: Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 7. 自定义绘图
// ---------------------------------------------------------------------------

class ChartPainter extends CustomPainter {
  final List<InteractionRecord> data;
  ChartPainter(this.data);

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty) return;

    final paintLine = Paint()
      ..color = const Color(0xFF0F62FE)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    int maxTime = data.map((e) => e.reactionTimeMs).reduce(max);
    if (maxTime < 1000) maxTime = 1000;

    // 取最近30个点
    List<InteractionRecord> drawData = data.length > 30 ? data.sublist(data.length - 30) : data;
    double stepX = size.width / (drawData.length <= 1 ? 1 : drawData.length - 1);

    Path path = Path();
    List<Offset> points = [];

    for (int i = 0; i < drawData.length; i++) {
      double x = i * stepX;
      double normalizedY = (drawData[i].reactionTimeMs / maxTime);
      if (normalizedY > 1) normalizedY = 1;
      // 留出上下边距，不要画满
      double y = size.height - (normalizedY * (size.height * 0.7)) - 10;

      points.add(Offset(x, y));
      if (i == 0) path.moveTo(x, y);
      else path.lineTo(x, y);
    }

    // 辅助线
    Paint gridP = Paint()..color = Colors.grey.withOpacity(0.1)..strokeWidth = 1;
    canvas.drawLine(Offset(0, size.height-10), Offset(size.width, size.height-10), gridP);

    canvas.drawPath(path, paintLine);

    Paint dotP = Paint()..style = PaintingStyle.fill;
    for (int i=0; i<points.length; i++) {
      dotP.color = drawData[i].isCorrect ? const Color(0xFF0F62FE) : Colors.red;
      canvas.drawCircle(points[i], 3, dotP); // 点稍微画小一点
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => true;
}

class PlayingCard extends StatelessWidget {
  final CardModel model;
  final bool isActive;
  final double size;

  const PlayingCard({super.key, required this.model, this.isActive = false, this.size = 65});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size * 1.4,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade300, width: 1),
        boxShadow: isActive ? [const BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 3))] : [],
      ),
      child: CustomPaint(painter: ShapePainter(model)),
    );
  }
}

class ShapePainter extends CustomPainter {
  final CardModel model;
  ShapePainter(this.model);

  @override
  void paint(Canvas canvas, Size size) {
    Color c;
    switch(model.color) {
      case AttributeColor.red: c = const Color(0xFFD32F2F); break;
      case AttributeColor.green: c = const Color(0xFF2E7D32); break;
      case AttributeColor.yellow: c = const Color(0xFFF9A825); break;
      case AttributeColor.blue: c = const Color(0xFF1565C0); break;
    }
    Paint paint = Paint()..color = c..style = PaintingStyle.fill;

    double itemSize = size.width * 0.45; // 稍微调大一点形状
    List<Offset> pos = _getPos(size, itemSize, model.number);

    for (var p in pos) {
      canvas.save();
      canvas.translate(p.dx, p.dy);
      _drawShape(canvas, itemSize, paint, model.shape);
      canvas.restore();
    }
  }

  List<Offset> _getPos(Size size, double s, int n) {
    double cx = size.width / 2, cy = size.height / 2, off = s * 0.55;
    if (n==1) return [Offset(cx, cy)];
    if (n==2) return [Offset(cx, cy-off), Offset(cx, cy+off)];
    if (n==3) return [Offset(cx, cy-off*1.2), Offset(cx-off, cy+off), Offset(cx+off, cy+off)];
    return [Offset(cx-off*0.8, cy-off*0.8), Offset(cx+off*0.8, cy-off*0.8), Offset(cx-off*0.8, cy+off*0.8), Offset(cx+off*0.8, cy+off*0.8)];
  }

  void _drawShape(Canvas cvs, double s, Paint p, AttributeShape shape) {
    double r = s/2;
    if (shape == AttributeShape.circle) cvs.drawCircle(Offset.zero, r*0.85, p);
    else if (shape == AttributeShape.triangle) {
      Path path = Path()..moveTo(0, -r*0.9)..lineTo(r*0.9, r*0.8)..lineTo(-r*0.9, r*0.8)..close();
      cvs.drawPath(path, p);
    } else if (shape == AttributeShape.cross) {
      cvs.drawRect(Rect.fromCenter(center: Offset.zero, width: r*0.35, height: r*1.9), p);
      cvs.drawRect(Rect.fromCenter(center: Offset.zero, width: r*1.9, height: r*0.35), p);
    } else {
      Path path = Path();
      double step = pi/5;
      for(int i=0; i<10; i++) { // star
        double R = i%2==0 ? r*0.95 : r*0.4;
        path.lineTo(R*cos(i*step - pi/2), R*sin(i*step - pi/2));
      }
      path.close();
      cvs.drawPath(path, p);
    }
  }
  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}