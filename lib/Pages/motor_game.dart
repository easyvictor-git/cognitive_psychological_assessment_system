import 'dart:async';
import 'dart:math';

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
import '../Controller/motor_behavior_controller.dart';
import '../States/global_state.dart';
import 'motor_task_config.dart';

export 'motor_task_config.dart' show MotorTaskConfig, MotorPresets, MotorDifficultyScheduleMode;

class MotorPage extends StatelessWidget {
  const MotorPage({super.key});
  @override
  Widget build(BuildContext context) => const MotorConfigView();
}

class MotorConfigView extends StatefulWidget {
  const MotorConfigView({super.key});
  @override
  State<MotorConfigView> createState() => _MotorConfigViewState();
}

class _MotorConfigViewState extends State<MotorConfigView> {
  static const _paramsKey = 'motor_params';
  final MotorTaskConfig _config = MotorTaskConfig();

  @override
  void initState() {
    super.initState();
    _loadParams();
  }

  Future<void> _loadParams() async {
    final m = await GlobalState.getInstance().loadGameParams(_paramsKey, _config.toJson());
    if (!mounted) return;
    setState(() => _config.applyPreset(MotorTaskConfig.fromJson(m)));
  }

  @override
  Widget build(BuildContext context) {
    final fromSetting = context.watch<GlobalState>().fromSetting;
    return Scaffold(
      appBar: AppBar(title: const Text('运动控制 Motor 配置')),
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
                  Text(_config.presetLabel.isEmpty ? '自定义' : _config.presetLabel,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text(_config.scheduleSummary, style: const TextStyle(color: AppStyle.textSub)),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: MotorPresets.all().map((p) => FilterChip(
                    label: Text(p.presetLabel),
                    selected: _config.presetLabel == p.presetLabel,
                    onSelected: (_) => setState(() => _config.applyPreset(p)),
                  )).toList(),
            ),
            ExpansionTile(
              title: const Text('Fitts / 难度阶梯', style: TextStyle(fontWeight: FontWeight.bold)),
              initiallyExpanded: true,
              children: [
                SwitchListTile(
                  title: const Text('CANTAB C 组 Fitts 网格'),
                  subtitle: Text(
                    _config.useCantabFittsGrid
                        ? '目标 ${kMotorCantabTargetSizesDp.map((e) => e.toInt()).join("/")} dp × 距离 ${kMotorCantabDistancesDp.map((e) => e.toInt()).join("/")} dp'
                        : '自定义难度阶梯',
                  ),
                  value: _config.useCantabFittsGrid,
                  onChanged: (v) => setState(() {
                    _config.useCantabFittsGrid = v;
                    _config.presetLabel = '';
                  }),
                ),
                if (_config.useCantabFittsGrid)
                  paradigmConfigIntSlider(
                    label: '每组合重复',
                    value: _config.repsPerCombo,
                    min: 1,
                    max: 8,
                    onChanged: (v) => setState(() {
                      _config.repsPerCombo = v;
                      _config.presetLabel = '';
                    }),
                  )
                else ...[
                  paradigmConfigIntSlider(
                    label: '固定难度级',
                    value: _config.singleDifficultyLevel,
                    min: 1,
                    max: 5,
                    onChanged: (v) => setState(() {
                      _config.singleDifficultyLevel = v;
                      _config.presetLabel = '';
                    }),
                  ),
                  paradigmConfigIntSlider(
                    label: '每 Block 试次',
                    value: _config.singleTrialsPerBlock,
                    min: 4,
                    max: 60,
                    onChanged: (v) => setState(() {
                      _config.singleTrialsPerBlock = v;
                      _config.presetLabel = '';
                    }),
                  ),
                ],
                paradigmConfigIntSlider(
                  label: 'Block 数',
                  value: _config.totalBlocks,
                  min: 1,
                  max: 4,
                  onChanged: (v) => setState(() {
                    _config.totalBlocks = v;
                    _config.presetLabel = '';
                  }),
                ),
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
                  paradigmConfigIntSlider(
                    label: '练习试次',
                    value: _config.practiceTrials,
                    min: 1,
                    max: 10,
                    onChanged: (v) => setState(() {
                      _config.practiceTrials = v;
                      _config.presetLabel = '';
                    }),
                  ),
                paradigmConfigIntSlider(
                  label: '注视 (ms)',
                  value: _config.fixationDurationMs,
                  min: 300,
                  max: 1500,
                  step: 100,
                  onChanged: (v) => setState(() => _config.fixationDurationMs = v),
                ),
                paradigmConfigIntSlider(
                  label: '反应窗 (ms)',
                  value: _config.responseWindowMs,
                  min: 1000,
                  max: 8000,
                  step: 500,
                  onChanged: (v) => setState(() => _config.responseWindowMs = v),
                ),
                paradigmConfigIntSlider(
                  label: 'ISI (ms)',
                  value: _config.isiDurationMs,
                  min: 300,
                  max: 2000,
                  step: 100,
                  onChanged: (v) => setState(() => _config.isiDurationMs = v),
                ),
              ],
            ),
            paradigmConfigEegMarkersTile(markerLines: const [
              'fixation_onset — 注视',
              'stimulus_onset — 目标呈现',
              'response_onset — 触屏落点',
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
                    context.push('/motor_tutorial_view', extra: _config);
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

class MotorTutorialView extends StatelessWidget {
  final MotorTaskConfig config;
  const MotorTutorialView({super.key, required this.config});

  Future<void> _start(BuildContext context) async {
    await startParadigmFromTutorial(context, gamePage: MotorGameEngine(config: config));
  }

  @override
  Widget build(BuildContext context) {
    final fitts = config.useCantabFittsGrid;
    return ParadigmTutorialPage(
      title: '运动点击',
      subtitle: fitts ? '从下方起点快速、准确地戳中远处的目标圆。' : '目标圆出现后，尽快用手指点中它。',
      steps: [
        '先看「+」。',
        if (fitts) ...[
          '下方会出现黄色小圆（起点），远处会出现青色目标圆（大小和距离会变化）。',
          '请尽快点击青色圆的圆心；点偏了会记为未命中。',
        ] else ...[
          '青色目标圆会出现，请尽快点击圆心；每轮位置、大小可能不同。',
        ],
        ParadigmTutorialCopy.respondWithin(config.responseWindowMs),
        ParadigmTutorialCopy.practiceThenFormal(
          enablePractice: config.enablePractice,
          practiceCount: config.practiceTrials,
          formalCount: config.formalTrialCount,
        ),
      ],
      tip: '用食指或拇指点击即可，尽量一次点准，不要连点多次。',
      onStart: _start,
    );
  }
}

enum _MotorPhase { fixation, stimulus, iti }

class MotorGameEngine extends StatefulWidget {
  final MotorTaskConfig config;
  const MotorGameEngine({super.key, required this.config});
  @override
  State<MotorGameEngine> createState() => _MotorGameEngineState();
}

class _MotorGameEngineState extends State<MotorGameEngine> {
  late final List<MotorTrialSpec> _schedule;
  int _idx = 0;
  bool _active = true;
  _MotorPhase _phase = _MotorPhase.fixation;
  MotorTrialSpec? _spec;
  Timer? _timer;
  double _frameMs = 16.67;
  DateTime? _fixationOnset, _stimulusOnset, _responseOnset;
  int _lastBlock = 0;
  final _trials = <MotorTrialData>[];
  final _ctrl = MotorBehaviorController();
  late final DateTime _sessionStart;
  late final Map<String, dynamic> _sessionMeta;
  final _playAreaKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _sessionStart = DateTime.now();
    _frameMs = ParadigmGameHelpers.detectFrameCompensationMs();
    _schedule = widget.config.buildFullSchedule();
    ParadigmEegSessionTracker.instance.startSession(
      paradigmName: 'MOTOR',
      sessionId: _sessionStart.millisecondsSinceEpoch.toString(),
      totalBlocks: widget.config.totalBlocks,
      guineaPigId: GuineaPigCtl.instance.getCurrentGuineaPig().data?.id,
    );
    _sessionMeta = {
      'paradigmName': 'MOTOR',
      'presetLabel': widget.config.presetLabel,
      'scheduleSummary': widget.config.scheduleSummary,
      'formalTrialCount': widget.config.formalTrialCount,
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
    setState(() => _phase = _MotorPhase.fixation);
    ParadigmGameHelpers.stampOnset((t) => _fixationOnset = t);
    _timer?.cancel();
    _timer = Timer(Duration(milliseconds: widget.config.fixationDurationMs), _showStimulus);
  }

  void _showStimulus() {
    if (!_active || !mounted) return;
    setState(() => _phase = _MotorPhase.stimulus);
    ParadigmGameHelpers.stampOnset((t) => _stimulusOnset = t);
    _timer?.cancel();
    _timer = Timer(Duration(milliseconds: widget.config.responseWindowMs), () {
      _finalize(miss: true);
    });
  }

  void _onTapDown(TapDownDetails details) {
    if (!_active || _phase != _MotorPhase.stimulus || _spec == null) return;
    _responseOnset = DateTime.now();
    _timer?.cancel();

    final box = _playAreaKey.currentContext?.findRenderObject() as RenderBox?;
    double? touchNormX, touchNormY, distancePx;
    var isHit = false;

    if (box != null) {
      final local = box.globalToLocal(details.globalPosition);
      final w = box.size.width;
      final h = box.size.height;
      touchNormX = (local.dx / w).clamp(0.0, 1.0);
      touchNormY = (local.dy / h).clamp(0.0, 1.0);
      final cx = _spec!.targetNormX * w;
      final cy = _spec!.targetNormY * h;
      final r = _spec!.targetDiameterDp / 2;
      distancePx = sqrt(pow(local.dx - cx, 2) + pow(local.dy - cy, 2));
      isHit = distancePx <= r;
    }

    _finalize(miss: false, touchNormX: touchNormX, touchNormY: touchNormY, distancePx: distancePx, isHit: isHit);
  }

  void _finalize({
    required bool miss,
    double? touchNormX,
    double? touchNormY,
    double? distancePx,
    bool isHit = false,
  }) {
    final spec = _spec!;
    int? rt;
    if (!miss && _stimulusOnset != null && _responseOnset != null) {
      rt = (_responseOnset!.millisecondsSinceEpoch - _stimulusOnset!.millisecondsSinceEpoch - _frameMs.round())
          .clamp(0, 999999);
    }
    final end = DateTime.now();
    final markers = <MotorPhaseMarker>[
      if (_fixationOnset != null)
        MotorPhaseMarker(phase: 'fixation_onset', onsetMs: _epoch(_fixationOnset)),
      if (_stimulusOnset != null)
        MotorPhaseMarker(phase: 'stimulus_onset', onsetMs: _epoch(_stimulusOnset)),
      if (_responseOnset != null)
        MotorPhaseMarker(phase: 'response_onset', onsetMs: _epoch(_responseOnset), meta: {'isHit': isHit}),
      MotorPhaseMarker(phase: 'trial_end', onsetMs: _epoch(end), meta: {'miss': miss}),
    ];
    _trials.add(MotorTrialData(
      trialIndex: _trials.length,
      blockIndex: spec.blockIndex,
      isPractice: spec.isPractice,
      difficultyLevel: spec.difficultyLevel,
      targetNormX: spec.targetNormX,
      targetNormY: spec.targetNormY,
      targetDiameterDp: spec.targetDiameterDp,
      touchNormX: touchNormX,
      touchNormY: touchNormY,
      distancePx: distancePx,
      isHit: !miss && isHit,
      fixationOnset: _epoch(_fixationOnset),
      stimulusOnset: _stimulusOnset != null ? _epoch(_stimulusOnset) : null,
      responseOnset: _responseOnset?.millisecondsSinceEpoch,
      trialEnd: _epoch(end),
      rt: rt,
      trialSeed: spec.trialSeed,
      phaseMarkers: markers,
    ));
    if (!spec.isPractice) _lastBlock = spec.blockIndex;
    final fb = spec.isPractice ? widget.config.practiceShowFeedback : widget.config.formalShowFeedback;
    if (fb) {
      if (miss) {
        EasyLoading.showToast('超时');
      } else if (isHit) {
        EasyLoading.showToast('命中 ${rt ?? 0}ms');
      } else {
        EasyLoading.showToast('未命中');
      }
    }
    _idx++;
    setState(() => _phase = _MotorPhase.iti);
    _timer?.cancel();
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
    final report = MotorReportData(
      recordId: DateTime.now().millisecondsSinceEpoch.toString(),
      guineaPigId: GuineaPigCtl.instance.getCurrentGuineaPig().data?.id,
      sessionId: _sessionStart.millisecondsSinceEpoch.toString(),
      startTime: _sessionStart.millisecondsSinceEpoch,
      endTime: DateTime.now().millisecondsSinceEpoch,
      totalTrials: _trials.length,
      formalTrials: _trials.where((t) => !t.isPractice).length,
      sessionMeta: _sessionMeta,
      trials: _trials,
      hitRate: MotorBehaviorController.hitRate(_trials),
      rtMeanMs: MotorBehaviorController.rtMean(_trials),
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
          builder: (_) => Scaffold(
            appBar: AppBar(title: const Text('Motor 完成')),
            body: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(reason),
                  Text('试次 ${report.totalTrials}'),
                  if (report.hitRate != null) Text('命中率 ${(report.hitRate! * 100).toStringAsFixed(0)}%'),
                  if (report.rtMeanMs != null) Text('平均 RT ${report.rtMeanMs!.toStringAsFixed(0)} ms'),
                  const Spacer(),
                  ElevatedButton(onPressed: () => Navigator.pop(context), child: const Text('返回')),
                ],
              ),
            ),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final spec = _spec;
    return PopScope(
      canPop: false,
      child: GestureDetector(
        onTapDown: _onTapDown,
        behavior: HitTestBehavior.opaque,
        child: Scaffold(
          backgroundColor: Colors.black87,
          appBar: AppBar(
            title: Text('Motor · ${_trials.length}/${_schedule.length}'),
            leading: IconButton(icon: const Icon(Icons.close), onPressed: () => _finish('退出')),
          ),
          body: LayoutBuilder(
            builder: (context, constraints) {
              return Stack(
                key: _playAreaKey,
                children: [
                  if (_phase == _MotorPhase.fixation)
                    const Center(child: Text('+', style: TextStyle(color: Colors.white54, fontSize: 56))),
                  if (_phase == _MotorPhase.stimulus && spec != null) ...[
                    Positioned(
                      left: spec.homeNormX * constraints.maxWidth - 12,
                      top: spec.homeNormY * constraints.maxHeight - 12,
                      child: Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: Colors.amber.shade700,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white54),
                        ),
                      ),
                    ),
                    Positioned(
                      left: spec.targetNormX * constraints.maxWidth - spec.targetDiameterDp / 2,
                      top: spec.targetNormY * constraints.maxHeight - spec.targetDiameterDp / 2,
                      child: Container(
                        width: spec.targetDiameterDp,
                        height: spec.targetDiameterDp,
                        decoration: const BoxDecoration(color: Colors.cyan, shape: BoxShape.circle),
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
