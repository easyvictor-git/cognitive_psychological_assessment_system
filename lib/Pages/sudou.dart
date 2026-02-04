import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';

void main() {
  runApp(const SudokuApp());
}

class SudokuApp extends StatelessWidget {
  const SudokuApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Sudoku Pro',
      theme: ThemeData(
        useMaterial3: true,
        // Sudoku.com 经典蓝
        primaryColor: const Color(0xFF4A90E2),
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF4A90E2)),
        scaffoldBackgroundColor: const Color(0xFFF8F9FA),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: Color(0xFF344861),
          elevation: 0,
        ),
      ),
      home: const SudokuGamePage(),
    );
  }
}

// --- 历史记录模型 (用于撤销) ---
class MoveSnapshot {
  final int row;
  final int col;
  final int oldVal;
  final int newVal;
  final Set<int> oldNotes;
  final Set<int> newNotes;

  MoveSnapshot({
    required this.row,
    required this.col,
    required this.oldVal,
    required this.newVal,
    required this.oldNotes,
    required this.newNotes,
  });
}

class SudokuGamePage extends StatefulWidget {
  const SudokuGamePage({super.key});

  @override
  State<SudokuGamePage> createState() => _SudokuGamePageState();
}

class _SudokuGamePageState extends State<SudokuGamePage> {
  // 游戏设置
  int gridSize = 9;
  late int boxWidth;
  late int boxHeight;

  // 状态数据
  late List<List<int>> board;           // 当前填写的数字
  late List<List<Set<int>>> notes;      // 每个格子的笔记候选数
  late List<List<int>> solution;        // 答案
  late List<List<bool>> isFixed;        // 是否是题目预设数字

  // 交互状态
  int? selectedRow;
  int? selectedCol;
  bool isMemoMode = false; // 是否开启笔记模式
  int mistakes = 0;
  List<MoveSnapshot> history = [];
  bool isSolved = false;

  @override
  void initState() {
    super.initState();
    _startNewGame(9); // 默认 9x9
  }

  void _startNewGame(int size) {
    setState(() {
      gridSize = size;
      _configureBoxSize();
      isSolved = false;
      selectedRow = null;
      selectedCol = null;
      mistakes = 0;
      history.clear();
      isMemoMode = false;

      // 生成逻辑
      SudokuGenerator generator = SudokuGenerator(
          gridSize: gridSize, boxHeight: boxHeight, boxWidth: boxWidth);

      solution = generator.generateSolution();
      // 根据难度挖空 (这里做简单区分，9x9留35个，6x6留16个，4x4留6个)
      int clues = gridSize == 9 ? 35 : (gridSize == 6 ? 16 : 6);
      board = generator.removeNumbers(solution, clues);

      // 初始化笔记网格
      notes = List.generate(
          gridSize, (_) => List.generate(gridSize, (_) => <int>{}));

      // 锁定固定位
      isFixed = List.generate(
          gridSize, (r) => List.generate(gridSize, (c) => board[r][c] != 0));
    });
  }

  void _configureBoxSize() {
    if (gridSize == 4) {
      boxHeight = 2; boxWidth = 2;
    } else if (gridSize == 6) {
      boxHeight = 2; boxWidth = 3;
    } else {
      boxHeight = 3; boxWidth = 3;
    }
  }

  // --- 动作逻辑 ---

  void _onCellTap(int row, int col) {
    if (isSolved) return;
    setState(() {
      selectedRow = row;
      selectedCol = col;
    });
  }

  void _onNumberInput(int number) {
    if (selectedRow == null || selectedCol == null || isSolved) return;
    if (isFixed[selectedRow!][selectedCol!]) return;

    int r = selectedRow!;
    int c = selectedCol!;
    int currentVal = board[r][c];

    // 如果数字已经通过各种方式填好了，就不处理
    if (currentVal == number) return;

    if (isMemoMode) {
      // --- 笔记模式逻辑 ---
      if (currentVal != 0) return; // 有正式数字时不能写笔记

      setState(() {
        Set<int> currentNotes = Set.from(notes[r][c]);
        if (currentNotes.contains(number)) {
          currentNotes.remove(number);
        } else {
          currentNotes.add(number);
        }

        // 记录历史
        history.add(MoveSnapshot(
            row: r, col: c, oldVal: 0, newVal: 0,
            oldNotes: notes[r][c], newNotes: currentNotes
        ));

        notes[r][c] = currentNotes;
      });
    } else {
      // --- 填数模式逻辑 ---
      setState(() {
        // 记录历史
        history.add(MoveSnapshot(
            row: r, col: c,
            oldVal: currentVal, newVal: number,
            oldNotes: notes[r][c], newNotes: {} // 填入数字清空笔记
        ));

        board[r][c] = number;
        notes[r][c] = {}; // 清空当前格笔记

        // 检查是否错误
        if (board[r][c] != solution[r][c]) {
          mistakes++;
        } else {
          // 填对了，智能清除相关行列宫的笔记 (可选优化，这里暂不自动清除以降低复杂度)
          _checkWin();
        }
      });
    }
  }

  void _toolUndo() {
    if (history.isEmpty || isSolved) return;
    setState(() {
      MoveSnapshot lastMove = history.removeLast();
      board[lastMove.row][lastMove.col] = lastMove.oldVal;
      notes[lastMove.row][lastMove.col] = lastMove.oldNotes;
      // 恢复选中位置
      selectedRow = lastMove.row;
      selectedCol = lastMove.col;
    });
  }

  void _toolErase() {
    if (selectedRow == null || selectedCol == null || isSolved) return;
    if (isFixed[selectedRow!][selectedCol!]) return;

    int r = selectedRow!;
    int c = selectedCol!;

    if (board[r][c] == 0 && notes[r][c].isEmpty) return;

    setState(() {
      history.add(MoveSnapshot(
          row: r, col: c,
          oldVal: board[r][c], newVal: 0,
          oldNotes: notes[r][c], newNotes: {}
      ));
      board[r][c] = 0;
      notes[r][c] = {};
    });
  }

  void _toolHint() {
    if (selectedRow == null || selectedCol == null || isSolved) return;
    int r = selectedRow!;
    int c = selectedCol!;

    // 如果已经填对了，不需要提示
    if (board[r][c] == solution[r][c]) return;

    setState(() {
      int correctVal = solution[r][c];

      history.add(MoveSnapshot(
          row: r, col: c,
          oldVal: board[r][c], newVal: correctVal,
          oldNotes: notes[r][c], newNotes: {}
      ));

      board[r][c] = correctVal;
      notes[r][c] = {}; // 清空笔记
      _checkWin();
    });
  }

  void _checkWin() {
    bool full = true;
    for (int i = 0; i < gridSize; i++) {
      for (int j = 0; j < gridSize; j++) {
        if (board[i][j] != solution[i][j]) {
          full = false;
          break;
        }
      }
    }
    if (full) {
      setState(() => isSolved = true);
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text("完美解决!"),
          content: Text("恭喜你完成了训练。\n错误次数: $mistakes"),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _startNewGame(gridSize);
              },
              child: const Text("新游戏"),
            )
          ],
        ),
      );
    }
  }

  // --- UI 构建 ---

  @override
  Widget build(BuildContext context) {
    bool isMobile = MediaQuery.of(context).size.width < 600;

    return Scaffold(
      appBar: AppBar(
        title: Text('${gridSize}x$gridSize 训练'),
        actions: [
          // 错误计数显示
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 16.0),
              child: Text("错误: $mistakes/3",
                  style: TextStyle(color: mistakes >= 3 ? Colors.red : Colors.grey[700])),
            ),
          ),
          PopupMenuButton<int>(
            icon: const Icon(Icons.tune),
            onSelected: _startNewGame,
            itemBuilder: (context) => [
              const PopupMenuItem(value: 4, child: Text("简单 (4x4)")),
              const PopupMenuItem(value: 6, child: Text("进阶 (6x6)")),
              const PopupMenuItem(value: 9, child: Text("专家 (9x9)")),
            ],
          )
        ],
      ),
      body: isMobile ? _buildMobileLayout() : _buildPadLayout(),
    );
  }

  // iPad / 宽屏布局：左右分栏
  Widget _buildPadLayout() {
    return Row(
      children: [
        Expanded(
          flex: 2,
          child: Center(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 600),
              padding: const EdgeInsets.all(20),
              child: _buildBoardAspect(),
            ),
          ),
        ),
        Container(
          width: 320,
          color: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 30),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildToolsRow(),
              const SizedBox(height: 30),
              Expanded(child: _buildNumberPad()),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton(
                    onPressed: () => _startNewGame(gridSize),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF4A90E2),
                    ),
                    child: const Text("新游戏", style: TextStyle(fontSize: 18))),
              )
            ],
          ),
        )
      ],
    );
  }

  // 手机 / 窄屏布局：垂直排列
  Widget _buildMobileLayout() {
    return Column(
      children: [
        Expanded(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: _buildBoardAspect(),
            ),
          ),
        ),
        Container(
          color: Colors.white,
          padding: const EdgeInsets.only(top: 10, bottom: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildToolsRow(),
              const SizedBox(height: 10),
              SizedBox(
                height: 200, // 限制数字键盘高度
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal:12),
                  child: _buildNumberPad(),
                ),
              ),
            ],
          ),
        )
      ],
    );
  }

  Widget _buildBoardAspect() {
    return AspectRatio(
      aspectRatio: 1,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.black,
          border: Border.all(width: 2, color: Colors.black),
        ),
        child: Column(
          children: List.generate(gridSize, (row) =>
              Expanded(
                child: Row(
                  children: List.generate(gridSize, (col) =>
                      Expanded(child: _buildCell(row, col))
                  ),
                ),
              )
          ),
        ),
      ),
    );
  }

  Widget _buildCell(int row, int col) {
    int value = board[row][col];
    bool fixed = isFixed[row][col];
    Set<int> cellNotes = notes[row][col];

    // 状态逻辑
    bool isActive = (row == selectedRow && col == selectedCol);
    bool isRelated = (row == selectedRow || col == selectedCol); // 十字线区域
    // 宫格相关高亮
    if (selectedRow != null && selectedCol != null) {
      int startR = selectedRow! - selectedRow! % boxHeight;
      int startC = selectedCol! - selectedCol! % boxWidth;
      int myStartR = row - row % boxHeight;
      int myStartC = col - col % boxWidth;
      if (startR == myStartR && startC == myStartC) isRelated = true;
    }

    bool isSameNum = false;
    if (value != 0 && selectedRow != null && selectedCol != null) {
      if (board[selectedRow!][selectedCol!] == value) {
        isSameNum = true;
      }
    }

    // 错误检查：如果填了但不是正确答案，且不是0
    bool isError = value != 0 && value != solution[row][col];

    // 颜色优先级
    Color bgColor = Colors.white;
    if (isActive) {
      bgColor = const Color(0xFFBBDEFB); // 选中: 浅蓝
    } else if (isSameNum) {
      bgColor = const Color(0xFFC7E2F7); // 相同数字: 较深
    } else if (isError) {
      bgColor = const Color(0xFFFADBD8); // 错误: 浅红
    } else if (isRelated) {
      bgColor = const Color(0xFFEBF5FB); // 相关区域: 极浅蓝 (Sudoku.com 风格)
    }

    dynamic content;
    if (value != 0) {
      // 显示大数字
      content = Text(
        "$value",
        style: TextStyle(
          fontSize: gridSize == 9 ? 24 : 32,
          fontWeight: fixed ? FontWeight.bold : FontWeight.w500,
          color: isError ? Colors.red : (fixed ? Colors.black87 : const Color(0xFF2874A6)),
        ),
      );
    } else {
      // [核心功能] 显示笔记
      if (cellNotes.isNotEmpty) {
        content = LayoutBuilder(
          builder: (ctx, constraints) {
            double size = constraints.maxWidth / 3;
            // 简单的3x3网格画笔记
            return Wrap(
              alignment: WrapAlignment.center,
              runAlignment: WrapAlignment.center,
              children: List.generate(9, (index) {
                int num = index + 1;
                return SizedBox(
                  width: size,
                  height: size,
                  child: Center(
                    child: cellNotes.contains(num)
                        ? Text("$num", style: const TextStyle(fontSize: 8, color: Colors.grey))
                        : null,
                  ),
                );
              }),
            );
          },
        );
      }
    }

    // 边框逻辑
    bool borderRight = (col + 1) % boxWidth == 0 && col != gridSize - 1;
    bool borderBottom = (row + 1) % boxHeight == 0 && row != gridSize - 1;

    return GestureDetector(
      onTap: () => _onCellTap(row, col),
      child: Container(
        decoration: BoxDecoration(
            color: bgColor,
            border: Border(
              right: BorderSide(width: borderRight ? 2 : 0.5, color: borderRight ? Colors.black87 : Colors.grey[300]!),
              bottom: BorderSide(width: borderBottom ? 2 : 0.5, color: borderBottom ? Colors.black87 : Colors.grey[300]!),
            )
        ),
        child: Center(child: content),
      ),
    );
  }

  Widget _buildToolsRow() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _buildToolBtn("撤销", Icons.replay, _toolUndo),
        _buildToolBtn("擦除", Icons.cleaning_services_outlined, _toolErase),
        _buildToolBtn(
            "笔记",
            Icons.edit,
                () => setState(() => isMemoMode = !isMemoMode),
            isActive: isMemoMode,
            badge: isMemoMode ? "ON" : "OFF"
        ),
        _buildToolBtn("提示", Icons.lightbulb_outline, _toolHint),
      ],
    );
  }

  Widget _buildToolBtn(String label, IconData icon, VoidCallback onTap, {bool isActive = false, String? badge}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Stack(
          children: [
            InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(30),
              child: Container(
                width: 50, height: 50,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isActive ? const Color(0xFF4A90E2) : const Color(0xFFF0F5F9),
                ),
                child: Icon(icon, color: isActive ? Colors.white : const Color(0xFF4A90E2)),
              ),
            ),
            if (badge != null)
              Positioned(
                right: 0, top: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  decoration: BoxDecoration(color: Colors.black87, borderRadius: BorderRadius.circular(8)),
                  child: Text(badge, style: const TextStyle(color: Colors.white, fontSize: 8)),
                ),
              )
          ],
        ),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
      ],
    );
  }

  Widget _buildNumberPad() {
    int crossCount = gridSize > 4 ? 3 : 2;
    return GridView.builder(
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossCount,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 1.6,
      ),
      itemCount: gridSize,
      itemBuilder: (ctx, idx) {
        int num = idx + 1;
        return Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => _onNumberInput(num),
            child: Container(
              decoration: BoxDecoration(
                  color: const Color(0xFFEBF5FB), // 浅蓝背景
                  borderRadius: BorderRadius.circular(8)
              ),
              alignment: Alignment.center,
              child: Text(
                  "$num",
                  style: const TextStyle(fontSize: 28, color: Color(0xFF2874A6), fontWeight: FontWeight.normal)
              ),
            ),
          ),
        );
      },
    );
  }
}

// --- 数独生成类 ---
// --- 数独生成类 ---
class SudokuGenerator {
  final int gridSize;
  final int boxHeight;
  final int boxWidth;
  SudokuGenerator({required this.gridSize, required this.boxHeight, required this.boxWidth});

  List<List<int>> generateSolution() {
    // 明确指定类型，防止推断为 dynamic
    var board = List.generate(gridSize, (_) => List<int>.filled(gridSize, 0));
    _solve(board);
    return board;
  }

  List<List<int>> removeNumbers(List<List<int>> full, int clues) {
    // 修复点：添加 <int> 泛型明确类型，替换 List.from
    var board = List.generate(gridSize, (r) => List<int>.from(full[r]));

    int removeCount = (gridSize * gridSize) - clues;
    var rng = Random();
    while (removeCount > 0) {
      int r = rng.nextInt(gridSize);
      int c = rng.nextInt(gridSize);
      if (board[r][c] != 0) {
        board[r][c] = 0;
        removeCount--;
      }
    }
    return board;
  }

  bool _solve(List<List<int>> board) {
    for (int r = 0; r < gridSize; r++) {
      for (int c = 0; c < gridSize; c++) {
        if (board[r][c] == 0) {
          List<int> nums = List.generate(gridSize, (i) => i + 1)..shuffle();
          for (int n in nums) {
            if (_isValid(board, r, c, n)) {
              board[r][c] = n;
              if (_solve(board)) return true;
              board[r][c] = 0;
            }
          }
          return false;
        }
      }
    }
    return true;
  }

  bool _isValid(List<List<int>> board, int r, int c, int n) {
    for (int i = 0; i < gridSize; i++) {
      if (board[r][i] == n) return false;
      if (board[i][c] == n) return false;
    }
    int boxStartR = r - r % boxHeight;
    int boxStartC = c - c % boxWidth;
    for (int i = 0; i < boxHeight; i++) {
      for (int j = 0; j < boxWidth; j++) {
        if (board[boxStartR + i][boxStartC + j] == n) return false;
      }
    }
    return true;
  }
}