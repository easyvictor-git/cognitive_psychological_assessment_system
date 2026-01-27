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

class IgtPage extends StatelessWidget {
  const IgtPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const ConfigPage();
  }
}

// ==========================================
// 2. 数据模型
// ==========================================

// 难度级别预设
class DifficultyPreset {
  final int level;
  final String label;
  // 难度核心参数：陷阱有多隐蔽 (1.0 = 非常隐蔽/难, 3.0 = 非常明显/易)
  // 这里我们用“惩罚倍率”来控制，倍率越高，坏牌越明显
  final double penaltyClarity;

  const DifficultyPreset(this.level, this.label, this.penaltyClarity);
}

final List<DifficultyPreset> kPresets = [
  const DifficultyPreset(1, "Level 1: 入门 (黑白分明)", 4.0), // 坏牌惩罚极大，容易识别
  const DifficultyPreset(2, "Level 2: 简单 (明显陷阱)", 3.0),
  const DifficultyPreset(3, "Level 3: 普通 (标准IGT)", 2.0),
  const DifficultyPreset(4, "Level 4: 困难 (模糊边界)", 1.5),
  const DifficultyPreset(5, "Level 5: 专家 (极难分辨)", 1.1), // 坏牌只比好牌稍微差一点点
];

// 单次点击记录
class TrialLog {
  final int trialIndex;
  final String deckId; // A, B (Bad) or C, D (Good)
  final bool isBadDeck; // 是否选择了坏牌组
  final int rScore; // 资金变动量
  final int currentMoney;
  final int difficultyLevel; // 当时的难度等级

  TrialLog(this.trialIndex, this.deckId, this.isBadDeck, this.rScore, this.currentMoney, this.difficultyLevel);
}

// 游戏配置传输对象
class IgtGameConfig {
  final int maxDuration;
  final int maxTrials;
  final bool isAdaptive;
  final double startPenaltyClarity; // 对应难度参数
  final int startLevelDisplay; // 仅用于显示初始Level，如果是自定义则为-1

  IgtGameConfig({
    required this.maxDuration,
    required this.maxTrials,
    required this.isAdaptive,
    required this.startPenaltyClarity,
    required this.startLevelDisplay,
  });
}

// ==========================================
// 3. 配置页面 (ConfigPage)
// ==========================================

class ConfigPage extends StatefulWidget {
  const ConfigPage({super.key});

  @override
  State<ConfigPage> createState() => _ConfigPageState();
}

class _ConfigPageState extends State<ConfigPage> {
  double _maxDuration = 120; // 秒
  double _maxTrials = 50;
  bool _useAdaptive = true;

  // 互斥逻辑状态
  int? _selectedPresetIndex = 2; // 默认 Level 3
  double _customClarity = 2.0; // 对应 Level 3 的参数

  @override
  void initState() {
    super.initState();
    _initIgtParams();
  }

  /// 初始化 IGT 参数（从本地存储获取，如无则使用默认值）
  Future<void> _initIgtParams() async {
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
      'useAdaptive': globalParams['enableAutoProgression'] as bool? ?? true,
      'selectedPresetIndex': 2, // Level 3
      'customClarity': 2.0,
    };

    final gameParams = await globalState.loadGameParams('igt', defaultParams);

    setState(() {
      _maxDuration = (gameParams['maxDuration'] as num?)?.toDouble() ?? (globalParams['maxGameTimeSec'] as int? ?? 120).toDouble();
      _maxTrials = (gameParams['maxTrials'] as num?)?.toDouble() ?? (globalParams['maxGameTrials'] as int? ?? 20).toDouble();
      _useAdaptive = gameParams['useAdaptive'] as bool? ?? (globalParams['enableAutoProgression'] as bool? ?? false);

      // 处理预设索引：-1 表示自定义
      int? savedIdx = gameParams['selectedPresetIndex'] as int?;
      _selectedPresetIndex = (savedIdx == -1) ? null : (savedIdx ?? 2);

      _customClarity = (gameParams['customClarity'] as num?)?.toDouble() ?? 2.0;

      // 如果有预设索引，按预设覆盖自定义值
      if (_selectedPresetIndex != null &&
          _selectedPresetIndex! >= 0 &&
          _selectedPresetIndex! < kPresets.length) {
        _customClarity = kPresets[_selectedPresetIndex!].penaltyClarity;
      }
    });
  }

  void _onPresetChanged(int? index) {
    if (index == null) return;
    setState(() {
      _selectedPresetIndex = index;
      _customClarity = kPresets[index].penaltyClarity;
    });
  }

  void _onCustomParamChanged(double val) {
    setState(() {
      _customClarity = val;
      _selectedPresetIndex = null; // 切断预设关联，变为自定义
    });
  }

  @override
  Widget build(BuildContext context) {
    bool fromSetting = context.select((GlobalState globalState) => globalState.fromSetting);

    return Scaffold(
      // appBar: AppBar(
      //   backgroundColor: Colors.transparent,
      //   elevation: 0,
      //   centerTitle: true,
      //   title: Text(fromSetting ? "IGT 决策 任务配置" : "IGT 决策 任务", style: TextStyle(color: AppStyle.textMain, fontWeight: FontWeight.bold)),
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
                    decoration: BoxDecoration(color: Colors.orange[50], borderRadius: BorderRadius.circular(12)),
                    child: const Icon(Icons.casino, color: Colors.orange, size: 32),
                  ),
                  const SizedBox(width: 16),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("爱荷华赌博任务", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        SizedBox(height: 4),
                        Text("考察风险决策与冲动控制能力。\n" +
                            "请从四副牌中选择卡片，每副牌有不同的奖惩概率。\n" +
                            "目标是在有限的尝试中获得最大收益，学习规避高风险选择。",
                            style: TextStyle(color: AppStyle.textSub, fontSize: 13, height: 1.4)),
                      ],
                    ),
                  )
                ],
              ),
            ),
            const SizedBox(height: 32),
            _buildSectionHeader("基本限制"),
            _buildSliderItem("测评时长", _maxDuration, 60, 300, "秒", (v) => setState(() => _maxDuration = v)),
            _buildSliderItem("题目数量", _maxTrials, 1, 200, "次", (v) => setState(() => _maxTrials = v)),

            const SizedBox(height: 24),
            _buildSectionHeader("自适应模式"),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text("开启自适应难度调节"),
              subtitle: const Text("根据表现自动升降级，检测能力边界"),
              activeColor: AppStyle.primaryBlue,
              value: _useAdaptive,
              onChanged: (v) => setState(() => _useAdaptive = v),
            ),

            const SizedBox(height: 24),
            _buildSectionHeader("起始难度设置"),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<int>(
                  isExpanded: true,
                  value: _selectedPresetIndex,
                  hint: const Text("自定义参数模式"),
                  items: List.generate(kPresets.length, (index) {
                    return DropdownMenuItem(
                      value: index,
                      child: Text(kPresets[index].label),
                    );
                  }),
                  onChanged: _onPresetChanged,
                ),
              ),
            ),

            const SizedBox(height: 16),
            const Text("陷阱明显度 (数值越小越难分辨)", style: TextStyle(fontSize: 12, color: Colors.grey)),
            Row(
              children: [
                const Text("隐蔽(难)", style: TextStyle(fontSize: 10, color: Colors.grey)),
                Expanded(
                  child: Slider(
                    value: _customClarity,
                    min: 1.0,
                    max: 5.0,
                    divisions: 40,
                    activeColor: _selectedPresetIndex == null ? AppStyle.primaryBlue : Colors.grey,
                    label: _customClarity.toStringAsFixed(1),
                    onChanged: _onCustomParamChanged,
                  ),
                ),
                const Text("明显(易)", style: TextStyle(fontSize: 10, color: Colors.grey)),
              ],
            ),

            const SizedBox(height: 48),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppStyle.primaryBlue,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () {
                  if (fromSetting) {
                    globalState.saveGameParams("igt", {
                      "maxDuration": _maxDuration.toInt(),
                      "maxTrials": _maxTrials.toInt(),
                      "useAdaptive": _useAdaptive,
                      "selectedPresetIndex": _selectedPresetIndex ?? -1, // null 保存为 -1 表示自定义
                      "customClarity": _customClarity,
                    });
                  } else {
                    final config = IgtGameConfig(
                      maxDuration: _maxDuration.toInt(),
                      maxTrials: _maxTrials.toInt(),
                      isAdaptive: _useAdaptive,
                      startPenaltyClarity: _customClarity,
                      startLevelDisplay: _selectedPresetIndex != null ? kPresets[_selectedPresetIndex!].level : -1,
                    );
                    Navigator.push(context, MaterialPageRoute(builder: (_) => InstructionPage(config: config)));
                  }
                },
                child: Text(fromSetting ? "保存" : "下一步", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF2B2D42))),
    );
  }

  Widget _buildSliderItem(String label, double val, double min, double max, String unit, Function(double) onChanged) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(color: Colors.black87)),
            Text("${val.toInt()} $unit", style: const TextStyle(fontWeight: FontWeight.bold, color: AppStyle.primaryBlue)),
          ],
        ),
        Slider(
          value: val, min: min, max: max, divisions: (max - min) ~/ 5,
          activeColor: AppStyle.primaryBlue,
          onChanged: onChanged,
        ),
      ],
    );
  }
}

// ==========================================
// 4. 引导页 (InstructionPage)
// ==========================================

class InstructionPage extends StatelessWidget {
  final IgtGameConfig config;
  const InstructionPage({super.key, required this.config});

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
                decoration: BoxDecoration(color: AppStyle.secondaryBlue, borderRadius: BorderRadius.circular(60)),
                child: Icon(Icons.casino, size: 60, color: Colors.amber[700]),
              ),
              const SizedBox(height: 32),
              const Text("任务说明: IGT决策", style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
              const SizedBox(height: 24),
              const Text(
                "屏幕上有 A、B、C、D 四叠纸牌。\n\n"
                    "每次你需要从中选择一张。\n"
                    "有些牌会给你赚钱，有些牌会让你赔钱。\n\n"
                    "你的目标是：尽可能多地赚钱，并避免破产。\n\n"
                    "部分牌组是有利的，部分是危险的，你需要自己去探索规律。",
                style: TextStyle(fontSize: 16, height: 1.6, color: Colors.black87),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              if (config.isAdaptive)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                      color: Colors.orange.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.orange.withOpacity(0.3))
                  ),
                  child: const Text(
                      "注意：系统会根据你的决策调整难度。如果你一直选对，陷阱会变得更隐蔽。",
                      style: TextStyle(fontSize: 12, color: Colors.deepOrange),
                      textAlign: TextAlign.center
                  ),
                ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: FilledButton(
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
                  style: FilledButton.styleFrom(
                      backgroundColor: AppStyle.primaryBlue,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))
                  ),
                  child: const Text("开始测评", style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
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
// 5. 游戏引擎 (GameEnginePage) - 布局优化修正版
// ==========================================

class GameEnginePage extends StatefulWidget {
  final IgtGameConfig config;
  const GameEnginePage({super.key, required this.config});

  @override
  State<GameEnginePage> createState() => _GameEnginePageState();
}

class _GameEnginePageState extends State<GameEnginePage> {
  // 状态监测
  int _money = 2000;
  int _secondsLeft = 0;
  int _trialsCount = 0;
  final List<TrialLog> _logs = [];

  // 难度参数
  late double _currentClarity;
  int _currentSyntheticLevel = 0;
  final List<int> _adaptiveHistory = [];
  Timer? _timer;

  // 牌组基础参数
  final int _baseWinBad = 100;
  final int _baseWinGood = 50;

  String? _lastFeedback;
  Color _feedbackColor = Colors.transparent;

  @override
  void initState() {
    super.initState();
    _secondsLeft = widget.config.maxDuration;
    _currentClarity = widget.config.startPenaltyClarity;
    _calcSyntheticLevel();
    _startTimer();
  }

  void _calcSyntheticLevel() {
    if (_currentClarity >= 3.5) _currentSyntheticLevel = 1;
    else if (_currentClarity >= 2.5) _currentSyntheticLevel = 2;
    else if (_currentClarity >= 1.8) _currentSyntheticLevel = 3;
    else if (_currentClarity >= 1.3) _currentSyntheticLevel = 4;
    else _currentSyntheticLevel = 5;
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsLeft <= 0) {
        _finishGame("时间耗尽");
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  void _onDeckTap(String deckId) {
    if (_logs.length >= widget.config.maxTrials) return;

    bool isBadDeck = (deckId == 'A' || deckId == 'B');
    int winAmount = getWinAmount(deckId); // 获取稍微浮动的奖励
    int punishAmount = 0;

    // 惩罚概率：50%
    bool triggeredPunish = Random().nextBool();

    if (triggeredPunish) {
      if (isBadDeck) {
        // 坏牌：惩罚深受难度系数(Clarity)影响
        double avgPunish = winAmount * _currentClarity;
        punishAmount = (avgPunish * (0.8 + Random().nextDouble() * 0.4)).toInt();
      } else {
        // 好牌：微调逻辑，让偶尔的净亏损成为可能，增加真实感
        // 以前是 win*0.4 (稳赚)，现在偶尔可能是 win*1.2 (小亏)
        double randomFactor = 0.2 + Random().nextDouble(); // 0.2 ~ 1.2
        punishAmount = (winAmount * randomFactor).toInt();
      }
    }

    int netChange = winAmount - punishAmount;

    setState(() {
      _money += netChange;
      _trialsCount++;
      // 只有只要不是0，就显示反馈
      _lastFeedback = netChange >= 0 ? "+$netChange" : "$netChange";
      _feedbackColor = netChange >= 0 ? const Color(0xFF4CAF50) : const Color(0xFFE53935);

      _logs.add(TrialLog(
          _trialsCount,
          deckId,
          isBadDeck,
          netChange,
          _money,
          _currentSyntheticLevel
      ));
    });

    if (_trialsCount >= widget.config.maxTrials) {
      _finishGame("已完成所有题目");
      return;
    }

    // 每10题触发一次自适应判定
    if (_trialsCount % 10 == 0) {
      _processBlockLogic();
    }

    Future.delayed(const Duration(milliseconds: 800), () {
      if (mounted) setState(() => _lastFeedback = null);
    });
  }

  // 增加一点点赢钱的随机性，不总是死板的100或50
  int getWinAmount(String deckId) {
    int base = (deckId == 'A' || deckId == 'B') ? _baseWinBad : _baseWinGood;
    // 波动范围 +- 5
    return base + (Random().nextInt(10) - 5);
  }

  void _processBlockLogic() {
    var recentLogs = _logs.sublist(_logs.length - 10);
    int badPicks = recentLogs.where((l) => l.isBadDeck).length;
    int goodPicks = 10 - badPicks;
    int score = goodPicks - badPicks;

    String? stopReason;

    if (widget.config.isAdaptive) {
      if (score >= 4) {
        _adjustDifficulty(1);
      } else if (score <= 0) {
        _adjustDifficulty(-1);
      } else {
        _adaptiveHistory.add(0);
      }

      if (_adaptiveHistory.length >= 4) {
        var last4 = _adaptiveHistory.sublist(_adaptiveHistory.length - 4);
        bool osc = true;
        for (int x in last4) { if (x == 0) osc = false; }
        if (osc && last4[0] != last4[1] && last4[1] != last4[2] && last4[2] != last4[3]) {
          stopReason = "检测到能力边界震荡";
        }
      }

      if (_currentClarity <= 1.1 && score >= 6) stopReason = "已达最高难度且表现优异";
      if (_currentClarity >= 5.0 && score <= -4) stopReason = "已达最低难度且持续错误";

    } else {
      if (score >= 6) _adjustDifficulty(1);
    }

    if (stopReason != null) _finishGame(stopReason);
  }

  void _adjustDifficulty(int dir) {
    setState(() {
      _adaptiveHistory.add(dir);
      if (dir == 1) {
        _currentClarity = max(1.1, _currentClarity - 0.5);
      } else {
        _currentClarity = min(5.0, _currentClarity + 0.8);
      }
      _calcSyntheticLevel();
    });

    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(dir == 1 ? "难度提升！陷阱隐藏得更深了" : (dir == -1 ? "难度降低：陷阱变得更明显" : "难度保持")),
      duration: const Duration(milliseconds: 800),
      backgroundColor: dir == 1 ? AppStyle.primaryBlue : Colors.grey[700],
      behavior: SnackBarBehavior.floating,
      width: 400,
    ));
  }

  Future<void> _finishGame(String reason) async {
    _timer?.cancel();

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
                  logs: _logs, endReason: reason, totalMoney: _money)));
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
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // 1. 获取屏幕方向和宽度
    final size = MediaQuery.of(context).size;
    final isLandscape = size.width > size.height;

    // 2. 决定网格列数 (横屏4列，竖屏2列)
    final int gridCrossCount = isLandscape ? 4 : 2;

    // 3. 决定卡牌区域的最大宽度，避免在iPad上过度拉伸
    final double maxContainerWidth = isLandscape ? 900 : 500;

    // 4. 计算宽高比，让卡牌看起来像扑克牌 (长方形) 而不是正方形
    final double cardAspectRatio = 0.7; // 宽/高 = 0.7

    return WillPopScope(
        child: Scaffold(
          appBar: AppBar(
            leading: IconButton(
              icon: const Icon(Icons.close),
              onPressed: () => _finishGame("用户主动退出"),
            ),
            title: Text("剩余: ${_secondsLeft}s"),
            actions: [
              Center(
                  child: Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Text("${_trialsCount}/${widget.config.maxTrials} 题",
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, color: Colors.grey)),
              ))
            ],
          ),
          body: Column(
            children: [
              // 仪表盘
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
                color: Colors.white,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text("当前资金",
                            style: TextStyle(fontSize: 14, color: Colors.grey)),
                        Text("\$$_money",
                            style: TextStyle(
                                fontSize: 32,
                                fontWeight: FontWeight.bold,
                                color: _money >= 2000
                                    ? AppStyle.primaryBlue
                                    : const Color(0xFFE53935))),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                          color: AppStyle.secondaryBlue,
                          borderRadius: BorderRadius.circular(20)),
                      child: Text("当前难度 Lv.$_currentSyntheticLevel",
                          style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppStyle.primaryBlue)),
                    )
                  ],
                ),
              ),

              Expanded(
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // 居中的卡牌区域
                    Center(
                      child: ConstrainedBox(
                        constraints:
                            BoxConstraints(maxWidth: maxContainerWidth),
                        child: Padding(
                          padding: const EdgeInsets.all(24.0),
                          child: GridView.count(
                            shrinkWrap: true,
                            // 让Grid根据内容收缩高度，配合Center使用
                            physics: const NeverScrollableScrollPhysics(),
                            // 在Pad上通常不需要滚动
                            crossAxisCount: gridCrossCount,
                            mainAxisSpacing: 24,
                            crossAxisSpacing: 24,
                            childAspectRatio: cardAspectRatio,
                            children: [
                              _buildDeck("A", const Color(0xFFEF5350)), // 红
                              _buildDeck("B", const Color(0xFFAB47BC)), // 紫
                              _buildDeck("C", const Color(0xFF26A69A)), // 青
                              _buildDeck("D", const Color(0xFFFFA726)), // 橙
                            ],
                          ),
                        ),
                      ),
                    ),

                    // 反馈动画层 (保持在Stack最上层)
                    if (_lastFeedback != null)
                      Positioned(
                        top: 20, // 稍微上移，避免遮挡牌
                        child: AnimatedOpacity(
                          opacity: 1.0,
                          duration: const Duration(milliseconds: 200),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 32, vertical: 12),
                            decoration: BoxDecoration(
                                color: _feedbackColor,
                                borderRadius: BorderRadius.circular(50),
                                boxShadow: [
                                  BoxShadow(
                                      color: Colors.black.withOpacity(0.2),
                                      blurRadius: 10,
                                      offset: const Offset(0, 4))
                                ]),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                    _lastFeedback!.startsWith('+')
                                        ? Icons.arrow_upward
                                        : Icons.arrow_downward,
                                    color: Colors.white,
                                    size: 28),
                                const SizedBox(width: 8),
                                Text(
                                  _lastFeedback!,
                                  style: const TextStyle(
                                      fontSize: 32,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white),
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                  ],
                ),
              ),
            ],
          ),
        ),
        onWillPop: () async {
          return false;
        });
  }

  Widget _buildDeck(String label, Color color) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _onDeckTap(label),
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 12, offset: const Offset(0,6))
              ],
              border: Border.all(color: Colors.grey.withOpacity(0.15), width: 1)
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // 模拟牌背图案或Logo区域
              Container(
                width: 60, height: 80,
                decoration: BoxDecoration(
                    color: color.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: color.withOpacity(0.5), width: 2)
                ),
                child: Center(
                  child: Text(label, style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: color)),
                ),
              ),
              const SizedBox(height: 16),
              const Text("点击翻牌", style: TextStyle(fontSize: 14, color: Colors.grey, fontWeight: FontWeight.w500)),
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
// 6. 报告页面 (ReportPage)
// ==========================================

class ReportPage extends StatelessWidget {
  final List<TrialLog> logs;
  final String endReason;
  final int totalMoney;

  const ReportPage({
    super.key,
    required this.logs,
    required this.endReason,
    required this.totalMoney
  });

  @override
  Widget build(BuildContext context) {
    // 基础统计
    int totalTrials = logs.length;
    int goodPicks = logs.where((l) => !l.isBadDeck).length;
    double accuracy = totalTrials > 0 ? goodPicks / totalTrials : 0;

    // 加权得分计算
    // 逻辑：如果在高难度下(Level 5)做对，得分更高。
    // 分数 = (净收益 / 100) + (准确率 * 平均难度系数 * 100)
    double avgLevel = totalTrials > 0
        ? logs.map((l) => l.difficultyLevel).reduce((a,b)=>a+b) / totalTrials
        : 1.0;

    // 归一化初始资金2000
    int netProfit = totalMoney - 2000;
    double weightedScore = (netProfit * 0.1) + (accuracy * avgLevel * 200);
    if (weightedScore < 0) weightedScore = 0;

    return Scaffold(
      appBar: AppBar(title: const Text("测评报告"), automaticallyImplyLeading: false),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Icon(Icons.analytics, size: 80, color: AppStyle.primaryBlue),
            const SizedBox(height: 16),
            Text("综合决策评分", style: TextStyle(color: Colors.grey[600], fontSize: 16)),
            Text(weightedScore.toInt().toString(), style: const TextStyle(fontSize: 48, fontWeight: FontWeight.bold, color: Color(0xFF2B2D42))),

            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(color: AppStyle.secondaryBlue, borderRadius: BorderRadius.circular(20)),
              child: Text(endReason, style: const TextStyle(color: AppStyle.primaryBlue, fontWeight: FontWeight.bold, fontSize: 12)),
            ),

            const SizedBox(height: 32),
            _buildStatGrid(totalTrials, totalMoney, accuracy),

            const SizedBox(height: 32),
            const Align(alignment: Alignment.centerLeft, child: Text("资金变动趋势", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
            const SizedBox(height: 16),
            _buildChart(logs),

            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: FilledButton(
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
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatGrid(int trials, int money, double acc) {
    return Row(
      children: [
        _buildStatCard("完成题目", "$trials"),
        const SizedBox(width: 12),
        _buildStatCard("最终资金", "\$$money", highlight: money >= 2000),
        const SizedBox(width: 12),
        _buildStatCard("有利选择率", "${(acc*100).toInt()}%"),
      ],
    );
  }

  Widget _buildStatCard(String title, String val, {bool highlight = false}) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
        child: Column(
          children: [
            Text(title, style: TextStyle(fontSize: 12, color: Colors.grey[600])),
            const SizedBox(height: 4),
            Text(val, style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: highlight ? AppStyle.primaryBlue : const Color(0xFF2B2D42)
            )),
          ],
        ),
      ),
    );
  }

  // 简易CSS风格柱状图绘制资金走势
  Widget _buildChart(List<TrialLog> logs) {
    if (logs.isEmpty) return const SizedBox();

    // 找出资金最大值和最小值用于归一化
    int maxM = logs.map((l)=>l.currentMoney).reduce(max);
    int minM = logs.map((l)=>l.currentMoney).reduce(min);
    if (maxM < 2500) maxM = 2500; // 默认上限
    if (minM > 1500) minM = 1500; // 默认下限
    double range = (maxM - minM).toDouble();
    if (range == 0) range = 100;

    // 抽样显示 (最多显示20根柱子，避免拥挤)
    int step = max(1, (logs.length / 20).ceil());
    List<TrialLog> displayLogs = [];
    for(int i=0; i<logs.length; i+=step) {
      displayLogs.add(logs[i]);
    }

    return Container(
      height: 200,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: displayLogs.map((log) {
          // 归一化高度 0.0 - 1.0 -> 映射到 0 - 160(px)
          double normalizedH = (log.currentMoney - minM) / range;
          double height = normalizedH * 160;

          return Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              // 难度指示点
              Container(
                width: 6, height: 6,
                decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    // 难度越高颜色越深
                    color: AppStyle.primaryBlue.withOpacity(0.2 + (log.difficultyLevel/5)*0.8)
                ),
              ),
              const SizedBox(height: 2),
              // 资金柱
              Container(
                width: 8,
                height: max(4, height),
                decoration: BoxDecoration(
                    color: log.currentMoney >= 2000 ? AppStyle.primaryBlue : Colors.redAccent,
                    borderRadius: BorderRadius.circular(4)
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }
}
