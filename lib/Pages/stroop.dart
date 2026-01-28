import 'dart:async';
import 'dart:math';
import 'package:cognitive_psychological_assessment_system/Routers/router.dart';
import 'package:cognitive_psychological_assessment_system/Widget/commom_tip.dart';
import 'package:epstudio_sdk_flutter/epstudio_sdk_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../Colors/app_style.dart';
import '../States/global_state.dart';
import 'difficulty.dart';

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
  int _totalTrials = 20;
  int _startLevel = 4; // 默认第4级，对应1250ms
  bool _adaptiveEnabled = true;
  int _colorCount = 4; // 默认4种颜色
  double _conflictRate = 0.75; // 默认75%的概率不一致

  @override
  void initState() {
    // TODO: implement initState
    super.initState();

    initStroopParams();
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
    };
    final globalParams = await globalState.loadGameParams('common_params', globalDefaultParams);
    
    // 2. 加载游戏特定设置
    final defaultParams = {
      'totalTrials': globalParams['maxGameTrials'] as int? ?? 20,
      'startLevel': 4, // 默认第4级，对应1250ms
      'adaptiveEnabled': globalParams['enableAutoProgression'] as bool? ?? true,
      'colorCount': 4, // 默认4种颜色
      'conflictRate': 0.75, // 默认75%的概率不一致
    };
    final gameParams = await globalState.loadGameParams('stroop', defaultParams);

    setState(() {
      _totalTrials = gameParams['totalTrials'] as int? ?? (globalParams['maxGameTrials'] as int? ?? 20);
      _startLevel = gameParams['startLevel'] as int? ?? 1;
      _adaptiveEnabled = gameParams['adaptiveEnabled'] as bool? ?? (globalParams['enableAutoProgression'] as bool? ?? false);
      _colorCount = gameParams['colorCount'] as int? ?? 4;
      _conflictRate = gameParams['conflictRate'] as double? ?? 0.75;
    });
  }

  @override
  Widget build(BuildContext context) {
    bool fromSetting = context.select((GlobalState globalState) => globalState.fromSetting);
    // 使用 LayoutBuilder + SingleChildScrollView 解决高度溢出问题
    return Scaffold(
      backgroundColor: AppStyle.bg,
      // appBar: AppBar(
      //   backgroundColor: Colors.transparent,
      //   elevation: 0,
      //   centerTitle: true,
      //   title: Text(fromSetting ? "Stroop 任务配置" : "Stroop 任务", style: TextStyle(color: AppStyle.textMain, fontWeight: FontWeight.bold)),
      // ),
      body: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                                      Text("色词干扰测试", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                                      SizedBox(height: 4),
                                      Text("考察抑制控制与选择性注意。\n"
                                          "请忽略词语本身的意义，只关注它的印刷颜色。请又快又准地选择这个词语的颜色。\n"
                                          "(例如，您看到用蓝色印刷的“红”字时，正确答案是“蓝”。)",
                                          style: TextStyle(color: AppStyle.textSub, fontSize: 13, height: 1.4)),
                                    ],
                                  ),
                                )
                              ],
                            ),
                          ),
                          // const SizedBox(height: 32),

                          // // 配置项 1: 题目数量
                          // _buildConfigCard(
                          //     title: "自适应难度",
                          //     child: Column(
                          //       children: [
                          //         // Row(
                          //         //   mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          //         //   children: [
                          //         //     const Text("题目总数", style: TextStyle(fontWeight: FontWeight.w600)),
                          //         //     Text("$_totalTrials 题", style: const TextStyle(color: AppStyle.primaryBlue, fontWeight: FontWeight.bold)),
                          //         //   ],
                          //         // ),
                          //         // Slider(
                          //         //   value: _totalTrials.toDouble(),
                          //         //   min: 1,
                          //         //   max: 200,
                          //         //   divisions: 199,
                          //         //   activeColor: AppStyle.primaryBlue,
                          //         //   onChanged: (v) => setState(() => _totalTrials = v.toInt()),
                          //         // ),
                          //         // const Divider(height: 32, thickness: 0.5),
                          //         SwitchListTile(
                          //           title: const Text("自适应难度调节",
                          //               style: TextStyle(fontWeight: FontWeight.w600)),
                          //           subtitle: const Text("根据表现动态调整难度 (ABM)",
                          //               style:
                          //               TextStyle(fontSize: 12, color: AppStyle.textSub)),
                          //           value: _adaptiveEnabled,
                          //           // Fix: activeColor -> activeTrackColor
                          //           activeTrackColor: AppStyle.primaryBlue,
                          //           onChanged: (v) => setState(() => _adaptiveEnabled = v),
                          //         )
                          //       ],
                          //     )
                          // ),
                          const SizedBox(height: 16),
                          // 配置项 2: 时间难度等级
                          _buildConfigCard(
                              title: "时间难度等级 (Level)",
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text("选择起始时间难度等级", style: TextStyle(fontWeight: FontWeight.w600)),
                                  const SizedBox(height: 16),
                                  SingleChildScrollView(
                                    scrollDirection: Axis.horizontal,
                                    child: Row(
                                      children: List.generate(7, (index) {
                                        int level = index + 1;
                                        int timeMs = 2000 - (index * 250);
                                        bool selected = _startLevel == level;
                                        return Padding(
                                          padding: const EdgeInsets.only(right: 8.0),
                                          child: FilterChip(
                                            label: Text("Level $level ($timeMs ms)"),
                                            selected: selected,
                                            onSelected: (bool v) {
                                              if (v) {
                                                setState(() {
                                                  _startLevel = level;
                                                });
                                              }
                                            },
                                            checkmarkColor: Colors.white,
                                            selectedColor: AppStyle.primaryBlue,
                                            labelStyle: TextStyle(color: selected ? Colors.white : Colors.black),
                                          ),
                                        );
                                      }),
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  const Text("提示: 临床标准对应 Level 3 (1500ms), 高压模式对应 Level 7 (500ms)", style: TextStyle(fontSize: 12, color: AppStyle.textSub)),
                                ],
                              )
                          ),
                          const SizedBox(height: 16),
                          // 配置项 3: 颜色数量
                          _buildConfigCard(
                              title: "颜色数量",
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text("选择颜色数量", style: TextStyle(fontWeight: FontWeight.w600)),
                                  const SizedBox(height: 16),
                                  SingleChildScrollView(
                                    scrollDirection: Axis.horizontal,
                                    child: Row(
                                      children: [2, 3, 4, 5, 6].map((count) {
                                        bool selected = _colorCount == count;
                                        return Padding(
                                          padding: const EdgeInsets.only(right: 8.0),
                                          child: FilterChip(
                                            label: Text("$count 种颜色"),
                                            selected: selected,
                                            onSelected: (bool v) {
                                              if (v) {
                                                setState(() {
                                                  _colorCount = count;
                                                });
                                              }
                                            },
                                            checkmarkColor: Colors.white,
                                            selectedColor: AppStyle.primaryBlue,
                                            labelStyle: TextStyle(color: selected ? Colors.white : Colors.black),
                                          ),
                                        );
                                      }).toList(),
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  const Text("提示: 2种颜色最简单，6种颜色最复杂", style: TextStyle(fontSize: 12, color: AppStyle.textSub)),
                                ],
                              )
                          ),
                          const SizedBox(height: 16),
                          // 配置项 4: 冲突率设置
                          _buildConfigCard(
                              title: "冲突率设置",
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text("选择字意和颜色不一致的概率", style: TextStyle(fontWeight: FontWeight.w600)),
                                  const SizedBox(height: 16),
                                  SingleChildScrollView(
                                    scrollDirection: Axis.horizontal,
                                    child: Row(
                                      children: [0.25, 0.5, 0.75, 1.0].map((rate) {
                                        bool selected = _conflictRate == rate;
                                        return Padding(
                                          padding: const EdgeInsets.only(right: 8.0),
                                          child: FilterChip(
                                            label: Text("${(rate * 100).toInt()}%"),
                                            selected: selected,
                                            onSelected: (bool v) {
                                              if (v) {
                                                setState(() {
                                                  _conflictRate = rate;
                                                });
                                              }
                                            },
                                            checkmarkColor: Colors.white,
                                            selectedColor: AppStyle.primaryBlue,
                                            labelStyle: TextStyle(color: selected ? Colors.white : Colors.black),
                                          ),
                                        );
                                      }).toList(),
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  const Text("提示: 25%最简单，100%最复杂", style: TextStyle(fontSize: 12, color: AppStyle.textSub)),
                                ],
                              )
                          ),
                        ],
                      ) : Container(),
                      // 底部开始按钮区域
                      Column(
                        children: [
                          const SizedBox(height: 30),
                          SizedBox(
                            width: double.infinity,
                            height: 56,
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
                                    "totalTrials" : _totalTrials,
                                    "startLevel" : _startLevel,
                                    "colorCount" : _colorCount,
                                    "conflictRate" : _conflictRate
                                  });
                                } else {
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

                                  Navigator.push(context, MaterialPageRoute(builder: (context) => StroopGamePage(totalTrials: _totalTrials, timeDifficultyLevel: _startLevel, adaptiveEnabled: _adaptiveEnabled, colorCount: _colorCount, conflictRate: _conflictRate)));
                                }
                              },
                              child: Text(fromSetting ? "保存" : "开始测评", style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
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
}

// ================= 2. 引导说明页 (CardInstructionPage) =================

class StroopInstructionPage extends StatefulWidget {
  StroopInstructionPage({super.key, required this.totalTrials, required this.timeDifficultyLevel, required this.adaptiveEnabled, required this.colorCount, required this.conflictRate});
  int totalTrials;
  int timeDifficultyLevel;
  bool adaptiveEnabled;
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

                    Navigator.push(context, MaterialPageRoute(builder: (context) => StroopGamePage(totalTrials: widget.totalTrials, timeDifficultyLevel: widget.timeDifficultyLevel, adaptiveEnabled: widget.adaptiveEnabled, colorCount: widget.colorCount, conflictRate: widget.conflictRate)));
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
  int totalTrials;
  int timeDifficultyLevel;
  bool adaptiveEnabled;
  int colorCount;
  double conflictRate;
  StroopGamePage({super.key, required this.totalTrials, required this.timeDifficultyLevel, required this.adaptiveEnabled, required this.colorCount, required this.conflictRate});

  @override
  State<StroopGamePage> createState() => _StroopGamePageState();
}

class _StroopGamePageState extends State<StroopGamePage> with TickerProviderStateMixin {
  final List<TrialLog> _logs = [];

  int _currentStage = 1;
  List<int> _currentLevels = [4, 3, 3]; // 默认难度等级: [时间等级, 颜色等级, 冲突率等级]
  final List<int> _maxLevels = [7, 5, 4]; // 最大难度等级: [时间等级, 颜色等级, 冲突率等级]
  int _timeLimitMs = 3000;
  int _currentColorCount = 4;
  double _currentConflictRate = 0.75;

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
    // 根据widget参数初始化难度等级
    _currentLevels = [
      widget.timeDifficultyLevel,
      widget.colorCount - 1, // 颜色数量转换为等级 (2→1, 6→5)
      (widget.conflictRate / 0.25).round() // 冲突率转换为等级 (0.25→1, 1.0→4)
    ];
    
    // 根据难度等级更新参数
    _updateParamsFromLevels();
    
    _currentStage = 1;
    _timerController = AnimationController(vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _nextTrial();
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
    if (_trialsDone >= widget.totalTrials) {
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

    if (widget.adaptiveEnabled) {
      // 使用用户写的adjustDifficulty算法调整难度
      String operation = isCorrect ? "up" : "down";
      _currentLevels = adjustDifficulty(_maxLevels, _currentLevels, operation);
      // 根据新的难度等级更新参数
      _updateParamsFromLevels();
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
          title:  Text("任务进行中 ($_trialsDone/${widget.totalTrials})", style: const TextStyle(color: AppStyle.textSub, fontSize: 14)),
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
                        if (globalState.devicesList.any((element) => (element.address == params['deviceId']))) {
                          EasyLoading.show(status: "数据停止记录");
                          await EPStudioSdkFlutter.instance.stopRecord();
                          if (EasyLoading.isShow) {
                            EasyLoading.dismiss();
                          }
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
                Expanded(child: _buildStatBox("正确率", "${accuracy.toStringAsFixed(0)}%", Icons.check_circle, AppStyle.success)),
                const SizedBox(width: 12),
                Expanded(child: _buildStatBox("平均反应", "${avgRT}ms", Icons.timer, Colors.orange)),
                const SizedBox(width: 12),
                Expanded(child: _buildStatBox("最高难度", "Lv.${logs.map((e)=>e.stage).reduce(max)}", Icons.bar_chart, Colors.purple)),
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

  Widget _buildStatBox(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20),
      decoration: AppStyle.cardDecoration,
      child: Column(
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 12),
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
