import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import '../States/global_state.dart';
import '../Colors/app_style.dart';
import 'game_difficulty_manager.dart';

final GlobalState globalState = GlobalState.getInstance();

// 打地鼠游戏配置页面
class MoleConfigPage extends StatefulWidget {
  const MoleConfigPage({super.key});

  @override
  State<MoleConfigPage> createState() => _MoleConfigPageState();
}

class _MoleConfigPageState extends State<MoleConfigPage> {
  int _distractorType = 1; // 1: 无干扰, 2: 明显干扰, 3: 不明显干扰
  int _stimulusDuration = 8; // 1-8, 对应 2000ms-250ms
  double _distractorProb = 0.5; // 0.5, 0.3, 0.1
  int _baseTrials = 10;
  int _selectedPresetLevel = -1; // -1表示未选中任何预设等级，0-4对应5个预设等级
  bool _isCustomMode = false; // 是否启用自定义参数模式
  List<List<int>> _presetLevels = []; // 存储5个预设等级对应的三维参数

  @override
  void initState() {
    super.initState();
    _calculatePresetLevels();
    _initMoleParams();
  }

  /// 计算5个预设等级对应的三维参数
  void _calculatePresetLevels() {
    // 直接计算5个预设等级的参数，确保每个等级对应不同的参数组合
    List<List<int>> presets = [];
    
    // L1: 最简单 [1, 1, 1] (无干扰, 最长时间, 最高概率)
    presets.add([1, 1, 1]);
    
    // L2: 较简单 [1, 3, 1] (无干扰, 中等时间, 最高概率)
    presets.add([1, 3, 1]);
    
    // L3: 中等 [2, 5, 2] (明显干扰, 较短时间, 中等概率)
    presets.add([2, 5, 2]);
    
    // L4: 较难 [2, 7, 2] (明显干扰, 很短时间, 中等概率)
    presets.add([2, 7, 2]);
    
    // L5: 最难 [3, 8, 3] (不明显干扰, 最短时间, 最低概率)
    presets.add([3, 8, 3]);
    
    setState(() {
      _presetLevels = presets;
    });
  }

  /// 初始化打地鼠游戏参数
  Future<void> _initMoleParams() async {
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
      'distractorType': 1, // 默认无干扰
      'stimulusDuration': 1, // 默认最长时间（最简单）
      'distractorProb': 0.5, // 默认最高概率
    };
    final gameParams = await globalState.loadGameParams('mole', defaultParams);

    setState(() {
      _distractorType = gameParams['distractorType'] as int? ?? 1;
      _stimulusDuration = gameParams['stimulusDuration'] as int? ?? 8;
      _distractorProb = gameParams['distractorProb'] as double? ?? 0.5;
      _baseTrials = globalParams['baseGameTrials'] as int? ?? 10;
      
      // 根据当前参数计算对应预设等级
      _updateSelectedPresetLevel();
    });
  }

  /// 根据当前参数更新选中的预设等级
  void _updateSelectedPresetLevel() {
    if (_presetLevels.isEmpty) return;
    
    List<int> currentLevels = [
      _distractorType,
      _stimulusDuration,
      _getProbabilityLevel(_distractorProb)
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

  /// 根据概率值获取对应的等级
  int _getProbabilityLevel(double prob) {
    if (prob == 0.5) return 1;
    if (prob == 0.3) return 2;
    if (prob == 0.1) return 3;
    return 1;
  }

  /// 根据等级获取对应的概率值
  double _getProbabilityFromLevel(int level) {
    switch (level) {
      case 1:
        return 0.5;
      case 2:
        return 0.3;
      case 3:
        return 0.1;
      default:
        return 0.5;
    }
  }

  /// 根据预设等级更新参数
  void _updateParamsFromPresetLevel(int presetLevel) {
    if (_presetLevels.isEmpty || presetLevel < 0 || presetLevel >= _presetLevels.length) return;
    
    List<int> levels = _presetLevels[presetLevel];
    
    setState(() {
      _distractorType = levels[0];
      _stimulusDuration = levels[1];
      _distractorProb = _getProbabilityFromLevel(levels[2]);
      _selectedPresetLevel = presetLevel;
      _isCustomMode = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    bool fromSetting = true; // 始终是从设置页面进入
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
                                  decoration: BoxDecoration(color: Colors.orange[50], borderRadius: BorderRadius.circular(12)),
                                  child: const Icon(Icons.sports_esports, color: Colors.orange, size: 32),
                                ),
                                const SizedBox(width: 16),
                                const Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text("快乐打地鼠", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                                      SizedBox(height: 4),
                                      Text("测量个体的反应速度和注意力，通过击打地鼠来训练快速反应能力。\n" 
                                          "屏幕上会随机出现地鼠和干扰项，您需要尽快击打地鼠并避开干扰项。",
                                          style: TextStyle(color: AppStyle.textSub, fontSize: 13, height: 1.4)),
                                    ],
                                  ),
                                )
                              ],
                            ),
                          ),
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
                                    globalState.saveGameParams("mole", {
                                      "distractorType" : _distractorType,
                                      "stimulusDuration" : _stimulusDuration,
                                      "distractorProb" : _distractorProb
                                    });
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

  Widget _buildUnifiedConfigCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: AppStyle.cardDecoration,
      width: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_isCustomMode)
            Container(
              padding: const EdgeInsets.all(12),
              margin: const EdgeInsets.only(bottom: 16),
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
          
          // 干扰类型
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
                    const Text("干扰类型", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                    Text("${_getDistractorTypeText(_distractorType)}", style: TextStyle(fontSize: 12, color: AppStyle.textSub)),
                  ],
                ),
              ),
              // 滑块
              Expanded(
                flex: 3,
                child: Slider(
                  value: _distractorType.toDouble(),
                  min: 1,
                  max: 3,
                  divisions: 2,
                  activeColor: AppStyle.primaryBlue,
                  onChanged: (value) {
                    setState(() {
                      _distractorType = value.toInt();
                      _updateSelectedPresetLevel();
                    });
                  },
                ),
              ),
              // 当前选中
              Expanded(
                flex: 1,
                child: Text("${_distractorType}", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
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

          // 刺激时长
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
                    const Text("刺激时长", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                    Text("${_getDurationText(_stimulusDuration)}", style: TextStyle(fontSize: 12, color: AppStyle.textSub)),
                  ],
                ),
              ),
              // 滑块
              Expanded(
                flex: 3,
                child: Slider(
                  value: _stimulusDuration.toDouble(),
                  min: 1,
                  max: 8,
                  divisions: 7,
                  activeColor: AppStyle.primaryBlue,
                  onChanged: (value) {
                    setState(() {
                      _stimulusDuration = value.toInt();
                      _updateSelectedPresetLevel();
                    });
                  },
                ),
              ),
              // 当前选中
              Expanded(
                flex: 1,
                child: Text("${_stimulusDuration}", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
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

          // 干扰概率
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
                    const Text("干扰概率", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                    Text("${(_distractorProb * 100).round()}%", style: TextStyle(fontSize: 12, color: AppStyle.textSub)),
                  ],
                ),
              ),
              // 滑块
              Expanded(
                flex: 3,
                child: Slider(
                  value: _getProbabilityLevel(_distractorProb).toDouble(),
                  min: 1,
                  max: 3,
                  divisions: 2,
                  activeColor: AppStyle.primaryBlue,
                  onChanged: (value) {
                    setState(() {
                      _distractorProb = _getProbabilityFromLevel(value.toInt());
                      _updateSelectedPresetLevel();
                    });
                  },
                ),
              ),
              // 当前选中
              Expanded(
                flex: 1,
                child: Text("${_getProbabilityLevel(_distractorProb)}", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// 获取干扰类型的文本描述
  String _getDistractorTypeText(int type) {
    switch (type) {
      case 1:
        return "无干扰，出来东西就打";
      case 2:
        return "明显干扰，地鼠和炸弹";
      case 3:
        return "不明显干扰，地鼠和兔子";
      default:
        return "无干扰";
    }
  }

  /// 获取刺激时长的文本描述
  String _getDurationText(int level) {
    int ms = 2000 - (level - 1) * 250;
    return "${ms}ms";
  }
}

// 打地鼠游戏配置包装器
class MoleConfigWrapper extends StatelessWidget {
  const MoleConfigWrapper();

  @override
  Widget build(BuildContext context) {
    return const MoleConfigPage();
  }
}

// 打地鼠游戏屏幕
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

class _GameScreenState extends State<GameScreen> {
  // 游戏逻辑实现
  @override
  Widget build(BuildContext context) {
    // 这里需要实现游戏逻辑
    return Scaffold(
      body: Center(
        child: Text('打地鼠游戏'),
      ),
    );
  }
}
