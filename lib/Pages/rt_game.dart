import 'dart:async';

import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../Colors/app_style.dart';
import '../Common/Utils/paradigm_eeg_session_tracker.dart';
import '../Common/Utils/paradigm_game_helpers.dart';
import '../Common/Utils/paradigm_tutorial_copy.dart';
import '../Common/Utils/paradigm_tutorial_start.dart';
import '../Common/Utils/record_manager.dart';
import '../Widget/paradigm_tutorial_page.dart';
import '../Common/Algorithms/paradigm_display_eeg.dart';
import '../Controller/rt_behavior_controller.dart';
import '../States/global_state.dart';
import 'rt_combined_rpt.dart';
import 'rt_task_config.dart';

export 'rt_task_config.dart'
    show RtTaskConfig, RtPresets, RtDifficultyScheduleMode;

class RtPage extends StatelessWidget {
  const RtPage({super.key});
  @override
  Widget build(BuildContext context) => const RtConfigView();
}

class RtConfigView extends StatefulWidget {
  const RtConfigView({super.key});
  @override
  State<RtConfigView> createState() => _RtConfigViewState();
}

class _RtConfigViewState extends State<RtConfigView> {
  static const _paramsKey = 'rt_params';
  final RtTaskConfig _config = RtTaskConfig();

  @override
  void initState() {
    super.initState();
    _loadParams();
  }

  Future<void> _loadParams() async {
    final m = await GlobalState.getInstance()
        .loadGameParams(_paramsKey, _config.toJson());
    if (!mounted) return;
    setState(() => _config.applyPreset(RtTaskConfig.fromJson(m)));
  }

  @override
  Widget build(BuildContext context) {
    final fromSetting = context.watch<GlobalState>().fromSetting;
    return Scaffold(
      appBar: AppBar(title: const Text('反应时间 RT')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: AppStyle.cardDecoration,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                      _config.presetLabel.isEmpty ? '自定义' : _config.presetLabel,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text(_config.scheduleSummary,
                      style: const TextStyle(color: AppStyle.textSub)),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: RtPresets.all()
                  .map((p) => FilterChip(
                        label: Text(p.presetLabel),
                        selected: _config.presetLabel == p.presetLabel,
                        onSelected: (_) =>
                            setState(() => _config.applyPreset(p)),
                      ))
                  .toList(),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  const SizedBox(width: 8, child: Text('试次数')),
                  Expanded(
                    child: Slider(
                      value: _config.singleTrialsPerBlock.toDouble(),
                      min: 10,
                      max: 80,
                      divisions: 14,
                      label: '${_config.singleTrialsPerBlock}',
                      onChanged: (v) => setState(() {
                        _config.singleTrialsPerBlock = v.round();
                        _config.presetLabel = '';
                      }),
                    ),
                  ),
                  Text('${_config.singleTrialsPerBlock}'),
                ],
              ),
            ),
            const SizedBox(height: 12),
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
                    context.push('/rt_tutorial_view', extra: _config);
                  }
                },
                child: Text(fromSetting ? '保存配置' : '下一步：说明'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class RtTutorialView extends StatelessWidget {
  final RtTaskConfig config;
  final bool isInComboMode;
  final void Function(Map<String, dynamic> data)? onCompleted;
  final String? teachingVideoAsset;
  final String? startButtonLabel;
  final bool previewOnly;
  const RtTutorialView({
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
      gamePage: RtGameEngine(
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
    final hasChoice = config.resolveDifficultyLevels().contains(2);
    final hasSimple = config.resolveDifficultyLevels().contains(1);
    return ParadigmTutorialPage(
      automaticallyImplyLeading: !isInComboMode,
      startButtonLabel: startButtonLabel ??
          (teachingVideoAsset == null ? '进入范式练习和范式' : '进入教学视频'),
      title: '反应时间',
      subtitle: '含简单反应 (SRT) 与选择反应 (CRT) 两种任务，可能同一会话交替出现。',
      steps: [
        '先看「+」，保持安静等待。',
        '等待时间长短不固定，大约 ${ParadigmTutorialCopy.durationRangeMs(config.foreperiodMinMs, config.foreperiodMaxMs)}。',
        if (hasSimple) '简单反应 SRT：按住屏幕下方「起始键」，中央黄色圆圈内出现十字图案后，尽快松开起始键并触摸该黄圈。',
        if (hasChoice) '选择反应 CRT：横排五个黄色圆圈，图案随机出现在其中一个，尽快触摸有图案的那个圆圈。',
        '图案出现前松手或点错位置算抢跑/错误。',
        ParadigmTutorialCopy.practiceThenFormal(
          enablePractice: config.enablePractice,
          practiceCount: config.practiceTrials,
          formalCount: config.formalTrialCount,
        ),
      ],
      tip: 'SRT 须先按住起始键；CRT 只点出现图案的那个圆。',
      onStart: _start,
    );
  }
}

enum _RtPhase { fixation, waiting, stimulus, iti }

class RtGameEngine extends StatefulWidget {
  final RtTaskConfig config;
  final bool isInComboMode;
  final void Function(Map<String, dynamic> data)? onCompleted;
  const RtGameEngine({
    super.key,
    required this.config,
    this.isInComboMode = false,
    this.onCompleted,
  });
  @override
  State<RtGameEngine> createState() => _RtGameEngineState();
}

class _RtGameEngineState extends State<RtGameEngine> {
  late final List<RtTrialSpec> _schedule;
  int _idx = 0;
  bool _active = true;
  _RtPhase _phase = _RtPhase.fixation;
  RtTrialSpec? _spec;
  Timer? _timer;
  double _frameMs = 16.67;
  DateTime? _fixationOnset, _stimulusOnset, _responseOnset;
  bool _holdingHome = false;
  bool _homeReleasedAfterStimulus = false;
  bool _waitingTimerStarted = false;
  int _lastBlock = 0;
  final _trials = <RtTrialData>[];
  final _ctrl = RtBehaviorController();
  late final DateTime _sessionStart;
  late final Map<String, dynamic> _sessionMeta;

  @override
  void initState() {
    super.initState();
    _sessionStart = DateTime.now();
    _frameMs = ParadigmGameHelpers.detectFrameCompensationMs();
    _schedule = widget.config.buildFullSchedule();
    ParadigmEegSessionTracker.instance.startSession(
      paradigmName: 'RT',
      sessionId: _sessionStart.millisecondsSinceEpoch.toString(),
      totalBlocks: widget.config.totalBlocks,
      guineaPigId: GuineaPigCtl.instance.getCurrentGuineaPig().data?.id,
    );
    _sessionMeta = {
      'paradigmName': 'RT',
      'presetLabel': widget.config.presetLabel,
      'scheduleSummary': widget.config.scheduleSummary,
      'formalTrialCount': widget.config.formalTrialCount,
      'foreperiodMinMs': widget.config.foreperiodMinMs,
      'foreperiodMaxMs': widget.config.foreperiodMaxMs,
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
    _fixationOnset = _stimulusOnset = _responseOnset = null;
    _holdingHome = false;
    _homeReleasedAfterStimulus = false;
    _waitingTimerStarted = false;
    setState(() => _phase = _RtPhase.fixation);
    ParadigmGameHelpers.stampOnset((t) => _fixationOnset = t);
    _timer?.cancel();
    _timer = Timer(Duration(milliseconds: widget.config.fixationDurationMs),
        _startWaiting);
  }

  void _startWaiting() {
    if (!_active || !mounted) return;
    setState(() => _phase = _RtPhase.waiting);
    _timer?.cancel();
    final spec = _spec!;
    if (spec.isChoice) {
      _timer = Timer(Duration(milliseconds: spec.foreperiodMs), _showStimulus);
    }
  }

  void _onHomeDown() {
    if (_phase != _RtPhase.waiting || _spec == null || _spec!.isChoice) return;
    setState(() => _holdingHome = true);
    if (!_waitingTimerStarted) {
      _waitingTimerStarted = true;
      _timer?.cancel();
      _timer =
          Timer(Duration(milliseconds: _spec!.foreperiodMs), _showStimulus);
    }
  }

  void _onHomeUp() {
    if (_spec == null || _spec!.isChoice) return;
    if (_phase == _RtPhase.waiting && _holdingHome) {
      _holdingHome = false;
      _timer?.cancel();
      _waitingTimerStarted = false;
      _finalize(miss: true, premature: true);
      return;
    }
    if (_phase == _RtPhase.stimulus) {
      setState(() {
        _holdingHome = false;
        _homeReleasedAfterStimulus = true;
      });
    }
  }

  void _showStimulus() {
    if (!_active || !mounted) return;
    setState(() => _phase = _RtPhase.stimulus);
    ParadigmGameHelpers.stampOnset((t) => _stimulusOnset = t);
    _timer?.cancel();
    _timer = Timer(Duration(milliseconds: widget.config.responseWindowMs), () {
      _finalize(miss: true, premature: false);
    });
  }

  void _onSrtTargetTap() {
    if (!_active || _spec == null || _spec!.isChoice) return;
    if (_phase == _RtPhase.waiting) {
      _finalize(miss: true, premature: true);
      return;
    }
    if (_phase != _RtPhase.stimulus) return;
    if (!_homeReleasedAfterStimulus) {
      _finalize(miss: true, premature: false);
      return;
    }
    _responseOnset = DateTime.now();
    _timer?.cancel();
    _finalize(miss: false, premature: false, responseSlot: 0);
  }

  void _onCrtTargetTap(int slot) {
    if (!_active || _spec == null || !_spec!.isChoice) return;
    if (_phase == _RtPhase.waiting) {
      _finalize(miss: true, premature: true, responseSlot: slot);
      return;
    }
    if (_phase != _RtPhase.stimulus) return;
    _responseOnset = DateTime.now();
    _timer?.cancel();
    _finalize(miss: false, premature: false, responseSlot: slot);
  }

  void _finalize(
      {required bool miss, required bool premature, int? responseSlot}) {
    final spec = _spec!;
    var correctMiss = miss;
    if (!miss && !premature && spec.isChoice) {
      correctMiss = responseSlot != spec.stimulusSlot;
    }
    int? rt;
    if (!miss &&
        !premature &&
        _stimulusOnset != null &&
        _responseOnset != null) {
      rt = (_responseOnset!.millisecondsSinceEpoch -
              _stimulusOnset!.millisecondsSinceEpoch -
              _frameMs.round())
          .clamp(0, 999999);
    }
    final end = DateTime.now();
    _trials.add(RtTrialData(
      trialIndex: _trials.length,
      blockIndex: spec.blockIndex,
      isPractice: spec.isPractice,
      foreperiodMs: spec.foreperiodMs,
      fixationOnset: _epoch(_fixationOnset),
      stimulusOnset: _stimulusOnset != null ? _epoch(_stimulusOnset) : null,
      responseOnset: _responseOnset?.millisecondsSinceEpoch,
      trialEnd: _epoch(end),
      rt: rt,
      isMiss: correctMiss,
      isPremature: premature,
      difficultyLevel: spec.difficultyLevel,
      stimulusSlot: spec.stimulusSlot,
      responseSlot: responseSlot,
      trialSeed: spec.trialSeed,
    ));
    if (!spec.isPractice) _lastBlock = spec.blockIndex;
    final fb = spec.isPractice
        ? widget.config.practiceShowFeedback
        : widget.config.formalShowFeedback;
    if (fb && !miss && rt != null) EasyLoading.showToast('${rt}ms');
    _idx++;
    setState(() => _phase = _RtPhase.iti);
    _timer?.cancel();
    _timer =
        Timer(Duration(milliseconds: widget.config.isiDurationMs), _nextTrial);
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
    final report = RtReportData(
      recordId: DateTime.now().millisecondsSinceEpoch.toString(),
      guineaPigId: GuineaPigCtl.instance.getCurrentGuineaPig().data?.id,
      sessionId: _sessionStart.millisecondsSinceEpoch.toString(),
      startTime: _sessionStart.millisecondsSinceEpoch,
      endTime: DateTime.now().millisecondsSinceEpoch,
      totalTrials: _trials.length,
      formalTrials: _trials.where((t) => !t.isPractice).length,
      sessionMeta: _sessionMeta,
      trials: _trials,
      rtMeanMs: RtBehaviorController.computeRtMean(_trials),
    );
    final eegBlocks = ParadigmEegSessionTracker.instance.blocks
        .map((block) => Map<String, dynamic>.from(block))
        .toList();
    final pid = report.guineaPigId;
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

    if (widget.isInComboMode && widget.onCompleted != null) {
      ParadigmEegSessionTracker.instance.clear();
      if (!mounted) return;
      final cb = widget.onCompleted!;
      Navigator.of(context).pop();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        cb({
          'paradigmId': 'rt',
          'name': 'RT 反应时间',
          'recordId': report.recordId,
          'localRecordId': localRecordId,
          'sessionId': report.sessionId,
          'formalTrials': report.formalTrials,
          'rtMeanMs': report.rtMeanMs,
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
        trials: rtTrialsToOnsets(report.trials),
        recordingPath: recPath,
        paradigmLabel: 'RT',
      );
      eegResult = await ParadigmDisplayEegProcessor.processForReport(
        eegInput.eeg,
        eegInput.epochs,
        ParadigmDisplayEegProfile.rt,
      );
    } catch (error) {
      eegProcessingError = error.toString();
    }

    ParadigmEegSessionTracker.instance.clear();
    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => RtCombinedReportView(
            report: report,
            eegResult: eegResult,
            eegProcessingError: eegProcessingError,
            endReason: reason,
          ),
        ),
      );
    }
  }

  static const _yellow = Color(0xFFFFEB3B);

  Widget _stimulusMark() =>
      const Icon(Icons.add, color: Colors.black87, size: 40);

  Widget _yellowCircle({required bool showStimulus, double size = 88}) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: _yellow,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.amber.shade800, width: 2),
      ),
      alignment: Alignment.center,
      child: showStimulus ? _stimulusMark() : null,
    );
  }

  Widget _homeButton() {
    final active = _holdingHome;
    return Listener(
      onPointerDown: (_) => _onHomeDown(),
      onPointerUp: (_) => _onHomeUp(),
      onPointerCancel: (_) => _onHomeUp(),
      child: Container(
        width: double.infinity,
        height: 72,
        margin: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        decoration: BoxDecoration(
          color: active ? Colors.orange.shade700 : Colors.grey.shade800,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: active ? Colors.orange : Colors.white24, width: 2),
        ),
        alignment: Alignment.center,
        child: Text(
          active ? '按住中…' : '按住起始键',
          style: const TextStyle(
              color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  Widget _buildSrtBody() {
    final showStim = _phase == _RtPhase.stimulus;
    final showFix = _phase == _RtPhase.fixation;
    return Column(
      children: [
        Expanded(
          child: Center(
            child: showFix
                ? const Text('+',
                    style: TextStyle(color: Colors.white54, fontSize: 56))
                : GestureDetector(
                    onTap: _onSrtTargetTap,
                    behavior: HitTestBehavior.opaque,
                    child: _yellowCircle(
                      showStimulus: showStim,
                      size: widget.config.targetDiameterDp.clamp(72, 120),
                    ),
                  ),
          ),
        ),
        SizedBox(
          height: 88,
          child: (_phase == _RtPhase.waiting || _phase == _RtPhase.stimulus)
              ? _homeButton()
              : null,
        ),
        SizedBox(
          height: 30,
          child: _phase == _RtPhase.waiting
              ? const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: Text('请按住起始键等待图案',
                      style: TextStyle(color: Colors.white54, fontSize: 14)),
                )
              : null,
        ),
      ],
    );
  }

  Widget _buildCrtBody() {
    final showStim = _phase == _RtPhase.stimulus;
    final activeSlot = _spec?.stimulusSlot ?? 0;
    if (_phase == _RtPhase.fixation) {
      return const Center(
          child:
              Text('+', style: TextStyle(color: Colors.white54, fontSize: 56)));
    }
    if (_phase == _RtPhase.iti) {
      return const SizedBox.shrink();
    }
    return Center(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(5, (i) {
          final lit = showStim && i == activeSlot;
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: GestureDetector(
              onTap: () => _onCrtTargetTap(i),
              child: _yellowCircle(showStimulus: lit, size: 64),
            ),
          );
        }),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final spec = _spec;
    final isCrt = spec?.isChoice ?? false;
    final modeLabel = spec == null
        ? ''
        : (spec.isPractice ? '练习' : (isCrt ? '选择 CRT' : '简单 SRT'));
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: Colors.black87,
        appBar: AppBar(
          title: Text(
              'RT · ${_trials.length}/${_schedule.length}${modeLabel.isEmpty ? "" : " · $modeLabel"}'),
          leading: IconButton(
              icon: const Icon(Icons.close), onPressed: () => _finish('退出')),
        ),
        body: spec == null
            ? const SizedBox.shrink()
            : (isCrt ? _buildCrtBody() : _buildSrtBody()),
      ),
    );
  }
}
