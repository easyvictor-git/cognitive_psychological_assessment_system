import 'dart:async';
import 'dart:math';
import 'package:epstudio_sdk_flutter/epstudio_sdk_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../Colors/app_style.dart';
import '../Routers/router.dart';
import '../States/global_state.dart';
import '../Widget/commom_tip.dart';

class DotProbePage extends StatelessWidget {
  const DotProbePage({super.key});

  @override
  Widget build(BuildContext context) {
    return const ConfigPage();
  }
}

// ================= 数据模型 =================

/// 难度参数包
class DotProbeDifficultyParams {
  int level; // 0 代表自定义
  int stimDuration; // 刺激呈现时间 (ms) - 时间维度
  double probeOpacity; // 探测点不透明度 (0.1 - 1.0) - 视觉维度
  bool isDiscrimination; // 是否为辨别任务 (箭头 vs 圆点) - 认知维度
  int responseWindow; // 有效反应窗口 (ms)

  DotProbeDifficultyParams({
    required this.level,
    required this.stimDuration,
    required this.probeOpacity,
    required this.isDiscrimination,
    required this.responseWindow,
  });

  // 预设等级工厂
  static DotProbeDifficultyParams fromLevel(int level) {
    switch (level) {
      case 1:
        return DotProbeDifficultyParams(
            level: 1,
            stimDuration: 1000,
            probeOpacity: 1.0,
            isDiscrimination: false,
            responseWindow: 3000);
      case 2:
        return DotProbeDifficultyParams(
            level: 2,
            stimDuration: 750,
            probeOpacity: 0.8,
            isDiscrimination: false,
            responseWindow: 2000);
      case 3: // 临床标准
        return DotProbeDifficultyParams(
            level: 3,
            stimDuration: 500,
            probeOpacity: 0.6,
            isDiscrimination: false,
            responseWindow: 1500);
      case 4:
        return DotProbeDifficultyParams(
            level: 4,
            stimDuration: 250,
            probeOpacity: 0.4,
            isDiscrimination: true,
            responseWindow: 1000);
      case 5: // 极限挑战
        return DotProbeDifficultyParams(
            level: 5,
            stimDuration: 100,
            probeOpacity: 0.2,
            isDiscrimination: true,
            responseWindow: 800);
      default:
        return DotProbeDifficultyParams(
            level: 1,
            stimDuration: 1000,
            probeOpacity: 1.0,
            isDiscrimination: false,
            responseWindow: 3000);
    }
  }
}

/// 全局配置传输对象
class DotProbeGameConfig {
  final int maxDurationSeconds;
  final int maxTrials;
  final bool adaptiveEnabled;
  final DotProbeDifficultyParams startParams;

  DotProbeGameConfig({
    required this.maxDurationSeconds,
    required this.maxTrials,
    required this.adaptiveEnabled,
    required this.startParams,
  });
}

/// 单次试次日志
class TrialLog {
  final int trialIndex;
  final int level;
  final String threatWord;
  final String neutralWord;
  final int threatPosition; // -1 Left, 1 Right
  final int probePosition; // -1 Left, 1 Right
  final int reactionTime;
  final bool isCorrect;
  final bool threatCongruent; // 是否探测点出现在威胁词位置
  final double difficultyWeight; // 用于加权算分

  TrialLog({
    required this.trialIndex,
    required this.level,
    required this.threatWord,
    required this.neutralWord,
    required this.threatPosition,
    required this.probePosition,
    required this.reactionTime,
    required this.isCorrect,
  })  : threatCongruent = (threatPosition == probePosition),
        difficultyWeight = level > 0 ? level * 1.5 : 2.0;
}

// ================= 1. 配置页面 (Configuration) =================
class ConfigPage extends StatefulWidget {
  const ConfigPage({super.key});

  @override
  State<ConfigPage> createState() => _ConfigPageState();
}

class _ConfigPageState extends State<ConfigPage> {
  double _maxDuration = 300; // 秒
  double _maxTrials = 40;
  bool _adaptiveEnabled = true;
  int _selectedLevel = 3;

  late TextEditingController _ctrlStimTime = TextEditingController();
  late TextEditingController _ctrlWindow = TextEditingController();
  double _opacityVal = 0.6;
  bool _isDiscrTask = false;

  @override
  void initState() {
    super.initState();
    initDotprobeParams();
  }

  /// 初始化 Dotprobe 游戏参数
  Future<void> initDotprobeParams() async {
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
      'selectedLevel': 3,
      'stimDuration': 500,
      'responseWindow': 1500,
      'opacityVal': 0.6,
      'isDiscrTask': false,
    };
    final gameParams = await globalState.loadGameParams('dotprobe', defaultParams);

    setState(() {
      _maxDuration = (gameParams['maxDuration'] as num?)?.toDouble() ?? (globalParams['maxGameTimeSec'] as int? ?? 120).toDouble();
      _maxTrials = (gameParams['maxTrials'] as num?)?.toDouble() ?? (globalParams['maxGameTrials'] as int? ?? 20).toDouble();
      _adaptiveEnabled = gameParams['adaptiveEnabled'] as bool? ?? true;
      _selectedLevel = gameParams['selectedLevel'] as int? ?? 3;
      
      // 如果加载的等级是自定义（0），使用保存的参数值
      // 否则使用预设等级的参数
      if (_selectedLevel == 0) {
        // 自定义模式：使用保存的参数值
        _opacityVal = (gameParams['opacityVal'] as num?)?.toDouble() ?? 0.6;
        _isDiscrTask = gameParams['isDiscrTask'] as bool? ?? false;
        int stimDuration = gameParams['stimDuration'] as int? ?? 500;
        int responseWindow = gameParams['responseWindow'] as int? ?? 1500;
        _ctrlStimTime = TextEditingController(text: stimDuration.toString());
        _ctrlWindow = TextEditingController(text: responseWindow.toString());
      } else {
        // 预设等级：应用等级参数
        _applyLevelToParams(_selectedLevel);
      }
    });
  }

  void _applyLevelToParams(int level) {
    DotProbeDifficultyParams p = DotProbeDifficultyParams.fromLevel(level);
    _ctrlStimTime = TextEditingController(text: p.stimDuration.toString());
    _ctrlWindow = TextEditingController(text: p.responseWindow.toString());
    _opacityVal = p.probeOpacity;
    _isDiscrTask = p.isDiscrimination;
    _selectedLevel = level;
    setState(() {});
  }

  void _onManualParamChanged() {
    // Fix: Add brace
    if (_selectedLevel != 0) {
      setState(() {
        _selectedLevel = 0; // 0 代表 Custom
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    bool fromSetting = context.select((GlobalState globalState) => globalState.fromSetting);

    return Scaffold(
      // appBar: AppBar(
      //   backgroundColor: Colors.transparent,
      //   elevation: 0,
      //   centerTitle: true,
      //   title: Text(fromSetting ? "Dot-Probe 任务配置" : "Dot-Probe 任务", style: TextStyle(color: AppStyle.textMain, fontWeight: FontWeight.bold)),
      // ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            // 头部说明
            Container(
              padding: const EdgeInsets.all(24),
              decoration: AppStyle.cardDecoration,
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: Colors.blue[50], borderRadius: BorderRadius.circular(12)),
                    child: const Icon(Icons.center_focus_strong, color: Colors.blue, size: 32),
                  ),
                  const SizedBox(width: 16),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("闪电定位器测评", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        SizedBox(height: 4),
                        Text("测量对情绪/威胁刺激的警觉偏好。\n" +
                            "请关注屏幕上出现的刺激，并对随后出现的探测点做出快速反应。\n" +
                            "支持 ABM 自适应训练模式，可根据表现动态调整难度。",
                            style: TextStyle(color: AppStyle.textSub, fontSize: 13, height: 1.4)),
                      ],
                    ),
                  )
                ],
              ),
            ),
            const SizedBox(height: 24),

            // 基础设置
            _buildSectionHeader("基础设置"),
            _buildCard(
              child: Column(
                children: [
                  _buildSliderRow("最长时长 (秒)", _maxDuration, 60, 600, 60,
                          (v) => setState(() => _maxDuration = v)),
                  const Divider(height: 32, thickness: 0.5),
                  _buildSliderRow("题目上限 (个)", _maxTrials, 1, 200, 1,
                          (v) => setState(() => _maxTrials = v)),
                  const Divider(height: 32, thickness: 0.5),
                  SwitchListTile(
                    title: const Text("自适应难度调节",
                        style: TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: const Text("根据表现动态调整难度 (ABM)",
                        style:
                        TextStyle(fontSize: 12, color: AppStyle.textSub)),
                    value: _adaptiveEnabled,
                    // Fix: activeColor -> activeTrackColor
                    activeTrackColor: AppStyle.primaryBlue,
                    onChanged: (v) => setState(() => _adaptiveEnabled = v),
                  )
                ],
              ),
            ),
            const SizedBox(height: 24),

            // 难度设置
            _buildSectionHeader("难度参数配置"),
            _buildCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("预设等级 (Level)",
                      style:
                      TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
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
                      selected: _selectedLevel == 0 ? {} : {_selectedLevel},
                      emptySelectionAllowed: true,
                      onSelectionChanged: (Set<int> newSelection) {
                        // Fix: Add brace
                        if (newSelection.isNotEmpty) {
                          _applyLevelToParams(newSelection.first);
                        }
                      },
                      style: ButtonStyle(
                        backgroundColor:
                        MaterialStateProperty.resolveWith<Color>((states) {
                          // Fix: Add brace
                          if (states.contains(MaterialState.selected)) {
                            return AppStyle.primaryBlue;
                          }
                          return Colors.white;
                        }),
                        foregroundColor:
                        MaterialStateProperty.resolveWith<Color>((states) {
                          // Fix: Add brace
                          if (states.contains(MaterialState.selected)) {
                            return Colors.white;
                          }
                          return AppStyle.textMain;
                        }),
                      ),
                    ),
                  ),

                  // Fix: Add brace
                  if (_selectedLevel == 0) ...[
                    Container(
                      margin: const EdgeInsets.only(top: 8),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                          color: Colors.orange[50],
                          borderRadius: BorderRadius.circular(4)),
                      child: const Text("已启用自定义参数模式",
                          style: TextStyle(
                              fontSize: 10,
                              color: Colors.orange,
                              fontWeight: FontWeight.bold)),
                    ),
                  ],

                  const SizedBox(height: 20),
                  const Divider(),
                  const SizedBox(height: 10),

                  const Text("详细维度参数 (手动修改将覆盖等级)",
                      style: TextStyle(
                          fontSize: 12,
                          color: AppStyle.textSub,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                          child: _buildParamInput(
                              "刺激时长 (ms)", "Time Dimension", _ctrlStimTime)),
                      const SizedBox(width: 16),
                      Expanded(
                          child: _buildParamInput(
                              "反应窗口 (ms)", "Time Constraint", _ctrlWindow)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("探测点透明度: ${(_opacityVal * 100).toInt()}%",
                          style: const TextStyle(
                              fontSize: 13, fontWeight: FontWeight.w600)),
                      Slider(
                        value: _opacityVal,
                        min: 0.1,
                        max: 1.0,
                        // Fix: activeColor -> activeTrackColor + thumbColor
                        activeColor: _selectedLevel == 0
                            ? Colors.orange
                            : AppStyle.primaryBlue,
                        onChanged: (v) {
                          setState(() => _opacityVal = v);
                          _onManualParamChanged();
                        },
                      ),
                    ],
                  ),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text("认知维度：箭头辨别任务",
                        style: TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w600)),
                    subtitle: const Text("需辨别箭头方向而非单纯位置",
                        style: TextStyle(fontSize: 12)),
                    value: _isDiscrTask,
                    onChanged: (v) {
                      setState(() => _isDiscrTask = v!);
                      _onManualParamChanged();
                    },
                    // Fix: activeColor -> fillColor
                    fillColor: MaterialStateProperty.resolveWith((states) {
                      if (states.contains(MaterialState.selected)) {
                        return _selectedLevel == 0
                            ? Colors.orange
                            : AppStyle.primaryBlue;
                      }
                      return null;
                    }),
                    checkColor: Colors.white,
                  )
                ],
              ),
            ),

            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppStyle.primaryBlue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  elevation: 4,
                  // Fix: withValues
                  shadowColor: AppStyle.primaryBlue.withOpacity(0.4),
                ),
                onPressed: (){
                  if (fromSetting) {
                    // 保存参数
                    final stimDuration = int.tryParse(_ctrlStimTime.text) ?? 500;
                    final responseWindow = int.tryParse(_ctrlWindow.text) ?? 1500;
                    globalState.saveGameParams("dotprobe", {
                      "maxDuration": _maxDuration.toInt(),
                      "maxTrials": _maxTrials.toInt(),
                      "adaptiveEnabled": _adaptiveEnabled,
                      "selectedLevel": _selectedLevel,
                      "stimDuration": stimDuration,
                      "responseWindow": responseWindow,
                      "opacityVal": _opacityVal,
                      "isDiscrTask": _isDiscrTask,
                    });
                  } else {
                    _startGame();
                  }
                },
                child: Text(fromSetting ? "保存" : "进入测评说明",
                    style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  void _startGame() {
    DotProbeDifficultyParams params = DotProbeDifficultyParams(
      level: _selectedLevel,
      stimDuration: int.tryParse(_ctrlStimTime.text) ?? 500,
      responseWindow: int.tryParse(_ctrlWindow.text) ?? 1500,
      probeOpacity: _opacityVal,
      isDiscrimination: _isDiscrTask,
    );

    DotProbeGameConfig config = DotProbeGameConfig(
      maxDurationSeconds: _maxDuration.toInt(),
      maxTrials: _maxTrials.toInt(),
      adaptiveEnabled: _adaptiveEnabled,
      startParams: params,
    );

    Navigator.push(context,
        MaterialPageRoute(builder: (context) => DotProbeInstructionPage(config: config)));
  }

  Widget _buildSectionHeader(String title) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.only(bottom: 12, left: 4),
      child: Text(title,
          style: const TextStyle(
              color: AppStyle.textSub,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.0)),
    );
  }

  Widget _buildCard({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: AppStyle.cardDecoration,
      child: child,
    );
  }

  Widget _buildSliderRow(String label, double val, double min, double max,
      int div, Function(double) onChanged) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
            Text("${val.toInt()}",
                style: const TextStyle(
                    fontWeight: FontWeight.bold, color: AppStyle.primaryBlue)),
          ],
        ),
        Slider(
          value: val,
          min: min,
          max: max,
          divisions: (max - min) ~/ div,
          // Fix: activeColor -> activeTrackColor + thumbColor
          activeColor: AppStyle.primaryBlue,
          onChanged: onChanged,
        )
      ],
    );
  }

  Widget _buildParamInput(
      String label, String sub, TextEditingController ctrl) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          onChanged: (_) => _onManualParamChanged(),
          decoration: InputDecoration(
            hintText: sub,
            filled: true,
            fillColor: Colors.grey[100],
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide.none),
            contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          ),
          style: TextStyle(
              color: _selectedLevel == 0 ? Colors.orange[800] : Colors.black),
        )
      ],
    );
  }
}

// ================= 2. 指导说明页 =================
class DotProbeInstructionPage extends StatelessWidget {
  final DotProbeGameConfig config;
  const DotProbeInstructionPage({super.key, required this.config});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white, // 全屏蓝底，专注感
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 120, height: 120,
                decoration: BoxDecoration(color: const Color(0xFFEBE9FE), borderRadius: BorderRadius.circular(60)),
                child: Icon(Icons.center_focus_strong, size: 60, color: Colors.blue[600]),
              ),
              const SizedBox(height: 32),
              const Text("任务说明: Dot-Probe 注意偏向", style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
              const SizedBox(height: 24),


              // 演示卡片
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20)),
                child: Column(
                  children: [
                    const Text(
                      "1. 屏幕中间将出现注视点 +\n\n"
                          "2. 随后会有词语简短闪现\n\n"
                          "3. 词语消失后会出现圆点 ●",
                      style: TextStyle(fontSize: 16, height: 1.6, color: Colors.black87),
                      textAlign: TextAlign.center,
                    ),
                    // const Text("1. 屏幕中间将出现注视点 +",
                    //     style: TextStyle(fontSize: 16)),
                    // const SizedBox(height: 12),
                    // const Text("2. 随后会有词语简短闪现", style: TextStyle(fontSize: 16)),
                    // const SizedBox(height: 12),
                    // const Text("3. 词语消失后会出现圆点 ●", style: TextStyle(fontSize: 16)),
                    const SizedBox(height: 24),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          vertical: 16, horizontal: 24),
                      decoration: BoxDecoration(
                          color: Colors.grey[100],
                          borderRadius: BorderRadius.circular(10)),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.arrow_back, size: 20),
                          SizedBox(width: 8),
                          Text("点在左边按 左键",
                              style: TextStyle(fontWeight: FontWeight.bold)),
                          SizedBox(width: 24),
                          Text("|", style: TextStyle(color: Colors.grey)),
                          SizedBox(width: 24),
                          Text("点在右边按 右键",
                              style: TextStyle(fontWeight: FontWeight.bold)),
                          SizedBox(width: 8),
                          Icon(Icons.arrow_forward, size: 20),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text("请尽可能又快又准地反应！",
                        style: TextStyle(
                            color: AppStyle.primaryBlue,
                            fontWeight: FontWeight.bold)),
                    // Fix: Add brace
                    if (config.startParams.isDiscrimination) ...[
                      const Text("\n注意：您当前是「高阶模式」，需要辨别箭头的上下方向，而非左右位置！",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              color: AppStyle.error,
                              fontSize: 13,
                              fontWeight: FontWeight.bold)),
                    ]
                  ],
                ),
              ),

              constSpacer(),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppStyle.primaryBlue,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () async {
                    final navigator = Navigator.of(context);
                    if (!navigator.mounted) {
                      // 导航正在进行中，跳过本次操作
                      return;
                    }

                    Map deviceParams = await initCommonParamsDeviceId();
                    if (deviceParams['deviceId'] != '') {
                      if (globalState.devicesList.any((element) => (element.address == deviceParams['deviceId'] && element.isConnecting))) {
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
                            builder: (context) => GamePage(config: config)));
                  },
                  child: const Text("开始测评", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget constSpacer() => const Expanded(child: SizedBox());

  Future<Map> initCommonParamsDeviceId() async {
    final defaultParams = {
      'deviceId': "",
    };
    final params = await globalState.loadGameParams('common_params_deviceId', defaultParams);
    return params;
  }
}

// ================= 3. 游戏主逻辑 (The Game Engine) =================
class GamePage extends StatefulWidget {
  final DotProbeGameConfig config;
  const GamePage({super.key, required this.config});

  @override
  State<GamePage> createState() => _GamePageState();
}

enum GameState { fixation, stimulus, probe, feedback }

class _GamePageState extends State<GamePage> {
  GameState _state = GameState.fixation;
  late DotProbeDifficultyParams _currentParams;
  final List<TrialLog> _logs = [];

  Timer? _timer;
  DateTime? _probeStartTime;
  DateTime _gameStartTime = DateTime.now();
  int _completedTrials = 0;

  int _consecutiveWins = 0;
  int _consecutiveLosses = 0;
  final List<int> _levelHistory = [];

  String _leftWord = "";
  String _rightWord = "";
  int _threatPos = 0;
  int _probePos = 0;

  final List<String> _threatWords = ["痛苦", "失败", "死亡", "孤独", "窒息", "绝望", "焦虑"];
  final List<String> _neutralWords = ["桌子", "窗帘", "走路", "纸张", "金属", "日历", "电梯"];

  @override
  void initState() {
    super.initState();
    _currentParams = widget.config.startParams;
    // Fix: Add brace
    if (_currentParams.level == 0) {
      _levelHistory.add(0);
    } else {
      _levelHistory.add(_currentParams.level);
    }

    Future.delayed(const Duration(milliseconds: 500), _startTrial);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startTrial() {
    // Fix: Add brace
    if (_completedTrials >= widget.config.maxTrials) {
      _finishGame("完成预设题目数");
      return;
    }
    // Fix: Add brace
    if (DateTime.now().difference(_gameStartTime).inSeconds >=
        widget.config.maxDurationSeconds) {
      _finishGame("达到最长测评时间");
      return;
    }

    final rng = Random();
    String tWord = _threatWords[rng.nextInt(_threatWords.length)];
    String nWord = _neutralWords[rng.nextInt(_neutralWords.length)];
    _threatPos = rng.nextBool() ? -1 : 1;
    _probePos = rng.nextBool() ? -1 : 1;

    // Fix: Add brace
    if (_threatPos == -1) {
      _leftWord = tWord;
      _rightWord = nWord;
    } else {
      _leftWord = nWord;
      _rightWord = tWord;
    }

    setState(() => _state = GameState.fixation);
    _timer = Timer(const Duration(milliseconds: 500), () {
      setState(() => _state = GameState.stimulus);
      _timer = Timer(Duration(milliseconds: _currentParams.stimDuration), () {
        // Fix: Add brace
        if (mounted) {
          setState(() {
            _state = GameState.probe;
            _probeStartTime = DateTime.now();
          });
          _timer =
              Timer(Duration(milliseconds: _currentParams.responseWindow), () {
                // Fix: Add brace
                if (_state == GameState.probe) {
                  _handleInput(0);
                }
              });
        }
      });
    });
  }

  void _handleInput(int inputSide) {
    // Fix: Add brace
    if (_state != GameState.probe) return;
    _timer?.cancel();

    final rt = DateTime.now().difference(_probeStartTime!).inMilliseconds;
    bool isCorrect = false;

    // Fix: Add brace
    if (inputSide == _probePos) {
      isCorrect = true;
    }

    _logs.add(TrialLog(
      trialIndex: _completedTrials + 1,
      level: _currentParams.level,
      threatWord: _threatPos == -1 ? _leftWord : _rightWord,
      neutralWord: _threatPos == -1 ? _rightWord : _leftWord,
      threatPosition: _threatPos,
      probePosition: _probePos,
      reactionTime: inputSide == 0 ? _currentParams.responseWindow : rt,
      isCorrect: isCorrect,
    ));

    String? terminationReason;
    // Fix: Add brace
    if (widget.config.adaptiveEnabled) {
      terminationReason = _processAdaptiveLogic(isCorrect);
    }

    // Fix: Add brace
    if (terminationReason != null) {
      _finishGame(terminationReason);
    } else {
      _completedTrials++;
      setState(() => _state = GameState.feedback);
      _timer = Timer(const Duration(milliseconds: 200), _startTrial);
    }
  }

  String? _processAdaptiveLogic(bool isCorrect) {
    // Fix: Add brace
    if (_currentParams.level == 0) {
      return null;
    }

    if (isCorrect) {
      _consecutiveLosses = 0;
      _consecutiveWins++;
      // Fix: Add brace
      if (_consecutiveWins >= 3) {
        // Fix: Add brace
        if (_currentParams.level == 5) {
          return "在最高难度下表现依然完美 (Ceiling Effect)";
        }
        _changeLevel(1);
      }
    } else {
      _consecutiveWins = 0;
      _consecutiveLosses++;
      // Fix: Add brace
      if (_consecutiveLosses >= 1) {
        // Fix: Add brace
        if (_currentParams.level == 1) {
          // Fix: Add brace
          if (_consecutiveLosses >= 3) {
            return "在基础难度下无法完成任务";
          }
        } else {
          _changeLevel(-1);
        }
      }
    }

    // Fix: Add brace
    if (_levelHistory.length >= 5) {
      var last5 = _levelHistory.sublist(_levelHistory.length - 5);
      // Fix: Add brace
      if (last5[0] == last5[2] &&
          last5[2] == last5[4] &&
          last5[1] == last5[3] &&
          last5[0] != last5[1]) {
        return "难度震荡：能力处于当前等级区间 (Adaptive Stable)";
      }
    }
    return null;
  }

  void _changeLevel(int delta) {
    int newLevel = (_currentParams.level + delta).clamp(1, 5);
    // Fix: Add brace
    if (newLevel != _currentParams.level) {
      setState(() {
        _currentParams = DotProbeDifficultyParams.fromLevel(newLevel);
        _consecutiveWins = 0;
        _consecutiveLosses = 0;
        _levelHistory.add(newLevel);
      });
    }
  }

  Future<void> _finishGame(String reason) async {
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
              builder: (context) =>
                  ResultPage(logs: _logs, endReason: reason)));
    } else {
      showCommonDialog(
          context: context,
          onHomePressed: () async {
            context.go('/');
          });
    }
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(child: Scaffold(
      backgroundColor: AppStyle.bg,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text("Trial ${_completedTrials + 1} / ${widget.config.maxTrials}",
            style: const TextStyle(color: AppStyle.textSub, fontSize: 14)),
        centerTitle: true,
        actions: [
          TextButton(
              onPressed: () => _finishGame("用户主动退出"), child: const Text("退出"))
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildTag("Time: ${_currentParams.stimDuration}ms",
                      Colors.blueGrey),
                  if (widget.config.adaptiveEnabled &&
                      _currentParams.level > 0)
                    _buildTag(
                        "Level ${_currentParams.level}", AppStyle.primaryBlue),
                ],
              ),
            ),
            Expanded(
              child: Stack(
                alignment: Alignment.center,
                children: [
                  if (_state == GameState.fixation)
                    const Icon(Icons.add, size: 48, color: Colors.black54),
                  if (_state == GameState.stimulus)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _buildStimulusText(_leftWord),
                        _buildStimulusText(_rightWord),
                      ],
                    ),
                  if (_state == GameState.probe)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        SizedBox(
                          width: 100,
                          height: 100,
                          child: Center(
                            child: _probePos == -1 ? _buildProbeDot() : null,
                          ),
                        ),
                        SizedBox(
                          width: 100,
                          height: 100,
                          child: Center(
                            child: _probePos == 1 ? _buildProbeDot() : null,
                          ),
                        ),
                      ],
                    )
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 80,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: AppStyle.textMain,
                            elevation: 2),
                        onPressed: () => _handleInput(-1),
                        child: const Icon(Icons.arrow_back, size: 32),
                      ),
                    ),
                  ),
                  const SizedBox(width: 24),
                  Expanded(
                    child: SizedBox(
                      height: 80,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: AppStyle.textMain,
                            elevation: 2),
                        onPressed: () => _handleInput(1),
                        child: const Icon(Icons.arrow_forward, size: 32),
                      ),
                    ),
                  )
                ],
              ),
            )
          ],
        ),
      ),
    ), onWillPop: () async {
      return false;
    });
  }

  Widget _buildProbeDot() {
    return Container(
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        // Fix: withValues
          color: Colors.black.withOpacity(_currentParams.probeOpacity),
          shape: BoxShape.circle),
    );
  }

  Widget _buildStimulusText(String text) {
    return SizedBox(
      width: 100,
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: AppStyle.textMain),
      ),
    );
  }

  Widget _buildTag(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        // Fix: withValues
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(4)),
      child: Text(text,
          style: TextStyle(
              color: color, fontSize: 12, fontWeight: FontWeight.bold)),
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

// ================= 4. 结果报告页面 =================
class ResultPage extends StatelessWidget {
  final List<TrialLog> logs;
  final String endReason;

  const ResultPage({super.key, required this.logs, required this.endReason});

  @override
  Widget build(BuildContext context) {
    int correctCount = logs.where((l) => l.isCorrect).length;
    double accuracy = logs.isEmpty ? 0 : (correctCount / logs.length * 100);

    var correctLogs = logs.where((l) => l.isCorrect).toList();
    int avgRT = correctLogs.isEmpty
        ? 0
        : correctLogs.map((e) => e.reactionTime).reduce((a, b) => a + b) ~/
        correctLogs.length;

    var congLogs = correctLogs.where((l) => l.threatCongruent).toList();
    var incongLogs = correctLogs.where((l) => !l.threatCongruent).toList();

    int rtCong = congLogs.isEmpty
        ? 0
        : congLogs.map((e) => e.reactionTime).reduce((a, b) => a + b) ~/
        congLogs.length;
    int rtIncong = incongLogs.isEmpty
        ? 0
        : incongLogs.map((e) => e.reactionTime).reduce((a, b) => a + b) ~/
        incongLogs.length;
    int biasScore = rtIncong - rtCong;

    double rawScore = 0;
    for (var log in correctLogs) {
      if (log.reactionTime < 2000) {
        rawScore += (10 + log.difficultyWeight * 5) *
            (1 + (1000 - log.reactionTime) / 1000);
      }
    }

    return Scaffold(
      backgroundColor: AppStyle.bg,
      appBar: AppBar(
        title:
        const Text("测评报告", style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        automaticallyImplyLeading: false,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              width: double.infinity,
              decoration: BoxDecoration(
                  color: Colors.blueGrey[50],
                  borderRadius: BorderRadius.circular(8)),
              child: Row(
                children: [
                  const Icon(Icons.info_outline,
                      size: 16, color: Colors.blueGrey),
                  const SizedBox(width: 8),
                  Expanded(
                      child: Text("结束原因: $endReason",
                          style: const TextStyle(
                              fontSize: 12,
                              color: Colors.blueGrey,
                              fontWeight: FontWeight.bold))),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 32),
              decoration: AppStyle.cardDecoration.copyWith(
                gradient: const LinearGradient(
                    colors: [Color(0xFF0066CC), Color(0xFF00458B)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight),
                border: null,
              ),
              child: Column(
                children: [
                  const Text("加权能力评分",
                      style: TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                          letterSpacing: 1.2)),
                  Text(rawScore.toStringAsFixed(0),
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 56,
                          fontWeight: FontWeight.w900,
                          height: 1.2)),
                  Container(
                    padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(12)),
                    child: Text("Accuracy ${accuracy.toStringAsFixed(1)}%",
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold)),
                  )
                ],
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                    child: _buildStatItem("平均反应", "${avgRT}ms", Icons.timer)),
                const SizedBox(width: 12),
                Expanded(
                    child: _buildStatItem(
                        "偏向分数", "$biasScore", Icons.track_changes,
                        color:
                        biasScore > 0 ? AppStyle.warning : AppStyle.success,
                        subLabel: biasScore > 0 ? "警觉威胁" : "回避威胁")),
              ],
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: AppStyle.cardDecoration,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("难度自适应轨迹",
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppStyle.textMain)),
                  const SizedBox(height: 24),
                  SizedBox(
                    height: 150,
                    width: double.infinity,
                    child: CustomPaint(
                      painter: LevelChartPainter(logs: logs),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            _buildDataSummary(rtCong, rtIncong),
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
                child: const Text("返回主页"),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(String label, String val, IconData icon,
      {Color color = AppStyle.primaryBlue, String? subLabel}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppStyle.cardDecoration,
      child: Column(
        children: [
          Icon(icon, color: color),
          const SizedBox(height: 8),
          Text(val,
              style: TextStyle(
                  fontSize: 20, fontWeight: FontWeight.bold, color: color)),
          const SizedBox(height: 4),
          Text(label,
              style: const TextStyle(fontSize: 11, color: AppStyle.textSub)),
          if (subLabel != null)
            Text(subLabel,
                style: TextStyle(
                    fontSize: 10,
                    color:
                    // Fix: withValues
                    color.withOpacity(0.8),
                    fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildDataSummary(int rtCong, int rtIncong) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: AppStyle.cardDecoration,
      width: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("数据明细", style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          _row("一致性反应时 (威胁侧) ", "$rtCong ms"),
          const Divider(),
          _row("不一致反应时 (对侧) ", "$rtIncong ms"),
          const Divider(),
          _row("试次总数", "${logs.length}"),
        ],
      ),
    );
  }

  Widget _row(String k, String v) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(k,
              style:
              const TextStyle(fontSize: 13, color: AppStyle.textSub)),
          Text(v,
              style: const TextStyle(
                  fontSize: 13, fontWeight: FontWeight.bold)),
        ]),
  );
}

// 简单的折线图绘制器
class LevelChartPainter extends CustomPainter {
  final List<TrialLog> logs;
  LevelChartPainter({required this.logs});

  @override
  void paint(Canvas canvas, Size size) {
    if (logs.isEmpty) return;

    final paintLine = Paint()
      ..color = AppStyle.primaryBlue
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;

    final paintDot = Paint()
      ..color = AppStyle.primaryBlue
      ..style = PaintingStyle.fill;

    // 坐标系: Y轴 1-5 (Level)
    double stepX = size.width / (logs.length > 1 ? logs.length - 1 : 1);

    Path path = Path();
    for (int i = 0; i < logs.length; i++) {
      double x = i * stepX;
      // Y轴翻转，5在上面
      double y = size.height - ((logs[i].level / 5.5) * size.height);

      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }

      canvas.drawCircle(Offset(x, y), 4, paintDot);
    }
    canvas.drawPath(path, paintLine);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
