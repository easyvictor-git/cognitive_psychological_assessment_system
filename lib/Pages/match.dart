import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// 入口页面类
class MatchPage extends StatelessWidget {
  const MatchPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const GameScreen();
  }
}

// --- 依赖说明 ---
// 如果要让“选照片”真正生效，请在 pubspec.yaml 添加：
// dependencies:
//   image_picker: ^1.0.0
// 并取消 _SettingsScreenState 中关于 ImagePicker 的注释

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]).then((_) {
    runApp(const MemoryApp());
  });
}

// --- 全局配置单例 (模拟简单的状态管理) ---
class GameConfig {
  static final GameConfig _instance = GameConfig._internal();
  factory GameConfig() => _instance;
  GameConfig._internal();

  // 用户上传的图片路径列表
  List<String> userImagePaths = [];

  // 获取混合后的素材列表
  List<dynamic> getMixedAssets(int pairsNeeded) {
    List<dynamic> result = [];

    // 1. 先取用户的图片
    for (var path in userImagePaths) {
      if (result.length < pairsNeeded) {
        result.add(path); // String 类型代表图片路径
      }
    }

    // 2. 如果不够，用系统图标补全
    int iconIndex = 0;
    while (result.length < pairsNeeded) {
      result.add(_systemIcons[iconIndex % _systemIcons.length]); // IconData 类型
      iconIndex++;
    }

    return result;
  }

  // 内置备用图标库 (经典怀旧风)
  final List<IconData> _systemIcons = [
    Icons.pets, Icons.local_florist, Icons.wb_sunny, Icons.music_note,
    Icons.camera_alt, Icons.favorite, Icons.access_time, Icons.home,
    Icons.phone, Icons.directions_bike, Icons.flight, Icons.star,
    Icons.cake, Icons.brush, Icons.chair,
  ];

  // 内置备用颜色
  final List<Color> systemColors = [
    Colors.orange, Colors.pink, Colors.amber, Colors.blue,
    Colors.teal, Colors.red, Colors.purple, Colors.green,
    Colors.indigo, Colors.brown, Colors.cyan, Colors.lime,
  ];
}

class MemoryApp extends StatelessWidget {
  const MemoryApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: '怀旧记忆',
      theme: ThemeData(
        primarySwatch: Colors.brown,
        scaffoldBackgroundColor: const Color(0xFFF5F1E8),
        fontFamily: 'Verdana',
      ),
      home: const GameScreen(),
    );
  }
}

// --- 卡片数据模型 ---
class CardModel {
  final String id;
  final int groupId;      // 配对ID
  final dynamic content;  // 可能是 String(图片路径) 或 IconData
  final Color bgColor;    // 辅助颜色
  bool isFlipped;
  bool isMatched;

  CardModel({
    required this.id,
    required this.groupId,
    required this.content,
    required this.bgColor,
    this.isFlipped = false,
    this.isMatched = false,
  });
}

// --- 关卡配置 ---
class LevelConfig {
  final int rows;
  final int cols;
  final String title;

  LevelConfig(this.rows, this.cols, this.title);

  int get totalCards => rows * cols;
  int get pairs => totalCards ~/ 2;
}

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  // 定义关卡：难度逐渐增加
  final List<LevelConfig> _levels = [
    LevelConfig(3, 4, "第一关: 热身"),       // 12张
    LevelConfig(4, 4, "第二关: 进阶"),       // 16张
    LevelConfig(4, 5, "第三关: 挑战"),       // 20张 (5列)
    LevelConfig(4, 6, "第四关: 大师"),       // 24张 (6列)
  ];

  int _currentLevelIndex = 0;
  List<CardModel> _cards = [];
  List<CardModel> _flippedCards = [];
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    _startNewGame();
  }

  void _startNewGame() {
    LevelConfig level = _levels[_currentLevelIndex];
    List<dynamic> assets = GameConfig().getMixedAssets(level.pairs);
    List<Color> colors = GameConfig().systemColors;

    List<CardModel> tempCards = [];
    for (int i = 0; i < assets.length; i++) {
      Color c = colors[i % colors.length];
      // 生成一对
      tempCards.add(CardModel(id: "$i-a", groupId: i, content: assets[i], bgColor: c));
      tempCards.add(CardModel(id: "$i-b", groupId: i, content: assets[i], bgColor: c));
    }

    tempCards.shuffle(); // 洗牌

    setState(() {
      _cards = tempCards;
      _flippedCards.clear();
      _isProcessing = false;
    });
  }

  void _nextLevel() {
    if (_currentLevelIndex < _levels.length - 1) {
      setState(() {
        _currentLevelIndex++;
      });
      _startNewGame();
    } else {
      // 通关了，回到第一关
      setState(() {
        _currentLevelIndex = 0;
      });
      _startNewGame();
    }
  }

  void _onCardTap(int index) {
    if (_isProcessing) return;
    if (_cards[index].isFlipped || _cards[index].isMatched) return;

    setState(() {
      _cards[index].isFlipped = true;
      _flippedCards.add(_cards[index]);
    });

    if (_flippedCards.length == 2) {
      _checkForMatch();
    }
  }

  void _checkForMatch() {
    _isProcessing = true;
    var card1 = _flippedCards[0];
    var card2 = _flippedCards[1];

    if (card1.groupId == card2.groupId) {
      // 配对成功
      Future.delayed(const Duration(milliseconds: 300), () {
        if (!mounted) return;
        setState(() {
          card1.isMatched = true;
          card2.isMatched = true;
          _flippedCards.clear();
          _isProcessing = false;
        });
        _checkWin();
      });
    } else {
      // 配对失败
      Future.delayed(const Duration(milliseconds: 1200), () {
        if (!mounted) return;
        setState(() {
          card1.isFlipped = false;
          card2.isFlipped = false;
          _flippedCards.clear();
          _isProcessing = false;
        });
      });
    }
  }

  void _checkWin() {
    if (_cards.every((c) => c.isMatched)) {
      bool isFinalLevel = _currentLevelIndex == _levels.length - 1;
      _showWinDialog(isFinalLevel);
    }
  }

  void _showWinDialog(bool isFinal) {
    showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => AlertDialog(
          backgroundColor: const Color(0xFFFFF8E1),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.emoji_events, size: 80, color: Colors.orange),
              const SizedBox(height: 20),
              Text(isFinal ? "恭喜通关！" : "挑战成功！",
                  style: const TextStyle(fontSize: 30, fontWeight: FontWeight.bold)
              ),
              const SizedBox(height: 10),
              Text(isFinal ? "您的记忆力太棒了！" : "准备好进入下一关了吗？",
                  style: const TextStyle(fontSize: 18)
              ),
            ],
          ),
          actions: [
            Center(
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
                ),
                onPressed: () {
                  Navigator.pop(context);
                  _nextLevel();
                },
                child: Text(isFinal ? "重新开始" : "下一关",
                    style: const TextStyle(fontSize: 24)
                ),
              ),
            )
          ],
        )
    );
  }

  // --- 跳转设置页 ---
  void _openSettings() async {
    await Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const SettingsScreen())
    );
    // 从设置页回来后，不论是否有变动，都刷新一下当前游戏以应用新图片
    _startNewGame();
  }

  @override
  Widget build(BuildContext context) {
    LevelConfig config = _levels[_currentLevelIndex];
    int matchedPairs = _cards.where((c) => c.isMatched).length ~/ 2;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // 1. 顶部栏 (分数与状态)
            Container(
              height: 80,
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.symmetric(horizontal: 24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
              ),
              child: Row(
                children: [
                  // 左侧：设置按钮
                  IconButton(
                    icon: const Icon(Icons.settings, size: 32, color: Colors.grey),
                    onPressed: _openSettings,
                    tooltip: "管理图片",
                  ),
                  const SizedBox(width: 20),
                  // 左侧：重置按钮
                  IconButton(
                    icon: const Icon(Icons.refresh, size: 32, color: Colors.brown),
                    onPressed: _startNewGame,
                    tooltip: "本关重来",
                  ),

                  const Spacer(),

                  // 中间：关卡标题
                  Text(config.title, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Color(0xFF5D4037))),

                  const Spacer(),

                  // 右侧：进度
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.teal.shade50,
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(color: Colors.teal.shade200),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.check_circle_outline, color: Colors.teal),
                        const SizedBox(width: 10),
                        Text(
                            "$matchedPairs / ${config.pairs}",
                            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.teal)
                        ),
                      ],
                    ),
                  )
                ],
              ),
            ),

            // 2. 游戏主区域
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                child: Row(
                  children: [
                    Expanded(
                      child: Center(
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            // 计算卡片大小，确保在屏幕范围内
                            double availableWidth = constraints.maxWidth - (config.cols - 1) * 12;
                            double availableHeight = constraints.maxHeight - (config.rows - 1) * 12;
                            double cardWidth = availableWidth / config.cols;
                            double cardHeight = availableHeight / config.rows;
                            double cardSize = min(cardWidth, cardHeight);

                            return ConstrainedBox(
                              constraints: BoxConstraints(
                                maxWidth: constraints.maxWidth,
                                maxHeight: constraints.maxHeight,
                              ),
                              child: GridView.builder(
                                physics: const NeverScrollableScrollPhysics(),
                                shrinkWrap: true,
                                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: config.cols,
                                  childAspectRatio: 1.0,
                                  crossAxisSpacing: 12,
                                  mainAxisSpacing: 12,
                                  mainAxisExtent: cardSize,
                                ),
                                itemCount: _cards.length,
                                itemBuilder: (context, index) {
                                  return SizedBox(
                                    width: cardSize,
                                    height: cardSize,
                                    child: GameCard(
                                      card: _cards[index],
                                      onTap: () => _onCardTap(index),
                                    ),
                                  );
                                },
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// --- 卡片组件 (支持图片和图标) ---
class GameCard extends StatelessWidget {
  final CardModel card;
  final VoidCallback onTap;

  const GameCard({required this.card, required this.onTap, super.key});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: TweenAnimationBuilder(
        tween: Tween<double>(begin: 0, end: card.isFlipped ? 180 : 0),
        duration: const Duration(milliseconds: 500),
        builder: (context, double val, child) {
          final isFront = val >= 90;
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.001)
              ..rotateY(val * pi / 180),
            child: isFront
                ? Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()..rotateY(pi),
              child: _buildFace(),
            )
                : _buildBack(),
          );
        },
      ),
    );
  }

  Widget _buildBack() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF8D6E63),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: const [BoxShadow(color: Colors.black12, offset: Offset(2, 2), blurRadius: 4)],
      ),
      child: const Center(child: Icon(Icons.question_mark, color: Colors.white24, size: 40)),
    );
  }

  Widget _buildFace() {
    bool isImage = card.content is String; // 判断是图片路径还是Icon

    return Container(
      decoration: BoxDecoration(
        color: card.isMatched ? Colors.green.shade50 : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: card.isMatched
            ? Border.all(color: Colors.green, width: 6)
            : Border.all(color: const Color(0xFF8D6E63), width: 1),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: Center(
          child: card.isMatched
              ? const Icon(Icons.check, size: 60, color: Colors.green)
              : isImage
          // 如果是真实环境，使用 Image.file(File(card.content))
          // 这里为了演示方便，如果路径以http开头用网络图，否则用File(暂模拟)
              ? Image.file(File(card.content), fit: BoxFit.cover, errorBuilder: (c,e,s) => const Icon(Icons.broken_image))
              : Icon(card.content as IconData, size: 50, color: card.bgColor),
        ),
      ),
    );
  }
}


// --- 设置界面：图片管理 ---
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  // 模拟引用
  // final ImagePicker _picker = ImagePicker();

  void _pickImage() async {
    // --- 真实实现代码 (需 pub add image_picker) ---
    /*
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      setState(() {
        GameConfig().userImagePaths.add(image.path);
      });
    }
    */

    // --- 模拟实现 (为了让你现在能跑起来) ---
    // 我无法在你电脑上打开相册，所以这里模拟"添加了一张照片"
    // 在实际开发中，请删除下面这段，使用上面的 image_picker
    showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text("模拟选图"),
          content: const Text("这是一个演示模式。请在代码中集成 image_picker 插件来启用真实相册功能。\n\n现在为你添加一个虚拟占位符。"),
          actions: [
            TextButton(
                onPressed: () {
                  // 添加一个假的路径用于测试逻辑
                  setState(() {
                    // 这里本应是真实路径，现在如果不处理会报错，所以我们在 GameCard 里要做好异常处理
                    // 为了演示效果，我不加路径，而是在 UI 显示时做特殊判断
                    ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text("请在代码 IDE 中查看 _pickImage 方法的注释以开启真实功能"))
                    );
                  });
                  Navigator.pop(ctx);
                },
                child: const Text("知道了")
            )
          ],
        )
    );
  }

  void _removeImage(int index) {
    setState(() {
      GameConfig().userImagePaths.removeAt(index);
    });
  }

  @override
  Widget build(BuildContext context) {
    var images = GameConfig().userImagePaths;

    return Scaffold(
      appBar: AppBar(
        title: const Text("自定义素材库"),
        backgroundColor: Colors.brown,
        foregroundColor: Colors.white,
      ),
      body: Row(
        children: [
          // 左侧说明
          Container(
            width: 250,
            padding: const EdgeInsets.all(20),
            color: Colors.brown.shade50,
            child: const Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.photo_library, size: 60, color: Colors.brown),
                SizedBox(height: 20),
                Text("上传家人的照片", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
                SizedBox(height: 10),
                Text("如果照片数量少于关卡所需，系统会自动用卡通图标补全。", style: TextStyle(fontSize: 16, color: Colors.black54), textAlign: TextAlign.center),
              ],
            ),
          ),

          // 右侧网格
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ElevatedButton.icon(
                    onPressed: _pickImage,
                    icon: const Icon(Icons.add_a_photo),
                    label: const Text("从相册添加图片", style: TextStyle(fontSize: 18)),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                      backgroundColor: Colors.teal,
                    ),
                  ),
                  const Divider(height: 30),

                  if (images.isEmpty)
                    const Expanded(child: Center(child: Text("还没有上传照片\n现在使用的是系统默认图标", textAlign: TextAlign.center, style: TextStyle(color: Colors.grey, fontSize: 18))))
                  else
                    Expanded(
                      child: GridView.builder(
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 5,
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 10,
                        ),
                        itemCount: images.length,
                        itemBuilder: (context, index) {
                          return Stack(
                            children: [
                              Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(8),
                                  image: DecorationImage(
                                      image: FileImage(File(images[index])),
                                      fit: BoxFit.cover,
                                      onError: (e, s) {
                                        // 错误占位 (仅用于演示模式下没有真实路径时)
                                      }
                                  ),
                                  color: Colors.grey.shade300,
                                ),
                                child: images[index].isEmpty ? const Center(child: Icon(Icons.image, color: Colors.white)) : null,
                              ),
                              Positioned(
                                right: 0,
                                top: 0,
                                child: GestureDetector(
                                  onTap: () => _removeImage(index),
                                  child: Container(
                                    color: Colors.black54,
                                    child: const Icon(Icons.close, color: Colors.white, size: 20),
                                  ),
                                ),
                              )
                            ],
                          );
                        },
                      ),
                    )
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}