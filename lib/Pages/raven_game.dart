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
import '../Widget/paradigm_config_widgets.dart';
import '../Widget/paradigm_tutorial_page.dart';
import '../Controller/raven_behavior_controller.dart';
import '../States/global_state.dart';
import 'package:cognitive_psychological_assessment_system/Pages/raven_combined_rpt.dart';
import 'raven_task_config.dart';

export 'raven_task_config.dart'
    show RavenTaskConfig, RavenPresets, RavenItemSpecFixed, RavenPanelSpec;

class RavenPage extends StatelessWidget {
  const RavenPage({super.key});
  @override
  Widget build(BuildContext context) => const RavenConfigView();
}

class RavenConfigView extends StatefulWidget {
  const RavenConfigView({super.key});
  @override
  State<RavenConfigView> createState() => _RavenConfigViewState();
}

class _RavenConfigViewState extends State<RavenConfigView> {
  static const _paramsKey = 'raven_params';
  final RavenTaskConfig _config = RavenTaskConfig();

  @override
  void initState() {
    super.initState();
    _loadParams();
  }

  Future<void> _loadParams() async {
    final m = await GlobalState.getInstance()
        .loadGameParams(_paramsKey, _config.toJson());
    if (!mounted) return;
    setState(() => _config.applyPreset(RavenTaskConfig.fromJson(m)));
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
              divisions: (max - min) ~/ 2,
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
      appBar: AppBar(title: const Text('Raven 矩阵推理')),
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
              children: RavenPresets.all()
                  .map((p) => FilterChip(
                        label: Text(p.presetLabel),
                        selected: _config.presetLabel == p.presetLabel,
                        onSelected: (_) =>
                            setState(() => _config.applyPreset(p)),
                      ))
                  .toList(),
            ),
            ExpansionTile(
              title: const Text('协议与版本',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              initiallyExpanded: true,
              children: [
                RadioListTile<RavenProtocolMode>(
                  title: const Text('SPM 结构科研固定版（60题）'),
                  subtitle: const Text(
                      '固定原创题：A–E各12题；A/B六选一，C–E八选一；可复现但不是Pearson官方题库'),
                  value: RavenProtocolMode.spmStructuralResearch60,
                  groupValue: _config.protocolMode,
                  onChanged: (v) => setState(() {
                    if (v != null) {
                      _config
                          .applyPreset(RavenPresets.spmStructuralResearch60());
                    }
                  }),
                ),
                RadioListTile<RavenProtocolMode>(
                  title: const Text('科研生成版（可调）'),
                  subtitle: const Text('基于公开渐进矩阵关系生成原创题，可调题量、规则负荷、Block和种子'),
                  value: RavenProtocolMode.generated,
                  groupValue: _config.protocolMode,
                  onChanged: (v) => setState(() {
                    if (v != null) {
                      _config.applyPreset(RavenPresets.generatedStandard());
                    }
                  }),
                ),
                if (_config.isFixedStructure)
                  const Padding(
                    padding: EdgeInsets.fromLTRB(16, 4, 16, 12),
                    child: Text(
                      '研究标识：题目内容原创；不能套用Pearson答案键、常模百分位或IQ换算。',
                      style: TextStyle(color: Colors.deepOrange, height: 1.4),
                    ),
                  ),
                if (!_config.isFixedStructure) ...[
                  RadioListTile<RavenForm>(
                    title: const Text('标准规则负荷'),
                    subtitle: const Text('由单属性逐步过渡到多属性与逻辑叠加'),
                    value: RavenForm.standard,
                    groupValue: _config.ravenForm,
                    onChanged: (v) => setState(() {
                      if (v != null) {
                        _config.ravenForm = v;
                        _config.presetLabel = '';
                      }
                    }),
                  ),
                  RadioListTile<RavenForm>(
                    title: const Text('高级规则负荷'),
                    subtitle: const Text('多规则叠加（更依赖工作记忆与抽象推演），更难'),
                    value: RavenForm.advanced,
                    groupValue: _config.ravenForm,
                    onChanged: (v) => setState(() {
                      if (v != null) {
                        _config.ravenForm = v;
                        _config.presetLabel = '';
                      }
                    }),
                  ),
                ],
              ],
            ),
            ExpansionTile(
              title: const Text('题量与 Block',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              initiallyExpanded: true,
              children: [
                if (_config.isFixedStructure)
                  const ListTile(
                    title: Text('正式题结构已锁定'),
                    subtitle: Text('60题，单Block，按A1–E12固定次序施测'),
                  )
                else ...[
                  _slider('题目数/Block', _config.singleTrialsPerBlock, 6, 60,
                      (v) => _config.singleTrialsPerBlock = v),
                  _slider('Block 数', _config.totalBlocks, 1, 3,
                      (v) => _config.totalBlocks = v),
                  Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    child: TextFormField(
                      key: ValueKey(_config.generatedSeed),
                      initialValue: '${_config.generatedSeed}',
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: '题库种子',
                        helperText: '相同版本、参数和种子生成完全相同的题目',
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (text) {
                        final value = int.tryParse(text);
                        if (value != null &&
                            value >= 0 &&
                            value <= 0x7fffffff) {
                          _config.generatedSeed = value;
                          _config.presetLabel = '';
                        }
                      },
                    ),
                  ),
                ],
              ],
            ),
            ExpansionTile(
              title: const Text('练习与时间',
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
                if (_config.enablePractice)
                  _slider('练习题数', _config.practiceTrials, 1, 6,
                      (v) => _config.practiceTrials = v),
                _slider('注视 (ms)', _config.fixationDurationMs, 300, 1500,
                    (v) => _config.fixationDurationMs = v),
                SwitchListTile(
                  title: const Text('每题不限时'),
                  subtitle: const Text('经典SPM管理方式为不限时；总完成时间仍会记录'),
                  value: _config.responseWindowMs <= 0,
                  onChanged: (v) => setState(() {
                    _config.responseWindowMs = v ? 0 : 60000;
                    _config.presetLabel = '';
                  }),
                ),
                if (_config.responseWindowMs > 0)
                  _slider('作答时限 (ms)', _config.responseWindowMs, 10000, 120000,
                      (v) => _config.responseWindowMs = v),
                _slider('ISI (ms)', _config.isiDurationMs, 300, 2000,
                    (v) => _config.isiDurationMs = v),
              ],
            ),
            paradigmConfigEegMarkersTile(markerLines: const [
              'fixation_onset — 注视',
              'stimulus_onset — 矩阵呈现',
              'response_onset — 选项点击',
              'trial_end — 试次结束',
            ]),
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
                    context.push('/raven_tutorial_view', extra: _config);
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

class RavenTutorialView extends StatelessWidget {
  final RavenTaskConfig config;
  const RavenTutorialView({super.key, required this.config});

  Future<void> _start(BuildContext context) async {
    await startParadigmFromTutorial(context,
        gamePage: RavenGameEngine(config: config));
  }

  @override
  Widget build(BuildContext context) {
    final formLabel = config.isFixedStructure
        ? 'SPM结构科研固定版'
        : (config.ravenForm == RavenForm.advanced ? '科研生成高级版' : '科研生成标准版');
    return ParadigmTutorialPage(
      title: '图形推理',
      subtitle: '像做智力题：根据矩阵规律选出缺失项（当前版本：$formLabel）。',
      steps: [
        '先看「+」。',
        '会出现一个由小图形组成的方阵（3 行 3 列），右下角是空的。',
        '观察行列之间的变化规律（恒定、渐进、叠加、特征分布等）。',
        '在下方备选图形中，点你认为应该填进右下角的那一个（不同组为6或8个备选）。',
        '题目会由易到难；没有标准「秒答」，想清楚再选。',
        if (config.responseWindowMs <= 0)
          '每题不限时。'
        else
          '每题请在${ParadigmTutorialCopy.durationMs(config.responseWindowMs)}内作答。',
        ParadigmTutorialCopy.practiceThenFormal(
          enablePractice: config.enablePractice,
          practiceCount: config.practiceTrials,
          formalCount: config.formalTrialCount,
          unit: '题',
        ),
      ],
      tip: '第一题若拿不准可先选一个，后面会进入状态；不要长时间不操作。',
      onStart: _start,
    );
  }
}

enum _RavenPhase { fixation, stimulus, iti }

class RavenGameEngine extends StatefulWidget {
  final RavenTaskConfig config;
  const RavenGameEngine({super.key, required this.config});
  @override
  State<RavenGameEngine> createState() => _RavenGameEngineState();
}

class _RavenGameEngineState extends State<RavenGameEngine> {
  late final List<RavenTrialSpec> _schedule;
  int _idx = 0;
  bool _active = true;
  _RavenPhase _phase = _RavenPhase.fixation;
  RavenTrialSpec? _spec;
  Timer? _timer;
  Timer? _deadlineUiTimer;
  DateTime? _deadlineStartedAt;
  int _activeResponseWindowMs = 0;
  double _frameMs = 16.67;
  DateTime? _fixationOnset, _stimulusOnset, _responseOnset;
  int _lastBlock = 0;
  bool _awaitingResponse = false;
  final _trials = <RavenTrialData>[];
  final _ctrl = RavenBehaviorController();
  late final DateTime _sessionStart;
  late final Map<String, dynamic> _sessionMeta;

  static const _cellBorder = Color(0xFFCBD5E1);
  static const _deadlineTrack = Color(0xFFE2E8F0);
  static const _deadlineFill = Color(0xFF94A3B8);

  @override
  void initState() {
    super.initState();
    _sessionStart = DateTime.now();
    _frameMs = ParadigmGameHelpers.detectFrameCompensationMs();
    _schedule = widget.config.buildFullSchedule();
    ParadigmEegSessionTracker.instance.startSession(
      paradigmName: 'RAVEN',
      sessionId: _sessionStart.millisecondsSinceEpoch.toString(),
      totalBlocks: widget.config.totalBlocks,
      guineaPigId: GuineaPigCtl.instance.getCurrentGuineaPig().data?.id,
    );
    _sessionMeta = {
      'paradigmName': 'RAVEN',
      'schemaVersion': RavenBehaviorController.schemaVersion,
      'paradigmVersion': RavenBehaviorController.paradigmVersion,
      'protocolId': widget.config.protocolId,
      'protocolMode': widget.config.protocolMode.name,
      'generatorVersion': kRavenGeneratorVersion,
      'generatorSeed': widget.config.effectiveSeed,
      'fixedPackId': widget.config.isFixedStructure ? kRavenFixedPackId : null,
      'spmAdministrationStructureConformant':
          widget.config.spmAdministrationStructureConformant,
      'officialRavenItemContent': false,
      'normativeComparisonEligible': false,
      'presetLabel': widget.config.presetLabel,
      'scheduleSummary': widget.config.scheduleSummary,
      'taskConfig': widget.config.toJson(),
    };
    WidgetsBinding.instance.addPostFrameCallback((_) => _nextTrial());
  }

  @override
  void dispose() {
    _active = false;
    _timer?.cancel();
    _deadlineUiTimer?.cancel();
    super.dispose();
  }

  double get _deadlineProgress {
    final limit = _activeResponseWindowMs;
    final started = _deadlineStartedAt;
    if (limit <= 0 || started == null) return 0;
    final elapsed = DateTime.now().difference(started).inMilliseconds;
    return (1.0 - elapsed / limit).clamp(0.0, 1.0);
  }

  void _stopDeadline() {
    _deadlineUiTimer?.cancel();
    _deadlineUiTimer = null;
    _deadlineStartedAt = null;
    _activeResponseWindowMs = 0;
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
    _awaitingResponse = false;
    setState(() => _phase = _RavenPhase.fixation);
    ParadigmGameHelpers.stampOnset((t) => _fixationOnset = t);
    _timer?.cancel();
    _timer = Timer(Duration(milliseconds: widget.config.fixationDurationMs),
        _showStimulus);
  }

  void _showStimulus() {
    if (!_active || !mounted) return;
    final limit = widget.config.responseWindowMsForItem(_spec!.item);
    _stopDeadline();
    _activeResponseWindowMs = limit;
    if (limit > 0) {
      _deadlineStartedAt = DateTime.now();
      _deadlineUiTimer =
          Timer.periodic(const Duration(milliseconds: 50), (_) {
        if (!_active || !mounted || !_awaitingResponse) return;
        setState(() {});
      });
    }
    setState(() {
      _phase = _RavenPhase.stimulus;
      _awaitingResponse = true;
    });
    ParadigmGameHelpers.stampOnset((t) => _stimulusOnset = t);
    _timer?.cancel();
    if (limit > 0) {
      _timer = Timer(Duration(milliseconds: limit), () {
        if (_awaitingResponse) _finalize(choice: null, miss: true);
      });
    }
  }

  void _pickChoice(int choice) {
    if (!_awaitingResponse || _phase != _RavenPhase.stimulus) return;
    _finalize(choice: choice, miss: false);
  }

  void _finalize({required int? choice, required bool miss}) {
    if (!_awaitingResponse) return;
    _awaitingResponse = false;
    _timer?.cancel();
    _stopDeadline();
    final spec = _spec!;
    _responseOnset = miss ? null : DateTime.now();
    final correct = !miss && choice == spec.item.correctChoice;
    int? rt;
    if (!miss && _stimulusOnset != null && _responseOnset != null) {
      rt = (_responseOnset!.millisecondsSinceEpoch -
              _stimulusOnset!.millisecondsSinceEpoch -
              _frameMs.round())
          .clamp(0, 999999);
    }
    final end = DateTime.now();
    final markers = <RavenPhaseMarker>[
      if (_fixationOnset != null)
        RavenPhaseMarker(
            phase: 'fixation_onset', onsetMs: _epoch(_fixationOnset)),
      if (_stimulusOnset != null)
        RavenPhaseMarker(
            phase: 'stimulus_onset', onsetMs: _epoch(_stimulusOnset)),
      if (_responseOnset != null)
        RavenPhaseMarker(
            phase: 'response_onset',
            onsetMs: _epoch(_responseOnset),
            meta: {'choice': choice}),
      RavenPhaseMarker(
          phase: 'trial_end', onsetMs: _epoch(end), meta: {'correct': correct}),
    ];
    _trials.add(RavenTrialData(
      trialIndex: _trials.length,
      blockIndex: spec.blockIndex,
      isPractice: spec.isPractice,
      itemIndex: spec.item.itemIndex,
      difficulty: spec.item.difficulty,
      correctChoice: spec.item.correctChoice,
      selectedChoice: choice,
      isCorrect: correct,
      isMiss: miss,
      fixationOnset: _epoch(_fixationOnset),
      stimulusOnset: _epoch(_stimulusOnset),
      responseOnset: _responseOnset != null ? _epoch(_responseOnset) : null,
      trialEnd: _epoch(end),
      rt: rt,
      trialSeed: spec.trialSeed,
      protocolId: widget.config.protocolId,
      generatorVersion: kRavenGeneratorVersion,
      itemId: spec.item.itemId,
      setLabel: spec.item.setLabel,
      withinSetIndex: spec.item.withinSetIndex,
      matrixDimension: spec.item.matrixDimension,
      choiceCount: spec.item.choices.length,
      logicRules: spec.item.logicRules,
      activeAttributes: spec.item.activeAttributes,
      configuration: spec.item.configuration,
      itemSeed: spec.item.itemSeed,
      stimulusSignature: spec.item.stimulusSignature,
      itemSpecification: spec.item.toJson(),
      phaseMarkers: markers,
    ));
    if (!spec.isPractice) _lastBlock = spec.blockIndex;
    final fb = spec.isPractice
        ? widget.config.practiceShowFeedback
        : widget.config.formalShowFeedback;
    if (fb) EasyLoading.showToast(miss ? '超时' : (correct ? '正确' : '错误'));
    _idx++;
    setState(() => _phase = _RavenPhase.iti);
    _timer =
        Timer(Duration(milliseconds: widget.config.isiDurationMs), _nextTrial);
  }

  Future<void> _finish(String reason) async {
    if (!_active) return;
    _active = false;
    _timer?.cancel();
    _stopDeadline();
    if (_lastBlock > 0) {
      await ParadigmEegSessionTracker.instance
          .recordBlockEndAndWriteManifest(blockIndex: _lastBlock);
    } else if (_trials.any((t) => !t.isPractice)) {
      await ParadigmEegSessionTracker.instance
          .recordBlockEndAndWriteManifest(blockIndex: 1);
    }
    final recPath = GlobalStates.instance.currentRecord?.storagePath;
    await RecordManager.instance.safeStopRecord();
    EasyLoading.show(status: '报告生成中...');
    final report = RavenReportData(
      recordId: DateTime.now().millisecondsSinceEpoch.toString(),
      guineaPigId: GuineaPigCtl.instance.getCurrentGuineaPig().data?.id,
      sessionId: _sessionStart.millisecondsSinceEpoch.toString(),
      startTime: _sessionStart.millisecondsSinceEpoch,
      endTime: DateTime.now().millisecondsSinceEpoch,
      totalTrials: _trials.length,
      formalTrials: _trials.where((t) => !t.isPractice).length,
      sessionMeta: {..._sessionMeta, 'endReason': reason},
      trials: _trials,
      accuracy: RavenBehaviorController.computeAccuracy(_trials),
    );
    final pid = report.guineaPigId;
    final eegBlocks = ParadigmEegSessionTracker.instance.blocks
        .map((block) => Map<String, dynamic>.from(block))
        .toList();
    final eegMeta =
        ParadigmEegSessionTracker.instance.buildTrialsDataMetaExtension();
    if (pid != null && pid.isNotEmpty) {
      ParadigmEegSessionTracker.instance.setBehavioralRecordId(report.recordId);
      final localId = await _ctrl.saveToLocal(report);
      final name = GuineaPigCtl.instance.getCurrentGuineaPig().data?.name;
      if (recPath != null && name != null) {
        await ParadigmEegSessionTracker.instance
            .writeSessionManifestTo(recPath);
        await _ctrl.saveToRecordingFolder(report, recPath, name,
            eegSessionMeta: eegMeta);
      }
      await _ctrl.uploadToCloud(localId, eegSessionMeta: eegMeta);
    }

    ParadigmDisplayEegResult? eegResult;
    String? eegProcessingError;
    try {
      final eegInput = await ParadigmEegCsvLoader.load(
        blocks: eegBlocks,
        trials: ravenTrialsToOnsets(report.trials),
        recordingPath: recPath,
        paradigmLabel: 'Raven',
      );
      eegResult = await ParadigmDisplayEegProcessor.processForReport(
        eegInput.eeg,
        eegInput.epochs,
        ParadigmDisplayEegProfile.raven,
      );
    } catch (error) {
      eegProcessingError = error.toString();
    }

    ParadigmEegSessionTracker.instance.clear();
    if (EasyLoading.isShow) EasyLoading.dismiss();
    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => RavenCombinedReportView(
            report: report,
            eegResult: eegResult,
            eegProcessingError: eegProcessingError,
            endReason: reason,
          ),
        ),
      );
    }
  }

  Widget _panel(RavenPanelSpec panel, {double side = 64}) => SizedBox.square(
        dimension: side,
        child: CustomPaint(painter: _RavenPanelPainter(panel)),
      );

  Widget _matrix(RavenItemSpecFixed item) {
    final dimension = item.matrixDimension;
    return LayoutBuilder(
      builder: (context, constraints) {
        final gap = 4.0;
        final cell = (math.min(constraints.maxWidth, constraints.maxHeight) -
                gap * (dimension - 1)) /
            dimension;
        final panelSide = (cell - 6).clamp(36.0, 96.0);
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: dimension,
            crossAxisSpacing: gap,
            mainAxisSpacing: gap,
            childAspectRatio: 1,
          ),
          itemCount: dimension * dimension,
          itemBuilder: (_, i) {
            if (i == dimension * dimension - 1) {
              return Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  border: Border.all(color: _cellBorder, width: 1.2),
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text('?',
                    style: TextStyle(
                        fontSize: cell * 0.32,
                        fontWeight: FontWeight.bold,
                        color: Colors.black54)),
              );
            }
            final pattern = item.matrixCells[i];
            return Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                border: Border.all(color: _cellBorder, width: 1.2),
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Center(child: _panel(pattern, side: panelSide)),
            );
          },
        );
      },
    );
  }

  Widget _choiceBoard(RavenItemSpecFixed item) {
    final n = item.choices.length;
    final cols = n <= 6 ? 3 : 4;
    return LayoutBuilder(
      builder: (context, constraints) {
        final spacing = 8.0;
        final rows = (n / cols).ceil();
        final cellW = (constraints.maxWidth - spacing * (cols - 1)) / cols;
        final cellH =
            (constraints.maxHeight - spacing * (rows - 1)) / rows;
        final side = (math.min(cellW, cellH) - 12).clamp(56.0, 92.0);
        return Align(
          alignment: Alignment.center,
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: spacing,
            runSpacing: spacing,
            children: List.generate(n, (c) {
              return SizedBox(
                width: cellW,
                height: math.min(cellH, side + 20),
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.all(4),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed:
                      _awaitingResponse ? () => _pickChoice(c) : null,
                  child: Center(
                    child: _panel(item.choices[c], side: side),
                  ),
                ),
              );
            }),
          ),
        );
      },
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
              ? 'Raven'
              : '${spec.isPractice ? "练习" : "Block ${spec.blockIndex}"} · ${_idx + 1}/${_schedule.length}'),
          leading: IconButton(
              icon: const Icon(Icons.close), onPressed: () => _finish('退出')),
        ),
        body: spec == null
            ? const Center(child: CircularProgressIndicator())
            : Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                child: Column(
                  children: [
                    if (_phase == _RavenPhase.fixation)
                      const Expanded(
                        child: Center(
                            child: Text('+', style: TextStyle(fontSize: 56))),
                      ),
                    if (_phase == _RavenPhase.stimulus) ...[
                      Text(
                          '${spec.isPractice ? "练习 ${spec.item.itemId}" : "${spec.item.setLabel}组 ${spec.item.withinSetIndex}/12"}'
                          ' · 目标难度序位 ${spec.item.difficulty}',
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      if (_activeResponseWindowMs > 0 &&
                          _deadlineStartedAt != null) ...[
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: _deadlineProgress,
                            minHeight: 4,
                            backgroundColor: _deadlineTrack,
                            color: _deadlineFill,
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      Expanded(
                        flex: 5,
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final side = math.min(
                              math.min(
                                  constraints.maxWidth, constraints.maxHeight),
                              MediaQuery.sizeOf(context).shortestSide * 0.48,
                            );
                            return Center(
                              child: SizedBox(
                                width: side,
                                height: side,
                                child: _matrix(spec.item),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text('请选择缺失项'),
                      const SizedBox(height: 6),
                      Expanded(
                        flex: 4,
                        child: SafeArea(
                          top: false,
                          child: _choiceBoard(spec.item),
                        ),
                      ),
                    ],
                    if (_phase == _RavenPhase.iti) const SizedBox(height: 120),
                  ],
                ),
              ),
      ),
    );
  }
}

class _RavenPanelPainter extends CustomPainter {
  static const Color _ink = Color(0xFF111827);
  static const Color _fillGrey = Color(0xFF757575);
  static const Color _anchorDot = Color(0xFFD1D5DB);

  final RavenPanelSpec panel;

  const _RavenPanelPainter(this.panel);

  static double _glyphRadius(double panelSide, int sizeLevel) =>
      panelSide * (0.070 + sizeLevel * 0.044);

  /// 与图形共用的 3×3 子网格锚点（col/row ∈ 0..2），贴近格边以少留白。
  static Offset _anchorPoint(Size size, int col, int row) => Offset(
        size.width * (0.12 + col * 0.38),
        size.height * (0.12 + row * 0.38),
      );

  @override
  void paint(Canvas canvas, Size size) {
    // 1) 统一浅色九宫格参考点（有无 position 规则均相同）。
    final dotPaint = Paint()..color = _anchorDot;
    final dotRadius = math.max(1.4, size.shortestSide * 0.018);
    for (var row = 0; row < 3; row++) {
      for (var col = 0; col < 3; col++) {
        canvas.drawCircle(_anchorPoint(size, col, row), dotRadius, dotPaint);
      }
    }

    // 2) 图形（盖住其所在锚点）。
    for (final position in _positions(panel.number, panel.position)) {
      final col = position % 3;
      final row = position ~/ 3;
      _drawGlyph(canvas, _anchorPoint(size, col, row), size.shortestSide);
    }

    // 3) 线段画在图形之上，避免被中心/邻近图形挡住方向。
    // bit1=上 bit2=右 bit4=下 bit8=左；从格心向外画到近边。
    final center = Offset(size.width / 2, size.height / 2);
    final linePaint = Paint()
      ..color = _ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.8, size.shortestSide * 0.045)
      ..strokeCap = StrokeCap.round;
    final inset = size.shortestSide * 0.08;
    if (panel.lineMask & 1 != 0) {
      canvas.drawLine(center, Offset(center.dx, inset), linePaint);
    }
    if (panel.lineMask & 2 != 0) {
      canvas.drawLine(center, Offset(size.width - inset, center.dy), linePaint);
    }
    if (panel.lineMask & 4 != 0) {
      canvas.drawLine(
          center, Offset(center.dx, size.height - inset), linePaint);
    }
    if (panel.lineMask & 8 != 0) {
      canvas.drawLine(center, Offset(inset, center.dy), linePaint);
    }
  }

  List<int> _positions(int number, int anchor) {
    final ax = anchor % 3;
    final ay = anchor ~/ 3;
    final base = switch (number.clamp(1, 4)) {
      1 => const [(0, 0)],
      2 => const [(-1, 0), (1, 0)],
      3 => const [(-1, -1), (0, 0), (1, 1)],
      _ => const [(-1, -1), (1, -1), (-1, 1), (1, 1)],
    };
    final result = <int>{};
    for (final delta in base) {
      final x = (ax + delta.$1) % 3;
      final y = (ay + delta.$2) % 3;
      result.add(y * 3 + x);
    }
    return result.toList(growable: false);
  }

  void _drawGlyph(Canvas canvas, Offset center, double panelSide) {
    final radius = _glyphRadius(panelSide, panel.size);
    final hollow = panel.fill == 0;
    final fillPaint = Paint()
      ..color = switch (panel.fill) {
        1 => _fillGrey,
        _ => _ink,
      };
    final stroke = Paint()
      ..color = _ink
      ..style = PaintingStyle.stroke
      ..strokeWidth =
          math.max(1.2, panelSide * (hollow ? 0.028 : 0.022))
      ..strokeJoin = StrokeJoin.round;

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(panel.rotation * math.pi / 4);
    final path = Path();
    switch (panel.shape) {
      case 0:
        if (hollow) {
          canvas.drawCircle(Offset.zero, radius, stroke);
        } else {
          canvas.drawCircle(Offset.zero, radius, fillPaint);
          canvas.drawCircle(Offset.zero, radius, stroke);
        }
        canvas.restore();
        return;
      case 1:
        path
          ..moveTo(0, -radius)
          ..lineTo(radius * 0.9, radius * 0.8)
          ..lineTo(-radius * 0.9, radius * 0.8)
          ..close();
      case 2:
        path.addRect(Rect.fromCenter(
            center: Offset.zero, width: radius * 1.7, height: radius * 1.7));
      case 3:
        path
          ..moveTo(0, -radius)
          ..lineTo(radius, 0)
          ..lineTo(0, radius)
          ..lineTo(-radius, 0)
          ..close();
      case 4:
        for (var i = 0; i < 5; i++) {
          final angle = -math.pi / 2 + i * 2 * math.pi / 5;
          final point =
              Offset(math.cos(angle) * radius, math.sin(angle) * radius);
          i == 0
              ? path.moveTo(point.dx, point.dy)
              : path.lineTo(point.dx, point.dy);
        }
        path.close();
      default:
        path
          ..moveTo(0, -radius)
          ..lineTo(radius * 0.85, radius * 0.15)
          ..lineTo(radius * 0.3, radius * 0.15)
          ..lineTo(radius * 0.3, radius)
          ..lineTo(-radius * 0.3, radius)
          ..lineTo(-radius * 0.3, radius * 0.15)
          ..lineTo(-radius * 0.85, radius * 0.15)
          ..close();
    }
    if (!hollow) {
      canvas.drawPath(path, fillPaint);
    }
    canvas.drawPath(path, stroke);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _RavenPanelPainter oldDelegate) =>
      oldDelegate.panel.signature != panel.signature;
}
