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

// 难度等级预设
class PresetLevel {
  final int level;
  final int rows;
  final int cols;
  final int prePeekTime; // 秒

  const PresetLevel(this.level, this.rows, this.cols, this.prePeekTime);
}

// 预设配置表
final List<PresetLevel> kPresets = [
  const PresetLevel(1, 2, 2, 3), // L1: 4张, 预看3s
  const PresetLevel(2, 2, 3, 3), // L2: 6张, 预看3s
  const PresetLevel(3, 3, 4, 4), // L3: 12张, 预看4s
  const PresetLevel(4, 4, 4, 5), // L4: 16张, 预看5s
  const PresetLevel(5, 4, 5, 5), // L5: 20张, 预看5s
  const PresetLevel(6, 6, 4, 6), // L6: 24张, 预看6s
  const PresetLevel(7, 6, 5, 8), // L7: 30张, 预看8s (极难)
];

// 用户的单局表现数据
class TrialRecord {
  final int level;
  final int rows;
  final int cols;
  final int duration; // 耗时(秒)
  final int moves; // 翻牌步数
  final int errors; // 错误次数 (moves - min_moves)
  final bool isCompleted;
  final double score; // 单局得分

  TrialRecord({
    required this.level,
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
  // Config 1 & 2
  double _maxDuration = 180;
  double _maxTrials = 10;

  // Config 3
  bool _useAdaptive = true;

  // Config 4 & 5 (互斥逻辑)
  int? _selectedPresetIndex = 0; // 默认 Level 1

  // 自定义参数缓冲
  int _customRows = 2;
  int _customCols = 2;
  int _customPeek = 1;

  @override
  void initState() {
    super.initState();
    initCardParams();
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
      'maxDuration': globalParams['maxGameTimeSec'] as int? ?? 120,
      'maxTrials': globalParams['maxGameTrials'] as int? ?? 20,
      'useAdaptive': globalParams['enableAutoProgression'] as bool? ?? true,
      'selectedPresetIndex': 0,
      'customRows': 2,
      'customCols': 2,
      'customPeek': 1, // 默认预看时间等级为1（对应1s）
    };

    final gameParams = await globalState.loadGameParams('card', defaultParams);

    setState(() {
      _maxDuration = (gameParams['maxDuration'] as num?)?.toDouble() ?? (globalParams['maxGameTimeSec'] as int? ?? 120).toDouble();
      _maxTrials = (gameParams['maxTrials'] as num?)?.toDouble() ?? (globalParams['maxGameTrials'] as int? ?? 20).toDouble();
      _useAdaptive = gameParams['useAdaptive'] as bool? ?? (globalParams['enableAutoProgression'] as bool? ?? false);
      
      // 处理 selectedPresetIndex：-1 表示自定义模式，应该设置为 null
      int? savedIndex = gameParams['selectedPresetIndex'] as int?;
      if (savedIndex == -1) {
        _selectedPresetIndex = null; // 自定义模式
      } else {
        _selectedPresetIndex = savedIndex ?? 0;
      }
      
      _customRows = gameParams['customRows'] as int? ?? 2;
      _customCols = gameParams['customCols'] as int? ?? 2;
      _customPeek = gameParams['customPeek'] as int? ?? 1;
      // // 如果选择了预设等级，应用预设参数
      // if (_selectedPresetIndex != null && _selectedPresetIndex! >= 0 && _selectedPresetIndex! < kPresets.length) {
      //   var p = kPresets[_selectedPresetIndex!];
      //   _customRows = p.rows;
      //   _customCols = p.cols;
      //   _customPeek = p.prePeekTime;
      // }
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

    final config = GameConfiguration(
        maxDurationSeconds: _maxDuration.toInt(),
        maxTrials: _maxTrials.toInt(),
        useAdaptive: _useAdaptive,
        startRows: _customRows,
        startCols: _customCols,
        startLevelIndex: _selectedPresetIndex ?? -1,
        prePeekTime: _customPeek
    );

    Navigator.push(context, MaterialPageRoute(builder: (_) => CardInstructionPage(config: config)));
  }

  void _onPresetChanged(int? index) {
    if (index == null) return;
    setState(() {
      _selectedPresetIndex = index;
      // 联动更新自定义参数
      var p = kPresets[index];
      _customRows = p.rows;
      _customCols = p.cols;
      _customPeek = p.prePeekTime;
    });
  }

  void _onCustomParamChanged() {
    // 一旦手动修改参数，取消等级选定
    setState(() {
      _selectedPresetIndex = null;
    });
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
                        Text("记忆翻盘测试", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        SizedBox(height: 4),
                        Text("考察视觉空间记忆与工作记忆能力。\n" +
                            "请记住卡片的位置，然后在翻牌阶段找出配对的卡片。\n" +
                            "支持自适应难度调节，可根据表现动态调整卡片数量和记忆时间。",
                            style: TextStyle(color: AppStyle.textSub, fontSize: 13, height: 1.4)),
                      ],
                    ),
                  )
                ],
              ),
            ),
            const SizedBox(height: 32),
            // _buildSectionHeader("基本限制"),
            // _buildSliderParams(
            //     "最大测评时长 (秒)",
            //     _maxDuration, 60, 600,
            //         (v) => setState(() => _maxDuration = v)
            // ),
            // _buildSliderParams(
            //     "最多题目数 (局)",
            //     _maxTrials, 1, 200,
            //         (v) => setState(() => _maxTrials = v),
            //     isInt: true
            // ),
            //
            // const SizedBox(height: 24),
            // 自适应难度设置
            _buildConfigCard(
              title: "自适应难度",
              child: SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text("开启自适应调节"),
                subtitle: const Text("根据表现自动升降级，或提前终止"),
                value: _useAdaptive,
                activeColor: AppStyle.primaryBlue,
                // 修复：activeColor 在部分版本弃用，移除后会自动使用 Theme 的种子色
                onChanged: (v) => setState(() => _useAdaptive = v),
              ),
            ),
            const SizedBox(height: 16),

            // // 下拉选择 Preset
            // Container(
            //   padding: const EdgeInsets.symmetric(horizontal: 16),
            //   decoration: BoxDecoration(
            //     color: Colors.white,
            //     borderRadius: BorderRadius.circular(12),
            //     border: Border.all(color: Colors.grey.shade300),
            //   ),
            //   child: DropdownButtonHideUnderline(
            //     child: DropdownButton<int>(
            //       isExpanded: true,
            //       value: _selectedPresetIndex,
            //       hint: const Text("自定义模式 (Custom)"),
            //       items: List.generate(kPresets.length, (index) {
            //         var p = kPresets[index];
            //         return DropdownMenuItem(
            //           value: index,
            //           child: Text("Level ${p.level} (${p.rows}x${p.cols}, 预看${p.prePeekTime}s)"),
            //         );
            //       }),
            //       onChanged: _onPresetChanged,
            //     ),
            //   ),
            // ),

            // 卡片对数选项
            _buildConfigCard(
              title: "卡片对数",
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 16),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        // 2对 (2x2)
                        Padding(
                          padding: const EdgeInsets.only(right: 8.0),
                          child: FilterChip(
                            label: Text("2对 (2x2)"),
                            selected: _customRows == 2 && _customCols == 2,
                            onSelected: (bool v) {
                              if (v) {
                                setState(() {
                                  _customRows = 2;
                                  _customCols = 2;
                                  _onCustomParamChanged();
                                });
                              }
                            },
                            checkmarkColor: Colors.white,
                            selectedColor: AppStyle.primaryBlue,
                            labelStyle: TextStyle(color: (_customRows == 2 && _customCols == 2) ? Colors.white : Colors.black),
                          ),
                        ),
                        // 3对 (2x3)
                        Padding(
                          padding: const EdgeInsets.only(right: 8.0),
                          child: FilterChip(
                            label: Text("3对 (2x3)"),
                            selected: _customRows == 2 && _customCols == 3,
                            onSelected: (bool v) {
                              if (v) {
                                setState(() {
                                  _customRows = 2;
                                  _customCols = 3;
                                  _onCustomParamChanged();
                                });
                              }
                            },
                            checkmarkColor: Colors.white,
                            selectedColor: AppStyle.primaryBlue,
                            labelStyle: TextStyle(color: (_customRows == 2 && _customCols == 3) ? Colors.white : Colors.black),
                          ),
                        ),
                        // 6对 (3x4)
                        Padding(
                          padding: const EdgeInsets.only(right: 8.0),
                          child: FilterChip(
                            label: Text("6对 (3x4)"),
                            selected: _customRows == 3 && _customCols == 4,
                            onSelected: (bool v) {
                              if (v) {
                                setState(() {
                                  _customRows = 3;
                                  _customCols = 4;
                                  _onCustomParamChanged();
                                });
                              }
                            },
                            checkmarkColor: Colors.white,
                            selectedColor: AppStyle.primaryBlue,
                            labelStyle: TextStyle(color: (_customRows == 3 && _customCols == 4) ? Colors.white : Colors.black),
                          ),
                        ),
                        // 8对 (4x4)
                        Padding(
                          padding: const EdgeInsets.only(right: 8.0),
                          child: FilterChip(
                            label: Text("8对 (4x4)"),
                            selected: _customRows == 4 && _customCols == 4,
                            onSelected: (bool v) {
                              if (v) {
                                setState(() {
                                  _customRows = 4;
                                  _customCols = 4;
                                  _onCustomParamChanged();
                                });
                              }
                            },
                            checkmarkColor: Colors.white,
                            selectedColor: AppStyle.primaryBlue,
                            labelStyle: TextStyle(color: (_customRows == 4 && _customCols == 4) ? Colors.white : Colors.black),
                          ),
                        ),
                        // 10对 (4x5)
                        Padding(
                          padding: const EdgeInsets.only(right: 8.0),
                          child: FilterChip(
                            label: Text("10对 (4x5)"),
                            selected: _customRows == 4 && _customCols == 5,
                            onSelected: (bool v) {
                              if (v) {
                                setState(() {
                                  _customRows = 4;
                                  _customCols = 5;
                                  _onCustomParamChanged();
                                });
                              }
                            },
                            checkmarkColor: Colors.white,
                            selectedColor: AppStyle.primaryBlue,
                            labelStyle: TextStyle(color: (_customRows == 4 && _customCols == 5) ? Colors.white : Colors.black),
                          ),
                        ),
                        // 15对 (5x6)
                        Padding(
                          padding: const EdgeInsets.only(right: 8.0),
                          child: FilterChip(
                            label: Text("15对 (5x6)"),
                            selected: _customRows == 5 && _customCols == 6,
                            onSelected: (bool v) {
                              if (v) {
                                setState(() {
                                  _customRows = 5;
                                  _customCols = 6;
                                  _onCustomParamChanged();
                                });
                              }
                            },
                            checkmarkColor: Colors.white,
                            selectedColor: AppStyle.primaryBlue,
                            labelStyle: TextStyle(color: (_customRows == 5 && _customCols == 6) ? Colors.white : Colors.black),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text("提示: 2对最简单，15对最复杂", style: TextStyle(fontSize: 12, color: AppStyle.textSub)),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // 预看时间选项
            _buildConfigCard(
              title: "预看时间",
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 16),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        // 1s
                        Padding(
                          padding: const EdgeInsets.only(right: 8.0),
                          child: FilterChip(
                            label: Text("1s"),
                            selected: _customPeek == 1,
                            onSelected: (bool v) {
                              if (v) {
                                setState(() {
                                  _customPeek = 1;
                                  _onCustomParamChanged();
                                });
                              }
                            },
                            checkmarkColor: Colors.white,
                            selectedColor: AppStyle.primaryBlue,
                            labelStyle: TextStyle(color: _customPeek == 1 ? Colors.white : Colors.black),
                          ),
                        ),
                        // 0.7s
                        Padding(
                          padding: const EdgeInsets.only(right: 8.0),
                          child: FilterChip(
                            label: Text("0.7s"),
                            selected: _customPeek == 0,
                            onSelected: (bool v) {
                              if (v) {
                                setState(() {
                                  _customPeek = 0;
                                  _onCustomParamChanged();
                                });
                              }
                            },
                            checkmarkColor: Colors.white,
                            selectedColor: AppStyle.primaryBlue,
                            labelStyle: TextStyle(color: _customPeek == 0 ? Colors.white : Colors.black),
                          ),
                        ),
                        // 0.4s
                        Padding(
                          padding: const EdgeInsets.only(right: 8.0),
                          child: FilterChip(
                            label: Text("0.4s"),
                            selected: _customPeek == -1,
                            onSelected: (bool v) {
                              if (v) {
                                setState(() {
                                  _customPeek = -1;
                                  _onCustomParamChanged();
                                });
                              }
                            },
                            checkmarkColor: Colors.white,
                            selectedColor: AppStyle.primaryBlue,
                            labelStyle: TextStyle(color: _customPeek == -1 ? Colors.white : Colors.black),
                          ),
                        ),
                        // 0.1s
                        Padding(
                          padding: const EdgeInsets.only(right: 8.0),
                          child: FilterChip(
                            label: Text("0.1s"),
                            selected: _customPeek == -2,
                            onSelected: (bool v) {
                              if (v) {
                                setState(() {
                                  _customPeek = -2;
                                  _onCustomParamChanged();
                                });
                              }
                            },
                            checkmarkColor: Colors.white,
                            selectedColor: AppStyle.primaryBlue,
                            labelStyle: TextStyle(color: _customPeek == -2 ? Colors.white : Colors.black),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text("提示: 1s最简单，0.1s最复杂", style: TextStyle(fontSize: 12, color: AppStyle.textSub)),
                ],
              ),
            ),

            const SizedBox(height: 30),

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
                    // 保存参数
                    globalState.saveGameParams("card", {
                      "maxDuration": _maxDuration.toInt(),
                      "maxTrials": _maxTrials.toInt(),
                      "useAdaptive": _useAdaptive,
                      "selectedPresetIndex": _selectedPresetIndex ?? -1, // null 保存为 -1 表示自定义模式
                      "customRows": _customRows,
                      "customCols": _customCols,
                      "customPeek": _customPeek,
                    });
                  } else {
                    // 调用开始游戏方法
                    _startGame();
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
      child: Text(
          title,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF2B2D42))
      ),
    );
  }

  Widget _buildSliderParams(String label, double val, double min, double max, Function(double) onChanged, {bool isInt = false}) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(color: Colors.grey)),
            Text(isInt ? val.toInt().toString() : "${val.toInt()}s", style: const TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        Slider(
            value: val,
            min: min,
            max: max,
            divisions: (max - min).toInt(),
            activeColor: AppStyle.primaryBlue,
            onChanged: onChanged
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


// ==========================================
// 2. 引导说明页 (CardInstructionPage)
// ==========================================

class CardInstructionPage extends StatefulWidget {
  final GameConfiguration config;
  const CardInstructionPage({super.key, required this.config});

  @override
  State<CardInstructionPage> createState() => _CardInstructionPageState();
}

class _CardInstructionPageState extends State<CardInstructionPage> {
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

                    Navigator.push(context, MaterialPageRoute(builder: (_) => GameEnginePage(config: widget.config)));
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
  
  // 动态难度调整状态
  List<int> _currentLevels = [1, 1]; // 当前难度等级 [卡片对数等级, 预看时间等级]
  final List<int> _maxLevels = [6, 4]; // 最大难度等级 [卡片对数等级, 预看时间等级]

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
    if (widget.config.startLevelIndex != -1) {
      _currentLevelIdx = widget.config.startLevelIndex;
      _applyPresetLevel(_currentLevelIdx);
    } else {
      _currentLevelIdx = -1; // 表示不在标准Preset轨道上，但我们可以尝试寻找最近的
      _currentRows = widget.config.startRows;
      _currentCols = widget.config.startCols;
      _currentPeek = widget.config.prePeekTime;
    }

    // 初始化动态难度调整状态
    _updateLevelsFromParams();

    _startGlobalTimer();
    _setupNewBoard();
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

  void _applyPresetLevel(int idx) {
    if (idx < 0) idx = 0;
    if (idx >= kPresets.length) idx = kPresets.length - 1;
    var p = kPresets[idx];
    _currentRows = p.rows;
    _currentCols = p.cols;
    _currentPeek = p.prePeekTime;
    _currentLevelIdx = idx;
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

      // 记录成绩
      _recordCurrentTrial(true);

      // 检查是否结束整个测评
      if (_completedTrialsCount >= widget.config.maxTrials) {
        _finishAssessment("已完成所有题目");
        return;
      }

      // 动态难度调整
      if (widget.config.useAdaptive) {
        // 计算错误率
        double errorRate = _moves > 0 ? _errors / _moves : 0;
        
        // 根据错误率决定难度调整方向
        String operation;
        if (errorRate < 0.2) {
          // 错误率低，表现良好，上升难度
          operation = 'up';
        } else if (errorRate > 0.5) {
          // 错误率高，表现较差，下降难度
          operation = 'down';
        } else {
          // 错误率适中，保持难度
          operation = 'stay';
        }
        
        // 调整难度，使用difficulty.dart中的算法
        if (operation == 'up' || operation == 'down') {
          _currentLevels = adjustDifficulty(_maxLevels, _currentLevels, operation);
          _updateParamsFromLevels();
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

    // 修复：pow返回num，需要转换为double
    double difficultyScore = (100 * pow(levelVal, 1.2)).toDouble();
    double errorDeduction = _errors * 10.0 * levelVal;
    double timeDeduction = _trialSecondsElapsed * 2.0;

    double finalScore = max(0, difficultyScore - errorDeduction - timeDeduction);

    _history.add(TrialRecord(
        level: levelVal,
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
      _history.add(TrialRecord(
          level: _currentLevelIdx == -1 ? 0 : _currentLevelIdx+1,
          rows: _currentRows, cols: _currentCols,
          duration: _trialSecondsElapsed, moves: _moves, errors: _errors,
          isCompleted: false, score: 0
      ));
    }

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
    return WillPopScope(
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
        onWillPop: () async {
          return false;
        });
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
              // 柱子上的难度标记
              Text("Lv.${t.level}", style: const TextStyle(fontSize: 10, color: Colors.grey)),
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
