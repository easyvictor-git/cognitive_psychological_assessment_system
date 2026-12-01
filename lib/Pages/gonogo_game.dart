import 'dart:async';

import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../Colors/app_style.dart';
import '../Common/Algorithms/gonogo_eeg_csv_adapter.dart';
import '../Common/Algorithms/gonogo_eeg_processor.dart';
import '../Common/Utils/paradigm_eeg_session_tracker.dart';
import '../Common/Utils/paradigm_game_helpers.dart';
import '../Common/Utils/paradigm_tutorial_copy.dart';
import '../Common/Utils/paradigm_tutorial_start.dart';
import '../Common/Utils/record_manager.dart';
import '../Widget/paradigm_stimulus_stage.dart';
import '../Widget/paradigm_tutorial_page.dart';
import '../Controller/gonogo_behavior_controller.dart';
import '../States/global_state.dart';
import 'gonogo_rpt.dart';
import 'gonogo_task_config.dart';

export 'gonogo_task_config.dart'
    show GonogoTaskConfig, GonogoPresets, GonogoDifficultyScheduleMode;

// =============================================================================
// 入口 / 配置
// =============================================================================

class GonogoPage extends StatelessWidget {
  const GonogoPage({super.key});

  @override
  Widget build(BuildContext context) => const GonogoConfigView();
}

class GonogoConfigView extends StatefulWidget {
  const GonogoConfigView({super.key});

  @override
  State<GonogoConfigView> createState() => _GonogoConfigViewState();
}

class _GonogoConfigViewState extends State<GonogoConfigView> {
  static const _paramsKey = 'gonogo_params';
  final GonogoTaskConfig _config = GonogoTaskConfig();
  late TextEditingController _customPercentsCtrl;

  @override
  void initState() {
    super.initState();
    _customPercentsCtrl =
        TextEditingController(text: _config.customNoGoPercents.join(','));
    _loadParams();
  }

  @override
  void dispose() {
    _customPercentsCtrl.dispose();
    super.dispose();
  }

  void _parseCustomPercents(String text) {
    final parts = text.split(RegExp(r'[,，\s]+')).where((s) => s.isNotEmpty);
    final list =
        parts.map((s) => int.tryParse(s.trim())).whereType<int>().toList();
    if (list.isEmpty) return;
    setState(() {
      _config.customNoGoPercents = list;
      _config.presetLabel = '';
    });
  }

  Future<void> _loadParams() async {
    final m = await GlobalState.getInstance()
        .loadGameParams(_paramsKey, _config.toJson());
    if (!mounted) return;
    setState(() {
      _config.applyPreset(GonogoTaskConfig.fromJson(m));
      _customPercentsCtrl.text = _config.customNoGoPercents.join(',');
    });
  }

  void _applyPreset(GonogoTaskConfig preset) {
    setState(() {
      _config.applyPreset(preset);
      _customPercentsCtrl.text = _config.customNoGoPercents.join(',');
    });
  }

  void _saveParams() {
    GlobalState.getInstance().saveGameParams(_paramsKey, _config.toJson());
  }

  double _estimatedDurationMinutes() {
    final perTrial = _config.fixationDurationMs +
        _config.stimulusDisplayMs +
        _config.isiDurationMs;
    return (perTrial * _config.totalTrialCount) / 60000.0;
  }

  @override
  Widget build(BuildContext context) {
    final fromSetting = context.watch<GlobalState>().fromSetting;

    return Scaffold(
      appBar: AppBar(title: const Text('Go/No-Go 抑制控制')),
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
              children: GonogoPresets.all().map((p) {
                return FilterChip(
                  label: Text(p.presetLabel),
                  selected: _config.presetLabel == p.presetLabel,
                  onSelected: (_) => _applyPreset(p),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            ExpansionTile(
              title: const Text('难度阶梯与 Block',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              initiallyExpanded: true,
              children: [
                _dropdown<GonogoDifficultyScheduleMode>(
                  '安排模式',
                  _config.difficultyScheduleMode,
                  GonogoDifficultyScheduleMode.values,
                  (m) => m == GonogoDifficultyScheduleMode.gradient
                      ? '梯度（NoGo 比例递增）'
                      : m == GonogoDifficultyScheduleMode.single
                          ? '固定难度'
                          : '自定义列表',
                  (v) => setState(() {
                    _config.difficultyScheduleMode = v;
                    _config.presetLabel = '';
                  }),
                ),
                if (_config.difficultyScheduleMode ==
                    GonogoDifficultyScheduleMode.gradient) ...[
                  _intSlider('最少 NoGo %', _config.minNoGoPercent, 10, 50, (v) {
                    setState(() {
                      _config.minNoGoPercent = v;
                      _config.presetLabel = '';
                    });
                  }),
                  _intSlider('最多 NoGo %', _config.maxNoGoPercent, 10, 50, (v) {
                    setState(() {
                      _config.maxNoGoPercent = v;
                      _config.presetLabel = '';
                    });
                  }),
                  _intSlider('每级增加 NoGo %', _config.noGoPercentStep, 1, 10,
                      (v) {
                    setState(() {
                      _config.noGoPercentStep = v;
                      _config.presetLabel = '';
                    });
                  }),
                  _intSlider('每个梯度试次数', _config.trialsPerDifficultyLevel, 6, 60,
                      (v) {
                    setState(() {
                      _config.trialsPerDifficultyLevel = v;
                      _config.presetLabel = '';
                    });
                  }),
                ],
                if (_config.difficultyScheduleMode ==
                    GonogoDifficultyScheduleMode.single) ...[
                  _intSlider('固定 NoGo %', _config.singleNoGoPercent, 10, 50,
                      (v) {
                    setState(() {
                      _config.singleNoGoPercent = v;
                      _config.presetLabel = '';
                    });
                  }),
                  _intSlider(
                      '每 Block 试次数', _config.singleTrialCountPerBlock, 10, 120,
                      (v) {
                    setState(() {
                      _config.singleTrialCountPerBlock = v;
                      _config.presetLabel = '';
                    });
                  }),
                ],
                if (_config.difficultyScheduleMode ==
                    GonogoDifficultyScheduleMode.customList) ...[
                  Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    child: TextField(
                      controller: _customPercentsCtrl,
                      decoration: const InputDecoration(
                        labelText: '自定义 NoGo %（逗号分隔，如 20,25,30）',
                        border: OutlineInputBorder(),
                      ),
                      onSubmitted: _parseCustomPercents,
                    ),
                  ),
                  Padding(
                    padding:
                        const EdgeInsets.only(left: 16, right: 16, bottom: 8),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: () =>
                            _parseCustomPercents(_customPercentsCtrl.text),
                        child: const Text('应用自定义列表'),
                      ),
                    ),
                  ),
                  _intSlider('每个梯度试次数', _config.trialsPerDifficultyLevel, 6, 60,
                      (v) {
                    setState(() {
                      _config.trialsPerDifficultyLevel = v;
                      _config.presetLabel = '';
                    });
                  }),
                ],
                _intSlider('正式 Block 数', _config.totalBlocks, 1, 4, (v) {
                  setState(() {
                    _config.totalBlocks = v;
                    _config.presetLabel = '';
                  });
                }),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Text(
                    '每个 Block 重复一整条难度阶梯 · 单 Block ${_config.trialsPerBlockLadder} 试'
                    ' · 正式合计 ${_config.formalTrialCount} 试',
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
                  _intSlider('练习 NoGo %', _config.practiceNoGoPercent, 10, 50,
                      (v) {
                    setState(() {
                      _config.practiceNoGoPercent = v;
                      _config.presetLabel = '';
                    });
                  }),
                  _intSlider('练习试次数', _config.practiceTrials, 4, 24, (v) {
                    setState(() {
                      _config.practiceTrials = v;
                      _config.presetLabel = '';
                    });
                  }),
                ],
                SwitchListTile(
                  title: const Text('练习显示反馈'),
                  value: _config.practiceShowFeedback,
                  onChanged: (v) =>
                      setState(() => _config.practiceShowFeedback = v),
                ),
                SwitchListTile(
                  title: const Text('正式试次显示反馈'),
                  value: _config.formalShowFeedback,
                  onChanged: (v) =>
                      setState(() => _config.formalShowFeedback = v),
                ),
              ],
            ),
            ExpansionTile(
              title: const Text('刺激与反应',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              children: [
                _intSlider('刺激呈现 (ms)', _config.stimulusDisplayMs, 100, 800,
                    (v) {
                  setState(() {
                    _config.stimulusDisplayMs = (v ~/ 50) * 50;
                    _config.presetLabel = '';
                  });
                }),
                _intSlider('反应窗 (ms)', _config.responseWindowMs, 300, 2500,
                    (v) {
                  setState(() {
                    _config.responseWindowMs = (v ~/ 100) * 100;
                    _config.presetLabel = '';
                  });
                }),
                _intSlider('ISI (ms)', _config.isiDurationMs, 300, 2000, (v) {
                  setState(() => _config.isiDurationMs = (v ~/ 100) * 100);
                }),
                _intSlider('注视 (ms)', _config.fixationDurationMs, 0, 1200, (v) {
                  setState(() => _config.fixationDurationMs = (v ~/ 100) * 100);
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
                    context.push('/gonogo_tutorial_view', extra: _config);
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppStyle.primaryBlue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                child: Text(fromSetting ? '保存配置' : '下一步：说明'),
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
          Text(_config.scheduleSummary,
              style: const TextStyle(color: AppStyle.textSub)),
          Text(
            '≈ ${_estimatedDurationMinutes().toStringAsFixed(1)} 分钟',
            style: const TextStyle(color: AppStyle.textSub, height: 1.4),
          ),
        ],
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
            '$label：${value.toStringAsFixed(value == value.roundToDouble() ? 0 : 2)}',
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
// 说明
// =============================================================================

class GonogoTutorialView extends StatelessWidget {
  final GonogoTaskConfig config;
  final bool isInComboMode;
  final void Function(Map<String, dynamic> data)? onCompleted;
  final String? teachingVideoAsset;
  final String? startButtonLabel;
  final bool previewOnly;

  const GonogoTutorialView({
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
      gamePage: GonogoGameEngine(
        config: config,
        isInComboMode: isInComboMode,
        onCompleted: onCompleted,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasVideo =
        teachingVideoAsset != null && teachingVideoAsset!.isNotEmpty;
    return ParadigmTutorialPage(
      title: '看到绿圆就点，看到红圆别点',
      subtitle: hasVideo ? '绿点、红别点；细节见教学视频。' : '训练克制冲动：该点时快，不该点时忍住。',
      automaticallyImplyLeading: !isInComboMode,
      startButtonLabel:
          startButtonLabel ?? (isInComboMode ? '进入范式练习和范式' : '开始测评'),
      deferLeadOffGateToVideo: hasVideo,
      steps: hasVideo
          ? ParadigmTutorialCopy.stepsWithTeachingVideo(const [
              '屏幕中央出现彩色圆：绿色尽快点，红色忍住别点。',
              '先做几个练习，再进入正式测试。',
            ])
          : [
              '屏幕中央会出现一个彩色圆。',
              '绿色圆：尽快点击屏幕任意位置。',
              '红色圆：什么都不要点，忍住手指。',
              '圆大约显示 ${ParadigmTutorialCopy.durationMs(config.stimulusDisplayMs)}；'
                  '从圆出现起，你约有 ${ParadigmTutorialCopy.durationMs(config.responseWindowMs)} 时间反应。',
              '绿色没点到算漏；红色误点算冲动错误。',
              ParadigmTutorialCopy.practiceThenFormal(
                enablePractice: config.enablePractice,
                practiceCount: config.practiceTrials,
                formalCount: config.formalTrialCount,
              ),
            ],
      extra: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _signalLegend(Colors.green, '绿色 · 要点击'),
          const SizedBox(width: 32),
          _signalLegend(Colors.red, '红色 · 不要点'),
        ],
      ),
      tip: hasVideo ? null : '眼睛看圆，手别提前悬空乱点。',
      onStart: _start,
    );
  }

  Widget _signalLegend(Color color, String label) {
    return Column(
      children: [
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(height: 8),
        Text(label, style: const TextStyle(fontSize: 14)),
      ],
    );
  }
}

// =============================================================================
// 游戏引擎
// =============================================================================

enum _GonogoPhase { fixation, stimulusVisible, respond, iti, blockRest }

class GonogoGameEngine extends StatefulWidget {
  final GonogoTaskConfig config;
  final bool isInComboMode;
  final void Function(Map<String, dynamic> data)? onCompleted;

  const GonogoGameEngine({
    super.key,
    required this.config,
    this.isInComboMode = false,
    this.onCompleted,
  });

  @override
  State<GonogoGameEngine> createState() => _GonogoGameEngineState();
}

class _GonogoGameEngineState extends State<GonogoGameEngine> {
  static const _goColor = Color(0xFF2E7D32);
  static const _noGoColor = Color(0xFFC62828);

  late final List<GonogoTrialSpec> _schedule;
  late final int _scheduleSeed;
  int _scheduleIndex = 0;
  bool _isRunning = true;
  _GonogoPhase _phase = _GonogoPhase.fixation;

  GonogoTrialSpec? _currentSpec;
  DateTime? _sessionStart;
  DateTime? _fixationOnset;
  DateTime? _stimulusOnset;
  DateTime? _stimulusOffsetTime;
  DateTime? _responseOnset;
  DateTime? _previousStimulusOnset;
  int? _onsetToOnsetMs;
  final List<GonogoPhaseMarker> _phaseMarkers = [];
  Timer? _phaseTimer;
  Timer? _hideStimulusTimer;

  double _frameCompensationMs = 16.67;
  int _lastRecordedFormalBlock = 0;

  final List<GonogoTrialData> _completed = [];
  final GonogoBehaviorController _controller = GonogoBehaviorController();
  Map<String, dynamic> _sessionMeta = {};

  @override
  void initState() {
    super.initState();
    _sessionStart = DateTime.now();
    _scheduleSeed = _sessionStart!.millisecondsSinceEpoch;
    _schedule = widget.config.buildFullSchedule(shuffleSeed: _scheduleSeed);
    _detectRefreshRate();

    final guineaPigId = GuineaPigCtl.instance.getCurrentGuineaPig().data?.id;
    ParadigmEegSessionTracker.instance.startSession(
      paradigmName: 'GONOGO',
      sessionId: _sessionStart!.millisecondsSinceEpoch.toString(),
      totalBlocks: widget.config.totalBlocks,
      guineaPigId: guineaPigId,
    );

    _sessionMeta = {
      'paradigmName': 'GONOGO',
      'paradigmVersion': '2.0',
      'schemaVersion': 2,
      'presetLabel': widget.config.presetLabel,
      'scheduleSummary': widget.config.scheduleSummary,
      'difficultyScheduleSummary': widget.config.difficultyScheduleSummary,
      'difficultyScheduleMode': widget.config.difficultyScheduleMode.name,
      'difficultyLevels': widget.config.resolveDifficultyLevels(),
      'formalTrialCount': widget.config.formalTrialCount,
      'trialsPerBlockLadder': widget.config.trialsPerBlockLadder,
      'totalBlocks': widget.config.totalBlocks,
      'fixationDurationMs': widget.config.fixationDurationMs,
      'isiDurationMs': widget.config.isiDurationMs,
      'stimulusDisplayMs': widget.config.stimulusDisplayMs,
      'responseWindowMs': widget.config.responseWindowMs,
      'plannedStimulusOnsetIntervalMs': widget.config.fixationDurationMs +
          widget.config.stimulusDisplayMs +
          widget.config.isiDurationMs,
      'maxConsecutiveNoGo': widget.config.maxConsecutiveNoGo,
      'scheduleSeed': _scheduleSeed,
      'displayRefreshRateHz': 1000.0 / _frameCompensationMs,
      'frameCompensationMs': _frameCompensationMs,
      'eegChannelCount': 5,
    };

    WidgetsBinding.instance.addPostFrameCallback((_) => _beginTrial());
  }

  @override
  void dispose() {
    _isRunning = false;
    _phaseTimer?.cancel();
    _hideStimulusTimer?.cancel();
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

  int _compensatedEpoch(DateTime? t) {
    if (t == null) return DateTime.now().millisecondsSinceEpoch;
    return t.millisecondsSinceEpoch + _frameCompensationMs.round();
  }

  Future<void> _beginTrial() async {
    if (!_isRunning || !mounted) return;

    if (_scheduleIndex >= _schedule.length) {
      await _finishGame('完成所有试次');
      return;
    }

    final spec = _schedule[_scheduleIndex];
    if (_scheduleIndex > 0) {
      final prev = _schedule[_scheduleIndex - 1];
      if (prev.isPractice && !spec.isPractice) {
        ParadigmGameHelpers.dismissPracticeFeedback();
      }
      if (!prev.isPractice &&
          !spec.isPractice &&
          spec.blockIndex > prev.blockIndex) {
        await _onFormalBlockBoundary(prev.blockIndex);
      }
    }

    _currentSpec = spec;
    _fixationOnset = null;
    _stimulusOnset = null;
    _stimulusOffsetTime = null;
    _responseOnset = null;
    _onsetToOnsetMs = null;
    _phaseMarkers.clear();
    _enterFixation();
  }

  void _enterFixation() {
    _phaseTimer?.cancel();
    _hideStimulusTimer?.cancel();
    if (widget.config.fixationDurationMs <= 0) {
      _fixationOnset = null;
      _enterStimulus();
      return;
    }
    setState(() => _phase = _GonogoPhase.fixation);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_isRunning) return;
      _fixationOnset = DateTime.now();
      _phaseMarkers.add(GonogoPhaseMarker(
        phase: 'fixation_onset',
        onsetMs: _compensatedEpoch(_fixationOnset),
      ));
    });
    _phaseTimer = Timer(
        Duration(milliseconds: widget.config.fixationDurationMs),
        _enterStimulus);
  }

  void _enterStimulus() {
    _phaseTimer?.cancel();
    _hideStimulusTimer?.cancel();
    setState(() => _phase = _GonogoPhase.stimulusVisible);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_isRunning || _phase != _GonogoPhase.stimulusVisible) {
        return;
      }
      final onset = DateTime.now();
      _stimulusOnset = onset;
      if (_previousStimulusOnset != null) {
        _onsetToOnsetMs =
            onset.difference(_previousStimulusOnset!).inMilliseconds;
      }
      _previousStimulusOnset = onset;
      _phaseMarkers.add(GonogoPhaseMarker(
        phase: 'stimulus_onset',
        onsetMs: _compensatedEpoch(onset),
        meta: {
          'condition': _currentSpec?.condition,
          'noGoPercent': _currentSpec?.noGoPercent,
        },
      ));

      _hideStimulusTimer?.cancel();
      _hideStimulusTimer = Timer(
        Duration(milliseconds: widget.config.stimulusDisplayMs),
        _hideStimulus,
      );
      _phaseTimer?.cancel();
      _phaseTimer = Timer(
        Duration(milliseconds: widget.config.responseWindowMs),
        _finalizeTrial,
      );
    });
  }

  void _hideStimulus() {
    if (!_isRunning || !mounted) return;
    if (_phase != _GonogoPhase.stimulusVisible &&
        _phase != _GonogoPhase.respond) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_isRunning) return;
      _stimulusOffsetTime = DateTime.now();
      _phaseMarkers.add(GonogoPhaseMarker(
        phase: 'stimulus_offset',
        onsetMs: _compensatedEpoch(_stimulusOffsetTime),
      ));
    });
    setState(() => _phase = _GonogoPhase.respond);
  }

  bool get _canRespond =>
      _stimulusOnset != null &&
      (_phase == _GonogoPhase.stimulusVisible ||
          _phase == _GonogoPhase.respond);

  void _onScreenTap() {
    if (!_isRunning || !_canRespond || _responseOnset != null) return;
    _responseOnset = DateTime.now();
    _phaseMarkers.add(GonogoPhaseMarker(
      phase: 'response_onset',
      onsetMs: _responseOnset!.millisecondsSinceEpoch,
      meta: {'condition': _currentSpec?.condition},
    ));
  }

  void _finalizeTrial() {
    if (!_isRunning || _currentSpec == null) return;
    final spec = _currentSpec!;
    final isGo = spec.isGo;
    final userResponded = _responseOnset != null;

    final bool isMiss;
    final bool isCorrect;
    if (isGo) {
      isMiss = !userResponded;
      isCorrect = userResponded;
    } else {
      isMiss = false;
      isCorrect = !userResponded;
    }

    final trialEnd = DateTime.now();

    int? rt;
    if (isGo &&
        userResponded &&
        _stimulusOnset != null &&
        _responseOnset != null) {
      final raw = _responseOnset!.millisecondsSinceEpoch -
          _stimulusOnset!.millisecondsSinceEpoch;
      rt = (raw - _frameCompensationMs.round()).clamp(0, 999999);
    }

    _completed.add(GonogoTrialData(
      trialIndex: _completed.length,
      blockIndex: spec.blockIndex,
      isPractice: spec.isPractice,
      noGoPercent: spec.noGoPercent,
      condition: spec.condition,
      isGo: isGo,
      userResponded: userResponded,
      isCorrect: isCorrect,
      isMiss: isMiss,
      fixationOnset:
          _fixationOnset != null ? _compensatedEpoch(_fixationOnset) : null,
      stimulusOnset: _compensatedEpoch(_stimulusOnset),
      stimulusOffset: _stimulusOffsetTime != null
          ? _compensatedEpoch(_stimulusOffsetTime)
          : (_stimulusOnset != null
              ? _compensatedEpoch(_stimulusOnset) +
                  widget.config.stimulusDisplayMs.round()
              : null),
      stimulusOffsetSource: _stimulusOffsetTime != null
          ? 'post_frame_actual'
          : 'planned_fallback',
      responseOnset: _responseOnset?.millisecondsSinceEpoch,
      trialEnd: _compensatedEpoch(trialEnd),
      rt: rt,
      trialSeed: spec.trialSeed,
      outcomeLabel: isGo
          ? (isCorrect ? 'go_hit' : 'go_miss')
          : (isCorrect ? 'nogo_correct_rejection' : 'nogo_false_alarm'),
      responseCount: userResponded ? 1 : 0,
      actualStimulusDurationMs:
          _stimulusOnset != null && _stimulusOffsetTime != null
              ? _stimulusOffsetTime!.difference(_stimulusOnset!).inMilliseconds
              : null,
      onsetToOnsetMs: _onsetToOnsetMs,
      phaseMarkers: [
        ..._phaseMarkers,
        GonogoPhaseMarker(
          phase: 'trial_outcome',
          onsetMs: _compensatedEpoch(trialEnd),
          meta: {
            'outcome': isGo
                ? (isCorrect ? 'go_hit' : 'go_miss')
                : (isCorrect ? 'nogo_correct_rejection' : 'nogo_false_alarm'),
          },
        ),
      ],
    ));

    final showFb = spec.isPractice
        ? widget.config.practiceShowFeedback
        : widget.config.formalShowFeedback;
    if (showFb) {
      final gap = widget.config.stimulusDisplayMs + widget.config.isiDurationMs;
      if (isGo && isMiss) {
        ParadigmGameHelpers.showPracticeFeedback('漏报', interStimulusGapMs: gap);
      } else if (!isGo && userResponded) {
        ParadigmGameHelpers.showPracticeFeedback('冲动错误',
            interStimulusGapMs: gap);
      } else {
        ParadigmGameHelpers.showPracticeFeedback(isCorrect ? '正确' : '错误',
            interStimulusGapMs: gap);
      }
    }

    if (!spec.isPractice && spec.blockIndex > _lastRecordedFormalBlock) {
      _lastRecordedFormalBlock = spec.blockIndex;
    }

    _scheduleIndex++;
    _enterIti();
  }

  void _enterIti() {
    setState(() => _phase = _GonogoPhase.iti);
    final plannedOnsetIntervalMs =
        widget.config.stimulusDisplayMs + widget.config.isiDurationMs;
    final remainingMs =
        (plannedOnsetIntervalMs - widget.config.responseWindowMs)
            .clamp(0, 60000);
    _phaseTimer = Timer(Duration(milliseconds: remainingMs), () {
      ParadigmGameHelpers.dismissPracticeFeedback();
      if (_isRunning) _beginTrial();
    });
  }

  Future<void> _onFormalBlockBoundary(int completedBlockIndex) async {
    if (!mounted) return;
    setState(() => _phase = _GonogoPhase.blockRest);

    await ParadigmEegSessionTracker.instance.recordBlockEndAndWriteManifest(
      blockIndex: completedBlockIndex,
    );
    await RecordManager.instance.safeStopRecord();

    if (!mounted || !_isRunning) return;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('休息片刻'),
        content: Text(
            'Block $completedBlockIndex 已完成，准备进入 Block ${completedBlockIndex + 1}。'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('继续')),
        ],
      ),
    );

    if (!mounted || !_isRunning) return;
    final ok = await RecordManager.instance.safeStartRecord();
    if (!ok) EasyLoading.showToast('录制启动失败');
  }

  Future<void> _finishGame(String reason) async {
    if (!_isRunning) return;
    _isRunning = false;
    _phaseTimer?.cancel();
    _hideStimulusTimer?.cancel();

    final lastFormalBlock = widget.config.totalBlocks.clamp(1, 20);
    if (_lastRecordedFormalBlock > 0) {
      await ParadigmEegSessionTracker.instance.recordBlockEndAndWriteManifest(
        blockIndex: _lastRecordedFormalBlock,
      );
    } else if (lastFormalBlock == 1 && _completed.any((t) => !t.isPractice)) {
      await ParadigmEegSessionTracker.instance
          .recordBlockEndAndWriteManifest(blockIndex: 1);
    }

    final recordingPath = GlobalStates.instance.currentRecord?.storagePath;
    await RecordManager.instance.safeStopRecord();
    await Future.delayed(const Duration(milliseconds: 500));
    EasyLoading.show(status: widget.isInComboMode ? '保存数据中...' : '报告生成中...');

    final report = _buildReport();
    final eegBlocks = ParadigmEegSessionTracker.instance.blocks
        .map((block) => Map<String, dynamic>.from(block))
        .toList();
    final patientName = GuineaPigCtl.instance.getCurrentGuineaPig().data?.name;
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
      await _controller.uploadToCloud(localRecordId, eegSessionMeta: eegMeta);
    }

    GonogoEEGResult? eegResult;
    String? eegProcessingError;
    if (!widget.isInComboMode) {
      try {
        final eegInput = await GonogoEegCsvAdapter.load(
          blocks: eegBlocks,
          trials: report.trials,
          recordingPath: recordingPath,
        );
        eegResult = await GonogoEEGProcessor.processForReport(
          eegInput.eeg,
          eegInput.epochs,
        );
      } catch (error) {
        eegProcessingError = error.toString();
      }
    }

    ParadigmEegSessionTracker.instance.clear();

    if (EasyLoading.isShow) EasyLoading.dismiss();
    if (mounted) {
      if (widget.isInComboMode && widget.onCompleted != null) {
        GonogoConditionSummary? go;
        GonogoConditionSummary? nogo;
        for (final s in report.summaryByCondition) {
          if (s.condition.toLowerCase().contains('no')) {
            nogo = s;
          } else if (s.condition.toLowerCase().contains('go')) {
            go = s;
          }
        }
        final data = <String, dynamic>{
          'paradigmId': 'gonogo',
          'sessionId': report.sessionId,
          'localRecordId': localRecordId,
          'eegBlockManifests': eegMeta['eegBlockManifests'],
          'name': 'Go/No-Go',
          'totalTrials': report.formalTrials,
          'accuracy': go == null
              ? 'N/A'
              : '${(go.accuracyMean * 100).toStringAsFixed(1)}%',
          'meanRtMs': go?.rtMean?.toStringAsFixed(0) ?? 'N/A',
          'color': const Color(0xFF43A047),
          'metrics': {
            'Go准确率': go == null
                ? 'N/A'
                : '${(go.accuracyMean * 100).toStringAsFixed(1)}%',
            'NoGo抑制率': nogo == null
                ? 'N/A'
                : '${(nogo.accuracyMean * 100).toStringAsFixed(1)}%',
            'Go RT': '${go?.rtMean?.toStringAsFixed(0) ?? 'N/A'} ms',
          },
        };
        final cb = widget.onCompleted;
        Navigator.of(context).pop();
        cb!(data);
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => GonogoCombinedReportView(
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

  GonogoReportData _buildReport() {
    final startMs = _sessionStart!.millisecondsSinceEpoch;
    final trials = List<GonogoTrialData>.from(_completed);
    return GonogoReportData(
      recordId: DateTime.now().millisecondsSinceEpoch.toString(),
      guineaPigId: GuineaPigCtl.instance.getCurrentGuineaPig().data?.id,
      sessionId: startMs.toString(),
      startTime: startMs,
      endTime: DateTime.now().millisecondsSinceEpoch,
      totalTrials: trials.length,
      formalTrials: trials.where((t) => !t.isPractice).length,
      practiceTrials: trials.where((t) => t.isPractice).length,
      sessionMeta: Map<String, dynamic>.from(_sessionMeta),
      trials: trials,
      summaryByCondition:
          GonogoBehaviorController.computeSummaryByCondition(trials),
    );
  }

  Widget _buildStimulusCircle(GonogoTrialSpec spec) {
    final color = spec.isGo ? _goColor : _noGoColor;
    final shortest = MediaQuery.sizeOf(context).shortestSide;
    final diameter = (shortest * 0.28).clamp(96.0, 180.0);
    return Container(
      width: diameter,
      height: diameter,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.35),
            blurRadius: 24,
            spreadRadius: 2,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final spec = _currentSpec;
    const bg = Colors.white;
    const fg = Colors.black87;
    const fixationColor = Colors.black54;

    if (_phase == _GonogoPhase.blockRest) {
      return const Scaffold(
        backgroundColor: bg,
        body: Center(
          child: Text('Block 休息…', style: TextStyle(fontSize: 20, color: fg)),
        ),
      );
    }

    final progress = '${_completed.length}/${_schedule.length}';
    final blockLabel = spec == null
        ? 'Go/No-Go'
        : spec.isPractice
            ? '练习 · $progress'
            : 'Block ${spec.blockIndex} · NoGo ${spec.noGoPercent}% · $progress';

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: bg,
        appBar: AppBar(
          title: Text(blockLabel, style: const TextStyle(fontSize: 14)),
          leading: IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => _finishGame('用户退出'),
          ),
        ),
        body: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _canRespond ? _onScreenTap : null,
          child: ParadigmCenteredStimulusStage(
            stimulus:
                _phase == _GonogoPhase.fixation || _phase == _GonogoPhase.iti
                    ? const Text(
                        '+',
                        style: TextStyle(
                          color: fixationColor,
                          fontSize: 56,
                          fontWeight: FontWeight.w300,
                          height: 1,
                        ),
                      )
                    : _phase == _GonogoPhase.stimulusVisible && spec != null
                        ? _buildStimulusCircle(spec)
                        : const SizedBox.shrink(),
            bottomChrome: Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
              child: SizedBox(
                height: 48,
                child: Center(
                  child: _canRespond
                      ? Text(
                          spec?.isGo == true ? '绿色 · 点击屏幕' : '红色 · 抑制反应',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: spec?.isGo == true ? _goColor : _noGoColor,
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
