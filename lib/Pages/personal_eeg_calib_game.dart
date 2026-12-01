import 'dart:async';

import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:cognitive_psychological_assessment_system/Pages/personal_eeg_calib_task_config.dart';

import '../Colors/app_style.dart';
import '../Common/Utils/paradigm_eeg_session_tracker.dart';
import '../Common/Utils/paradigm_game_helpers.dart';
import '../Common/Utils/paradigm_tutorial_start.dart';
import '../Common/Utils/device_session_prefs.dart';
import '../Common/Utils/personal_calib_audio.dart';
import '../Common/Utils/record_manager.dart';
import '../Controller/personal_eeg_calib_behavior_controller.dart';
import '../States/global_state.dart';
import '../States/combo_assessment_manager.dart';
import '../Widget/personal_eeg_calib_animations.dart';
import '../Widget/lead_off_checkpoint_card.dart';
import '../Common/Utils/lead_off_measurement_service.dart';
import '../Widget/paradigm_tutorial_page.dart';
export 'package:cognitive_psychological_assessment_system/Pages/personal_eeg_calib_task_config.dart';

/// 脑电校准（180 秒个体化诱发协议）
class PersonalEegCalibPage extends StatelessWidget {
  const PersonalEegCalibPage({super.key});

  @override
  Widget build(BuildContext context) => const PersonalEegCalibConfigView();
}

class PersonalEegCalibConfigView extends StatelessWidget {
  const PersonalEegCalibConfigView({super.key});

  Future<void> _start(BuildContext context) async {
    if (await DeviceSessionPrefs.validateReadyOrToast() != null) return;
    if (!await RecordManager.instance.safeStartRecord()) {
      EasyLoading.showToast('录制启动失败，请重试');
      return;
    }
    if (!context.mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PersonalEegCalibGameEngine(
          config: PersonalCalibTaskConfig(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final fromSetting = context.watch<GlobalState>().fromSetting;
    return Scaffold(
      appBar: AppBar(title: const Text(kPersonalCalibDisplayTitle)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: AppStyle.cardDecoration,
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.tune, color: Color(0xFF5E35B1)),
                      SizedBox(width: 12),
                      Text(
                        kPersonalCalibDisplayTitle,
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  SizedBox(height: 12),
                  Text(
                    '固定 180 秒自动流程：睁眼/闭眼、眨眼、眼动、面部与头动等。\n\n'
                    '请 iPad 横屏固定支架，全程无需触屏，按语音与动画提示完成即可。',
                    style: TextStyle(color: AppStyle.textSub, height: 1.5),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed:
                    fromSetting ? () => context.pop() : () => _start(context),
                child: Text(fromSetting ? '返回' : '开始校准'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 综合评估中的固定说明页。设备检查、视频/EEG 开录与其他范式走同一条链路。
class PersonalEegCalibTutorialView extends StatefulWidget {
  const PersonalEegCalibTutorialView({
    super.key,
    this.isInComboMode = false,
    this.enableInitialLeadOff = false,
    this.onCompleted,
  });

  final bool isInComboMode;
  final bool enableInitialLeadOff;
  final void Function(Map<String, dynamic> data)? onCompleted;

  @override
  State<PersonalEegCalibTutorialView> createState() =>
      _PersonalEegCalibTutorialViewState();
}

class _PersonalEegCalibTutorialViewState
    extends State<PersonalEegCalibTutorialView> {
  LeadOffMeasurementResult? _leadOffResult;

  Future<void> _start(BuildContext context) async {
    await startParadigmFromTutorial(
      context,
      gamePage: PersonalEegCalibGameEngine(
        config: PersonalCalibTaskConfig(),
        isInComboMode: widget.isInComboMode,
        onCompleted: widget.onCompleted,
      ),
      // 本页已用 pre_calibration 卡关；勿再按 interleaved_* 重测一遍。
      skipLeadOffGate: widget.enableInitialLeadOff,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ParadigmTutorialPage(
      automaticallyImplyLeading: !widget.isInComboMode,
      startButtonLabel: widget.isInComboMode ? '开始180秒脑电校准' : '开始校准',
      startEnabled: !widget.enableInitialLeadOff ||
          (_leadOffResult?.canContinue ?? false),
      disabledHint: widget.enableInitialLeadOff
          ? (_leadOffResult == null ? '请等待首次阻抗检测完成' : '阻抗未达到继续条件，请检查电极后重新检测')
          : null,
      // 首次 LeadOff 已在 extra 中挂载，避免与说明页 interleaved 重复跑两次。
      enableBackgroundLeadOff: false,
      title: '先做一次个体化脑电校准',
      subtitle: widget.enableInitialLeadOff
          ? '请一边阅读下面的180秒流程，一边等待后台阻抗检测；不会额外占用检测时间。'
          : '全程约 180 秒，不需要触摸屏幕；请只跟随语音和动画。',
      steps: const [
        '平板横屏固定，坐直并看向屏幕中央，双手自然放好。',
        '依次完成睁眼、闭眼、眨眼、眼动、面部动作和缓慢头动。',
        '“先看示范”时暂时不做；出现蓝色“现在跟着做”后再同步动作。',
        '动作宜轻、慢、可重复；轻咬牙阶段如有不适，保持放松即可。',
        '脑电、已启用的陀螺仪和允许使用的前置摄像头会与阶段事件一并记录。',
      ],
      extra: widget.enableInitialLeadOff
          ? LeadOffCheckpointCard(
              checkpointId: 'pre_calibration',
              checkpointLabel: '180秒脑电校准前',
              overlapContext: 'calibration_instruction',
              beforeItemIndex: 0,
              beforeParadigmCode: 'EEG_PERSONAL_CALIB',
              onChanged: (result) {
                if (mounted) setState(() => _leadOffResult = result);
              },
            )
          : null,
      tip: '整个流程会自动切换阶段。若动作做错，不要补做，继续跟随当前提示。',
      onStart: _start,
    );
  }
}

class PersonalEegCalibGameEngine extends StatefulWidget {
  final PersonalCalibTaskConfig config;
  final bool isInComboMode;
  final void Function(Map<String, dynamic> data)? onCompleted;

  const PersonalEegCalibGameEngine({
    super.key,
    required this.config,
    this.isInComboMode = false,
    this.onCompleted,
  });

  @override
  State<PersonalEegCalibGameEngine> createState() =>
      _PersonalEegCalibGameEngineState();
}

class _PersonalEegCalibGameEngineState
    extends State<PersonalEegCalibGameEngine> {
  static const _bg = Color(0xFFF8FAFC);

  final _ctrl = PersonalEegCalibBehaviorController();
  final _events = <PersonalCalibEvent>[];
  final _phaseResults = <PersonalCalibPhaseResult>[];

  late final DateTime _sessionStart;
  late final String _sessionId;
  late final Map<String, dynamic> _sessionMeta;
  double _frameMs = 16.67;

  Timer? _timer;
  final Stopwatch _protocolClock = Stopwatch();
  int _elapsedMs = 0;
  bool _active = true;
  String? _currentPhaseId;
  bool _eyesClosedEndPlayed = false;
  String? _lastCueEventKey;
  PersonalCalibPhaseResult? _buildingPhase;

  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _sessionStart = DateTime.now();
    final combo = ComboAssessmentManager();
    // 子任务保留自己的 sessionId；整套电池另用 comboSessionId 聚合。
    _sessionId = 'personal_calib_${_sessionStart.millisecondsSinceEpoch}';
    _frameMs = ParadigmGameHelpers.detectFrameCompensationMs();
    _sessionMeta = {
      'paradigm': kPersonalCalibParadigmName,
      'protocolId': kPersonalCalibProtocolId,
      'paradigmVersion': kPersonalCalibParadigmVersion,
      'schemaVersion': PersonalEegCalibBehaviorController.schemaVersion,
      'montageId': kPersonalCalibMontageId,
      'orientation': PersonalCalibTaskConfig.orientation,
      'viewingDistanceCmTarget':
          PersonalCalibTaskConfig.viewingDistanceCmTarget,
      'taskConfig': widget.config.toJson(),
      'cameraEnabled': RecordManager.instance.videoActiveThisSession,
      'imuEnabled': false,
      'selectedDeviceIds': <String>[],
      'gyroDeviceIds': <String>[],
      'comboProtocolId': combo.currentProtocolId,
      'comboProtocolName': combo.currentProtocolName,
      'comboSessionId': combo.currentSessionId,
      'recordIdAtStart': GlobalStates.instance.currentRecord?.id,
    };
    ParadigmEegSessionTracker.instance.startSession(
      paradigmName: kPersonalCalibParadigmName,
      sessionId: _sessionId,
      totalBlocks: 1,
      guineaPigId: GuineaPigCtl.instance.getCurrentGuineaPig().data?.id,
    );
    PersonalCalibAudio.instance.preloadAll(widget.config);
    _loadCaptureMeta();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _log('session', 'session_start', 0);
      _protocolClock.start();
      _timer = Timer.periodic(const Duration(milliseconds: 50), _tick);
    });
  }

  Future<void> _loadCaptureMeta() async {
    final prefs = await DeviceSessionPrefs.load();
    final devices = List<String>.from(prefs['deviceIds'] as List);
    final gyros = List<String>.from(prefs['gyroDeviceIds'] as List);
    _sessionMeta['selectedDeviceIds'] = devices;
    _sessionMeta['gyroDeviceIds'] = gyros;
    _sessionMeta['imuEnabled'] = gyros.isNotEmpty;
  }

  @override
  void dispose() {
    _active = false;
    _timer?.cancel();
    _protocolClock.stop();
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  int _epoch([DateTime? t]) =>
      ParadigmGameHelpers.compensatedEpoch(t ?? DateTime.now(), _frameMs) -
      ParadigmGameHelpers.compensatedEpoch(_sessionStart, _frameMs);

  void _log(String phase, String event, int scheduledOffsetMs,
      {int? rep, Map<String, dynamic>? meta}) {
    _events.add(PersonalCalibEvent(
      phase: phase,
      event: event,
      onsetMs: _epoch(),
      scheduledOffsetMs: scheduledOffsetMs,
      repetitionIndex: rep,
      meta: meta,
    ));
  }

  PersonalCalibPhaseSpec? _phaseAt(int ms) {
    for (final p in widget.config.phases) {
      if (ms >= p.startMs && ms < p.endMs) return p;
    }
    return null;
  }

  void _tick(Timer t) {
    if (!_active || !mounted) {
      t.cancel();
      return;
    }
    // 使用单调时钟而不是 Timer tick 累加，避免掉帧/系统调度把180秒拉长。
    _elapsedMs = _protocolClock.elapsedMilliseconds;
    if (_elapsedMs >= PersonalCalibTaskConfig.totalDurationMs) {
      t.cancel();
      _finish();
      return;
    }
    final spec = _phaseAt(_elapsedMs);
    if (spec == null) return;

    if (_currentPhaseId != spec.id) {
      _onPhaseEnter(spec);
    }

    _handleCueMarker(spec);
    _handlePhaseSideEffects(spec);
    setState(() {});
  }

  void _onPhaseEnter(PersonalCalibPhaseSpec spec) {
    _finalizeBuildingPhase();
    _currentPhaseId = spec.id;
    _eyesClosedEndPlayed = false;
    _lastCueEventKey = null;
    _buildingPhase = PersonalCalibPhaseResult(
      phaseId: spec.id,
      label: spec.label,
      instructionOnsetMs: _epoch(),
      repetitionsExpected: _repsExpected(spec),
    );
    _log(spec.id, 'phase_instruction_onset', spec.startMs);
    if (spec.audioKey != null) {
      PersonalCalibAudio.instance.play(spec.audioKey!).then((started) {
        if (started != null) {
          _log(spec.id, 'audio_onset', spec.startMs,
              meta: {'key': spec.audioKey});
        }
      });
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _log(spec.id, 'animation_onset', spec.startMs);
    });
    if (spec.demoMs > 0 || spec.instructionMs > 0) {
      final actionAt = spec.startMs + spec.instructionMs + spec.demoMs;
      Future.delayed(
        Duration(milliseconds: actionAt - _elapsedMs),
        () {
          if (!_active || _currentPhaseId != spec.id) return;
          _log(spec.id, 'phase_action_onset', actionAt);
          _buildingPhase = PersonalCalibPhaseResult(
            phaseId: spec.id,
            label: spec.label,
            instructionOnsetMs: _buildingPhase?.instructionOnsetMs,
            instructionEndMs: _epoch(),
            actionOnsetMs: _epoch(),
            repetitionsExpected: _repsExpected(spec),
          );
        },
      );
    }
  }

  void _finalizeBuildingPhase() {
    final building = _buildingPhase;
    if (building == null) return;
    _phaseResults.add(PersonalCalibPhaseResult(
      phaseId: building.phaseId,
      label: building.label,
      instructionOnsetMs: building.instructionOnsetMs,
      instructionEndMs: building.instructionEndMs,
      actionOnsetMs: building.actionOnsetMs,
      actionEndMs: building.actionOnsetMs == null ? null : _epoch(),
      repetitionsExpected: building.repetitionsExpected,
      events: List<PersonalCalibEvent>.from(
        _events.where((event) => event.phase == building.phaseId),
      ),
    ));
    _buildingPhase = null;
  }

  void _handleCueMarker(PersonalCalibPhaseSpec spec) {
    final localMs = _elapsedMs - spec.startMs;
    final cue = PersonalCalibCueState.forPhase(spec, localMs);
    final key = cue.eventKey;
    if (key == null || key == _lastCueEventKey) return;
    _lastCueEventKey = key;
    _log(
      spec.id,
      cue.eventName!,
      spec.startMs + cue.scheduledLocalMs,
      rep: cue.repetitionIndex,
      meta: {
        'cue': cue.label,
        'cueMode': cue.mode.name,
        if (cue.direction != null) 'direction': cue.direction,
      },
    );
  }

  int? _repsExpected(PersonalCalibPhaseSpec spec) {
    switch (spec.kind) {
      case PersonalCalibPhaseKind.blink:
        return 5;
      case PersonalCalibPhaseKind.browRaise:
      case PersonalCalibPhaseKind.frown:
      case PersonalCalibPhaseKind.jawClench:
        return 3;
      default:
        return null;
    }
  }

  void _handlePhaseSideEffects(PersonalCalibPhaseSpec spec) {
    if (spec.kind == PersonalCalibPhaseKind.eyesClosed &&
        !_eyesClosedEndPlayed) {
      final local = _elapsedMs - spec.startMs;
      final closedEndAt = spec.durationMs - 2000;
      if (local >= closedEndAt) {
        _eyesClosedEndPlayed = true;
        PersonalCalibAudio.instance.play('eyes_closed_end').then((s) {
          if (s != null) {
            _log(spec.id, 'audio_onset', spec.endMs - 2000,
                meta: {'key': 'eyes_closed_end'});
          }
        });
      }
    }
  }

  Future<void> _finish() async {
    if (!_active) return;
    _active = false;
    _protocolClock.stop();
    _log('session', 'session_end', PersonalCalibTaskConfig.totalDurationMs);
    _finalizeBuildingPhase();
    EasyLoading.show(status: '保存校准数据…');
    try {
      await ParadigmEegSessionTracker.instance.recordBlockEndAndWriteManifest(
        blockIndex: 0,
      );
    } catch (_) {}
    final folder = GlobalStates.instance.currentRecord?.storagePath;
    final eegSessionMeta =
        ParadigmEegSessionTracker.instance.buildTrialsDataMetaExtension();

    final report = PersonalCalibReportData(
      recordId: GlobalStates.instance.currentRecord?.id ?? '',
      guineaPigId: GuineaPigCtl.instance.getCurrentGuineaPig().data?.id,
      sessionId: _sessionId,
      startTime: _sessionStart.millisecondsSinceEpoch,
      endTime: DateTime.now().millisecondsSinceEpoch,
      sessionMeta: _sessionMeta,
      phases: _phaseResults,
      allEvents: _events,
    );

    final localId = await _ctrl.saveToLocal(report);
    ParadigmEegSessionTracker.instance.setBehavioralRecordId(localId);
    final name =
        GuineaPigCtl.instance.getCurrentGuineaPig().data?.name ?? 'anon';
    if (folder != null && folder.isNotEmpty) {
      try {
        await ParadigmEegSessionTracker.instance.writeSessionManifestTo(folder);
      } catch (_) {}
      await _ctrl.saveToRecordingFolder(
        report,
        folder,
        name,
        eegSessionMeta: eegSessionMeta,
      );
    }
    await RecordManager.instance.safeStopRecord();
    await _ctrl.uploadToCloud(localId, eegSessionMeta: eegSessionMeta);
    ParadigmEegSessionTracker.instance.clear();
    EasyLoading.dismiss();
    if (!mounted) return;
    if (widget.isInComboMode && widget.onCompleted != null) {
      final cb = widget.onCompleted!;
      final data = <String, dynamic>{
        'paradigmId': 'personal_eeg_calib',
        'name': kPersonalCalibDisplayTitle,
        'durationMs': PersonalCalibTaskConfig.totalDurationMs,
        'eventCount': _events.length,
        'phaseCount': _phaseResults.length,
        'sessionId': _sessionId,
        'localRecordId': localId,
        'eegBlockManifests': eegSessionMeta['eegBlockManifests'],
        'cameraEnabled': _sessionMeta['cameraEnabled'],
        'imuEnabled': _sessionMeta['imuEnabled'],
        'gyroDeviceIds': _sessionMeta['gyroDeviceIds'],
        'metrics': {
          '时长': '180 s',
          '阶段数': '${_phaseResults.length}',
          '事件数': '${_events.length}',
        },
      };
      Navigator.of(context).pop();
      cb(data);
      return;
    }
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('校准完成'),
        content: Text('共 ${_events.length} 条事件标记\n本地记录 ID: $localId'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pop(context);
            },
            child: const Text('返回'),
          ),
        ],
      ),
    );
  }

  Future<void> _abort() async {
    if (!_active) return;
    _active = false;
    _protocolClock.stop();
    _timer?.cancel();
    _log('session', 'session_abort', _elapsedMs);
    _finalizeBuildingPhase();
    EasyLoading.show(status: '中止并保存…');
    final report = PersonalCalibReportData(
      recordId: GlobalStates.instance.currentRecord?.id ?? '',
      guineaPigId: GuineaPigCtl.instance.getCurrentGuineaPig().data?.id,
      sessionId: _sessionId,
      startTime: _sessionStart.millisecondsSinceEpoch,
      endTime: DateTime.now().millisecondsSinceEpoch,
      sessionMeta: {..._sessionMeta, 'abortedAtMs': _elapsedMs},
      phases: _phaseResults,
      allEvents: _events,
      aborted: true,
    );
    final localId = await _ctrl.saveToLocal(report);
    final folder = GlobalStates.instance.currentRecord?.storagePath;
    final name =
        GuineaPigCtl.instance.getCurrentGuineaPig().data?.name ?? 'anon';
    if (folder != null && folder.isNotEmpty) {
      await _ctrl.saveToRecordingFolder(report, folder, name);
    }
    await RecordManager.instance.safeStopRecord();
    await _ctrl.uploadToCloud(localId);
    ParadigmEegSessionTracker.instance.clear();
    EasyLoading.dismiss();
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final spec = _phaseAt(_elapsedMs);
    final progress = _elapsedMs / PersonalCalibTaskConfig.totalDurationMs;
    final localMs = spec == null ? 0 : _elapsedMs - spec.startMs;
    final inInstr = spec != null && localMs < spec.instructionMs;
    final inDemo = spec != null &&
        localMs >= spec.instructionMs &&
        localMs < spec.instructionMs + spec.demoMs;
    final inAction =
        spec != null && localMs >= spec.instructionMs + spec.demoMs;
    final cue =
        spec == null ? null : PersonalCalibCueState.forPhase(spec, localMs);
    final phaseRemainingSec = spec == null
        ? 0
        : ((spec.durationMs - localMs).clamp(0, spec.durationMs) / 1000).ceil();

    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) {
        if (!didPop) _abort();
      },
      child: Scaffold(
        backgroundColor: spec?.kind == PersonalCalibPhaseKind.eyesClosed
            ? Colors.black
            : _bg,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: Row(
                  children: [
                    Text(
                      spec?.label ?? '…',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: spec?.kind == PersonalCalibPhaseKind.eyesClosed
                            ? Colors.white70
                            : AppStyle.textMain,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '本阶段 ${phaseRemainingSec}s  ·  '
                      '${(_elapsedMs / 1000).toStringAsFixed(0)} / 180 s',
                      style: TextStyle(
                        color: spec?.kind == PersonalCalibPhaseKind.eyesClosed
                            ? Colors.white54
                            : AppStyle.textSub,
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.close,
                          color: spec?.kind == PersonalCalibPhaseKind.eyesClosed
                              ? Colors.white54
                              : null),
                      onPressed: _abort,
                    ),
                  ],
                ),
              ),
              LinearProgressIndicator(value: progress.clamp(0, 1)),
              if (spec != null &&
                  cue != null &&
                  (spec.kind != PersonalCalibPhaseKind.eyesClosed || inInstr))
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 12),
                    decoration: BoxDecoration(
                      color: _cueColor(cue.mode).withOpacity(0.12),
                      border: Border.all(
                        color: _cueColor(cue.mode).withOpacity(0.45),
                      ),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(_cueIcon(cue.mode),
                            color: _cueColor(cue.mode), size: 24),
                        const SizedBox(width: 10),
                        Text(
                          cue.label,
                          style: TextStyle(
                            color:
                                spec.kind == PersonalCalibPhaseKind.eyesClosed
                                    ? Colors.white
                                    : AppStyle.textMain,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (cue.counterText.isNotEmpty) ...[
                          const SizedBox(width: 14),
                          Text(
                            cue.counterText,
                            style: TextStyle(
                              color: _cueColor(cue.mode),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              if (spec != null &&
                  spec.kind != PersonalCalibPhaseKind.eyesClosed &&
                  spec.subtitle.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    spec.subtitle,
                    textAlign: TextAlign.center,
                    style:
                        const TextStyle(color: AppStyle.textSub, fontSize: 15),
                  ),
                ),
              Expanded(
                child: spec == null
                    ? const SizedBox.shrink()
                    : PersonalCalibPhaseCanvas(
                        spec: spec,
                        localMs: localMs,
                        inDemo: inDemo,
                        inAction: inAction,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _cueColor(PersonalCalibCueMode mode) {
    switch (mode) {
      case PersonalCalibCueMode.instruction:
        return const Color(0xFF64748B);
      case PersonalCalibCueMode.demo:
        return const Color(0xFFD97706);
      case PersonalCalibCueMode.act:
        return const Color(0xFF2563EB);
      case PersonalCalibCueMode.relax:
      case PersonalCalibCueMode.hold:
      case PersonalCalibCueMode.complete:
        return const Color(0xFF16A34A);
    }
  }

  IconData _cueIcon(PersonalCalibCueMode mode) {
    switch (mode) {
      case PersonalCalibCueMode.instruction:
        return Icons.volume_up_outlined;
      case PersonalCalibCueMode.demo:
        return Icons.visibility_outlined;
      case PersonalCalibCueMode.act:
        return Icons.play_circle_fill;
      case PersonalCalibCueMode.relax:
        return Icons.self_improvement;
      case PersonalCalibCueMode.hold:
        return Icons.pause_circle_filled;
      case PersonalCalibCueMode.complete:
        return Icons.check_circle;
    }
  }
}
