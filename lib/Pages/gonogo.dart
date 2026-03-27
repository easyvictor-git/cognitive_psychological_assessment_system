import 'dart:async';
import 'dart:math';
import 'package:cognitive_psychological_assessment_system/Common/Utils/record_manager.dart';
import 'package:epstudio_sdk_flutter/epstudio_sdk_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../Colors/app_style.dart';
import '../Routers/router.dart';
import '../States/global_state.dart';
import '../Widget/commom_tip.dart';
import 'difficulty.dart';
import 'game_difficulty_manager.dart';

// =============================================================================
// 1. 基础入口与配置
// =============================================================================

class GonogoPage extends StatelessWidget {
  const GonogoPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const ConfigurationView();
  }
}

// =============================================================================
// 2. 数据模型 (核心逻辑)
// =============================================================================

/// 视觉刺激的类型模式
enum VisualStimulusMode {
  shapes,   // 简单的几何形状 (圆 vs 方) + 颜色差异大
  letters,  // 相似的字母 (P vs R) + 颜色差异小
  faces,    // 细微的面部表情 (笑脸 vs 中性) + 颜色无差异
}

class GoNoGoDifficultyParams {
  String label; // "Level 1" or "Custom"
  double timePressure; // 0.0 - 1.0
  double inhibitionLoad; // 0.0 - 1.0
  double perceptionLoad; // 0.0 - 1.0 (现在控制视觉处理的深度)
  double unpredictability; // 0.0 - 1.0

  GoNoGoDifficultyParams({
    required this.label,
    required this.timePressure,
    required this.inhibitionLoad,
    required this.perceptionLoad,
    required this.unpredictability,
  });

  static GoNoGoDifficultyParams fromLevel(int level) {
    double val = (level - 1) / 4.0;
    return GoNoGoDifficultyParams(
      label: "Level $level",
      timePressure: val,
      inhibitionLoad: val,
      perceptionLoad: val,
      unpredictability: val,
    );
  }

  int get stimulusDurationMs => 1500 - (timePressure * 1100).round();
  double get goProbability => 0.6 + (inhibitionLoad * 0.3);
  int get isiJitterMs => (unpredictability * 2500).round();

  double get difficultyMultiplier {
    double avg = (timePressure + inhibitionLoad + perceptionLoad + unpredictability) / 4;
    return 1.0 + (avg * 4.0);
  }

  // --- 新增：感知维度逻辑 ---

  /// 根据感知负荷决定视觉模式
  VisualStimulusMode getVisualMode() {
    if (perceptionLoad < 0.4) return VisualStimulusMode.shapes;
    if (perceptionLoad < 0.75) return VisualStimulusMode.letters;
    return VisualStimulusMode.faces;
  }

  /// 获取 Go 信号的颜色 (始终是蓝色)
  Color getGoColor() => const Color(0xFF3B82F6);

  /// 获取 No-Go 信号的颜色
  /// 始终返回橙色 (与蓝色反差大，容易分辨)
  Color getNoGoColor() {
    const Color distinctColor = Color(0xFFFF9500); // 橙色
    return distinctColor;
  }
}

class TrialResult {
  final bool isGoTrial;
  final bool userResponded;
  final int reactionTimeMs;
  final GoNoGoDifficultyParams difficultySnapshot;
  final bool isCorrect;
  final bool isHighSimilarityMode;
  final Color stimulusColor;
  final BoxShape stimulusShape;
  final String stimulusLetter;

  TrialResult({
    required this.isGoTrial,
    required this.userResponded,
    required this.reactionTimeMs,
    required this.difficultySnapshot,
    this.isHighSimilarityMode = false,
    this.stimulusColor = Colors.blue,
    this.stimulusShape = BoxShape.circle,
    this.stimulusLetter = 'P',
  }) : isCorrect = // 统一判断逻辑：Go刺激点击正确，No-Go刺激不点击正确
      (isGoTrial && userResponded) || (!isGoTrial && !userResponded);
}

// =============================================================================
// 3. 配置页面 (Configuration View)
// =============================================================================

class ConfigurationView extends StatefulWidget {
  const ConfigurationView({super.key});

  @override
  State<ConfigurationView> createState() => _ConfigurationViewState();
}

class _ConfigurationViewState extends State<ConfigurationView> {
  double _maxDuration = 60; // 总时间
  double _maxTrials = 50; // 总题目数
  bool _isAdaptive = true; // 保留变量定义，确保代码正常运行

  // 预设等级
  int? _selectedPresetLevel; // 当前选择的预设等级，null表示自定义模式
  bool _isCustomMode = false; // 是否启用了自定义参数模式

  // 刺激呈现时间长度
  int _stimulusDurationLevel = 1; // 起始时间难度等级，分九级
  int _stimulusDurationMs = 2000; // 对应的时间值（毫秒）
  
  // Go占比参数
  int _goProportionLevel = 1; // Go占比等级，分四级
  double _goProportion = 0.5; // 对应的Go占比值（50%）
  
  // 图像相似度
  int _imageSimilarityLevel = 1; // 图像相似度等级，分三级
  String _imageSimilarity = "high_contrast"; // 对应的图像相似度值

  // 预设等级对应的三维参数
  List<List<int>> _presetLevels = [];

  @override
  void initState() {
    super.initState();
    _calculatePresetLevels();
    _initGoNoGoParams();
  }

  /// 计算五级预设等级对应的三维参数
  void _calculatePresetLevels() {
    // 直接设置预设等级的参数，确保 _presetLevels 列表正确初始化
    // 基于 maxLevels: [8, 4, 3], weights: [0.5, 0.3, 0.2], initialLevels: [1, 1, 1]
    _presetLevels = [
      [1, 1, 1], // Level 1: 最简单
      [2, 2, 1], // Level 2
      [3, 3, 2], // Level 3
      [5, 4, 3], // Level 4
      [8, 4, 3], // Level 5: 最难
    ];
    
    // 打印预设等级，检查是否正确初始化
    print('预设等级初始化完成: $_presetLevels');
  }

  /// 检查当前参数是否匹配预设等级
  void _checkPresetLevelMatch() {
    List<int> currentParams = [
      _stimulusDurationLevel,
      _goProportionLevel,
      _imageSimilarityLevel
    ];

    bool matchesPreset = false;
    for (int i = 0; i < _presetLevels.length; i++) {
      if (_presetLevels[i].toString() == currentParams.toString()) {
        _selectedPresetLevel = i + 1;
        _isCustomMode = false;
        matchesPreset = true;
        break;
      }
    }

    if (!matchesPreset) {
      _selectedPresetLevel = null;
      _isCustomMode = true;
    }

    setState(() {});
  }

  /// 初始化 GoNoGo 游戏参数
  Future<void> _initGoNoGoParams() async {
    // 1. 加载全局通用设置（通过全局方法获取）
    final globalDefaultParams = {
      'maxGameTrials': 20,
      'maxGameTimeSec': 120,
      'enableAutoProgression': true,
    };
    final globalParams = await globalState.loadGameParams('common_params', globalDefaultParams);
    
    // 2. 加载游戏特定设置（通过游戏特定方法获取）
    final gameDefaultParams = {
      'stimulusDurationLevel': 1, // 默认最简单模式
      'goProportionLevel': 1,     // 默认最简单模式
      'imageSimilarityLevel': 1,   // 默认最简单模式
    };
    final gameParams = await globalState.loadGameParams('gonogo', gameDefaultParams);

    // 3. 计算派生参数
    // 确保使用默认最简单模式的参数
    int stimulusDurationLevel = gameParams['stimulusDurationLevel'] as int? ?? 1;
    int stimulusDurationMs = 2000 - (stimulusDurationLevel - 1) * 250;
    
    int goProportionLevel = gameParams['goProportionLevel'] as int? ?? 1;
    double goProportion = 0.5 + (goProportionLevel - 1) * 0.15;
    
    int imageSimilarityLevel = gameParams['imageSimilarityLevel'] as int? ?? 1;
    String imageSimilarity = "high_contrast";
    switch (imageSimilarityLevel) {
      case 1:
        imageSimilarity = "high_contrast";
        break;
      case 2:
        imageSimilarity = "moderate_similarity";
        break;
      case 3:
        imageSimilarity = "high_similarity";
        break;
      default:
        imageSimilarity = "high_contrast";
    }

    setState(() {
      // 全局参数，没有就用默认值
      _maxDuration = (globalParams['maxGameTimeSec'] as int? ?? 120).toDouble();
      _maxTrials = (globalParams['maxGameTrials'] as int? ?? 20).toDouble();
      
      // 游戏特定参数，没有就用最简单模式的默认值
      _stimulusDurationLevel = stimulusDurationLevel;
      _stimulusDurationMs = stimulusDurationMs;
      _goProportionLevel = goProportionLevel;
      _goProportion = goProportion;
      _imageSimilarityLevel = imageSimilarityLevel;
      _imageSimilarity = imageSimilarity;

      // 检查当前参数是否匹配预设等级
      _checkPresetLevelMatch();
    });
  }

  void _startGame() {
    // 使用路由导航，传递所有必要的参数
    context.go('/gonogo_tutorial_view', extra: {
      'maxDuration': _maxDuration.toInt(),
      'maxTrials': _maxTrials.toInt(),
      'isAdaptive': true, // 使用全局配置中的难度进阶
      'stimulusDurationMs': _stimulusDurationMs,
      'goProportion': _goProportion,
      'imageSimilarity': _imageSimilarity,
    });
  }

  @override
  Widget build(BuildContext context) {
    bool fromSetting = context.select((GlobalState gs) => gs.fromSetting);
    return Scaffold(
      // appBar: AppBar(
      //   backgroundColor: Colors.transparent,
      //   elevation: 0,
      //   centerTitle: true,
      //   title: Text(fromSetting ? "Go/No-Go 任务配置" : "Go/No-Go 任务", style: TextStyle(color: AppStyle.textMain, fontWeight: FontWeight.bold)),
      // ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 信息卡片
            Container(
              padding: const EdgeInsets.all(24),
              decoration: AppStyle.cardDecoration,
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: Colors.purple[50], borderRadius: BorderRadius.circular(12)),
                    child: const Icon(Icons.traffic, color:  Colors.deepOrange, size: 32),
                  ),
                  const SizedBox(width: 16),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("信号守卫测试", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        SizedBox(height: 4),
                        Text("评估冲动控制与抑制能力，常用于 ADHD、成瘾等研究。\n当看到'Go'刺激时请快速反应，看到'No-Go'刺激时请抑制反应。\n支持自适应难度调节，可根据表现动态调整刺激呈现时间和相似性。",
                            style: TextStyle(color: AppStyle.textSub, fontSize: 13, height: 1.4)),
                      ],
                    ),
                  )
                ],
              ),
            ),
            const SizedBox(height: 20),
            // 统一参数配置卡片
            Container(
              padding: const EdgeInsets.all(20),
              decoration: AppStyle.cardDecoration,
              width: double.infinity,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 自定义参数模式提醒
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
                          Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 18),
                          SizedBox(width: 8),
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
                  // 预设难度等级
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
                          selected: _selectedPresetLevel == null ? {} : {_selectedPresetLevel!},
                          emptySelectionAllowed: true,
                          onSelectionChanged: (Set<int> newSelection) {
                            if (newSelection.isNotEmpty) {
                              setState(() {
                                int level = newSelection.first;
                                _selectedPresetLevel = level;
                                _isCustomMode = false;
                                 
                                // 设置对应预设等级的参数
                                List<int> params = _presetLevels[level - 1];
                                _stimulusDurationLevel = params[0];
                                _stimulusDurationMs = 2000 - (_stimulusDurationLevel - 1) * 250;
                                _goProportionLevel = params[1];
                                _goProportion = 0.5 + (_goProportionLevel - 1) * 0.15;
                                _imageSimilarityLevel = params[2];
                                 
                                // 设置对应的图像相似度值
                                switch (_imageSimilarityLevel) {
                                  case 1:
                                    _imageSimilarity = "high_contrast";
                                    break;
                                  case 2:
                                    _imageSimilarity = "moderate_similarity";
                                    break;
                                  case 3:
                                    _imageSimilarity = "high_similarity";
                                    break;
                                }
                              });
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
                  
                  // 起始时间难度等级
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
                            const Text("起始时间难度等级", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                            Text("最简单：2000ms/间隔：250ms/最难：250ms", style: TextStyle(fontSize: 12, color: AppStyle.textSub)),
                          ],
                        ),
                      ),
                      // 滑块
                      Expanded(
                        flex: 3,
                        child: Slider(
                          value: _stimulusDurationLevel.toDouble(),
                          min: 1,
                          max: 8,
                          divisions: 7,
                          activeColor: AppStyle.primaryBlue,
                          onChanged: (value) {
                            setState(() {
                              _stimulusDurationLevel = value.toInt();
                              _stimulusDurationMs = 2000 - (_stimulusDurationLevel - 1) * 250;
                              // 检查是否匹配预设等级
                              _checkPresetLevelMatch();
                            });
                          },
                        ),
                      ),
                      // 当前选中
                      Expanded(
                        flex: 1,
                        child: Text("${2000 - (_stimulusDurationLevel - 1) * 250}ms", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                      ),
                    ],
                  ),
                  
                  // Go占比等级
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
                            const Text("Go占比等级", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                            Text("最简单：50%/间隔：15%/最难：95%", style: TextStyle(fontSize: 12, color: AppStyle.textSub)),
                          ],
                        ),
                      ),
                      // 滑块
                      Expanded(
                        flex: 3,
                        child: Slider(
                          value: _goProportionLevel.toDouble(),
                          min: 1,
                          max: 4,
                          divisions: 3,
                          activeColor: AppStyle.primaryBlue,
                          onChanged: (value) {
                            setState(() {
                              _goProportionLevel = value.toInt();
                              _goProportion = 0.5 + (_goProportionLevel - 1) * 0.15;
                              // 检查是否匹配预设等级
                              _checkPresetLevelMatch();
                            });
                          },
                        ),
                      ),
                      // 当前选中
                      Expanded(
                        flex: 1,
                        child: Text("${(0.5 + (_goProportionLevel - 1) * 0.15 * 100).toInt()}%", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                      ),
                    ],
                  ),
                  
                  // 图像相似度等级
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
                            const Text("图像相似度等级", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                            Text("最简单：高对比/间隔：有相似性/最难：高相似", style: TextStyle(fontSize: 12, color: AppStyle.textSub)),
                          ],
                        ),
                      ),
                      // 滑块
                      Expanded(
                        flex: 3,
                        child: Slider(
                          value: _imageSimilarityLevel.toDouble(),
                          min: 1,
                          max: 3,
                          divisions: 2,
                          activeColor: AppStyle.primaryBlue,
                          onChanged: (value) {
                            setState(() {
                              _imageSimilarityLevel = value.toInt();
                              switch (_imageSimilarityLevel) {
                                case 1:
                                  _imageSimilarity = "high_contrast";
                                  break;
                                case 2:
                                  _imageSimilarity = "moderate_similarity";
                                  break;
                                case 3:
                                  _imageSimilarity = "high_similarity";
                                  break;
                              }
                              // 检查是否匹配预设等级
                              _checkPresetLevelMatch();
                            });
                          },
                        ),
                      ),
                      // 当前选中
                      Expanded(
                        flex: 1,
                        child: Text(_imageSimilarityLevel == 1 ? '高对比' : _imageSimilarityLevel == 2 ? '有相似性' : '高相似', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                      ),
                    ],
                  ),
                  
                  // 提示信息
                  const SizedBox(height: 16),
                  const Text("提示: 临床标准对应 L3 (1500ms), 高压模式对应 L8 (250ms)", style: TextStyle(fontSize: 12, color: AppStyle.textSub)),
                ],
              ),
            ),

            const SizedBox(height: 20),
            Align(
              alignment: Alignment.centerRight,
              child: SizedBox(
                width: 180,
                height: 50,
                child: ElevatedButton(
                  onPressed: () {
                    if (fromSetting) {
                      globalState.saveGameParams("gonogo", {
                        "stimulusDurationLevel": _stimulusDurationLevel,
                        "goProportionLevel": _goProportionLevel,
                        "imageSimilarityLevel": _imageSimilarityLevel,
                      });
                    } else {
                      _startGame();
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppStyle.primaryBlue,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 2,
                  ),
                  child: Text(fromSetting ? "保存" : "进入测评说明", style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
    );
  }

  Widget _buildSliderRow(String label, double val, double min, double max, Function(double) onChanged, {String? labelDisplay}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(color: Color(0xFF64748B))),
            Text(labelDisplay ?? val.toStringAsFixed(1), style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF3B82F6))),
          ],
        ),
        Slider(
          value: val, min: min, max: max,
          activeColor: const Color(0xFF3B82F6),
          onChanged: onChanged,
        ),
      ],
    );
  }

  Widget _buildDimensionSlider(String title, String subtitle, double value, Function(double) onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
            const Spacer(),
            Text("${(value * 100).toInt()}%", style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
          ],
        ),
        Text(subtitle, style: const TextStyle(fontSize: 11, color: Colors.grey)),
        SizedBox(
          height: 36,
          child: SliderTypeA(value: value, onChanged: onChanged),
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}

class SliderTypeA extends StatelessWidget {
  final double value;
  final Function(double) onChanged;
  const SliderTypeA({super.key, required this.value, required this.onChanged});
  @override
  Widget build(BuildContext context) {
    return Slider(
        value: value,
        min: 0.0,
        max: 1.0,
        onChanged: onChanged,
        activeColor: const Color(0xFF3B82F6),
        inactiveColor: const Color(0xFFE2E8F0)
    );
  }
}

// =============================================================================
// 4. 教程说明页面 (Tutorial View)
// =============================================================================

class GonogoTutorialView extends StatefulWidget {
  const GonogoTutorialView({super.key});

  @override
  State<GonogoTutorialView> createState() => _GonogoTutorialViewState();
}

class _GonogoTutorialViewState extends State<GonogoTutorialView> {
  bool _showInstructions = true;
  int _maxDuration = 60;
  int _maxTrials = 50;
  bool _isAdaptive = true;
  GoNoGoDifficultyParams _startParams = GoNoGoDifficultyParams(
    label: "Custom",
    timePressure: 0.0,
    inhibitionLoad: 0.0,
    perceptionLoad: 0.0,
    unpredictability: 0.0,
  );
  int _stimulusDurationMs = 2000;
  double _goProportion = 0.5;
  String _imageSimilarity = 'high_contrast';

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    // 加载全局设置
    final globalDefaultParams = {
      'exportReport': true,
      'maxGameTimeSec': 100,
      'maxGameTrials': 20,
      'enableAutoProgression': true,
      'showInstructions': true,
    };
    final globalParams = await globalState.loadGameParams('common_params', globalDefaultParams);
    
    // 加载游戏特定设置
    final gameDefaultParams = {
      'stimulusDurationLevel': 1,
      'goProportionLevel': 1,
      'imageSimilarityLevel': 1,
    };
    final gameParams = await globalState.loadGameParams('gonogo', gameDefaultParams);
    
    // 计算派生参数
    int stimulusDurationLevel = gameParams['stimulusDurationLevel'] as int? ?? 1;
    int stimulusDurationMs = 2000 - (stimulusDurationLevel - 1) * 250;
    
    int goProportionLevel = gameParams['goProportionLevel'] as int? ?? 1;
    double goProportion = 0.5 + (goProportionLevel - 1) * 0.15;
    
    int imageSimilarityLevel = gameParams['imageSimilarityLevel'] as int? ?? 1;
    String imageSimilarity = "high_contrast";
    switch (imageSimilarityLevel) {
      case 1:
        imageSimilarity = "high_contrast";
        break;
      case 2:
        imageSimilarity = "moderate_similarity";
        break;
      case 3:
        imageSimilarity = "high_similarity";
        break;
      default:
        imageSimilarity = "high_contrast";
    }
    
    // 创建起始参数
    GoNoGoDifficultyParams startParams = GoNoGoDifficultyParams(
      label: "Level $stimulusDurationLevel",
      timePressure: (stimulusDurationLevel - 1) / 7.0,
      inhibitionLoad: (goProportionLevel - 1) / 3.0,
      perceptionLoad: (imageSimilarityLevel - 1) / 2.0,
      unpredictability: 0.0,
    );
    
    setState(() {
      _showInstructions = globalParams['showInstructions'] as bool? ?? true;
      _maxDuration = globalParams['maxGameTimeSec'] as int? ?? 60;
      _maxTrials = globalParams['maxGameTrials'] as int? ?? 50;
      _isAdaptive = globalParams['enableAutoProgression'] as bool? ?? true;
      _startParams = startParams;
      _stimulusDurationMs = stimulusDurationMs;
      _goProportion = goProportion;
      _imageSimilarity = imageSimilarity;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 120, height: 120,
                decoration: BoxDecoration(color: AppStyle.secondaryBlue, borderRadius: BorderRadius.circular(60)),
                child: const Icon(Icons.traffic, size: 60, color: Colors.deepOrange),
              ),
              const SizedBox(height: 20),
             Text("${_showInstructions ? "任务说明:" : ""} Go/No-Go 抑制控制", style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
              const SizedBox(height: 40),

              _showInstructions ? Column(
                  children: [
                    // Go 刺激说明
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey.withOpacity(0.2)),
                          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8, offset: const Offset(0,2))]
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text("可点击的情况", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.green)),
                          const SizedBox(height: 16),
                          
                          // 展示四种可点击的图形
                          Row(
                            children: [
                              // 蓝色圆形
                              Container(
                                width: 50, height: 50,
                                decoration: BoxDecoration(
                                  color: Colors.blue,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 8),
                              // 蓝色方形
                              Container(
                                width: 50, height: 50,
                                decoration: BoxDecoration(
                                  color: Colors.blue,
                                  shape: BoxShape.rectangle,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              const SizedBox(width: 8),
                              // 蓝色圆形中有字母P
                              Container(
                                width: 50, height: 50,
                                decoration: BoxDecoration(
                                  color: Colors.blue,
                                  shape: BoxShape.circle,
                                ),
                                child: const Center(
                                  child: Text("P", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white)),
                                ),
                              ),
                              const SizedBox(width: 8),
                              // 蓝色方形中有字母P
                              Container(
                                width: 50, height: 50,
                                decoration: BoxDecoration(
                                  color: Colors.blue,
                                  shape: BoxShape.rectangle,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Center(
                                  child: Text("P", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white)),
                                ),
                              ),
                              const SizedBox(width: 16),
                              const Text("可以点击", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.green)),
                            ],
                          ),

                        ],
                      ),
                    ),
                    
                    const SizedBox(height: 20),
                    
                    // No-Go 刺激说明
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey.withOpacity(0.2)),
                          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8, offset: const Offset(0,2))]
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text("不可点击的情况", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.red)),
                          const SizedBox(height: 16),
                          
                          // 展示六种不可点击的图形
                          Row(
                            children: [
                              // 橙色圆形
                              Container(
                                width: 50, height: 50,
                                decoration: BoxDecoration(
                                  color: Colors.orange,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 8),
                              // 橙色方形
                              Container(
                                width: 50, height: 50,
                                decoration: BoxDecoration(
                                  color: Colors.orange,
                                  shape: BoxShape.rectangle,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              const SizedBox(width: 8),
                              // 橙色圆形中有字母R
                              Container(
                                width: 50, height: 50,
                                decoration: BoxDecoration(
                                  color: Colors.orange,
                                  shape: BoxShape.circle,
                                ),
                                child: const Center(
                                  child: Text("R", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white)),
                                ),
                              ),
                              const SizedBox(width: 8),
                              // 橙色方形中有字母R
                              Container(
                                width: 50, height: 50,
                                decoration: BoxDecoration(
                                  color: Colors.orange,
                                  shape: BoxShape.rectangle,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Center(
                                  child: Text("R", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white)),
                                ),
                              ),
                              const SizedBox(width: 8),
                              // 橙色圆形中有字母P
                              Container(
                                width: 50, height: 50,
                                decoration: BoxDecoration(
                                  color: Colors.orange,
                                  shape: BoxShape.circle,
                                ),
                                child: const Center(
                                  child: Text("P", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white)),
                                ),
                              ),
                              const SizedBox(width: 8),
                              // 橙色方形中有字母P
                              Container(
                                width: 50, height: 50,
                                decoration: BoxDecoration(
                                  color: Colors.orange,
                                  shape: BoxShape.rectangle,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Center(
                                  child: Text("P", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white)),
                                ),
                              ),
                              const SizedBox(width: 8),
                              // 蓝色圆形中有字母R
                              Container(
                                width: 50, height: 50,
                                decoration: BoxDecoration(
                                  color: Colors.blue,
                                  shape: BoxShape.circle,
                                ),
                                child: const Center(
                                  child: Text("R", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white)),
                                ),
                              ),
                              const SizedBox(width: 8),
                              // 蓝色方形中有字母R
                              Container(
                                width: 50, height: 50,
                                decoration: BoxDecoration(
                                  color: Colors.blue,
                                  shape: BoxShape.rectangle,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Center(
                                  child: Text("R", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white)),
                                ),
                              ),
                              const SizedBox(width: 16),
                              const Text("不要点击！", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.red)),
                            ],
                          ),
                          
                          // const SizedBox(height: 16),
                          // const Text("看到（橙色圆形）或者（橙色方形）或者（橙色圆形或者方形中有字母R或者有字母P）不可点击", style: TextStyle(fontSize: 14)),

                        ],
                      ),
                    ),

                    const SizedBox(height: 30),
                    Container(
                      padding: const EdgeInsets.all(16),                      decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(12)),
                      child: Text(_isAdaptive
                          ? "⚠ 注意：自适应模式下，如果您表现良好，颜色差异会消失，图形差异会变小（如P变成R，笑脸变成平脸），请集中注意力！"
                          : "⚠ 注意：当前为固定参数模式。",
                        style: const TextStyle(color: Color(0xFF475569), height: 1.5, fontSize: 13),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ) : Container(),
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
                      } else {
                        EasyLoading.showToast("请连接设备");
                        return;
                      }
                    } else {
                      EasyLoading.showToast("请添加设备");
                      return;
                    }
                    Navigator.push(context, MaterialPageRoute(builder: (context) => ClinicalGameEngine(
                      maxDuration: _maxDuration,
                      maxTrials: _maxTrials,
                      isAdaptive: _isAdaptive,
                      startParams: _startParams,
                      initialLevel: null,
                      stimulusDurationMs: _stimulusDurationMs,
                      goProportion: _goProportion,
                      imageSimilarity: _imageSimilarity,
                    )));
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppStyle.primaryBlue,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 2,
                  ),
                  child: const Text("开始测评", style: TextStyle(fontSize: 18)),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildShapeIcon(bool isGo, Color color, VisualStimulusMode mode, String? imageSimilarity) {
    if (mode == VisualStimulusMode.shapes) {
      return Container(
        width: 40, height: 40,
        decoration: BoxDecoration(
          color: color,
          shape: (isGo || imageSimilarity != "high_contrast") ? BoxShape.circle : BoxShape.rectangle,
          borderRadius: (imageSimilarity == "high_contrast" && !isGo) ? BorderRadius.circular(8) : null,
        ),
      );
    } else if (mode == VisualStimulusMode.letters) {
      return Text(
        isGo ? "P" : "R",
        style: TextStyle(fontSize: 40, fontWeight: FontWeight.bold, color: color),
      );
    } else {
      return Icon(
        isGo ? Icons.sentiment_very_satisfied : Icons.sentiment_neutral,
        size: 50,
        color: color,
      );
    }
  }

  Widget _buildTutorialCard(Widget icon, String title, String action, bool isPositive) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.withOpacity(0.2)),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8, offset: const Offset(0,2))]
      ),
      child: Row(
        children: [
          SizedBox(width: 60, child: Center(child: icon)),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 16, color: Colors.black87, fontWeight: FontWeight.w600)),
                Text(action, style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: isPositive ? Colors.green : Colors.red
                )),
              ],
            ),
          )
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

// =============================================================================
// 5. 游戏引擎 (Game Engine)
// =============================================================================

class ClinicalGameEngine extends StatefulWidget {
  final int maxDuration;
  final int maxTrials;
  final bool isAdaptive;
  final GoNoGoDifficultyParams startParams;
  final int? initialLevel;
  final int? stimulusDurationMs;
  final double? goProportion;
  final String? imageSimilarity;

  const ClinicalGameEngine({
    super.key,
    required this.maxDuration,
    required this.maxTrials,
    required this.isAdaptive,
    required this.startParams,
    this.initialLevel,
    this.stimulusDurationMs,
    this.goProportion,
    this.imageSimilarity,
  });

  @override
  State<ClinicalGameEngine> createState() => _ClinicalGameEngineState();
}

class _ClinicalGameEngineState extends State<ClinicalGameEngine> {
  List<TrialResult> _history = [];
  late GoNoGoDifficultyParams _currentParams;
  int _currentLevel = 1;
  bool _usingLevelSystem = false;

  bool _isStimulusVisible = false; // 控制是否显示刺激
  Timer? _loopTimer;
  Timer? _gameDurationTimer;
  DateTime? _trialStimulusTime;

  bool _isGoTrial = false;
  bool _hasResponded = false;
  bool _isGameActive = true;

  // 记录调整方向: 1(升), -1(降), 0(平)
  final List<int> _adaptationDirHistory = [];
  
  // 新增：连续答对题数
  int _consecutiveCorrect = 0;
  
  // 新增：基础题目数
  int _baseTrials = 10;
  
  // 新增：难度进阶开关
  bool _enableDifficultyProgression = true;
  
  // 新增：基础题目是否已完成
  bool _baseTrialsCompleted = false;

  // 新增：动态参数调整相关变量
  late List<int> _currentDifficulty; // [刺激时间长度等级, Go占比等级, 图像相似度等级]
  
  // 新增：刺激内容相关变量
  Color _stimulusColor = Colors.blue;
  BoxShape _stimulusShape = BoxShape.circle;
  String _stimulusLetter = 'P';
  final List<int> _maxDifficulty = [8, 4, 3]; // 最大难度等级
  final List<int> _minDifficulty = [1, 1, 1]; // 最小难度等级

  // 刺激时间长度等级映射 (1-8)
  final Map<int, int> _stimulusDurationMap = {
    1: 2000,
    2: 1750,
    3: 1500,
    4: 1250,
    5: 1000,
    6: 750,
    7: 500,
    8: 250,
  };

  // Go占比等级映射 (1-4)
  final Map<int, double> _goProportionMap = {
    1: 0.5,
    2: 0.65,
    3: 0.8,
    4: 0.95,
  };

  // 图像相似度等级映射 (1-3)
  final Map<int, String> _imageSimilarityMap = {
    1: "high_contrast",
    2: "moderate_similarity",
    3: "high_similarity",
  };

  // 根据传入的参数计算对应的难度等级
  List<int> _calculateDifficultyLevels() {

    // 计算刺激时间长度等级
    int stimulusDurationLevel = 1;
    if (widget.stimulusDurationMs != null) {
      int duration = widget.stimulusDurationMs!;
      for (int i = 8; i >= 1; i--) {
        if (_stimulusDurationMap[i]! == duration) {
          stimulusDurationLevel = i;
          break;
        }
      }
    }

    // 计算Go占比等级
    int goProportionLevel = 1;
    if (widget.goProportion != null) {
      double proportion = widget.goProportion!;
      for (int i = 4; i >= 1; i--) {
        if (_goProportionMap[i]! == proportion) {
          goProportionLevel = i;
          break;
        }
      }
    }

    // 计算图像相似度等级
    int imageSimilarityLevel = 1;
    if (widget.imageSimilarity != null) {
      String similarity = widget.imageSimilarity!;
      for (int i = 3; i >= 1; i--) {
        if (_imageSimilarityMap[i]! == similarity) {
          imageSimilarityLevel = i;
          break;
        }
      }
    }

    return [stimulusDurationLevel, goProportionLevel, imageSimilarityLevel];
  }

  @override
  void initState() {
    super.initState();
    _currentParams = widget.startParams;

    // 根据传入的参数计算当前难度等级
    _currentDifficulty = _calculateDifficultyLevels();

    if (widget.initialLevel != null) {
      _currentLevel = widget.initialLevel!;
      _usingLevelSystem = true;
    } else {
      _usingLevelSystem = false;
    }

    // 从全局参数获取基础题目数和难度进阶开关
    _loadGlobalParams();

    _gameDurationTimer = Timer(Duration(seconds: widget.maxDuration), () {
      _finishGame("达到预设时长");
    });

    _scheduleNextTrial();
  }
  
  // 加载全局参数
  void _loadGlobalParams() async {
    final defaultParams = {
      'baseGameTrials': 10,
      'enableAutoProgression': true,
    };
    final params = await globalState.loadGameParams('common_params', defaultParams);
    setState(() {
      _baseTrials = (params['baseGameTrials'] as num?)?.toInt() ?? 10;
      _enableDifficultyProgression = params['enableAutoProgression'] as bool? ?? true;
      print('加载全局参数: baseTrials=$_baseTrials, enableDifficultyProgression=$_enableDifficultyProgression');
    });
  }

  @override
  void dispose() {
    _loopTimer?.cancel();
    _gameDurationTimer?.cancel();
    super.dispose();
  }

  void _checkAdaptation() {
    if (_history.isEmpty || _history.length % 5 != 0) return;

    List<TrialResult> recentBatch = _history.sublist(_history.length - 5);
    int correctCount = recentBatch.where((t) => t.isCorrect).length;

    if (widget.isAdaptive) {
      if (correctCount >= 4) {
        _adjustDifficulty(true);
      } else if (correctCount <= 2) {
        _adjustDifficulty(false);
      } else {
        _adaptationDirHistory.add(0); // 维持
      }
    } else {
      if (correctCount >= 4) {
        _adjustDifficulty(true);
      }
    }
  }

  void _adjustDifficulty(bool increase) {
    if (!_isGameActive) return;

    if (_usingLevelSystem) {
      int prevLevel = _currentLevel;
      if (increase) {
        if (_currentLevel < 5) {
          _currentLevel++;
          _adaptationDirHistory.add(1);
        } else {
          if (widget.isAdaptive) {
            _finishGame("已达最高难度且表现优秀 (Ceiling)");
            return;
          }
        }
      } else {
        if (_currentLevel > 1) {
          _currentLevel--;
          _adaptationDirHistory.add(-1);
        } else {
          if (widget.isAdaptive) {
            _finishGame("难度已降至最低无法继续 (Floor)");
            return;
          }
        }
      }

      // 震荡检测
      if (widget.isAdaptive && _adaptationDirHistory.length >= 4) {
        var last4 = _adaptationDirHistory.sublist(_adaptationDirHistory.length - 4);
        var changes = last4.where((e) => e != 0).toList();
        if (changes.length >= 4) {
          bool isOscillating = true;
          for(int i=0; i<changes.length-1; i++) {
            if (changes[i] == changes[i+1]) isOscillating = false;
          }
          if (isOscillating) {
            _finishGame("能力水平趋于稳定 (Convergence)");
            return;
          }
        }
      }

      if (prevLevel != _currentLevel) {
        setState(() {
          _currentParams = GoNoGoDifficultyParams.fromLevel(_currentLevel);
        });

        // ScaffoldMessenger.of(context).hideCurrentSnackBar();
        // ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        //   content: Text("难度调整: Level $prevLevel -> $_currentLevel"),
        //   duration: const Duration(milliseconds: 800),
        //   behavior: SnackBarBehavior.floating,
        //   backgroundColor: Colors.black54,
        // ));
      }
    } else {
      // 自定义模式下简单调整
      double factor = increase ? 0.05 : -0.05;
      setState(() {
        _currentParams = GoNoGoDifficultyParams(
          label: "Custom (Adj)",
          timePressure: (_currentParams.timePressure + factor).clamp(0.0, 1.0),
          inhibitionLoad: (_currentParams.inhibitionLoad + factor).clamp(0.0, 1.0),
          perceptionLoad: (_currentParams.perceptionLoad + factor).clamp(0.0, 1.0),
          unpredictability: (_currentParams.unpredictability + factor).clamp(0.0, 1.0),
        );
      });
    }
  }

  void _scheduleNextTrial() async {
    if (!_isGameActive) return;
    if (_history.length >= widget.maxTrials) {
      _finishGame("达到预设题数");
      return;
    }

    int baseDelay = 1000;
    int jitter = Random().nextInt(_currentParams.isiJitterMs + 1);
    await Future.delayed(Duration(milliseconds: baseDelay + jitter));

    if (!mounted || !_isGameActive) return;

    // 生成刺激内容
    _stimulusColor = Random().nextBool() ? Colors.blue : Colors.orange;
    _stimulusShape = Random().nextBool() ? BoxShape.circle : BoxShape.rectangle;
    _stimulusLetter = Random().nextBool() ? 'P' : 'R';
    
    // 新增：使用动态调整后的Go占比
    int goProportionLevel = _currentDifficulty[1];
    double goProbability = _goProportionMap[goProportionLevel] ?? 0.5;
    
    // 检查是否处于高相似模式
    int imageSimilarityLevel = _currentDifficulty[2];
    String imageSimilarity = _imageSimilarityMap[imageSimilarityLevel] ?? "high_contrast";
    bool isHighSimilarityMode = imageSimilarity == "high_similarity";
    
    // 根据模式生成 _isGoTrial
    if (isHighSimilarityMode) {
      // 高相似模式：只有蓝色 P 才是 Go 刺激
      _isGoTrial = _stimulusColor == Colors.blue && _stimulusLetter == 'P';
    } else {
      // 其他模式：根据 Go 占比随机生成
      _isGoTrial = Random().nextDouble() < goProbability;
    }
    
    _hasResponded = false;
    _isStimulusVisible = true;
    _trialStimulusTime = DateTime.now();

    setState(() {});

    // 新增：使用动态调整后的刺激时间长度
    int stimulusDurationLevel = _currentDifficulty[0];
    int stimulusDurationMs = _stimulusDurationMap[stimulusDurationLevel] ?? 2000;
    _loopTimer = Timer(Duration(milliseconds: stimulusDurationMs), () {
      if (!_hasResponded) {
        _recordResult(responded: false);
      }
    });
  }

  void _handleTap() {
    if (!_isStimulusVisible || _hasResponded) return;
    _hasResponded = true;
    _loopTimer?.cancel();
    _recordResult(responded: true);
  }

  void _recordResult({required bool responded}) {
    int rt = 0;
    if (responded && _trialStimulusTime != null) {
      rt = DateTime.now().difference(_trialStimulusTime!).inMilliseconds;
    }

    setState(() {
      _isStimulusVisible = false;
    });

    // 检查是否处于高相似模式
    int imageSimilarityLevel = _currentDifficulty[2];
    String imageSimilarity = _imageSimilarityMap[imageSimilarityLevel] ?? "high_contrast";
    bool isHighSimilarityMode = imageSimilarity == "high_similarity";
    
    TrialResult result = TrialResult(
      isGoTrial: _isGoTrial,
      userResponded: responded,
      reactionTimeMs: rt,
      difficultySnapshot: _currentParams,
      isHighSimilarityMode: isHighSimilarityMode,
      stimulusColor: _stimulusColor,
      stimulusShape: _stimulusShape,
      stimulusLetter: _stimulusLetter,
    );

    _history.add(result);
    
    // 检查基础题目是否已完成
    if (!_baseTrialsCompleted && _history.length >= _baseTrials) {
      _baseTrialsCompleted = true;
      print('基础题目已完成，开始计算连续答对题数');
    }
    
    // 输出打印信息
    // String shapeName = _stimulusShape == BoxShape.circle ? '圆形' : '方形';
    // String colorName = _stimulusColor == Colors.blue ? '蓝色' : '橙色';
    // if (result.isCorrect) {
    //   if (_isGoTrial) {
    //     print('点击正确：点击了 $colorName$shapeName$_stimulusLetter');
    //   } else {
    //     print('点击正确：未点击 $colorName$shapeName$_stimulusLetter');
    //   }
    // } else {
    //   if (_isGoTrial) {
    //     print('点击错误：未点击 $colorName$shapeName$_stimulusLetter');
    //   } else {
    //     print('点击错误：点击了 $colorName$shapeName$_stimulusLetter');
    //   }
    // }
    
    // 只有在基础题目完成之后，才开始计算连续答对的题目数
    if (_baseTrialsCompleted) {
      // 根据答题结果更新连续答对题数
      if (result.isCorrect) {
        _consecutiveCorrect++;
      } else {
        _consecutiveCorrect = 0;
      }
      
      // 检查是否需要调整难度
      if (_enableDifficultyProgression && _consecutiveCorrect >= 2) {
        // 连续答对2题，难度升一级
        _currentDifficulty = adjustDifficulty(_maxDifficulty, _currentDifficulty, 'up');
        _consecutiveCorrect = 0; // 重置连续答对题数
        print('连续答对2题，难度升一级');
      }
    }
    
    // 新增：更新游戏参数
    _updateGameParams();
    
    _scheduleNextTrial();
  }

  // 新增：根据当前难度等级更新游戏参数
  void _updateGameParams() {
    setState(() {
      // 更新刺激时间长度
      int stimulusDurationLevel = _currentDifficulty[0];
      int stimulusDurationMs = _stimulusDurationMap[stimulusDurationLevel] ?? 2000;
      
      // 更新Go占比
      int goProportionLevel = _currentDifficulty[1];
      double goProportion = _goProportionMap[goProportionLevel] ?? 0.5;
      
      // 更新图像相似度
      int imageSimilarityLevel = _currentDifficulty[2];
      String imageSimilarity = _imageSimilarityMap[imageSimilarityLevel] ?? "high_contrast";
      
      // 打印当前难度等级和对应的参数
      print("当前难度等级: $_currentDifficulty");
      print("刺激时间长度: $stimulusDurationMs ms");
      print("Go占比: $goProportion");
      print("图像相似度: $imageSimilarity");
    });
  }

  Future<void> _finishGame(String reason) async {
    if (!_isGameActive) return;
    _isGameActive = false;
    _loopTimer?.cancel();
    _gameDurationTimer?.cancel();

    bool exportReport = await globalState.initParams();
    
    // ===== 关键修复：无条件停止录制 =====
    // 只要有录制在进行，就必须停止，不管设备是否还连接
    print('🛑 [GoNoGo] _finishGame 被调用，准备停止录制');
    await RecordManager.instance.safeStopRecord();
    
    if (exportReport) {
      Navigator.pushReplacement(
          context,
          MaterialPageRoute(
              builder: (context) => ReportView(
                results: _history,
                endReason: reason,
                isAdaptive: widget.isAdaptive,
              )));
    } else {
      showCommonDialog(
          context: context,
          onHomePressed: () async {
            context.go('/');
          });
    }
  }

  // --- 新增：核心视觉呈现逻辑 ---
  Widget _buildStimulusContent() {
    if (!_isStimulusVisible) return Container();

    // 新增：使用动态调整后的图像相似度
    int imageSimilarityLevel = _currentDifficulty[2];
    String imageSimilarity = _imageSimilarityMap[imageSimilarityLevel] ?? "high_contrast";

    double size = 200.0;

    // 始终使用形状模式，根据图像相似度调整形状和颜色
    if (imageSimilarity == "high_contrast") {
      // 高对比：颜色形状和形状完全不一样的对比
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: _isGoTrial ? BoxShape.circle : BoxShape.rectangle,
          borderRadius: _isGoTrial ? null : BorderRadius.circular(20),
          color: _isGoTrial ? Colors.blue : Colors.orange,
        ),
      );
    } else if (imageSimilarity == "moderate_similarity") {
      // 有相似性，形状相同颜色不同
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: _stimulusShape,
          borderRadius: _stimulusShape == BoxShape.rectangle ? BorderRadius.circular(20) : null,
          color: _isGoTrial ? Colors.blue : Colors.orange,
        ),
      );
    } else if (imageSimilarity == "high_similarity") {
      // 高相似：蓝色圆形P、蓝色方形P可以通过，其他都不过
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: _stimulusShape,
          borderRadius: _stimulusShape == BoxShape.rectangle ? BorderRadius.circular(20) : null,
          color: _stimulusColor,
        ),
        child: Center(
          child: Text(
            _stimulusLetter,
            style: TextStyle(
              color: Colors.white,
              fontSize: 80,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      );
    } else {
      return Container(
        width: size,
        height: size,
        // 默认模式：全部圆形
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: _isGoTrial ? Colors.blue : Colors.orange,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // 新增：使用动态调整后的图像相似度
    int imageSimilarityLevel = _currentDifficulty[2];
    String imageSimilarity = _imageSimilarityMap[imageSimilarityLevel] ?? "high_contrast";
    
    // 根据图像相似度模式显示不同的提示文本
    String hintText;
    if (imageSimilarity == "high_contrast") {
      hintText = "蓝色圆形可点击！橙色方形不可点击！";
    } else if (imageSimilarity == "moderate_similarity") {
      hintText = "蓝色图形可点击！橙色图形不可点击！";
    } else if (imageSimilarity == "high_similarity") {
      hintText = "蓝色圆形P、蓝色方形P可点击！其他不可点击！";
    } else {
      hintText = "蓝色圆形可点击！橙色方形不可点击！";
    }
    print("_maxTrials : ${widget.maxTrials}");
    return WillPopScope(
        child: Scaffold(
          backgroundColor: Colors.white,
          appBar: AppBar(
            leading: IconButton(
              icon: const Icon(Icons.close),
              onPressed: () => _finishGame("用户主动退出"),
              tooltip: "结束测评",
            ),
            title: Text("测评进行中 ${_history.length}/${widget.maxTrials}"),
            // actions: [
            //   Center(
            //     child: Padding(
            //       padding: const EdgeInsets.only(right: 16.0),
            //       child: Text(
            //         _usingLevelSystem ? "Lv.$_currentLevel" : "Custom",
            //         style: const TextStyle(
            //             fontWeight: FontWeight.bold, color: Colors.blue),
            //       ),
            //     ),
            //   )
            // ],
          ),
          body: Stack(
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _handleTap,
                child: Center(
                  child: _buildStimulusContent(),
                ),
              ),
              Positioned(
                bottom: 50,
                left: 0,
                right: 0,
                child: Center(
                  child: Text(hintText,
                      style: const TextStyle(color: Colors.grey, fontSize: 16)),
                ),
              )
            ],
          ),
        ),
        onWillPop: () async {
          return false;
        });
  }

  Future<Map> initCommonParamsDeviceId() async {
    final defaultParams = {
      'deviceId': "",
    };
    final params = await globalState.loadGameParams('common_params_deviceId', defaultParams);
    return params;
  }
}

// =============================================================================
// 6. 报告页面 (Report View)
// =============================================================================

class ReportView extends StatelessWidget {
  final List<TrialResult> results;
  final String endReason;
  final bool isAdaptive;

  const ReportView({
    super.key,
    required this.results,
    required this.endReason,
    required this.isAdaptive,
  });

  Map<String, dynamic> _calculateStats() {
    if (results.isEmpty) return {"score": 0, "accuracy": 0};

    int correct = 0;
    double totalWeightedScore = 0.0;
    int goRtSum = 0;
    int goHits = 0;

    int hit = 0, miss = 0, cr = 0, fa = 0;

    for (var r in results) {
      if (r.isCorrect) correct++;

      if (r.isCorrect) {
        totalWeightedScore += 100 * r.difficultySnapshot.difficultyMultiplier;
      }

      if (r.isGoTrial) {
        if (r.userResponded) {
          hit++;
          goHits++;
          goRtSum += r.reactionTimeMs;
        } else {
          miss++;
        }
      } else {
        if (!r.userResponded) {
          cr++;
        } else {
          fa++;
        }
      }
    }

    double accuracy = (correct / results.length) * 100;
    int avgRt = goHits == 0 ? 0 : (goRtSum / goHits).round();

    return {
      "score": totalWeightedScore.toInt(),
      "accuracy": accuracy.toStringAsFixed(1),
      "avgRt": avgRt,
      "hit": hit,
      "miss": miss,
      "cr": cr,
      "fa": fa,
      "total": results.length,
    };
  }

  @override
  Widget build(BuildContext context) {
    final stats = _calculateStats();

    return Scaffold(
      appBar: AppBar(title: const Text("测评报告")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(30),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF3B82F6), Color(0xFF2563EB)]),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [BoxShadow(color: Colors.blue.withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 10))],
              ),
              child: Column(
                children: [
                  const Text("加权综合得分", style: TextStyle(color: Colors.white70, fontSize: 16)),
                  const SizedBox(height: 8),
                  Text("${stats['score']}", style: const TextStyle(color: Colors.white, fontSize: 48, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(20)),
                    child: Text(endReason, style: const TextStyle(color: Colors.white, fontSize: 12)),
                  )
                ],
              ),
            ),
            const SizedBox(height: 24),

            Row(
              children: [
                _buildStatCard("正确率", "${stats['accuracy']}%", Icons.check_circle_outline, Colors.green),
                const SizedBox(width: 16),
                _buildStatCard("平均反应时", "${stats['avgRt']} ms", Icons.timer_outlined, Colors.orange),
              ],
            ),
            const SizedBox(height: 24),

            _buildDetailSection(stats),
            const SizedBox(height: 24),

            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(color: Colors.grey[100], borderRadius: BorderRadius.circular(16)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text("指标解读", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  SizedBox(height: 10),
                  Text("• 加权得分：综合了正确率与当前题目难度的分数。做对高难度题目得分更高。", style: TextStyle(fontSize: 13, height: 1.4)),
                  Text("• 漏报错误 (Miss)：可能是注意力不集中。", style: TextStyle(fontSize: 13, height: 1.4)),
                  Text("• 虚报错误 (False Alarm)：可能是抑制控制能力不足，反应冲动。", style: TextStyle(fontSize: 13, height: 1.4)),
                ],
              ),
            ),

            const SizedBox(height: 30),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: OutlinedButton(
                style: ButtonStyle(
                  backgroundColor: MaterialStateProperty.all(AppStyle.primaryBlue),
                  foregroundColor: MaterialStateProperty.all(Colors.white),
                  shape: MaterialStateProperty.all(
                    RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                  ),
                ),
                onPressed: () async {
                  context.go('/');
                },
                child: const Text("返回主页"),
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, 4))],
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 30),
            const SizedBox(height: 10),
            Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            Text(title, style: const TextStyle(color: Colors.grey, fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailSection(Map<String, dynamic> stats) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("表现矩阵 (Performance Matrix)", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 16),
          _buildMatrixRow("Go 信号 (应点)", "命中: ${stats['hit']}", "漏点: ${stats['miss']}", Colors.green, Colors.orange),
          const Divider(height: 24),
          _buildMatrixRow("No-Go 信号 (不应点)", "正确拒斥: ${stats['cr']}", "虚报错误: ${stats['fa']}", Colors.blue, Colors.red),
        ],
      ),
    );
  }

  Widget _buildMatrixRow(String title, String l1, String l2, Color c1, Color c2) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black54)),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(l1, style: TextStyle(fontWeight: FontWeight.bold, color: c1)),
            Text(l2, style: TextStyle(fontWeight: FontWeight.bold, color: c2)),
          ],
        )
      ],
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

