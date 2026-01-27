import 'dart:async';
import 'dart:math';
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

  TrialResult({
    required this.isGoTrial,
    required this.userResponded,
    required this.reactionTimeMs,
    required this.difficultySnapshot,
  }) : isCorrect = (isGoTrial && userResponded) || (!isGoTrial && !userResponded);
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
  bool _isAdaptive = true; // 自适应难度

  // 刺激呈现时间长度
  int _stimulusDurationLevel = 1; // 起始时间难度等级，分九级
  int _stimulusDurationMs = 2000; // 对应的时间值（毫秒）
  
  // Go占比参数
  int _goProportionLevel = 1; // Go占比等级，分四级
  double _goProportion = 0.5; // 对应的Go占比值（50%）
  
  // 图像相似度
  int _imageSimilarityLevel = 1; // 图像相似度等级，分三级
  String _imageSimilarity = "high_contrast"; // 对应的图像相似度值

  @override
  void initState() {
    super.initState();
    _initGoNoGoParams();
  }

  /// 初始化 GoNoGo 游戏参数
  Future<void> _initGoNoGoParams() async {
    // 1. 加载全局通用设置
    final globalDefaultParams = {
      'maxGameTrials': 20,
      'maxGameTimeSec': 120,
      'enableAutoProgression': true,
    };
    final globalParams = await globalState.loadGameParams('common_params', globalDefaultParams);
    
    // 2. 加载游戏特定设置
    final defaultParams = {
      'maxDuration': globalParams['maxGameTimeSec'] as int? ?? 120,
      'maxTrials': globalParams['maxGameTrials'] as int? ?? 20,
      'isAdaptive': globalParams['enableAutoProgression'] as bool? ?? true,
      'stimulusDurationLevel': 1,
      'stimulusDurationMs': 2000,
      'goProportionLevel': 1,
      'goProportion': 0.5,
      'imageSimilarityLevel': 1,
      'imageSimilarity': 'high_contrast',
    };

    final gameParams = await globalState.loadGameParams('gonogo', defaultParams);

    setState(() {
      _maxDuration = (globalParams['maxGameTimeSec'] as int? ?? 120).toDouble();
      _maxTrials = (globalParams['maxGameTrials'] as int? ?? 20).toDouble();
      _isAdaptive = (globalParams['enableAutoProgression'] as bool? ?? false);
      _stimulusDurationLevel = gameParams['stimulusDurationLevel'] as int? ?? 1;
      _stimulusDurationMs = gameParams['stimulusDurationMs'] as int? ?? 2000;
      _goProportionLevel = gameParams['goProportionLevel'] as int? ?? 1;
      _goProportion = (gameParams['goProportion'] as num?)?.toDouble() ?? 0.5;
      _imageSimilarityLevel = gameParams['imageSimilarityLevel'] as int? ?? 1;
      _imageSimilarity = gameParams['imageSimilarity'] as String? ?? 'high_contrast';

    });
  }

  void _startGame() {
    // 使用路由导航，传递所有必要的参数
    context.go('/gonogo_tutorial_view', extra: {
      'maxDuration': _maxDuration.toInt(),
      'maxTrials': _maxTrials.toInt(),
      'isAdaptive': _isAdaptive,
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
                        Text("Go/No-Go 测试", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        SizedBox(height: 4),
                        Text("考察反应抑制与注意力控制能力。\n" +
                            "当看到'Go'刺激时请快速反应，看到'No-Go'刺激时请抑制反应。\n" +
                            "支持自适应难度调节，可根据表现动态调整刺激呈现时间和相似性。",
                            style: TextStyle(color: AppStyle.textSub, fontSize: 13, height: 1.4)),
                      ],
                    ),
                  )
                ],
              ),
            ),
            const SizedBox(height: 32),
            // _buildSectionHeader("1. 基础限制 (Constraints)"),
            //
            // _buildSliderRow(
            //     "最长时长 (秒)",
            //     _maxDuration, 30, 300,
            //         (v) => setState(() => _maxDuration = v),
            //     labelDisplay: "${_maxDuration.toInt()}s"
            // ),
            //
            // _buildSliderRow(
            //     "最多题目 (道)",
            //     _maxTrials, 1, 200,
            //         (v) => setState(() => _maxTrials = v),
            //     labelDisplay: "${_maxTrials.toInt()}"
            // ),

            // const SizedBox(height: 24),
            _buildSectionHeader("1. 模式选择 (Mode)"),

            SwitchListTile(
              title: const Text("自适应难度 (Adaptive Mode)", style: TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(_isAdaptive
                  ? "根据表现自动升降级，触发终止条件会提前结束。"
                  : "普通模式：难度只升不降（表现好进阶，表现差维持）。"),
              value: _isAdaptive,
              onChanged: (v) => setState(() => _isAdaptive = v),
            ),

            const SizedBox(height: 24),
            _buildSectionHeader("2. 刺激呈现时间长度"),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.withOpacity(0.2)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("起始时间难度等级", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: List.generate(8, (index) {
                        int level = index + 1;
                        bool isSelected = _stimulusDurationLevel == level;
                        // 计算对应时间值：2000ms - (level-1)*250ms
                        int durationMs = 2000 - (level-1)*250;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8.0),
                          child: FilterChip(
                            label: Text("Level $level ($durationMs ms)"),
                            selected: isSelected,
                            onSelected: (bool v) {
                              if (v) {
                                setState(() {
                                  _stimulusDurationLevel = level;
                                  _stimulusDurationMs = durationMs;
                                  // 同步更新时间压力参数
                                  // _dimTime = (level-1) / 7.0;
                                });
                              }
                            },
                            checkmarkColor: Colors.white,
                            selectedColor: const Color(0xFF3B82F6),
                            labelStyle: TextStyle(color: isSelected ? Colors.white : Colors.black),
                          ),
                        );
                      }),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text("提示: 临床标准对应 Level 3 (1500ms), 高压模式对应 Level 8 (250ms)", style: TextStyle(fontSize: 12, color: Colors.grey)),
                ],
              ),
            ),

            const SizedBox(height: 24),
            _buildSectionHeader("3. Go占比参数"),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.withOpacity(0.2)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Go占比等级", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: List.generate(4, (index) {
                        int level = index + 1;
                        bool isSelected = _goProportionLevel == level;
                        // 计算对应Go占比值：50% + (level-1)*15%
                        double proportion = 0.5 + (level-1)*0.15;
                        int proportionPercent = (proportion * 100).toInt();
                        return Padding(
                          padding: const EdgeInsets.only(right: 8.0),
                          child: FilterChip(
                            label: Text("Level $level ($proportionPercent%)"),
                            selected: isSelected,
                            onSelected: (bool v) {
                              if (v) {
                                setState(() {
                                  _goProportionLevel = level;
                                  _goProportion = proportion;
                                  // 同步更新抑制负荷参数
                                  // _dimInhibit = (level-1) / 3.0;
                                });
                              }
                            },
                            checkmarkColor: Colors.white,
                            selectedColor: const Color(0xFF3B82F6),
                            labelStyle: TextStyle(color: isSelected ? Colors.white : Colors.black),
                          ),
                        );
                      }),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text("提示: 从左到右为简单到最难", style: TextStyle(fontSize: 12, color: Colors.grey)),
                ],
              ),
            ),

            const SizedBox(height: 24),
            _buildSectionHeader("4. 图像相似度"),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.withOpacity(0.2)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("图像相似度等级", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        // 高对比（颜色形状完全不同）
                        Padding(
                          padding: const EdgeInsets.only(right: 8.0),
                          child: FilterChip(
                            label: Text("Level 1 (高对比)"),
                            selected: _imageSimilarityLevel == 1,
                            onSelected: (bool v) {
                              if (v) {
                                setState(() {
                                  _imageSimilarityLevel = 1;
                                  _imageSimilarity = "high_contrast";
                                  // 同步更新感知辨别参数
                                  // _dimPercept = 0.0;
                                });
                              }
                            },
                            checkmarkColor: Colors.white,
                            selectedColor: const Color(0xFF3B82F6),
                            labelStyle: TextStyle(color: _imageSimilarityLevel == 1 ? Colors.white : Colors.black),
                          ),
                        ),
                        // 有相似性（形状相同颜色不同）
                        Padding(
                          padding: const EdgeInsets.only(right: 8.0),
                          child: FilterChip(
                            label: Text("Level 2 (有相似性)"),
                            selected: _imageSimilarityLevel == 2,
                            onSelected: (bool v) {
                              if (v) {
                                setState(() {
                                  _imageSimilarityLevel = 2;
                                  _imageSimilarity = "moderate_similarity";
                                  // 同步更新感知辨别参数
                                  // _dimPercept = 0.5;
                                });
                              }
                            },
                            checkmarkColor: Colors.white,
                            selectedColor: const Color(0xFF3B82F6),
                            labelStyle: TextStyle(color: _imageSimilarityLevel == 2 ? Colors.white : Colors.black),
                          ),
                        ),
                        // 高相似（字母P/R）
                        Padding(
                          padding: const EdgeInsets.only(right: 8.0),
                          child: FilterChip(
                            label: Text("Level 3 (高相似)"),
                            selected: _imageSimilarityLevel == 3,
                            onSelected: (bool v) {
                              if (v) {
                                setState(() {
                                  _imageSimilarityLevel = 3;
                                  _imageSimilarity = "high_similarity";
                                  // 同步更新感知辨别参数
                                  // _dimPercept = 0.8;
                                });
                              }
                            },
                            checkmarkColor: Colors.white,
                            selectedColor: const Color(0xFF3B82F6),
                            labelStyle: TextStyle(color: _imageSimilarityLevel == 3 ? Colors.white : Colors.black),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text("提示: 从左到右为简单到最难", style: TextStyle(fontSize: 12, color: Colors.grey)),
                ],
              ),
            ),

            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: () {
                  if (fromSetting) {
                    globalState.saveGameParams("gonogo", {
                      "maxDuration": _maxDuration.toInt(),
                      "maxTrials": _maxTrials.toInt(),
                      "isAdaptive": _isAdaptive,
                      "stimulusDurationLevel": _stimulusDurationLevel,
                      "stimulusDurationMs": _stimulusDurationMs,
                      "goProportionLevel": _goProportionLevel,
                      "goProportion": _goProportion,
                      "imageSimilarityLevel": _imageSimilarityLevel,
                      "imageSimilarity": _imageSimilarity,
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
  final int maxDuration;
  final int maxTrials;
  final bool isAdaptive;
  final GoNoGoDifficultyParams startParams;
  final int? startLevelInt;
  final int? stimulusDurationMs;
  final double? goProportion;
  final String? imageSimilarity;

  const GonogoTutorialView({
    super.key,
    required this.maxDuration,
    required this.maxTrials,
    required this.isAdaptive,
    required this.startParams,
    this.startLevelInt,
    this.stimulusDurationMs,
    this.goProportion,
    this.imageSimilarity,
  });

  @override
  State<GonogoTutorialView> createState() => _GonogoTutorialViewState();
}

class _GonogoTutorialViewState extends State<GonogoTutorialView> {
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
    // 始终使用形状模式，根据imageSimilarity参数设置描述和图标

    String goDesc;
    String noGoDesc;
    Widget goIcon;
    Widget noGoIcon;

    if (widget.imageSimilarity == "high_contrast") {
      goDesc = "看到 蓝色 圆形";
      noGoDesc = "看到 橙色 正方形";
      goIcon = _buildShapeIcon(true, Colors.blue, VisualStimulusMode.shapes, widget.imageSimilarity);
      noGoIcon = _buildShapeIcon(false, Colors.orange, VisualStimulusMode.shapes, widget.imageSimilarity);
    } else if (widget.imageSimilarity == "moderate_similarity") {
      goDesc = "看到 蓝色 圆形";
      noGoDesc = "看到 橙色 圆形";
      goIcon = _buildShapeIcon(true, Colors.blue, VisualStimulusMode.shapes, widget.imageSimilarity);
      noGoIcon = _buildShapeIcon(false, Colors.orange, VisualStimulusMode.shapes, widget.imageSimilarity);
    } else if (widget.imageSimilarity == "high_similarity") {
      goDesc = "看到 P";
      noGoDesc = "看到 R";
      goIcon = _buildShapeIcon(true, Colors.blue, VisualStimulusMode.letters, widget.imageSimilarity);
      noGoIcon = _buildShapeIcon(false, Colors.orange, VisualStimulusMode.letters, widget.imageSimilarity);
    } else {
      goDesc = "看到 蓝色 圆形";
      noGoDesc = "看到 橙色 正方形";
      goIcon = _buildShapeIcon(true, Colors.blue, VisualStimulusMode.shapes, widget.imageSimilarity);
      noGoIcon = _buildShapeIcon(false, Colors.orange, VisualStimulusMode.shapes, widget.imageSimilarity);
    }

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

              if (_showInstructions)
                Column(
                  children: [
                    // 动态生成教程卡片
                    _buildTutorialCard(goIcon, goDesc, "立即点击！", true),
                    const SizedBox(height: 20),
                    _buildTutorialCard(noGoIcon, noGoDesc, "不要点击！", false),

                    const SizedBox(height: 30),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(12)),
                      child: Text(widget.isAdaptive
                          ? "⚠ 注意：自适应模式下，如果您表现良好，颜色差异会消失，图形差异会变小（如P变成R，笑脸变成平脸），请集中注意力！"
                          : "⚠ 注意：当前为固定参数模式。",
                        style: const TextStyle(color: Color(0xFF475569), height: 1.5, fontSize: 13),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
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
                    Navigator.push(context, MaterialPageRoute(builder: (context) => ClinicalGameEngine(
                      maxDuration: widget.maxDuration,
                      maxTrials: widget.maxTrials,
                      isAdaptive: widget.isAdaptive,
                      startParams: widget.startParams,
                      initialLevel: widget.startLevelInt,
                      stimulusDurationMs: widget.stimulusDurationMs,
                      goProportion: widget.goProportion,
                      imageSimilarity: widget.imageSimilarity,
                    )));
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppStyle.primaryBlue,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 2,
                  ),
                  child: const Text("开始正式测评", style: TextStyle(fontSize: 18)),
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

  // 新增：动态参数调整相关变量
  late List<int> _currentDifficulty; // [刺激时间长度等级, Go占比等级, 图像相似度等级]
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

    _gameDurationTimer = Timer(Duration(seconds: widget.maxDuration), () {
      _finishGame("达到预设时长");
    });

    _scheduleNextTrial();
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

    // 新增：使用动态调整后的Go占比
    int goProportionLevel = _currentDifficulty[1];
    double goProbability = _goProportionMap[goProportionLevel] ?? 0.5;
    _isGoTrial = Random().nextDouble() < goProbability;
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

    TrialResult result = TrialResult(
      isGoTrial: _isGoTrial,
      userResponded: responded,
      reactionTimeMs: rt,
      difficultySnapshot: _currentParams,
    );

    _history.add(result);
    
    // 新增：根据答题结果调整难度等级
    if (result.isCorrect) {
      // 答对，难度上升
      _currentDifficulty = adjustDifficulty(_maxDifficulty, _currentDifficulty, 'up');
    } else {
      // 答错，难度下降
      _currentDifficulty = adjustDifficulty(_maxDifficulty, _currentDifficulty, 'down');
    }
    
    // 新增：更新游戏参数
    _updateGameParams();
    
    _checkAdaptation();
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
    Map params = await initCommonParamsDeviceId();
    if (params['deviceId'] != '') {
      if (globalState.devicesList.any((element) => (element.address == params['deviceId']))) {
        EasyLoading.show(status: "数据停止记录");
        await EPStudioSdkFlutter.instance.stopRecord();
        if (EasyLoading.isShow) {
          EasyLoading.dismiss();
        }
      }
    }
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

    Color stimulusColor = _isGoTrial ? _currentParams.getGoColor() : _currentParams.getNoGoColor();
    
    // 新增：使用动态调整后的图像相似度
    int imageSimilarityLevel = _currentDifficulty[2];
    String imageSimilarity = _imageSimilarityMap[imageSimilarityLevel] ?? "high_contrast";

    double size = 200.0;

    // 始终使用形状模式，根据图像相似度调整形状和颜色
    if (imageSimilarity == "high_contrast") {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: _isGoTrial ? BoxShape.circle : BoxShape.rectangle,
          borderRadius: _isGoTrial ? null : BorderRadius.circular(20),
          color: stimulusColor,
        ),
      );
    } else if (imageSimilarity == "moderate_similarity") {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: stimulusColor,
        ),
      );
    } else if (imageSimilarity == "high_similarity") {
      // 高相似模式：显示字母P/R
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.rectangle,
          borderRadius: BorderRadius.circular(20),
          color: stimulusColor,
        ),
        child: Center(
          child: Text(
            _isGoTrial ? 'P' : 'R',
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
          color: stimulusColor,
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
      hintText = "蓝色圆圈点点点！橙色方块不要点！";
    } else if (imageSimilarity == "moderate_similarity") {
      hintText = "蓝色圆圈点点点！橙色圆圈不要点！";
    } else if (imageSimilarity == "high_similarity") {
      hintText = "看到P点点点！看到R不要点！";
    } else {
      hintText = "蓝色圆圈点点点！橙色方块不要点！";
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
