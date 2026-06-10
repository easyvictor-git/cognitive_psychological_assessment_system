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
import '../Widget/paradigm_config_widgets.dart';
import '../Widget/paradigm_tutorial_page.dart';
import '../Widget/paradigm_participant_report.dart';
import '../Controller/raven_behavior_controller.dart';
import '../States/global_state.dart';
import 'raven_task_config.dart';

export 'raven_task_config.dart' show RavenTaskConfig, RavenPresets, RavenItemSpecFixed;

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
    final m = await GlobalState.getInstance().loadGameParams(_paramsKey, _config.toJson());
    if (!mounted) return;
    setState(() => _config.applyPreset(RavenTaskConfig.fromJson(m)));
  }

  Widget _slider(String label, int value, int min, int max, ValueChanged<int> onChanged) {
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
                  Text(_config.presetLabel.isEmpty ? '自定义' : _config.presetLabel,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text(_config.scheduleSummary, style: const TextStyle(color: AppStyle.textSub, height: 1.4)),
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
                        onSelected: (_) => setState(() => _config.applyPreset(p)),
                      ))
                  .toList(),
            ),
            ExpansionTile(
              title: const Text('版本', style: TextStyle(fontWeight: FontWeight.bold)),
              initiallyExpanded: true,
              children: [
                RadioListTile<RavenForm>(
                  title: const Text('标准瑞文（SPM 风格）'),
                  subtitle: const Text('以单规则推演为主（恒定/渐进/叠加/分布），难度较平滑'),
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
                  title: const Text('高级瑞文（APM 风格）'),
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
            ),
            ExpansionTile(
              title: const Text('题量与 Block', style: TextStyle(fontWeight: FontWeight.bold)),
              initiallyExpanded: true,
              children: [
                _slider('题目数/Block', _config.singleTrialsPerBlock, 6, 60, (v) => _config.singleTrialsPerBlock = v),
                _slider('Block 数', _config.totalBlocks, 1, 3, (v) => _config.totalBlocks = v),
              ],
            ),
            ExpansionTile(
              title: const Text('练习与时间', style: TextStyle(fontWeight: FontWeight.bold)),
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
                  _slider('练习题数', _config.practiceTrials, 1, 6, (v) => _config.practiceTrials = v),
                _slider('注视 (ms)', _config.fixationDurationMs, 300, 1500, (v) => _config.fixationDurationMs = v),
                _slider('作答时限 (ms)', _config.responseWindowMs, 10000, 120000, (v) => _config.responseWindowMs = v),
                _slider('ISI (ms)', _config.isiDurationMs, 300, 2000, (v) => _config.isiDurationMs = v),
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
                  await GlobalState.getInstance().saveGameParams(_paramsKey, _config.toJson());
                  if (!context.mounted) return;
                  if (fromSetting) {
                    context.pop();
                  } else {
                    context.push('/raven_tutorial_view', extra: _config);
                  }
                },
                style: ElevatedButton.styleFrom(backgroundColor: AppStyle.primaryBlue, foregroundColor: Colors.white),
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
    await startParadigmFromTutorial(context, gamePage: RavenGameEngine(config: config));
  }

  @override
  Widget build(BuildContext context) {
    final formLabel = config.ravenForm == RavenForm.advanced ? '高级（多规则叠加）' : '标准（单规则为主）';
    return ParadigmTutorialPage(
      title: '图形推理',
      subtitle: '像做智力题：根据矩阵规律选出缺失项（当前版本：$formLabel）。',
      steps: [
        '先看「+」。',
        '会出现一个由小图形组成的方阵（3 行 3 列），右下角是空的。',
        '观察行列之间的变化规律（恒定、渐进、叠加、特征分布等）。',
        '在下方 6 个备选中，点你认为应该填进右下角的那一个。',
        '题目会由易到难；没有标准「秒答」，想清楚再选。',
        if (config.responseWindowMs <= 0) '每题不限时。' else '每题请在${ParadigmTutorialCopy.durationMs(config.responseWindowMs)}内作答。',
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
  double _frameMs = 16.67;
  DateTime? _fixationOnset, _stimulusOnset, _responseOnset;
  int _lastBlock = 0;
  bool _awaitingResponse = false;
  final _trials = <RavenTrialData>[];
  final _ctrl = RavenBehaviorController();
  late final DateTime _sessionStart;
  late final Map<String, dynamic> _sessionMeta;

  static const _cellBorder = Color(0xFFCBD5E1);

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
      'presetLabel': widget.config.presetLabel,
      'scheduleSummary': widget.config.scheduleSummary,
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
      if (!prev.isPractice && !spec.isPractice && spec.blockIndex > prev.blockIndex) {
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
    _timer = Timer(Duration(milliseconds: widget.config.fixationDurationMs), _showStimulus);
  }

  void _showStimulus() {
    if (!_active || !mounted) return;
    setState(() {
      _phase = _RavenPhase.stimulus;
      _awaitingResponse = true;
    });
    ParadigmGameHelpers.stampOnset((t) => _stimulusOnset = t);
    _timer?.cancel();
    final limit = widget.config.responseWindowMs;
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
    final spec = _spec!;
    _responseOnset = miss ? null : DateTime.now();
    final correct = !miss && choice == spec.item.correctChoice;
    int? rt;
    if (!miss && _stimulusOnset != null && _responseOnset != null) {
      rt = (_responseOnset!.millisecondsSinceEpoch - _stimulusOnset!.millisecondsSinceEpoch - _frameMs.round())
          .clamp(0, 999999);
    }
    final end = DateTime.now();
    final markers = <RavenPhaseMarker>[
      if (_fixationOnset != null)
        RavenPhaseMarker(phase: 'fixation_onset', onsetMs: _epoch(_fixationOnset)),
      if (_stimulusOnset != null)
        RavenPhaseMarker(phase: 'stimulus_onset', onsetMs: _epoch(_stimulusOnset)),
      if (_responseOnset != null)
        RavenPhaseMarker(phase: 'response_onset', onsetMs: _epoch(_responseOnset), meta: {'choice': choice}),
      RavenPhaseMarker(phase: 'trial_end', onsetMs: _epoch(end), meta: {'correct': correct}),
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
      phaseMarkers: markers,
    ));
    if (!spec.isPractice) _lastBlock = spec.blockIndex;
    final fb = spec.isPractice ? widget.config.practiceShowFeedback : widget.config.formalShowFeedback;
    if (fb) EasyLoading.showToast(miss ? '超时' : (correct ? '正确' : '错误'));
    _idx++;
    setState(() => _phase = _RavenPhase.iti);
    _timer = Timer(Duration(milliseconds: widget.config.isiDurationMs), _nextTrial);
  }

  Future<void> _finish(String reason) async {
    if (!_active) return;
    _active = false;
    _timer?.cancel();
    if (_lastBlock > 0) {
      await ParadigmEegSessionTracker.instance.recordBlockEndAndWriteManifest(blockIndex: _lastBlock);
    } else if (_trials.any((t) => !t.isPractice)) {
      await ParadigmEegSessionTracker.instance.recordBlockEndAndWriteManifest(blockIndex: 1);
    }
    final recPath = GlobalStates.instance.currentRecord?.storagePath;
    await RecordManager.instance.safeStopRecord();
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
    final eegMeta = ParadigmEegSessionTracker.instance.buildTrialsDataMetaExtension();
    if (pid != null && pid.isNotEmpty) {
      ParadigmEegSessionTracker.instance.setBehavioralRecordId(report.recordId);
      final localId = await _ctrl.saveToLocal(report);
      final name = GuineaPigCtl.instance.getCurrentGuineaPig().data?.name;
      if (recPath != null && name != null) {
        await ParadigmEegSessionTracker.instance.writeSessionManifestTo(recPath);
        await _ctrl.saveToRecordingFolder(report, recPath, name, eegSessionMeta: eegMeta);
      }
      await _ctrl.uploadToCloud(localId, eegSessionMeta: eegMeta);
    }
    ParadigmEegSessionTracker.instance.clear();
    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) {
            final acc = report.accuracy != null ? report.accuracy! * 100 : null;
            return ParadigmParticipantReportPage(
              taskTitle: '瑞文推理 Raven',
              domainLine: '测量流体智力与抽象推理，是国际通用的非言语智力测验',
              endReason: reason,
              accentStart: const Color(0xFF64748B),
              accentEnd: const Color(0xFF475569),
              heroLabel: acc != null ? '推理正确率' : null,
              heroValue: acc != null ? '${acc.toStringAsFixed(1)}%' : null,
              heroHint: acc != null ? ParadigmParticipantReportPage.accuracyEncouragement(acc) : null,
              summaryMetrics: [
                ParadigmReportMetric(label: '完成题目', value: '${report.totalTrials}', icon: Icons.extension_outlined),
              ],
              insightLines: const [
                '在图案规律中发现关系，体现归纳推理与问题解决能力。',
                '瑞文测验广泛应用于发展心理学与认知能力基线评估。',
              ],
              onDone: () => Navigator.pop(context),
            );
          },
        ),
      );
    }
  }

  Widget _miniPattern(List<int> cells, {double size = 12}) {
    return SizedBox(
      width: size * 2 + 4,
      height: size * 2 + 4,
      child: GridView.count(
        crossAxisCount: 2,
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        mainAxisSpacing: 2,
        crossAxisSpacing: 2,
        children: cells.map((c) {
          final on = c == 1;
          return Container(
            decoration: BoxDecoration(
              color: on ? Colors.black87 : Colors.white,
              border: Border.all(color: Colors.black12, width: 0.6),
              borderRadius: BorderRadius.circular(2),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _matrix(RavenItemSpecFixed item) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 6,
        mainAxisSpacing: 6,
        childAspectRatio: 1,
      ),
      itemCount: 9,
      itemBuilder: (_, i) {
        if (i == 8) {
          return Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(
              border: Border.all(color: _cellBorder, width: 1.4),
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Text('?', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.black54)),
          );
        }
        final pattern = item.matrixCells[i];
        return Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            border: Border.all(color: _cellBorder, width: 1.4),
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Center(child: _miniPattern(pattern, size: 28)),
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
          leading: IconButton(icon: const Icon(Icons.close), onPressed: () => _finish('退出')),
        ),
        body: spec == null
            ? const Center(child: CircularProgressIndicator())
            : Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: Column(
                  children: [
                    if (_phase == _RavenPhase.fixation)
                      const Expanded(
                        child: Center(child: Text('+', style: TextStyle(fontSize: 56))),
                      ),
                    if (_phase == _RavenPhase.stimulus) ...[
                      Text('第 ${spec.item.itemIndex} 题 · 难度 ${spec.item.difficulty}',
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 10),
                      Expanded(
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 420),
                            child: AspectRatio(
                              aspectRatio: 1,
                              child: _matrix(spec.item),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text('请选择缺失项'),
                      const SizedBox(height: 8),
                      SafeArea(
                        top: false,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 84),
                          child: Center(
                            child: Wrap(
                              alignment: WrapAlignment.center,
                              spacing: 8,
                              runSpacing: 8,
                              children: List.generate(6, (c) {
                                return OutlinedButton(
                                  onPressed: _awaitingResponse ? () => _pickChoice(c) : null,
                                  child: Padding(
                                    padding: const EdgeInsets.all(8),
                                    child: _miniPattern(spec.item.choices[c], size: 14),
                                  ),
                                );
                              }),
                            ),
                          ),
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
