import 'dart:async';

import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../Colors/app_style.dart';
import '../Common/Utils/paradigm_eeg_session_tracker.dart';
import '../Common/Utils/paradigm_tutorial_copy.dart';
import '../Common/Utils/paradigm_tutorial_start.dart';
import '../Common/Utils/record_manager.dart';
import '../Widget/paradigm_stimulus_stage.dart';
import '../Widget/paradigm_participant_report.dart';
import '../Common/Utils/paradigm_report_builders.dart';
import '../Widget/paradigm_tutorial_page.dart';
import '../Common/Algorithms/paradigm_display_eeg.dart';
import '../Controller/dotprobe_behavior_controller.dart';
import '../States/global_state.dart';
import 'dotprobe_combined_rpt.dart';
import 'dotprobe_task_config.dart';

export 'dotprobe_task_config.dart';

enum _DotProbePhase { fixation, stimulus, probe, iti, blockRest }

class DotProbePage extends StatelessWidget {
  const DotProbePage({super.key});

  @override
  Widget build(BuildContext context) => const DotProbeConfigView();
}

class DotProbeConfigView extends StatefulWidget {
  const DotProbeConfigView({super.key});

  @override
  State<DotProbeConfigView> createState() => _DotProbeConfigViewState();
}

class _DotProbeConfigViewState extends State<DotProbeConfigView> {
  static const _paramsKey = 'dotprobe_params';
  final DotProbeTaskConfig _config = DotProbeTaskConfig();

  @override
  void initState() {
    super.initState();
    _loadParams();
  }

  Future<void> _loadParams() async {
    final m = await GlobalState.getInstance()
        .loadGameParams(_paramsKey, _config.toJson());
    if (!mounted) return;
    setState(() => _config.applyPreset(DotProbeTaskConfig.fromJson(m)));
  }

  @override
  Widget build(BuildContext context) {
    final fromSetting = context.watch<GlobalState>().fromSetting;
    return Scaffold(
      appBar: AppBar(title: const Text('Dot-Probe 注意偏向')),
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
                      _config.presetLabel.isEmpty
                          ? '自定义配置'
                          : '预设：${_config.presetLabel}',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 15)),
                  const SizedBox(height: 8),
                  Text(_config.scheduleSummary,
                      style: const TextStyle(
                          color: AppStyle.textSub, height: 1.4)),
                  Text(
                      '≈ ${_config.estimatedDurationMinutes().toStringAsFixed(1)} 分钟',
                      style: const TextStyle(color: AppStyle.textSub)),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Text('推荐预设', style: TextStyle(fontWeight: FontWeight.bold)),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: DotProbePresets.all()
                  .map((p) => FilterChip(
                        label: Text(p.presetLabel),
                        selected: _config.presetLabel == p.presetLabel,
                        onSelected: (_) =>
                            setState(() => _config.applyPreset(p)),
                      ))
                  .toList(),
            ),
            ExpansionTile(
              title: const Text('Block 与刺激时长',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              initiallyExpanded: true,
              children: [
                _intSlider('正式 Block 数', _config.totalBlocks, 1, 4, (v) {
                  setState(() {
                    _config.totalBlocks = v;
                    _config.presetLabel = '';
                  });
                }),
                _intSlider(
                    '每 Block 试次数', _config.singleTrialCountPerBlock, 20, 120,
                    (v) {
                  setState(() {
                    _config.singleTrialCountPerBlock = v;
                    _config.presetLabel = '';
                  });
                }),
                _intSlider('刺激呈现 (ms)', _config.singleStimDurationMs, 200, 1000,
                    (v) {
                  setState(() {
                    _config.singleStimDurationMs = (v ~/ 50) * 50;
                    _config.presetLabel = '';
                  });
                }),
                _intSlider('反应窗 (ms)', _config.responseWindowMs, 800, 2500,
                    (v) {
                  setState(() {
                    _config.responseWindowMs = (v ~/ 100) * 100;
                    _config.presetLabel = '';
                  });
                }),
              ],
            ),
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
                    context.push('/dotprobe_tutorial_view', extra: _config);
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
          ],
        ),
      ),
    );
  }

  Widget _intSlider(
      String label, int value, int min, int max, ValueChanged<int> onChanged) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$label：$value',
              style:
                  const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
          Slider(
            value: value.clamp(min, max).toDouble(),
            min: min.toDouble(),
            max: max.toDouble(),
            divisions: (max - min).clamp(1, 100),
            onChanged: (v) => onChanged(v.round()),
          ),
        ],
      ),
    );
  }
}

class DotProbeTutorialView extends StatelessWidget {
  final DotProbeTaskConfig config;
  final bool isInComboMode;
  final void Function(Map<String, dynamic> data)? onCompleted;
  final String? teachingVideoAsset;
  final String? startButtonLabel;
  final bool previewOnly;

  const DotProbeTutorialView({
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
      gamePage: DotProbeGameEngine(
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
      title: '点探测',
      subtitle: '先看到左右两个词，词消失后出现一个小圆点，请尽快点圆点所在的一侧。',
      steps: [
        '先看中间的「+」。',
        '左右会同时出现两个词（其中一个可能与情绪相关，另一个是普通词），约 ${ParadigmTutorialCopy.durationMs(config.singleStimDurationMs)}。',
        '词消失后，左侧或右侧会出现一个小圆点。',
        '圆点在左边 → 点屏幕左侧；圆点在右边 → 点屏幕右侧。',
        '只关心圆点位置，不用管刚才的词是什么意思。',
        ParadigmTutorialCopy.respondWithin(config.responseWindowMs),
        ParadigmTutorialCopy.practiceThenFormal(
          enablePractice: config.enablePractice,
          practiceCount: config.practiceTrials,
          formalCount: config.formalTrialCount,
        ),
      ],
      tip: '圆点一出现就点，不要等第二次确认。',
      onStart: _start,
    );
  }
}

class DotProbeGameEngine extends StatefulWidget {
  final DotProbeTaskConfig config;
  final bool isInComboMode;
  final void Function(Map<String, dynamic> data)? onCompleted;
  const DotProbeGameEngine({
    super.key,
    required this.config,
    this.isInComboMode = false,
    this.onCompleted,
  });

  @override
  State<DotProbeGameEngine> createState() => _DotProbeGameEngineState();
}

class _DotProbeGameEngineState extends State<DotProbeGameEngine> {
  late final List<DotProbeTrialSpec> _schedule;
  int _scheduleIndex = 0;
  bool _isRunning = true;
  _DotProbePhase _phase = _DotProbePhase.fixation;
  DotProbeTrialSpec? _currentSpec;

  DateTime? _sessionStart;
  DateTime? _fixationOnset;
  DateTime? _stimulusOnset;
  DateTime? _stimulusOffset;
  DateTime? _probeOnset;
  DateTime? _probeOffset;
  DateTime? _responseOnset;
  Timer? _phaseTimer;
  int _lastRecordedFormalBlock = 0;

  final List<DotProbeTrialData> _completed = [];
  final DotProbeBehaviorController _controller = DotProbeBehaviorController();
  Map<String, dynamic> _sessionMeta = {};

  @override
  void initState() {
    super.initState();
    _sessionStart = DateTime.now();
    _schedule = widget.config.buildFullSchedule();
    final guineaPigId = GuineaPigCtl.instance.getCurrentGuineaPig().data?.id;
    ParadigmEegSessionTracker.instance.startSession(
      paradigmName: 'DOTPROBE',
      sessionId: _sessionStart!.millisecondsSinceEpoch.toString(),
      totalBlocks: widget.config.totalBlocks,
      guineaPigId: guineaPigId,
    );
    _sessionMeta = {
      'paradigmName': 'DOTPROBE',
      'schemaVersion': 2,
      'presetLabel': widget.config.presetLabel,
      'scheduleSummary': widget.config.scheduleSummary,
      'formalTrialCount': widget.config.formalTrialCount,
      'responseWindowMs': widget.config.responseWindowMs,
      'stimulusSetId': widget.config.stimulusSetId,
      'useBreastCancerStimulusSet': widget.config.useBreastCancerStimulusSet,
    };
    WidgetsBinding.instance.addPostFrameCallback((_) => _beginTrial());
  }

  @override
  void dispose() {
    _isRunning = false;
    _phaseTimer?.cancel();
    super.dispose();
  }

  String _sideLabel(DotProbeSide s) =>
      s == DotProbeSide.left ? 'left' : 'right';

  Future<void> _beginTrial() async {
    if (!_isRunning || !mounted) return;
    if (_scheduleIndex >= _schedule.length) {
      await _finishGame('完成所有试次');
      return;
    }
    final spec = _schedule[_scheduleIndex];
    if (_scheduleIndex > 0) {
      final prev = _schedule[_scheduleIndex - 1];
      if (!prev.isPractice &&
          !spec.isPractice &&
          spec.blockIndex > prev.blockIndex) {
        await _onFormalBlockBoundary(prev.blockIndex);
      }
    }
    _currentSpec = spec;
    _fixationOnset = _stimulusOnset =
        _stimulusOffset = _probeOnset = _probeOffset = _responseOnset = null;
    _enterFixation();
  }

  void _enterFixation() {
    _phaseTimer?.cancel();
    setState(() => _phase = _DotProbePhase.fixation);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _fixationOnset = DateTime.now();
    });
    _phaseTimer = Timer(
        Duration(milliseconds: widget.config.fixationDurationMs),
        _enterStimulus);
  }

  void _enterStimulus() {
    _phaseTimer?.cancel();
    setState(() => _phase = _DotProbePhase.stimulus);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _stimulusOnset = DateTime.now();
    });
    final spec = _currentSpec!;
    _phaseTimer =
        Timer(Duration(milliseconds: spec.stimDurationMs), _enterProbe);
  }

  void _enterProbe() {
    _stimulusOffset = DateTime.now();
    setState(() => _phase = _DotProbePhase.probe);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _probeOnset = DateTime.now();
    });
    final spec = _currentSpec!;
    _phaseTimer = Timer(Duration(milliseconds: spec.responseWindowMs), () {
      _finalizeTrial(responseSide: null, fromTimeout: true);
    });
  }

  void _onResponse(DotProbeSide side) {
    if (_phase != _DotProbePhase.probe) return;
    _responseOnset = DateTime.now();
    _phaseTimer?.cancel();
    _finalizeTrial(responseSide: side, fromTimeout: false);
  }

  void _finalizeTrial(
      {required DotProbeSide? responseSide, required bool fromTimeout}) {
    final spec = _currentSpec!;
    final isMiss = fromTimeout || responseSide == null;
    final isCorrect =
        !isMiss && _sideLabel(responseSide) == _sideLabel(spec.probeSide);
    int? rt;
    if (!isMiss && _probeOnset != null && _responseOnset != null) {
      rt = _responseOnset!.millisecondsSinceEpoch -
          _probeOnset!.millisecondsSinceEpoch;
    }
    _probeOffset = DateTime.now();
    _completed.add(DotProbeTrialData(
      trialIndex: _completed.length,
      blockIndex: spec.blockIndex,
      isPractice: spec.isPractice,
      stimDurationMs: spec.stimDurationMs,
      condition: spec.condition,
      emotionalWord: spec.emotionalWord,
      neutralWord: spec.neutralWord,
      emotionalSide: _sideLabel(spec.emotionalSide),
      probeSide: _sideLabel(spec.probeSide),
      responseSide: responseSide != null ? _sideLabel(responseSide) : null,
      isCorrect: isCorrect,
      isMiss: isMiss,
      fixationOnset: _fixationOnset?.millisecondsSinceEpoch,
      stimulusOnset: _stimulusOnset?.millisecondsSinceEpoch,
      stimulusOffset: _stimulusOffset?.millisecondsSinceEpoch,
      probeOnset: _probeOnset?.millisecondsSinceEpoch,
      probeOffset: _probeOffset?.millisecondsSinceEpoch,
      responseOnset: _responseOnset?.millisecondsSinceEpoch,
      trialEnd: DateTime.now().millisecondsSinceEpoch,
      rt: rt,
      trialSeed: spec.trialSeed,
      pairId: spec.pairId,
      pairType: spec.pairType,
      stimulusSetId: spec.stimulusSetId,
    ));
    final showFb = spec.isPractice
        ? widget.config.practiceShowFeedback
        : widget.config.formalShowFeedback;
    if (showFb)
      EasyLoading.showToast(isMiss ? '超时' : (isCorrect ? '正确' : '错误'));
    if (!spec.isPractice && spec.blockIndex > _lastRecordedFormalBlock) {
      _lastRecordedFormalBlock = spec.blockIndex;
    }
    _scheduleIndex++;
    _enterIti();
  }

  void _enterIti() {
    setState(() => _phase = _DotProbePhase.iti);
    _phaseTimer =
        Timer(Duration(milliseconds: widget.config.isiDurationMs), () {
      if (_isRunning) _beginTrial();
    });
  }

  Future<void> _onFormalBlockBoundary(int completedBlockIndex) async {
    if (!mounted) return;
    setState(() => _phase = _DotProbePhase.blockRest);
    await ParadigmEegSessionTracker.instance
        .recordBlockEndAndWriteManifest(blockIndex: completedBlockIndex);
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
              onPressed: () => Navigator.pop(ctx), child: const Text('继续'))
        ],
      ),
    );
    if (!mounted || !_isRunning) return;
    await RecordManager.instance.safeStartRecord();
  }

  Future<void> _finishGame(String reason) async {
    if (!_isRunning) return;
    _isRunning = false;
    _phaseTimer?.cancel();
    if (_lastRecordedFormalBlock > 0) {
      await ParadigmEegSessionTracker.instance
          .recordBlockEndAndWriteManifest(blockIndex: _lastRecordedFormalBlock);
    }
    final recordingPath = GlobalStates.instance.currentRecord?.storagePath;
    await RecordManager.instance.safeStopRecord();
    await Future.delayed(const Duration(milliseconds: 300));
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
            report, recordingPath, patientName,
            eegSessionMeta: eegMeta);
      }
      await _controller.uploadToCloud(localRecordId, eegSessionMeta: eegMeta);
    }

    if (widget.isInComboMode && widget.onCompleted != null) {
      ParadigmEegSessionTracker.instance.clear();
      if (!mounted) return;
      final cb = widget.onCompleted!;
      Navigator.of(context).pop();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        cb({
          'paradigmId': 'dot_probe',
          'name': '点探测 Dot-Probe',
          'recordId': report.recordId,
          'localRecordId': localRecordId,
          'sessionId': report.sessionId,
          'formalTrials': report.formalTrials,
          'stimulusSetId': widget.config.stimulusSetId,
          'attentionBiasByPairType': report.attentionBiasByPairType,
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
        trials: dotProbeTrialsToOnsets(report.trials),
        recordingPath: recordingPath,
        paradigmLabel: 'DotProbe',
      );
      eegResult = await ParadigmDisplayEegProcessor.processForReport(
        eegInput.eeg,
        eegInput.epochs,
        ParadigmDisplayEegProfile.dotprobe,
      );
    } catch (error) {
      eegProcessingError = error.toString();
    }

    ParadigmEegSessionTracker.instance.clear();
    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => DotProbeCombinedReportView(
            report: report,
            eegResult: eegResult,
            eegProcessingError: eegProcessingError,
            endReason: reason,
          ),
        ),
      );
    }
  }

  DotProbeReportData _buildReport() {
    final startMs = _sessionStart!.millisecondsSinceEpoch;
    final trials = List<DotProbeTrialData>.from(_completed);
    return DotProbeReportData(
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
          DotProbeBehaviorController.computeSummaryByCondition(trials),
      attentionBiasRtMs:
          DotProbeBehaviorController.computeAttentionBiasRt(trials),
      attentionBiasByPairType:
          DotProbeBehaviorController.computeAttentionBiasByPairType(trials),
    );
  }

  Widget _buildStimulusLayer(DotProbeTrialSpec? spec) {
    return RawKeyboardListener(
      focusNode: FocusNode()..requestFocus(),
      autofocus: true,
      onKey: (e) {
        if (e is! RawKeyDownEvent || _phase != _DotProbePhase.probe) return;
        if (e.logicalKey == LogicalKeyboardKey.arrowLeft)
          _onResponse(DotProbeSide.left);
        if (e.logicalKey == LogicalKeyboardKey.arrowRight)
          _onResponse(DotProbeSide.right);
      },
      child: ParadigmCenteredStimulusStage(
        stimulus: _phase == _DotProbePhase.fixation ||
                _phase == _DotProbePhase.iti
            ? const Text('+',
                style:
                    TextStyle(fontSize: 56, color: Colors.black54, height: 1))
            : _phase == _DotProbePhase.stimulus && spec != null
                ? Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 180,
                        child: Text(
                          spec.emotionalSide == DotProbeSide.left
                              ? spec.emotionalWord
                              : spec.neutralWord,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontSize: 38,
                              fontWeight: FontWeight.bold,
                              height: 1.2),
                        ),
                      ),
                      const SizedBox(width: 72),
                      SizedBox(
                        width: 180,
                        child: Text(
                          spec.emotionalSide == DotProbeSide.right
                              ? spec.emotionalWord
                              : spec.neutralWord,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontSize: 38,
                              fontWeight: FontWeight.bold,
                              height: 1.2),
                        ),
                      ),
                    ],
                  )
                : _phase == _DotProbePhase.probe && spec != null
                    ? Align(
                        alignment: spec.probeSide == DotProbeSide.left
                            ? Alignment.centerLeft
                            : Alignment.centerRight,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 64),
                          child: Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              color: Colors.black
                                  .withOpacity(widget.config.probeOpacity),
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                      )
                    : const SizedBox.shrink(),
        bottomChrome: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
          child: SizedBox(
            height: 40,
            child: Center(
              child: _phase == _DotProbePhase.probe &&
                      (spec?.isPractice ?? false)
                  ? Text(
                      '点圆点所在一侧（点屏幕左半/右半）',
                      style:
                          TextStyle(fontSize: 15, color: Colors.grey.shade700),
                    )
                  : const SizedBox.shrink(),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final spec = _currentSpec;
    if (_phase == _DotProbePhase.blockRest) {
      return const Scaffold(body: Center(child: Text('Block 休息…')));
    }
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          title: Text(spec == null
              ? 'Dot-Probe'
              : spec.isPractice
                  ? '练习 ${_completed.length}/${_schedule.length}'
                  : 'Block ${spec.blockIndex} · ${_completed.length}/${_schedule.length}'),
          leading: IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => _finishGame('用户退出'),
          ),
        ),
        body: _phase == _DotProbePhase.probe
            ? ParadigmHalfScreenTapZones(
                onLeft: () => _onResponse(DotProbeSide.left),
                onRight: () => _onResponse(DotProbeSide.right),
                child: _buildStimulusLayer(spec),
              )
            : _buildStimulusLayer(spec),
      ),
    );
  }
}

class DotProbeReportView extends StatelessWidget {
  final DotProbeReportData report;
  final String endReason;
  const DotProbeReportView(
      {super.key, required this.report, required this.endReason});

  @override
  Widget build(BuildContext context) {
    final bias = report.attentionBiasRtMs;
    return ParadigmParticipantReportPage(
      taskTitle: '点探测 Dot-Probe',
      domainLine: '用于评估情绪注意偏向，是焦虑与威胁加工研究的常用范式',
      endReason: endReason,
      accentStart: const Color(0xFFDB2777),
      accentEnd: const Color(0xFF9D174D),
      heroLabel: bias != null ? '注意偏向指数（RT）' : null,
      heroValue: bias != null ? '${bias.toStringAsFixed(0)} ms' : null,
      heroHint: bias != null ? '威胁 vs 中性刺激侧探测反应时差' : null,
      summaryMetrics: [
        ParadigmReportMetric(
          label: '完成试次',
          value: '${report.totalTrials}',
          hint: '正式 ${report.formalTrials}',
          icon: Icons.center_focus_strong_outlined,
        ),
      ],
      sections: [
        buildConditionSummarySection(
          title: '探测位置与条件',
          rows: report.summaryByCondition.map((s) => (
                condition: s.condition,
                trialCount: s.trialCount,
                accuracyMean: s.accuracyMean,
                rtMean: s.rtMean,
              )),
        ),
      ],
      insightLines: const [
        '快速定位探测点反映注意分配模式，是情绪注意研究的关键行为指标。',
        '您的数据将用于理解威胁相关信息如何影响注意资源。',
      ],
      onDone: () => Navigator.pop(context),
    );
  }
}
