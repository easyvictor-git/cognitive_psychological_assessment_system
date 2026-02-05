import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../States/global_state.dart';
import 'mole_config.dart';

final GlobalState globalState = GlobalState.getInstance();

// 入口页面类
class MolePage extends StatelessWidget {
  const MolePage({super.key});

  // 加载游戏参数
  Future<Map<String, dynamic>> _loadGameParams() async {
    final defaultParams = {
      'distractorType': 1, // 默认无干扰
      'stimulusDuration': 8, // 默认最长时间
      'distractorProb': 0.5, // 默认最高概率
    };
    return await globalState.loadGameParams('mole', defaultParams);
  }

  @override
  Widget build(BuildContext context) {
    bool fromSetting = context.select((GlobalState globalState) => globalState.fromSetting);
    if (fromSetting) {
      // 从设置页面进入，显示参数设置
      return const MoleConfigPage();
    } else {
      // 直接进入游戏，加载保存的参数
      return FutureBuilder<Map<String, dynamic>>(
        future: _loadGameParams(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            // 加载中，可以显示一个加载指示器
            return Scaffold(
              body: Center(
                child: CircularProgressIndicator(),
              ),
            );
          } else if (snapshot.hasError) {
            // 加载出错，使用默认参数
            return const GameScreen();
          } else {
            // 加载成功，使用保存的参数
            final params = snapshot.data!;
            return GameScreen(
              distractorType: params['distractorType'] as int? ?? 1,
              stimulusDuration: params['stimulusDuration'] as int? ?? 8,
              distractorProb: params['distractorProb'] as double? ?? 0.5,
            );
          }
        },
      );
    }
  }
}

void main() {
  runApp(const WhackAMoleApp());
}

class WhackAMoleApp extends StatelessWidget {
  const WhackAMoleApp({super.key});

  @override
  Widget build(BuildContext context) {
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Forest Whack-A-Mole',
      theme: ThemeData(
        fontFamily: 'Verdana',
        primarySwatch: Colors.green,
      ),
      home: const GameScreen(),
    );
  }
}

// 物品类型
enum ItemType {
  none, mole, bomb, rabbit
}

// 游戏状态
enum GameStatus {
  idle, playing, levelCompleted, allFinished
}

class GameScreen extends StatefulWidget {
  final int distractorType;
  final int stimulusDuration;
  final double distractorProb;

  const GameScreen({
    super.key,
    this.distractorType = 1,
    this.stimulusDuration = 8,
    this.distractorProb = 0.5,
  });

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with TickerProviderStateMixin {
  // --- 坐标配置 (不规则分布) ---
  // 基于 1024x768 画布的相对坐标，模拟随意分布
  final List<Offset> holePositions = [
    const Offset(150, 480), // 左下
    const Offset(200, 260), // 左上
    const Offset(380, 580), // 中下偏左
    const Offset(480, 400), // 正中
    const Offset(520, 220), // 中上
    const Offset(700, 550), // 右下
    const Offset(780, 320), // 右中
    const Offset(880, 500), // 极右
    const Offset(300, 350), // 左中补位
  ];

  static const int itemsToPassLevel = 15;
  static const int startDuration = 1800; // 动画更丰富，稍微给多点时间
  static const int minDuration = 700;
  static const double startDistractorProb = 0.5;
  static const double endDistractorProb = 0.1;

  // --- 统计数据 ---
  int currentLevel = 1;
  int score = 0;
  int hitCount = 0;   // 打对了
  int missCount = 0;  // 漏打了
  int wrongCount = 0; // 打错了

  GameStatus status = GameStatus.playing;

  // 游戏逻辑
  // activeIndex: 当前哪个洞有东西（同一时间只允许一个，为了聚焦训练）
  // 也可以改成 List 支持多个，但打地鼠通常一次一个焦点
  int activeIndex = -1;
  ItemType currentItem = ItemType.none;
  bool isPoppedUp = false; // 控制钻出/钻回动画
  bool isHit = false;      // 是否已被打击

  int currentDuration = startDuration;
  double distractorProb = startDistractorProb;
  int distractorType = 1;
  Timer? gameLoopTimer;
  Timer? animationTimer;

  @override
  void initState() {
    super.initState();
    // 初始化参数
    distractorType = widget.distractorType;
    distractorProb = widget.distractorProb;
    currentDuration = 2000 - (widget.stimulusDuration - 1) * 250;
    // 页面加载后自动开始游戏
    Future.delayed(const Duration(milliseconds: 500), startGame);
  }

  @override
  void dispose() {
    gameLoopTimer?.cancel();
    animationTimer?.cancel();
    super.dispose();
  }

  // --- 核心逻辑 ---

  void startGame() {
    setState(() {
      score = 0;
      hitCount = 0;
      missCount = 0;
      wrongCount = 0;
      currentLevel = 1;
      startLevel(1);
    });
  }

  void startLevel(int level) {
    setState(() {
      currentLevel = level;
      status = GameStatus.playing;
      // 保留用户设置的参数，不重置为默认值
      // currentDuration = startDuration;
      // distractorProb = startDistractorProb;
      isPoppedUp = false;
      activeIndex = -1;
      currentItem = ItemType.none;
    });
    // 给一点准备时间
    Future.delayed(const Duration(milliseconds: 1000), nextTurn);
  }

  void nextTurn() {
    if (status != GameStatus.playing) return;

    // 1. 重置上一轮
    setState(() {
      isPoppedUp = false; // 先缩回去
      isHit = false;
    });

    // 2. 等待缩回动画完成，再决定下一个生成
    Future.delayed(const Duration(milliseconds: 300), () {
      if (status != GameStatus.playing) return;
      spawnItem();
    });
  }

  void spawnItem() {
    final random = Random();
    int newIndex;
    // 确保不在同一个洞连续出，除非只有一个洞（防死循环）
    do {
      newIndex = random.nextInt(holePositions.length);
    } while (newIndex == activeIndex && holePositions.length > 1);

    ItemType typeToSpawn = ItemType.mole;
    bool spawnDistractor = false;

    // 干扰逻辑
    if (distractorType > 1) {
      if (random.nextDouble() < distractorProb) spawnDistractor = true;
    }

    if (spawnDistractor) {
      switch (distractorType) {
        case 2:
          typeToSpawn = ItemType.bomb; // 明显干扰
          break;
        case 3:
          typeToSpawn = ItemType.rabbit; // 不明显干扰
          break;
        default:
          typeToSpawn = ItemType.mole;
      }
    }

    setState(() {
      activeIndex = newIndex;
      currentItem = typeToSpawn;
      isPoppedUp = true; // 触发钻出动画
      isHit = false;
    });

    // 停留计时器
    gameLoopTimer?.cancel();
    gameLoopTimer = Timer(Duration(milliseconds: currentDuration), () {
      if (status == GameStatus.playing) {
        handleTimeOut();
      }
    });
  }

  void handleTimeOut() {
    // 时间到了，没打中
    if (!isHit) {
      // 只有漏掉地鼠才算 Miss，漏掉炸弹/兔子是好事（不算分也不扣分）
      if (currentItem == ItemType.mole) {
        setState(() {
          missCount++;
          // 漏分不扣分，如果要扣分可在这里 score -= 2;
        });
      }
    }
    nextTurn();
  }

  void onItemTap(int index) {
    if (status != GameStatus.playing || index != activeIndex || isHit || !isPoppedUp) return;

    bool correct = false;
    bool mistake = false;

    switch (currentLevel) {
      case 1:
        if (currentItem == ItemType.mole) correct = true;
        break;
      case 2:
        if (currentItem == ItemType.mole) correct = true;
        if (currentItem == ItemType.bomb) mistake = true;
        break;
      case 3:
        if (currentItem == ItemType.mole) correct = true;
        if (currentItem == ItemType.rabbit) mistake = true;
        break;
    }

    setState(() {
      isHit = true; // 标记已处理，防止连点
      if (correct) {
        score += 10;
        hitCount++;
      } else if (mistake) {
        score -= 5;
        wrongCount++;
        // 甚至可以触发设备震动
      }
    });

    // 打中后立即进入下一轮（稍微延迟展示打击效果）
    gameLoopTimer?.cancel();

    // 检查是否过关 (以命中数为标准)
    if (hitCount >= itemsToPassLevel + ((currentLevel-1)*5)) { // 稍微增加后续关卡难度
      // 这里的逻辑是累计命中数，或者改为当前关卡命中数。
      // 为了简单，我们每关只要累计打中 15 个“新”地鼠就算过.
      // 实际上这代码目前是累计总分。我们改为：如果在当前关卡打够了 15 个正确球，就过关。
      // 简单化：每累计增加15个hitCount过一关
    }

    // 简单起见，设定一个固定分数线或者 Hit 数线
    int targetHits = currentLevel * 10; // 第一关10个，第二关20个总数...
    // 这里为了演示流畅，手动控制过关逻辑：
    // 当这关打了 10 个正确的，就下一关

    // 重新计算本关进度：这里简化一下，每关只看这关的表现比较复杂，
    // 我们用一个局部计数器 better

    Future.delayed(const Duration(milliseconds: 400), () {
      checkLevelProgress();
    });
  }

  // 临时计数器用于关卡判定
  int levelHits = 0;
  void checkLevelProgress() {
    if (isHit && (currentItem == ItemType.mole)) {
      levelHits++;
    }

    if (levelHits >= 10) { // 每关打中10个就过关
      levelHits = 0;
      setState(() {
        status = (currentLevel < 3) ? GameStatus.levelCompleted : GameStatus.allFinished;
      });
    } else {
      nextTurn();
    }
  }

  // --- UI 构建 ---

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black, // 边缘填充黑
      body: Center(
        child: FittedBox(
          fit: BoxFit.contain,
          child: SizedBox(
            width: 1024,
            height: 768,
            child: Stack(
              children: [
                // 1. 森林背景
                Positioned.fill(
                  child: CustomPaint(
                    painter: ForestPainter(),
                  ),
                ),

                // 2. 不规则分布的洞
                ...holePositions.asMap().entries.map((entry) {
                  int index = entry.key;
                  Offset pos = entry.value;
                  bool isActive = (index == activeIndex);

                  return Positioned(
                    left: pos.dx,
                    top: pos.dy,
                    child: MoleHole(
                      // 只有当是激活的洞，且状态为弹出时，才显示
                      itemType: isActive ? currentItem : ItemType.none,
                      isVisible: isActive && isPoppedUp,
                      isHit: isActive && isHit,
                      onTap: () => onItemTap(index),
                    ),
                  );
                }),

                // 3. 顶部 HUD (积分板)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 40),
                    decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Colors.black.withOpacity(0.8), Colors.transparent],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        )
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildStatChip(Icons.stars, "总分: $score", Colors.orange),
                        Row(
                          children: [
                            _buildStatChip(Icons.check_circle, "命中: $hitCount/10", Colors.greenAccent),
                            const SizedBox(width: 20),
                            _buildStatChip(Icons.cancel, "误触: $wrongCount", Colors.redAccent),
                            const SizedBox(width: 20),
                            _buildStatChip(Icons.hourglass_empty, "漏打: $missCount", Colors.grey),
                          ],
                        ),
                        _buildStatChip(Icons.map, "关卡: $currentLevel", Colors.blueAccent),
                      ],
                    ),
                  ),
                ),

                // 4. 全屏菜单遮罩
                if (status != GameStatus.playing)
                  Container(
                    color: Colors.black.withOpacity(0.7),
                    child: Center(child: _buildMenu()),
                  ),

                // 5. 关卡提示横幅
                if (status == GameStatus.playing)
                  Positioned(
                    bottom: 20,
                    right: 20,
                    child: _buildInstructionTag(),
                  )
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatChip(IconData icon, String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(width: 8),
          Text(text, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildInstructionTag() {
    String txt = "";
    
    // 根据干扰类型生成提示
    String distractorTip = "";
    switch (distractorType) {
      case 1:
        distractorTip = "无干扰，专注打地鼠！";
        break;
      case 2:
        distractorTip = "避开炸弹💣，只打地鼠！";
        break;
      case 3:
        distractorTip = "避开兔子🐰，只打地鼠！";
        break;
    }
    
    // 根据刺激持续时间生成提示
    String speedTip = "";
    if (widget.stimulusDuration <= 3) {
      speedTip = "速度很快，反应要快！";
    } else if (widget.stimulusDuration <= 5) {
      speedTip = "速度中等，保持专注！";
    } else {
      speedTip = "速度较慢，稳扎稳打！";
    }
    
    // 根据干扰概率生成提示
    String probTip = "";
    if (distractorProb >= 0.7) {
      probTip = "干扰很多，仔细辨别！";
    } else if (distractorProb >= 0.4) {
      probTip = "干扰适中，集中注意力！";
    } else {
      probTip = "干扰较少，放心打！";
    }
    
    // 组合提示
    txt = "提示: $distractorTip $speedTip $probTip";

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
          color: Colors.brown.shade800,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.white30)
      ),
      child: Text(txt, style: const TextStyle(color: Colors.white, fontSize: 16)),
    );
  }

  Widget _buildMenu() {
    String title = "";
    String btnText = "";
    VoidCallback action = () {};

    switch (status) {
      case GameStatus.idle:
        title = "森林大作战";
        btnText = "开始游戏";
        action = startGame;
        break;
      case GameStatus.levelCompleted:
        title = "第 $currentLevel 关完成!";
        btnText = "下一关";
        action = () => startLevel(currentLevel + 1);
        break;
      case GameStatus.allFinished:
        title = "全部通关!";
        btnText = "再玩一次";
        action = startGame;
        break;
      default:
        return Container();
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(title, style: const TextStyle(fontSize: 50, fontWeight: FontWeight.bold, color: Colors.white)),
        const SizedBox(height: 40),
        ElevatedButton(
          onPressed: action,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.green[700],
            padding: const EdgeInsets.symmetric(horizontal: 60, vertical: 25),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(50)),
            elevation: 10,
          ),
          child: Text(btnText, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }
}

// --- 森林背景绘制 ---
class ForestPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    // 1. 草地背景 (渐变)
    final bgPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFF2E5E2E), Color(0xFF1B401B)], // 从亮绿到深绿
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(rect);
    canvas.drawRect(rect, bgPaint);

    // 2. 绘制随机的草丛/装饰 (为了简化，用几个固定的圆圈模拟树影)
    final shadowPaint = Paint()..color = Colors.black.withOpacity(0.2)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 20);

    // 树影
    canvas.drawCircle(Offset(size.width * 0.1, size.height * 0.2), 150, shadowPaint);
    canvas.drawCircle(Offset(size.width * 0.9, size.height * 0.1), 180, shadowPaint);
    canvas.drawCircle(Offset(size.width * 0.85, size.height * 0.8), 120, shadowPaint);

    // 绘制一些草叶装饰
    final grassPaint = Paint()..color = const Color(0xFF4C8C4A)..strokeWidth = 3..style = PaintingStyle.stroke;
    _drawGrass(canvas, grassPaint, Offset(100, 700));
    _drawGrass(canvas, grassPaint, Offset(900, 200));
    _drawGrass(canvas, grassPaint, Offset(500, 100));
  }

  void _drawGrass(Canvas canvas, Paint paint, Offset pos) {
    final path = Path();
    path.moveTo(pos.dx, pos.dy);
    path.quadraticBezierTo(pos.dx - 10, pos.dy - 20, pos.dx - 20, pos.dy - 10);
    path.moveTo(pos.dx, pos.dy);
    path.quadraticBezierTo(pos.dx + 5, pos.dy - 25, pos.dx + 10, pos.dy - 5);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// --- 洞与动画组件 ---
class MoleHole extends StatelessWidget {
  final ItemType itemType;
  final bool isVisible; // 控制钻出
  final bool isHit;     // 控制被打击状态
  final VoidCallback onTap;

  const MoleHole({
    super.key,
    required this.itemType,
    required this.isVisible,
    required this.isHit,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // 洞的大小
    const double holeWidth = 140;
    const double holeHeight = 100;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque, // 确保空白处也能点（如果需要）
      child: SizedBox(
        width: holeWidth,
        height: holeHeight + 40, // 预留上方空间给冒出来的地鼠
        child: Stack(
          alignment: Alignment.bottomCenter,
          clipBehavior: Clip.none, // 允许部分溢出如果需要做特效
          children: [
            // 1. 洞的后缘 (阴影)
            Positioned(
              bottom: 0,
              child: Container(
                width: holeWidth,
                height: 50,
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(100),
                ),
              ),
            ),

            // 2. 洞穴内部 (深坑)
            Positioned(
              bottom: 5,
              child: Container(
                width: holeWidth - 10,
                height: 45,
                decoration: BoxDecoration(
                    gradient: const RadialGradient(colors: [Color(0xFF110B09), Color(0xFF3E2723)]),
                    borderRadius: BorderRadius.circular(100),
                    border: Border.all(color: Colors.white12, width: 1)
                ),
              ),
            ),

            // 3. 角色区域 (带遮罩)
            // 关键：ClipRect 裁剪，使得角色只有移上来时才看得见
            Positioned(
              bottom: 25, // 从洞口位置开始
              child: ClipRect(
                child: Align(
                  alignment: Alignment.bottomCenter,
                  heightFactor: 1.0, // 限制显示区域高度? 不，这里用 Container 限制
                  child: Container(
                    width: holeWidth,
                    height: 120, // 角色最高能冒出的高度
                    alignment: Alignment.bottomCenter, // 默认在底部
                    // 动画组件：从下平移上来
                    child: AnimatedSlide(
                      offset: isVisible ? const Offset(0, 0) : const Offset(0, 1.0), // 1.0 表示完全沉在下面
                      duration: const Duration(milliseconds: 150), // 钻出速度
                      curve: Curves.easeOutBack, // 这种曲线会有弹出的感觉
                      child: _buildCharacter(),
                    ),
                  ),
                ),
              ),
            ),

            // 4. 洞的前缘 (遮挡层)
            // 这层需要在角色前面，把角色的底部遮住，制造“在洞里”的假象
            Positioned(
              bottom: 0,
              child: Container(
                width: holeWidth + 10,
                height: 30, // 只有下半部分
                decoration: const BoxDecoration(
                  // 用不到太复杂的装饰，主要是为了挡住下面
                  // 既然背景是草地，这里可以用半透明或者特定形状模拟泥土堆
                ),
                child: CustomPaint(
                  painter: HoleFrontPainter(),
                ),
              ),
            ),

            // 5. 打击特效文字
            if (isHit)
              Positioned(
                top: 0,
                child: TweenAnimationBuilder(
                  tween: Tween<double>(begin: 0.5, end: 1.2),
                  duration: const Duration(milliseconds: 200),
                  builder: (context, val, child) => Transform.scale(scale: val, child: child),
                  child: const Text("POW!", style: TextStyle(fontWeight: FontWeight.w900, color: Colors.orange, fontSize: 30, shadows: [Shadow(color: Colors.black, blurRadius: 5)])),
                ),
              )
          ],
        ),
      ),
    );
  }

  Widget _buildCharacter() {
    if (itemType == ItemType.none) return const SizedBox();

    String txt = "";
    switch (itemType) {
      case ItemType.mole: txt = isHit ? "😵" : "🐹"; break; // 仓鼠代替地鼠，甚至可爱
      case ItemType.bomb: txt = isHit ? "💥" : "💣"; break;
      case ItemType.rabbit: txt = isHit ? "😭" : "🐰"; break;
      default: return const SizedBox();
    }

    return Container(
      width: 100,
      height: 100,
      alignment: Alignment.center,
      child: Text(txt, style: const TextStyle(fontSize: 80)),
    );
  }
}

// 绘制洞口前沿的泥土/草堆，增加立体遮挡感
class HoleFrontPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xFF3E2723); // 泥土色
    final path = Path();
    // 画一个下弧形遮挡
    path.moveTo(0, size.height * 0.5);
    path.quadraticBezierTo(size.width / 2, size.height + 10, size.width, size.height * 0.5);
    path.lineTo(size.width, size.height);
    path.lineTo(0, size.height);
    path.close();

    canvas.drawPath(path, paint);

    // 来点草在洞口
    final grassPaint = Paint()..color = const Color(0xFF558B2F)..strokeWidth=3..style=PaintingStyle.stroke;
    canvas.drawLine(Offset(10, size.height), Offset(5, size.height-15), grassPaint);
    canvas.drawLine(Offset(size.width-10, size.height), Offset(size.width-5, size.height-15), grassPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}