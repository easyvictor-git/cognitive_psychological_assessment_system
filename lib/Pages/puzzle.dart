import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../States/global_state.dart';

void main() {
  runApp(const PuzzleApp());
}

class PuzzleApp extends StatelessWidget {
  const PuzzleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'NeuroPuzzle Pro',
      theme: ThemeData(
        useMaterial3: true,
        primarySwatch: Colors.blue,
        scaffoldBackgroundColor: const Color(0xFFF0F2F5),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          elevation: 2,
          iconTheme: IconThemeData(color: Color(0xFF2D6CDF)),
          titleTextStyle: TextStyle(
              color: Color(0xFF2D6CDF),
              fontSize: 20,
              fontWeight: FontWeight.bold),
        ),
      ),
      home: const PuzzleGamePage(),
    );
  }
}

class PuzzleGamePage extends StatefulWidget {
  const PuzzleGamePage({super.key});

  @override
  State<PuzzleGamePage> createState() => _PuzzleGamePageState();
}

class _PuzzleGamePageState extends State<PuzzleGamePage> {
  // 定义网格，从参数动态加载，设置默认值
  int rows = 3;
  int cols = 4;

  List<int> tiles = [];
  int moves = 0;
  bool isSolved = false;
  bool isShuffling = false;
  bool showNumbers = false;

  // 修改点1：增加提示图展开状态，默认为 false (收起)
  bool isHintExpanded = false;

  // 宽幅风景图 URL
  final String imageUrl =
      "https://images.unsplash.com/photo-1472214103451-9374bd1c798e?ixlib=rb-4.0.3&auto=format&fit=crop&w=1600&q=80";

  @override
  void initState() {
    super.initState();
    _loadPuzzleConfig();
  }

  Future<void> _loadPuzzleConfig() async {
    final defaultParams = {'pairs': 6};
    final params = await GlobalState.getInstance().loadGameParams('puzzle', defaultParams);
    int pairs = params['pairs'] ?? 6;
    _setGridSize(pairs);
    _initScrambledBoard();
  }

  void _setGridSize(int pairs) {
    switch (pairs) {
      case 2: rows=2; cols=2; break;
      case 3: rows=2; cols=3; break;
      case 6: rows=3; cols=4; break;
      case 8: rows=4; cols=4; break;
      case 10: rows=4; cols=5; break;
      case 15: rows=5; cols=6; break;
      default: rows=3; cols=4;
    }
  }

  void _initScrambledBoard() {
    List<int> tempTiles = List.generate(rows * cols, (index) => (index + 1) % (rows * cols));
    int emptyIndex = tempTiles.indexOf(0);
    Random rng = Random();
    int previousIndex = -1;

    for (int i = 0; i < 500; i++) {
      List<int> neighbors = [];
      int r = emptyIndex ~/ cols;
      int c = emptyIndex % cols;

      if (r > 0) neighbors.add(emptyIndex - cols);
      if (r < rows - 1) neighbors.add(emptyIndex + cols);
      if (c > 0) neighbors.add(emptyIndex - 1);
      if (c < cols - 1) neighbors.add(emptyIndex + 1);

      if (neighbors.length > 1 && previousIndex != -1) {
        neighbors.remove(previousIndex);
      }

      int targetIndex = neighbors[rng.nextInt(neighbors.length)];

      tempTiles[emptyIndex] = tempTiles[targetIndex];
      tempTiles[targetIndex] = 0;

      previousIndex = emptyIndex;
      emptyIndex = targetIndex;
    }

    setState(() {
      tiles = tempTiles;
      moves = 0;
      isSolved = false;
      isShuffling = false;
    });
  }

  Future<void> _shuffleAnimated() async {
    if (isShuffling) return;
    setState(() {
      isShuffling = true;
      isSolved = false;
    });
    // 模拟重置延迟
    await Future.delayed(const Duration(milliseconds: 500));
    // 重新加载配置，确保应用最新的参数设置
    await _loadPuzzleConfig();
  }

  bool _checkOrdered(List<int> currentTiles) {
    for (int i = 0; i < currentTiles.length - 1; i++) {
      if (currentTiles[i] != i + 1) return false;
    }
    return true;
  }

  void _onTileTap(int index) {
    if (isSolved || isShuffling) return;
    int emptyIndex = tiles.indexOf(0);
    if (_isAdjacent(index, emptyIndex)) {
      setState(() {
        tiles[emptyIndex] = tiles[index];
        tiles[index] = 0;
        moves++;
        _checkWin();
      });
    }
  }

  bool _isAdjacent(int index1, int index2) {
    int r1 = index1 ~/ cols;
    int c1 = index1 % cols;
    int r2 = index2 ~/ cols;
    int c2 = index2 % cols;
    return (r1 - r2).abs() + (c1 - c2).abs() == 1;
  }

  void _checkWin() {
    if (_checkOrdered(tiles)) {
      setState(() => isSolved = true);
      _showWinDialog();
    }
  }

  void _showWinDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: const Text("任务完成"),
        content: Text("恭喜！您成功恢复了图像记忆。\n总计操作：$moves 步"),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _shuffleAnimated();
            },
            child: const Text("再次挑战"),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.landscape),
            SizedBox(width: 10),
            Text("认知康复训练"),
          ],
        ),
        actions: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.blue.withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                const Icon(Icons.directions_walk, size: 16, color: Colors.blue),
                const SizedBox(width: 4),
                Text("步数: $moves", style: const TextStyle(color: Colors.blue, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          const SizedBox(width: 20),
          Row(
            children: [
              const Text("序号提示", style: TextStyle(color: Colors.black54)),
              Switch(
                value: showNumbers,
                activeColor: Colors.blue,
                onChanged: (v) => setState(() => showNumbers = v),
              ),
            ],
          ),
          const SizedBox(width: 10),
          Padding(
            padding: const EdgeInsets.only(right: 20),
            child: ElevatedButton.icon(
              onPressed: isShuffling ? null : _shuffleAnimated,
              icon: isShuffling
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.refresh),
              label: Text(isShuffling ? "重置中" : "重置"),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2D6CDF),
                foregroundColor: Colors.white,
                elevation: 0,
              ),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Row(
          children: [
            // 1. 游戏主体区域 - 占据大部分空间
            Expanded(
              child: Center(
                child: _buildGameBody(),
              ),
            ),
            
            // 2. 右侧空间 - 用于放置目标参考浮窗
            SizedBox(
              width: 280, // 留出足够空间给参考浮窗
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildCollapsibleHint(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 构建可折叠参考图 Widget
  Widget _buildCollapsibleHint() {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          setState(() {
            isHintExpanded = !isHintExpanded; // 切换状态
          });
        },
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: 240, // 固定宽度
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.15),
                blurRadius: 10,
                offset: const Offset(0, 4),
              )
            ],
            border: Border.all(color: Colors.white, width: 2),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Column(
            mainAxisSize: MainAxisSize.min, // 高度包裹内容
            children: [
              // 顶部标题栏（始终显示）
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.image, size: 18, color: Color(0xFF2D6CDF)),
                      SizedBox(width: 8),
                      Text(
                        "目标参考",
                        style: TextStyle(
                          fontWeight: FontWeight.bold, // 修正拼写
                          color: Colors.black87,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                  // 箭头动画指示
                  Icon(
                    isHintExpanded ? Icons.keyboard_arrow_down : Icons.keyboard_arrow_up,
                    color: Colors.grey,
                  ),
                ],
              ),

              // 图片区域（使用 AnimatedCrossFade 或 AnimatedSize 实现折叠动画）
              // 这里使用 AnimatedContainer 控制高度和透明度
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutQuart,
                // 展开时高度自适应（大约160），收起时高度为 0
                height: isHintExpanded ? 160 : 0,
                margin: EdgeInsets.only(top: isHintExpanded ? 8 : 0),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Opacity(
                    opacity: isHintExpanded ? 1.0 : 0.0, // 收起时隐藏内容
                    child: AspectRatio(
                      aspectRatio: cols / rows,
                      child: Image.network(
                        imageUrl,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGameBody() {
    if (tiles.isEmpty) {
      return AspectRatio(
        aspectRatio: cols / rows,
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: const [
              BoxShadow(color: Colors.black12, blurRadius: 20, offset: Offset(0, 10))
            ],
            border: Border.all(color: const Color(0xFFD1D9E6), width: 8),
          ),
          child: const Center(
            child: CircularProgressIndicator(),
          ),
        ),
      );
    }

    return AspectRatio(
      aspectRatio: cols / rows,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: const [
            BoxShadow(color: Colors.black12, blurRadius: 20, offset: Offset(0, 10))
          ],
          border: Border.all(color: const Color(0xFFD1D9E6), width: 8),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final boardWidth = constraints.maxWidth;
              final boardHeight = constraints.maxHeight;

              final tileWidth = boardWidth / cols;
              final tileHeight = boardHeight / rows;

              return Stack(
                children: List<Widget>.generate(rows * cols - 1, (numIndex) {
                  int number = numIndex + 1;
                  int originalRow = (number - 1) ~/ cols;
                  int originalCol = (number - 1) % cols;

                  int currentIndex = tiles.indexOf(number);
                  if (currentIndex == -1) return const SizedBox();

                  int currentRow = currentIndex ~/ cols;
                  int currentCol = currentIndex % cols;

                  return AnimatedPositioned(
                    key: ValueKey(number),
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOutQuad,
                    top: currentRow * tileHeight,
                    left: currentCol * tileWidth,
                    width: tileWidth,
                    height: tileHeight,
                    child: GestureDetector(
                      onTap: () => _onTileTap(currentIndex),
                      child: Padding(
                        padding: const EdgeInsets.all(1.0),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            ClipRect(
                              child: OverflowBox(
                                maxWidth: boardWidth,
                                maxHeight: boardHeight,
                                alignment: Alignment.topLeft,
                                child: Transform.translate(
                                  offset: Offset(
                                    -originalCol * tileWidth,
                                    -originalRow * tileHeight,
                                  ),
                                  child: Image.network(
                                    imageUrl,
                                    width: boardWidth,
                                    height: boardHeight,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              ),
                            ),
                            if (showNumbers)
                              Container(
                                decoration: BoxDecoration(
                                    color: Colors.black.withOpacity(0.3),
                                    border: Border.all(color: Colors.white30, width: 1)
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  "$number",
                                  style: TextStyle(
                                    fontSize: tileHeight * 0.4,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              );
            },
          ),
        ),
      ),
    );
  }
}