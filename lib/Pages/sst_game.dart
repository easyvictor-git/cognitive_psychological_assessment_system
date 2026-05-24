import 'dart:async';
import 'dart:math';
import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../Colors/app_style.dart';
import '../Common/Utils/paradigm_eeg_session_tracker.dart';
import '../Common/Utils/record_manager.dart';
import '../Controller/sst_behavior_controller.dart';
import '../Controller/sst_staircase_controller.dart';
import '../States/global_state.dart';
// =============================================================================
// 1. SST 常量配置（独立于 GlobalSettingsData）
// =============================================================================

class SSTConstants {
  // 总试次数
  static const int TOTAL_TRIALS = 200;
  
  // Block 数量
  static const int TOTAL_BLOCKS = 2;
  
  // 每个Block的试次数
  static const int TRIALS_PER_BLOCK = 100;
  
  // 初始停止信号延迟 (SSD) - 毫秒
  static const int INITIAL_SSD_MS = 250;
  
  // SSD 调整步长 - 毫秒
  static const int SSD_STEP_MS = 50;
  
  // SSD 最小值和最大值
  static const int SSD_MIN_MS = 50;
  static const int SSD_MAX_MS = 700;
  
  // Go试次占比 (约75%)
  static const double GO_TRIAL_RATIO = 0.75;
  
  // 弹性基准时间轴 - 毫秒
  static const int BASE_DISPLAY_TIME_MS = 800;
  
  // Stop信号强制显示时间 - 毫秒
  static const int STOP_SIGNAL_FORCED_DISPLAY_MS = 300;
  
  // 刺激呈现时间 (毫秒) - Go刺激最大等待时间 (保留用于兼容)
  static const int STIMULUS_DURATION_MS = 1000;
  
  // 停止信号呈现时间 (毫秒) (保留用于兼容)
  static const int STOP_SIGNAL_DURATION_MS = 300;
}

class SSTTaskConfig {
  bool useIndependentSettings;
  int totalTrials;
  int totalBlocks;
  int initialSsd;
  int randomMinSsd;
  int randomMaxSsd;
  double goRatio;
  SsdMode ssdMode;

  SSTTaskConfig({
    this.useIndependentSettings = true,
    this.totalTrials = 200,
    this.totalBlocks = 2,
    this.initialSsd = 250,
    this.randomMinSsd = 50,
    this.randomMaxSsd = 700,
    this.goRatio = 0.75,
    this.ssdMode = SsdMode.adaptive,
  });
}

// =============================================================================
// 2. 数据模型
// =============================================================================

enum SSTTrialType {
  go,     // Go试次 - 需要反应
  stop,   // Stop试次 - 需要抑制
}

enum SSTOutcome {
  goCorrect,      // Go正确反应
  goOmission,     // Go漏报（未反应）
  wrongResponse,  // Go错误方向反应
  stopSuccess,    // Stop成功抑制
  stopFailure,    // Stop失败抑制（错误反应）
}

enum SSTUserChoice {
  left,
  right,
}

class SSTTrialResult {
  final int trialNumber;
  final int blockNumber;
  final SSTTrialType trialType;
  final int ssd; // Stop Signal Delay
  final bool userResponded;
  final int? reactionTimeMs;
  final SSTOutcome outcome;
  final DateTime stimulusOnset;
  final DateTime? stopSignalOnset;
  final DateTime? responseTime;
  final SSTUserChoice? userChoice;

  SSTTrialResult({
    required this.trialNumber,
    required this.blockNumber,
    required this.trialType,
    required this.ssd,
    required this.userResponded,
    this.reactionTimeMs,
    required this.outcome,
    required this.stimulusOnset,
    this.stopSignalOnset,
    this.responseTime,
    this.userChoice,
  });

  bool get isCorrect => 
    outcome == SSTOutcome.goCorrect || 
    outcome == SSTOutcome.stopSuccess;
}

// =============================================================================
// 3. 配置页面
// =============================================================================

class SSTPage extends StatelessWidget {
  const SSTPage({super.key});

  @override
  Widget build(BuildContext context) {
    final fromSetting = context.watch<GlobalState>().fromSetting;
    if (fromSetting) {
      return const SSTConfigurationView();
    }
    // 正式评估入口：直接进入教学说明页，跳过参数配置
    return SSTTutorialView(config: SSTTaskConfig());
  }
}

class SSTConfigurationView extends StatefulWidget {
  const SSTConfigurationView({super.key});

  @override
  State<SSTConfigurationView> createState() => _SSTConfigurationViewState();
}

class _SSTConfigurationViewState extends State<SSTConfigurationView> {
  final SSTTaskConfig _config = SSTTaskConfig();

  @override
  Widget build(BuildContext context) {
    bool fromSetting = context.watch<GlobalState>().fromSetting;

    return Scaffold(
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
                    decoration: BoxDecoration(
                      color: Colors.blue[50],
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.stop_circle, color: Colors.red, size: 32),
                  ),
                  const SizedBox(width: 16),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "停止信号任务 (SST)",
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        SizedBox(height: 4),
                        Text(
                          "评估反应抑制能力，测量停止信号反应时 (SSRT)。\n"
                          "当看到黑色箭头时点击对应左右半屏，若箭头变红则立即抑制反应。",
                          style: TextStyle(
                            color: AppStyle.textSub,
                            fontSize: 13,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: AppStyle.cardDecoration,
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  "断开全局设置（独立运行模式）",
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: const Text(
                  "开启后将忽略全局题数与时间限制，完全使用下方 SST 专属配置",
                  style: TextStyle(fontSize: 12),
                ),
                value: _config.useIndependentSettings,
                onChanged: (v) {
                  setState(() {
                    _config.useIndependentSettings = v;
                  });
                },
              ),
            ),
            const SizedBox(height: 20),

            // 参数配置卡片
            Container(
              padding: const EdgeInsets.all(20),
              decoration: AppStyle.cardDecoration,
              width: double.infinity,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "任务参数",
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _config.useIndependentSettings
                        ? "当前为独立运行模式，可调节下列参数。"
                        : "当前跟随全局设置，下列参数仅展示不可修改。",
                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                  ),
                  const SizedBox(height: 16),
                  _buildSliderSetting(
                    label: "总试次数",
                    valueText: "${_config.totalTrials} 次",
                    value: _config.totalTrials.toDouble(),
                    min: 10,
                    max: 400,
                    divisions: 39,
                    enabled: _config.useIndependentSettings,
                    onChanged: (value) {
                      setState(() {
                        _config.totalTrials = (value ~/ 10) * 10;
                      });
                    },
                  ),
                  const SizedBox(height: 12),
                  _buildSliderSetting(
                    label: "Block数量",
                    valueText: "${_config.totalBlocks} 个",
                    value: _config.totalBlocks.toDouble(),
                    min: 1,
                    max: 6,
                    divisions: 5,
                    enabled: _config.useIndependentSettings,
                    onChanged: (value) {
                      setState(() {
                        _config.totalBlocks = value.round();
                      });
                    },
                  ),
                  const SizedBox(height: 12),
                  _buildSliderSetting(
                    label: "Go试次占比",
                    valueText: "${(_config.goRatio * 100).toStringAsFixed(0)}%",
                    value: _config.goRatio,
                    min: 0.6,
                    max: 0.85,
                    divisions: 25,
                    enabled: _config.useIndependentSettings,
                    onChanged: (value) {
                      setState(() {
                        _config.goRatio = value;
                      });
                    },
                  ),
                  const SizedBox(height: 12),
                  _buildSliderSetting(
                    label: _config.ssdMode == SsdMode.random ? "随机 SSD 上限 (Max SSD)" : "初始SSD",
                    valueText: "${(_config.ssdMode == SsdMode.random ? _config.randomMaxSsd : _config.initialSsd)} ms",
                    value: (_config.ssdMode == SsdMode.random ? _config.randomMaxSsd : _config.initialSsd).toDouble(),
                    min: 50,
                    max: 800,
                    divisions: 15,
                    enabled: _config.useIndependentSettings,
                    onChanged: (value) {
                      setState(() {
                        final clampedValue = ((value ~/ 50) * 50).clamp(50, 800);
                        if (_config.ssdMode == SsdMode.random) {
                          _config.randomMaxSsd = clampedValue;
                        } else {
                          _config.initialSsd = clampedValue;
                        }
                      });
                    },
                  ),
                  const SizedBox(height: 12),
                  
                  // 随机模式下显示下限滑块
                  if (_config.ssdMode == SsdMode.random)
                    _buildSliderSetting(
                      label: "随机 SSD 下限 (Min SSD)",
                      valueText: "${_config.randomMinSsd} ms",
                      value: _config.randomMinSsd.toDouble(),
                      min: 50,
                      max: 400,
                      divisions: 7,
                      enabled: _config.useIndependentSettings,
                      onChanged: (value) {
                        setState(() {
                          _config.randomMinSsd = ((value ~/ 50) * 50).clamp(50, 400);
                          // 确保下限不超过上限
                          if (_config.randomMinSsd > _config.randomMaxSsd) {
                            _config.randomMinSsd = _config.randomMaxSsd;
                          }
                        });
                      },
                    ),
                  SizedBox(height: _config.ssdMode == SsdMode.random ? 16 : 12),
                  DropdownButtonFormField<SsdMode>(
                    value: _config.ssdMode,
                    decoration: const InputDecoration(
                      labelText: "SSD模式",
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: SsdMode.adaptive,
                        child: Text("自适应模式 (Adaptive)"),
                      ),
                      DropdownMenuItem(
                        value: SsdMode.random,
                        child: Text("随机模式 (Random)"),
                      ),
                    ],
                    onChanged: _config.useIndependentSettings
                        ? (value) {
                            if (value == null) return;
                            setState(() {
                              _config.ssdMode = value;
                            });
                          }
                        : null,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _config.ssdMode == SsdMode.adaptive
                        ? "说明: 自适应模式采用阶梯法动态调整SSD（成功+50ms，失败-50ms），目标停止成功率约50%。SSD上限700ms。"
                        : "说明: 随机模式在 50-700ms 范围按 50ms 步长随机抽取SSD。",
                    style: const TextStyle(fontSize: 12, color: AppStyle.textSub),
                  ),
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
                      EasyLoading.showToast("参数已保存");
                    } else {
                      _startTutorial();
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppStyle.primaryBlue,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 2,
                  ),
                  child: Text(
                    fromSetting ? "保存" : "进入测评说明",
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildSliderSetting({
    required String label,
    required String valueText,
    required double value,
    required double min,
    required double max,
    required int divisions,
    required bool enabled,
    required ValueChanged<double> onChanged,
  }) {
    final activeColor = enabled ? AppStyle.primaryBlue : Colors.grey;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
            Text(
              valueText,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: activeColor,
              ),
            ),
          ],
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            disabledActiveTrackColor: Colors.grey.shade400,
            disabledInactiveTrackColor: Colors.grey.shade300,
            disabledThumbColor: Colors.grey.shade500,
          ),
          child: Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            divisions: divisions,
            onChanged: enabled ? onChanged : null,
          ),
        ),
      ],
    );
  }

  void _startTutorial() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SSTTutorialView(config: _config),
      ),
    );
  }
}

// =============================================================================
// 4. 教程说明页面
// =============================================================================

class SSTTutorialView extends StatefulWidget {
  final SSTTaskConfig config;

  const SSTTutorialView({super.key, required this.config});

  @override
  State<SSTTutorialView> createState() => _SSTTutorialViewState();
}

class _SSTTutorialViewState extends State<SSTTutorialView> {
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
                width: 120, 
                height: 120,
                decoration: BoxDecoration(
                  color: Colors.blue[50], 
                  borderRadius: BorderRadius.circular(60)
                ),
                child: const Icon(Icons.stop_circle, size: 60, color: Colors.red),
              ),
              const SizedBox(height: 20),
              const Text(
                "停止信号任务说明", 
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)
              ),
              const SizedBox(height: 40),

              // Go试次说明
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.withOpacity(0.2)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05), 
                      blurRadius: 8, 
                      offset: const Offset(0, 2)
                    )
                  ],
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const SizedBox(
                          width: 60,
                          height: 60,
                          child: Icon(Icons.arrow_back, color: Colors.black, size: 54),
                        ),
                        const SizedBox(width: 16),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Go 信号", 
                                style: TextStyle(
                                  fontSize: 16, 
                                  fontWeight: FontWeight.bold, 
                                  color: Colors.green
                                )
                              ),
                              SizedBox(height: 4),
                              Text(
                                "看到黑色箭头后，立即点击对应的左右半屏区域！",
                                style: TextStyle(fontSize: 14),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              
              const SizedBox(height: 20),
              
              // Stop试次说明
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.withOpacity(0.2)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05), 
                      blurRadius: 8, 
                      offset: const Offset(0, 2)
                    )
                  ],
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const SizedBox(
                          width: 60,
                          height: 60,
                          child: Icon(Icons.arrow_back, color: Colors.red, size: 54),
                        ),
                        const SizedBox(width: 16),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Stop 信号", 
                                style: TextStyle(
                                  fontSize: 16, 
                                  fontWeight: FontWeight.bold, 
                                  color: Colors.red
                                )
                              ),
                              SizedBox(height: 4),
                              Text(
                                "箭头变为红色时，立即抑制反应，不要点击左右半屏区域！",
                                style: TextStyle(fontSize: 14),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 30),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9), 
                  borderRadius: BorderRadius.circular(12)
                ),
                child: Text(
                  "⚠ 注意：任务共 ${widget.config.totalTrials} 个试次，分为 ${widget.config.totalBlocks} 个Block。\n"
                  "请根据箭头方向点击对应的左右半屏区域；若箭头变红，请立即停止点击。",
                  style: const TextStyle(color: Color(0xFF475569), height: 1.5, fontSize: 13),
                  textAlign: TextAlign.center,
                ),
              ),
              
              const Spacer(),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: () async {
                    // 检查设备和启动录制
                    await _startGame();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppStyle.primaryBlue,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)
                    ),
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

  Future<void> _startGame() async {
    // 获取设备ID
    final deviceId = await _getDeviceId();
    
    if (deviceId.isEmpty) {
      EasyLoading.showToast("请添加设备");
      return;
    }
    
    if (!GlobalState.getInstance().isDeviceConnected(deviceId)) {
      EasyLoading.showToast("请连接设备");
      return;
    }
    
    // 启动脑电记录
    bool success = await RecordManager.instance.safeStartRecord();
    if (!success) {
      EasyLoading.showToast("录制启动失败");
      return;
    }
    
    // 跳转到游戏页面
    if (mounted) {
      Navigator.push(
        context, 
        MaterialPageRoute(
          builder: (context) => SSTGameEngine(config: widget.config)
        )
      );
    }
  }

  Future<String> _getDeviceId() async {
    final defaultParams = {'deviceId': ""};
    final params = await GlobalState.getInstance().loadGameParams(
      'common_params_deviceId', 
      defaultParams
    );
    return params['deviceId'] as String? ?? "";
  }
}

// =============================================================================
// 5. 游戏引擎
// =============================================================================

class SSTGameEngine extends StatefulWidget {
  final SSTTaskConfig config;

  const SSTGameEngine({super.key, required this.config});

  @override
  State<SSTGameEngine> createState() => _SSTGameEngineState();
}

class _SSTGameEngineState extends State<SSTGameEngine> {
  // 任务状态
  bool _isGameActive = true;
  int _currentTrial = 0;
  int _currentBlock = 1;
  late final SSTStaircaseController _ssdController;
  int _currentTrialSsd = 250;
  
  // 试次数据列表
  final List<SSTTrialResult> _trialResults = [];
  
  // 预生成的试次序列
  late final List<SSTTrialType> _trialSequence;
  
  // 当前试次状态
  bool _isStimulusVisible = false;
  bool _isStopSignalVisible = false;
  bool _hasResponded = false;
  IconData? _currentArrow;
  DateTime? _stimulusOnsetTime;
  DateTime? _stopSignalOnsetTime;
  DateTime? _responseTime;
  SSTTrialType? _currentTrialType;
  Timer? _stimulusTimer;
  Timer? _stopSignalTimer;
  Timer? _nextTrialTimer;

  // SSTBehaviorController
  final SSTBehaviorController _behaviorController = SSTBehaviorController();
  DateTime? _gameStartTime;
  SSTUserChoice? _currentUserChoice;
  double _leftTapFeedbackOpacity = 0;
  double _rightTapFeedbackOpacity = 0;

  // 屏幕单帧时长（ms），用于写入 JSON 时补偿渲染管线延迟
  double _frameCompensationMs = 16.67; // 默认 60Hz

  @override
  void initState() {
    super.initState();
    _gameStartTime = DateTime.now();
    final guineaPigId = GuineaPigCtl.instance.getCurrentGuineaPig().data?.id;
    ParadigmEegSessionTracker.instance.startSession(
      paradigmName: 'SST',
      sessionId: _gameStartTime!.millisecondsSinceEpoch.toString(),
      totalBlocks: widget.config.totalBlocks,
      guineaPigId: guineaPigId,
    );
    _detectRefreshRate();
    _ssdController = SSTStaircaseController(
      mode: widget.config.ssdMode,
      currentSsd: widget.config.initialSsd,
      step: SSTConstants.SSD_STEP_MS,
      minSsd: SSTConstants.SSD_MIN_MS,
      maxSsd: SSTConstants.SSD_MAX_MS,
      randomMinSsd: widget.config.randomMinSsd,
      randomMaxSsd: widget.config.randomMaxSsd,
    );
    _currentTrialSsd = widget.config.initialSsd;
    _generateTrialSequence();
    _scheduleNextTrial();
  }
  
  /// 生成试次序列：精确包含 15 个 Go 和 5 个 Stop（以20为例）
  void _generateTrialSequence() {
    final totalTrials = widget.config.totalTrials;
    final goTrials = (totalTrials * widget.config.goRatio).round();
    final stopTrials = totalTrials - goTrials;
    
    _trialSequence = [
      ...List.generate(goTrials, (_) => SSTTrialType.go),
      ...List.generate(stopTrials, (_) => SSTTrialType.stop),
    ];
    
    _trialSequence.shuffle();
  }

  @override
  void dispose() {
    _cancelAllTimers();
    super.dispose();
  }

  void _cancelAllTimers() {
    _stimulusTimer?.cancel();
    _stopSignalTimer?.cancel();
    _nextTrialTimer?.cancel();
  }

  /// 检测屏幕刷新率，计算单帧补偿时长
  void _detectRefreshRate() {
    try {
      final displays = WidgetsBinding.instance.platformDispatcher.displays;
      if (displays.isNotEmpty) {
        final hz = displays.first.refreshRate;
        if (hz > 0) {
          _frameCompensationMs = 1000.0 / hz;
          print('[SST] 屏幕刷新率: ${hz.toStringAsFixed(1)}Hz，单帧补偿: ${_frameCompensationMs.toStringAsFixed(2)}ms');
        }
      }
    } catch (e) {
      print('[SST] 刷新率检测失败，使用默认60Hz: $e');
    }
  }

  /// 调度下一个试次
  void _scheduleNextTrial() async {
    if (!_isGameActive) return;
    
    final int trialsPerBlock =
        (widget.config.totalTrials ~/ widget.config.totalBlocks).clamp(1, 10000);

    // 检查是否完成所有试次
    if (_currentTrial >= widget.config.totalTrials) {
      _finishGame("完成所有试次");
      return;
    }

    // 检查是否需要切换Block
    if (_currentTrial > 0 && _currentTrial % trialsPerBlock == 0) {
      _currentBlock++;
      if (_currentBlock > widget.config.totalBlocks) {
        _finishGame("完成所有Block");
        return;
      }
      // 可以在这里添加Block间的休息提示
      await _showBlockRest();
    }
    
    if (!mounted || !_isGameActive) return;

    // 开始新试次（包含预注视阶段）
    _startTrial();
  }

  /// 显示Block休息提示
  Future<void> _showBlockRest() async {
    if (!mounted) return;

    final completedBlockIndex = _currentBlock - 1;
    await ParadigmEegSessionTracker.instance.recordBlockEndAndWriteManifest(
      blockIndex: completedBlockIndex,
    );
    await RecordManager.instance.safeStopRecord();

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text("休息片刻"),
        content: Text("第 $completedBlockIndex 个Block已完成，准备进入第 $_currentBlock 个Block。"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("继续"),
          ),
        ],
      ),
    );

    if (!mounted || !_isGameActive) return;

    final success = await RecordManager.instance.safeStartRecord();
    if (!success) {
      EasyLoading.showToast("录制启动失败");
    }
  }

  /// 开始一个试次
  Future<void> _startTrial() async {
    if (!mounted || !_isGameActive) return;

    _currentTrial++;

    // 从预生成的序列中获取试次类型
    if (_currentTrial <= _trialSequence.length) {
      _currentTrialType = _trialSequence[_currentTrial - 1];
    } else {
      // 如果超过预生成序列（异常情况），回退到随机生成
      _currentTrialType = Random().nextDouble() < widget.config.goRatio
          ? SSTTrialType.go
          : SSTTrialType.stop;
    }

    // 重置试次状态，进入预注视阶段（显示十字）
    _isStimulusVisible = true;
    _isStopSignalVisible = false;
    _hasResponded = false;
    _currentArrow = null;
    _stimulusOnsetTime = null;
    _stopSignalOnsetTime = null;
    _responseTime = null;
    _currentUserChoice = null;

    setState(() {});

    // 预注视随机时长 500-800ms
    final fixationMs = Random().nextInt(301) + 500;
    await Future.delayed(Duration(milliseconds: fixationMs));

    if (!mounted || !_isGameActive || _hasResponded) return;

    // 呈现箭头刺激并记录onset（在 vsync 驱动的帧完成后记录，消除 setState 到 vsync 的随机抖动）
    _currentArrow = Random().nextBool() ? Icons.arrow_back : Icons.arrow_forward;
    _currentTrialSsd = _ssdController.getSsd();
    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _stimulusOnsetTime = DateTime.now();
    });

    // 计算本试次的总显示时间
    // Go试次: 固定800ms
    // Stop试次: max(800, SSD + 300)
    final int totalDisplayTime;
    if (_currentTrialType == SSTTrialType.go) {
      totalDisplayTime = SSTConstants.BASE_DISPLAY_TIME_MS;
    } else {
      final stopSignalTotalTime = _currentTrialSsd + SSTConstants.STOP_SIGNAL_FORCED_DISPLAY_MS;
      totalDisplayTime = stopSignalTotalTime > SSTConstants.BASE_DISPLAY_TIME_MS
          ? stopSignalTotalTime
          : SSTConstants.BASE_DISPLAY_TIME_MS;
    }

    // 如果是Stop试次，设置停止信号定时器
    if (_currentTrialType == SSTTrialType.stop) {
      _stopSignalTimer = Timer(Duration(milliseconds: _currentTrialSsd), () {
        if (!mounted || !_isGameActive) return;
        _showStopSignal();
      });
    }

    // 设置刺激消失定时器（动态总显示时间）
    _stimulusTimer = Timer(
      Duration(milliseconds: totalDisplayTime),
      () {
        if (!mounted || !_isGameActive) return;
        _endTrial(false); // 时间到，检查_hasResponded确定实际响应状态
      },
    );
  }

  /// 显示停止信号
  void _showStopSignal() {
    if (!mounted || !_isGameActive || !_isStimulusVisible) return;
    
    _isStopSignalVisible = true;
    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _stopSignalOnsetTime = DateTime.now();
    });
    
    // 注意：不再需要单独的停止信号结束定时器
    // 因为在_startTrial中已经设置了基于动态补偿的总显示时间定时器
  }

  /// 处理用户点击（隐形左右半屏）
  void _handleTap(SSTUserChoice userChoice) {
    // fixation阶段（十字）不接受反应，避免策略性等待/提前按键污染RT
    if (!_isStimulusVisible || _hasResponded || _currentArrow == null) return;

    _hasResponded = true;
    _responseTime = DateTime.now();
    _currentUserChoice = userChoice;

    // 注意：取消定时器改为不取消
    // 根据新需求，无论用户是否点击，必须走完计算出的总显示时间
    // 仅提供视觉反馈，但不结束试次
    // _stimulusTimer?.cancel();
    // _stopSignalTimer?.cancel();

    // 点击反馈（0.1透明度）
    _showTapFeedback(userChoice);

    // 注意：不在此处调用_endTrial，让定时器自然结束
  }

  void _showTapFeedback(SSTUserChoice userChoice) {
    if (!mounted) return;
    setState(() {
      if (userChoice == SSTUserChoice.left) {
        _leftTapFeedbackOpacity = 0.1;
      } else {
        _rightTapFeedbackOpacity = 0.1;
      }
    });

    Future.delayed(const Duration(milliseconds: 90), () {
      if (!mounted) return;
      setState(() {
        _leftTapFeedbackOpacity = 0;
        _rightTapFeedbackOpacity = 0;
      });
    });
  }

  /// 结束试次
  Future<void> _endTrial(bool _) async {
    if (!mounted) return;

    // 实际用户响应状态（无论定时器触发还是按键触发，都以_hasResponded为准）
    final bool userResponded = _hasResponded;

    // 计算反应时
    int? rt;
    if (userResponded && _stimulusOnsetTime != null) {
      rt = _responseTime!.difference(_stimulusOnsetTime!).inMilliseconds;
    }
    
    // 确定结果
    SSTOutcome outcome;
    if (_currentTrialType == SSTTrialType.go) {
      if (!userResponded) {
        outcome = SSTOutcome.goOmission;
      } else {
        final expectedChoice = _currentArrow == Icons.arrow_back
            ? SSTUserChoice.left
            : SSTUserChoice.right;
        outcome = _currentUserChoice == expectedChoice
            ? SSTOutcome.goCorrect
            : SSTOutcome.wrongResponse;
      }
    } else {
      outcome = userResponded ? SSTOutcome.stopFailure : SSTOutcome.stopSuccess;
    }
    
    // 创建试次结果
    final result = SSTTrialResult(
      trialNumber: _currentTrial,
      blockNumber: _currentBlock,
      trialType: _currentTrialType!,
      ssd: _currentTrialSsd,
      userResponded: userResponded,
      reactionTimeMs: rt,
      outcome: outcome,
      stimulusOnset: _stimulusOnsetTime!,
      stopSignalOnset: _stopSignalOnsetTime,
      responseTime: _responseTime,
      userChoice: _currentUserChoice,
    );
    
    _trialResults.add(result);
    
    // 更新SSD（阶梯法）
    _updateSsd(outcome);
    
    // 隐藏刺激
    setState(() {
      _isStimulusVisible = false;
      _isStopSignalVisible = false;
      _currentArrow = null;
    });
    
    // 固定 200ms ITI 黑屏
    await Future.delayed(const Duration(milliseconds: 200));

    if (!mounted || !_isGameActive) return;

    // 调度下一个试次
    _scheduleNextTrial();
  }

  /// 更新SSD（阶梯法）
  void _updateSsd(SSTOutcome outcome) {
    if (_currentTrialType != SSTTrialType.stop) return;
    // 成功抑制传 true，失败传 false
    bool isSuccess = (outcome == SSTOutcome.stopSuccess);
    _ssdController.updateSsd(isSuccess);
  }

  /// 完成游戏
  Future<void> _finishGame(String reason) async {
    if (!_isGameActive) return;
    _isGameActive = false;
    _cancelAllTimers();
    
    print('🛑 [SST] 游戏结束: $reason');

    // 0. 在停止录制前捕获录制文件夹路径（safeStopRecord 后 currentRecord 会被清空）
    final recordingFolderPath = GlobalStates.instance.currentRecord?.storagePath;
    final currentPatientName = GuineaPigCtl.instance.getCurrentGuineaPig().data?.name;
    print('📁 [SST] 录制文件夹: ${recordingFolderPath ?? "未录制"}');

    // 最后一个 Block：写入清单后再 stop（与中间 Block 一致）
    await ParadigmEegSessionTracker.instance.recordBlockEndAndWriteManifest(
      blockIndex: widget.config.totalBlocks,
    );

    // 1. 停止脑电记录（SDK会自动上传脑电数据）
    print('🛑 [SST] 停止脑电记录...');
    await RecordManager.instance.safeStopRecord();
    
    // 等待一段时间，确保脑电数据上传完成
    await Future.delayed(const Duration(seconds: 1));
    
    // 2. 计算行为学指标
    final reportData = _calculateReportData();
    ParadigmEegSessionTracker.instance.setBehavioralRecordId(reportData.recordId);
    
    // 3. 仅在已选择被试者时保存行为学数据
    if (reportData.guineaPigId != null && reportData.guineaPigId!.isNotEmpty) {
      print('💾 [SST] 保存行为学数据（被试: ${reportData.guineaPigId}）...');
      final localId = await _behaviorController.saveToLocal(reportData);

      // 4. 将行为学JSON同步写入脑电录制文件夹（与 info.txt 同目录）
      if (recordingFolderPath != null && currentPatientName != null) {
        await ParadigmEegSessionTracker.instance.writeSessionManifestTo(
          recordingFolderPath,
        );
        final savedPath = await _behaviorController.saveToRecordingFolder(
          reportData,
          recordingFolderPath,
          currentPatientName,
          eegSessionMeta: ParadigmEegSessionTracker.instance.buildTrialsDataMetaExtension(),
        );
        if (savedPath != null) {
          print('📁 [SST] 行为学JSON路径: $savedPath');
        }
      }
      
      // 5. 尝试上传到云端
      print('☁️ [SST] 尝试上传行为学数据到云端...');
      final uploadSuccess = await _behaviorController.uploadToCloud(
        localId,
        eegSessionMeta: ParadigmEegSessionTracker.instance.buildTrialsDataMetaExtension(),
      );
      if (uploadSuccess) {
        print('✅ [SST] 行为学数据上传成功');
      } else {
        print('⚠️ [SST] 行为学数据上传失败，已保存到本地待同步');
      }
    } else {
      print('⚠️ [SST] 未选择被试者，跳过行为学数据保存');
    }

    ParadigmEegSessionTracker.instance.clear();
    
    // 5. 跳转到报告页面
    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => SSTReportView(
            results: _trialResults,
            reportData: reportData,
            endReason: reason,
          ),
        ),
      );
    }
  }

  /// 计算报告数据
  SSTReportData _calculateReportData() {
    // 从 SDK 获取当前被试者ID
    final currentPatientId = GuineaPigCtl.instance.getCurrentGuineaPig().data?.id;

    // 渲染管线补偿：postFrameCallback 记录的时间戳比像素实际点亮早约 1 帧
    // 写入 JSON 时加上单帧时长，使时间戳对齐真实显示时刻
    final int compMs = _frameCompensationMs.round();

    return _behaviorController.calculateMetrics(
      trials: _trialResults.map((r) => SSTTrialData(
        trialIndex: r.trialNumber,
        blockIndex: r.blockNumber,
        condition: r.trialType == SSTTrialType.go ? 'Go' : 'Stop',
        ssd: r.ssd,
        startTime: r.stimulusOnset.millisecondsSinceEpoch + compMs,
        triggerTime: (r.stopSignalOnset ?? r.stimulusOnset).millisecondsSinceEpoch + compMs,
        rt: r.reactionTimeMs != null ? (r.reactionTimeMs! - compMs).clamp(1, 99999) : null,
        userChoice: r.userChoice?.name,
        isCorrect: r.isCorrect,
        outcome: r.outcome.name,
      )).toList(),
      totalBlocks: widget.config.totalBlocks,
      initialSsd: widget.config.initialSsd,
      recordId: DateTime.now().millisecondsSinceEpoch.toString(),
      guineaPigId: currentPatientId,
      sessionId: _gameStartTime?.millisecondsSinceEpoch.toString(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        // 禁止返回，必须通过结束游戏
        return false;
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => _finishGame("用户主动退出"),
            tooltip: "结束测评",
          ),
          title: Text("SST进行中 $_currentTrial/${widget.config.totalTrials}"),
          actions: [
            Center(
              child: Padding(
                padding: const EdgeInsets.only(right: 16.0),
                child: Text(
                  "SSD: ${_ssdController.currentSsd}ms",
                  style: const TextStyle(
                    fontWeight: FontWeight.bold, 
                    fontSize: 12
                  ),
                ),
              ),
            ),
          ],
        ),
        body: Stack(
          children: [
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _handleTap(SSTUserChoice.left),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 80),
                      color: Colors.grey.withOpacity(_leftTapFeedbackOpacity),
                    ),
                  ),
                ),
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _handleTap(SSTUserChoice.right),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 80),
                      color: Colors.grey.withOpacity(_rightTapFeedbackOpacity),
                    ),
                  ),
                ),
              ],
            ),
            Center(
              child: IgnorePointer(
                child: _buildStimulus(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStimulus() {
    if (!_isStimulusVisible) {
      return Container(); // 空白屏幕
    }

    if (_currentArrow == null) {
      return const Text(
        "+",
        style: TextStyle(
          color: Colors.black,
          fontSize: 120,
          fontWeight: FontWeight.bold,
        ),
      );
    }

    return Icon(
      _currentArrow,
      size: 250,
      color: _isStopSignalVisible ? Colors.red : Colors.black,
    );
  }
}

// =============================================================================
// 6. 报告页面
// =============================================================================

class SSTReportView extends StatelessWidget {
  final List<SSTTrialResult> results;
  final SSTReportData reportData;
  final String endReason;

  const SSTReportView({
    super.key,
    required this.results,
    required this.reportData,
    required this.endReason,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("SST 测评报告")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            // 得分卡片
            Container(
              padding: const EdgeInsets.all(30),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF3B82F6), Color(0xFF2563EB)]
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.blue.withOpacity(0.3), 
                    blurRadius: 20, 
                    offset: const Offset(0, 10)
                  )
                ],
              ),
              child: Column(
                children: [
                  const Text(
                    "SSRT 估计值", 
                    style: TextStyle(color: Colors.white70, fontSize: 16)
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "${reportData.ssrtEstimated.toStringAsFixed(0)} ms",
                    style: const TextStyle(
                      color: Colors.white, 
                      fontSize: 48, 
                      fontWeight: FontWeight.bold
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12, 
                      vertical: 6
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2), 
                      borderRadius: BorderRadius.circular(20)
                    ),
                    child: Text(
                      endReason, 
                      style: const TextStyle(color: Colors.white, fontSize: 12)
                    ),
                  )
                ],
              ),
            ),
            const SizedBox(height: 24),

            // 统计卡片
            Row(
              children: [
                _buildStatCard(
                  "Go正确率", 
                  "${(reportData.goAccuracy * 100).toStringAsFixed(1)}%", 
                  Icons.check_circle_outline, 
                  Colors.green
                ),
                const SizedBox(width: 16),
                _buildStatCard(
                  "停止成功率", 
                  "${(reportData.stopSuccessRate * 100).toStringAsFixed(1)}%", 
                  Icons.stop_circle_outlined, 
                  Colors.orange
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            Row(
              children: [
                _buildStatCard(
                  "Go平均RT", 
                  "${reportData.meanGoRt.toStringAsFixed(0)} ms", 
                  Icons.timer_outlined, 
                  Colors.blue
                ),
                const SizedBox(width: 16),
                _buildStatCard(
                  "最终SSD", 
                  "${reportData.ssdFinal.toStringAsFixed(0)} ms", 
                  Icons.trending_up, 
                  Colors.purple
                ),
              ],
            ),
            const SizedBox(height: 24),

            // 详细统计
            _buildDetailSection(),
            const SizedBox(height: 24),

            if (reportData.meanGoRt > 700 || reportData.hasOutlierRt || reportData.isDriftWarning) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.red, width: 1.5),
                ),
                child: const Text(
                  "警告：检测到被试反应时间存在过长趋势，请提醒其在下一次测试中尽可能快速按键，不要等待停止信号。",
                  style: TextStyle(
                    color: Colors.red,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    height: 1.5,
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],

            // 指标解读
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.grey[100], 
                borderRadius: BorderRadius.circular(16)
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text(
                    "指标解读", 
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)
                  ),
                  SizedBox(height: 10),
                  Text(
                    "• SSRT (停止信号反应时): 反映反应抑制能力的核心指标，值越小表示抑制能力越强。",
                    style: TextStyle(fontSize: 13, height: 1.4)
                  ),
                  Text(
                    "• Go正确率: 反映注意力和反应执行能力。",
                    style: TextStyle(fontSize: 13, height: 1.4)
                  ),
                  Text(
                    "• 停止成功率: 目标约为50%，通过阶梯法动态调整SSD实现。",
                    style: TextStyle(fontSize: 13, height: 1.4)
                  ),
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
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.1), 
              blurRadius: 10, 
              offset: const Offset(0, 4)
            )
          ],
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 30),
            const SizedBox(height: 10),
            Text(
              value, 
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)
            ),
            Text(
              title, 
              style: const TextStyle(color: Colors.grey, fontSize: 12)
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailSection() {
    // 统计各类型试次
    final goTrials = results.where((r) => r.trialType == SSTTrialType.go).toList();
    final stopTrials = results.where((r) => r.trialType == SSTTrialType.stop).toList();
    
    final goCorrect = goTrials.where((r) => r.outcome == SSTOutcome.goCorrect).length;
    final goOmission = goTrials.where((r) => r.outcome == SSTOutcome.goOmission).length;
    final goWrong = goTrials.where((r) => r.outcome == SSTOutcome.wrongResponse).length;
    final stopSuccess = stopTrials.where((r) => r.outcome == SSTOutcome.stopSuccess).length;
    final stopFailure = stopTrials.where((r) => r.outcome == SSTOutcome.stopFailure).length;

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
          const Text(
            "表现矩阵",
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)
          ),
          const SizedBox(height: 16),
          _buildMatrixRow(
            "Go试次 (${goTrials.length}次)",
            "正确反应: $goCorrect",
            "漏报: $goOmission",
            Colors.green,
            Colors.orange,
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              "错向反应: $goWrong",
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.deepOrange,
              ),
            ),
          ),
          const Divider(height: 24),
          _buildMatrixRow(
            "Stop试次 (${stopTrials.length}次)",
            "成功抑制: $stopSuccess",
            "失败抑制: $stopFailure",
            Colors.blue,
            Colors.red,
          ),
        ],
      ),
    );
  }

  Widget _buildMatrixRow(String title, String l1, String l2, Color c1, Color c2) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title, 
          style: const TextStyle(
            fontSize: 13, 
            fontWeight: FontWeight.w600, 
            color: Colors.black54
          )
        ),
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
}
