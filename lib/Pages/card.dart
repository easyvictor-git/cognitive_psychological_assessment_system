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
import 'game_difficulty_manager.dart';

class CardPage extends StatelessWidget {
  const CardPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const ConfigPage();
  }
}

// ==========================================
// 数据模型
// ==========================================


// 用户的单局表现数据
class TrialRecord {
  final int level;
  final double difficulty; // 难度系数
  final int rows;
  final int cols;
  final int duration; // 耗时(秒)
  final int moves; // 翻牌步数
  final int errors; // 错误次数 (moves - min_moves)
  final bool isCompleted;
  final double score; // 单局得分

  TrialRecord({
    required this.level,
    required this.difficulty,
    required this.rows,
    required this.cols,
    required this.duration,
    required this.moves,
    required this.errors,
    required this.isCompleted,
    required this.score,
  });
}

// 游戏全局配置传递对象
class GameConfiguration {
  final int maxDurationSeconds;
  final int maxTrials;
  final bool useAdaptive;
  final int startRows;
  final int startCols;
  final int startLevelIndex; // -1 if custom
  final int prePeekTime;

  GameConfiguration({
    required this.maxDurationSeconds,
    required this.maxTrials,
    required this.useAdaptive,
    required this.startRows,
    required this.startCols,
    required this.startLevelIndex,
    required this.prePeekTime,
  });
}

// ==========================================
// 1. 配置页面 (ConfigPage)
// ==========================================

class ConfigPage extends StatefulWidget {
  const ConfigPage({super.key});

  @override
  State<ConfigPage> createState() => _ConfigPageState();
}

class _ConfigPageState extends State<ConfigPage> {
  // 自定义参数缓冲
  int _customRows = 2;
  int _customCols = 2;
  int _customPeek = 1;
  

  List<int> _currentLevels = [1, 1]; // 当前难度等级 [卡片对数等级, 预看时间等级]
  int? _selectedPresetLevel; // 当前选中的预设等级（1-5）
  List<Map<String, dynamic>> _presetLevelConfigs = []; // 预设等级配置列表
  bool _isCustomMode = false; // 是否为自定义模式

  @override
  void initState() {
    super.initState();
    _initPresetLevels();
    initCardParams();
  }

  /// 初始化预设等级配置
  void _initPresetLevels() {
    // 计算五个预设等级对应的二维参数
    GameDifficultyManager manager = GameDifficultyManager(
      maxLevels: [6, 4], // 卡片对数等级(1-6), 预看时间等级(1-4)
      weights: [0.6, 0.4], // 固定权重
      initialLevels: [1, 1], // 初始等级
    );

    double initialPercentage = manager.getDifficultyPercentage();
    double step = (100.0 - initialPercentage) / 4.0;

    _presetLevelConfigs = [];
    for (int i = 0; i < 5; i++) {
      manager.setDifficulty(initialPercentage + step * i);
      _presetLevelConfigs.add({
        'level': i + 1,
        'levels': List.from(manager.currentLevels),
        'percentage': initialPercentage + step * i,
      });
    }
  }

  /// 应用预设等级
  void _applyPresetLevel(int level) {
    if (level >= 1 && level <= _presetLevelConfigs.length) {
      Map<String, dynamic> config = _presetLevelConfigs[level - 1];
      setState(() {
        _currentLevels = List.from(config['levels']);
        _selectedPresetLevel = level;
        _isCustomMode = false;
        _updateParamsFromLevels();
      });
    }
  }

  /// 检查当前参数是否匹配预设等级
  void _checkPresetLevelMatch() {
    for (Map<String, dynamic> config in _presetLevelConfigs) {
      List<int> configLevels = List<int>.from(config['levels']);
      if (_currentLevels.length == configLevels.length) {
        bool match = true;
        for (int i = 0; i < _currentLevels.length; i++) {
          if (_currentLevels[i] != configLevels[i]) {
            match = false;
            break;
          }
        }
        if (match) {
          setState(() {
            _selectedPresetLevel = config['level'];
            _isCustomMode = false;
          });
          return;
        }
      }
    }
    // 没有匹配的预设等级
    setState(() {
      _selectedPresetLevel = null;
      _isCustomMode = true;
    });
  }

  /// 预设等级变更回调
  void _onPresetChanged(int level) {
    _applyPresetLevel(level);
  }

  /// 初始化 Card 游戏参数
  Future<void> initCardParams() async {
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
      'currentLevels': [1, 1], // 默认难度等级[1,1]
    };

    final gameParams = await globalState.loadGameParams('card', defaultParams);

    setState(() {
      // 加载当前难度等级，默认[1,1]
      if (gameParams['currentLevels'] is List) {
        List<dynamic> levels = gameParams['currentLevels'] as List;
        if (levels.length == 2) {
          _currentLevels = [levels[0] as int, levels[1] as int];
        } else {
          _currentLevels = [1, 1];
        }
      } else {
        _currentLevels = [1, 1];
      }
      
      // 加载预设等级信息
      _selectedPresetLevel = gameParams['selectedPresetLevel'] as int?;
      _isCustomMode = gameParams['isCustomMode'] as bool? ?? false;
      
      // 更新难度等级
      _updateParamsFromLevels();
      // 检查预设等级匹配
      _checkPresetLevelMatch();
    });
  }

  // 新增：开始游戏方法，与其他游戏保持一致
  void _startGame() {
    // 再次检查奇偶性
    if ((_customRows * _customCols) % 2 != 0) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("错误：行 x 列必须是偶数，无法配对"))
      );
      return;
    }

    // 拆解参数，使用Map传递，与路由配置保持一致
    final params = {
      'currentLevels': _currentLevels,
      'startRows': _customRows,
      'startCols': _customCols,
      'prePeekTime': _customPeek
    };

    // 使用GoRouter导航，与路由配置保持一致
    context.push('/card_instruction_page', extra: params);
  }


  
  /// 根据当前游戏参数更新难度等级
  void _updateLevelsFromParams() {
    // 计算卡片对数
    int pairs = (_customRows * _customCols) ~/ 2;
    // 根据卡片对数确定等级（1-6）
    int pairsLevel;
    switch(pairs) {
      case 2:
        pairsLevel = 1;
        break;
      case 3:
        pairsLevel = 2;
        break;
      case 6:
        pairsLevel = 3;
        break;
      case 8:
        pairsLevel = 4;
        break;
      case 10:
        pairsLevel = 5;
        break;
      case 15:
        pairsLevel = 6;
        break;
      default:
        pairsLevel = 1;
    }
    
    // 根据预看时间确定等级（1-4）
    int peekLevel;
    switch(_customPeek) {
      case 1:
        peekLevel = 1; // 1s
        break;
      case 0:
        peekLevel = 2; // 0.7s
        break;
      case -1:
        peekLevel = 3; // 0.4s
        break;
      case -2:
        peekLevel = 4; // 0.1s
        break;
      default:
        peekLevel = 1;
    }
    
    _currentLevels = [pairsLevel, peekLevel];
    // 检查是否匹配预设等级
    _checkPresetLevelMatch();
  }
  
  /// 根据难度等级更新游戏参数
  void _updateParamsFromLevels() {
    // 根据卡片对数等级确定行数和列数
    int pairsLevel = _currentLevels[0];
    switch(pairsLevel) {
      case 1:
        _customRows = 2;
        _customCols = 2;
        break;
      case 2:
        _customRows = 2;
        _customCols = 3;
        break;
      case 3:
        _customRows = 3;
        _customCols = 4;
        break;
      case 4:
        _customRows = 4;
        _customCols = 4;
        break;
      case 5:
        _customRows = 4;
        _customCols = 5;
        break;
      case 6:
        _customRows = 5;
        _customCols = 6;
        break;
      default:
        _customRows = 2;
        _customCols = 2;
        break;
    }
    
    // 根据预看时间等级确定预看时间
    int peekLevel = _currentLevels[1];
    switch(peekLevel) {
      case 1:
        _customPeek = 1; // 1s
        break;
      case 2:
        _customPeek = 0; // 0.7s
        break;
      case 3:
        _customPeek = -1; // 0.4s
        break;
      case 4:
        _customPeek = -2; // 0.1s
        break;
      default:
        _customPeek = 1; // 默认1s
        break;
    }
  }
  
  // 辅助方法：获取当前卡片对数等级
  double _getPairsLevel() {
    int pairs = (_customRows * _customCols) ~/ 2;
    switch(pairs) {
      case 2:
        return 1;
      case 3:
        return 2;
      case 6:
        return 3;
      case 8:
        return 4;
      case 10:
        return 5;
      case 15:
        return 6;
      default:
        return 1;
    }
  }

  // 辅助方法：将预看时间值转换为滑块数值
  double _getPeekTimeValue(int peekValue) {
    switch(peekValue) {
      case 1: // 1s
        return 0;
      case 0: // 0.7s
        return 1;
      case -1: // 0.4s
        return 2;
      case -2: // 0.1s
        return 3;
      default:
        return 0;
    }
  }

  // 辅助方法：获取预看时间的显示标签
  String _getPeekTimeLabel(int peekValue) {
    switch(peekValue) {
      case 1:
        return "1s";
      case 0:
        return "0.7s";
      case -1:
        return "0.4s";
      case -2:
        return "0.1s";
      default:
        return "1s";
    }
  }

  @override
  Widget build(BuildContext context) {
    bool fromSetting = context.select((GlobalState globalState) => globalState.fromSetting);

    return Scaffold(
      backgroundColor: AppStyle.bg,
      // appBar: AppBar(
      //   backgroundColor: Colors.transparent,
      //   elevation: 0,
      //   centerTitle: true,
      //   title: Text(fromSetting ? "记忆翻盘 任务配置" : "记忆翻盘 任务", style: TextStyle(color: AppStyle.textMain, fontWeight: FontWeight.bold)),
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
                    decoration: BoxDecoration(color: Colors.green[50], borderRadius: BorderRadius.circular(12)),
                    child: const Icon(Icons.grid_view, color: Colors.green, size: 32),
                  ),
                  const SizedBox(width: 16),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("记忆寻宝图测试", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        SizedBox(height: 4),
                        Text("评估视觉工作记忆与模式识别能力，常用于AD/痴呆筛查。\n" +
                            "屏幕展示多个图案，随后随机翻开一对卡片，若匹配则保留，否则翻回；目标是配对全部卡片。",
                            style: TextStyle(color: AppStyle.textSub, fontSize: 13, height: 1.4)),
                      ],
                    ),
                  )
                ],
              ),
            ),
            // const SizedBox(height:16),
            // 自定义参数模式提醒
            // if (_isCustomMode)
            //   Container(
            //     padding: const EdgeInsets.all(16),
            //     decoration: BoxDecoration(
            //       color: Colors.yellow[50],
            //       border: Border.all(color: Colors.yellow),
            //       borderRadius: BorderRadius.circular(8),
            //     ),
            //     child: Row(
            //       children: [
            //         Icon(Icons.warning, color: Colors.yellow[700]),
            //         const SizedBox(width: 12),
            //         Text(
            //           "已启用自定义参数模式,现在没有预设等级了",
            //           style: TextStyle(color: Colors.yellow[700], fontSize: 14),
            //         ),
            //       ],
            //     ),
            //   ),
            const SizedBox(height: 20),

            // 统一参数配置卡片
            _buildUnifiedConfigCard(),

            const SizedBox(height: 20),

            Align(
              alignment: Alignment.centerRight,
              child: SizedBox(
                width: 180,
                height: 50,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppStyle.primaryBlue,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () {
                    if (fromSetting) {
                      // 保存参数
                      globalState.saveGameParams("card", {
                        "currentLevels": _currentLevels.isEmpty ? [1, 1] : _currentLevels, // 保存卡片对数和预看时间等级
                        "selectedPresetLevel": _selectedPresetLevel,
                        "isCustomMode": _isCustomMode,
                      });
                    } else {
                      // 调用开始游戏方法
                      _startGame();
                    }
                  },
                  child: Text(fromSetting ? "保存" : "下一步", style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ),
              ),
            ),
          ],
        ),
      ),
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

  Widget _buildUnifiedConfigCard() {
    return Container(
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
          
          // 预设难度等级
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
                  selected: _selectedPresetLevel == null ? {} : {_selectedPresetLevel!},
                  emptySelectionAllowed: true,
                  onSelectionChanged: (Set<int> newSelection) {
                    if (newSelection.isNotEmpty) {
                      int level = newSelection.first;
                      _onPresetChanged(level);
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
          
          // 卡片对数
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
                    const Text("卡片对数", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                    Text("最简单：2对/间隔：3对/最难：15对", style: TextStyle(fontSize: 12, color: AppStyle.textSub)),
                  ],
                ),
              ),
              // 滑块
              Expanded(
                flex: 3,
                child: Slider(
                  value: _getPairsLevel(), // 使用等级作为滑块值
                  min: 1,
                  max: 6,
                  divisions: 5, // 对应6个选项
                  activeColor: AppStyle.primaryBlue,
                  onChanged: (value) {
                    int level = value.toInt();
                    setState(() {
                      // 根据等级设置对应的行数和列数
                      switch(level) {
                        case 1:
                          _customRows = 2;
                          _customCols = 2;
                          break;
                        case 2:
                          _customRows = 2;
                          _customCols = 3;
                          break;
                        case 3:
                          _customRows = 3;
                          _customCols = 4;
                          break;
                        case 4:
                          _customRows = 4;
                          _customCols = 4;
                          break;
                        case 5:
                          _customRows = 4;
                          _customCols = 5;
                          break;
                        case 6:
                          _customRows = 5;
                          _customCols = 6;
                          break;
                        default:
                          _customRows = 2;
                          _customCols = 2;
                          break;
                      }
                      _updateLevelsFromParams();
                    });
                  },
                ),
              ),
              // 当前选中
              Expanded(
                flex: 1,
                child: Text("${(_customRows * _customCols) ~/ 2}对", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
              ),
            ],
          ),
          
          // 预看时间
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
                    const Text("预看时间", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                    Text("最简单：1s/间隔：0.3s/最难：0.1s", style: TextStyle(fontSize: 12, color: AppStyle.textSub)),
                  ],
                ),
              ),
              // 滑块
              Expanded(
                flex: 3,
                child: Slider(
                  value: _getPeekTimeValue(_customPeek),
                  min: 0,
                  max: 3,
                  divisions: 3,
                  activeColor: AppStyle.primaryBlue,
                  onChanged: (value) {
                    int index = value.toInt();
                    setState(() {
                      // 根据索引设置对应的预看时间值
                      switch(index) {
                        case 0:
                          _customPeek = 1; // 1s
                          break;
                        case 1:
                          _customPeek = 0; // 0.7s
                          break;
                        case 2:
                          _customPeek = -1; // 0.4s
                          break;
                        case 3:
                          _customPeek = -2; // 0.1s
                          break;
                        default:
                          _customPeek = 1; // 默认1s
                          break;
                      }
                      _updateLevelsFromParams();
                    });
                  },
                ),
              ),
              // 当前选中
              Expanded(
                flex: 1,
                child: Text("${_getPeekTimeLabel(_customPeek)}", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}


// ==========================================
// 2. 引导说明页 (CardInstructionPage)
// ==========================================

class CardInstructionPage extends StatefulWidget {
  final Map<String, dynamic> params;
  const CardInstructionPage({super.key, required this.params});

  @override
  State<CardInstructionPage> createState() => _CardInstructionPageState();
}

class _CardInstructionPageState extends State<CardInstructionPage> {
  bool _showInstructions = true;
  GameConfiguration? _config;
  bool _isLoading = true;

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
    
    // 从全局配置获取参数
    final maxDuration = (globalParams['maxGameTimeSec'] as int? ?? 120);
    final maxTrials = (globalParams['maxGameTrials'] as int? ?? 20);
    final useAdaptive = (globalParams['enableAutoProgression'] as bool? ?? true);
    
    // 创建游戏配置
    _config = GameConfiguration(
        maxDurationSeconds: maxDuration,
        maxTrials: maxTrials,
        useAdaptive: useAdaptive,
        startRows: (widget.params['startRows'] as num?)?.toInt() ?? 2,
        startCols: (widget.params['startCols'] as num?)?.toInt() ?? 2,
        startLevelIndex: -1,
        prePeekTime: (widget.params['prePeekTime'] as num?)?.toInt() ?? 1
    );
    
    setState(() {
      _showInstructions = globalParams['showInstructions'] as bool? ?? true;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }
    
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
                child: Icon(Icons.grid_view, size: 60, color: Colors.green[600]),
              ),
              const SizedBox(height: 32),
              Text("${_showInstructions ? "任务说明:" : ""} 记忆翻牌", style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
              const SizedBox(height: 24),
              if (_showInstructions)
                const Text(
                  "请仔细观察屏幕上的卡片，开局时会有短暂的时间展示所有图案。\n\n"
                      "翻转盖住的卡片，寻找相同的图案进行配对。\n\n"
                      "如果开启了自适应模式，系统会根据您的速度和准确率自动调整难度。",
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

                    Navigator.push(context, MaterialPageRoute(builder: (_) => GameEnginePage(config: _config!)));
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
// 3. 游戏核心引擎 (GameEnginePage)
// ==========================================

class GameEnginePage extends StatefulWidget {
  final GameConfiguration config;
  const GameEnginePage({super.key, required this.config});

  @override
  State<GameEnginePage> createState() => _GameEnginePageState();
}

class _GameEnginePageState extends State<GameEnginePage> {
  // 全局状态
  late int _remainingTotalTime;
  int _completedTrialsCount = 0;
  List<TrialRecord> _history = [];
  Timer? _globalTimer;

  // 自适应逻辑状态
  int _currentLevelIdx = 0; // 对应 kPresets 的索引 (如果是自定义则为-1，但在逻辑处理时会尽量匹配)
  
  // 自适应难度调整状态
  List<int> _currentLevels = [1, 1]; // 当前难度等级 [卡片对数等级, 预看时间等级]
  final List<int> _maxLevels = [6, 4]; // 最大难度等级 [卡片对数等级, 预看时间等级]
  
  // 难度管理器
  late GameDifficultyManager _difficultyManager;
  
  // 答对题计数（不存储，内部使用）
  int _correctTrialCount = 0;
  
  // 基础题目数量
  int _baseTrialCount = 10;

  // 当前局状态
  List<CardModel> _cards = [];
  int _currentRows = 0;
  int _currentCols = 0;
  int _currentPeek = 0;

  bool _isPeekMode = true;
  int _peekSecondsLeft = 0;
  Timer? _gameTimer;
  int _trialSecondsElapsed = 0;

  CardModel? _firstFlipped;
  bool _lockInteraction = false;
  int _moves = 0;
  int _errors = 0;

  @override
  void initState() {
    super.initState();
    _remainingTotalTime = widget.config.maxDurationSeconds;

    // 初始化难度
    _currentLevelIdx = -1; // 始终使用自定义模式
    _currentRows = widget.config.startRows;
    _currentCols = widget.config.startCols;
    _currentPeek = widget.config.prePeekTime;

    // 从全局配置获取基础题目数量
    _loadBaseTrialCount();

    // 初始化动态难度调整状态
    _updateLevelsFromParams();

    // 初始化难度管理器
    _difficultyManager = GameDifficultyManager(
      maxLevels: _maxLevels,
      weights: [0.6, 0.4],
      initialLevels: _currentLevels,
    );

    _startGlobalTimer();
    _setupNewBoard();
  }

  /// 从全局配置加载基础题目数量
  void _loadBaseTrialCount() {
    // 同步设置基础题目数量，确保游戏开始时就有正确的值
    // 若打开难度进阶，则使用默认基础题目数量
    // 若关闭难度进阶，则基础题目数量为0（无基础题目）
    if (widget.config.useAdaptive) {
      _baseTrialCount = 5; // 默认基础题目数量
    } else {
      _baseTrialCount = 0;
    }
    
    // 异步加载全局配置，更新基础题目数量
    _loadBaseTrialCountAsync();
  }

  /// 异步从全局配置加载基础题目数量
  Future<void> _loadBaseTrialCountAsync() async {
    final globalDefaultParams = {
      'exportReport': true,
      'maxGameTimeSec': 100,
      'maxGameTrials': 20,
      'enableAutoProgression': true,
      'showInstructions': true,
      'baseTrialCount': 5, // 默认基础题目数量
    };
    final globalParams = await globalState.loadGameParams('common_params', globalDefaultParams);
    
    if (mounted && widget.config.useAdaptive) {
      setState(() {
        _baseTrialCount = (globalParams['baseTrialCount'] as int? ?? 5);
      });
    }
  }

  /// 根据当前游戏参数更新难度等级
  void _updateLevelsFromParams() {
    // 计算卡片对数
    int pairs = (_currentRows * _currentCols) ~/ 2;
    // 根据卡片对数确定等级（1-6）
    int pairsLevel;
    switch(pairs) {
      case 2:
        pairsLevel = 1;
        break;
      case 3:
        pairsLevel = 2;
        break;
      case 6:
        pairsLevel = 3;
        break;
      case 8:
        pairsLevel = 4;
        break;
      case 10:
        pairsLevel = 5;
        break;
      case 15:
        pairsLevel = 6;
        break;
      default:
        pairsLevel = 1;
    }
    
    // 根据预看时间确定等级（1-4）
    int peekLevel;
    switch(_currentPeek) {
      case 1:
        peekLevel = 1; // 1s
        break;
      case 0:
        peekLevel = 2; // 0.7s
        break;
      case -1:
        peekLevel = 3; // 0.4s
        break;
      case -2:
        peekLevel = 4; // 0.1s
        break;
      default:
        peekLevel = 1;
    }
    
    _currentLevels = [pairsLevel, peekLevel];
  }
  


  /// 根据难度等级更新游戏参数
  void _updateParamsFromLevels() {
    // 根据卡片对数等级确定行数和列数
    int pairsLevel = _currentLevels[0];
    switch(pairsLevel) {
      case 1:
        _currentRows = 2;
        _currentCols = 2;
        break;
      case 2:
        _currentRows = 2;
        _currentCols = 3;
        break;
      case 3:
        _currentRows = 3;
        _currentCols = 4;
        break;
      case 4:
        _currentRows = 4;
        _currentCols = 4;
        break;
      case 5:
        _currentRows = 4;
        _currentCols = 5;
        break;
      case 6:
        _currentRows = 5;
        _currentCols = 6;
        break;
      default:
        _currentRows = 2;
        _currentCols = 2;
    }
    
    // 根据预看时间等级确定预看时间
    int peekLevel = _currentLevels[1];
    switch(peekLevel) {
      case 1:
        _currentPeek = 1; // 1s
        break;
      case 2:
        _currentPeek = 0; // 0.7s
        break;
      case 3:
        _currentPeek = -1; // 0.4s
        break;
      case 4:
        _currentPeek = -2; // 0.1s
        break;
      default:
        _currentPeek = 1;
    }
  }



  void _startGlobalTimer() {
    _globalTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_remainingTotalTime <= 0) {
        _finishAssessment("时间耗尽");
      } else {
        setState(() => _remainingTotalTime--);
      }
    });
  }

  void _setupNewBoard() {
    // 1. 生成卡片
    final int totalPairs = (_currentRows * _currentCols) ~/ 2;
    List<IconData> icons = _getIcons(totalPairs);
    List<CardModel> deck = [];

    for (int i = 0; i < totalPairs; i++) {
      deck.add(CardModel(id: i*2, icon: icons[i]));
      deck.add(CardModel(id: i*2+1, icon: icons[i]));
    }
    deck.shuffle();

    // 计算基础预看时间（秒），根据当前预看时间等级参数调整
    double basePeekTimeSeconds;
    switch(_currentPeek) {
      case 1:
        basePeekTimeSeconds = 1.0; // 1s
        break;
      case 0:
        basePeekTimeSeconds = 0.7; // 0.7s
        break;
      case -1:
        basePeekTimeSeconds = 0.4; // 0.4s
        break;
      case -2:
        basePeekTimeSeconds = 0.1; // 0.1s
        break;
      default:
        basePeekTimeSeconds = 1.0; // 默认1s
    }
    
    // 计算实际预看时间：倒计时时间 = 基础预看时间 * 行数 * 列数
    double peekTimeSecondsDouble = basePeekTimeSeconds * _currentRows * _currentCols;
    int peekTimeSeconds = peekTimeSecondsDouble.round(); // 四舍五入为整数
    int peekTimeMs = peekTimeSeconds * 1000; // 转换为毫秒
    
    setState(() {
      _cards = deck;
      _isPeekMode = true;
      _peekSecondsLeft = peekTimeSeconds; // 初始化倒计时时间
      _moves = 0;
      _errors = 0;
      _trialSecondsElapsed = 0;
      _firstFlipped = null;
      _lockInteraction = false;
    });

    // 2. 预看倒计时
    if (peekTimeMs > 0) {
      // 实现真正的倒计时
      Timer.periodic(const Duration(seconds: 1), (timer) {
        if (mounted) {
          setState(() {
            _peekSecondsLeft--;
          });
          
          if (_peekSecondsLeft <= 0) {
            timer.cancel();
            if (mounted) {
              setState(() {
                _isPeekMode = false;
                _startGamePlayTimer();
              });
            }
          }
        } else {
          timer.cancel();
        }
      });
    } else {
      setState(() => _isPeekMode = false);
      _startGamePlayTimer();
    }
  }

  void _startGamePlayTimer() {
    _gameTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if(mounted) setState(() => _trialSecondsElapsed++);
    });
  }

  // 翻牌逻辑
  void _onCardTap(int index) {
    if (_lockInteraction || _isPeekMode || _cards[index].isMatched || _cards[index].isFaceUp) return;

    setState(() {
      _cards[index].isFaceUp = true;
    });

    if (_firstFlipped == null) {
      _firstFlipped = _cards[index];
    } else {
      _moves++; // 翻开一对算一个move
      _lockInteraction = true;

      // 判断匹配
      if (_cards[index].icon == _firstFlipped!.icon) {
        // Match!
        setState(() {
          _cards[index].isMatched = true;
          _firstFlipped!.isMatched = true;
          _firstFlipped = null;
          _lockInteraction = false;
        });
        _checkBoardComplete();
      } else {
        // Mismatch
        _errors++;
        // 答错时重置答对题计数
        if (widget.config.useAdaptive && _completedTrialsCount >= _baseTrialCount) {
          _correctTrialCount = 0;
        }
        Future.delayed(const Duration(milliseconds: 800), () {
          if (mounted) {
            setState(() {
              _cards[index].isFaceUp = false;
              _firstFlipped!.isFaceUp = false;
              _firstFlipped = null;
              _lockInteraction = false;
            });
          }
        });
      }
    }
  }

  // 检查当前盘面是否完成
  void _checkBoardComplete() {
    if (_cards.every((c) => c.isMatched)) {
      _gameTimer?.cancel();

      // 计算当前完成的题目数（记录前）
      int currentCompletedCount = _completedTrialsCount;

      // 记录成绩
      _recordCurrentTrial(true);

      // 检查是否结束整个测评
      if (_completedTrialsCount >= widget.config.maxTrials) {
        _finishAssessment("已完成所有题目");
        return;
      }

      // 动态难度调整
      if (widget.config.useAdaptive) {
        // 基础题目完成后，开始难度调整
        // 检查条件：当前完成的题目数 + 1 >= 基础题目数量
        // 即：完成当前题目后，是否达到或超过基础题目数量
        if (currentCompletedCount + 1 >= _baseTrialCount) {
          // 增加答对题计数
          _correctTrialCount++;
          
          // 每答对2题，升级难度
          if (_correctTrialCount >= 2) {
            // 获取当前难度
            double before = _difficultyManager.getContinuousDifficulty();
            
            // 升级难度（增加10%，确保更明显的难度提升）
            _difficultyManager.adjustDifficulty(1, 0.10);
            
            // 获取新的难度等级
            _currentLevels = _difficultyManager.currentLevels;
            
            // 更新游戏参数
            _updateParamsFromLevels();
            
            // 重置答对题计数
            _correctTrialCount = 0;
          }
        }
      }

      // 短暂延迟后下一局
      Future.delayed(const Duration(seconds: 1), () {
        if(mounted) _setupNewBoard();
      });
    }
  }

  void _recordCurrentTrial(bool completed) {
    // 难度加权分逻辑：
    // Base: 100
    // Difficulty Multiplier: Level^1.5 (Level越难分越高)
    // Speed Penalty: 耗时越久分越低
    // Error Penalty: 错误越多分越低

    // 如果是Custom模式没有LevelIdx，估算一个
    int levelVal = _currentLevelIdx == -1 ? ((_currentRows * _currentCols)/4).round() : (_currentLevelIdx + 1);

    // 计算难度系数：基于行数、列数、预看时间和难度管理器的连续难度值
    // 行数和列数贡献：行数 * 列数 / 4（基础2x2=4为1.0）
    // 预看时间贡献：预看时间越短，难度越高
    // 难度管理器贡献：基于连续难度值的增加
    double boardDifficulty = (_currentRows * _currentCols) / 4.0;
    int peekLevel = _currentLevels[1]; // 预看时间等级 (1-4)
    double peekDifficulty = (4 - peekLevel) / 3.0; // 转换为0-1之间的值，1.0最难
    
    // 获取难度管理器的连续难度值（0-1）
    double managerDifficulty = _difficultyManager.getContinuousDifficulty();
    
    // 综合难度系数：基础难度 * (1 + 预看难度) * (1 + 管理器难度)
    // 确保难度随游戏进程单调递增
    double difficulty = boardDifficulty * (1.0 + peekDifficulty) * (1.0 + managerDifficulty);
    
    // 确保难度系数随游戏进程单调递增
    // 如果是第一题，直接使用计算值
    // 如果不是第一题，确保难度系数不低于前一题
    if (_history.isNotEmpty) {
      double previousDifficulty = _history.last.difficulty;
      if (difficulty < previousDifficulty) {
        // 难度系数不应低于前一题，使用前一题的难度系数
        difficulty = previousDifficulty;
      }
    }

    // 修复：pow返回num，需要转换为double
    double difficultyScore = (100 * pow(levelVal, 1.2)).toDouble();
    double errorDeduction = _errors * 10.0 * levelVal;
    double timeDeduction = _trialSecondsElapsed * 2.0;

    double finalScore = max(0, difficultyScore - errorDeduction - timeDeduction);

    _history.add(TrialRecord(
        level: levelVal,
        difficulty: difficulty,
        rows: _currentRows,
        cols: _currentCols,
        duration: _trialSecondsElapsed,
        moves: _moves,
        errors: _errors,
        isCompleted: completed,
        score: finalScore
    ));
    _completedTrialsCount++;
  }



  Future<void> _finishAssessment(String reason) async {
    _globalTimer?.cancel();
    _gameTimer?.cancel();

    // 如果中途退出或时间到，可能在游戏中，也记录当前（未完成）
    if (_cards.isNotEmpty && !_cards.every((c)=>c.isMatched)) {
      // 计算难度系数：基于行数、列数、预看时间和难度管理器的连续难度值
      double boardDifficulty = (_currentRows * _currentCols) / 4.0;
      int peekLevel = _currentLevels[1]; // 预看时间等级 (1-4)
      double peekDifficulty = (4 - peekLevel) / 3.0; // 转换为0-1之间的值，1.0最难
      
      // 获取难度管理器的连续难度值（0-1）
      double managerDifficulty = _difficultyManager.getContinuousDifficulty();
      
      // 综合难度系数：基础难度 * (1 + 预看难度) * (1 + 管理器难度)
      double difficulty = boardDifficulty * (1.0 + peekDifficulty) * (1.0 + managerDifficulty);
      
      // 确保难度系数不低于前一题
      if (_history.isNotEmpty) {
        double previousDifficulty = _history.last.difficulty;
        if (difficulty < previousDifficulty) {
          difficulty = previousDifficulty;
        }
      }
      
      _history.add(TrialRecord(
          level: _currentLevelIdx == -1 ? 0 : _currentLevelIdx+1,
          difficulty: difficulty,
          rows: _currentRows, cols: _currentCols,
          duration: _trialSecondsElapsed, moves: _moves, errors: _errors,
          isCompleted: false, score: 0
      ));
    }

    bool exportReport = await globalState.initParams();
    
    // ===== 关键修复：无条件停止录制 =====
    // 只要有录制在进行，就必须停止，不管设备是否还连接
    print('🛑 [Card] _finishAssessment 被调用，准备停止录制');
    await RecordManager.instance.safeStopRecord();
    
    if (exportReport) {
      Navigator.pushReplacement(
          context,
          MaterialPageRoute(
              builder: (_) => ReportPage(
                  history: _history,
                  endReason: reason,
                  totalTimeUsed: widget.config.maxDurationSeconds -
                      _remainingTotalTime)));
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
    _globalTimer?.cancel();
    _gameTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
              icon: const Icon(Icons.close),
              onPressed: () => _finishAssessment("用户提前终止")),
          title: Text(
              "进度: ${_completedTrialsCount + 1} / ${widget.config.maxTrials}"),
          actions: [
            Center(
              child: Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Text(
                  "${_remainingTotalTime}s",
                  style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: _remainingTotalTime < 30
                          ? Colors.red
                          : AppStyle.primaryBlue),
                ),
              ),
            )
          ],
        ),
        body: Column(
          children: [
            // 状态栏
            Container(
              padding:
                  const EdgeInsets.symmetric(vertical: 12, horizontal: 24),
              color: Colors.white,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildStatItem(
                      Icons.grid_view, "${_currentRows}x$_currentCols"),
                  _buildStatItem(Icons.touch_app, "$_moves 步"),
                  _buildStatItem(Icons.warning_amber, "$_errors 误"),
                ],
              ),
            ),

            Expanded(
              child: Column(
                children: [
                  // 预看模式下显示倒计时
                  if (_isPeekMode)
                    Container(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        children: [
                          const Icon(Icons.visibility,
                              size: 40, color: AppStyle.primaryBlue),
                          const SizedBox(height: 8),
                          Text("记忆时间",
                              style: TextStyle(
                                  fontSize: 16, color: Colors.grey[600])),
                          Text("$_peekSecondsLeft",
                              style: const TextStyle(
                                  fontSize: 30,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF2B2D42))),
                        ],
                      ),
                    ),
                  
                  // 始终显示卡片网格
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: AspectRatio(
                        // 根据行数和列数动态调整比例，确保所有卡片都能显示
                        aspectRatio: (_currentCols / _currentRows) * 0.8, // 调整比例，增加高度
                        child: GridView.builder(
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: _currentCols,
                            crossAxisSpacing: 8,
                            mainAxisSpacing: 8,
                            childAspectRatio: 0.85,
                          ),
                          itemCount: _cards.length,
                          itemBuilder: (ctx, idx) =>
                              _buildCard(_cards[idx], idx),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildCard(CardModel card, int index) {
    bool showFace = card.isFaceUp || card.isMatched || _isPeekMode;
    return GestureDetector(
      onTap: () => _onCardTap(index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        decoration: BoxDecoration(
          color: showFace ? Colors.white : AppStyle.primaryBlue,
          borderRadius: BorderRadius.circular(8),
          border: showFace ? Border.all(color: AppStyle.primaryBlue, width: 2) : null,
          boxShadow: [
            // 修复：withOpacity -> withValues
            BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 4, offset: const Offset(0,2))
          ],
        ),
        child: Center(
          child: showFace
              ? Icon(card.icon, size: 32, color: card.isMatched ? Colors.grey[300] : AppStyle.primaryBlue)
              : const Icon(Icons.help_outline, color: Colors.white24, size: 24),
        ),
      ),
    );
  }

  Widget _buildStatItem(IconData icon, String text) {
    return Row(children: [ Icon(icon, size: 16, color: Colors.grey), const SizedBox(width:4), Text(text, style: const TextStyle(fontWeight: FontWeight.bold))]);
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
// 4. 结果报告页 (ReportPage)
// ==========================================

class ReportPage extends StatelessWidget {
  final List<TrialRecord> history;
  final String endReason;
  final int totalTimeUsed;

  const ReportPage({
    super.key,
    required this.history,
    required this.endReason,
    required this.totalTimeUsed
  });

  @override
  Widget build(BuildContext context) {

    // 计算总分
    double totalScore = history.fold(0.0, (sum, item) => sum + item.score);
    int validTrials = history.where((t) => t.isCompleted).length;
    double accuracy = validTrials > 0
        ? history.where((t)=>t.isCompleted).map((t) => 1.0 - (t.errors / max(1, t.moves))).reduce((a,b)=>a+b) / validTrials
        : 0;
    return Scaffold(
      appBar: AppBar(title: const Text("测评报告"), automaticallyImplyLeading: false),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Icon(Icons.assignment_turned_in, size: 80, color: AppStyle.primaryBlue),
            const SizedBox(height: 16),
            Text("综合得分", style: TextStyle(color: Colors.grey[600], fontSize: 16)),
            Text(totalScore.toInt().toString(), style: const TextStyle(fontSize: 48, fontWeight: FontWeight.bold, color: Color(0xFF2B2D42))),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                  color: const Color(0xFFEBE9FE),
                  borderRadius: BorderRadius.circular(20)
              ),
              child: Text(endReason, style: const TextStyle(color: AppStyle.primaryBlue, fontWeight: FontWeight.bold, fontSize: 12)),
            ),

            const SizedBox(height: 32),

            _buildStatGrid(validTrials, accuracy, totalTimeUsed),

            const SizedBox(height: 32),
            const Align(alignment: Alignment.centerLeft, child: Text("难度表现趋势", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
            const SizedBox(height: 16),
            _buildChart(history),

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
                onPressed: () => context.go('/'), // 返回到Config，因为之前的路由被Replace了，这里pop可能需要调整，或者这里直接pushConfig
                child: const Text("返回主页"),
              ),
            ),
            TextButton(
                onPressed: (){
                  context.pop('/card_instruction_page');
                },
                child: const Text("重新测评")
            )
          ],
        ),
      ),
    );
  }

  Widget _buildStatGrid(int trials, double acc, int time) {
    return Row(
      children: [
        _buildStatCard("完成题目", "$trials 局"),
        const SizedBox(width: 12),
        _buildStatCard("平均准确率", "${(acc*100).toInt()}%"),
        const SizedBox(width: 12),
        _buildStatCard("总耗时", "${time}s"),
      ],
    );
  }

  Widget _buildStatCard(String title, String val) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
        child: Column(
          children: [
            Text(title, style: TextStyle(fontSize: 12, color: Colors.grey[600])),
            const SizedBox(height: 4),
            Text(val, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF2B2D42))),
          ],
        ),
      ),
    );
  }

  Widget _buildChart(List<TrialRecord> data) {
    if (data.isEmpty) return const SizedBox();

    // 简单的柱状图模拟
    double maxScore = data.map((e)=>e.score).fold(0.0, max);
    if(maxScore == 0) maxScore = 1;

    return Container(
      // height: 200,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: data.asMap().entries.map((entry) {
          int idx = entry.key;
          TrialRecord t = entry.value;
          double h = (t.score / maxScore) * 140; // max height 140
          return Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              // 柱子上的难度标记（显示难度系数，保留1位小数）
              Text("${t.difficulty.toStringAsFixed(1)}", style: const TextStyle(fontSize: 10, color: Colors.grey)),
              const SizedBox(height: 4),
              // 柱子
              Container(
                width: 20,
                height: max(4, h),
                decoration: BoxDecoration(
                    color: t.isCompleted ? AppStyle.primaryBlue : Colors.grey[300],
                    borderRadius: BorderRadius.circular(4)
                ),
              ),
              const SizedBox(height: 8),
              Text((idx+1).toString(), style: const TextStyle(fontSize: 10)),
            ],
          );
        }).toList(),
      ),
    );
  }
}

// 辅助类：卡片
class CardModel {
  final int id;
  final IconData icon;
  bool isFaceUp;
  bool isMatched;

  CardModel({
    required this.id,
    required this.icon,
    this.isFaceUp = false,
    this.isMatched = false
  });
}

// 辅助函数：图标库
List<IconData> _getIcons(int count) {
  List<IconData> pool = [
    Icons.pets, Icons.ac_unit, Icons.anchor, Icons.bolt,
    Icons.bug_report, Icons.cake, Icons.eco, Icons.flight,
    Icons.lightbulb, Icons.music_note, Icons.star, Icons.water_drop,
    Icons.favorite, Icons.home, Icons.face, Icons.rocket,
    Icons.shopping_cart, Icons.camera_alt,
  ];
  // 如果不够就循环用
  while (pool.length < count) {
    pool.addAll(pool);
  }
  return pool.sublist(0, count);
}
