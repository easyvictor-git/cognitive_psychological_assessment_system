import 'package:flutter/material.dart';
import 'dart:math';
import 'dart:async';
import 'package:epstudio_sdk_flutter/epstudio_sdk_flutter.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import '../States/global_state.dart';
import '../Colors/app_style.dart';
import '../Widget/commom_tip.dart';

// 初始化全局状态
final GlobalState globalState = GlobalState.getInstance();

// ---------------------------------------------------------------------------
// 1. 游戏配置传输对象
// ---------------------------------------------------------------------------

class TMTGameConfig {
  final int maxDurationSeconds;
  final int maxTrials;
  final bool adaptiveEnabled;
  final int startLevel;

  TMTGameConfig({
    required this.maxDurationSeconds,
    required this.maxTrials,
    required this.adaptiveEnabled,
    required this.startLevel,
  });
}

// ---------------------------------------------------------------------------
// 2. 数据定义
// ---------------------------------------------------------------------------

enum GameMode { partA, partB }
enum AppState { intro, playing, intermission, report }

class TestResult {
  final Duration duration;
  final int errors;
  TestResult(this.duration, this.errors);
}

// ---------------------------------------------------------------------------
// 3. 配置页面
// ---------------------------------------------------------------------------

class TMTPage extends StatefulWidget {
  final bool fromSetting;
  const TMTPage({super.key, this.fromSetting = false});

  @override
  State<TMTPage> createState() => _TMTPageState();
}

class _TMTPageState extends State<TMTPage> {
  double _maxDuration = 120.0;
  double _maxTrials = 20.0;
  bool _adaptiveEnabled = true;
  int _selectedLevel = 1;

  @override
  void initState() {
    super.initState();
    _initTMTParams();
  }

  Future<void> _initTMTParams() async {
    // 1. 加载全局通用设置
    final globalDefaultParams = {
      'exportReport': true,
      'maxGameTimeSec': 100,
      'maxGameTrials': 20,
      'enableAutoProgression': true,
      'showInstructions': true,
    };
    final globalParams = await globalState.loadGameParams('common_params', globalDefaultParams);
    
    // 2. 加载游戏特定设置
    final defaultParams = {
      'maxDuration': globalParams['maxGameTimeSec'] as int? ?? 120,
      'maxTrials': globalParams['maxGameTrials'] as int? ?? 20,
      'adaptiveEnabled': globalParams['enableAutoProgression'] as bool? ?? true,
      'selectedLevel': 1,
    };

    final gameParams = await globalState.loadGameParams('tmt', defaultParams);

    setState(() {
      _maxDuration = (gameParams['maxDuration'] as num?)?.toDouble() ?? (globalParams['maxGameTimeSec'] as int? ?? 120).toDouble();
      _maxTrials = (gameParams['maxTrials'] as num?)?.toDouble() ?? (globalParams['maxGameTrials'] as int? ?? 20).toDouble();
      _adaptiveEnabled = gameParams['adaptiveEnabled'] as bool? ?? (globalParams['enableAutoProgression'] as bool? ?? false);
      _selectedLevel = gameParams['selectedLevel'] as int? ?? 1;
    });
  }

  void _startGame() {
    final config = TMTGameConfig(
      maxDurationSeconds: _maxDuration.toInt(),
      maxTrials: _maxTrials.toInt(),
      adaptiveEnabled: _adaptiveEnabled,
      startLevel: _selectedLevel,
    );

    Navigator.push(context, MaterialPageRoute(builder: (_) => TMTInstructionPage(config: config)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppStyle.bg,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            // 第一部分：游戏的图标介绍和规则说明
            Container(
              padding: const EdgeInsets.all(24),
              decoration: AppStyle.cardDecoration,
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: Colors.blue[50], borderRadius: BorderRadius.circular(12)),
                    child: const Icon(Icons.gesture, color: Colors.blue, size: 32),
                  ),
                  const SizedBox(width: 16),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('数字字母迷宫测评', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        SizedBox(height: 4),
                        Text('评估处理速度、任务切换与视觉追踪能力，常用于脑损伤筛查。\n请按顺序连接数字和字母，完成两个阶段的任务：\nPart A：按顺序连接数字 1→2→3...\nPart B：按顺序连接数字和字母 A1→B2→C3...',
                            style: TextStyle(color: AppStyle.textSub, fontSize: 13, height: 1.4)),
                      ],
                    ),
                  )
                ],
              ),
            ),
            const SizedBox(height: 24),

            // 第二部分：参数的设置
            Container(
              padding: const EdgeInsets.all(24),
              decoration: AppStyle.cardDecoration,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('游戏参数设置', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 20),
                  
                  // 总时间设置
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // 名称和描述
                      Expanded(
                        flex: 2,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('总时间', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                            Text('最短：30秒/最长：300秒', style: TextStyle(fontSize: 12, color: AppStyle.textSub)),
                          ],
                        ),
                      ),
                      // 滑块
                      Expanded(
                        flex: 3,
                        child: Slider(
                          value: _maxDuration,
                          min: 30,
                          max: 300,
                          activeColor: AppStyle.primaryBlue,
                          onChanged: (value) {
                            setState(() {
                              _maxDuration = value;
                            });
                          },
                        ),
                      ),
                      // 当前值
                      Expanded(
                        flex: 1,
                        child: Text('${_maxDuration.toInt()}秒', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // 总题目设置
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // 名称和描述
                      Expanded(
                        flex: 2,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('总题目', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                            Text('最少：10题/最多：100题', style: TextStyle(fontSize: 12, color: AppStyle.textSub)),
                          ],
                        ),
                      ),
                      // 滑块
                      Expanded(
                        flex: 3,
                        child: Slider(
                          value: _maxTrials,
                          min: 10,
                          max: 100,
                          activeColor: AppStyle.primaryBlue,
                          onChanged: (value) {
                            setState(() {
                              _maxTrials = value;
                            });
                          },
                        ),
                      ),
                      // 当前值
                      Expanded(
                        flex: 1,
                        child: Text('${_maxTrials.toInt()}题', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // 难度等级设置
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // 名称和描述
                      Expanded(
                        flex: 2,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('难度等级', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                            Text('最简单：1级/最难：5级', style: TextStyle(fontSize: 12, color: AppStyle.textSub)),
                          ],
                        ),
                      ),
                      // 滑块
                      Expanded(
                        flex: 3,
                        child: Slider(
                          value: _selectedLevel.toDouble(),
                          min: 1,
                          max: 5,
                          divisions: 4,
                          activeColor: AppStyle.primaryBlue,
                          onChanged: (value) {
                            setState(() {
                              _selectedLevel = value.toInt();
                            });
                          },
                        ),
                      ),
                      // 当前值
                      Expanded(
                        flex: 1,
                        child: Text('$_selectedLevel级', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // 第三部分：保存参数
            Align(
              alignment: Alignment.centerRight,
              child: SizedBox(
                width: 180,
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppStyle.primaryBlue,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 2,
                  ),
                  onPressed: () {
                    globalState.saveGameParams('tmt', {
                      'maxDuration': _maxDuration.toInt(),
                      'maxTrials': _maxTrials.toInt(),
                      'adaptiveEnabled': _adaptiveEnabled,
                      'selectedLevel': _selectedLevel,
                    });
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('参数保存成功')),
                    );
                  },
                  child: const Text('保存', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ),
              ),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 4. 引导说明页
// ---------------------------------------------------------------------------

class TMTInstructionPage extends StatelessWidget {
  final TMTGameConfig config;
  const TMTInstructionPage({super.key, required this.config});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 120, height: 120,
                decoration: BoxDecoration(
                  color: const Color(0xFFE3F2FD),
                  borderRadius: BorderRadius.circular(60),
                ),
                child: Icon(Icons.gesture, size: 60, color: AppStyle.primaryBlue),
              ),
              const SizedBox(height: 32),
              const Text(
                '任务说明: 连线测试 (TMT)',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 24),
              const Text(
                '测评分为两个阶段：',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              const Text(
                '第一阶段 (Part A):\n按顺序连接数字 1 -> 2 -> 3 ...',
                style: TextStyle(fontSize: 16, height: 1.6),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              const Text(
                '第二阶段 (Part B):\n按顺序连接数字和字母 A1 -> B2 -> C3 ...',
                style: TextStyle(fontSize: 16, height: 1.6),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              const Text(
                '请尽可能快地完成连线，且不要出错。',
                style: TextStyle(fontSize: 16, fontStyle: FontStyle.italic),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 48),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppStyle.primaryBlue,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () async {
                    Map params = await initCommonParamsDeviceId();
                    if (params['deviceId'] != '') {
                      if (globalState.devicesList.any((element) => (element.address == params['deviceId'] && element.isConnecting))) {
                        await EPStudioSdkFlutter.instance.startRecord();
                      } else {
                        EasyLoading.showToast("请连接设备");
                        return;
                      }
                    } else {
                      EasyLoading.showToast("请添加设备");
                      return;
                    }
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => TMTController(config: config),
                      ),
                    );
                  },
                  child: const Text(
                    '开始测评',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<Map> initCommonParamsDeviceId() async {
    final defaultParams = {
      'deviceId': "",
    };
    final params = await globalState.loadGameParams('common_params_deviceId', defaultParams);
    return params;
  }
}

class Node {
  final int sequenceId; // 逻辑顺序
  final String label;   // 显示文本
  final Offset pos;     // 坐标
  bool isConnected;

  Node(this.sequenceId, this.label, this.pos, {this.isConnected = false});
}

// ---------------------------------------------------------------------------
// 3. 状态控制器 (管理整个测评流程)
// ---------------------------------------------------------------------------

class TMTController extends StatefulWidget {
  final TMTGameConfig config;
  const TMTController({super.key, required this.config});

  @override
  State<TMTController> createState() => _TMTControllerState();
}

class _TMTControllerState extends State<TMTController> {
  AppState _state = AppState.intro;
  GameMode _currentMode = GameMode.partA;

  TestResult? _resultA;
  TestResult? _resultB;

  // 开始 Part A
  void _startPartA() {
    setState(() {
      _currentMode = GameMode.partA;
      _state = AppState.playing;
    });
  }

  // Part A 完成，进入中场休息/说明
  void _finishPlaying(Duration duration, int errors) {
    if (_currentMode == GameMode.partA) {
      setState(() {
        _resultA = TestResult(duration, errors);
        _state = AppState.intermission; // 进入 Part B 说明页
      });
    } else {
      // Part B 完成
      setState(() {
        _resultB = TestResult(duration, errors);
        _state = AppState.report;
      });
    }
  }

  // 开始 Part B
  void _startPartB() {
    setState(() {
      _currentMode = GameMode.partB;
      _state = AppState.playing;
    });
  }

  // 重置整个流程
  void _resetGame() {
    setState(() {
      _resultA = null;
      _resultB = null;
      _currentMode = GameMode.partA;
      _state = AppState.intro;
    });
  }

  @override
  Widget build(BuildContext context) {
    switch (_state) {
      case AppState.intro:
        return IntroScreen(onStart: _startPartA);

      case AppState.playing:
      // 使用 Key 强制重建 Widget，确保每次生成的图都是新的
        return GameScreen(
            key: ValueKey(_currentMode),
            mode: _currentMode,
            config: widget.config,
            onFinish: _finishPlaying
        );

      case AppState.intermission:
        return IntermissionScreen(onStartB: _startPartB);

      case AppState.report:
        return ReportScreen(
          resultA: _resultA!,
          resultB: _resultB!,
          onRestart: _resetGame,
        );
    }
  }
}

// ---------------------------------------------------------------------------
// 4. 欢迎与说明界面 (Part A)
// ---------------------------------------------------------------------------

class IntroScreen extends StatelessWidget {
  final VoidCallback onStart;

  const IntroScreen({super.key, required this.onStart});

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        return false;
      },
      child: Scaffold(
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(32),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 500),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.psychology, size: 80, color: Color(0xFF64B5F6)),
                  const SizedBox(height: 24),
                  const Text(
                    "TMT 综合测评",
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    "测评分为两个阶段 (Part A & Part B)\n请尽可能快地完成连线，且不要出错。",
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey, fontSize: 16, height: 1.5),
                  ),
                  const SizedBox(height: 40),

                  _buildPhaseCard(
                      "第一阶段: Part A",
                      "单纯的数字连线。\n按顺序连接：1 -> 2 -> 3 ...",
                      Icons.looks_one,
                      Colors.blueAccent
                  ),

                  const SizedBox(height: 40),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blueAccent,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: onStart,
                      child: const Text("开始 Part A", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPhaseCard(String title, String desc, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white10,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 32),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
                const SizedBox(height: 4),
                Text(desc, style: TextStyle(color: color, fontSize: 14)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 5. 中场说明界面 (Part B 前奏)
// ---------------------------------------------------------------------------

class IntermissionScreen extends StatelessWidget {
  final VoidCallback onStartB;

  const IntermissionScreen({super.key, required this.onStartB});

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        return false;
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF121212),
        body: Center(
          child: Container(
            padding: const EdgeInsets.all(32),
            constraints: const BoxConstraints(maxWidth: 500),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.check_circle_outline, size: 60, color: Colors.greenAccent),
                const SizedBox(height: 20),
                const Text("Part A 完成!", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                const SizedBox(height: 40),

                const Divider(color: Colors.white24),
                const SizedBox(height: 40),

                const Text("准备进入第二阶段", style: TextStyle(color: Colors.grey, fontSize: 16)),
                const SizedBox(height: 10),
                const Text("Part B: 认知转换", style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.orangeAccent)),
                const SizedBox(height: 24),

                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.orangeAccent.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.orangeAccent.withOpacity(0.3)),
                  ),
                  child: const Column(
                    children: [
                      Text("规则变化", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.orangeAccent)),
                      SizedBox(height: 12),
                      Text(
                        "你需要交替连接数字和字母：\n\n1 ➔ A ➔ 2 ➔ B ➔ 3 ➔ C ...",
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 18, height: 1.4),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 40),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orangeAccent,
                      foregroundColor: Colors.black,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: onStartB,
                    child: const Text("开始 Part B", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 6. 游戏主界面 (通用逻辑)
// ---------------------------------------------------------------------------

class GameScreen extends StatefulWidget {
  final GameMode mode;
  final Function(Duration, int) onFinish;
  final TMTGameConfig config;

  const GameScreen({super.key, required this.mode, required this.onFinish, required this.config});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  int _totalNodes = 25; // 保持25个点以适应屏幕
  final double _nodeRadius = 18.0;

  List<Node> _nodes = [];
  int _targetSequence = 1;
  int _errorCount = 0;

  Stopwatch _stopwatch = Stopwatch();
  Timer? _timer;
  Timer? _gameTimer;

  Offset? _currentDragPos;
  bool _isPenaltyFlash = false;
  bool _isLayoutReady = false;

  @override
  void dispose() {
    _timer?.cancel();
    _gameTimer?.cancel();
    _stopwatch.stop();
    super.dispose();
  }

  void _generateNodes(Size size) {
    if (_isLayoutReady) return;

    final Random rng = Random();
    _nodes.clear();

    // 留边距
    double padding = 25.0;
    double w = size.width - padding * 2;
    double h = size.height - padding * 2;

    int itemsCreated = 0;
    int attempts = 0;

    while (itemsCreated < _totalNodes && attempts < 2000) {
      attempts++;
      Offset proposal = Offset(
          padding + rng.nextDouble() * w,
          padding + rng.nextDouble() * h - 40 // simple header offset
      );

      bool overlap = false;
      for (var n in _nodes) {
        if ((n.pos - proposal).distance < (_nodeRadius * 2.4)) {
          overlap = true;
          break;
        }
      }

      if (!overlap) {
        itemsCreated++;
        String label;

        if (widget.mode == GameMode.partA) {
          label = "$itemsCreated";
        } else {
          // Part B: 1, A, 2, B, 3, C...
          if (itemsCreated % 2 != 0) {
            // 奇数位 1,3,5 -> 1,2,3
            label = "${(itemsCreated + 1) ~/ 2}";
          } else {
            // 偶数位 2,4,6 -> A,B,C
            int charIndex = itemsCreated ~/ 2;
            label = String.fromCharCode(64 + charIndex);
          }
        }
        _nodes.add(Node(itemsCreated, label, proposal));
      }
    }

    if (_nodes.isNotEmpty) {
      _nodes[0].isConnected = true;
      _isLayoutReady = true;
      _startTimer();
    }
  }

  void _startTimer() {
    _stopwatch.start();
    _timer = Timer.periodic(const Duration(milliseconds: 100), (timer) {
      if (mounted) setState(() {});
    });

    // 添加游戏时间限制
    _gameTimer = Timer(Duration(seconds: widget.config.maxDurationSeconds), () {
      if (mounted) {
        _stopwatch.stop();
        _timer?.cancel();
        // 只有Part B结束时才停止数据记录
        if (widget.mode == GameMode.partB) {
          _stopRecord();
        }
        widget.onFinish(_stopwatch.elapsed, _errorCount);
      }
    });
  }

  void _onPanStart(DragStartDetails details) {
    int activeId = _targetSequence;
    if (activeId >= _totalNodes) return;
    Node startNode = _nodes.firstWhere((n) => n.sequenceId == activeId);

    if ((details.localPosition - startNode.pos).distance <= _nodeRadius * 2.5) {
      setState(() {
        _currentDragPos = details.localPosition;
      });
    }
  }

  void _onPanUpdate(DragUpdateDetails details) {
    if (_currentDragPos != null) {
      setState(() {
        _currentDragPos = details.localPosition;
      });
    }
  }

  void _onPanEnd(DragEndDetails details) {
    if (_currentDragPos == null) return;

    int goalId = _targetSequence + 1;
    if (goalId > _totalNodes) return;

    Node goalNode = _nodes.firstWhere((n) => n.sequenceId == goalId);
    double dist = (goalNode.pos - _currentDragPos!).distance;

    if (dist <= _nodeRadius * 2.5) {
      // Correct
      setState(() {
        goalNode.isConnected = true;
        _targetSequence++;
        _currentDragPos = null;
      });
      // Finish
      if (_targetSequence == _totalNodes) {
        _stopwatch.stop();
        _timer?.cancel();
        // 只有Part B结束时才停止数据记录
        if (widget.mode == GameMode.partB) {
          _stopRecord();
        }
        Future.delayed(const Duration(milliseconds: 500), () {
          widget.onFinish(_stopwatch.elapsed, _errorCount);
        });
      }
    } else {
      // Check Wrong Hit
      bool hitWrong = false;
      for (var n in _nodes) {
        if (n.sequenceId != goalId && n.sequenceId != _targetSequence &&
            (n.pos - _currentDragPos!).distance <= _nodeRadius * 2.5) {
          hitWrong = true;
          break;
        }
      }

      setState(() {
        if (hitWrong) {
          _errorCount++;
          _isPenaltyFlash = true;
        }
        _currentDragPos = null;
      });

      if (hitWrong) {
        Future.delayed(const Duration(milliseconds: 150), () {
          if (mounted) setState(() => _isPenaltyFlash = false);
        });
      }
    }
  }

  Future<void> _stopRecord() async {
    Map params = await initCommonParamsDeviceId();
    if (params['deviceId'] != '') {
      if (globalState.devicesList.any((element) => (element.address == params['deviceId']))) {
        await EPStudioSdkFlutter.instance.stopRecord();
      }
    }
  }

  Future<Map> initCommonParamsDeviceId() async {
    final defaultParams = {
      'deviceId': "",
    };
    final params = await globalState.loadGameParams('common_params_deviceId', defaultParams);
    return params;
  }

  @override
  Widget build(BuildContext context) {
    Color headerColor = widget.mode == GameMode.partA ? Colors.blueAccent : Colors.orangeAccent;

    return WillPopScope(
      onWillPop: () async {
        return false;
      },
      child: Scaffold(
        body: AnimatedContainer(
          duration: const Duration(milliseconds: 100),
          color: _isPenaltyFlash ? const Color(0xFF4A1A1A) : const Color(0xFF1E1E1E),
          child: SafeArea(
            child: Column(
              children: [
                // 状态栏
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  color: Colors.black26,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(widget.mode == GameMode.partA ? Icons.looks_one : Icons.shuffle, color: headerColor, size: 20),
                          const SizedBox(width: 8),
                          Text(widget.mode == GameMode.partA ? "Part A" : "Part B",
                              style: TextStyle(color: headerColor, fontWeight: FontWeight.bold, fontSize: 18)),
                        ],
                      ),
                      Text("${(_stopwatch.elapsedMilliseconds / 1000).toStringAsFixed(1)}s",
                          style: const TextStyle(fontFamily: 'Monospace', fontSize: 20, color: Colors.white)),
                    ],
                  ),
                ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (ctx, constraints) {
                      if (!_isLayoutReady) {
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          _generateNodes(Size(constraints.maxWidth, constraints.maxHeight));
                          setState(() {});
                        });
                        return const Center(child: CircularProgressIndicator());
                      }

                      return GestureDetector(
                        onPanStart: _onPanStart,
                        onPanUpdate: _onPanUpdate,
                        onPanEnd: _onPanEnd,
                        behavior: HitTestBehavior.opaque,
                        child: CustomPaint(
                          size: Size.infinite,
                          painter: TMTPainter(
                            nodes: _nodes,
                            currentDragPos: _currentDragPos,
                            lastConnectedSeq: _targetSequence,
                            nodeRadius: _nodeRadius,
                            themeColor: headerColor,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 7. 绘图器
// ---------------------------------------------------------------------------

class TMTPainter extends CustomPainter {
  final List<Node> nodes;
  final Offset? currentDragPos;
  final int lastConnectedSeq;
  final double nodeRadius;
  final Color themeColor;

  TMTPainter({
    required this.nodes,
    required this.currentDragPos,
    required this.lastConnectedSeq,
    required this.nodeRadius,
    required this.themeColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paintLineStored = Paint()
      ..color = Colors.white24
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final paintLineActive = Paint()
      ..color = themeColor
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final textPainter = TextPainter(textDirection: TextDirection.ltr);

    // 历史线
    for (int i = 1; i < lastConnectedSeq; i++) {
      Node start = nodes.firstWhere((n) => n.sequenceId == i);
      Node end = nodes.firstWhere((n) => n.sequenceId == i + 1);
      canvas.drawLine(start.pos, end.pos, paintLineStored);
    }

    // 当前拖拽线
    if (currentDragPos != null) {
      Node start = nodes.firstWhere((n) => n.sequenceId == lastConnectedSeq);
      canvas.drawLine(start.pos, currentDragPos!, paintLineActive);
    }

    // 节点绘制
    for (var node in nodes) {
      Paint fillPaint = Paint()..style = PaintingStyle.fill;
      Paint borderPaint = Paint()..style = PaintingStyle.stroke..strokeWidth = 1.5..color = Colors.white54;

      if (node.sequenceId <= lastConnectedSeq) {
        // 已连接
        if (node.sequenceId == lastConnectedSeq) {
          // 当前起点 (高亮)
          fillPaint.color = themeColor;
          borderPaint.color = Colors.white;
        } else {
          // 历史点
          fillPaint.color = Colors.white12;
        }
      } else {
        // 未连接 (无视觉提示)
        fillPaint.color = Colors.transparent;
      }

      canvas.drawCircle(node.pos, nodeRadius, fillPaint);
      canvas.drawCircle(node.pos, nodeRadius, borderPaint);

      textPainter.text = TextSpan(
        text: node.label,
        style: TextStyle(
            color: node.sequenceId == lastConnectedSeq ? Colors.black : Colors.white70,
            fontSize: 16,
            fontWeight: node.sequenceId == lastConnectedSeq ? FontWeight.bold : FontWeight.normal
        ),
      );
      textPainter.layout();
      textPainter.paint(
          canvas,
          node.pos - Offset(textPainter.width / 2, textPainter.height / 2)
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

// ---------------------------------------------------------------------------
// 8. 综合报告界面
// ---------------------------------------------------------------------------

class ReportScreen extends StatelessWidget {
  final TestResult resultA;
  final TestResult resultB;
  final VoidCallback onRestart;

  const ReportScreen({
    super.key,
    required this.resultA,
    required this.resultB,
    required this.onRestart
  });

  Future<Map> initCommonParamsDeviceId() async {
    final defaultParams = {
      'deviceId': "",
    };
    final params = await globalState.loadGameParams('common_params_deviceId', defaultParams);
    return params;
  }

  @override
  Widget build(BuildContext context) {
    double secA = resultA.duration.inMilliseconds / 1000.0;
    double secB = resultB.duration.inMilliseconds / 1000.0;

    // 关键指标：B-A 差值，反映了纯粹的执行功能/转换成本
    double delta = secB - secA;
    // B/A 比率
    double ratio = (secA > 0) ? secB / secA : 0;

    return Scaffold(
      backgroundColor: const Color(0xFF1E1E1E),
      appBar: AppBar(
        title: const Text("综合测评报告"),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            // 分项数据卡片
            Row(
              children: [
                Expanded(child: _buildMiniResultCard("Part A", secA, resultA.errors, Colors.blueAccent)),
                const SizedBox(width: 12),
                Expanded(child: _buildMiniResultCard("Part B", secB, resultB.errors, Colors.orangeAccent)),
              ],
            ),

            const SizedBox(height: 30),

            // 核心分析卡片
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                    colors: [Colors.purple.shade900.withOpacity(0.8), Colors.black],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white24),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("认知灵活性分析 (B - A)", style: TextStyle(color: Colors.white70, fontSize: 16)),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                          delta.toStringAsFixed(2),
                          style: const TextStyle(fontSize: 42, fontWeight: FontWeight.bold, color: Colors.purpleAccent)
                      ),
                      const SizedBox(width: 8),
                      const Text("s (转换成本)", style: TextStyle(color: Colors.white38, fontSize: 18, height: 2.0)),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Text(
                    "比率 (B/A): ${ratio.toStringAsFixed(2)}",
                    style: const TextStyle(color: Colors.white54, fontWeight: FontWeight.w500),
                  ),
                  const Divider(color: Colors.white24, height: 30),
                  Text(
                    _generateConclusion(delta, ratio, resultB.errors),
                    style: const TextStyle(color: Colors.white, height: 1.5),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.refresh),
                label: const Text("重新测试", style: TextStyle(fontSize: 18)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white10,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () async {
                    Map params = await initCommonParamsDeviceId();
                    if (params['deviceId'] != '') {
                      if (globalState.devicesList.any((element) => (element.address == params['deviceId']))) {
                        await EPStudioSdkFlutter.instance.stopRecord();
                      }
                    }
                    onRestart();
                  },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMiniResultCard(String title, double seconds, int errors, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(color: color, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text("${seconds.toStringAsFixed(1)}s", style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text("$errors 错误", style: TextStyle(color: errors > 0 ? Colors.redAccent : Colors.white54, fontSize: 13)),
        ],
      ),
    );
  }

  String _generateConclusion(double delta, double ratio, int errorsB) {
    // 简单的解释逻辑 (非严谨医学诊断)
    String text = "评估：";

    if (errorsB > 1) {
      text += "在复杂任务(Part B)中出现了多次连线错误，表明在高负荷下的抗干扰能力和冲动控制可能需要加强。";
    } else {
      // ratio通常在 2.0 - 3.0 之间
      if (ratio < 2.0) {
        text += "您的认知思维转换非常流畅！Part B 也就是更复杂的任务并没有显著拖累您的速度。";
      } else if (ratio < 3.0) {
        text += "您的认知转换能力处于正常范围内。随着任务难度增加，耗时成比例增加。";
      } else {
        text += "在 Part B 中耗时明显增加，这可能表明‘任务集转换’（Task Switching）对您的大脑构成了较大的认知与执行负荷。";
      }
    }
    return text;
  }
}