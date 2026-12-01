import 'dart:async';
import 'dart:math';

import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../Colors/app_style.dart';
import '../Common/Utils/paradigm_tutorial_start.dart';
import '../Common/Utils/paradigm_game_helpers.dart';
import '../Common/Utils/record_manager.dart';
import '../Widget/paradigm_tutorial_page.dart';
import '../Widget/paradigm_participant_report.dart';
import '../Common/Algorithms/paradigm_display_eeg.dart';
import '../Common/Utils/paradigm_eeg_session_tracker.dart';
import '../Controller/mot_behavior_controller.dart';
import '../States/global_state.dart';
import 'mot_combined_rpt.dart';
import 'mot_task_config.dart';

export 'mot_task_config.dart';

// =============================================================================
// 1. 运行时模型
// =============================================================================

enum _MotPhase { fixation, cue, tracking, response, iti }

class _MotBall {
  final int id;
  double x;
  double y;
  double vx;
  double vy;
  bool isTarget;
  bool cueHighlight;
  bool selected;

  _MotBall({
    required this.id,
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.isTarget,
    this.cueHighlight = false,
    this.selected = false,
  });
}

class _TrialSpec {
  final int targetLoad;
  final bool isPractice;
  final int trialSeed;

  _TrialSpec({
    required this.targetLoad,
    required this.isPractice,
    required this.trialSeed,
  });
}

class _MotTrialResult {
  final int trialIndex;
  final int targetLoad;
  final bool isPractice;
  final List<int> targetBallIds;
  final List<int> selectedBallIds;
  final int correctCount;
  final int trialSeed;
  final DateTime? fixationOnset;
  final DateTime? fixationOffset;
  final DateTime cueOnset;
  final DateTime cueOffset;
  final DateTime motionOnset;
  final DateTime motionOffset;
  final DateTime? firstClickOnset;
  final DateTime? confirmOnset;
  final DateTime trialEnd;
  final List<MOTTrialClickData> clicks;
  final List<MOTTrajectoryFrameData> trajectory;

  _MotTrialResult({
    required this.trialIndex,
    required this.targetLoad,
    required this.isPractice,
    required this.targetBallIds,
    required this.selectedBallIds,
    required this.correctCount,
    required this.trialSeed,
    this.fixationOnset,
    this.fixationOffset,
    required this.cueOnset,
    required this.cueOffset,
    required this.motionOnset,
    required this.motionOffset,
    this.firstClickOnset,
    this.confirmOnset,
    required this.trialEnd,
    required this.clicks,
    required this.trajectory,
  });
}

// =============================================================================
// 3. 入口 / 配置页
// =============================================================================

class MOTPage extends StatelessWidget {
  const MOTPage({super.key});

  @override
  Widget build(BuildContext context) => const MOTConfigView();
}

class MOTConfigView extends StatefulWidget {
  const MOTConfigView({super.key});

  @override
  State<MOTConfigView> createState() => _MOTConfigViewState();
}

class _MOTConfigViewState extends State<MOTConfigView> {
  static const String _paramsKey = 'mot_params';
  final MOTTaskConfig _config = MOTTaskConfig();
  late TextEditingController _customLoadsCtrl;

  @override
  void initState() {
    super.initState();
    _customLoadsCtrl =
        TextEditingController(text: _config.customTargetLoads.join(','));
    _loadParams();
  }

  @override
  void dispose() {
    _customLoadsCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadParams() async {
    final params = await GlobalState.getInstance()
        .loadGameParams(_paramsKey, _config.toJson());
    if (!mounted) return;
    setState(() {
      _applyConfig(MOTTaskConfig.fromJson(params));
      _customLoadsCtrl.text = _config.customTargetLoads.join(',');
    });
  }

  void _applyConfig(MOTTaskConfig c) {
    _config.applyPreset(c);
  }

  void _applyPreset(MOTTaskConfig preset) {
    setState(() {
      _config.applyPreset(preset);
      _customLoadsCtrl.text = _config.customTargetLoads.join(',');
    });
  }

  void _saveParams() {
    GlobalState.getInstance().saveGameParams(_paramsKey, _config.toJson());
  }

  @override
  Widget build(BuildContext context) {
    final fromSetting = context.watch<GlobalState>().fromSetting;

    return Scaffold(
      appBar: AppBar(title: const Text('多目标追踪 (MOT) 配置')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _summaryCard(),
            const SizedBox(height: 16),
            const Text('推荐预设',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: MOTPresets.all().map((p) {
                final selected = _config.presetLabel == p.presetLabel;
                return FilterChip(
                  label: Text(p.presetLabel),
                  selected: selected,
                  onSelected: (_) => _applyPreset(p),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            ExpansionTile(
              title: const Text('难度梯度与试次',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              initiallyExpanded: true,
              children: [
                _dropdown<MOTLoadScheduleMode>(
                  '安排模式',
                  _config.loadScheduleMode,
                  MOTLoadScheduleMode.values,
                  (m) => m == MOTLoadScheduleMode.gradient
                      ? '梯度（从少到多）'
                      : m == MOTLoadScheduleMode.single
                          ? '单一负荷'
                          : '自定义列表',
                  (v) => setState(() {
                    _config.loadScheduleMode = v;
                    _config.presetLabel = '';
                  }),
                ),
                if (_config.loadScheduleMode ==
                    MOTLoadScheduleMode.gradient) ...[
                  _intSlider('最少追踪目标数', _config.minTargetLoad, 1,
                      _config.totalBalls - 1, (v) {
                    setState(() {
                      _config.minTargetLoad = v;
                      _config.presetLabel = '';
                    });
                  }),
                  _intSlider('最多追踪目标数', _config.maxTargetLoad, 1,
                      _config.totalBalls - 1, (v) {
                    setState(() {
                      _config.maxTargetLoad = v;
                      _config.presetLabel = '';
                    });
                  }),
                  _intSlider('每级增加个数', _config.loadStep, 1, 3, (v) {
                    setState(() {
                      _config.loadStep = v;
                      _config.presetLabel = '';
                    });
                  }),
                  _intSlider('每个梯度试次数', _config.trialsPerLoad, 5, 30, (v) {
                    setState(() {
                      _config.trialsPerLoad = v;
                      _config.presetLabel = '';
                    });
                  }),
                ],
                if (_config.loadScheduleMode == MOTLoadScheduleMode.single) ...[
                  _intSlider('追踪目标数', _config.singleTargetLoad, 1,
                      _config.totalBalls - 1, (v) {
                    setState(() {
                      _config.singleTargetLoad = v;
                      _config.presetLabel = '';
                    });
                  }),
                  _intSlider('正式试次总数', _config.singleTrialCount, 10, 80, (v) {
                    setState(() {
                      _config.singleTrialCount = v;
                      _config.presetLabel = '';
                    });
                  }),
                ],
                if (_config.loadScheduleMode ==
                    MOTLoadScheduleMode.customList) ...[
                  Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    child: TextField(
                      controller: _customLoadsCtrl,
                      decoration: const InputDecoration(
                        labelText: '自定义梯度（逗号分隔，如 2,3,4,5）',
                        border: OutlineInputBorder(),
                      ),
                      onSubmitted: _parseCustomLoads,
                    ),
                  ),
                  Padding(
                    padding:
                        const EdgeInsets.only(left: 16, right: 16, bottom: 8),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: () =>
                            _parseCustomLoads(_customLoadsCtrl.text),
                        child: const Text('应用自定义列表'),
                      ),
                    ),
                  ),
                  _intSlider('每个梯度试次数', _config.trialsPerLoad, 5, 30, (v) {
                    setState(() {
                      _config.trialsPerLoad = v;
                      _config.presetLabel = '';
                    });
                  }),
                ],
                _dropdown<MOTLoadOrder>(
                  '梯度/block 顺序',
                  _config.loadOrder,
                  MOTLoadOrder.values,
                  (o) => o == MOTLoadOrder.ascending
                      ? '递增（2→3→4…）'
                      : o == MOTLoadOrder.descending
                          ? '递减'
                          : '随机 block 顺序',
                  (v) => setState(() {
                    _config.loadOrder = v;
                    _config.presetLabel = '';
                  }),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: Text(
                    '当前：${_config.loadScheduleSummary} → 共 ${_config.formalTrialCount} 正式试',
                    style:
                        const TextStyle(fontSize: 12, color: AppStyle.textSub),
                  ),
                ),
              ],
            ),
            ExpansionTile(
              title: const Text('练习与反馈',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              children: [
                SwitchListTile(
                  title: const Text('启用练习'),
                  value: _config.enablePractice,
                  onChanged: (v) => setState(() {
                    _config.enablePractice = v;
                    _config.presetLabel = '';
                  }),
                ),
                if (_config.enablePractice) ...[
                  _intSlider('练习目标数', _config.practiceTargetLoad, 1,
                      _config.totalBalls - 1, (v) {
                    setState(() {
                      _config.practiceTargetLoad = v;
                      _config.presetLabel = '';
                    });
                  }),
                  _intSlider('练习试次数', _config.practiceTrials, 1, 15, (v) {
                    setState(() {
                      _config.practiceTrials = v;
                      _config.presetLabel = '';
                    });
                  }),
                  SwitchListTile(
                    title: const Text('练习试次显示反馈'),
                    value: _config.practiceShowFeedback,
                    onChanged: (v) =>
                        setState(() => _config.practiceShowFeedback = v),
                  ),
                ],
                SwitchListTile(
                  title: const Text('正式试次显示反馈（不推荐 ERP）'),
                  value: _config.formalShowFeedback,
                  onChanged: (v) =>
                      setState(() => _config.formalShowFeedback = v),
                ),
              ],
            ),
            ExpansionTile(
              title: const Text('时间与刺激',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              children: [
                _intSlider('总球数', _config.totalBalls, 6, 12, (v) {
                  setState(() {
                    _config.totalBalls = v;
                    _config.presetLabel = '';
                  });
                }),
                _intSlider('标记时长 (ms)', _config.cueDurationMs, 500, 4000, (v) {
                  setState(() => _config.cueDurationMs = (v ~/ 100) * 100);
                }),
                _intSlider('追踪时长 (ms)', _config.trackingDurationMs, 3000, 15000,
                    (v) {
                  setState(() => _config.trackingDurationMs = (v ~/ 500) * 500);
                }),
                _intSlider('注视 (ms)', _config.fixationDurationMs, 300, 2000,
                    (v) {
                  setState(() => _config.fixationDurationMs = (v ~/ 100) * 100);
                }),
                _intSlider('试次间隔 ITI (ms)', _config.itiDurationMs, 500, 4000,
                    (v) {
                  setState(() => _config.itiDurationMs = (v ~/ 100) * 100);
                }),
                _slider('球速 (°/s)', _config.ballSpeedDegPerSec, 4, 12, 16, (v) {
                  setState(() => _config.ballSpeedDegPerSec =
                      double.parse(v.toStringAsFixed(1)));
                }),
                _slider('球径 (°)', _config.ballDiameterDeg, 0.8, 2.5, 17, (v) {
                  setState(() => _config.ballDiameterDeg =
                      double.parse(v.toStringAsFixed(1)));
                }),
                _slider(
                    '最小球间距 (×球径)', _config.minSeparationDiameter, 1.5, 3.5, 20,
                    (v) {
                  setState(() => _config.minSeparationDiameter =
                      double.parse(v.toStringAsFixed(1)));
                }),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: () {
                  _saveParams();
                  if (fromSetting) {
                    context.pop();
                  } else {
                    context.push('/mot_tutorial_view', extra: _config);
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppStyle.primaryBlue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                child: Text(fromSetting ? '保存配置' : '下一步：说明',
                    style: const TextStyle(fontSize: 16)),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _summaryCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppStyle.cardDecoration,
      width: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _config.presetLabel.isEmpty ? '自定义配置' : '预设：${_config.presetLabel}',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),
          const SizedBox(height: 8),
          Text(_config.loadScheduleSummary,
              style: const TextStyle(color: AppStyle.textSub)),
          Text(
            '正式 ${_config.formalTrialCount} 试'
            '${_config.enablePractice ? " + 练习 ${_config.practiceTrials} 试" : ""}'
            ' ≈ ${_config.estimatedDurationMinutes().toStringAsFixed(1)} 分钟',
            style: const TextStyle(color: AppStyle.textSub, height: 1.4),
          ),
          const SizedBox(height: 4),
          const Text(
            'EEG：单次录制贯穿；参数说明见 docs/MOT_CLINICIAN_GUIDE.md',
            style: TextStyle(fontSize: 11, color: AppStyle.textSub),
          ),
        ],
      ),
    );
  }

  void _parseCustomLoads(String text) {
    final parts = text.split(RegExp(r'[,，\s]+')).where((s) => s.isNotEmpty);
    final loads =
        parts.map((s) => int.tryParse(s.trim())).whereType<int>().toList();
    if (loads.isEmpty) return;
    setState(() {
      _config.customTargetLoads = loads;
      _config.presetLabel = '';
    });
  }

  Widget _dropdown<T>(
    String label,
    T value,
    List<T> items,
    String Function(T) labelOf,
    ValueChanged<T> onChanged,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: DropdownButtonFormField<T>(
        value: value,
        decoration: InputDecoration(
            labelText: label, border: const OutlineInputBorder()),
        items: items
            .map((e) => DropdownMenuItem(value: e, child: Text(labelOf(e))))
            .toList(),
        onChanged: (v) {
          if (v != null) onChanged(v);
        },
      ),
    );
  }

  Widget _intSlider(
      String label, int value, int min, int max, ValueChanged<int> onChanged) {
    return _slider(
        label, value.toDouble(), min.toDouble(), max.toDouble(), max - min,
        (v) {
      onChanged(v.round());
    });
  }

  Widget _slider(
    String label,
    double value,
    double min,
    double max,
    int divisions,
    ValueChanged<double> onChanged,
  ) {
    final divs = divisions > 0 ? divisions : 1;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$label：${value.toStringAsFixed(value == value.roundToDouble() ? 0 : 1)}',
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          ),
          Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            divisions: divs,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// 4. 教学页
// =============================================================================

class MOTTutorialView extends StatelessWidget {
  final MOTTaskConfig config;
  final bool isInComboMode;
  final void Function(Map<String, dynamic> data)? onCompleted;
  final String? teachingVideoAsset;
  final String? startButtonLabel;
  final bool previewOnly;

  const MOTTutorialView({
    super.key,
    required this.config,
    this.isInComboMode = false,
    this.onCompleted,
    this.teachingVideoAsset,
    this.startButtonLabel,
    this.previewOnly = false,
  });

  Future<void> _start(BuildContext context) async {
    await startParadigmFromTutorial(
      context,
      teachingVideoAsset: teachingVideoAsset,
      previewOnly: previewOnly,
      onPreviewCompleted: onCompleted,
      gamePage: MOTGameEngine(
        config: config,
        isInComboMode: isInComboMode,
        onCompleted: onCompleted,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final steps = isInComboMode
        ? [
            '屏幕上会出现很多球。开头有几个球会闪一下——记住它们。',
            '所有球一起动的时候，只用眼睛跟着刚才闪过的球，先不要点。',
            '球停住后，用手指点出你记住的那些球，然后按「完成选择」。',
            '先练习几轮；正式测试时尽量又快又准。',
          ]
        : [
            '先看屏幕中央的十字。',
            '有几个球会闪一下，表示「这是要记住的目标」（可能有多个）。',
            '然后所有球变成同色并开始移动——用眼睛跟着目标走，这时不要点屏幕。',
            '球停住后，点你认为是目标的所有球（可以点多颗），再按【完成选择】。',
            '练习几轮会告诉你点对没有；正式测试一般不再每轮提示。',
          ];
    return ParadigmTutorialPage(
      title: '多目标追踪',
      subtitle: isInComboMode
          ? '记住开头闪过的球，球动起来时用眼睛跟着它们，停住后再点出来。'
          : '好几个球在动，只要盯住一开始标记过的那几个，最后点出来。',
      automaticallyImplyLeading: !isInComboMode,
      startButtonLabel:
          startButtonLabel ?? (isInComboMode ? '进入范式练习和范式' : '开始测评'),
      steps: steps,
      tip: isInComboMode
          ? '没有教学视频：看完这几步就可以开始。眼睛跟着目标走，不要乱点。'
          : '追踪时眼睛跟着球走，不要靠猜最后停在哪。',
      onStart: _start,
    );
  }
}

// =============================================================================
// 5. 游戏引擎
// =============================================================================

class MOTGameEngine extends StatefulWidget {
  final MOTTaskConfig config;
  final bool isInComboMode;
  final void Function(Map<String, dynamic> data)? onCompleted;

  const MOTGameEngine({
    super.key,
    required this.config,
    this.isInComboMode = false,
    this.onCompleted,
  });

  @override
  State<MOTGameEngine> createState() => _MOTGameEngineState();
}

class _MOTGameEngineState extends State<MOTGameEngine>
    with SingleTickerProviderStateMixin {
  static const int _trajectorySampleIntervalMs = 50;
  static const String _physicsVersion = 'mot_elastic_2d_v1';
  bool _isRunning = true;
  _MotPhase _phase = _MotPhase.fixation;
  int _scheduleIndex = 0;

  late List<_TrialSpec> _schedule;
  late Ticker _ticker;
  Duration _lastTick = Duration.zero;

  List<_MotBall> _balls = [];
  final List<_MotTrialResult> _completedTrials = [];
  final List<MOTTrialClickData> _currentClicks = [];
  final List<MOTTrajectoryFrameData> _currentTrajectory = [];
  int _lastTrajectorySampleMs = -1;

  DateTime? _sessionStartTime;
  DateTime? _fixationOnset;
  DateTime? _fixationOffset;
  DateTime? _cueOnset;
  DateTime? _cueOffset;
  DateTime? _motionOnset;
  DateTime? _motionOffset;
  DateTime? _firstClickOnset;
  DateTime? _confirmOnset;

  Timer? _phaseTimer;
  double _frameCompensationMs = 16.67;
  double _ballRadiusPx = 12;
  double _speedPxPerSec = 120;
  double _minSepPx = 24;
  Rect _playArea = Rect.zero;

  Map<String, dynamic> _sessionMeta = {};

  final MOTBehaviorController _controller = MOTBehaviorController();

  @override
  void initState() {
    super.initState();
    _sessionStartTime = DateTime.now();
    _detectRefreshRate();
    _schedule = _buildSchedule();
    _ticker = createTicker(_onTick)..stop();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initLayoutMetrics();
      _beginTrial();
    });
  }

  @override
  void dispose() {
    _isRunning = false;
    _phaseTimer?.cancel();
    _ticker.dispose();
    super.dispose();
  }

  void _detectRefreshRate() {
    try {
      final displays = WidgetsBinding.instance.platformDispatcher.displays;
      if (displays.isNotEmpty && displays.first.refreshRate > 0) {
        _frameCompensationMs = 1000.0 / displays.first.refreshRate;
      }
    } catch (_) {}
  }

  void _initLayoutMetrics() {
    final mq = MediaQuery.of(context);
    final size = mq.size;
    const margin = 48.0;
    const bottomChrome = 80.0;
    final top = mq.padding.top + kToolbarHeight + margin;
    final bottomReserve = bottomChrome + mq.padding.bottom + margin;
    _playArea = Rect.fromLTWH(
      margin,
      top,
      size.width - margin * 2,
      (size.height - top - bottomReserve).clamp(120.0, size.height),
    );

    // 假设水平可视约 30°，用于 °→px 换算（写入 meta 供离线分析）
    final pxPerDeg = _playArea.width / 30.0;
    _ballRadiusPx = (widget.config.ballDiameterDeg * pxPerDeg) / 2;
    _ballRadiusPx = _ballRadiusPx.clamp(8.0, 28.0);
    _speedPxPerSec = widget.config.ballSpeedDegPerSec * pxPerDeg;
    _minSepPx = widget.config.minSeparationDiameter *
        widget.config.ballDiameterDeg *
        pxPerDeg;

    _sessionMeta = {
      'paradigmName': 'MOT',
      'paradigmVersion': MOTBehaviorController.paradigmVersion,
      'schemaVersion': MOTBehaviorController.schemaVersion,
      'presetLabel': widget.config.presetLabel,
      'loadScheduleMode': widget.config.loadScheduleMode.name,
      'loadScheduleSummary': widget.config.loadScheduleSummary,
      'loadLevels': widget.config.resolveLoadLevels(),
      'loadOrder': widget.config.loadOrder.name,
      'stimulusLayout': 'fullField',
      'totalBalls': widget.config.totalBalls,
      'cueDurationMs': widget.config.cueDurationMs,
      'trackingDurationMs': widget.config.trackingDurationMs,
      'fixationDurationMs': widget.config.fixationDurationMs,
      'itiDurationMs': widget.config.itiDurationMs,
      'ballSpeedDegPerSec': widget.config.ballSpeedDegPerSec,
      'ballDiameterDeg': widget.config.ballDiameterDeg,
      'displayRefreshRateHz': 1000.0 / _frameCompensationMs,
      'frameCompensationMs': _frameCompensationMs,
      'screenWidthPx': size.width,
      'screenHeightPx': size.height,
      'devicePixelRatio': mq.devicePixelRatio,
      'eegChannelCount': 5,
      'pxPerDeg': pxPerDeg,
      'physicsVersion': _physicsVersion,
      'trajectorySampleIntervalMs': _trajectorySampleIntervalMs,
      'trajectoryCoordinates': 'play_area_normalized',
    };

    final guineaPigId = GuineaPigCtl.instance.getCurrentGuineaPig().data?.id;
    ParadigmEegSessionTracker.instance.startSession(
      paradigmName: 'MOT',
      sessionId: (_sessionStartTime ?? DateTime.now())
          .millisecondsSinceEpoch
          .toString(),
      totalBlocks: 1,
      guineaPigId: guineaPigId,
    );
  }

  List<_TrialSpec> _buildSchedule() {
    final rng = Random(DateTime.now().millisecondsSinceEpoch);
    final list = <_TrialSpec>[];
    final cfg = widget.config;
    if (cfg.enablePractice) {
      for (var i = 0; i < cfg.practiceTrials; i++) {
        list.add(_TrialSpec(
          targetLoad: cfg.practiceTargetLoad.clamp(1, cfg.totalBalls - 1),
          isPractice: true,
          trialSeed: rng.nextInt(1 << 31),
        ));
      }
    }
    for (final load
        in cfg.buildFormalLoadSequence(shuffleSeed: rng.nextInt(1 << 31))) {
      list.add(_TrialSpec(
          targetLoad: load,
          isPractice: false,
          trialSeed: rng.nextInt(1 << 31)));
    }
    return list;
  }

  _TrialSpec get _currentSpec => _schedule[_scheduleIndex];

  void _beginTrial() {
    if (!_isRunning || _scheduleIndex >= _schedule.length) {
      _finishGame('完成所有试次');
      return;
    }

    _currentClicks.clear();
    _currentTrajectory.clear();
    _lastTrajectorySampleMs = -1;
    _firstClickOnset = null;
    _confirmOnset = null;
    _fixationOnset = null;
    _fixationOffset = null;
    _cueOnset = null;
    _cueOffset = null;
    _motionOnset = null;
    _motionOffset = null;

    _setupBalls(_currentSpec);
    _enterFixation();
  }

  void _setupBalls(_TrialSpec spec) {
    final rng = Random(spec.trialSeed);
    final positions = _generatePositions(rng);
    final speed = _speedPxPerSec;
    final n = widget.config.totalBalls;
    final ids = List.generate(n, (i) => i)..shuffle(rng);
    final targets = ids.take(spec.targetLoad.clamp(1, n - 1)).toSet();

    _balls = List.generate(n, (i) {
      final angle = rng.nextDouble() * 2 * pi;
      final vx = cos(angle) * speed;
      final vy = sin(angle) * speed;
      return _MotBall(
        id: i,
        x: positions[i].dx,
        y: positions[i].dy,
        vx: vx,
        vy: vy,
        isTarget: targets.contains(i),
      );
    });
  }

  List<Offset> _generatePositions(Random rng) {
    final r = _ballRadiusPx;
    final minDist = _minSepPx;
    final positions = <Offset>[];
    const maxAttempts = 500;

    for (var i = 0; i < widget.config.totalBalls; i++) {
      Offset? chosen;
      for (var attempt = 0; attempt < maxAttempts; attempt++) {
        final x =
            _playArea.left + r + rng.nextDouble() * (_playArea.width - 2 * r);
        final y =
            _playArea.top + r + rng.nextDouble() * (_playArea.height - 2 * r);
        final candidate = Offset(x, y);
        if (positions.every((p) => (p - candidate).distance >= minDist)) {
          chosen = candidate;
          break;
        }
      }
      positions.add(chosen ?? Offset(_playArea.center.dx, _playArea.center.dy));
    }
    return positions;
  }

  void _enterFixation() {
    _phaseTimer?.cancel();
    _ticker.stop();
    setState(() => _phase = _MotPhase.fixation);
    _markPhaseOnset((t) => _fixationOnset = t);
    _phaseTimer =
        Timer(Duration(milliseconds: widget.config.fixationDurationMs), () {
      _fixationOffset = DateTime.now();
      _enterCue();
    });
  }

  void _enterCue() {
    for (final b in _balls) {
      b.cueHighlight = b.isTarget;
      b.selected = false;
    }
    setState(() => _phase = _MotPhase.cue);
    _markPhaseOnset((t) => _cueOnset = t);
    _phaseTimer =
        Timer(Duration(milliseconds: widget.config.cueDurationMs), () {
      for (final b in _balls) {
        b.cueHighlight = false;
      }
      _enterTracking();
    });
  }

  void _enterTracking() {
    final now = DateTime.now();
    _cueOffset = now;
    _motionOnset = now;
    setState(() => _phase = _MotPhase.tracking);
    _markPhaseOnset((t) {
      _cueOffset = t;
      _motionOnset = t;
      _captureTrajectory(t, force: true);
    });
    _lastTick = Duration.zero;
    _ticker.start();
    _phaseTimer =
        Timer(Duration(milliseconds: widget.config.trackingDurationMs), () {
      _ticker.stop();
      _enterResponse();
    });
  }

  void _enterResponse() {
    _motionOffset = DateTime.now();
    setState(() => _phase = _MotPhase.response);
    _markPhaseOnset((t) {
      _motionOffset = t;
      _captureTrajectory(t, force: true);
    });
  }

  void _enterIti() {
    _phaseTimer?.cancel();
    _ticker.stop();
    setState(() => _phase = _MotPhase.iti);
    _phaseTimer =
        Timer(Duration(milliseconds: widget.config.itiDurationMs), () {
      ParadigmGameHelpers.dismissPracticeFeedback();
      _scheduleIndex++;
      _beginTrial();
    });
  }

  void _markPhaseOnset(void Function(DateTime) setter) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setter(DateTime.now());
    });
  }

  void _onTick(Duration elapsed) {
    if (!_isRunning || _phase != _MotPhase.tracking) return;
    if (_lastTick == Duration.zero) {
      _lastTick = elapsed;
      return;
    }
    final dt = (elapsed - _lastTick).inMicroseconds / 1e6;
    _lastTick = elapsed;
    if (dt <= 0 || dt > 0.05) return;

    _stepPhysics(dt);
    _captureTrajectory(DateTime.now());
    if (mounted) setState(() {});
  }

  void _captureTrajectory(DateTime timestamp, {bool force = false}) {
    final motionOnset = _motionOnset;
    if (motionOnset == null || _playArea.width <= 0 || _playArea.height <= 0) {
      return;
    }
    final elapsedMs =
        timestamp.difference(motionOnset).inMilliseconds.clamp(0, 999999);
    if (!force &&
        _lastTrajectorySampleMs >= 0 &&
        elapsedMs - _lastTrajectorySampleMs < _trajectorySampleIntervalMs) {
      return;
    }
    if (_currentTrajectory.isNotEmpty &&
        _currentTrajectory.last.timeFromMotionOnsetMs == elapsedMs) {
      return;
    }
    _lastTrajectorySampleMs = elapsedMs;
    _currentTrajectory.add(MOTTrajectoryFrameData(
      epochMs: timestamp.millisecondsSinceEpoch + _frameCompensationMs.round(),
      timeFromMotionOnsetMs: elapsedMs,
      balls: _balls
          .map((b) => MOTBallStateData(
                ballId: b.id,
                xNorm:
                    ((b.x - _playArea.left) / _playArea.width).clamp(0.0, 1.0),
                yNorm:
                    ((b.y - _playArea.top) / _playArea.height).clamp(0.0, 1.0),
                vxNormPerSec: b.vx / _playArea.width,
                vyNormPerSec: b.vy / _playArea.height,
              ))
          .toList(growable: false),
    ));
  }

  void _stepPhysics(double dt) {
    final r = _ballRadiusPx;
    final speed = _speedPxPerSec;

    for (final b in _balls) {
      b.x += b.vx * dt;
      b.y += b.vy * dt;

      if (b.x - r < _playArea.left) {
        b.x = _playArea.left + r;
        b.vx = b.vx.abs();
      } else if (b.x + r > _playArea.right) {
        b.x = _playArea.right - r;
        b.vx = -b.vx.abs();
      }
      if (b.y - r < _playArea.top) {
        b.y = _playArea.top + r;
        b.vy = b.vy.abs();
      } else if (b.y + r > _playArea.bottom) {
        b.y = _playArea.bottom - r;
        b.vy = -b.vy.abs();
      }
      _normalizeSpeed(b, speed);
    }

    for (var i = 0; i < _balls.length; i++) {
      for (var j = i + 1; j < _balls.length; j++) {
        _resolveCollision(_balls[i], _balls[j], speed);
      }
    }
  }

  void _normalizeSpeed(_MotBall b, double speed) {
    final mag = sqrt(b.vx * b.vx + b.vy * b.vy);
    if (mag < 1e-6) {
      b.vx = speed;
      b.vy = 0;
    } else {
      b.vx = b.vx / mag * speed;
      b.vy = b.vy / mag * speed;
    }
  }

  void _resolveCollision(_MotBall a, _MotBall b, double speed) {
    final dx = b.x - a.x;
    final dy = b.y - a.y;
    final dist = sqrt(dx * dx + dy * dy);
    final minDist = _ballRadiusPx * 2;
    if (dist >= minDist || dist < 1e-6) return;

    final nx = dx / dist;
    final ny = dy / dist;
    final overlap = minDist - dist;
    a.x -= nx * overlap / 2;
    a.y -= ny * overlap / 2;
    b.x += nx * overlap / 2;
    b.y += ny * overlap / 2;

    final dvx = a.vx - b.vx;
    final dvy = a.vy - b.vy;
    final dot = dvx * nx + dvy * ny;
    if (dot > 0) {
      a.vx -= dot * nx;
      a.vy -= dot * ny;
      b.vx += dot * nx;
      b.vy += dot * ny;
    }
    _normalizeSpeed(a, speed);
    _normalizeSpeed(b, speed);
  }

  void _onBallTap(_MotBall ball) {
    if (_phase != _MotPhase.response) return;
    final now = DateTime.now();
    _firstClickOnset ??= now;
    setState(() {
      ball.selected = !ball.selected;
      _currentClicks.add(MOTTrialClickData(
        time: now.millisecondsSinceEpoch,
        ballId: ball.id,
        selected: ball.selected,
      ));
    });
  }

  void _confirmSelection() {
    if (_phase != _MotPhase.response) return;
    _confirmOnset = DateTime.now();
    final spec = _currentSpec;
    final targets = _balls.where((b) => b.isTarget).map((b) => b.id).toList()
      ..sort();
    final selected = _balls.where((b) => b.selected).map((b) => b.id).toList()
      ..sort();
    final correct = selected.where(targets.contains).length;
    final recall = spec.targetLoad == 0 ? 0.0 : correct / spec.targetLoad;
    final precision = selected.isEmpty ? 0.0 : correct / selected.length;
    final f1 = (precision + recall == 0)
        ? 0.0
        : 2 * precision * recall / (precision + recall);

    final result = _MotTrialResult(
      trialIndex: _scheduleIndex + 1,
      targetLoad: spec.targetLoad,
      isPractice: spec.isPractice,
      targetBallIds: targets,
      selectedBallIds: selected,
      correctCount: correct,
      trialSeed: spec.trialSeed,
      fixationOnset: _fixationOnset,
      fixationOffset: _fixationOffset,
      cueOnset: _cueOnset ?? DateTime.now(),
      cueOffset: _cueOffset ?? DateTime.now(),
      motionOnset: _motionOnset ?? DateTime.now(),
      motionOffset: _motionOffset ?? DateTime.now(),
      firstClickOnset: _firstClickOnset,
      confirmOnset: _confirmOnset,
      trialEnd: DateTime.now(),
      clicks: List.from(_currentClicks),
      trajectory: List.unmodifiable(_currentTrajectory),
    );

    _completedTrials.add(result);

    if (spec.isPractice && widget.config.practiceShowFeedback) {
      ParadigmGameHelpers.showPracticeFeedback(
        '练习：$correct/${spec.targetLoad} 正确 · F1 ${(f1 * 100).toStringAsFixed(0)}%',
        interStimulusGapMs: widget.config.itiDurationMs,
      );
    } else if (!spec.isPractice && widget.config.formalShowFeedback) {
      ParadigmGameHelpers.showPracticeFeedback(
        'F1 ${(f1 * 100).toStringAsFixed(0)}%',
        interStimulusGapMs: widget.config.itiDurationMs,
      );
    }

    _enterIti();
  }

  MOTTrialData _exportTrial(_MotTrialResult r) {
    final comp = _frameCompensationMs.round();
    int? compOnset(DateTime? t) =>
        t == null ? null : t.millisecondsSinceEpoch + comp;
    int compOnsetReq(DateTime t) => t.millisecondsSinceEpoch + comp;

    int? rt;
    if (r.confirmOnset != null) {
      final raw = r.confirmOnset!.millisecondsSinceEpoch -
          r.motionOnset.millisecondsSinceEpoch;
      rt = (raw - comp).clamp(0, 999999);
    }

    final load = r.targetLoad;
    final recall = load == 0 ? 0.0 : r.correctCount / load;
    final selectN = r.selectedBallIds.length;
    final precision = selectN == 0 ? 0.0 : r.correctCount / selectN;
    final accuracy = (precision + recall == 0)
        ? 0.0
        : 2 * precision * recall / (precision + recall);

    return MOTTrialData(
      trialIndex: r.trialIndex,
      targetLoad: r.targetLoad,
      isPractice: r.isPractice,
      targetBallIds: r.targetBallIds,
      selectedBallIds: r.selectedBallIds,
      correctCount: r.correctCount,
      accuracy: accuracy,
      fixationOnset: compOnset(r.fixationOnset),
      fixationOffset: compOnset(r.fixationOffset),
      cueOnset: compOnsetReq(r.cueOnset),
      cueOffset: compOnsetReq(r.cueOffset),
      motionOnset: compOnsetReq(r.motionOnset),
      motionOffset: compOnsetReq(r.motionOffset),
      firstClickOnset: r.firstClickOnset?.millisecondsSinceEpoch,
      confirmOnset: r.confirmOnset?.millisecondsSinceEpoch,
      trialEnd: compOnsetReq(r.trialEnd),
      rt: rt,
      trialSeed: r.trialSeed,
      clicks: r.clicks,
      trajectorySampleIntervalMs: _trajectorySampleIntervalMs,
      physicsVersion: _physicsVersion,
      playArea: {
        'leftPx': _playArea.left,
        'topPx': _playArea.top,
        'widthPx': _playArea.width,
        'heightPx': _playArea.height,
        'coordinateSystem': 'play_area_normalized',
      },
      trajectory: r.trajectory,
    );
  }

  Future<void> _finishGame(String reason) async {
    if (!_isRunning) return;
    _isRunning = false;
    _phaseTimer?.cancel();
    _ticker.stop();

    print('🛑 [MOT] 结束: $reason（${_completedTrials.length} 试）');

    final recordingPath = GlobalStates.instance.currentRecord?.storagePath;
    final patientName = GuineaPigCtl.instance.getCurrentGuineaPig().data?.name;

    await ParadigmEegSessionTracker.instance
        .recordBlockEndAndWriteManifest(blockIndex: 1);
    await RecordManager.instance.safeStopRecord();
    await Future.delayed(const Duration(seconds: 1));
    EasyLoading.show(status: widget.isInComboMode ? '保存数据中...' : '报告生成中...');

    final report = _buildReportData();
    final eegBlocks = ParadigmEegSessionTracker.instance.blocks
        .map((block) => Map<String, dynamic>.from(block))
        .toList();
    final patientId = report.guineaPigId;

    final eegMeta =
        ParadigmEegSessionTracker.instance.buildTrialsDataMetaExtension();
    String? localRecordId;
    if (patientId != null && patientId.isNotEmpty) {
      ParadigmEegSessionTracker.instance.setBehavioralRecordId(report.recordId);
      localRecordId = await _controller.saveToLocal(report);
      if (recordingPath != null && patientName != null) {
        await ParadigmEegSessionTracker.instance
            .writeSessionManifestTo(recordingPath);
        await _controller.saveToRecordingFolder(
          report,
          recordingPath,
          patientName,
          eegSessionMeta: eegMeta,
        );
      }
      final ok = await _controller.uploadToCloud(localRecordId,
          eegSessionMeta: eegMeta);
      if (!ok) print('⚠️ [MOT] 上传失败，已存本地');
    } else {
      print('⚠️ [MOT] 未选被试，跳过保存');
    }

    ParadigmDisplayEegResult? eegResult;
    String? eegProcessingError;
    if (!widget.isInComboMode) {
      try {
        final eegInput = await ParadigmEegCsvLoader.load(
          blocks: eegBlocks,
          trials: motTrialsToOnsets(report.trials),
          recordingPath: recordingPath,
          paradigmLabel: 'MOT',
        );
        eegResult = await ParadigmDisplayEegProcessor.processForReport(
          eegInput.eeg,
          eegInput.epochs,
          ParadigmDisplayEegProfile.mot,
        );
      } catch (error) {
        eegProcessingError = error.toString();
      }
    }

    ParadigmEegSessionTracker.instance.clear();

    if (EasyLoading.isShow) EasyLoading.dismiss();
    if (mounted) {
      if (widget.isInComboMode && widget.onCompleted != null) {
        final data = <String, dynamic>{
          'paradigmId': 'mot',
          'sessionId': report.sessionId,
          'localRecordId': localRecordId,
          'eegBlockManifests': eegMeta['eegBlockManifests'],
          'name': 'MOT 多目标追踪',
          'totalTrials': report.formalTrials,
          'color': const Color(0xFF5C6BC0),
          'metrics': {
            '总试次': '${report.formalTrials}',
          },
        };
        final cb = widget.onCompleted;
        Navigator.of(context).pop();
        cb!(data);
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => MotCombinedReportView(
              report: report,
              eegResult: eegResult,
              eegProcessingError: eegProcessingError,
              endReason: reason,
            ),
          ),
        );
      }
    }
  }

  MOTReportData _buildReportData() {
    final patientId = GuineaPigCtl.instance.getCurrentGuineaPig().data?.id;
    final startMs = _sessionStartTime?.millisecondsSinceEpoch ??
        DateTime.now().millisecondsSinceEpoch;
    final trials = _completedTrials.map(_exportTrial).toList();
    final formal = trials.where((t) => !t.isPractice).length;
    final practice = trials.where((t) => t.isPractice).length;

    return MOTReportData(
      recordId: DateTime.now().millisecondsSinceEpoch.toString(),
      guineaPigId: patientId,
      sessionId: startMs.toString(),
      startTime: startMs,
      endTime: DateTime.now().millisecondsSinceEpoch,
      totalTrials: trials.length,
      formalTrials: formal,
      practiceTrials: practice,
      sessionMeta: Map<String, dynamic>.from(_sessionMeta),
      trials: trials,
      summaryByLoad: MOTBehaviorController.computeSummaryByLoad(trials),
    );
  }

  @override
  Widget build(BuildContext context) {
    final spec = _scheduleIndex < _schedule.length ? _currentSpec : null;
    final progress = '${_completedTrials.length}/${_schedule.length}';

    return WillPopScope(
      onWillPop: () async => false,
      child: Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          foregroundColor: Colors.white,
          title: Text(
            spec == null
                ? 'MOT'
                : '${spec.isPractice ? "练习" : "正式"} · 目标 ${spec.targetLoad} · $progress',
            style: const TextStyle(fontSize: 14),
          ),
          leading: IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => _finishGame('用户退出'),
          ),
        ),
        body: Stack(
          children: [
            if (_phase == _MotPhase.fixation || _phase == _MotPhase.iti)
              _buildFixationInPlayArea(),
            if (_phase == _MotPhase.cue ||
                _phase == _MotPhase.tracking ||
                _phase == _MotPhase.response)
              ..._balls.map((b) => _buildBall(b)),
            if (_phase == _MotPhase.response) _buildConfirmBar(),
            if (_phase == _MotPhase.tracking)
              const Positioned(
                top: 8,
                left: 0,
                right: 0,
                child: Center(
                  child: Text('盯住目标，不要点击',
                      style: TextStyle(color: Colors.white70, fontSize: 13)),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// 注视点落在运动场内（已扣除底部确认条），与追踪阶段区域一致。
  Widget _buildFixationInPlayArea() {
    if (_playArea.width <= 0 || _playArea.height <= 0) {
      return Center(
        child: Text(
          '+',
          style: TextStyle(
              color: Colors.white.withOpacity(0.9),
              fontSize: 48,
              fontWeight: FontWeight.w300),
        ),
      );
    }
    return Positioned(
      left: _playArea.left,
      top: _playArea.top,
      width: _playArea.width,
      height: _playArea.height,
      child: Center(
        child: Text(
          '+',
          style: TextStyle(
              color: Colors.white.withOpacity(0.9),
              fontSize: 48,
              fontWeight: FontWeight.w300),
        ),
      ),
    );
  }

  Widget _buildBall(_MotBall ball) {
    Color color = Colors.white70;
    if (_phase == _MotPhase.cue && ball.cueHighlight) {
      color = Colors.orangeAccent;
    } else if (_phase == _MotPhase.response && ball.selected) {
      color = Colors.lightBlueAccent;
    }

    final d = _ballRadiusPx * 2;
    return Positioned(
      left: ball.x - _ballRadiusPx,
      top: ball.y - _ballRadiusPx,
      child: GestureDetector(
        onTap: () => _onBallTap(ball),
        child: Container(
          width: d,
          height: d,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            boxShadow: [
              if (ball.cueHighlight)
                BoxShadow(
                    color: Colors.orange.withOpacity(0.6),
                    blurRadius: 8,
                    spreadRadius: 1),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildConfirmBar() {
    final selectedCount = _balls.where((b) => b.selected).length;
    return Positioned(
      left: 16,
      right: 16,
      bottom: 24,
      child: ElevatedButton(
        onPressed: _confirmSelection,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppStyle.primaryBlue,
          foregroundColor: Colors.white,
          minimumSize: const Size(double.infinity, 52),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        child: Text('完成选择（已选 $selectedCount 个）',
            style: const TextStyle(fontSize: 16)),
      ),
    );
  }
}

// =============================================================================
// 6. 报告页
// =============================================================================

class MOTReportView extends StatelessWidget {
  final MOTReportData reportData;
  final String endReason;

  const MOTReportView(
      {super.key, required this.reportData, required this.endReason});

  @override
  Widget build(BuildContext context) {
    final durationSec =
        ((reportData.endTime - reportData.startTime) / 1000).round();

    final loadMetrics = reportData.summaryByLoad.map((s) {
      final pct = s.accuracyMean * 100;
      return ParadigmReportMetric(
        label: '${s.targetLoad} 个目标追踪',
        value: '${pct.toStringAsFixed(1)}%',
        hint: s.rtMean != null
            ? '${ParadigmParticipantReportPage.accuracyEncouragement(pct)} · RT ${s.rtMean!.round()} ms'
            : ParadigmParticipantReportPage.accuracyEncouragement(pct),
        icon: Icons.blur_on,
      );
    }).toList();

    return ParadigmParticipantReportPage(
      taskTitle: '多目标追踪 MOT',
      domainLine: '评估动态视觉注意与并行追踪能力，是注意广度研究代表性范式',
      endReason: endReason,
      accentStart: const Color(0xFF4F46E5),
      accentEnd: const Color(0xFF312E81),
      summaryMetrics: [
        ParadigmReportMetric(
          label: '完成试次',
          value: '${reportData.totalTrials}',
          hint:
              '正式 ${reportData.formalTrials} · 练习 ${reportData.practiceTrials} · 约 $durationSec 秒',
          icon: Icons.sports_esports_outlined,
        ),
      ],
      sections: loadMetrics.isEmpty
          ? []
          : [
              ParadigmReportSection(
                title: '不同目标负荷',
                subtitle: '目标数越多，对注意分配要求越高',
                metrics: loadMetrics,
              ),
            ],
      insightLines: const [
        '在球体运动过程中锁定多个目标，体现优秀的动态注意能力。',
        'MOT 与驾驶安全、运动员注意分配等应用研究密切相关。',
      ],
      onDone: () => Navigator.of(context).popUntil((r) => r.isFirst),
    );
  }
}
