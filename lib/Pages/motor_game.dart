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
import '../Widget/paradigm_participant_report.dart';
import '../Controller/motor_behavior_controller.dart';
import '../States/global_state.dart';
import 'motor_task_config.dart';

export 'motor_task_config.dart'
    show MotorTaskConfig, MotorPresets, MotorParadigmMode, MotorDifficultyScheduleMode;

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
      appBar: AppBar(title: const Text('运动筛查 Motor 配置')),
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
              title: const Text('筛查流程', style: TextStyle(fontWeight: FontWeight.bold)),
              initiallyExpanded: true,
              children: [
                RadioListTile<MotorParadigmMode>(
                  title: const Text('CANTAB 运动筛查（默认）'),
                  subtitle: const Text('随机位置十字目标，测反应时与触控误差，无认知负荷'),
                  value: MotorParadigmMode.screening,
                  groupValue: _config.paradigmMode,
                  onChanged: (v) => setState(() {
                    if (v != null) {
                      _config.paradigmMode = v;
                      _config.useCantabFittsGrid = false;
                      _config.presetLabel = '';
                    }
                  }),
                ),
                if (_config.isScreening) ...[
                  paradigmConfigIntSlider(
                    label: '正式试次 / Block',
                    value: _config.formalTrialsPerBlock,
                    min: 8,
                    max: 20,
                    onChanged: (v) => setState(() {
                      _config.formalTrialsPerBlock = v;
                      _config.presetLabel = '';
                    }),
                  ),
                  paradigmConfigIntSlider(
                    label: '十字目标大小 (dp)',
                    value: _config.targetDiameterDp.round(),
                    min: 40,
                    max: 80,
                    onChanged: (v) => setState(() {
                      _config.targetDiameterDp = v.toDouble();
                      _config.presetLabel = '';
                    }),
                  ),
                ],
                RadioListTile<MotorParadigmMode>(
                  title: const Text('Fitts 进阶（研究用）'),
                  subtitle: const Text('起点→远端目标，大小×距离组合；非标准筛查'),
                  value: MotorParadigmMode.fitts,
                  groupValue: _config.paradigmMode,
                  onChanged: (v) => setState(() {
                    if (v != null) {
                      _config.paradigmMode = v;
                      _config.useCantabFittsGrid = true;
                      _config.presetLabel = '';
                    }
                  }),
                ),
                if (_config.paradigmMode == MotorParadigmMode.fitts && _config.useCantabFittsGrid)
                  paradigmConfigIntSlider(
                    label: '每组合重复',
                    value: _config.repsPerCombo,
                    min: 1,
                    max: 8,
                    onChanged: (v) => setState(() {
                      _config.repsPerCombo = v;
                      _config.presetLabel = '';
                    }),
                  ),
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
    final screening = config.isScreening;
    return ParadigmTutorialPage(
      title: '运动筛查',
      subtitle: screening
          ? '纯刺激-反应：看到十字就点中心，用于感觉运动基线校准。'
          : '进阶 Fitts：从下方起点快速戳中远处目标圆。',
      steps: [
        if (screening) ...[
          '屏幕上会随机出现彩色「+」十字（可能轻微闪烁）。',
          '请用优势手（食指）尽快、尽量准确地点击十字正中心。',
          '点完后十字消失，稍后在另一随机位置再次出现。',
          '共约 ${config.formalTrialsPerBlock} 次正式试次，无记忆或判断要求。',
        ] else ...[
          '先看「+」。',
          '下方黄色圆为起点，远处青色圆为目标；请尽快点击目标圆心。',
        ],
        if (!screening) ParadigmTutorialCopy.respondWithin(config.responseWindowMs),
        ParadigmTutorialCopy.practiceThenFormal(
          enablePractice: config.enablePractice,
          practiceCount: config.practiceTrials,
          formalCount: config.formalTrialCount,
        ),
      ],
      tip: screening ? '这是后续认知任务前的操作校准，请放松、自然点击。' : '尽量一次点准圆心。',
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

class _MotorGameEngineState extends State<MotorGameEngine> with SingleTickerProviderStateMixin {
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
  late final AnimationController _blinkCtrl;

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
      'paradigmMode': widget.config.paradigmMode.name,
      'presetLabel': widget.config.presetLabel,
      'scheduleSummary': widget.config.scheduleSummary,
      'formalTrialCount': widget.config.formalTrialCount,
    };
    _blinkCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 500))
      ..repeat(reverse: true);
    WidgetsBinding.instance.addPostFrameCallback((_) => _nextTrial());
  }

  @override
  void dispose() {
    _active = false;
    _timer?.cancel();
    _blinkCtrl.dispose();
    super.dispose();
  }

  bool get _isScreening => widget.config.isScreening;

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
      isHit = _isScreening ? true : distancePx <= r;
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
      paradigmFamily: _isScreening ? 'CANTAB_MOTOR_SCREENING' : 'CANTAB_MOTOR_FITTS',
    ));
    if (!spec.isPractice) _lastBlock = spec.blockIndex;
    final fb = spec.isPractice ? widget.config.practiceShowFeedback : widget.config.formalShowFeedback;
    if (fb) {
      if (miss) {
        EasyLoading.showToast('超时');
      } else if (_isScreening) {
        EasyLoading.showToast('${rt ?? 0} ms · 偏差 ${distancePx?.toStringAsFixed(0) ?? "?"} px');
      } else if (isHit) {
        EasyLoading.showToast('命中 ${rt ?? 0} ms');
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
      meanSpatialErrorPx: MotorBehaviorController.meanSpatialErrorPx(_trials),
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
      final nav = Navigator.of(context);
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => ParadigmParticipantReportPage(
            taskTitle: widget.config.isScreening ? '运动筛查 Motor' : '运动控制 Motor',
            domainLine: widget.config.isScreening
                ? 'CANTAB 感觉运动基线：确认看清屏幕、理解点击指令，供后续认知任务对照'
                : 'Fitts 式指向精度（进阶模式，非标准筛查）',
            endReason: reason,
            accentStart: const Color(0xFF14B8A6),
            accentEnd: const Color(0xFF0F766E),
            heroLabel: report.rtMeanMs != null ? '平均反应时' : null,
            heroValue: report.rtMeanMs != null ? '${report.rtMeanMs!.toStringAsFixed(0)} ms' : null,
            heroHint: report.rtMeanMs != null
                ? ParadigmParticipantReportPage.rtEncouragement(report.rtMeanMs!)
                : null,
            summaryMetrics: [
              ParadigmReportMetric(label: '完成试次', value: '${report.totalTrials}', icon: Icons.gps_fixed),
              if (report.meanSpatialErrorPx != null)
                ParadigmReportMetric(
                  label: '平均空间误差',
                  value: '${report.meanSpatialErrorPx!.toStringAsFixed(1)} px',
                  hint: '触控点与目标中心的距离，越小越准',
                  icon: Icons.center_focus_strong,
                ),
              if (!widget.config.isScreening && report.hitRate != null)
                ParadigmReportMetric(
                  label: '圆内命中率',
                  value: '${(report.hitRate! * 100).toStringAsFixed(0)}%',
                  icon: Icons.my_location,
                ),
            ],
            insightLines: widget.config.isScreening
                ? const [
                    '本任务无认知负荷，仅测量视觉-运动速度与手眼协调。',
                    '数据用于排除后续测验中因视力、震颤等造成的纯操作困难。',
                  ]
                : const [
                    '快速准确指向目标反映手眼协调与运动执行效率。',
                  ],
            onDone: () => nav.pop(),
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
            title: Text(
              '${_isScreening ? "运动筛查" : "Motor"} · ${_trials.length}/${_schedule.length}',
            ),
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
                    if (!_isScreening)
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
                      width: spec.targetDiameterDp,
                      height: spec.targetDiameterDp,
                      child: _isScreening
                          ? FadeTransition(
                              opacity: Tween(begin: 0.55, end: 1.0).animate(_blinkCtrl),
                              child: Center(
                                child: Icon(
                                  Icons.add,
                                  size: spec.targetDiameterDp * 0.72,
                                  color: Colors.amber.shade400,
                                  weight: 700,
                                ),
                              ),
                            )
                          : Container(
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
