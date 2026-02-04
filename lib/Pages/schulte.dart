import 'dart:async';
import 'package:flutter/material.dart';

void main() {
  runApp(const SchulteApp());
}

class SchulteApp extends StatelessWidget {
  const SchulteApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Schulte Grid Pro',
      theme: ThemeData(
        useMaterial3: true,
        // 修复点：使用 colorScheme 替代 swatch，并删除了引发报错的 cardTheme
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        scaffoldBackgroundColor: const Color(0xFFF5F5F7),
      ),
      home: const SchulteGamePage(),
    );
  }
}

class SchulteGamePage extends StatefulWidget {
  const SchulteGamePage({super.key});

  @override
  State<SchulteGamePage> createState() => _SchulteGamePageState();
}

class _SchulteGamePageState extends State<SchulteGamePage> {
  // 游戏配置
  int gridSize = 3; // 默认 3x3

  // 游戏状态
  List<int> numbers = [];
  int currentTarget = 1; // 当前需要找的数字
  bool isPlaying = false;
  bool isFinished = false;

  // 计时器状态
  Timer? _timer;
  int _milliseconds = 0;

  // 视觉反馈状态
  int? _errorIndex;
  Timer? _errorTimer;

  @override
  void initState() {
    super.initState();
    _initGame();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _errorTimer?.cancel();
    super.dispose();
  }

  // --- 逻辑控制 ---

  void _initGame() {
    _stopTimer();
    setState(() {
      isPlaying = false;
      isFinished = false;
      currentTarget = 1;
      _milliseconds = 0;
      // 生成数字并打乱
      numbers = List.generate(gridSize * gridSize, (index) => index + 1);
      numbers.shuffle();
    });
  }

  void _startGame() {
    if (isPlaying) return;
    _initGame(); // 重置数据
    setState(() {
      isPlaying = true;
    });
    _startTimer();
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(milliseconds: 100), (timer) {
      setState(() {
        _milliseconds += 100;
      });
    });
  }

  void _stopTimer() {
    _timer?.cancel();
  }

  void _onTileTap(int index) {
    if (!isPlaying || isFinished) return;

    int tappedNumber = numbers[index];

    if (tappedNumber == currentTarget) {
      // 点击正确
      setState(() {
        currentTarget++;
        // 检查是否结束
        if (currentTarget > gridSize * gridSize) {
          _gameFinished();
        }
      });
    } else {
      // 点击错误 - 视觉反馈
      // 如果还没点过的数字被错点了，闪烁一下
      if (tappedNumber > currentTarget) {
        setState(() {
          _errorIndex = index;
        });
        // 200ms 后取消红色闪烁
        _errorTimer?.cancel();
        _errorTimer = Timer(const Duration(milliseconds: 300), () {
          if (mounted) {
            setState(() {
              _errorIndex = null;
            });
          }
        });
      }
    }
  }

  void _gameFinished() {
    _stopTimer();
    setState(() {
      isFinished = true;
      isPlaying = false;
    });
    _showResultDialog();
  }

  void _changeDifficulty(int size) {
    setState(() {
      gridSize = size;
    });
    _initGame();
  }

  String get _formattedTime {
    double seconds = _milliseconds / 1000.0;
    return seconds.toStringAsFixed(1);
  }

  void _showResultDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: const Text("挑战完成!"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("难度: ${gridSize}x$gridSize"),
            const SizedBox(height: 8),
            Text("用时: $_formattedTime 秒",
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.indigo)
            ),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () {
              Navigator.pop(context);
              _startGame();
            },
            child: const Text("再来一局"),
          )
        ],
      ),
    );
  }

  // --- UI 构建 ---

  @override
  Widget build(BuildContext context) {
    // iPad 横屏布局：Row
    return Scaffold(
      body: SafeArea(
        child: Row(
          children: [
            // 左侧：游戏区域 (占 2/3)
            Expanded(
              flex: 2,
              child: Container(
                color: const Color(0xFFE0E5EC), // 稍微深一点的背景衬托方格
                child: Center(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      // 保持正方形
                      double size = constraints.maxWidth < constraints.maxHeight
                          ? constraints.maxWidth
                          : constraints.maxHeight;
                      size = size * 0.90; // 留点边距

                      return SizedBox(
                        width: size,
                        height: size,
                        child: _buildGrid(),
                      );
                    },
                  ),
                ),
              ),
            ),

            // 右侧：控制面板 (占 1/3)
            Expanded(
              flex: 1,
              child: Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(left: BorderSide(color: Colors.black12, width: 1)),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      "舒尔特专注力训练",
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black54),
                    ),
                    const SizedBox(height: 40),

                    // 信息卡片
                    _buildInfoCard("当前寻找", isFinished ? "完成" : "$currentTarget", isHighlight: true),
                    const SizedBox(height: 16),
                    _buildInfoCard("时间 (秒)", _formattedTime),

                    const Spacer(),

                    // 难度选择
                    const Text("选择难度", style: TextStyle(color: Colors.grey, fontSize: 14)),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      alignment: WrapAlignment.center,
                      children: [3, 4, 5, 6, 7].map((size) {
                        bool selected = gridSize == size;
                        return ChoiceChip(
                          label: Text("${size}x$size"),
                          selected: selected,
                          onSelected: (val) {
                            if (val) _changeDifficulty(size);
                          },
                          // 修复点：显式指定 selectedColor，避免 Theme 依赖问题
                          selectedColor: Colors.indigo,
                          backgroundColor: Colors.grey[200],
                          labelStyle: TextStyle(
                            color: selected ? Colors.white : Colors.black87,
                            fontWeight: FontWeight.bold,
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 40),

                    // 开始按钮
                    SizedBox(
                      height: 60,
                      child: FilledButton.icon(
                        onPressed: isPlaying ? _initGame : _startGame,
                        style: FilledButton.styleFrom(
                          backgroundColor: isPlaying ? Colors.redAccent : Colors.indigo,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        icon: Icon(isPlaying ? Icons.stop : Icons.play_arrow, size: 32),
                        label: Text(
                          isPlaying ? "停止" : "开始挑战",
                          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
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

  Widget _buildGrid() {
    return GridView.builder(
      physics: const NeverScrollableScrollPhysics(),
      itemCount: gridSize * gridSize,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: gridSize,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
      ),
      itemBuilder: (context, index) {
        int number = numbers[index];
        bool isFound = number < currentTarget; // 已经找过的
        bool isError = _errorIndex == index;   // 点错的

        return GestureDetector(
          onTap: () => _onTileTap(index),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            decoration: BoxDecoration(
                color: isError
                    ? Colors.redAccent // 错误时变红
                    : (isFound
                    ? const Color(0xFFE8F5E9).withOpacity(0.5) // 找过的变浅绿且半透明
                    : Colors.white), // 没找过的白色
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  if (!isFound)
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 4,
                      offset: const Offset(2, 4),
                    )
                ],
                border: Border.all(
                    color: isFound ? Colors.green.withOpacity(0.3) : Colors.transparent,
                    width: 2
                )
            ),
            child: Center(
              child: Text(
                "$number",
                style: TextStyle(
                  fontSize: _calculateFontSize(),
                  fontWeight: FontWeight.bold,
                  // 找过的数字变灰，当前的数字或者没找过的保持清晰的黑色
                  color: isFound ? Colors.grey[400] : const Color(0xFF2C3E50),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  // 根据格子数量动态调整字体大小
  double _calculateFontSize() {
    if (gridSize == 3) return 60;
    if (gridSize == 4) return 48;
    if (gridSize == 5) return 40;
    if (gridSize == 6) return 32;
    return 28;
  }

  Widget _buildInfoCard(String title, String value, {bool isHighlight = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
      decoration: BoxDecoration(
        color: isHighlight ? const Color(0xFFE8F0FE) : const Color(0xFFF8F9FA),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: isHighlight ? Colors.indigo.withOpacity(0.2) : Colors.transparent
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: TextStyle(
              fontSize: 16,
              color: Colors.grey[700],
              fontWeight: FontWeight.w500
          )),
          Text(value, style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: isHighlight ? Colors.indigo : Colors.black87
          )),
        ],
      ),
    );
  }
}