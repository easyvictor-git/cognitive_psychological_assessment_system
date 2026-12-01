import 'dart:async';

import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../Colors/app_style.dart';
import '../Common/Algorithms/paradigm_display_eeg.dart';
import '../Common/Utils/paradigm_eeg_session_tracker.dart';
import '../Common/Utils/paradigm_game_helpers.dart';
import '../Common/Utils/paradigm_tutorial_copy.dart';
import '../Common/Utils/paradigm_tutorial_start.dart';
import '../Common/Utils/record_manager.dart';
import '../Widget/paradigm_stimulus_stage.dart';
import '../Widget/paradigm_tutorial_page.dart';
import '../Widget/paradigm_participant_report.dart';
import '../Common/Utils/paradigm_report_builders.dart';
import '../Controller/stroop_behavior_controller.dart';
import '../States/global_state.dart';
import 'stroop_task_config.dart';
import 'stroop_combined_rpt.dart';

export 'stroop_task_config.dart'
    show
        StroopTaskConfig,
        StroopPresets,
        StroopColorOption,
        StroopDifficultyScheduleMode,
        kStroopColorPalette;

// =============================================================================
// 入口 / 配置
// =============================================================================

class StroopPage extends StatelessWidget {
  const StroopPage({super.key});

  @override
  Widget build(BuildContext context) => const StroopConfigView();
}

class StroopConfigView extends StatefulWidget {
  const StroopConfigView({super.key});

  @override
  State<StroopConfigView> createState() => _StroopConfigViewState();
}

class _StroopConfigViewState extends State<StroopConfigView> {
  static const _paramsKey = 'stroop_params';
  final StroopTaskConfig _config = StroopTaskConfig();
  late TextEditingController _customColorsCtrl;

  @override
  void initState() {
    super.initState();
    _customColorsCtrl =
        TextEditingController(text: _config.customColorCounts.join(','));
    _loadParams();
  }

  @override
  void dispose() {
    _customColorsCtrl.dispose();
    super.dispose();
  }

  void _parseCustomColors(String text) {
    final parts = text.split(RegExp(r'[,，\s]+')).where((s) => s.isNotEmpty);
    final list =
        parts.map((s) => int.tryParse(s.trim())).whereType<int>().toList();
    if (list.isEmpty) return;
    setState(() {
      _config.customColorCounts = list;
      _config.presetLabel = '';
    });
  }

  Future<void> _loadParams() async {
    final m = await GlobalState.getInstance()
        .loadGameParams(_paramsKey, _config.toJson());
    if (!mounted) return;
    setState(() {
      _config.applyPreset(StroopTaskConfig.fromJson(m));
      _customColorsCtrl.text = _config.customColorCounts.join(',');
    });
  }

  void _applyPreset(StroopTaskConfig preset) {
    setState(() {
      _config.applyPreset(preset);
      _customColorsCtrl.text = _config.customColorCounts.join(',');
    });
  }

  void _saveParams() {
    GlobalState.getInstance().saveGameParams(_paramsKey, _config.toJson());
  }

  @override
  Widget build(BuildContext context) {
    final fromSetting = context.watch<GlobalState>().fromSetting;

    return Scaffold(
      appBar: AppBar(title: const Text('Stroop 色词干扰')),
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
              children: StroopPresets.all().map((p) {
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
                _dropdown<StroopDifficultyScheduleMode>(
                  '安排模式',
                  _config.difficultyScheduleMode,
                  StroopDifficultyScheduleMode.values,
                  (m) => m == StroopDifficultyScheduleMode.gradient
                      ? '梯度（选项数递增）'
                      : m == StroopDifficultyScheduleMode.single
                          ? '固定难度'
                          : '自定义列表',
                  (v) => setState(() {
                    _config.difficultyScheduleMode = v;
                    _config.presetLabel = '';
                  }),
                ),
                if (_config.difficultyScheduleMode ==
                    StroopDifficultyScheduleMode.gradient) ...[
                  _intSlider('最少选项数', _config.minColorCount, 2, 6, (v) {
                    setState(() {
                      _config.minColorCount = v;
                      _config.presetLabel = '';
                    });
                  }),
                  _intSlider('最多选项数', _config.maxColorCount, 2, 6, (v) {
                    setState(() {
                      _config.maxColorCount = v;
                      _config.presetLabel = '';
                    });
                  }),
                  _intSlider('每级增加选项数', _config.colorCountStep, 1, 2, (v) {
                    setState(() {
                      _config.colorCountStep = v;
                      _config.presetLabel = '';
                    });
                  }),
                  _intSlider('每个梯度试次数', _config.trialsPerDifficultyLevel, 6, 36,
                      (v) {
                    setState(() {
                      _config.trialsPerDifficultyLevel = v;
                      _config.presetLabel = '';
                    });
                  }),
                ],
                if (_config.difficultyScheduleMode ==
                    StroopDifficultyScheduleMode.single) ...[
                  _intSlider('固定选项数', _config.singleColorCount, 2, 6, (v) {
                    setState(() {
                      _config.singleColorCount = v;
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
                    StroopDifficultyScheduleMode.customList) ...[
                  Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    child: TextField(
                      controller: _customColorsCtrl,
                      decoration: const InputDecoration(
                        labelText: '自定义梯度（逗号分隔，如 2,3,4,5）',
                        border: OutlineInputBorder(),
                      ),
                      onSubmitted: _parseCustomColors,
                    ),
                  ),
                  Padding(
                    padding:
                        const EdgeInsets.only(left: 16, right: 16, bottom: 8),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: () =>
                            _parseCustomColors(_customColorsCtrl.text),
                        child: const Text('应用自定义列表'),
                      ),
                    ),
                  ),
                  _intSlider('每个梯度试次数', _config.trialsPerDifficultyLevel, 6, 36,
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
                  _intSlider('练习选项数', _config.practiceColorCount, 2, 6, (v) {
                    setState(() {
                      _config.practiceColorCount = v;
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
                _slider('不一致比例', _config.incongruentRatio, 0.3, 0.7, 8, (v) {
                  setState(() {
                    _config.incongruentRatio =
                        double.parse(v.toStringAsFixed(2));
                    _config.presetLabel = '';
                  });
                }),
                _intSlider('色词呈现 (ms)', _config.stimulusDisplayMs, 200, 800,
                    (v) {
                  setState(() {
                    _config.stimulusDisplayMs = (v ~/ 50) * 50;
                    _config.presetLabel = '';
                  });
                }),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                  child: Text(
                    '色词约 ${_config.effectiveStimulusDisplayMs} ms 后消失；'
                    '按钮保留至反应窗结束（ERP 短刺激思路）',
                    style:
                        const TextStyle(fontSize: 12, color: AppStyle.textSub),
                  ),
                ),
                _intSlider('反应窗 (ms)', _config.responseWindowMs, 800, 2500,
                    (v) {
                  setState(() {
                    _config.responseWindowMs = (v ~/ 100) * 100;
                    _config.presetLabel = '';
                  });
                }),
                _intSlider('ISI (ms)', _config.isiDurationMs, 300, 2000, (v) {
                  setState(() => _config.isiDurationMs = (v ~/ 100) * 100);
                }),
                _intSlider('注视 (ms)', _config.fixationDurationMs, 300, 1200,
                    (v) {
                  setState(() => _config.fixationDurationMs = (v ~/ 100) * 100);
                }),
                _slider('字号 (pt)', _config.fontSizePt, 56, 120, 32, (v) {
                  setState(() =>
                      _config.fontSizePt = double.parse(v.toStringAsFixed(0)));
                }),
                SwitchListTile(
                  title: const Text('中性灰背景（ERP 实验室可选）'),
                  subtitle: const Text('默认白底；灰底用于稳定屏幕亮度，非必须'),
                  value: _config.useGrayBackground,
                  onChanged: (v) =>
                      setState(() => _config.useGrayBackground = v),
                ),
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
                    context.push('/stroop_tutorial_view', extra: _config);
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
            '≈ ${_config.estimatedDurationMinutes().toStringAsFixed(1)} 分钟',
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
              style:
                  const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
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

class StroopTutorialView extends StatelessWidget {
  final StroopTaskConfig config;
  final bool isInComboMode;
  final void Function(Map<String, dynamic> data)? onCompleted;
  final String? teachingVideoAsset;
  final String? startButtonLabel;
  final bool previewOnly;

  const StroopTutorialView({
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
      gamePage: StroopGameEngine(
        config: config,
        isInComboMode: isInComboMode,
        onCompleted: onCompleted,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorWords = config
        .colorsForCount(config.practiceColorCount)
        .map((c) => c.word)
        .join('、');
    return ParadigmTutorialPage(
      title: '看字的颜色',
      subtitle: '屏幕上会出现带颜色的字，请按字的「颜色」按钮，不要按字的意思。',
      automaticallyImplyLeading: !isInComboMode,
      startButtonLabel:
          startButtonLabel ?? (isInComboMode ? '进入范式练习和范式' : '开始测评'),
      deferLeadOffGateToVideo:
          teachingVideoAsset != null && teachingVideoAsset!.isNotEmpty,
      steps: [
        '中间先出现「+」，请盯住它。',
        '随后出现一个字（可能是 $colorWords 等），字会显示约 ${ParadigmTutorialCopy.durationMs(config.effectiveStimulusDisplayMs)}。',
        '字消失后，下方色名按钮仍可使用（按钮为白底黑字，颜色请根据中央字的字色判断）。',
        '只按与「字体颜色」对应的色名：例如字是红色、内容是「绿」→ 按「红」，不要按「绿」。',
        '不要按字读出来的含义（「绿」字不要按绿色，除非字本身是绿色）。',
        ParadigmTutorialCopy.respondWithin(config.responseWindowMs),
        ParadigmTutorialCopy.practiceThenFormal(
          enablePractice: config.enablePractice,
          practiceCount: config.practiceTrials,
          formalCount: config.formalTrialCount,
        ),
      ],
      tip: '按钮本身不着色；先看清中央字的字色，再点对应色名。越快越好，但宁可稍慢也不要按错。',
      onStart: _start,
    );
  }
}

// =============================================================================
// 游戏引擎
// =============================================================================

enum _StroopPhase { fixation, stimulusVisible, respond, iti, blockRest }

class StroopGameEngine extends StatefulWidget {
  final StroopTaskConfig config;
  final bool isInComboMode;
  final void Function(Map<String, dynamic> data)? onCompleted;

  const StroopGameEngine({
    super.key,
    required this.config,
    this.isInComboMode = false,
    this.onCompleted,
  });

  @override
  State<StroopGameEngine> createState() => _StroopGameEngineState();
}

class _StroopGameEngineState extends State<StroopGameEngine> {
  late final List<StroopTrialSpec> _schedule;
  int _scheduleIndex = 0;
  bool _isRunning = true;
  bool _trialFinalizing = false;
  _StroopPhase _phase = _StroopPhase.fixation;

  StroopTrialSpec? _currentSpec;
  DateTime? _sessionStart;
  DateTime? _fixationOnset;
  DateTime? _stimulusOnset;
  DateTime? _stimulusOffsetTime;
  String _stimulusOffsetSource = 'not_recorded';
  DateTime? _responseOnset;
  Timer? _phaseTimer;
  Timer? _hideStimulusTimer;

  double _frameCompensationMs = 16.67;
  int _lastRecordedFormalBlock = 0;

  final List<StroopTrialData> _completed = [];
  final StroopBehaviorController _controller = StroopBehaviorController();
  Map<String, dynamic> _sessionMeta = {};

  @override
  void initState() {
    super.initState();
    _sessionStart = DateTime.now();
    _schedule = widget.config.buildFullSchedule();
    _detectRefreshRate();

    final guineaPigId = GuineaPigCtl.instance.getCurrentGuineaPig().data?.id;
    ParadigmEegSessionTracker.instance.startSession(
      paradigmName: 'STROOP',
      sessionId: _sessionStart!.millisecondsSinceEpoch.toString(),
      totalBlocks: widget.config.totalBlocks,
      guineaPigId: guineaPigId,
    );

    _sessionMeta = {
      'paradigmName': 'STROOP',
      'paradigmVersion': StroopBehaviorController.paradigmVersion,
      'schemaVersion': StroopBehaviorController.schemaVersion,
      'presetLabel': widget.config.presetLabel,
      'scheduleSummary': widget.config.scheduleSummary,
      'difficultyScheduleSummary': widget.config.difficultyScheduleSummary,
      'difficultyScheduleMode': widget.config.difficultyScheduleMode.name,
      'difficultyLevels': widget.config.resolveDifficultyLevels(),
      'formalTrialCount': widget.config.formalTrialCount,
      'trialsPerBlockLadder': widget.config.trialsPerBlockLadder,
      'totalBlocks': widget.config.totalBlocks,
      'incongruentRatio': widget.config.incongruentRatio,
      'fixationDurationMs': widget.config.fixationDurationMs,
      'isiDurationMs': widget.config.isiDurationMs,
      'stimulusDisplayMs': widget.config.effectiveStimulusDisplayMs,
      'responseWindowMs': widget.config.responseWindowMs,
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

  StroopColorOption? _colorById(String id) {
    for (final c in kStroopColorPalette) {
      if (c.id == id) return c;
    }
    return null;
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
    _stimulusOffsetSource = 'not_recorded';
    _responseOnset = null;
    _trialFinalizing = false;
    _enterFixation();
  }

  void _enterFixation() {
    _phaseTimer?.cancel();
    _hideStimulusTimer?.cancel();
    setState(() => _phase = _StroopPhase.fixation);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _fixationOnset = DateTime.now();
    });
    _phaseTimer = Timer(
        Duration(milliseconds: widget.config.fixationDurationMs),
        _enterStimulus);
  }

  void _enterStimulus() {
    _phaseTimer?.cancel();
    _hideStimulusTimer?.cancel();
    setState(() => _phase = _StroopPhase.stimulusVisible);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _stimulusOnset = DateTime.now();
    });

    final displayMs = widget.config.effectiveStimulusDisplayMs;
    _hideStimulusTimer =
        Timer(Duration(milliseconds: displayMs), _hideStimulus);

    _phaseTimer =
        Timer(Duration(milliseconds: widget.config.responseWindowMs), () {
      _onResponseTimeout();
    });
  }

  void _hideStimulus() {
    if (!_isRunning || !mounted) return;
    if (_phase != _StroopPhase.stimulusVisible &&
        _phase != _StroopPhase.respond) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _stimulusOffsetTime = DateTime.now();
        _stimulusOffsetSource = 'display_timer_post_frame';
      }
    });
    setState(() => _phase = _StroopPhase.respond);
  }

  bool get _canRespond =>
      !_trialFinalizing &&
      (_phase == _StroopPhase.stimulusVisible ||
          _phase == _StroopPhase.respond);

  void _onColorResponse(String colorId) {
    if (!_isRunning || !_canRespond) return;
    _trialFinalizing = true;
    _responseOnset = DateTime.now();
    if (_phase == _StroopPhase.stimulusVisible) {
      _phaseTimer?.cancel();
      _hideStimulusTimer?.cancel();
      setState(() => _phase = _StroopPhase.respond);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_isRunning) return;
        _stimulusOffsetTime = DateTime.now();
        _stimulusOffsetSource = 'response_terminated_post_frame';
        _finalizeTrial(responseColorId: colorId, fromTimeout: false);
      });
      return;
    }
    _phaseTimer?.cancel();
    _hideStimulusTimer?.cancel();
    _finalizeTrial(responseColorId: colorId, fromTimeout: false);
  }

  void _onResponseTimeout() {
    if (!_isRunning || _trialFinalizing) return;
    _trialFinalizing = true;
    _hideStimulusTimer?.cancel();
    if (_phase == _StroopPhase.stimulusVisible) {
      setState(() => _phase = _StroopPhase.respond);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_isRunning) return;
        _stimulusOffsetTime = DateTime.now();
        _stimulusOffsetSource = 'timeout_terminated_post_frame';
        _finalizeTrial(responseColorId: null, fromTimeout: true);
      });
      return;
    }
    _finalizeTrial(responseColorId: null, fromTimeout: true);
  }

  void _finalizeTrial(
      {required String? responseColorId, required bool fromTimeout}) {
    final spec = _currentSpec!;
    final ink = spec.inkColorId;
    final isMiss = fromTimeout || responseColorId == null;
    final isCorrect = !isMiss && responseColorId == ink;
    final trialEnd = DateTime.now();
    final actualOffset = _stimulusOffsetTime ?? trialEnd;
    if (_stimulusOffsetTime == null) {
      _stimulusOffsetTime = actualOffset;
      _stimulusOffsetSource = 'trial_termination_fallback';
    }

    int? rt;
    if (!isMiss && _stimulusOnset != null && _responseOnset != null) {
      final raw = _responseOnset!.millisecondsSinceEpoch -
          _stimulusOnset!.millisecondsSinceEpoch;
      rt = (raw - _frameCompensationMs.round()).clamp(0, 999999);
    }

    final stimulusOnsetMs = _compensatedEpoch(_stimulusOnset);
    final stimulusOffsetMs = _compensatedEpoch(actualOffset);
    final responseOnsetMs =
        _responseOnset == null ? null : _compensatedEpoch(_responseOnset);
    final outcomeLabel = isMiss ? 'miss' : (isCorrect ? 'correct' : 'error');
    final markers = <StroopPhaseMarker>[
      if (_fixationOnset != null)
        StroopPhaseMarker(
          phase: 'fixation_onset',
          onsetMs: _compensatedEpoch(_fixationOnset),
        ),
      StroopPhaseMarker(
        phase: 'stimulus_onset',
        onsetMs: stimulusOnsetMs,
        meta: {'condition': spec.condition, 'inkColorId': spec.inkColorId},
      ),
      StroopPhaseMarker(
        phase: 'stimulus_offset',
        onsetMs: stimulusOffsetMs,
        meta: {'source': _stimulusOffsetSource},
      ),
      if (responseOnsetMs != null)
        StroopPhaseMarker(
          phase: 'response_onset',
          onsetMs: responseOnsetMs,
          meta: {'responseColorId': responseColorId},
        ),
      StroopPhaseMarker(
        phase: 'trial_end',
        onsetMs: _compensatedEpoch(trialEnd),
        meta: {'outcomeLabel': outcomeLabel},
      ),
    ];

    _completed.add(StroopTrialData(
      trialIndex: _completed.length,
      blockIndex: spec.blockIndex,
      isPractice: spec.isPractice,
      colorCount: spec.colorCount,
      condition: spec.condition,
      word: spec.word,
      wordColorId: spec.wordColorId,
      inkColorId: spec.inkColorId,
      responseColorId: responseColorId,
      isCorrect: isCorrect,
      isMiss: isMiss,
      fixationOnset: _compensatedEpoch(_fixationOnset),
      stimulusOnset: stimulusOnsetMs,
      stimulusOffset: stimulusOffsetMs,
      responseOnset: responseOnsetMs,
      trialEnd: _compensatedEpoch(trialEnd),
      rt: rt,
      trialSeed: spec.trialSeed,
      outcomeLabel: outcomeLabel,
      stimulusOffsetSource: _stimulusOffsetSource,
      actualStimulusDurationMs: _stimulusOnset == null
          ? null
          : actualOffset.difference(_stimulusOnset!).inMilliseconds,
      phaseMarkers: markers,
    ));

    final showFb = spec.isPractice
        ? widget.config.practiceShowFeedback
        : widget.config.formalShowFeedback;
    if (showFb) {
      final gap = widget.config.fixationDurationMs +
          widget.config.responseWindowMs +
          widget.config.isiDurationMs;
      if (isMiss) {
        ParadigmGameHelpers.showPracticeFeedback('超时', interStimulusGapMs: gap);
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
    _hideStimulusTimer?.cancel();
    setState(() => _phase = _StroopPhase.iti);
    _phaseTimer =
        Timer(Duration(milliseconds: widget.config.isiDurationMs), () {
      ParadigmGameHelpers.dismissPracticeFeedback();
      if (_isRunning) _beginTrial();
    });
  }

  Future<void> _onFormalBlockBoundary(int completedBlockIndex) async {
    if (!mounted) return;
    setState(() => _phase = _StroopPhase.blockRest);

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

    ParadigmDisplayEegResult? eegResult;
    String? eegProcessingError;
    if (!widget.isInComboMode) {
      try {
        final eegInput = await ParadigmEegCsvLoader.load(
          blocks: eegBlocks,
          trials: stroopTrialsToOnsets(report.trials),
          recordingPath: recordingPath,
          paradigmLabel: 'Stroop',
        );
        eegResult = await ParadigmDisplayEegProcessor.processForReport(
          eegInput.eeg,
          eegInput.epochs,
          ParadigmDisplayEegProfile.stroop,
        );
      } catch (error) {
        eegProcessingError = error.toString();
      }
    }

    ParadigmEegSessionTracker.instance.clear();

    if (EasyLoading.isShow) EasyLoading.dismiss();
    if (mounted) {
      if (widget.isInComboMode && widget.onCompleted != null) {
        // 先 pop 游戏页，再回调，避免最后一项时把完成页一起 pop 掉
        final summary = report.summaryByCondition;
        final data = <String, dynamic>{
          'paradigmId': 'stroop',
          'sessionId': report.sessionId,
          'localRecordId': localRecordId,
          'eegBlockManifests': eegMeta['eegBlockManifests'],
          'name': 'Stroop 色词干扰',
          'totalTrials': report.formalTrials,
          'interferenceRtMs': report.interferenceRtMs,
          'accuracy': summary.isNotEmpty
              ? '${(summary.first.accuracyMean * 100).toStringAsFixed(1)}%'
              : 'N/A',
          'meanRtMs': summary.isNotEmpty
              ? summary.first.rtMean?.toStringAsFixed(0) ?? 'N/A'
              : 'N/A',
          'color': Colors.red[400]!,
          'metrics': {
            '干扰效应 (RT)':
                '${report.interferenceRtMs?.toStringAsFixed(0) ?? 'N/A'} ms',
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
            builder: (_) => StroopCombinedReportView(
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

  StroopReportData _buildReport() {
    final startMs = _sessionStart!.millisecondsSinceEpoch;
    final trials = List<StroopTrialData>.from(_completed);
    return StroopReportData(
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
          StroopBehaviorController.computeSummaryByCondition(trials),
      interferenceRtMs: StroopBehaviorController.computeInterferenceRt(trials),
    );
  }

  double _stimulusFontSize(BuildContext context) {
    final shortest = MediaQuery.sizeOf(context).shortestSide;
    final scale = (shortest / 360.0).clamp(1.0, 1.6);
    return widget.config.fontSizePt * scale;
  }

  Widget _buildColorButton(StroopColorOption c) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => _onColorResponse(c.id),
            borderRadius: BorderRadius.circular(12),
            child: Ink(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade300, width: 1.5),
                boxShadow: const [
                  BoxShadow(
                      color: Colors.black12,
                      blurRadius: 4,
                      offset: Offset(0, 2)),
                ],
              ),
              child: Container(
                height: 64,
                alignment: Alignment.center,
                child: Text(
                  c.word,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppStyle.textMain,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildResponseButtons(List<StroopColorOption> colors) {
    if (colors.length <= 3) {
      return Row(children: colors.map(_buildColorButton).toList());
    }
    final row1Count = (colors.length + 1) ~/ 2;
    final row1 = colors.sublist(0, row1Count);
    final row2 = colors.sublist(row1Count);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(children: row1.map(_buildColorButton).toList()),
        Row(children: row2.map(_buildColorButton).toList()),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final spec = _currentSpec;
    final grayBg = widget.config.useGrayBackground;
    final bg = grayBg ? const Color(0xFF808080) : Colors.white;
    final fg = grayBg ? Colors.white : Colors.black87;
    final fixationColor = grayBg ? Colors.white : Colors.black54;
    final trialColors = spec != null
        ? widget.config.colorsForCount(spec.colorCount)
        : widget.config.colorsForCount(widget.config.singleColorCount);

    if (_phase == _StroopPhase.blockRest) {
      return Scaffold(
        backgroundColor: bg,
        body: Center(
          child: Text('Block 休息…', style: TextStyle(fontSize: 20, color: fg)),
        ),
      );
    }

    final ink = spec != null ? _colorById(spec.inkColorId) : null;
    final progress = '${_completed.length}/${_schedule.length}';
    final blockLabel = spec == null
        ? 'Stroop'
        : spec.isPractice
            ? '练习 · $progress'
            : 'Block ${spec.blockIndex} · ${spec.colorCount}色 · $progress';

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: bg,
        appBar: AppBar(
          backgroundColor: grayBg ? bg : null,
          foregroundColor: grayBg ? Colors.white : null,
          title: Text(blockLabel, style: const TextStyle(fontSize: 14)),
          leading: IconButton(
            icon: Icon(Icons.close, color: grayBg ? Colors.white : null),
            onPressed: () => _finishGame('用户退出'),
          ),
        ),
        body: ParadigmCenteredStimulusStage(
          bottomReservedHeight:
              ParadigmCenteredStimulusStage.stroopBottomReservedHeight,
          stimulus:
              _phase == _StroopPhase.fixation || _phase == _StroopPhase.iti
                  ? Text(
                      '+',
                      style: TextStyle(
                        color: fixationColor,
                        fontSize: 56,
                        fontWeight: FontWeight.w300,
                        height: 1,
                      ),
                    )
                  : _phase == _StroopPhase.stimulusVisible &&
                          spec != null &&
                          ink != null
                      ? Text(
                          spec.word,
                          style: TextStyle(
                            fontSize: _stimulusFontSize(context),
                            fontWeight: FontWeight.bold,
                            color: Color(ink.colorValue),
                            height: 1,
                            shadows: grayBg
                                ? const [
                                    Shadow(
                                        color: Colors.black54,
                                        blurRadius: 2,
                                        offset: Offset(1, 1)),
                                  ]
                                : null,
                          ),
                        )
                      : const SizedBox.shrink(),
          bottomChrome: Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
            child: IgnorePointer(
              ignoring: !_canRespond,
              child: Opacity(
                opacity: _canRespond ? 1 : 0,
                child: _buildResponseButtons(trialColors),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// 简要报告
// =============================================================================

class StroopReportView extends StatelessWidget {
  final StroopReportData report;
  final String endReason;

  const StroopReportView(
      {super.key, required this.report, required this.endReason});

  @override
  Widget build(BuildContext context) {
    final interference = report.interferenceRtMs;
    return ParadigmParticipantReportPage(
      taskTitle: 'Stroop 颜色词',
      domainLine: '测量认知控制与冲突加工，是注意与执行功能研究的核心工具',
      endReason: endReason,
      accentStart: const Color(0xFFDC2626),
      accentEnd: const Color(0xFFB91C1C),
      heroLabel: interference != null ? 'Stroop 干扰效应（RT）' : null,
      heroValue:
          interference != null ? '${interference.toStringAsFixed(0)} ms' : null,
      heroHint: interference != null ? '不一致相对一致条件的反应时差，文献核心指标' : null,
      summaryMetrics: [
        ParadigmReportMetric(
          label: '完成试次',
          value: '${report.totalTrials}',
          hint: '正式 ${report.formalTrials} · 练习 ${report.practiceTrials}',
          icon: Icons.palette_outlined,
        ),
      ],
      sections: [
        buildConditionSummarySection(
          title: '一致 / 不一致条件',
          subtitle: '正确率与 RT 为 Stroop 效应分析的基础',
          rows: report.summaryByCondition.map((s) => (
                condition: s.condition,
                trialCount: s.trialCount,
                accuracyMean: s.accuracyMean,
                rtMean: s.rtMean,
              )),
        ),
      ],
      insightLines: const [
        '当字义与颜色冲突时仍能正确反应，体现良好的认知控制能力。',
        '该范式自 1935 年沿用至今，是心理测评与脑电研究的金标准之一。',
      ],
      onDone: () => Navigator.pop(context),
    );
  }
}
