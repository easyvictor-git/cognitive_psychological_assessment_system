import 'dart:async';
import 'dart:math' as math;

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
import '../Controller/pal_behavior_controller.dart';
import '../States/global_state.dart';
import '../Widget/paradigm_tutorial_page.dart';
import 'pal_combined_rpt.dart';
import 'pal_task_config.dart';

export 'pal_task_config.dart'
    show
        PalTaskConfig,
        PalPresets,
        PalDifficultyScheduleMode,
        kPalClassicLevels,
        kPalClassicClinicalStageLoads,
        kPalCantabCLevels;

class PalPage extends StatelessWidget {
  const PalPage({super.key});

  @override
  Widget build(BuildContext context) => const PalConfigView();
}

class PalConfigView extends StatefulWidget {
  const PalConfigView({super.key});

  @override
  State<PalConfigView> createState() => _PalConfigViewState();
}

class _PalConfigViewState extends State<PalConfigView> {
  static const _paramsKey = 'pal_params';
  final PalTaskConfig _config = PalTaskConfig();
  late final TextEditingController _levelsController;

  @override
  void initState() {
    super.initState();
    _levelsController = TextEditingController(
      text: _config.customDifficultyLevels.join(','),
    );
    _load();
  }

  @override
  void dispose() {
    _levelsController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final json = await GlobalState.getInstance().loadGameParams(
      _paramsKey,
      _config.toJson(),
    );
    if (!mounted) return;
    setState(() {
      _config.applyPreset(PalTaskConfig.fromJson(json));
      _levelsController.text = _config.customDifficultyLevels.join(',');
    });
  }

  void _customize(VoidCallback update) {
    setState(() {
      update();
      _config.presetLabel = '';
    });
  }

  void _applyPreset(PalTaskConfig preset) {
    setState(() {
      _config.applyPreset(preset);
      _levelsController.text = _config.customDifficultyLevels.join(',');
    });
  }

  void _applyLevels() {
    final levels = _levelsController.text
        .split(RegExp(r'[,，\s]+'))
        .map((s) => int.tryParse(s.trim()))
        .whereType<int>()
        .map((v) => v.clamp(1, 8))
        .toList();
    if (levels.isEmpty) return;
    _customize(() {
      _config.customDifficultyLevels = levels;
      _config.difficultyScheduleMode = PalDifficultyScheduleMode.customList;
      _levelsController.text = levels.join(',');
    });
  }

  @override
  Widget build(BuildContext context) {
    final fromSetting = context.watch<GlobalState>().fromSetting;
    return Scaffold(
      appBar: AppBar(title: const Text('PAL 图形位置记忆配置')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _summary(),
          const SizedBox(height: 16),
          const Text(
            '推荐预设',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final preset in PalPresets.all())
                FilterChip(
                  label: Text(preset.presetLabel),
                  selected: _config.presetLabel == preset.presetLabel,
                  onSelected: (_) => _applyPreset(preset),
                ),
            ],
          ),
          const SizedBox(height: 8),
          ExpansionTile(
            initiallyExpanded: true,
            title: const Text(
              '图形数阶梯与 Block',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: DropdownButtonFormField<PalDifficultyScheduleMode>(
                  value: _config.difficultyScheduleMode,
                  decoration: const InputDecoration(
                    labelText: '安排模式',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: PalDifficultyScheduleMode.customList,
                      child: Text('自定义阶梯'),
                    ),
                    DropdownMenuItem(
                      value: PalDifficultyScheduleMode.gradient,
                      child: Text('连续梯度'),
                    ),
                    DropdownMenuItem(
                      value: PalDifficultyScheduleMode.single,
                      child: Text('固定图形数'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      _customize(
                        () => _config.difficultyScheduleMode = value,
                      );
                    }
                  },
                ),
              ),
              const SizedBox(height: 8),
              if (_config.difficultyScheduleMode ==
                  PalDifficultyScheduleMode.customList) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: TextField(
                    controller: _levelsController,
                    decoration: const InputDecoration(
                      labelText: '阶段负荷序列（如 1,1,2,2,3,3,6,8）',
                      border: OutlineInputBorder(),
                    ),
                    onSubmitted: (_) => _applyLevels(),
                  ),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Padding(
                    padding: const EdgeInsets.only(left: 12),
                    child: TextButton(
                      onPressed: _applyLevels,
                      child: const Text('应用阶梯'),
                    ),
                  ),
                ),
              ],
              if (_config.difficultyScheduleMode ==
                  PalDifficultyScheduleMode.gradient) ...[
                _intSlider(
                  '最少图形数',
                  _config.minDifficultyLevel,
                  1,
                  8,
                  1,
                  (v) => _customize(
                    () => _config.minDifficultyLevel = v,
                  ),
                ),
                _intSlider(
                  '最多图形数',
                  _config.maxDifficultyLevel,
                  1,
                  8,
                  1,
                  (v) => _customize(
                    () => _config.maxDifficultyLevel = v,
                  ),
                ),
                _intSlider(
                  '梯度步长',
                  _config.difficultyStep,
                  1,
                  3,
                  1,
                  (v) => _customize(() => _config.difficultyStep = v),
                ),
              ],
              if (_config.difficultyScheduleMode ==
                  PalDifficultyScheduleMode.single)
                _intSlider(
                  '固定图形数',
                  _config.singleDifficultyLevel,
                  1,
                  8,
                  1,
                  (v) => _customize(
                    () => _config.singleDifficultyLevel = v,
                  ),
                ),
              _intSlider(
                '序列中每项重复阶段数',
                _config.difficultyScheduleMode ==
                        PalDifficultyScheduleMode.single
                    ? _config.singleTrialsPerBlock
                    : _config.trialsPerDifficultyLevel,
                1,
                4,
                1,
                (v) => _customize(() {
                  if (_config.difficultyScheduleMode ==
                      PalDifficultyScheduleMode.single) {
                    _config.singleTrialsPerBlock = v;
                  } else {
                    _config.trialsPerDifficultyLevel = v;
                  }
                }),
              ),
              _intSlider(
                '正式 Block 数',
                _config.totalBlocks,
                1,
                4,
                1,
                (v) => _customize(() => _config.totalBlocks = v),
              ),
            ],
          ),
          ExpansionTile(
            title: const Text(
              '练习、重学与停止规则',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            children: [
              SwitchListTile(
                title: const Text('启用练习'),
                value: _config.enablePractice,
                onChanged: (v) => _customize(
                  () => _config.enablePractice = v,
                ),
              ),
              if (_config.enablePractice) ...[
                _intSlider(
                  '练习图形数',
                  _config.practicePatternCount,
                  1,
                  4,
                  1,
                  (v) => _customize(
                    () => _config.practicePatternCount = v,
                  ),
                ),
                _intSlider(
                  '练习阶段数',
                  _config.practiceStages,
                  1,
                  4,
                  1,
                  (v) => _customize(() => _config.practiceStages = v),
                ),
              ],
              _intSlider(
                '每阶段最多学习次数',
                _config.maxAttemptsPerStage,
                1,
                10,
                1,
                (v) => _customize(
                  () => _config.maxAttemptsPerStage = v,
                ),
              ),
              SwitchListTile(
                title: const Text('达到上限仍未全对时结束'),
                subtitle: const Text('经典行为结构采用此规则'),
                value: _config.stopAfterFailedStage,
                onChanged: (v) => _customize(
                  () => _config.stopAfterFailedStage = v,
                ),
              ),
              SwitchListTile(
                title: const Text('练习逐题反馈'),
                value: _config.practiceShowFeedback,
                onChanged: (v) => _customize(
                  () => _config.practiceShowFeedback = v,
                ),
              ),
              SwitchListTile(
                title: const Text('正式逐题反馈'),
                value: _config.formalShowFeedback,
                onChanged: (v) => _customize(
                  () => _config.formalShowFeedback = v,
                ),
              ),
            ],
          ),
          ExpansionTile(
            title: const Text(
              '编码与回忆时序',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            children: [
              _intSlider(
                '逐框编码 (ms)',
                _config.encodingMsPerBox,
                100,
                5000,
                100,
                (v) => _customize(() => _config.encodingMsPerBox = v),
              ),
              _intSlider(
                '注视 (ms)',
                _config.fixationDurationMs,
                100,
                1500,
                100,
                (v) => _customize(
                  () => _config.fixationDurationMs = v,
                ),
              ),
              _intSlider(
                '编码后保持 (ms)',
                _config.retentionDurationMs,
                0,
                2000,
                100,
                (v) => _customize(
                  () => _config.retentionDurationMs = v,
                ),
              ),
              _intSlider(
                '提示锁定、暂不可点击 (ms)',
                _config.recallCueOnlyMs,
                0,
                1200,
                50,
                (v) => _customize(() => _config.recallCueOnlyMs = v),
              ),
              _intSlider(
                '回忆时限 (ms，0=不限)',
                _config.recallResponseWindowMs,
                0,
                30000,
                1000,
                (v) => _customize(
                  () => _config.recallResponseWindowMs = v,
                ),
              ),
              _intSlider(
                '回忆间隔 (ms)',
                _config.isiDurationMs,
                100,
                2500,
                100,
                (v) => _customize(() => _config.isiDurationMs = v),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: AppStyle.cardDecoration,
            child: const Text(
              '数据标记：stage_attempt_start、encoding_box_onset/offset、'
              'retention_onset、recall_cue_onset、response_enabled、'
              'recall_response、recall_correct/error/miss、stage_retry。\n'
              '前额 EEG 主对齐 recall_cue_onset；建议比较高负荷与低负荷。',
              style: TextStyle(
                fontSize: 12,
                color: AppStyle.textSub,
                height: 1.45,
              ),
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 52,
            child: ElevatedButton(
              onPressed: () async {
                await GlobalState.getInstance().saveGameParams(
                  _paramsKey,
                  _config.toJson(),
                );
                if (!context.mounted) return;
                if (fromSetting) {
                  context.pop();
                } else {
                  context.push('/pal_tutorial_view', extra: _config);
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppStyle.primaryBlue,
                foregroundColor: Colors.white,
              ),
              child: Text(fromSetting ? '保存配置' : '下一步：说明'),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _summary() {
    final classic = _config.followsClassicBehavioralStructure;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: AppStyle.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _config.presetLabel.isEmpty ? '自定义配置' : '预设：${_config.presetLabel}',
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            _config.scheduleSummary,
            style: const TextStyle(color: AppStyle.textSub, height: 1.4),
          ),
          Text(
            '约 ${_config.estimatedDurationMinutes().toStringAsFixed(1)} 分钟',
            style: const TextStyle(color: AppStyle.textSub, height: 1.4),
          ),
          const SizedBox(height: 6),
          Text(
            classic
                ? '符合公开文献中的经典任务结构；本实现仍需等值验证后才能使用商业常模。'
                : '改编研究结构：报告会保留完整参数与偏离标记。',
            style: TextStyle(
              color:
                  classic ? const Color(0xFF166534) : const Color(0xFF9A3412),
              fontSize: 12,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }

  Widget _intSlider(
    String label,
    int value,
    int min,
    int max,
    int step,
    ValueChanged<int> onChanged,
  ) {
    final safeValue = value.clamp(min, max);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$label：$safeValue',
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
          Slider(
            value: safeValue.toDouble(),
            min: min.toDouble(),
            max: max.toDouble(),
            divisions: math.max(1, (max - min) ~/ step),
            onChanged: (v) {
              final snapped = min + (((v - min) / step).round() * step);
              onChanged(snapped.clamp(min, max));
            },
          ),
        ],
      ),
    );
  }
}

class PalTutorialView extends StatelessWidget {
  final PalTaskConfig config;
  final bool isInComboMode;
  final void Function(Map<String, dynamic> data)? onCompleted;
  final String? teachingVideoAsset;
  final String? startButtonLabel;
  final bool previewOnly;

  const PalTutorialView({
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
      gamePage: PalGameEngine(
        config: config,
        isInComboMode: isInComboMode,
        onCompleted: onCompleted,
      ),
      teachingVideoAsset: teachingVideoAsset,
      previewOnly: previewOnly,
      onPreviewCompleted: onCompleted,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ParadigmTutorialPage(
      automaticallyImplyLeading: !isInComboMode,
      startButtonLabel: startButtonLabel ??
          (teachingVideoAsset == null ? '进入范式练习和范式' : '进入教学视频'),
      title: '图形位置记忆',
      subtitle: '记住每个图形藏在哪个盒子里。',
      steps: [
        '先看屏幕中央的「+」。',
        '盒子会随机依次打开；有些盒子中有图形，有些是空的。请记住每个图形的位置。',
        '随后图形会在中央逐个出现，请点击它原来所在的盒子。',
        '一个阶段只学习一次；这一组有错误时，整组重新学习。',
        ParadigmTutorialCopy.practiceThenFormal(
          enablePractice: config.enablePractice,
          practiceCount: config.practiceRecallCount,
          formalCount: config.formalTrialCount,
          unit: '次首次回忆',
        ),
        if (config.recallResponseWindowMs <= 0)
          '选择阶段不限时。'
        else
          '请在${ParadigmTutorialCopy.durationMs(config.recallResponseWindowMs)}内选择。',
      ],
      tip: '保持头部稳定；看到中央图形后，等盒子允许点击再作答。',
      onStart: _start,
    );
  }
}

enum _PalPhase {
  fixation,
  encoding,
  retention,
  cueOnly,
  recall,
  feedback,
  iti,
  stageRetry,
  stageTransition,
}

class PalGameEngine extends StatefulWidget {
  final PalTaskConfig config;
  final bool isInComboMode;
  final void Function(Map<String, dynamic> data)? onCompleted;

  const PalGameEngine({
    super.key,
    required this.config,
    this.isInComboMode = false,
    this.onCompleted,
  });

  @override
  State<PalGameEngine> createState() => _PalGameEngineState();
}

class _PalGameEngineState extends State<PalGameEngine> {
  late final List<PalStageSpec> _schedule;
  late final DateTime _sessionStart;
  late final Map<String, dynamic> _sessionMeta;
  final PalBehaviorController _controller = PalBehaviorController();
  final List<PalTrialData> _trials = [];
  final List<PalStageAttemptData> _stageAttempts = [];

  int _stageIndex = 0;
  int _attemptIndex = 1;
  int _recallOrderIndex = 0;
  int _encodingBoxIndex = -1;
  int _attemptErrorCount = 0;
  int _lastBlock = 0;
  bool _active = true;
  bool _awaitingResponse = false;
  bool _attemptCaptured = false;
  double _frameMs = 16.67;
  Timer? _timer;
  PalStageSpec? _spec;
  _PalPhase _phase = _PalPhase.fixation;

  DateTime? _fixationOnset;
  DateTime? _encodingOnset;
  DateTime? _encodingEnd;
  DateTime? _retentionOnset;
  DateTime? _recallOnset;
  DateTime? _responseEnabledOnset;
  DateTime? _responseOnset;
  DateTime? _feedbackOnset;
  int? _selectedBox;
  bool _lastRecallCorrect = false;
  bool _stageTransitionSucceeded = false;

  final List<PalPhaseMarker> _attemptMarkers = [];
  final List<PalPhaseMarker> _recallMarkers = [];
  final List<PalEncodingEvent> _encodingEvents = [];
  final List<int> _attemptTrialIndexes = [];

  @override
  void initState() {
    super.initState();
    _sessionStart = DateTime.now();
    _frameMs = ParadigmGameHelpers.detectFrameCompensationMs();
    _schedule = widget.config.buildFullSchedule();
    ParadigmEegSessionTracker.instance.startSession(
      paradigmName: 'PAL',
      sessionId: _sessionStart.millisecondsSinceEpoch.toString(),
      totalBlocks: widget.config.totalBlocks,
      guineaPigId: GuineaPigCtl.instance.getCurrentGuineaPig().data?.id,
    );
    _sessionMeta = {
      'paradigmName': 'PAL',
      'paradigmFamily': 'VISUOSPATIAL_PAIRED_ASSOCIATES_LEARNING',
      'paradigmVersion': PalBehaviorController.paradigmVersion,
      'schemaVersion': PalBehaviorController.schemaVersion,
      'protocolId': widget.config.protocolId,
      'publishedClassicStructure':
          widget.config.followsClassicBehavioralStructure,
      'normativeComparisonEligible': false,
      'normativeComparisonReason':
          'Independent implementation; equivalence to proprietary delivery and scoring has not been established.',
      'presetLabel': widget.config.presetLabel,
      'scheduleSummary': widget.config.scheduleSummary,
      'taskConfig': widget.config.toJson(),
    };
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _beginStage(retry: false),
    );
  }

  @override
  void dispose() {
    _active = false;
    _timer?.cancel();
    super.dispose();
  }

  int _epoch(DateTime? value) =>
      ParadigmGameHelpers.compensatedEpoch(value, _frameMs);

  void _addAttemptMarker(
    String phase,
    DateTime time, {
    Map<String, dynamic>? meta,
  }) {
    _attemptMarkers.add(
      PalPhaseMarker(phase: phase, onsetMs: _epoch(time), meta: meta),
    );
  }

  void _addRecallMarker(
    String phase,
    DateTime time, {
    Map<String, dynamic>? meta,
  }) {
    final marker = PalPhaseMarker(
      phase: phase,
      onsetMs: _epoch(time),
      meta: meta,
    );
    _recallMarkers.add(marker);
    _attemptMarkers.add(marker);
  }

  Future<void> _beginStage({required bool retry}) async {
    if (!_active || !mounted) return;
    if (_stageIndex >= _schedule.length) {
      await _finish('完成');
      return;
    }

    final next = _schedule[_stageIndex];
    if (!retry && _stageIndex > 0) {
      final previous = _schedule[_stageIndex - 1];
      if (!previous.isPractice &&
          !next.isPractice &&
          next.blockIndex > previous.blockIndex) {
        await ParadigmGameHelpers.onFormalBlockBoundary(
          context: context,
          completedBlockIndex: previous.blockIndex,
          isActive: () => _active,
        );
        if (!_active || !mounted) return;
      }
    }

    _spec = next;
    if (!next.isPractice) _lastBlock = next.blockIndex;
    if (!retry) _attemptIndex = 1;
    _recallOrderIndex = 0;
    _encodingBoxIndex = -1;
    _attemptErrorCount = 0;
    _attemptCaptured = false;
    _awaitingResponse = false;
    _selectedBox = null;
    _fixationOnset = null;
    _encodingOnset = null;
    _encodingEnd = null;
    _retentionOnset = null;
    _attemptMarkers.clear();
    _recallMarkers.clear();
    _encodingEvents.clear();
    _attemptTrialIndexes.clear();

    final start = DateTime.now();
    _addAttemptMarker(
      'stage_attempt_start',
      start,
      meta: {
        'stageId': next.stageId,
        'attemptIndex': _attemptIndex,
        'patternCount': next.patternCount,
        'boxCount': next.boxCount,
      },
    );
    setState(() => _phase = _PalPhase.fixation);
    ParadigmGameHelpers.stampOnset((time) {
      if (!_active) return;
      _fixationOnset = time;
      _addAttemptMarker('fixation_onset', time);
      _timer?.cancel();
      _timer = Timer(
        Duration(milliseconds: widget.config.fixationDurationMs),
        _startEncoding,
      );
    });
  }

  void _startEncoding() {
    if (!_active || !mounted || _spec == null) return;
    _encodingBoxIndex = 0;
    setState(() => _phase = _PalPhase.encoding);
    ParadigmGameHelpers.stampOnset((time) {
      if (!_active) return;
      _encodingOnset = time;
      _addAttemptMarker(
        'encoding_onset',
        time,
        meta: {
          'patternCount': _spec!.patternCount,
          'boxCount': _spec!.boxCount,
        },
      );
      _showEncodingBox(0);
    });
  }

  void _showEncodingBox(int boxIndex) {
    if (!_active || !mounted || _spec == null) return;
    if (boxIndex >= _spec!.boxCount) {
      _startRetention();
      return;
    }
    _encodingBoxIndex = boxIndex;
    setState(() => _phase = _PalPhase.encoding);
    ParadigmGameHelpers.stampOnset((time) {
      if (!_active || _spec == null) return;
      final patternId = _spec!.boxPatternIds[boxIndex];
      final meta = <String, dynamic>{
        'sequenceIndex': boxIndex,
        'boxIndex': boxIndex,
        'containsPattern': patternId != null,
        if (patternId != null) 'patternId': patternId,
        if (patternId != null) 'patternSeed': _spec!.patternSeed(patternId),
        'renderConfirmed': true,
        'onsetSource': 'post_frame_callback',
        if (patternId != null)
          'patternVisualSpecification':
              _spec!.patternVisualSpec(patternId).toJson(),
      };
      _addAttemptMarker('encoding_box_onset', time, meta: meta);
      _timer?.cancel();
      _timer = Timer(
        Duration(milliseconds: widget.config.encodingMsPerBox),
        () {
          if (!_active || _spec == null) return;
          final offset = DateTime.now();
          _addAttemptMarker('encoding_box_offset', offset, meta: meta);
          _encodingEvents.add(
            PalEncodingEvent(
              sequenceIndex: boxIndex,
              boxIndex: boxIndex,
              patternId: patternId,
              patternSeed:
                  patternId == null ? null : _spec!.patternSeed(patternId),
              onsetMs: _epoch(time),
              offsetMs: _epoch(offset),
              renderConfirmed: true,
              patternVisualSpecification: patternId == null
                  ? null
                  : _spec!.patternVisualSpec(patternId).toJson(),
            ),
          );
          _showEncodingBox(boxIndex + 1);
        },
      );
    });
  }

  void _startRetention() {
    if (!_active || !mounted) return;
    _encodingBoxIndex = -1;
    final end = DateTime.now();
    _encodingEnd = end;
    _addAttemptMarker('encoding_end', end);
    setState(() => _phase = _PalPhase.retention);
    ParadigmGameHelpers.stampOnset((time) {
      if (!_active) return;
      _retentionOnset = time;
      _addAttemptMarker('retention_onset', time);
      _timer?.cancel();
      _timer = Timer(
        Duration(milliseconds: widget.config.retentionDurationMs),
        _startRecallCue,
      );
    });
  }

  int get _currentPatternId => _spec!.recallPatternIds[_recallOrderIndex];

  void _startRecallCue() {
    if (!_active || !mounted || _spec == null) return;
    if (_recallOrderIndex >= _spec!.recallPatternIds.length) {
      _completeStageAttempt();
      return;
    }
    _awaitingResponse = false;
    _selectedBox = null;
    _recallOnset = null;
    _responseEnabledOnset = null;
    _responseOnset = null;
    _feedbackOnset = null;
    _recallMarkers.clear();
    setState(() => _phase = _PalPhase.cueOnly);
    ParadigmGameHelpers.stampOnset((time) {
      if (!_active || _spec == null) return;
      _recallOnset = time;
      _addRecallMarker(
        'recall_cue_onset',
        time,
        meta: {
          'stageId': _spec!.stageId,
          'attemptIndex': _attemptIndex,
          'recallOrderIndex': _recallOrderIndex,
          'patternId': _currentPatternId,
          'patternSeed': _spec!.patternSeed(_currentPatternId),
          'correctBoxIndex': _spec!.boxIndexForPattern(_currentPatternId),
          'patternCount': _spec!.patternCount,
        },
      );
      _timer?.cancel();
      _timer = Timer(
        Duration(milliseconds: widget.config.recallCueOnlyMs),
        _enableResponse,
      );
    });
  }

  void _enableResponse() {
    if (!_active || !mounted || _spec == null) return;
    setState(() {
      _phase = _PalPhase.recall;
      _awaitingResponse = true;
    });
    ParadigmGameHelpers.stampOnset((time) {
      if (!_active) return;
      _responseEnabledOnset = time;
      _addRecallMarker('response_enabled', time);
      final limit = widget.config.recallResponseWindowMs;
      if (limit > 0) {
        _timer?.cancel();
        _timer = Timer(
          Duration(milliseconds: limit),
          () {
            if (_awaitingResponse) {
              _finalizeRecall(selectedBox: null, miss: true);
            }
          },
        );
      }
    });
  }

  void _onBoxTap(int boxIndex) {
    if (!_awaitingResponse || _phase != _PalPhase.recall) return;
    _finalizeRecall(selectedBox: boxIndex, miss: false);
  }

  void _finalizeRecall({
    required int? selectedBox,
    required bool miss,
  }) {
    if (!_awaitingResponse || _spec == null) return;
    _awaitingResponse = false;
    _timer?.cancel();
    _responseOnset = miss ? null : DateTime.now();
    final correctBox = _spec!.boxIndexForPattern(_currentPatternId);
    final correct = !miss && selectedBox == correctBox;
    _selectedBox = selectedBox;
    _lastRecallCorrect = correct;
    if (!correct) _attemptErrorCount++;

    if (_responseOnset != null) {
      _addRecallMarker(
        'recall_response',
        _responseOnset!,
        meta: {'selectedBoxIndex': selectedBox},
      );
    }
    final outcomeTime = DateTime.now();
    _addRecallMarker(
      miss ? 'recall_miss' : (correct ? 'recall_correct' : 'recall_error'),
      outcomeTime,
      meta: {
        'selectedBoxIndex': selectedBox,
        'correctBoxIndex': correctBox,
      },
    );

    final showFeedback = _spec!.isPractice
        ? widget.config.practiceShowFeedback
        : widget.config.formalShowFeedback;
    if (showFeedback) {
      setState(() => _phase = _PalPhase.feedback);
      ParadigmGameHelpers.stampOnset((time) {
        if (!_active) return;
        _feedbackOnset = time;
        _addRecallMarker(
          'feedback_onset',
          time,
          meta: {'isCorrect': correct},
        );
        _recordRecall(
          selectedBox: selectedBox,
          miss: miss,
          correct: correct,
        );
        _timer = Timer(const Duration(milliseconds: 450), _startIti);
      });
    } else {
      _recordRecall(
        selectedBox: selectedBox,
        miss: miss,
        correct: correct,
      );
      _startIti();
    }
  }

  void _recordRecall({
    required int? selectedBox,
    required bool miss,
    required bool correct,
  }) {
    final end = DateTime.now();
    _addRecallMarker('trial_end', end);
    int? cueRt;
    int? decisionRt;
    if (_responseOnset != null && _recallOnset != null) {
      cueRt = (_responseOnset!.millisecondsSinceEpoch -
              _recallOnset!.millisecondsSinceEpoch -
              _frameMs.round())
          .clamp(0, 999999);
    }
    if (_responseOnset != null && _responseEnabledOnset != null) {
      decisionRt = (_responseOnset!.millisecondsSinceEpoch -
              _responseEnabledOnset!.millisecondsSinceEpoch -
              _frameMs.round())
          .clamp(0, 999999);
    }
    final trialIndex = _trials.length + 1;
    _attemptTrialIndexes.add(trialIndex);
    _trials.add(
      PalTrialData(
        trialIndex: trialIndex,
        blockIndex: _spec!.blockIndex,
        isPractice: _spec!.isPractice,
        stageId: _spec!.stageId,
        stageAttemptId: '${_spec!.stageId}_a$_attemptIndex',
        stageIndexInBlock: _spec!.stageIndexInBlock,
        patternCount: _spec!.patternCount,
        boxCount: _spec!.boxCount,
        attemptIndex: _attemptIndex,
        recallOrderIndex: _recallOrderIndex,
        patternId: _currentPatternId,
        patternSeed: _spec!.patternSeed(_currentPatternId),
        correctBoxIndex: _spec!.boxIndexForPattern(_currentPatternId),
        selectedBoxIndex: selectedBox,
        isCorrect: correct,
        isMiss: miss,
        fixationOnset: _fixationOnset == null ? null : _epoch(_fixationOnset),
        encodingOnset: _encodingOnset == null ? null : _epoch(_encodingOnset),
        encodingEndOnset: _encodingEnd == null ? null : _epoch(_encodingEnd),
        retentionOnset:
            _retentionOnset == null ? null : _epoch(_retentionOnset),
        recallOnset: _recallOnset == null ? null : _epoch(_recallOnset),
        responseEnabledOnset: _responseEnabledOnset == null
            ? null
            : _epoch(_responseEnabledOnset),
        responseOnset: _responseOnset == null ? null : _epoch(_responseOnset),
        feedbackOnset: _feedbackOnset == null ? null : _epoch(_feedbackOnset),
        trialEnd: _epoch(end),
        rt: cueRt,
        decisionRt: decisionRt,
        stageSeed: _spec!.stageSeed,
        patternVisualSpecification:
            _spec!.patternVisualSpec(_currentPatternId).toJson(),
        phaseMarkers: List<PalPhaseMarker>.from(_recallMarkers),
      ),
    );
    if (!_spec!.isPractice) _lastBlock = _spec!.blockIndex;
  }

  void _startIti() {
    if (!_active || !mounted) return;
    setState(() => _phase = _PalPhase.iti);
    _timer?.cancel();
    _timer = Timer(
      Duration(milliseconds: widget.config.isiDurationMs),
      () {
        _recallOrderIndex++;
        _startRecallCue();
      },
    );
  }

  void _completeStageAttempt() {
    if (!_active || !mounted || _spec == null || _attemptCaptured) return;
    final completed = _attemptErrorCount == 0;
    final willRetry =
        !completed && _attemptIndex < widget.config.maxAttemptsPerStage;
    final discontinue = !completed &&
        !willRetry &&
        !_spec!.isPractice &&
        widget.config.stopAfterFailedStage;
    final end = DateTime.now();
    _addAttemptMarker(
      completed
          ? 'stage_complete'
          : willRetry
              ? 'stage_retry'
              : discontinue
                  ? 'task_discontinued'
                  : 'stage_failed_continue',
      end,
      meta: {
        'errorCount': _attemptErrorCount,
        'attemptIndex': _attemptIndex,
        'persistedInStageAttempt': true,
      },
    );
    _captureStageAttempt(
      end: end,
      completed: completed,
      willRetry: willRetry,
      discontinued: discontinue,
    );

    if (completed) {
      _stageTransitionSucceeded = true;
      _stageIndex++;
      _attemptIndex = 1;
      setState(() => _phase = _PalPhase.stageTransition);
      _timer = Timer(
        const Duration(milliseconds: 650),
        () => _beginStage(retry: false),
      );
      return;
    }
    if (willRetry) {
      _attemptIndex++;
      setState(() => _phase = _PalPhase.stageRetry);
      _timer = Timer(
        const Duration(milliseconds: 1000),
        () => _beginStage(retry: true),
      );
      return;
    }
    if (discontinue) {
      _stageTransitionSucceeded = false;
      setState(() => _phase = _PalPhase.stageTransition);
      _timer = Timer(
        const Duration(milliseconds: 700),
        () => _finish('达到阶段尝试上限'),
      );
      return;
    }
    _stageTransitionSucceeded = false;
    _stageIndex++;
    _attemptIndex = 1;
    setState(() => _phase = _PalPhase.stageTransition);
    _timer = Timer(
      const Duration(milliseconds: 700),
      () => _beginStage(retry: false),
    );
  }

  void _captureStageAttempt({
    required DateTime end,
    required bool completed,
    required bool willRetry,
    required bool discontinued,
  }) {
    if (_attemptCaptured || _spec == null) return;
    _attemptCaptured = true;
    _stageAttempts.add(
      PalStageAttemptData(
        stageAttemptId: '${_spec!.stageId}_a$_attemptIndex',
        stageId: _spec!.stageId,
        blockIndex: _spec!.blockIndex,
        isPractice: _spec!.isPractice,
        stageIndexInBlock: _spec!.stageIndexInBlock,
        patternCount: _spec!.patternCount,
        boxCount: _spec!.boxCount,
        attemptIndex: _attemptIndex,
        maxAttempts: widget.config.maxAttemptsPerStage,
        stageSeed: _spec!.stageSeed,
        boxPatternIds: List<int?>.from(_spec!.boxPatternIds),
        recallPatternIds: List<int>.from(_spec!.recallPatternIds),
        fixationOnset: _fixationOnset == null ? null : _epoch(_fixationOnset),
        encodingOnset: _encodingOnset == null ? null : _epoch(_encodingOnset),
        encodingEndOnset: _encodingEnd == null ? null : _epoch(_encodingEnd),
        retentionOnset:
            _retentionOnset == null ? null : _epoch(_retentionOnset),
        stageAttemptEnd: _epoch(end),
        errorCount: _attemptErrorCount,
        completed: completed,
        willRetry: willRetry,
        taskDiscontinued: discontinued,
        recallTrialIndexes: List<int>.from(_attemptTrialIndexes),
        encodingEvents: List<PalEncodingEvent>.from(_encodingEvents),
        phaseMarkers: List<PalPhaseMarker>.from(_attemptMarkers),
        stimulusSpecification: _spec!.stimulusSpecification,
      ),
    );
  }

  void _captureAbortedAttempt(String reason) {
    if (_spec == null || _attemptCaptured || _attemptMarkers.isEmpty) return;
    final end = DateTime.now();
    _addAttemptMarker('stage_aborted', end, meta: {'reason': reason});
    _captureStageAttempt(
      end: end,
      completed: false,
      willRetry: false,
      discontinued: true,
    );
  }

  Future<void> _finish(String reason) async {
    if (!_active) return;
    _captureAbortedAttempt(reason);
    _active = false;
    _timer?.cancel();
    final recordId = DateTime.now().millisecondsSinceEpoch.toString();
    ParadigmEegSessionTracker.instance.setBehavioralRecordId(recordId);
    if (_lastBlock > 0) {
      await ParadigmEegSessionTracker.instance
          .recordBlockEndAndWriteManifest(blockIndex: _lastBlock);
    } else if (_trials.any((t) => !t.isPractice)) {
      await ParadigmEegSessionTracker.instance
          .recordBlockEndAndWriteManifest(blockIndex: 1);
    }
    final recordingPath = GlobalStates.instance.currentRecord?.storagePath;
    if (recordingPath != null) {
      await ParadigmEegSessionTracker.instance
          .writeSessionManifestTo(recordingPath);
    }
    await RecordManager.instance.safeStopRecord();
    EasyLoading.show(status: widget.isInComboMode ? '保存数据中...' : '报告生成中...');

    final report = PalReportData(
      recordId: recordId,
      guineaPigId: GuineaPigCtl.instance.getCurrentGuineaPig().data?.id,
      sessionId: _sessionStart.millisecondsSinceEpoch.toString(),
      startTime: _sessionStart.millisecondsSinceEpoch,
      endTime: DateTime.now().millisecondsSinceEpoch,
      totalTrials: _trials.length,
      formalTrials: _trials.where((t) => !t.isPractice).length,
      sessionMeta: {..._sessionMeta, 'endReason': reason},
      trials: List<PalTrialData>.from(_trials),
      stageAttempts: List<PalStageAttemptData>.from(_stageAttempts),
    );

    final eegBlocks = ParadigmEegSessionTracker.instance.blocks
        .map((block) => Map<String, dynamic>.from(block))
        .toList();
    final eegMeta =
        ParadigmEegSessionTracker.instance.buildTrialsDataMetaExtension();
    final localId = await _controller.saveToLocal(report);
    final participantName =
        GuineaPigCtl.instance.getCurrentGuineaPig().data?.name ?? '未命名被试';
    if (recordingPath != null) {
      await _controller.saveToRecordingFolder(
        report,
        recordingPath,
        participantName,
        eegSessionMeta: eegMeta,
      );
    }
    final participantId = report.guineaPigId;
    if (participantId != null && participantId.isNotEmpty) {
      await _controller.uploadToCloud(localId, eegSessionMeta: eegMeta);
    }

    if (widget.isInComboMode && widget.onCompleted != null) {
      ParadigmEegSessionTracker.instance.clear();
      if (EasyLoading.isShow) EasyLoading.dismiss();
      if (!mounted) return;
      final cb = widget.onCompleted!;
      Navigator.of(context).pop();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        cb({
          'paradigmId': 'pal',
          'name': 'PAL 图形位置记忆',
          'recordId': report.recordId,
          'localRecordId': localId,
          'sessionId': report.sessionId,
          'formalTrials': report.formalTrials,
          'stageAttempts': report.stageAttempts.length,
          'eegBlockManifests': eegMeta['eegBlockManifests'],
        });
      });
      return;
    }

    ParadigmDisplayEegResult? eegResult;
    String? eegProcessingError;
    try {
      final eegInput = await ParadigmEegCsvLoader.load(
        blocks: eegBlocks,
        trials: palTrialsToOnsets(report.trials),
        recordingPath: recordingPath,
        paradigmLabel: 'PAL',
      );
      eegResult = await ParadigmDisplayEegProcessor.processForReport(
        eegInput.eeg,
        eegInput.epochs,
        ParadigmDisplayEegProfile.pal,
      );
    } catch (error) {
      eegProcessingError = error.toString();
    }

    ParadigmEegSessionTracker.instance.clear();
    if (EasyLoading.isShow) EasyLoading.dismiss();
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => PalCombinedReportView(
          report: report,
          eegResult: eegResult,
          eegProcessingError: eegProcessingError,
          endReason: reason,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final spec = _spec;
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: const Color(0xFF0A0F1C),
        appBar: AppBar(
          backgroundColor: const Color(0xFF111827),
          foregroundColor: Colors.white,
          title: Text(
            spec == null
                ? 'PAL 图形位置记忆'
                : '${spec.isPractice ? "练习" : "Block ${spec.blockIndex}"}'
                    ' · 阶段 ${_stageIndex + 1}/${_schedule.length}'
                    ' · 第 $_attemptIndex 次学习',
          ),
          leading: IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => _finish('退出'),
          ),
        ),
        body: spec == null
            ? const Center(child: CircularProgressIndicator())
            : SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Expanded(child: _phaseContent(spec)),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  Widget _phaseContent(PalStageSpec spec) {
    if (_phase == _PalPhase.fixation) {
      return const Center(
        child: Text('+', style: TextStyle(color: Colors.white, fontSize: 64)),
      );
    }
    if (_phase == _PalPhase.retention || _phase == _PalPhase.iti) {
      return Center(
        child: Text(
          _phase == _PalPhase.retention ? '+' : '',
          style: const TextStyle(color: Colors.white, fontSize: 52),
        ),
      );
    }
    if (_phase == _PalPhase.stageRetry || _phase == _PalPhase.stageTransition) {
      final retry = _phase == _PalPhase.stageRetry;
      return Center(
        child: Icon(
          retry
              ? Icons.replay_rounded
              : (_stageTransitionSucceeded
                  ? Icons.check_circle_outline
                  : Icons.cancel_outlined),
          size: 76,
          color: retry
              ? Colors.amber
              : (_stageTransitionSucceeded
                  ? Colors.greenAccent
                  : Colors.redAccent),
        ),
      );
    }

    final showCue = _phase == _PalPhase.cueOnly ||
        _phase == _PalPhase.recall ||
        _phase == _PalPhase.feedback;
    return Column(
      children: [
        if (showCue) ...[
          SizedBox(
            width: 118,
            height: 118,
            child: _PalPatternTile(
              patternSeed: spec.patternSeed(_currentPatternId),
            ),
          ),
          const SizedBox(height: 12),
        ],
        Expanded(child: _buildBoard(spec)),
      ],
    );
  }

  Widget _buildBoard(PalStageSpec spec) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final side = math.min(constraints.maxWidth, constraints.maxHeight);
        final boxSize = math.min(
          spec.boxCount == 8 ? side * 0.18 : side * 0.21,
          118.0,
        );
        final centerX = constraints.maxWidth / 2;
        final centerY = constraints.maxHeight / 2;
        final radius = math.max(0.0, side / 2 - boxSize / 2 - 12);
        return Stack(
          children: [
            for (var index = 0; index < spec.boxCount; index++)
              Positioned(
                left: centerX +
                    radius *
                        math.cos(-math.pi / 2 +
                            2 * math.pi * index / spec.boxCount) -
                    boxSize / 2,
                top: centerY +
                    radius *
                        math.sin(-math.pi / 2 +
                            2 * math.pi * index / spec.boxCount) -
                    boxSize / 2,
                width: boxSize,
                height: boxSize,
                child: _PalLocationBox(
                  open: _phase == _PalPhase.encoding &&
                      index == _encodingBoxIndex,
                  patternSeed: spec.boxPatternIds[index] == null
                      ? null
                      : spec.patternSeed(spec.boxPatternIds[index]!),
                  enabled: _phase == _PalPhase.recall && _awaitingResponse,
                  selected:
                      _phase == _PalPhase.feedback && _selectedBox == index,
                  correctAnswer: _phase == _PalPhase.feedback &&
                      _lastRecallCorrect &&
                      spec.boxIndexForPattern(_currentPatternId) == index,
                  onTap: () => _onBoxTap(index),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _PalLocationBox extends StatelessWidget {
  final bool open;
  final int? patternSeed;
  final bool enabled;
  final bool selected;
  final bool correctAnswer;
  final VoidCallback onTap;

  const _PalLocationBox({
    required this.open,
    required this.patternSeed,
    required this.enabled,
    required this.selected,
    required this.correctAnswer,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final borderColor = correctAnswer
        ? Colors.greenAccent
        : selected
            ? Colors.redAccent
            : enabled
                ? const Color(0xFF60A5FA)
                : const Color(0xFFD1D5DB);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(10),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          decoration: BoxDecoration(
            color: open ? const Color(0xFF111827) : Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: borderColor, width: selected ? 4 : 3),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.35),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 160),
            child: open
                ? patternSeed == null
                    ? const SizedBox.shrink(key: ValueKey('empty'))
                    : Padding(
                        key: ValueKey('pattern_$patternSeed'),
                        padding: const EdgeInsets.all(6),
                        child: _PalPatternTile(patternSeed: patternSeed!),
                      )
                : const SizedBox.expand(key: ValueKey('closed')),
          ),
        ),
      ),
    );
  }
}

class _PalPatternTile extends StatelessWidget {
  final int patternSeed;

  const _PalPatternTile({required this.patternSeed});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(7),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(7),
        child: CustomPaint(
          painter: _PalAbstractPatternPainter(
            PalPatternVisualSpec.generate(patternSeed),
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

class _PalAbstractPatternPainter extends CustomPainter {
  final PalPatternVisualSpec spec;

  const _PalAbstractPatternPainter(this.spec);

  static const _colors = [
    Color(0xFFDC2626),
    Color(0xFF2563EB),
    Color(0xFF059669),
    Color(0xFF7C3AED),
    Color(0xFFEA580C),
    Color(0xFF0891B2),
    Color(0xFFBE185D),
    Color(0xFF4338CA),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = Color(spec.backgroundArgb),
    );
    for (final element in spec.elements) {
      final color = _colors[element.colorIndex % _colors.length];
      final paint = Paint()
        ..color = color.withOpacity(0.82)
        ..strokeWidth = math.max(2.0, size.shortestSide * 0.045)
        ..style = element.filled ? PaintingStyle.fill : PaintingStyle.stroke;
      final x = size.width * element.xNorm;
      final y = size.height * element.yNorm;
      final radius = size.shortestSide * element.radiusNorm;
      switch (element.shape) {
        case 0:
          canvas.drawCircle(Offset(x, y), radius, paint);
        case 1:
          canvas.drawRect(
            Rect.fromCenter(
              center: Offset(x, y),
              width: radius * 1.8,
              height: radius * 1.2,
            ),
            paint,
          );
        case 2:
          final path = Path()
            ..moveTo(x, y - radius)
            ..lineTo(x + radius, y + radius)
            ..lineTo(x - radius, y + radius)
            ..close();
          canvas.drawPath(path, paint);
        case 3:
          canvas.drawLine(
            Offset(x - radius, y - radius),
            Offset(x + radius, y + radius),
            paint,
          );
          canvas.drawLine(
            Offset(x + radius, y - radius),
            Offset(x - radius, y + radius),
            paint,
          );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PalAbstractPatternPainter oldDelegate) =>
      oldDelegate.spec.seed != spec.seed;
}
