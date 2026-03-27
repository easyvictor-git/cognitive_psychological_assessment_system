import 'dart:async';
import 'dart:math';
import 'package:cognitive_psychological_assessment_system/Routers/router.dart';
import 'package:cognitive_psychological_assessment_system/Widget/commom_tip.dart';
import 'package:cognitive_psychological_assessment_system/Common/Utils/record_manager.dart';
import 'package:epstudio_sdk_flutter/epstudio_sdk_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../Colors/app_style.dart';
import '../States/global_state.dart';
import 'game_difficulty_manager.dart';

class StroopPage extends StatelessWidget {
  const StroopPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const StroopConfigPage();
  }
}

// ================= 1. 配置页面 (Configuration) =================
class StroopConfigPage extends StatefulWidget {
  const StroopConfigPage({super.key});

  @override
  State<StroopConfigPage> createState() => _StroopConfigPageState();
}

class _StroopConfigPageState extends State<StroopConfigPage> {
  int _startLevel = 1; // 默认第1级，对应2000ms
  int _colorCount = 2; // 默认2种颜色
  double _conflictRate = 0.25; // 默认25%的概率不一致
  int _baseTrials = 10; // 基础题目数
  int _selectedPresetLevel = -1; // -1表示未选中任何预设等级，0-4对应5个预设等级
  bool _isCustomMode = false; // 是否启用自定义参数模式
  List<List<int>> _presetLevels = []; // 存储5个预设等级对应的三维参数

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    _calculatePresetLevels();
    initStroopParams();
  }

  /// 计算5个预设等级对应的三维参数
  void _calculatePresetLevels() {
    // Stroop的maxLevels: [7,5,4]
    // weights: [0.5, 0.3, 0.2]
    // initialLevels: [1,1,1]
    GameDifficultyManager manager = GameDifficultyManager(
      maxLevels: [7, 5, 4],
      weights: [0.5, 0.3, 0.2],
      initialLevels: [1, 1, 1],
    );
    
    double d1 = manager.getDifficultyPercentage();
    double p = (100.0 - d1) / 4.0;
    
    List<List<int>> presets = [];
    for (int i = 0; i < 5; i++) {
      manager.setDifficulty(d1 + p * i);
      presets.add(List.from(manager.currentLevels));
    }
    
    setState(() {
      _presetLevels = presets;
    });
  }

  /// 初始化 Stroop 游戏参数
  Future<void> initStroopParams() async {
    // 1. 加载全局通用设置
    final globalDefaultParams = {
      'exportReport': true,
      'maxGameTimeSec': 100,
      'maxGameTrials': 20,
      'enableAutoProgression': true,
      'showInstructions': true,
      'baseGameTrials': 10,
    };
    final globalParams = await globalState.loadGameParams('common_params', globalDefaultParams);
    
    // 2. 加载游戏特定设置
    final defaultParams = {
      'startLevel': 1, // 默认第1级，对应2000ms
      'colorCount': 2, // 默认2种颜色
      'conflictRate': 0.25, // 默认25%的概率不一致
    };
    final gameParams = await globalState.loadGameParams('stroop', defaultParams);

    setState(() {
      _startLevel = gameParams['startLevel'] as int? ?? 1;
      _colorCount = gameParams['colorCount'] as int? ?? 2;
      _conflictRate = gameParams['conflictRate'] as double? ?? 0.25;
      _baseTrials = globalParams['baseGameTrials'] as int? ?? 10;
      
      // 根据当前参数计算对应预设等级
      _updateSelectedPresetLevel();
    });
  }

  /// 根据当前参数更新选中的预设等级
  void _updateSelectedPresetLevel() {
    if (_presetLevels.isEmpty) return;
    
    List<int> currentLevels = [
      _startLevel,
      _colorCount - 1, // 颜色数量转换为等级 (2→1, 6→5)
      (min(_conflictRate / 0.25, 4.0)).round() // 冲突率转换为等级 (0.25→1, 1.0→4)
    ];
    
    // 检查是否完全匹配任何预设等级
    bool foundExactMatch = false;
    int exactMatchIndex = -1;
    
    for (int i = 0; i < _presetLevels.length; i++) {
      List<int> preset = _presetLevels[i];
      bool isMatch = true;
      for (int j = 0; j < 3; j++) {
        if (preset[j] != currentLevels[j]) {
          isMatch = false;
          break;
        }
      }
      if (isMatch) {
        foundExactMatch = true;
        exactMatchIndex = i;
        break;
      }
    }
    
    setState(() {
      if (foundExactMatch) {
        _selectedPresetLevel = exactMatchIndex;
        _isCustomMode = false;
      } else {
        _selectedPresetLevel = -1;
        _isCustomMode = true;
      }
    });
  }

  /// 根据预设等级更新参数
  void _updateParamsFromPresetLevel(int presetLevel) {
    if (_presetLevels.isEmpty || presetLevel < 0 || presetLevel >= _presetLevels.length) return;
    
    List<int> levels = _presetLevels[presetLevel];
    
    setState(() {
      _startLevel = levels[0];
      _colorCount = levels[1] + 1; // 等级转换为颜色数量 (1→2, 5→6)
      _conflictRate = levels[2] * 0.25; // 等级转换为冲突率 (1→25%, 4→100%)
      _selectedPresetLevel = presetLevel;
      _isCustomMode = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    bool fromSetting = context.select((GlobalState globalState) => globalState.fromSetting);
    // 使用 LayoutBuilder + SingleChildScrollView 解决高度溢出问题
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
                                  decoration: BoxDecoration(color: Colors.red[50], borderRadius: BorderRadius.circular(12)),
                                  child: const Icon(Icons.palette, color: Colors.red, size: 32),
                                ),
                                const SizedBox(width: 16),
                                const Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text("颜色密码测试", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                                      SizedBox(height: 4),
                                      Text("测量个体在冲突情境下的选择性注意与抑制控制能力，常用于评估执行功能。\n"
                                          "屏幕上显示一个颜色词（如“红色”），但用另一种颜色书写（如绿色字体）。被试需尽快说出字体颜色，而非词语本身。",
                                          style: TextStyle(color: AppStyle.textSub, fontSize: 13, height: 1.4)),
                                    ],
                                  ),
                                )
                              ],
                            ),
                          ),
                          // const SizedBox(height: 32),
                          const SizedBox(height: 20),
                          // 统一参数配置卡片
                          _buildUnifiedConfigCard(),
                        ],
                      ) : Container(),
                      // 底部开始按钮区域
                      Column(
                        children: [
                          const SizedBox(height: 20),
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
                                onPressed: () async {
                                  if (fromSetting) {//保存
                                    globalState.saveGameParams("stroop", {
                                      "startLevel" : _startLevel,
                                      "colorCount" : _colorCount,
                                      "conflictRate" : _conflictRate
                                    });
                                  } else {
                                    Map params = await initCommonParamsDeviceId();
                                    if (params['deviceId'] != '') {
                                      if (globalState.isDeviceConnected(params['deviceId'])) {
                                        // 使用安全的录制方法，处理底层状态机异常
                                        bool success = await RecordManager.instance.safeStartRecord();
                                        if (!success) {
                                          EasyLoading.showToast("录制启动失败");
                                          return;
                                        }
                                      } else {
                                        EasyLoading.showToast("请连接设备");
                                        return;
                                      }
                                    } else {
                                      EasyLoading.showToast("请添加设备");
                                      return;
                                    }

                                    Navigator.push(context, MaterialPageRoute(builder: (context) => StroopGamePage(timeDifficultyLevel: _startLevel, colorCount: _colorCount, conflictRate: _conflictRate)));
                                  }
                                },
                                child: Text(fromSetting ? "保存" : "开始测评", style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          }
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

  Widget _buildConfigCard({required String title, required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: AppStyle.cardDecoration,
      width: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(color: AppStyle.textSub, fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1)),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }

  Widget _buildUnifiedConfigCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: AppStyle.cardDecoration,
      width: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 隐藏参数设置标签
          // const Text("参数设置", style: TextStyle(color: AppStyle.textSub, fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1)),
          // const SizedBox(height: 16),
          
          if (_isCustomMode)
            Container(
              padding: const EdgeInsets.all(12),
              // margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: Colors.yellow[100],
                border: Border.all(color: Colors.yellow[400]!),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      "已启用自定义参数模式",
                      style: TextStyle(
                        color: Colors.orange[700],
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          
          // 全局难度设置
          if (_isCustomMode)
          const SizedBox(height: 20),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("预设难度等级", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<int>(
                  segments: const [
                    ButtonSegment(value: 1, label: Text("1")),
                    ButtonSegment(value: 2, label: Text("2")),
                    ButtonSegment(value: 3, label: Text("3")),
                    ButtonSegment(value: 4, label: Text("4")),
                    ButtonSegment(value: 5, label: Text("5")),
                  ],
                  selected: _selectedPresetLevel == -1 ? {} : {_selectedPresetLevel + 1},
                  emptySelectionAllowed: true,
                  onSelectionChanged: (Set<int> newSelection) {
                    if (newSelection.isNotEmpty) {
                      int level = newSelection.first - 1;
                      _updateParamsFromPresetLevel(level);
                    }
                  },
                  style: ButtonStyle(
                    backgroundColor: MaterialStateProperty.resolveWith<Color>((states) {
                      if (states.contains(MaterialState.selected)) {
                        return AppStyle.primaryBlue;
                      }
                      return Colors.white;
                    }),
                    foregroundColor: MaterialStateProperty.resolveWith<Color>((states) {
                      if (states.contains(MaterialState.selected)) {
                        return Colors.white;
                      }
                      return AppStyle.textMain;
                    }),
                  ),
                ),
              ),
            ],
          ),
          
          // 分割线（顶格）
          Container(
            width: double.infinity,
            height: 1,
            color: const Color(0xFFE0E0E0),
            margin: const EdgeInsets.symmetric(vertical: 12),
          ),
          
          // 时间难度等级
          const SizedBox(height: 0),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // 名称和难度描述
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("时间难度等级", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                    Text("最简单：2000ms/间隔：250ms/最难：250ms", style: TextStyle(fontSize: 12, color: AppStyle.textSub)),
                  ],
                ),
              ),
              // 滑块
              Expanded(
                flex: 3,
                child: Slider(
                  value: _startLevel.toDouble(),
                  min: 1,
                  max: 7,
                  divisions: 6,
                  activeColor: AppStyle.primaryBlue,
                  onChanged: (value) {
                    setState(() {
                      _startLevel = value.toInt();
                      _updateSelectedPresetLevel();
                    });
                  },
                ),
              ),
              // 当前选中
              Expanded(
                flex: 1,
                child: Text("${2000 - ((_startLevel - 1) * 250)} ms", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
              ),
            ],
          ),
          
          // 颜色数量
          const SizedBox(height: 24),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // 名称和难度描述
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("颜色数量", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                    Text("最简单：2种/间隔：1种/最难：6种", style: TextStyle(fontSize: 12, color: AppStyle.textSub)),
                  ],
                ),
              ),
              // 滑块
              Expanded(
                flex: 3,
                child: Slider(
                  value: _colorCount.toDouble(),
                  min: 2,
                  max: 6,
                  divisions: 4,
                  activeColor: AppStyle.primaryBlue,
                  onChanged: (value) {
                    setState(() {
                      _colorCount = value.toInt();
                      _updateSelectedPresetLevel();
                    });
                  },
                ),
              ),
              // 当前选中
              Expanded(
                flex: 1,
                child: Text("$_colorCount 种", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
              ),
            ],
          ),
          
          // 冲突率设置
          const SizedBox(height: 24),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // 名称和难度描述
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("字色不一致概率", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                    Text("最简单：25%/间隔：25%/最难：100%", style: TextStyle(fontSize: 12, color: AppStyle.textSub)),
                  ],
                ),
              ),
              // 滑块
              Expanded(
                flex: 3,
                child: Slider(
                  value: _conflictRate,
                  min: 0.25,
                  max: 1.0,
                  divisions: 3,
                  activeColor: AppStyle.primaryBlue,
                  onChanged: (value) {
                    setState(() {
                      _conflictRate = value;
                      _updateSelectedPresetLevel();
                    });
                  },
                ),
              ),
              // 当前选中
              Expanded(
                flex: 1,
                child: Text("${(_conflictRate * 100).toInt()}%", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ================= 2. 引导说明页 (CardInstructionPage) =================

class StroopInstructionPage extends StatefulWidget {
  StroopInstructionPage({super.key, this.timeDifficultyLevel = 1, this.colorCount = 2, this.conflictRate = 0.25});
  int timeDifficultyLevel;
  int colorCount;
  double conflictRate;

  @override
  State<StroopInstructionPage> createState() => _StroopInstructionPageState();
}

class _StroopInstructionPageState extends State<StroopInstructionPage> {
  bool _showInstructions = true;

  @override
  void initState() {
    super.initState();
    _loadGlobalSettings();
  }

  Future<void> _loadGlobalSettings() async {
    final globalDefaultParams = {
      'exportReport': true,
      'maxGameTimeSec': 100,
      'maxGameTrials': 20,
      'enableAutoProgression': true,
      'showInstructions': true,
    };
    final globalParams = await globalState.loadGameParams('common_params', globalDefaultParams);
    setState(() {
      _showInstructions = globalParams['showInstructions'] as bool? ?? true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 120, height: 120,
                decoration: BoxDecoration(color: const Color(0xFFEBE9FE), borderRadius: BorderRadius.circular(60)),
                child: Icon(Icons.palette, size: 60, color: Colors.red[400]),
              ),
              const SizedBox(height: 32),
              Text("${_showInstructions ? "任务说明:" : ""} Stroop 色调干扰", style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
              const SizedBox(height: 24),
              if (_showInstructions)
                const Text(
                  "考察抑制控制与选择性注意。\n\n"
                      "请忽略词语本身的意义，只关注它的印刷颜色。请又快又准地选择这个词语的颜色。\n\n"
                      "(例如，您看到用蓝色印刷的“红”字时，正确答案是“蓝”。)",
                  style: TextStyle(fontSize: 16, height: 1.6, color: Colors.black87),
                  textAlign: TextAlign.center,
                ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: FilledButton(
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
                      } else {
                        EasyLoading.showToast("请连接设备");
                        return;
                      }
                    } else {
                      EasyLoading.showToast("请添加设备");
                      return;
                    }

                    Navigator.push(context, MaterialPageRoute(builder: (context) => StroopGamePage(timeDifficultyLevel: widget.timeDifficultyLevel, colorCount: widget.colorCount, conflictRate: widget.conflictRate)));
                  },
                  style: FilledButton.styleFrom(
                      backgroundColor: AppStyle.primaryBlue,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))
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

  Future<Map> initCommonParamsDeviceId() async {
    final defaultParams = {
      'deviceId': "",
    };
    final params = await globalState.loadGameParams('common_params_deviceId', defaultParams);
    return params;
  }
}

// ================= 3. 游戏主界面 (Adaptive Logic - 修复溢出版) =================
class StroopGamePage extends StatefulWidget {
  int timeDifficultyLevel;
  int colorCount;
  double conflictRate;
  StroopGamePage({super.key, this.timeDifficultyLevel = 1, this.colorCount = 2, this.conflictRate = 0.25});

  @override
  State<StroopGamePage> createState() => _StroopGamePageState();
}

class _StroopGamePageState extends State<StroopGamePage> with TickerProviderStateMixin {
  final List<TrialLog> _logs = [];

  int _currentStage = 1;
  late List<int> _currentLevels; // 难度等级: [时间等级, 颜色等级, 冲突率等级]
  late int _timeLimitMs;
  late int _currentColorCount;
  late double _currentConflictRate;
  late GameDifficultyManager _difficultyManager; // 游戏难度管理器
  final int _correctNum = 2; // 连续答对2题后升一级难度
  int _consecutiveCorrectAnswers = 0; // 连续答对的题数
  bool _enableAutoProgression = true; // 全局难度进阶设置
  int _totalTrials = 20; // 总题目数，从全局参数获取
  int _baseTrials = 10; // 基础题目数，从全局参数获取

  String _word = '';
  Color _inkColor = Colors.black;
  List<ColorOption> _options = [];
  bool _isRuleReadWord = false;

  int _trialsDone = 0;
  DateTime? _trialStartTime;
  late AnimationController _timerController;

  @override
  void initState() {
    super.initState();
    // 初始化难度管理器
    _difficultyManager = GameDifficultyManager(
      maxLevels: [7, 5, 4],
      weights: [0.5, 0.3, 0.2],
      initialLevels: [
        widget.timeDifficultyLevel,
        widget.colorCount - 1, // 颜色数量转换为等级 (2→1, 6→5)
        (widget.conflictRate / 0.25).round() // 冲突率转换为等级 (0.25→1, 1.0→4)
      ],
    );
    
    // 加载全局设置
    _loadGlobalAutoProgressionSetting();
    _loadGlobalMaxTrials();
    _loadGlobalBaseTrials();
    
    // 根据难度管理器获取当前等级
    _currentLevels = _difficultyManager.currentLevels;
    
    // 根据难度等级更新参数
    _updateParamsFromLevels();
    
    _currentStage = 1;
    _timerController = AnimationController(vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _nextTrial();
    });
  }
  
  // 加载全局最大题目数设置
  Future<void> _loadGlobalMaxTrials() async {
    final globalDefaultParams = {
      'maxGameTrials': 20,
    };
    final globalParams = await globalState.loadGameParams('common_params', globalDefaultParams);
    setState(() {
      _totalTrials = globalParams['maxGameTrials'] as int? ?? 20;
    });
  }

  // 加载全局基础题目数设置
  Future<void> _loadGlobalBaseTrials() async {
    final globalDefaultParams = {
      'baseGameTrials': 10,
    };
    final globalParams = await globalState.loadGameParams('common_params', globalDefaultParams);
    setState(() {
      _baseTrials = globalParams['baseGameTrials'] as int? ?? 10;
    });
  }

  // 加载全局难度进阶设置
  Future<void> _loadGlobalAutoProgressionSetting() async {
    final globalDefaultParams = {
      'enableAutoProgression': true,
    };
    final globalParams = await globalState.loadGameParams('common_params', globalDefaultParams);
    setState(() {
      _enableAutoProgression = globalParams['enableAutoProgression'] as bool? ?? true;
    });
  }

  // 根据难度等级更新参数
  void _updateParamsFromLevels() {
    setState(() {
      _timeLimitMs = 2000 - (_currentLevels[0] - 1) * 250; // 1→2000ms, 8→250ms
      _currentColorCount = _currentLevels[1] + 1; // 1→2 colors, 5→6 colors
      _currentConflictRate = _currentLevels[2] * 0.25; // 1→25%, 4→100%
    });
  }

  @override
  void dispose() {
    _timerController.dispose();
    super.dispose();
  }

  void _nextTrial() {
    if (_trialsDone >= _totalTrials) {
      _finishGame();
      return;
    }

    final rng = Random();

    // 逻辑：规则切换
    bool switchRule = false;
    if (_currentStage >= 4) {
      switchRule = rng.nextDouble() < (_currentStage == 5 ? 0.5 : 0.4);
    }
    _isRuleReadWord = switchRule;

    // 逻辑：颜色生成
    final allColors = {
      '红': Colors.red,
      '黄': Colors.orange[700]!,
      '蓝': AppStyle.primaryBlue,
      '绿': AppStyle.success,
      '紫': Colors.purple,
      '橙': Colors.orange,
    };
    // 根据当前颜色数量选择相应数量的颜色
    final selectedColors = Map.fromEntries(
      allColors.entries.take(_currentColorCount)
    );
    final keys = selectedColors.keys.toList();

    // 使用当前冲突率
    double conflictRate = _currentConflictRate;

    String wordText = keys[rng.nextInt(keys.length)];
    Color inkVal;

    if (rng.nextDouble() < conflictRate) {
      List<String> otherKeys = List.from(keys)..remove(wordText);
      String colorKey = otherKeys[rng.nextInt(otherKeys.length)];
      inkVal = selectedColors[colorKey]!;
    } else {
      inkVal = selectedColors[wordText]!;
    }

    _options = keys.map((k) => ColorOption(k, selectedColors[k]!)).toList();
    if (_currentStage >= 3) {
      _options.shuffle();
    }

    setState(() {
      _word = wordText;
      _inkColor = inkVal;
      _trialsDone++;
      _trialStartTime = DateTime.now();
    });

    _timerController.duration = Duration(milliseconds: _timeLimitMs);
    _timerController.reset();
    _timerController.forward().whenComplete(() {
      if (mounted && _trialStartTime != null) {
        _handleResponse(null);
      }
    });
  }

  void _handleResponse(ColorOption? selected) {
    if (_trialStartTime == null) return;
    _timerController.stop();

    final now = DateTime.now();
    final rt = now.difference(_trialStartTime!).inMilliseconds;
    _trialStartTime = null;

    bool isCorrect = false;

    if (selected != null) {
      if (_isRuleReadWord) {
        final mapRev = {
          '红': Colors.red, '黄': Colors.orange[700]!,
          '蓝': AppStyle.primaryBlue, '绿': AppStyle.success
        };
        isCorrect = selected.color == mapRev[_word];
      } else {
        isCorrect = selected.color == _inkColor;
      }
    }

    _logs.add(TrialLog(
      stage: _currentStage,
      rt: selected == null ? _timeLimitMs : rt,
      isCorrect: isCorrect,
      difficultyWeight: _calculateDifficultyWeight(),
    ));

    // 处理难度进阶逻辑
    if (_enableAutoProgression) {
      // 检查是否超过基础题目
      if (_trialsDone > _baseTrials) {
        // 更新连续答对的题数
        if (isCorrect) {
          _consecutiveCorrectAnswers++;
        } else {
          // 答错时重置连续答对计数
          _consecutiveCorrectAnswers = 0;
        }
        
        // 检查是否达到连续答对2题的条件
        if (_consecutiveCorrectAnswers >= _correctNum) {
          // 使用难度管理器调整难度
          _difficultyManager.adjustDifficulty(1, 0.05);
          // 更新当前等级
          _currentLevels = _difficultyManager.currentLevels;
          // 根据新等级更新参数
          _updateParamsFromLevels();
          // 重置连续答对计数，需要再次连续答对2题才能再升级
          _consecutiveCorrectAnswers = 0;
        }
      }
    }

    Future.delayed(const Duration(milliseconds: 150), _nextTrial);
  }

  double _calculateDifficultyWeight() {
    double stageBase = _currentStage * 1.5;
    double timeBonus = (3000 / _timeLimitMs);
    return stageBase * timeBonus;
  }



  Future<void> _finishGame() async {
    bool exportReport = await globalState.initParams();
    
    // ===== 关键修复：无条件停止录制 =====
    // 只要有录制在进行，就必须停止，不管设备是否还连接
    print('🛑 [Stroop] _finishGame 被调用，准备停止录制');
    await RecordManager.instance.safeStopRecord();
    
    if (exportReport) {
      Navigator.pushReplacement(context,
          MaterialPageRoute(builder: (c) => StroopResultPage(logs: _logs)));
    } else {
      showCommonDialog(
          context: context,
          onHomePressed: () async {
            context.go('/');
          },);
    }
  }

  @override
  Widget build(BuildContext context) {
    // 获取屏幕尺寸，用于处理溢出
    final size = MediaQuery.of(context).size;
    final isSortScreen = size.height < 600;

    return WillPopScope(
      onWillPop: () async {
        return false;
      },
      child: Scaffold(
        backgroundColor: AppStyle.bg,
        appBar: AppBar(
          automaticallyImplyLeading: false,
          backgroundColor: Colors.transparent,
          elevation: 0,
          centerTitle: true,
          title:  Text("任务进行中 ($_trialsDone/$_totalTrials)", style: const TextStyle(color: AppStyle.textSub, fontSize: 14)),
          actions: [
            TextButton(
              onPressed: () async {
                // context.go('/');
                bool exportReport = await globalState.initParams();
                showCommonDialog(
                    context: context,
                    onHomePressed: () async {
                      Map params = await initCommonParamsDeviceId();
                      if (params['deviceId'] != '') {
                        if (globalState.isDeviceConnected(params['deviceId'])) {
                          // 使用安全的停止录制方法
                          await RecordManager.instance.safeStopRecord();
                        }
                      }
                      context.go('/');
                    });
              },
              child: const Text("退出", style: TextStyle(color: AppStyle.textSub)),
            )
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              // 顶部信息
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildStatusChip(Icons.timer_outlined, "${_timeLimitMs}ms 限时", Colors.blueGrey),
                    // _buildStatusChip(Icons.trending_up, "Level $_currentStage", AppStyle.primaryBlue),
                  ],
                ),
              ),
              // 进度条
              Container(
                height: 6,
                margin: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: AnimatedBuilder(
                    animation: _timerController,
                    builder: (context, child) {
                      return LinearProgressIndicator(
                        value: 1.0 - _timerController.value,
                        backgroundColor: Colors.grey[300],
                        valueColor: AlwaysStoppedAnimation(
                            Color.lerp(AppStyle.success, AppStyle.error, _timerController.value)!
                        ),
                      );
                    },
                  ),
                ),
              ),

              // 自适应的中间刺激区域
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: LayoutBuilder(
                      builder: (context, constraints) {
                        // 动态计算圆的大小，不超过宽度的80%，也不超过高度的80%
                        double circleSize = min(constraints.maxWidth, constraints.maxHeight) * 0.9;
                        if (circleSize > 300) circleSize = 300; // 最大限制

                        return Center(
                          child: Container(
                            width: circleSize,
                            height: circleSize,
                            alignment: Alignment.center,
                            decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white,
                                boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 30, spreadRadius: 5)]
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (_currentStage >= 4)
                                  Container(
                                    margin: const EdgeInsets.only(bottom: 8),
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                        color: _isRuleReadWord ? AppStyle.textMain : Colors.grey[200],
                                        borderRadius: BorderRadius.circular(20)
                                    ),
                                    child: Text(
                                      _isRuleReadWord ? "读文字含义" : "选字体颜色",
                                      style: TextStyle(
                                          fontSize: isSortScreen ? 10 : 12,
                                          fontWeight: FontWeight.bold,
                                          color: _isRuleReadWord ? Colors.white : Colors.black87
                                      ),
                                    ),
                                  ),

                                // 刺激字
                                Flexible(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Padding(
                                      padding: const EdgeInsets.all(8.0),
                                      child: Text(
                                        _word,
                                        style: TextStyle(
                                            fontSize: 100, // 基础字号，通过FittedBox自动缩放
                                            fontWeight: FontWeight.w900,
                                            color: _inkColor,
                                            height: 1.0
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }
                  ),
                ),
              ),

              // 底部选项按钮
              // 使用 Container 限制高度，防止过度溢出
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                child: LayoutBuilder(
                    builder: (context, constraints) {
                      // 计算按钮宽度
                      double w = (constraints.maxWidth - 16) / 2;
                      return Wrap(
                        spacing: 16,
                        runSpacing: 16,
                        alignment: WrapAlignment.center,
                        children: _options.map((opt) {
                          return SizedBox(
                            width: w,
                            height: isSortScreen ? 56 : 72, // 小屏幕时按钮变矮
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  foregroundColor: AppStyle.primaryBlue,
                                  shadowColor: Colors.black12,
                                  elevation: 2,
                                  padding: EdgeInsets.zero,
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                      side: BorderSide(color: Colors.grey.withOpacity(0.2), width: 1)
                                  )
                              ),
                              onPressed: () => _handleResponse(opt),
                              child: Text(opt.label, style: TextStyle(fontSize: isSortScreen ? 20 : 24, color: AppStyle.textMain, fontWeight: FontWeight.bold)),
                            ),
                          );
                        }).toList(),
                      );
                    }
                ),
              )
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusChip(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
      child: Row(
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Text(label, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 13, fontFamily: "monospace")),
        ],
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

// 数据类
class ColorOption {
  final String label;
  final Color color;
  ColorOption(this.label, this.color);
}

class TrialLog {
  final int stage;
  final int rt;
  final bool isCorrect;
  final double difficultyWeight;
  TrialLog({required this.stage, required this.rt, required this.isCorrect, required this.difficultyWeight});
}

// ================= 4. 结果报告页面 (Result Dashboard) =================
class StroopResultPage extends StatelessWidget {
  final List<TrialLog> logs;
  const StroopResultPage({super.key, required this.logs});

  @override
  Widget build(BuildContext context) {
    if (logs.isEmpty) return const Scaffold(body: Center(child: Text("无数据")));

    // 统计计算
    int correctCount = logs.where((l) => l.isCorrect).length;
    double accuracy = (correctCount / logs.length) * 100;
    int avgRT = 0;
    if (logs.isNotEmpty) {
      avgRT = logs.map((l) => l.rt).reduce((a, b) => a + b) ~/ logs.length;
    }

    double rawScore = 0;
    for (var log in logs) {
      if (log.isCorrect) {
        double speedFactor = max(0.5, (2500 - log.rt) / 1000);
        rawScore += (100 * log.difficultyWeight * speedFactor);
      }
    }
    int finalScore = rawScore.toInt();

    return Scaffold(
      backgroundColor: AppStyle.bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text("测评报告", style: TextStyle(color: AppStyle.textMain, fontWeight: FontWeight.bold)),
        leading: IconButton(
          icon: const Icon(Icons.close, color: AppStyle.textMain),
          onPressed: () => Navigator.of(context).popUntil((route) => route.isFirst),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        physics: const BouncingScrollPhysics(),
        child: Column(
          children: [
            // 1. 总分卡片
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [Color(0xFF0066CC), Color(0xFF00458B)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: const [BoxShadow(color: Color(0x660066CC), blurRadius: 20, offset: Offset(0, 8))]
              ),
              child: Column(
                children: [
                  const Text("认知综合评分", style: TextStyle(color: Colors.white70, letterSpacing: 1.2, fontSize: 13, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text("$finalScore", style: const TextStyle(color: Colors.white, fontSize: 60, fontWeight: FontWeight.w900, height: 1.0)),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(20)),
                    child: Text(
                        accuracy >= 90 ? "表现优秀" : (accuracy >= 70 ? "表现良好" : "需注意"),
                        style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500)
                    ),
                  )
                ],
              ),
            ),

            const SizedBox(height: 24),

            // 2. 核心指标
            Row(
              children: [
                Expanded(child: _buildStatBox("正确率", "${accuracy.toStringAsFixed(0)}%", icon: Icons.check_circle, color: AppStyle.success)),
                const SizedBox(width: 12),
                Expanded(child: _buildStatBox("平均反应", "${avgRT}ms", icon: Icons.timer, color: Colors.orange)),
                const SizedBox(width: 12),
                Expanded(child: _buildStatBox("最高难度系数", "${(logs.map((e)=>e.difficultyWeight).reduce(max) * 10).toStringAsFixed(1)}%")),
              ],
            ),

            const SizedBox(height: 24),

            // 3. 图表
            Container(
              padding: const EdgeInsets.all(24),
              decoration: AppStyle.cardDecoration,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.show_chart, color: AppStyle.primaryBlue),
                      SizedBox(width: 8),
                      Text("反应动态曲线 (RT Trace)", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppStyle.textMain)),
                    ],
                  ),
                  const SizedBox(height: 32),
                  SizedBox(
                    height: 180,
                    width: double.infinity,
                    child: CustomPaint(
                      painter: TrendChartPainter(logs: logs),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Center(child: Text("—— 试次序列 ——", style: TextStyle(fontSize: 11, color: AppStyle.textSub))),
                ],
              ),
            ),

            const SizedBox(height: 40),

            SizedBox(
              width: double.infinity,
              height: 52,
              child: OutlinedButton(
                onPressed: () => context.go('/'),
                style: ButtonStyle(
                  backgroundColor: MaterialStateProperty.all(AppStyle.primaryBlue),
                  foregroundColor: MaterialStateProperty.all(Colors.white),
                  shape: MaterialStateProperty.all(
                    RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                  ),
                ),
                child: const Text("返回主页", style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildStatBox(String label, String value, {IconData? icon, Color? color}) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20),
      decoration: AppStyle.cardDecoration,
      child: Column(
        children: [
          if (icon != null && color != null) ...[
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 12),
          ],
          Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppStyle.textMain)),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(fontSize: 11, color: AppStyle.textSub)),
        ],
      ),
    );
  }
}

// ================= 5. 自定义图表 =================
class TrendChartPainter extends CustomPainter {
  final List<TrialLog> logs;
  TrendChartPainter({required this.logs});

  @override
  void paint(Canvas canvas, Size size) {
    if (logs.isEmpty) return;

    final paintLine = Paint()
      ..color = AppStyle.primaryBlue
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final paintDotCorrect = Paint()..color = AppStyle.primaryBlue..style = PaintingStyle.fill;
    final paintDotError = Paint()..color = AppStyle.error..style = PaintingStyle.fill;

    final paintGrid = Paint()
      ..color = Colors.grey[200]!
      ..strokeWidth = 1.0;

    // Grid
    for (int i = 0; i <= 4; i++) {
      double y = size.height * (i / 4);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paintGrid);
    }

    double maxY = 3000.0;
    double stepX = size.width / (logs.length - 1 > 0 ? logs.length - 1 : 1);

    Path path = Path();

    for (int i = 0; i < logs.length; i++) {
      double x = i * stepX;
      double rt = logs[i].rt.toDouble();

      double y = size.height - (rt / maxY * size.height).clamp(0.0, size.height);

      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
      canvas.drawCircle(Offset(x, y), 4, logs[i].isCorrect ? paintDotCorrect : paintDotError);
    }
    canvas.drawPath(path, paintLine);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
