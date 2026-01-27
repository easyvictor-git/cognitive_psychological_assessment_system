import 'dart:async';
import 'dart:math';
import 'dart:ui'; // 用于在大脑中模糊图片
import 'package:epstudio_sdk_flutter/epstudio_sdk_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../Colors/app_style.dart';
import '../Routers/router.dart';
import '../States/global_state.dart';
import '../Widget/commom_tip.dart';

// ==========================================
// 1. 全局配置与数据模型
// ==========================================

/// 情绪枚举
enum EmotionType { happy, sad, angry, surprised }

/// 情绪配置：增加了 emojiPool，让每次出现的脸都不太一样
class EmotionConfig {
  final String label;
  final List<String> emojiPool; // 表情池，包含多种变体
  final Color themeColor; // 仅用于报告页面的图标颜色，不在测试中作为提示

  const EmotionConfig(this.label, this.emojiPool, this.themeColor);
}

final Map<EmotionType, EmotionConfig> emotionMap = {
  EmotionType.happy: const EmotionConfig(
      "快乐",
      ["😀", "😃", "😄", "😁", "😆", "😊", "🥰", "😉"],
      Colors.amber
  ),
  EmotionType.sad: const EmotionConfig(
      "悲伤",
      ["☹️", "🙁", "😢", "😭", "😞", "😟", "😣", "🥺"],
      Colors.blueGrey
  ),
  EmotionType.angry: const EmotionConfig(
      "愤怒",
      ["😠", "😡", "🤬", "😤", "👿", "😒", "💢"],
      Colors.redAccent
  ),
  EmotionType.surprised: const EmotionConfig(
      "惊讶",
      ["😮", "😯", "😲", "😳", "🤯", "😱", "😦"],
      Colors.purpleAccent
  ),
};

/// 游戏配置数据
class AppConfig {
  int maxDuration; // 秒
  int maxTrials; // 题数
  bool isAdaptive; // 是否自适应

  // 难度参数
  int startLevel; // 1-5
  double difficultyFactor; // 0.0 - 1.0 (难度的综合系数, 0最简单, 1最难)

  AppConfig({
    this.maxDuration = 120,
    this.maxTrials = 20,
    this.isAdaptive = true,
    this.startLevel = 3,
    this.difficultyFactor = 0.5,
  });
}

/// 单次测试记录
class TrialLog {
  final int index;
  final EmotionType target;
  final String stimulusUsed; // 记录具体用了哪个emoji
  final EmotionType? answer;
  final bool isCorrect;
  final int levelAtTrial;
  final double blurAmount;
  final int exposureTime;
  final int score;

  TrialLog({
    required this.index,
    required this.target,
    required this.stimulusUsed,
    this.answer,
    required this.isCorrect,
    required this.levelAtTrial,
    required this.blurAmount,
    required this.exposureTime,
    required this.score,
  });
}

class FertPage extends StatelessWidget {
  const FertPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const ConfigPage();
  }
}

// ==========================================
// 2. 配置页面 (ConfigPage)
// ==========================================

class ConfigPage extends StatefulWidget {
  const ConfigPage({super.key});

  @override
  State<ConfigPage> createState() => _ConfigPageState();
}

class _ConfigPageState extends State<ConfigPage> {
  final AppConfig _config = AppConfig();
  bool _usePresetLevel = true;

  // 难度等级映射表
  // Level: {blur: 高斯模糊值(0-10), time: 毫秒, opacity: 透明度(0.1-1.0)}
  final Map<int, Map<String, dynamic>> _levelPresets = {
    1: {'blur': 0.0, 'time': 2500, 'opacity': 1.0}, // 极其清晰
    2: {'blur': 2.0, 'time': 1500, 'opacity': 0.9},
    3: {'blur': 4.0, 'time': 1000, 'opacity': 0.8}, // 正常
    4: {'blur': 7.0, 'time': 600, 'opacity': 0.6},
    5: {'blur': 10.0, 'time': 300, 'opacity': 0.4}, // 极限微表情
  };

  @override
  void initState() {
    super.initState();
    _initFertParams();
  }

  /// 初始化 FERT 游戏参数
  Future<void> _initFertParams() async {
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
      'isAdaptive': globalParams['enableAutoProgression'] as bool? ?? true,
      'startLevel': 3,
      'difficultyFactor': 0.5,
      'usePresetLevel': true,
    };

    final gameParams = await globalState.loadGameParams('fert', defaultParams);

    setState(() {
      _config.maxDuration = gameParams['maxDuration'] as int? ?? (globalParams['maxGameTimeSec'] as int? ?? 120);
      _config.maxTrials = gameParams['maxTrials'] as int? ?? (globalParams['maxGameTrials'] as int? ?? 20);
      _config.isAdaptive = gameParams['isAdaptive'] as bool? ?? (globalParams['enableAutoProgression'] as bool? ?? false);
      _config.startLevel = gameParams['startLevel'] as int? ?? 3;
      _config.difficultyFactor = (gameParams['difficultyFactor'] as num?)?.toDouble() ?? 0.5;
      _usePresetLevel = gameParams['usePresetLevel'] as bool? ?? true;

      if (_usePresetLevel) {
        _config.difficultyFactor = (_config.startLevel - 1) / 4.0;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    bool fromSetting = context.select((GlobalState gs) => gs.fromSetting);
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      // appBar: AppBar(
      //   backgroundColor: Colors.transparent,
      //   elevation: 0,
      //   centerTitle: true,
      //   title: Text(fromSetting ? "情绪识别 任务配置" : "情绪识别 任务", style: TextStyle(color: AppStyle.textMain, fontWeight: FontWeight.bold)),
      // ),
      body: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 800),
          padding: const EdgeInsets.all(24),
          child: ListView(
            children: [
              // 信息卡片
              Container(
                padding: const EdgeInsets.all(24),
                decoration: AppStyle.cardDecoration,
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: Colors.pink[50], borderRadius: BorderRadius.circular(12)),
                      child: const Icon(Icons.face, color: Colors.pink, size: 32),
                    ),
                    const SizedBox(width: 16),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text("情绪识别测试", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                          SizedBox(height: 4),
                          Text("考察微表情识别能力与情绪感知能力。\n" +
                              "请观察屏幕上闪现的面部表情，判断其情绪类型。\n" +
                              "支持不同难度等级，可根据表现动态调整模糊程度和显示时间。",
                              style: TextStyle(color: AppStyle.textSub, fontSize: 13, height: 1.4)),
                        ],
                      ),
                    )
                  ],
                ),
              ),
              const SizedBox(height: 32),
              _buildSectionTitle("基础设置"),

              _buildCard([
                _buildSliderRow("测评最长时长", "${_config.maxDuration}秒", _config.maxDuration.toDouble(), 30, 300, (v) {
                  setState(() => _config.maxDuration = v.toInt());
                }),
                const Divider(),
                _buildSliderRow("测评题目数量", "${_config.maxTrials}题", _config.maxTrials.toDouble(), 1, 200, (v) {
                  setState(() => _config.maxTrials = v.toInt());
                }),
              ]),

              const SizedBox(height: 24),
              _buildSectionTitle("难度模式"),
              _buildCard([
                SwitchListTile(
                  title: const Text("自适应难度模式 (Adaptive Mode)", style: TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(_config.isAdaptive
                      ? "启用：系统将根据表现自动调整表情的模糊程度和显示时间。"
                      : "关闭：难度固定，仅在线性进阶时调整。"),
                  value: _config.isAdaptive,
                  activeColor: AppStyle.primaryBlue,
                  onChanged: (v) => setState(() => _config.isAdaptive = v),
                ),
              ]),

              const SizedBox(height: 24),
              _buildSectionTitle("起始难度配置"),
              _buildCard([
                // 1. 等级选择器
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Radio<bool>(
                            value: true,
                            groupValue: _usePresetLevel,
                            activeColor: AppStyle.primaryBlue,
                            onChanged: (v) => setState(() {
                              _usePresetLevel = true;
                              _config.difficultyFactor = (_config.startLevel - 1) / 4.0;
                            }),
                          ),
                          const Text("使用预设等级", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        ],
                      ),
                      if (_usePresetLevel)
                        Slider(
                          value: _config.startLevel.toDouble(),
                          min: 1, max: 5, divisions: 4,
                          label: "Lv.${_config.startLevel}",
                          activeColor: AppStyle.primaryBlue,
                          onChanged: (v) {
                            setState(() {
                              _config.startLevel = v.toInt();
                              _config.difficultyFactor = (_config.startLevel - 1) / 4.0;
                            });
                          },
                        ),
                      if (_usePresetLevel)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Text(
                            _getLevelDesc(_config.startLevel),
                            style: TextStyle(color: Colors.grey[600], fontSize: 13),
                          ),
                        ),
                    ],
                  ),
                ),

                const Divider(),

                // 2. 自定义参数
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Radio<bool>(
                          value: false,
                          groupValue: _usePresetLevel,
                          activeColor: AppStyle.primaryBlue,
                          onChanged: (v) => setState(() => _usePresetLevel = false),
                        ),
                        const Text("自定义难度系数", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      ],
                    ),
                    Opacity(
                      opacity: _usePresetLevel ? 0.5 : 1.0,
                      child: IgnorePointer(
                        ignoring: _usePresetLevel,
                        child: Column(
                          children: [
                            _buildSliderRow("综合难度 (0=最易, 1=最难)", "${(_config.difficultyFactor*100).toInt()}%", _config.difficultyFactor, 0.0, 1.0, (v) {
                              setState(() => _config.difficultyFactor = v);
                            }),
                            const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 16),
                              child: Text("将同时影响表情的模糊度、透明度和闪现时间。", style: TextStyle(fontSize: 12, color: Colors.grey)),
                            )
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ]),

              const SizedBox(height: 32),
              SizedBox(
                height: 56,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppStyle.primaryBlue,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 2,
                  ),
                  onPressed: () {
                    if (fromSetting) {
                      globalState.saveGameParams("fert", {
                        "maxDuration": _config.maxDuration,
                        "maxTrials": _config.maxTrials,
                        "isAdaptive": _config.isAdaptive,
                        "startLevel": _config.startLevel,
                        "difficultyFactor": _config.difficultyFactor,
                        "usePresetLevel": _usePresetLevel,
                      });
                    } else {
                      Navigator.push(context, MaterialPageRoute(builder: (_) => FertInstructionPage(config: _config)));
                    }
                  },
                  child: Text(fromSetting ? "保存" : "下一步：查看说明", style: const TextStyle(fontSize: 18, color: Colors.white)),
                ),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  String _getLevelDesc(int level) {
    var p = _levelPresets[level]!;
    return "等级 $level：模糊度 ${p['blur']} | 时长 ${p['time']}ms";
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 8, bottom: 8),
      child: Text(title, style: const TextStyle(fontSize: 14, color: Colors.grey, fontWeight: FontWeight.bold)),
    );
  }

  Widget _buildCard(List<Widget> children) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
    );
  }

  Widget _buildSliderRow(String label, String valueLabel, double value, double min, double max, Function(double) onChanged) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(fontSize: 15)),
            Text(valueLabel, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppStyle.primaryBlue)),
          ],
        ),
        Slider(
          value: value, min: min, max: max,
          activeColor: AppStyle.primaryBlue,
          onChanged: onChanged,
        ),
      ],
    );
  }
}

// ==========================================
// 3. 说明页面 (FertInstructionPage)
// ==========================================

class FertInstructionPage extends StatelessWidget {
  final AppConfig config;
  const FertInstructionPage({super.key, required this.config});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 700),
          padding: const EdgeInsets.all(40),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 120, height: 120,
                decoration: BoxDecoration(color: AppStyle.secondaryBlue, borderRadius: BorderRadius.circular(60)),
                child: Icon(Icons.face, size: 60, color: Colors.purple[300]),
              ),
              const SizedBox(height: 32),
              const Text("任务说明: 情绪识别", style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
              const SizedBox(height: 24),
              const Text(
                "本次测试中，屏幕中央会闪现不同样子的“脸”。\n\n"
                    "请忽略它们的颜色，仔细观察五官特征，判断其表达的情绪（快乐、悲伤、愤怒或惊讶），并点击下方对应的文字。\n\n"
                    "随着难度增加，脸部会变得**模糊**且消失得更快，请根据直觉作答。",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, height: 1.6, color: Colors.black87),
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppStyle.primaryBlue,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 10,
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
                    Navigator.push(context, MaterialPageRoute(builder: (_) => GameEnginePage(config: config)));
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

  Future<Map> initCommonParamsDeviceId() async {
    final defaultParams = {
      'deviceId': "",
    };
    final params = await globalState.loadGameParams('common_params_deviceId', defaultParams);
    return params;
  }

}

// ==========================================
// 4. 游戏引擎 (GameEnginePage)
// ==========================================

class GameEnginePage extends StatefulWidget {
  final AppConfig config;
  const GameEnginePage({super.key, required this.config});

  @override
  State<GameEnginePage> createState() => _GameEnginePageState();
}

class _GameEnginePageState extends State<GameEnginePage> {
  // 状态
  int _secondsLeft = 0;
  int _trialsCompleted = 0;
  List<TrialLog> _logs = [];
  Timer? _mainTimer;
  Timer? _exposureTimer;

  // 难度状态
  double _currentDifficulty = 0.5; // 0.0 - 1.0 连续变量
  late int _currentLevelDisplay; // 仅用于显示Lv.X

  // 自适应逻辑
  List<int> _recentCorrectness = [];
  final List<int> _trendHistory = []; // -1=降, 1=升

  // 题目
  EmotionType? _currentStimulus;
  String _currentEmojiString = ""; // 本次具体显示的emoji
  bool _isStimulusVisible = false;
  bool _isIntermission = false;

  @override
  void initState() {
    super.initState();
    _secondsLeft = widget.config.maxDuration;
    _currentDifficulty = widget.config.difficultyFactor;
    _updateDisplayLevel();

    _startMainTimer();
    _nextTrial();
  }

  void _updateDisplayLevel() {
    _currentLevelDisplay = (_currentDifficulty * 4).round() + 1;
  }

  // 根据难度系数计算具体参数
  Map<String, dynamic> get _currentParams {
    // 线性插值计算参数
    // Blur: 0.0 -> 12.0
    double blur = 0.0 + (_currentDifficulty * 12.0);
    // Time: 2500 -> 200
    int time = (2500 - (_currentDifficulty * 2300)).toInt();
    // Opacity: 1.0 -> 0.3
    double opacity = 1.0 - (_currentDifficulty * 0.7);

    return {'blur': blur, 'time': time, 'opacity': opacity};
  }

  void _startMainTimer() {
    _mainTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsLeft <= 0) {
        _finishGame("时间耗尽");
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  void _nextTrial() {
    if (_trialsCompleted >= widget.config.maxTrials) {
      _finishGame("已完成所有题目");
      return;
    }

    setState(() {
      _isIntermission = false;
      // 1. 随机类别
      _currentStimulus = EmotionType.values[Random().nextInt(EmotionType.values.length)];
      // 2. 从该类别的池子中随机捞一个 Emoji
      var pool = emotionMap[_currentStimulus]!.emojiPool;
      _currentEmojiString = pool[Random().nextInt(pool.length)];

      _isStimulusVisible = true;
    });

    // 获取当前难度参数
    int showTime = _currentParams['time'];

    _exposureTimer?.cancel();
    _exposureTimer = Timer(Duration(milliseconds: showTime), () {
      if (mounted) {
        setState(() {
          _isStimulusVisible = false;
        });
      }
    });
  }

  void _handleAnswer(EmotionType answer) {
    _exposureTimer?.cancel();
    bool isCorrect = answer == _currentStimulus;

    // 记录
    var params = _currentParams;
    // 分数计算：基准10分，难度越高加成越高
    int difficultBonus = (_currentDifficulty * 20).toInt();
    int score = isCorrect ? (10 + difficultBonus) : 0;

    _logs.add(TrialLog(
      index: _trialsCompleted + 1,
      target: _currentStimulus!,
      stimulusUsed: _currentEmojiString,
      answer: answer,
      isCorrect: isCorrect,
      levelAtTrial: _currentLevelDisplay,
      blurAmount: params['blur'],
      exposureTime: params['time'],
      score: score,
    ));

    _trialsCompleted++;
    _recentCorrectness.add(isCorrect ? 1 : 0);

    // 调整难度
    String? exitReason = _processAdaptiveLogic(isCorrect);

    if (exitReason != null) {
      _finishGame(exitReason);
      return;
    }

    // 间隔动画
    setState(() {
      _isIntermission = true;
      _isStimulusVisible = false;
    });

    Future.delayed(const Duration(milliseconds: 600), () {
      if (mounted) _nextTrial();
    });
  }

  // 核心自适应逻辑 (Difficulty Factor 浮点数平滑调整)
  String? _processAdaptiveLogic(bool isCorrect) {
    if (!widget.config.isAdaptive) {
      // 普通模式：表现好微调
      if (isCorrect && _recentCorrectness.length >= 2 && _recentCorrectness.last == 1) {
        // 稍微增加难度
      }
      return null;
    }

    double change = 0.0;
    int trend = 0;

    // 阶梯算法：错1题降级(幅度大)，连续对2题升级(幅度小) - 模拟心理物理学阶梯
    if (!isCorrect) {
      change = -0.15; // 惩罚大一点，快速回退到舒适区
      trend = -1;
      _recentCorrectness.clear();
    } else {
      // 检查是否连续对2次
      if (_recentCorrectness.length >= 2 &&
          _recentCorrectness[_recentCorrectness.length-1]==1 &&
          _recentCorrectness[_recentCorrectness.length-2]==1) {
        change = 0.1; // 缓慢爬升
        trend = 1;
        _recentCorrectness.clear();
      }
    }

    if (trend != 0) _trendHistory.add(trend);

    // 震荡检测：如果在高低之间反复横跳 (如 +1, -1, +1, -1)
    if (_trendHistory.length >= 6) {
      var tail = _trendHistory.sublist(_trendHistory.length - 4);
      bool osc = (tail[0] != tail[1] && tail[1] != tail[2] && tail[2] != tail[3]);
      if (osc) return "检测到能力阈值震荡 (测试完成)";
    }

    // 应用变化
    if (change != 0) {
      setState(() {
        _currentDifficulty += change;
        // Clamp 0.0 - 1.0
        if (_currentDifficulty > 1.0) _currentDifficulty = 1.0;
        if (_currentDifficulty < 0.0) _currentDifficulty = 0.0;
        _updateDisplayLevel();
      });
    }

    // 触顶/触底检测
    if (_currentDifficulty == 0.0 && change < 0) return "已达最低难度 (地板效应)";
    if (_currentDifficulty == 1.0 && change > 0) return "已达最高难度 (天花板效应)";

    return null;
  }

  Future<void> _finishGame(String reason) async {
    _mainTimer?.cancel();
    _exposureTimer?.cancel();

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
              builder: (_) => ReportPage(
                  logs: _logs, endReason: reason, config: widget.config)));
    } else {
      showCommonDialog(
          context: context,
          onHomePressed: () async {
            context.go('/');
          });
    }
  }

  @override
  void dispose() {
    _mainTimer?.cancel();
    _exposureTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isLandscape = size.width > size.height;

    var params = _currentParams;

    return WillPopScope(
        child: Scaffold(
          appBar: AppBar(
            title: Text("剩余时间: ${_secondsLeft}s"),
            centerTitle: true,
            leading: IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => _finishGame("用户主动退出")),
            actions: [
              Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Center(
                      child: Text(
                          "题目: $_trialsCompleted/${widget.config.maxTrials}")))
            ],
          ),
          body: Stack(
            children: [
              // 调试信息 (正式版可隐藏)
              Positioned(
                top: 10,
                right: 10,
                child: Opacity(
                  opacity: 0.3,
                  child: Text(
                      "Diff:${_currentDifficulty.toStringAsFixed(2)} | Blur:${params['blur'].toStringAsFixed(1)} | Time:${params['time']}ms",
                      style: const TextStyle(fontSize: 10)),
                ),
              ),

              // 1. 刺激展示区
              Center(
                child: _isIntermission
                    ? const SizedBox(
                        width: 40,
                        height: 40,
                        child: CircularProgressIndicator(
                            strokeWidth: 3, color: AppStyle.primaryBlue))
                    : _buildStimulusDisplay(params),
              ),

              // 2. 纯文字选项区域
              Positioned(
                bottom: 40,
                left: 0,
                right: 0,
                child: Center(
                  child: Container(
                    constraints:
                        BoxConstraints(maxWidth: isLandscape ? 800 : 500),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: EmotionType.values
                          .map((e) => _buildOptionTextBtn(e))
                          .toList(),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        onWillPop: () async {
          return false;
        });
  }

  Widget _buildStimulusDisplay(Map<String, dynamic> params) {
    if (!_isStimulusVisible) {
      // 掩蔽 (Backward Masking)
      return Container(
        width: 250, height: 250,
        decoration: BoxDecoration(color: Colors.grey[100], shape: BoxShape.circle),
        child: const Center(
            child: Icon(Icons.grid_4x4, color: Colors.black12, size: 80)
        ),
      );
    }

    // 核心：使用 ImageFilter.blur 来实现“模糊/看不清”的效果
    return ClipRRect(
      borderRadius: BorderRadius.circular(20), // 稍微留点圆角，但不像圆形那么死板
      child: ImageFiltered(
        imageFilter: ImageFilter.blur(
            sigmaX: params['blur'],
            sigmaY: params['blur']
        ),
        child: AnimatedOpacity(
          opacity: params['opacity'],
          duration: const Duration(milliseconds: 100),
          child: Container(
            width: 280, height: 280,
            decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.grey[200]!),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 20)]
            ),
            child: Center(
              // 显示 Emoji 文本
              child: Text(
                _currentEmojiString,
                style: const TextStyle(fontSize: 140), // 巨大字体
              ),
            ),
          ),
        ),
      ),
    );
  }

  // 修改后的按钮：纯文字
  Widget _buildOptionTextBtn(EmotionType type) {
    final cfg = emotionMap[type]!;
    // 按钮颜色设为中性，不给提示
    const btnColor = AppStyle.primaryBlue;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: _isIntermission ? null : () => _handleAnswer(type),
          borderRadius: BorderRadius.circular(16),
          child: Container(
            width: 85, height: 85,
            decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                    color: _isIntermission ? Colors.grey[200]! : btnColor.withOpacity(0.3),
                    width: 2
                ),
                boxShadow: [
                  BoxShadow(color: btnColor.withOpacity(0.05), blurRadius: 6, offset: const Offset(0, 3))
                ]
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // 强制只显示文字
                Text(
                  cfg.label,
                  style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                      color: _isIntermission ? Colors.grey[300] : Colors.black87
                  ),
                ),
              ],
            ),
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

// ==========================================
// 5. 结果报告页面 (ReportPage)
// ==========================================

class ReportPage extends StatelessWidget {
  final List<TrialLog> logs;
  final String endReason;
  final AppConfig config;

  const ReportPage({super.key, required this.logs, required this.endReason, required this.config});

  @override
  Widget build(BuildContext context) {
    int totalScore = logs.fold(0, (sum, item) => sum + item.score);
    int correctCount = logs.where((l) => l.isCorrect).length;
    double accuracy = logs.isEmpty ? 0 : (correctCount / logs.length * 100);

    // 计算平均模糊容忍度 (仅看作对的题目)
    var correctLogs = logs.where((l) => l.isCorrect);
    double avgMaxBlur = correctLogs.isEmpty ? 0 :
    (correctLogs.map((e) => e.blurAmount).reduce((a, b) => a + b) / correctLogs.length);

    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: AppBar(
        title: const Text("测评报告"),
        backgroundColor: Colors.white,
        automaticallyImplyLeading: false,
      ),
      body: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 900),
          padding: const EdgeInsets.all(24),
          child: ListView(
            children: [
              // 1. 总分卡片
              Container(
                padding: const EdgeInsets.all(32),
                decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFF0066CC), Color(0xFF00BBCC)]),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(color: AppStyle.primaryBlue.withOpacity(0.3), blurRadius: 15, offset: const Offset(0, 8))
                    ]
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text("综合得分", style: TextStyle(color: Colors.white70, fontSize: 16)),
                        Text("$totalScore", style: const TextStyle(color: Colors.white, fontSize: 48, fontWeight: FontWeight.bold)),
                        Container(
                          margin: const EdgeInsets.only(top: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(10)),
                          child: Text(endReason, style: const TextStyle(color: Colors.white, fontSize: 11)),
                        )
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        _startStatItem("准确率 (ACC)", "${accuracy.toStringAsFixed(1)}%", Colors.white),
                        const SizedBox(height: 12),
                        _startStatItem("平均模糊耐受度", avgMaxBlur.toStringAsFixed(1), Colors.white70),
                      ],
                    )
                  ],
                ),
              ),

              const SizedBox(height: 24),
              const Text("答题表现与难度调整", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),

              // 2. 统计图
              Container(
                height: 180,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: logs.map((log) {
                    // 高度代表模糊度(难度)
                    double h = (log.blurAmount / 12.0).clamp(0.1, 1.0);
                    return Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Container(
                            height: 120 * h,
                            margin: const EdgeInsets.symmetric(horizontal: 2),
                            decoration: BoxDecoration(
                                color: log.isCorrect ? const Color(0xFF4CAF50) : const Color(0xFFEF5350),
                                borderRadius: BorderRadius.circular(4)
                            ),
                          ),
                          const SizedBox(height: 4),
                          // 如果作对的难度很高，显示一个星星
                          if (log.isCorrect && log.blurAmount > 6.0)
                            const Icon(Icons.star, size: 8, color: Colors.amber),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(top: 8, left: 8),
                child: Text("图例：柱状高度代表题目模糊度（越模糊越难）。绿色=答对，红色=答错。", style: TextStyle(fontSize: 12, color: Colors.grey)),
              ),

              const SizedBox(height: 24),
              // 3. 错题详情
              const Text("详细记录", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              if (logs.isEmpty) const Text("无记录"),

              ...logs.map((log) {
                if (log.isCorrect) return const SizedBox.shrink(); // 只看错题
                return Card(
                  margin: const EdgeInsets.only(top: 8),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      side: BorderSide(color: Colors.grey[200]!),
                      borderRadius: BorderRadius.circular(12)
                  ),
                  child: ListTile(
                    leading: Text(log.stimulusUsed, style: const TextStyle(fontSize: 24)), // 显示当时具体的emoji
                    title: Text(
                      "正确: ${emotionMap[log.target]!.label}",
                      style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green),
                    ),
                    subtitle: Text("你选了: ${log.answer == null ? '未选' : emotionMap[log.answer]!.label} (模糊度:${log.blurAmount.toStringAsFixed(1)})"),
                    trailing: const Icon(Icons.close, color: Colors.red),
                  ),
                );
              }).toList(),

              if (logs.where((e)=>!e.isCorrect).isEmpty)
                const Padding(padding: EdgeInsets.all(16), child: Text("完美表现！所有题目均回答正确。", style: TextStyle(color: Colors.grey))),

              const SizedBox(height: 40),
              SizedBox(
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
                    child: const Text("返回主页")
                ),
              )
            ],
          ),
        ),
      ),
    );
  }

  Widget _startStatItem(String label, String value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color)),
        Text(label, style: TextStyle(fontSize: 11, color: color.withOpacity(0.8))),
      ],
    );
  }
}
