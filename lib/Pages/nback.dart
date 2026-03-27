import 'dart:async';
import 'dart:math';
import 'package:cognitive_psychological_assessment_system/Common/Utils/record_manager.dart';
import 'package:epstudio_sdk_flutter/epstudio_sdk_flutter.dart';
import 'package:flutter/cupertino.dart';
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

class NBackPage extends StatelessWidget {
  const NBackPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const ConfigurationView();
  }
}

// =============================================================================
// 2. 数据模型 (核心逻辑)
// =============================================================================

enum StimulusType { positions, content, featureBinding }

class NBackParams {
  int nValue; // 核心难度: 1-Back, 2-Back...
  int interStimulusIntervalMs; // 两个刺激之间的空白间隔 (ISI)
  StimulusType type;

  NBackParams({
    required this.nValue,
    required this.interStimulusIntervalMs,
    required this.type,
  });

  /// 难度系数，用于计算加权分
  double get difficultyScoreMultiplier {
    double nFactor = pow(2.0, nValue - 1).toDouble();
    double speedFactor = 1500 / interStimulusIntervalMs;
    return nFactor * speedFactor;
  }
}

class TrialData {
  final dynamic stimulus;
  final bool isTarget;
  final bool isLure;
  final int nValueSnapshot;

  bool? userResponded;
  bool isCorrect;
  int reactionTimeMs;
  NBackParams paramsSnapshot;

  TrialData({
    required this.stimulus,
    required this.isTarget,
    required this.isLure,
    required this.nValueSnapshot,
    required this.paramsSnapshot,
    this.userResponded = false,
    this.isCorrect = false,
    this.reactionTimeMs = 0,
  });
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
  // 全局设定
  double _maxDuration = 120; // 秒
  double _maxTrials = 40;
  bool _isAdaptive = true; // 保留变量定义，确保代码正常运行

  // 自定义参数容器
  double _customNValue = 1.0;
  double _customISI = 3000.0; // 默认3000ms，对应isiLevel: 1
  int _stimulusTypeIdx = 0; // 默认0，对应taskTypeLevel: 1 (纯位置)
  
  // 预设等级相关
  int? _selectedPresetLevel; // 当前选中的预设等级
  final List<List<int>> _presetLevels = []; // 五级预设等级对应的三维参数
  bool _isCustomMode = false; // 是否启用自定义参数模式

  @override
  void initState() {
    super.initState();
    _initNbackParams();
    _calculatePresetLevels();
  }
  
  /// 计算五级预设等级对应的三维参数
  void _calculatePresetLevels() {
    // 手动设置五级预设等级的参数，确保每个等级都有不同的难度
    // 等级1: 最低难度 [1, 1, 1]
    // 等级2: 简单难度 [2, 1, 1]
    // 等级3: 中等难度 [2, 2, 2]
    // 等级4: 困难难度 [3, 2, 2]
    // 等级5: 最高难度 [4, 3, 3]
    _presetLevels.clear();
    _presetLevels.addAll([
      [1, 1, 1],  // 预设1
      [2, 1, 1],  // 预设2
      [2, 2, 2],  // 预设3
      [3, 2, 2],  // 预设4
      [4, 3, 3],  // 预设5
    ]);
    
    // 默认选中第一级预设
    _selectedPresetLevel = 1;
  }
  
  /// 检查当前参数是否对应某个预设等级
  void _checkPresetLevelMatch() {
    // 计算当前参数对应的三维等级
    int nLevel = _customNValue.toInt();
    int taskTypeLevel = _stimulusTypeIdx + 1; // 0-2 转为 1-3
    int isiLevel = 0;
    switch (_customISI.toInt()) {
      case 3000:
        isiLevel = 1;
        break;
      case 2000:
        isiLevel = 2;
        break;
      case 1000:
        isiLevel = 3;
        break;
    }
    List<int> currentLevels = [nLevel, taskTypeLevel, isiLevel];
    
    // 检查是否匹配预设等级
    int? matchedLevel;
    for (int i = 0; i < _presetLevels.length; i++) {
      if (_presetLevels[i].toString() == currentLevels.toString()) {
        matchedLevel = i + 1;
        break;
      }
    }
    
    setState(() {
      _selectedPresetLevel = matchedLevel;
      _isCustomMode = matchedLevel == null;
    });
  }

  /// 初始化 NBack 游戏参数
  Future<void> _initNbackParams() async {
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
      'customNValue': 1.0, // 初始记忆深度为Level 1
      'customISI': 3000.0, // 初始刺激间隔为3000ms，对应isiLevel: 1
      'stimulusTypeIdx': 0, // 初始任务类型为纯位置，对应taskTypeLevel: 1
    };

    final gameParams = await globalState.loadGameParams('nback', defaultParams);

    setState(() {
      // 直接从全局参数获取总时间和总题目数
      _maxDuration = (globalParams['maxGameTimeSec'] as int? ?? 100).toDouble();
      _maxTrials = (globalParams['maxGameTrials'] as int? ?? 28).toDouble();
      // 从保存的参数或默认值获取核心参数
      _customNValue = (gameParams['customNValue'] as num?)?.toDouble() ?? 1.0;
      _customISI = (gameParams['customISI'] as num?)?.toDouble() ?? 3000.0; // 默认3000ms，对应isiLevel: 1
      _stimulusTypeIdx = gameParams['stimulusTypeIdx'] as int? ?? 0; // 默认0，对应taskTypeLevel: 1 (纯位置)
    });
    
    // 检查当前参数是否匹配预设等级
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkPresetLevelMatch();
    });
  }

  void _startGame() {
    // 使用自定义参数
    StimulusType type;
    switch (_stimulusTypeIdx) {
      case 0:
        type = StimulusType.positions;
        break;
      case 1:
        type = StimulusType.content;
        break;
      case 2:
        type = StimulusType.featureBinding;
        break;
      default:
        type = StimulusType.positions;
    }

    NBackParams startParams = NBackParams(
      nValue: _customNValue.toInt(),
      interStimulusIntervalMs: _customISI.toInt(),
      type: type,
    );

    Navigator.of(context).push(MaterialPageRoute(
      builder: (context) => TutorialView(
        maxDuration: _maxDuration.toInt(),
        maxTrials: _maxTrials.toInt(),
        isAdaptive: true, // 使用全局配置中的难度进阶
        startParams: startParams,
        startLevelInt: null,
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    bool fromSetting = context.select((GlobalState gs) => gs.fromSetting);
    return Scaffold(
      // appBar: AppBar(
      //   backgroundColor: Colors.transparent,
      //   elevation: 0,
      //   centerTitle: true,
      //   title: Text(fromSetting ? "N-Back 任务配置" : "N-Back 任务", style: TextStyle(color: AppStyle.textMain, fontWeight: FontWeight.bold)),
      // ),
      backgroundColor: AppStyle.bg,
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
                      decoration: BoxDecoration(color: Colors.indigo[50], borderRadius: BorderRadius.circular(12)),
                      child: const Icon(Icons.layers, color: Colors.indigo, size: 32),
                    ),
                    const SizedBox(width: 16),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text("时空回响测试", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                          SizedBox(height: 4),
                          Text("测量工作记忆广度与更新能力，N 越高难度越大。\n" "连续呈现数字或图形，当当前项目与N 步前相同，则按键；例如 2-Back 即判断是否与前第二个相同。\n",
                              style: TextStyle(color: AppStyle.textSub, fontSize: 13, height: 1.4)),
                        ],
                      ),
                    )
                  ],
                ),
              ),
              const SizedBox(height: 20,),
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
                                  _customNValue = params[0].toDouble();
                                  switch (params[2]) {
                                    case 1:
                                      _customISI = 3000.0;
                                      break;
                                    case 2:
                                      _customISI = 2000.0;
                                      break;
                                    case 3:
                                      _customISI = 1000.0;
                                      break;
                                  }
                                  _stimulusTypeIdx = params[1] - 1;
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
                    
                    // 记忆深度设置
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
                              const Text("记忆深度", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                              Text("最简单：L1/间隔：1级/最难：L4", style: TextStyle(fontSize: 12, color: AppStyle.textSub)),
                            ],
                          ),
                        ),
                        // 滑块
                        Expanded(
                          flex: 3,
                          child: Slider(
                            value: _customNValue,
                            min: 1,
                            max: 4,
                            divisions: 3,
                            activeColor: AppStyle.primaryBlue,
                            onChanged: (value) {
                              setState(() {
                                _customNValue = value;
                                _checkPresetLevelMatch();
                              });
                            },
                          ),
                        ),
                        // 当前选中
                        Expanded(
                          flex: 1,
                          child: Text("L${_customNValue.toInt()}", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                        ),
                      ],
                    ),
                    
                    // 任务类型设置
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
                              const Text("任务类型", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                              Text("最简单：纯位置/间隔：1级/最难：特征绑定", style: TextStyle(fontSize: 12, color: AppStyle.textSub)),
                            ],
                          ),
                        ),
                        // 滑块
                        Expanded(
                          flex: 3,
                          child: Slider(
                            value: _stimulusTypeIdx.toDouble(),
                            min: 0,
                            max: 2,
                            divisions: 2,
                            activeColor: AppStyle.primaryBlue,
                            onChanged: (value) {
                              setState(() {
                                _stimulusTypeIdx = value.toInt();
                                _checkPresetLevelMatch();
                              });
                            },
                          ),
                        ),
                        // 当前选中
                        Expanded(
                          flex: 1,
                          child: Text(_stimulusTypeIdx == 0 ? '纯位置' : (_stimulusTypeIdx == 1 ? '纯内容' : '特征绑定'), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                        ),
                      ],
                    ),
                    
                    // 刺激间隔设置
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
                              const Text("刺激间隔", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                              Text("最简单：3000ms/间隔：1000ms/最难：1000ms", style: TextStyle(fontSize: 12, color: AppStyle.textSub)),
                            ],
                          ),
                        ),
                        // 滑块
                        Expanded(
                          flex: 3,
                          child: Slider(
                            value: _customISI == 3000 ? 0 : (_customISI == 2000 ? 1 : 2),
                            min: 0,
                            max: 2,
                            divisions: 2,
                            activeColor: AppStyle.primaryBlue,
                            onChanged: (value) {
                              setState(() {
                                int index = value.toInt();
                                _customISI = index == 0 ? 3000.0 : (index == 1 ? 2000.0 : 1000.0);
                                _checkPresetLevelMatch();
                              });
                            },
                          ),
                        ),
                        // 当前选中
                        Expanded(
                          flex: 1,
                          child: Text("${_customISI.toInt()}ms", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                        ),
                      ],
                    ),
                    
                    // 任务类型说明
                    const SizedBox(height: 16),
                    const Text("纯位置：九宫格内某一格出现，位置变化", style: TextStyle(fontSize: 12, color: AppStyle.textSub)),
                    const Text("纯内容：九宫格中间出现数字或字母，中间格高亮", style: TextStyle(fontSize: 12, color: AppStyle.textSub)),
                    const Text("特征绑定：九宫格内出现字母及亮度且位置变化，需都对上才算对", style: TextStyle(fontSize: 12, color: AppStyle.textSub)),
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
                        globalState.saveGameParams("nback", {
                          "customNValue": _customNValue,
                          "customISI": _customISI,
                          "stimulusTypeIdx": _stimulusTypeIdx,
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
                    child: Text(fromSetting ? "保存" : "进入教程说明", style: const TextStyle(fontSize: 18)),
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      );
  }

  Widget _buildHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppStyle.primaryBlue)),
    );
  }

  // 修复点：将 int div 改为 double step，并正确计算 divisions
  Widget _buildSlider(String label, double val, double min, double max, double step, Function(double) onChanged, String display) {
    // 动态计算分割数
    int divisions = ((max - min) / step).round();
    if (divisions <= 0) {
      divisions = 1;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(fontSize: 14)),
            Text(display, style: const TextStyle(fontWeight: FontWeight.bold, color: AppStyle.primaryBlue)),
          ],
        ),
        Slider(
          value: val,
          min: min,
          max: max,
          divisions: divisions,
          activeColor: AppStyle.primaryBlue,
          onChanged: onChanged,
        ),
      ],
    );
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
}

// =============================================================================
// 4. 教程页面 (Tutorial)
// =============================================================================

class TutorialView extends StatefulWidget {
  final int maxDuration;
  final int maxTrials;
  final bool isAdaptive;
  final NBackParams startParams;
  final int? startLevelInt;

  const TutorialView({
    super.key,
    required this.maxDuration,
    required this.maxTrials,
    required this.isAdaptive,
    required this.startParams,
    this.startLevelInt,
  });

  @override
  State<TutorialView> createState() => _TutorialViewState();
}

class _TutorialViewState extends State<TutorialView> {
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
    int n = widget.startParams.nValue;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(40),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 120, height: 120,
                decoration: BoxDecoration(color: AppStyle.secondaryBlue, borderRadius: BorderRadius.circular(60)),
                child: const Icon(Icons.layers, size: 60, color: Colors.indigo),
              ),
              const SizedBox(height: 24),
              Text("${_showInstructions ? "任务说明:" : ""} n-Back 记忆测试", style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
              const SizedBox(height: 40),

              if (_showInstructions)
                Column(
                  children: [
                    Text("屏幕上会逐个显示${widget.startParams.type == StimulusType.positions ? '方块位置' : '字符'}。", style: const TextStyle(fontSize: 18)),
                    const SizedBox(height: 10),

                    // 视觉化解释
                    Container(
                      margin: const EdgeInsets.symmetric(vertical: 20),
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey.shade300)),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text("当前出现的图像", style: TextStyle(fontWeight: FontWeight.bold, color: AppStyle.primaryBlue)),
                          const Padding(padding: EdgeInsets.symmetric(horizontal: 10), child: Icon(Icons.compare_arrows)),
                          Text("与 n 个之前的图像", style: TextStyle(fontWeight: FontWeight.bold, color: AppStyle.primaryBlue)),
                        ],
                      ),
                    ),

                    Text("如果两者完全相同，请立即点击屏幕下方的【包含】按钮！", style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const Text("如果不同，请不要做任何操作，等待下一个。", style: TextStyle(fontSize: 16, color: Colors.grey)),

                    const SizedBox(height: 40),
                    if (widget.isAdaptive)
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: Colors.orange.shade50, borderRadius: BorderRadius.circular(8)),
                        child: const Text("⚠ 难度自适应开启：如果您的表现变化，系统会自动调整 N 的大小或速度。", style: TextStyle(color: Colors.deepOrange)),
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
                    Navigator.push(context, MaterialPageRoute(builder: (context) => NBackGameEngine(
                      maxDuration: widget.maxDuration,
                      maxTrials: widget.maxTrials,
                      isAdaptive: widget.isAdaptive,
                      startParams: widget.startParams,
                      initialLevel: widget.startLevelInt,
                    )));
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppStyle.primaryBlue,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 10,
                  ),
                  child: const Text("开始测评", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ),
              )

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

// =============================================================================
// 5. 游戏引擎 (Game Engine)
// =============================================================================

class NBackGameEngine extends StatefulWidget {
  final int maxDuration;
  final int maxTrials;
  final bool isAdaptive;
  final NBackParams startParams;
  final int? initialLevel;

  const NBackGameEngine({
    super.key,
    required this.maxDuration,
    required this.maxTrials,
    required this.isAdaptive,
    required this.startParams,
    this.initialLevel,
  });

  @override
  State<NBackGameEngine> createState() => _NBackGameEngineState();
}

class _NBackGameEngineState extends State<NBackGameEngine> {
  // 游戏状态
  late NBackParams _params;
  int _level = 1;
  bool _usingLevelSystem = false;

  List<TrialData> _history = []; // 完整历史
  List<dynamic> _stimulusStream = []; // 当前所有已经展示过的刺激流

  Timer? _gameLoopTimer;
  Timer? _totalTimer;
  bool _isActive = true;

  // 每一道题的微观状态
  dynamic _currentStimulus;
  bool _isStimulusVisible = false; // 控制闪烁 (Show -> Blank -> Next)
  bool _waitingForNextProcess = false; // 是否在ISI期间
  DateTime? _stimulusOnsetTime;
  bool _userRespondedInThisTrial = false;

  // 自适应逻辑变量
  int _trialsInCurrentBlock = 0;
  final int _blockSize = 10; // 每10题检查一次表现
  List<int> _levelChangeHistory = []; // 记录调整方向: 1升, -1降
  
  // 动态难度调整变量
  List<int> _currentDifficulty = [1, 1, 1]; // [记忆深度等级, 任务类型等级, 刺激间隔等级]，初始为最简单
  final List<int> _maxDifficulty = [4, 3, 3]; // 最大难度等级 [4, 3, 3]
  final List<int> _minDifficulty = [1, 1, 1]; // 最小难度等级 [1, 1, 1]
  
  // 难度等级映射表
  final Map<int, int> _nValueMap = {1: 1, 2: 2, 3: 3, 4: 4}; // 记忆深度等级 -> N值
  final Map<int, StimulusType> _taskTypeMap = {1: StimulusType.positions, 2: StimulusType.content, 3: StimulusType.featureBinding}; // 任务类型等级 -> 类型
  final Map<int, int> _isiMap = {1: 3000, 2: 2000, 3: 1000}; // 刺激间隔等级 -> 时间(ms)
  
  // 连续答对计数
  int _consecutiveCorrect = 0;
  // 基础题目数
  final int _baseTrials = 5;
  
  // 游戏难度管理器
  late GameDifficultyManager _difficultyManager;

  @override
  void initState() {
    super.initState();
    _params = widget.startParams;
    if (widget.initialLevel != null) {
      _level = widget.initialLevel!;
      _usingLevelSystem = true;
    }
    
    // 初始化当前难度等级为初始参数对应的等级
    _initializeDifficultyLevel();
    
    // 初始化游戏难度管理器
    _difficultyManager = GameDifficultyManager(
      maxLevels: _maxDifficulty,
      weights: [0.5, 0.3, 0.2],
      initialLevels: _currentDifficulty,
    );

    _totalTimer = Timer(Duration(seconds: widget.maxDuration), () {
      _endGame("达到时间上限");
    });

    _startNextTrialProcess();
  }

  /// 初始化难度等级为初始参数对应的等级
  void _initializeDifficultyLevel() {
    // 根据初始N值确定记忆深度等级
    int nLevel = 1;
    for (var entry in _nValueMap.entries) {
      if (entry.value == _params.nValue) {
        nLevel = entry.key;
        break;
      }
    }
    
    // 根据初始类型确定任务类型等级
    int taskTypeLevel = 1;
    for (var entry in _taskTypeMap.entries) {
      if (entry.value == _params.type) {
        taskTypeLevel = entry.key;
        break;
      }
    }
    
    // 根据初始ISI确定刺激间隔等级
    int isiLevel = 1;
    for (var entry in _isiMap.entries) {
      if (entry.value == _params.interStimulusIntervalMs) {
        isiLevel = entry.key;
        break;
      }
    }
    
    _currentDifficulty = [nLevel, taskTypeLevel, isiLevel];
  }

  /// 根据难度等级更新游戏参数
  void _updateParamsFromDifficulty() {
    int nValue = _nValueMap[_currentDifficulty[0]]!;
    StimulusType taskType = _taskTypeMap[_currentDifficulty[1]]!;
    int isi = _isiMap[_currentDifficulty[2]]!;
    
    // 检查任务类型是否改变
    bool taskTypeChanged = _params.type != taskType;
    
    setState(() {
      _params = NBackParams(
        nValue: nValue,
        interStimulusIntervalMs: isi,
        type: taskType,
      );
      
      // 如果任务类型改变，重置_currentStimulus为null，避免类型错误
      if (taskTypeChanged) {
        _currentStimulus = null;
      }
    });
  }

  @override
  void dispose() {
    _gameLoopTimer?.cancel();
    _totalTimer?.cancel();
    super.dispose();
  }

  // --- 核心逻辑：生成下一个刺激 ---  
  void _startNextTrialProcess() async {
    if (!_isActive) return;

    // 检查是否达到题目上限
    if (_history.length >= widget.maxTrials) {
      _endGame("达到题目数量上限");
      return;
    }

    // 1. 生成新的刺激 (算法保证一定概率出现 Target)
    dynamic nextStim;
    bool isTarget = false;
    int n = _params.nValue;

    // 只有当历史长度 >= n 时才可能出现Target
    if (_stimulusStream.length >= n) {
      // 30% 概率生成 Target (匹配 n 之前的)
      if (Random().nextDouble() < 0.3) {
        nextStim = _stimulusStream[_stimulusStream.length - n];
        isTarget = true;
      } else {
        // 生成非 Target
        // 随机生成一个新的，确保不是 Target
        do {
          nextStim = _generateRandomStimulus();
        } while (_stimuliMatch(nextStim, _stimulusStream[_stimulusStream.length - n])); // 确保不是 Target
      }
    } else {
      nextStim = _generateRandomStimulus();
    }

    _stimulusStream.add(nextStim);

    // 2. 更新微观状态，开始呈现
    setState(() {
      _currentStimulus = nextStim;
      _isStimulusVisible = true;
      _waitingForNextProcess = false;
      _userRespondedInThisTrial = false;
      _stimulusOnsetTime = DateTime.now();
    });

    // 3. 设定定时器：刺激呈现结束后 -> 进入 ISI (空白)
    // 使用固定的刺激呈现时间 800ms
    int stimulusDurationMs = 800;
    _gameLoopTimer = Timer(Duration(milliseconds: stimulusDurationMs), () {
      if (!_isActive) return;
      setState(() {
        _isStimulusVisible = false; // 变空白
      });

      // 4. ISI 结束后 -> 结算本题 -> 下一题
      int remainingWait = _params.interStimulusIntervalMs - stimulusDurationMs;
      if (remainingWait < 100) {
        remainingWait = 100;
      }

      _gameLoopTimer = Timer(Duration(milliseconds: remainingWait), () {
        _finalizeTrial(nextStim, isTarget, false);
      });
    });
  }

  dynamic _generateRandomStimulus() {
    const letters = "ABCDEFGHJKLMNPQRSTVWXYZ"; // 去掉容易混淆的
    if (_params.type == StimulusType.content) {
      // 纯内容：随机生成数字或字母
      return Random().nextBool() 
          ? Random().nextInt(9) + 1 // 50% 概率是数字
          : letters[Random().nextInt(letters.length)]; // 50% 概率是字母
    } else if (_params.type == StimulusType.featureBinding) {
      // 特征绑定：返回位置和内容的组合
      int position = Random().nextInt(9); // 0-8 for grid positions
      dynamic content = Random().nextBool() 
          ? Random().nextInt(9) + 1 // 50% 概率是数字
          : letters[Random().nextInt(letters.length)]; // 50% 概率是字母
      return {'position': position, 'content': content};
    } else {
      return Random().nextInt(9); // 0-8 for grid positions
    }
  }

  /// 判断两个刺激是否匹配
  bool _stimuliMatch(dynamic stim1, dynamic stim2) {
    // 特征绑定类型：需要同时匹配位置和内容
    if (stim1 is Map && stim2 is Map) {
      return stim1['position'] == stim2['position'] && stim1['content'] == stim2['content'];
    }
    // 其他类型：直接比较
    else {
      return stim1 == stim2;
    }
  }

  // --- 用户交互 ---
  void _handleMatchPress() {
    if (!_isActive || _waitingForNextProcess || _userRespondedInThisTrial) return;

    // 允许在刺激可见时或ISI期间按键
    setState(() {
      _userRespondedInThisTrial = true;
    });
  }

  // --- 结算逻辑 ---
  void _finalizeTrial(dynamic stim, bool isTarget, bool isLure) {
    if (!_isActive) return;

    int rt = 0;
    if (_userRespondedInThisTrial && _stimulusOnsetTime != null) {
      rt = 600; // Demo
    }

    bool correct = false;
    if (isTarget) {
      correct = _userRespondedInThisTrial;
    } else {
      correct = !_userRespondedInThisTrial;
    }

    _history.add(TrialData(
      stimulus: stim,
      isTarget: isTarget,
      isLure: isLure,
      userResponded: _userRespondedInThisTrial,
      isCorrect: correct,
      reactionTimeMs: rt,
      nValueSnapshot: _params.nValue,
      paramsSnapshot: _params,
    ));

    // 根据答题结果调整难度
    if (widget.isAdaptive) {
      // 只有在开启难度进阶的情况下才调整难度
      if (correct) {
        _consecutiveCorrect++;
        // 连续答对2题，且已经完成基础题目数，升一级难度
        if (_consecutiveCorrect >= 2 && _history.length > _baseTrials) {
          // 使用GameDifficultyManager中的adjustDifficulty方法升级难度
          _difficultyManager.adjustDifficulty(1, 0.05);
          // 更新当前难度等级
          _currentDifficulty = _difficultyManager.currentLevels;
          _consecutiveCorrect = 0; // 重置连续答对计数
        }
      } else {
        _consecutiveCorrect = 0; // 答错，重置连续答对计数
        // 答错不降低难度，只在连续答对时升级
      }
      
      // 更新游戏参数
      _updateParamsFromDifficulty();
    }

    _trialsInCurrentBlock++;

    // 检查自适应调整（保留原有逻辑，用于结束游戏判断）
    if (_trialsInCurrentBlock >= _blockSize) {
      _checkAdaptation();
      _trialsInCurrentBlock = 0;
    } else {
      _startNextTrialProcess();
    }
  }

  void _checkAdaptation() {
    // 获取最近一个Block的准确率
    List<TrialData> recent = _history.sublist(_history.length - _blockSize);
    int correctCount = recent.where((t) => t.isCorrect).length;
    double accuracy = correctCount / _blockSize;

    if (widget.isAdaptive) {
      // 检查是否达到最高难度且表现优秀
      if (_currentDifficulty[0] == _maxDifficulty[0] && _currentDifficulty[1] == _maxDifficulty[1] && accuracy >= 0.8) {
        _endGame("达到最高难度且表现优秀 (Ceiling)");
        return;
      }
      
      // 检查是否降至最低难度仍无法完成
      if (_currentDifficulty[0] == _minDifficulty[0] && _currentDifficulty[1] == _minDifficulty[1] && accuracy < 0.5) {
        _endGame("降至最低难度仍无法完成 (Floor)");
        return;
      }
      
      // 震荡检测 Logic
      if (_levelChangeHistory.length >= 4) {
        var last4 = _levelChangeHistory.sublist(_levelChangeHistory.length - 4);
        if (!last4.contains(0) && (last4[0] != last4[1] || last4[1] != last4[2])) {
          // 震荡检测通过
        }
      }
    }
    
    _startNextTrialProcess();
  }

  bool _adjustDifficulty(int direction) {
    // 保留此方法以保持兼容性，但实际逻辑已在_finalizeTrial中实现
    return true;
  }

  Future<void> _endGame(String reason) async {
    if (!_isActive) return;
    _isActive = false;
    _gameLoopTimer?.cancel();
    _totalTimer?.cancel();

    bool exportReport = await globalState.initParams();
    
    // ===== 关键修复：无条件停止录制 =====
    // 只要有录制在进行，就必须停止，不管设备是否还连接
    print('🛑 [NBack] _endGame 被调用，准备停止录制');
    await RecordManager.instance.safeStopRecord();
    
    if (exportReport) {
      Navigator.pushReplacement(
          context,
          MaterialPageRoute(
              builder: (context) => ReportView(
                results: _history,
                endReason: reason,
              )));
    } else {
      showCommonDialog(
          context: context,
          onHomePressed: () async {
            context.go('/');
          });
    }
  }

  // --- 界面构建 ---
  Widget _buildStimulusDisplay() {
    // 九宫格背景始终显示，不随刺激可见性变化
    return SizedBox(
      width: 300, height: 300,
      child: GridView.count(
        crossAxisCount: 3,
        mainAxisSpacing: 10, crossAxisSpacing: 10,
        children: List.generate(9, (index) {
          bool isActive = false;
          dynamic content = '';
          
          // 只有在刺激可见时才显示内容
          if (_isStimulusVisible && _currentStimulus != null) {
            // 纯位置模式：某一格出现，位置变化
            if (_params.type == StimulusType.positions) {
              int pos = 0;
              if (_currentStimulus is int) {
                pos = _currentStimulus as int;
              } else if (_currentStimulus is Map) {
                // 如果是Map类型（从featureBinding切换过来），使用默认位置0
                pos = 0;
              }
              isActive = index == pos;
            }
            // 纯内容模式：九宫格中间出现数字或字母，中间格高亮
            else if (_params.type == StimulusType.content) {
              // 中间格（索引4）高亮
              isActive = index == 4;
              if (isActive) {
                content = _currentStimulus;
              }
            }
            // 特征绑定模式：九宫格内出现字母及亮度且位置变化，需都对上才算对
            else if (_params.type == StimulusType.featureBinding) {
              Map<String, dynamic> stimulus = {};
              int pos = 0;
              if (_currentStimulus is Map) {
                stimulus = _currentStimulus as Map<String, dynamic>;
                pos = stimulus['position'] as int? ?? 0;
                content = stimulus['content'] ?? '';
              } else {
                // 如果不是Map类型，使用默认值
                pos = 0;
                content = '';
              }
              isActive = index == pos;
            }
          }
          
          return Container(
            decoration: BoxDecoration(
                color: isActive ? AppStyle.primaryBlue : Colors.grey.shade200,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey.shade300)
            ),
            alignment: Alignment.center,
            child: isActive && content != '' ? Text(
              "$content",
              style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.white),
            ) : null,
          );
        }),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {

    return WillPopScope(
        child: Scaffold(
          appBar: AppBar(
            title: Text(
                "N=${_params.nValue} | 进度 ${_history.length}/${widget.maxTrials}"),
            leading: IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => _endGame("用户主动退出")),
          ),
          body: Column(
            children: [
              // 上半部分：刺激呈现区
              Expanded(
                flex: 6,
                child: Center(
                  child: _buildStimulusDisplay(),
                ),
              ),

              // 下半部分：操作区
              Expanded(
                flex: 4,
                child: Container(
                  width: double.infinity,
                  color: Colors.white,
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Text(_userRespondedInThisTrial ? "已记录" : "",
                          style: const TextStyle(
                              color: AppStyle.primaryBlue,
                              fontWeight: FontWeight.bold)),
                      const Spacer(),
                      SizedBox(
                        width: 300,
                        height: 80,
                        child: ElevatedButton.icon(
                          onPressed: _handleMatchPress,
                          icon: const Icon(Icons.touch_app, size: 30),
                          label: const Text("匹配 (Match)",
                              style: TextStyle(fontSize: 24)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _userRespondedInThisTrial
                                ? Colors.grey
                                : AppStyle.primaryBlue,
                            foregroundColor: Colors.white,
                            elevation: _userRespondedInThisTrial ? 0 : 5,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text("如果当前图像与 ${_params.nValue} 个之前的一样，请点击！",
                          style: const TextStyle(color: Colors.grey)),
                      const Spacer(),
                    ],
                  ),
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
  final List<TrialData> results;
  final String endReason;

  const ReportView({super.key, required this.results, required this.endReason});

  Map<String, dynamic> _calculateStats() {
    int hits = 0;
    int misses = 0;
    int falseAlarms = 0;
    int correctRejections = 0;

    double totalWeightedScore = 0;

    for (var r in results) {
      if (r.isTarget) {
        if (r.userResponded == true) {
          hits++;
          totalWeightedScore += 100 * r.paramsSnapshot.difficultyScoreMultiplier;
        } else {
          misses++;
        }
      } else {
        if (r.userResponded == true) {
          falseAlarms++;
          totalWeightedScore -= 50;
        } else {
          correctRejections++;
          totalWeightedScore += 10;
        }
      }
    }

    int total = results.length;
    double accuracy = total == 0 ? 0 : (hits + correctRejections) / total * 100;

    return {
      "score": totalWeightedScore.toInt(),
      "acc": accuracy.toStringAsFixed(1),
      "hit": hits,
      "miss": misses,
      "fa": falseAlarms,
      "cr": correctRejections,
      "n_max": results.isEmpty ? 0 : results.map((e) => e.nValueSnapshot).reduce(max)
    };
  }

  @override
  Widget build(BuildContext context) {
    final stats = _calculateStats();

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(title: const Text("测评报告"), centerTitle: true),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            // 头部总分
            Container(
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF0066CC), Color(0xFF00BBCC)]),
                borderRadius: BorderRadius.circular(24),
                boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 10, offset: Offset(0, 4))],
              ),
              child: Column(
                children: [
                  const Text("认知记忆综合评分", style: TextStyle(color: Colors.white70, fontSize: 16)),
                  Text("${stats['score']}", style: const TextStyle(color: Colors.white, fontSize: 56, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(12)),
                    child: Text(endReason, style: const TextStyle(color: Colors.white, fontSize: 12)),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 30),

            // 关键指标卡片
            Row(
              children: [
                _buildStatBox("正确率", "${stats['acc']}%", Colors.blue),
                const SizedBox(width: 16),
                _buildStatBox("最高难度", "${stats['n_max']}-Back", Colors.orange),
              ],
            ),

            const SizedBox(height: 30),

            // 详细统计表
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade200)
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("反应矩阵详情", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 20),
                  _buildMatrixRow("目标出现 (Target)", "命中: ${stats['hit']}", "漏报: ${stats['miss']}", Colors.green, Colors.red),
                  const Divider(height: 30),
                  _buildMatrixRow("非目标 (Non-Target)", "正确拒斥: ${stats['cr']}", "虚报: ${stats['fa']}", Colors.blue, Colors.orange),
                ],
              ),
            ),

            const SizedBox(height: 30),

            // 解释文字
            const Text("结果解读", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            const Text(
              "• 命中 (Hit)：成功在合适的时机按下了按钮，代表有效的工作记忆更新能力。\n"
                  "• 漏报 (Miss)：没有识别出出现的重复项，可能是因为记忆消退或注意力涣散。\n"
                  "• 虚报 (False Alarm)：在不需要按的时候按了。在N-Back中，这通常发生在受到干扰项（如 2-Back任务中出现了 1-Back的重复）影响时，反映了抗干扰能力的强弱。",
              style: TextStyle(color: Colors.black87, height: 1.5, fontSize: 14),
            ),

            const SizedBox(height: 40),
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
                onPressed: () => context.go('/'),
                child: const Text("返回主页"),
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildStatBox(String label, String val, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 24),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey.shade100), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)]),
        child: Column(
          children: [
            Text(val, style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: color)),
            const SizedBox(height: 4),
            Text(label, style: const TextStyle(color: Colors.grey)),
          ],
        ),
      ),
    );
  }

  Widget _buildMatrixRow(String title, String v1, String v2, Color c1, Color c2) {
    return Row(
      children: [
        SizedBox(width: 100, child: Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: Colors.grey))),
        Expanded(child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
          decoration: BoxDecoration(color: c1.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
          child: Text(v1, style: TextStyle(color: c1, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
        )),
        const SizedBox(width: 10),
        Expanded(child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
          decoration: BoxDecoration(color: c2.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
          child: Text(v2, style: TextStyle(color: c2, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
        )),
      ],
    );
  }
}
