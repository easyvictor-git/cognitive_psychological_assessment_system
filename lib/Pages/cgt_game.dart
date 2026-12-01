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
import '../Widget/paradigm_tutorial_page.dart';
import '../Controller/cgt_behavior_controller.dart';
import '../States/global_state.dart';
import 'package:cognitive_psychological_assessment_system/Pages/cgt_combined_rpt.dart';
import 'cgt_task_config.dart';

export 'cgt_task_config.dart' show CgtTaskConfig, CgtPresets, CgtTrialSpec;

class CgtPage extends StatelessWidget {
  const CgtPage({super.key});
  @override
  Widget build(BuildContext context) => const CgtConfigView();
}

class CgtConfigView extends StatefulWidget {
  const CgtConfigView({super.key});
  @override
  State<CgtConfigView> createState() => _CgtConfigViewState();
}

class _CgtConfigViewState extends State<CgtConfigView> {
  static const _paramsKey = 'cgt_params';
  final CgtTaskConfig _config = CgtTaskConfig();

  @override
  void initState() {
    super.initState();
    _loadParams();
  }

  Future<void> _loadParams() async {
    final m = await GlobalState.getInstance()
        .loadGameParams(_paramsKey, _config.toJson());
    if (!mounted) return;
    setState(() => _config.applyPreset(CgtTaskConfig.fromJson(m)));
  }

  Widget _slider(
      String label, int value, int min, int max, ValueChanged<int> onChanged) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(width: 120, child: Text(label)),
          Expanded(
            child: Slider(
              value: value.toDouble(),
              min: min.toDouble(),
              max: max.toDouble(),
              divisions: (max - min) ~/ 5,
              label: '$value',
              onChanged: (v) => setState(() {
                onChanged(v.round());
                _config.presetLabel = '';
              }),
            ),
          ),
          Text('$value'),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final fromSetting = context.watch<GlobalState>().fromSetting;
    return Scaffold(
      appBar: AppBar(title: const Text('CGT 剑桥博弈')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: AppStyle.cardDecoration,
              width: double.infinity,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                      _config.presetLabel.isEmpty ? '自定义' : _config.presetLabel,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text(_config.scheduleSummary,
                      style: const TextStyle(
                          color: AppStyle.textSub, height: 1.4)),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: CgtPresets.all()
                  .map((p) => FilterChip(
                        label: Text(p.presetLabel),
                        selected: _config.presetLabel == p.presetLabel,
                        onSelected: (_) =>
                            setState(() => _config.applyPreset(p)),
                      ))
                  .toList(),
            ),
            if (_config.useCantabRatioLadder)
              Text(
                '公开 CGT 结构：9 比例 × ${_config.ratioCycles} 下注区块 = ${_config.trialsPerBlockLadder} 试/录制 Block',
                style: const TextStyle(color: AppStyle.textSub, height: 1.4),
              )
            else
              _slider('每 Block 试次', _config.singleTrialsPerBlock, 12, 80,
                  (v) => _config.singleTrialsPerBlock = v),
            _slider('起始分数', _config.startingPoints, 50, 200,
                (v) => _config.startingPoints = v),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: () async {
                  await GlobalState.getInstance()
                      .saveGameParams(_paramsKey, _config.toJson());
                  if (!context.mounted) return;
                  if (fromSetting) {
                    context.pop();
                  } else {
                    context.push('/cgt_tutorial_view', extra: _config);
                  }
                },
                style: ElevatedButton.styleFrom(
                    backgroundColor: AppStyle.primaryBlue,
                    foregroundColor: Colors.white),
                child: Text(fromSetting ? '保存配置' : '下一步：说明'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CgtTutorialView extends StatelessWidget {
  final CgtTaskConfig config;
  final bool isInComboMode;
  final void Function(Map<String, dynamic> data)? onCompleted;
  final String? teachingVideoAsset;
  final String? startButtonLabel;
  final bool previewOnly;

  const CgtTutorialView({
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
      gamePage: CgtGameEngine(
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
      automaticallyImplyLeading: !isInComboMode,
      startButtonLabel:
          startButtonLabel ?? (isInComboMode ? '进入范式练习和范式' : '开始测评'),
      deferLeadOffGateToVideo: hasVideo,
      title: '剑桥博弈',
      subtitle:
          hasVideo ? '选红/蓝盒，再选下注比例；押中加分、押错扣分。' : '根据红盒、蓝盒里的代币数量，决定押哪一边、押多少分。',
      steps: hasVideo
          ? ParadigmTutorialCopy.stepsWithTeachingVideo(const [
              '先看两色盒内代币数，点你认为更可能中奖的颜色。',
              '再按亮起比例下注；顺序有时升有时降。',
            ])
          : [
              '先看「+」。',
              '屏幕上会出现红色盒子和蓝色盒子，盒内数字表示该颜色代币有多少枚。',
              '先点你认为更可能藏有代币的颜色（红或蓝）。',
              '随后下注比例会按 5%、25%、50%、75%、95% 升序或降序逐个亮起；亮到你愿意押的比例时点击。',
              '系统会从两色代币中随机抽一枚：押中颜色则加上你押的分数，押错则扣除同样分数。',
              '每个正式下注区块以 ${config.startingPoints} 分起步；押中的分数会增加，押错则扣除。',
              if (config.decisionWindowMs <= 0)
                '颜色选择不限时；每档下注比例亮起 ${ParadigmTutorialCopy.durationMs(config.betStepDurationMs)}。'
              else
                '请在 ${ParadigmTutorialCopy.durationMs(config.decisionWindowMs)} 内选择颜色；每档下注比例亮起 ${ParadigmTutorialCopy.durationMs(config.betStepDurationMs)}。',
              ParadigmTutorialCopy.practiceThenFormal(
                enablePractice: config.enablePractice,
                practiceCount: config.practiceTrials,
                formalCount: config.formalTrialCount,
              ),
            ],
      tip: hasVideo ? null : '下注顺序有时从小到大、有时从大到小；不要只因为某个比例先出现就立刻选择。',
      onStart: _start,
    );
  }
}

enum _CgtPhase { fixation, decision, betting, outcome, iti }

class CgtGameEngine extends StatefulWidget {
  final CgtTaskConfig config;
  final bool isInComboMode;
  final void Function(Map<String, dynamic> data)? onCompleted;

  const CgtGameEngine({
    super.key,
    required this.config,
    this.isInComboMode = false,
    this.onCompleted,
  });
  @override
  State<CgtGameEngine> createState() => _CgtGameEngineState();
}

class _CgtGameEngineState extends State<CgtGameEngine> {
  late final List<CgtTrialSpec> _schedule;
  late final int _scheduleSeed;
  int _idx = 0;
  bool _active = true;
  _CgtPhase _phase = _CgtPhase.fixation;
  CgtTrialSpec? _spec;
  Timer? _timer;
  double _frameMs = 16.67;
  DateTime? _fixationOnset;
  DateTime? _decisionOnset;
  DateTime? _colorResponseOnset;
  DateTime? _bettingOnset;
  DateTime? _responseOnset;
  DateTime? _outcomeOnset;
  DateTime? _outcomeOffset;
  int _lastBlock = 0;
  int _points = 0;
  int _assessmentBlockIndex = 0;
  String? _chosenColor;
  int? _chosenBet;
  int? _chosenBetPercent;
  int? _chosenBetOptionIndex;
  int _currentBetOptionIndex = -1;
  bool _autoSelectedBet = false;
  final List<CgtPhaseMarker> _phaseMarkers = [];
  final List<Map<String, dynamic>> _assessmentBlockAborts = [];
  bool? _pendingWon;
  bool _pendingMiss = false;
  int? _pendingColorDecisionRt;
  int? _pendingBetDecisionRt;
  int _pendingPointsBefore = 0;
  final _trials = <CgtTrialData>[];
  final _ctrl = CgtBehaviorController();
  late final DateTime _sessionStart;
  late final Map<String, dynamic> _sessionMeta;
  String _outcomeText = '';

  @override
  void initState() {
    super.initState();
    _sessionStart = DateTime.now();
    _points = widget.config.startingPoints;
    _frameMs = ParadigmGameHelpers.detectFrameCompensationMs();
    _scheduleSeed = _sessionStart.millisecondsSinceEpoch;
    _schedule = widget.config.buildFullSchedule(shuffleSeed: _scheduleSeed);
    ParadigmEegSessionTracker.instance.startSession(
      paradigmName: 'CGT',
      sessionId: _sessionStart.millisecondsSinceEpoch.toString(),
      totalBlocks: widget.config.totalBlocks,
      guineaPigId: GuineaPigCtl.instance.getCurrentGuineaPig().data?.id,
    );
    _sessionMeta = {
      'paradigmName': 'CGT',
      'paradigmVersion': '2.1',
      'schemaVersion': 3,
      'presetLabel': widget.config.presetLabel,
      'scheduleSummary': widget.config.scheduleSummary,
      'startingPoints': widget.config.startingPoints,
      'betPercents': kCgtCantabBetPercents,
      'betStepDurationMs': widget.config.betStepDurationMs,
      'assessmentBlockCount':
          widget.config.useCantabRatioLadder ? widget.config.ratioCycles : 0,
      'scheduleSeed': _scheduleSeed,
      'normativeComparisonEligible': false,
      'methodComparisonEligible': true,
    };
    WidgetsBinding.instance.addPostFrameCallback((_) => _nextTrial());
  }

  @override
  void dispose() {
    _active = false;
    _timer?.cancel();
    super.dispose();
  }

  int _epoch(DateTime? t) => ParadigmGameHelpers.compensatedEpoch(t, _frameMs);

  Future<void> _nextTrial() async {
    if (!_active || !mounted) return;
    if (_idx >= _schedule.length) {
      await _finish('完成');
      return;
    }
    final spec = _schedule[_idx];
    if (_idx > 0) {
      final prev = _schedule[_idx - 1];
      if (!prev.isPractice &&
          !spec.isPractice &&
          spec.blockIndex > prev.blockIndex) {
        await ParadigmGameHelpers.onFormalBlockBoundary(
          context: context,
          completedBlockIndex: prev.blockIndex,
          isActive: () => _active,
        );
      }
    }
    _spec = spec;
    if (!spec.isPractice &&
        spec.assessmentBlockIndex > 0 &&
        spec.assessmentBlockIndex != _assessmentBlockIndex) {
      _assessmentBlockIndex = spec.assessmentBlockIndex;
      _points = widget.config.startingPoints;
    }
    _chosenColor = null;
    _chosenBet = null;
    _chosenBetPercent = null;
    _chosenBetOptionIndex = null;
    _currentBetOptionIndex = -1;
    _autoSelectedBet = false;
    _pendingWon = null;
    _pendingMiss = false;
    _pendingColorDecisionRt = null;
    _pendingBetDecisionRt = null;
    _pendingPointsBefore = _points;
    _phaseMarkers.clear();
    _outcomeText = '';
    _fixationOnset = null;
    _decisionOnset = null;
    _colorResponseOnset = null;
    _bettingOnset = null;
    _responseOnset = null;
    _outcomeOnset = null;
    _outcomeOffset = null;
    setState(() => _phase = _CgtPhase.fixation);
    ParadigmGameHelpers.stampOnset((t) {
      _fixationOnset = t;
      _markPhase('fixation_onset', t);
    });
    _timer?.cancel();
    _timer = Timer(Duration(milliseconds: widget.config.fixationDurationMs),
        _startDecision);
  }

  void _startDecision() {
    if (!_active || !mounted) return;
    setState(() => _phase = _CgtPhase.decision);
    ParadigmGameHelpers.stampOnset((t) {
      _decisionOnset = t;
      _markPhase('decision_display_onset', t, meta: {
        'redCount': _spec?.redCount,
        'blueCount': _spec?.blueCount,
        'assessmentBlockIndex': _spec?.assessmentBlockIndex,
        'betAscending': _spec?.betAscending,
      });
      _timer?.cancel();
      final limit = widget.config.decisionWindowMs;
      if (limit > 0) {
        _timer = Timer(Duration(milliseconds: limit), () {
          if (_phase == _CgtPhase.decision) _finalizeDecision(miss: true);
        });
      }
    });
  }

  void _markPhase(String phase, DateTime time, {Map<String, dynamic>? meta}) {
    _phaseMarkers.add(CgtPhaseMarker(
      phase: phase,
      onsetMs: _epoch(time),
      meta: meta,
    ));
  }

  void _pickColor(String color) {
    if (_phase != _CgtPhase.decision) return;
    _timer?.cancel();
    _chosenColor = color;
    _colorResponseOnset = DateTime.now();
    _pendingColorDecisionRt = _decisionOnset == null
        ? null
        : (_colorResponseOnset!.millisecondsSinceEpoch -
                _decisionOnset!.millisecondsSinceEpoch -
                _frameMs.round())
            .clamp(0, 999999);
    _markPhase('color_response_onset', _colorResponseOnset!, meta: {
      'chosenColor': color,
      'colorDecisionRtMs': _pendingColorDecisionRt,
    });
    setState(() => _phase = _CgtPhase.betting);
    ParadigmGameHelpers.stampOnset((t) {
      _bettingOnset = t;
      _markPhase('betting_onset', t, meta: {
        'order': _spec!.betAscending ? 'ascending' : 'descending',
      });
      _showBetOption(0);
    });
  }

  void _showBetOption(int index) {
    if (_phase != _CgtPhase.betting || _spec == null) return;
    final options = _spec!.betOptions;
    if (index >= options.length) {
      _pickBet(options.last, autoSelected: true);
      return;
    }
    _currentBetOptionIndex = index;
    setState(() {});
    _timer?.cancel();
    ParadigmGameHelpers.stampOnset((t) {
      if (_phase != _CgtPhase.betting || _currentBetOptionIndex != index) {
        return;
      }
      _markPhase('bet_option_onset', t, meta: {
        'betPercent': options[index],
        'optionIndex': index,
      });
      _timer = Timer(
        Duration(milliseconds: widget.config.betStepDurationMs),
        () => _showBetOption(index + 1),
      );
    });
  }

  void _pickBet(int betPercent, {bool autoSelected = false}) {
    if (_phase != _CgtPhase.betting || _spec == null) return;
    if (!autoSelected &&
        (_currentBetOptionIndex < 0 ||
            _spec!.betOptions[_currentBetOptionIndex] != betPercent)) {
      return;
    }
    _timer?.cancel();
    _responseOnset = DateTime.now();
    _chosenBetPercent = betPercent;
    _chosenBetOptionIndex = _spec!.betOptions.indexOf(betPercent);
    _autoSelectedBet = autoSelected;
    _pendingPointsBefore = _points;
    _chosenBet = ((_points * betPercent) / 100)
        .round()
        .clamp(1, _points.clamp(1, 1 << 30));
    _pendingBetDecisionRt = _bettingOnset == null
        ? null
        : (_responseOnset!.millisecondsSinceEpoch -
                _bettingOnset!.millisecondsSinceEpoch -
                _frameMs.round())
            .clamp(0, 999999);
    _markPhase('bet_response_onset', _responseOnset!, meta: {
      'betPercent': betPercent,
      'betAmount': _chosenBet,
      'optionIndex': _chosenBetOptionIndex,
      'autoSelected': autoSelected,
      'betDecisionRtMs': _pendingBetDecisionRt,
    });
    _finalizeDecision(miss: false);
  }

  void _finalizeDecision({required bool miss}) {
    if (_phase != _CgtPhase.decision && _phase != _CgtPhase.betting) return;
    _timer?.cancel();
    final spec = _spec!;
    bool? won;
    var delta = 0;
    _pendingPointsBefore = _points;
    if (!miss && _chosenColor != null && _chosenBet != null) {
      final didWin = _chosenColor == spec.winningColor;
      won = didWin;
      delta = didWin ? _chosenBet! : -_chosenBet!;
      _points += delta;
    }
    _pendingWon = won;
    _pendingMiss = miss;
    _outcomeText = miss
        ? '超时'
        : won == null
            ? ''
            : '${won ? "+" : ""}$delta 分 · 当前 $_points';
    setState(() => _phase = _CgtPhase.outcome);
    ParadigmGameHelpers.stampOnset((t) {
      _outcomeOnset = t;
      _markPhase('outcome_onset', t, meta: {
        'won': won,
        'delta': delta,
        'pointsAfter': _points,
      });
      _timer = Timer(
        Duration(milliseconds: widget.config.outcomeDisplayMs),
        _completeOutcome,
      );
    });
    final fb = spec.isPractice
        ? widget.config.practiceShowFeedback
        : widget.config.formalShowFeedback;
    if (fb && !miss && won != null) {
      ParadigmGameHelpers.showPracticeFeedback(
        won ? '赢 +$_chosenBet' : '输 -$_chosenBet',
        interStimulusGapMs: widget.config.outcomeDisplayMs,
      );
    }
  }

  void _completeOutcome() {
    if (!_active || !mounted || _spec == null) return;
    final completedSpec = _spec!;
    setState(() => _phase = _CgtPhase.iti);
    ParadigmGameHelpers.stampOnset((t) {
      _outcomeOffset = t;
      _markPhase('outcome_offset', t);
      _commitTrial(t);
      _idx++;
      if (!completedSpec.isPractice &&
          completedSpec.assessmentBlockIndex > 0 &&
          _points < 2) {
        final firstSkipped = _idx;
        while (_idx < _schedule.length) {
          final next = _schedule[_idx];
          if (next.isPractice ||
              next.blockIndex != completedSpec.blockIndex ||
              next.assessmentBlockIndex != completedSpec.assessmentBlockIndex) {
            break;
          }
          _idx++;
        }
        _assessmentBlockAborts.add({
          'blockIndex': completedSpec.blockIndex,
          'assessmentBlockIndex': completedSpec.assessmentBlockIndex,
          'pointsAtAbort': _points,
          'completedTrialIndex': _trials.length - 1,
          'skippedPlannedTrials': _idx - firstSkipped,
          'reason': 'points_below_2',
        });
      }
      _timer = Timer(
        Duration(milliseconds: widget.config.isiDurationMs),
        _nextTrial,
      );
    });
  }

  void _commitTrial(DateTime end) {
    final spec = _spec!;
    final majorityColor = spec.redCount == spec.blueCount
        ? null
        : (spec.redCount > spec.blueCount ? 'red' : 'blue');
    final choseMajority = majorityColor == null || _chosenColor == null
        ? null
        : _chosenColor == majorityColor;
    final chosenProbability = _chosenColor == null
        ? null
        : (_chosenColor == 'red' ? spec.redCount : spec.blueCount) /
            (spec.redCount + spec.blueCount);
    _trials.add(CgtTrialData(
      trialIndex: _trials.length,
      blockIndex: spec.blockIndex,
      assessmentBlockIndex: spec.assessmentBlockIndex,
      isPractice: spec.isPractice,
      redCount: spec.redCount,
      blueCount: spec.blueCount,
      tokenBoxIndex: spec.tokenBoxIndex,
      winningColor: spec.winningColor,
      betAmount: _chosenBet,
      betPercent: _chosenBetPercent,
      betOptionIndex: _chosenBetOptionIndex,
      betAscending: spec.betAscending,
      autoSelectedBet: _autoSelectedBet,
      availableBetPercents: List<int>.from(spec.betOptions),
      chosenColor: _chosenColor,
      won: _pendingWon,
      pointsBefore: _pendingPointsBefore,
      pointsAfter: _points,
      isMiss: _pendingMiss,
      fixationOnset: _fixationOnset == null ? null : _epoch(_fixationOnset),
      decisionOnset: _decisionOnset == null ? null : _epoch(_decisionOnset),
      colorResponseOnset: _colorResponseOnset?.millisecondsSinceEpoch,
      bettingOnset: _bettingOnset == null ? null : _epoch(_bettingOnset),
      responseOnset: _responseOnset?.millisecondsSinceEpoch,
      outcomeOnset: _outcomeOnset == null ? null : _epoch(_outcomeOnset),
      outcomeOffset: _outcomeOffset == null ? null : _epoch(_outcomeOffset),
      trialEnd: _epoch(end),
      rt: _pendingColorDecisionRt,
      colorDecisionRt: _pendingColorDecisionRt,
      betDecisionRt: _pendingBetDecisionRt,
      trialSeed: spec.trialSeed,
      majorityColor: majorityColor,
      choseMajority: choseMajority,
      chosenProbability: chosenProbability,
      phaseMarkers: List<CgtPhaseMarker>.from(_phaseMarkers),
    ));
    if (!spec.isPractice) _lastBlock = spec.blockIndex;
  }

  Future<void> _finish(String reason) async {
    if (!_active) return;
    _active = false;
    _timer?.cancel();
    if (_lastBlock > 0) {
      await ParadigmEegSessionTracker.instance
          .recordBlockEndAndWriteManifest(blockIndex: _lastBlock);
    } else if (_trials.any((t) => !t.isPractice)) {
      await ParadigmEegSessionTracker.instance
          .recordBlockEndAndWriteManifest(blockIndex: 1);
    }
    final recPath = GlobalStates.instance.currentRecord?.storagePath;
    await RecordManager.instance.safeStopRecord();
    EasyLoading.show(status: widget.isInComboMode ? '保存数据中...' : '报告生成中...');
    final assessmentBlockFinalPoints = <int, int>{};
    for (final trial
        in _trials.where((t) => !t.isPractice && t.assessmentBlockIndex > 0)) {
      assessmentBlockFinalPoints[trial.assessmentBlockIndex] =
          trial.pointsAfter;
    }
    _sessionMeta['assessmentBlockAborts'] =
        List<Map<String, dynamic>>.from(_assessmentBlockAborts);
    final report = CgtReportData(
      recordId: DateTime.now().millisecondsSinceEpoch.toString(),
      guineaPigId: GuineaPigCtl.instance.getCurrentGuineaPig().data?.id,
      sessionId: _sessionStart.millisecondsSinceEpoch.toString(),
      startTime: _sessionStart.millisecondsSinceEpoch,
      endTime: DateTime.now().millisecondsSinceEpoch,
      totalTrials: _trials.length,
      formalTrials: _trials.where((t) => !t.isPractice).length,
      sessionMeta: {..._sessionMeta, 'endReason': reason},
      trials: _trials,
      finalPoints: _points,
      assessmentBlockFinalPoints: assessmentBlockFinalPoints,
    );
    final pid = report.guineaPigId;
    final eegBlocks = ParadigmEegSessionTracker.instance.blocks
        .map((block) => Map<String, dynamic>.from(block))
        .toList();
    final eegMeta =
        ParadigmEegSessionTracker.instance.buildTrialsDataMetaExtension();
    String? localRecordId;
    if (pid != null && pid.isNotEmpty) {
      ParadigmEegSessionTracker.instance.setBehavioralRecordId(report.recordId);
      localRecordId = await _ctrl.saveToLocal(report);
      final name = GuineaPigCtl.instance.getCurrentGuineaPig().data?.name;
      if (recPath != null && name != null) {
        await ParadigmEegSessionTracker.instance
            .writeSessionManifestTo(recPath);
        await _ctrl.saveToRecordingFolder(report, recPath, name,
            eegSessionMeta: eegMeta);
      }
      await _ctrl.uploadToCloud(localRecordId, eegSessionMeta: eegMeta);
    }

    ParadigmDisplayEegResult? eegResult;
    String? eegProcessingError;
    if (!widget.isInComboMode) {
      try {
        final eegInput = await ParadigmEegCsvLoader.load(
          blocks: eegBlocks,
          trials: cgtTrialsToOnsets(report.trials),
          recordingPath: recPath,
          paradigmLabel: 'CGT',
        );
        eegResult = await ParadigmDisplayEegProcessor.processForReport(
          eegInput.eeg,
          eegInput.epochs,
          ParadigmDisplayEegProfile.cgt,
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
          'paradigmId': 'cgt',
          'sessionId': report.sessionId,
          'localRecordId': localRecordId,
          'eegBlockManifests': eegMeta['eegBlockManifests'],
          'name': 'CGT 剑桥博弈',
          'totalTrials': report.formalTrials,
          'finalPoints': report.finalPoints,
          'color': const Color(0xFF8E24AA),
          'metrics': {
            '最终得分': '${report.finalPoints}',
            '正式试次': '${report.formalTrials}',
          },
        };
        final cb = widget.onCompleted;
        Navigator.of(context).pop();
        cb!(data);
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => CgtCombinedReportView(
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

  Widget _box(String color, int count, Color bg) {
    final selected = _chosenColor == color;
    return Expanded(
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: _phase == _CgtPhase.decision ? () => _pickColor(color) : null,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border:
                  selected ? Border.all(color: Colors.black, width: 3) : null,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(color == 'red' ? '红盒' : '蓝盒',
                    style: const TextStyle(
                        fontSize: 22, fontWeight: FontWeight.bold)),
                Text('$count 枚',
                    style: const TextStyle(
                        fontSize: 32, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDecisionPanel(CgtTrialSpec spec) {
    final showHint = spec.isPractice;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 520),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              _box('red', spec.redCount, Colors.red.shade100),
              const SizedBox(width: 10),
              _box('blue', spec.blueCount, Colors.blue.shade100),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            _phase == _CgtPhase.decision
                ? (showHint ? '先选更可能藏有代币的颜色' : '选择红色或蓝色')
                : '等待目标下注比例亮起后点击',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            runSpacing: 10,
            children: spec.betOptions.asMap().entries.map((entry) {
              final optionIndex = entry.key;
              final b = entry.value;
              final active = _phase == _CgtPhase.betting &&
                  optionIndex == _currentBetOptionIndex;
              return SizedBox(
                width: 72,
                height: 52,
                child: ElevatedButton(
                  onPressed: active ? () => _pickBet(b) : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                        active ? AppStyle.primaryBlue : Colors.grey.shade400,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.zero,
                  ),
                  child: Text('$b%',
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold)),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final spec = _spec;
    return PopScope(
      canPop: false,
      child: Scaffold(
        appBar: AppBar(
          title: Text(spec == null
              ? 'CGT'
              : '${spec.isPractice ? "练习" : "Block ${spec.blockIndex}"} · ${_idx + 1}/${_schedule.length}'),
          leading: IconButton(
              icon: const Icon(Icons.close), onPressed: () => _finish('退出')),
        ),
        body: spec == null
            ? const Center(child: CircularProgressIndicator())
            : Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Column(
                  children: [
                    Text('当前 $_points 分',
                        style: const TextStyle(
                            fontSize: 20, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Expanded(
                      child: Center(
                        child: _phase == _CgtPhase.fixation
                            ? const Text('+',
                                style: TextStyle(fontSize: 56, height: 1))
                            : _phase == _CgtPhase.decision ||
                                    _phase == _CgtPhase.betting
                                ? _buildDecisionPanel(spec)
                                : _phase == _CgtPhase.outcome
                                    ? Text(_outcomeText,
                                        style: const TextStyle(
                                            fontSize: 24,
                                            fontWeight: FontWeight.bold))
                                    : const SizedBox.shrink(),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
