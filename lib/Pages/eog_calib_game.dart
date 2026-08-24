import 'dart:async';
import 'dart:math' as math;

import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../Colors/app_style.dart';
import '../Common/Utils/paradigm_eeg_session_tracker.dart';
import '../Common/Utils/paradigm_game_helpers.dart';
import '../Common/Utils/record_manager.dart';
import '../Controller/eog_calib_behavior_controller.dart';
import '../States/global_state.dart';
import 'eog_calib_task_config.dart';

export 'eog_calib_task_config.dart';

/// 眼电校准入口（配置页 → 引擎）。暂不进入正式报告页。
class EogCalibPage extends StatelessWidget {
  const EogCalibPage({super.key});
  @override
  Widget build(BuildContext context) => const EogCalibConfigView();
}

class EogCalibConfigView extends StatelessWidget {
  const EogCalibConfigView({super.key});

  Future<void> _start(BuildContext context) async {
    final p = await GlobalState.getInstance()
        .loadGameParams('common_params_deviceId', {'deviceId': ''});
    final deviceId = p['deviceId'] as String? ?? '';
    if (deviceId.isEmpty) {
      EasyLoading.showToast('请先在设置中添加脑电设备');
      return;
    }
    if (!GlobalState.getInstance().isDeviceConnected(deviceId)) {
      EasyLoading.showToast('请先连接脑电设备');
      return;
    }
    if (!await RecordManager.instance.safeStartRecord()) {
      EasyLoading.showToast('录制启动失败，请重试');
      return;
    }
    if (!context.mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EogCalibGameEngine(config: EogCalibTaskConfig()),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final fromSetting = context.watch<GlobalState>().fromSetting;
    return Scaffold(
      appBar: AppBar(title: const Text('眼电校准')),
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
                  Text('眼电与注视校准',
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  SizedBox(height: 8),
                  Text(
                    '约 1 分钟：闭眼静息 → 睁眼中央注视 → 主动眨眼三次 → '
                    '四角数字（手指按住中心，点击数字）→ 回忆核对。'
                    '核对错误则仅重做四角段。暂不生成正式报告。',
                    style: TextStyle(color: AppStyle.textSub, height: 1.45),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: AppStyle.cardDecoration,
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('流程', style: TextStyle(fontWeight: FontWeight.bold)),
                  SizedBox(height: 8),
                  Text(
                    '1. 闭眼默数约 8 秒（允许 6–14 秒，睁眼后点继续）\n'
                    '2. 睁眼注视中央十字 8 秒\n'
                    '3. 注视中央并用力眨眼 3 次（每眨一次点一下屏）\n'
                    '4. 仅第1个数字需按中央触发；之后角到角直接点，共 5 次\n'
                    '5. 输入刚才看到的 5 个数字；错误则重做第 4 步',
                    style: TextStyle(color: AppStyle.textSub, height: 1.5),
                  ),
                  Divider(height: 24),
                  Text('EEG 标记（节选）',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  SizedBox(height: 8),
                  Text(
                    'session_start → eyes_closed_* → eyes_open_* → '
                    'blink_* → corner_digit_* / corner_click_* → '
                    'verify_* → session_end\n'
                    '完整列表写入 phase_markers 与各 segment。',
                    style: TextStyle(
                        color: AppStyle.textSub,
                        height: 1.45,
                        fontFamily: 'monospace',
                        fontSize: 12),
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

enum _EogPhase {
  overview,
  eyesClosedPrep,
  eyesClosed,
  eyesOpenPrep,
  eyesOpen,
  blinkPrep,
  blink,
  cornerPrep,
  corner,
  verify,
  done,
}

class EogCalibGameEngine extends StatefulWidget {
  final EogCalibTaskConfig config;
  const EogCalibGameEngine({super.key, required this.config});

  @override
  State<EogCalibGameEngine> createState() => _EogCalibGameEngineState();
}

class _EogCalibGameEngineState extends State<EogCalibGameEngine> {
  static const _ink = Color(0xFF111827);
  static const _accent = Color(0xFF64748B);

  final _ctrl = EogCalibBehaviorController();
  final _allMarkers = <EogCalibPhaseMarker>[];
  final _segments = <EogCalibSegmentData>[];
  final _segmentMarkerBuffer = <EogCalibPhaseMarker>[];

  late final DateTime _sessionStart;
  late final Map<String, dynamic> _sessionMeta;
  double _frameMs = 16.67;
  bool _active = true;
  _EogPhase _phase = _EogPhase.overview;

  Timer? _timer;
  DateTime? _phaseOnset;
  int _elapsedMs = 0;
  int _blinkTaps = 0;
  bool _centerHeld = false;

  EogCalibSequence? _sequence;
  int _digitIndex = 0;
  int _cornerAttempt = 0;
  DateTime? _digitOnset;
  bool _digitVisible = false;
  bool _releaseRtLogged = false;
  int? _releaseRtMs;
  final List<Map<String, dynamic>> _cornerAttempts = [];
  List<int> _verifyDigits = [];
  String? _verifyError;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _sessionStart = DateTime.now();
    _frameMs = ParadigmGameHelpers.detectFrameCompensationMs();
    _sessionMeta = {
      'paradigmName': kEogCalibParadigmName,
      'protocolId': kEogCalibProtocolId,
      'paradigmVersion': kEogCalibParadigmVersion,
      'schemaVersion': EogCalibBehaviorController.schemaVersion,
      'taskConfig': widget.config.toJson(),
      'hasFormalReport': false,
    };
    ParadigmEegSessionTracker.instance.startSession(
      paradigmName: kEogCalibParadigmName,
      sessionId: _sessionStart.millisecondsSinceEpoch.toString(),
      totalBlocks: 1,
      guineaPigId: GuineaPigCtl.instance.getCurrentGuineaPig().data?.id,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _mark('session_start');
      _mark('overview_onset');
      setState(() => _phase = _EogPhase.overview);
    });
  }

  @override
  void dispose() {
    _active = false;
    _timer?.cancel();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  int _epoch([DateTime? t]) =>
      ParadigmGameHelpers.compensatedEpoch(t ?? DateTime.now(), _frameMs);

  void _mark(String phase, {Map<String, dynamic>? meta, DateTime? at}) {
    final m = EogCalibPhaseMarker(
      phase: phase,
      onsetMs: _epoch(at),
      meta: meta,
    );
    _allMarkers.add(m);
    _segmentMarkerBuffer.add(m);
  }

  void _closeSegment(String label, {Map<String, dynamic>? details}) {
    final end = DateTime.now();
    final onset = _phaseOnset;
    final duration = onset == null
        ? 0
        : end.difference(onset).inMilliseconds.clamp(0, 999999);
    _segments.add(EogCalibSegmentData(
      segmentIndex: _segments.length,
      segmentLabel: label,
      onsetMs: onset != null ? _epoch(onset) : null,
      endMs: _epoch(end),
      durationMs: duration,
      details: details ?? const {},
      phaseMarkers: List.from(_segmentMarkerBuffer),
    ));
    _segmentMarkerBuffer.clear();
  }

  void _startTimedTick({required void Function() onTick}) {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (!_active || !mounted) return;
      setState(() => _elapsedMs += 100);
      onTick();
    });
  }

  // —— Phase transitions ——

  void _goEyesClosedPrep() {
    _timer?.cancel();
    _mark('eyes_closed_prep_onset');
    setState(() => _phase = _EogPhase.eyesClosedPrep);
  }

  void _goEyesClosed() {
    _timer?.cancel();
    _phaseOnset = DateTime.now();
    _elapsedMs = 0;
    _segmentMarkerBuffer.clear();
    _mark('eyes_closed_onset', meta: {
      'targetMs': widget.config.eyesClosedTargetMs,
      'minMs': widget.config.eyesClosedMinMs,
      'maxMs': widget.config.eyesClosedMaxMs,
      'selfPaced': true,
    });
    setState(() => _phase = _EogPhase.eyesClosed);
    _startTimedTick(onTick: () {
      if (_elapsedMs >= widget.config.eyesClosedMaxMs) {
        _endEyesClosed(auto: true);
      }
    });
  }

  void _endEyesClosed({required bool auto}) {
    if (_phase != _EogPhase.eyesClosed) return;
    if (!auto && _elapsedMs < widget.config.eyesClosedMinMs) {
      EasyLoading.showToast('请再闭眼一会儿（至少约 6 秒）');
      return;
    }
    _timer?.cancel();
    _mark(auto ? 'eyes_closed_auto_end' : 'eyes_closed_end', meta: {
      'elapsedMs': _elapsedMs,
      'auto': auto,
    });
    _closeSegment('eyes_closed', details: {
      'elapsedMs': _elapsedMs,
      'autoEnded': auto,
      'withinWindow': _elapsedMs >= widget.config.eyesClosedMinMs &&
          _elapsedMs <= widget.config.eyesClosedMaxMs,
    });
    _goEyesOpenPrep();
  }

  void _goEyesOpenPrep() {
    _mark('eyes_open_prep_onset');
    setState(() => _phase = _EogPhase.eyesOpenPrep);
  }

  void _goEyesOpen() {
    _phaseOnset = DateTime.now();
    _elapsedMs = 0;
    _segmentMarkerBuffer.clear();
    _mark('eyes_open_fixation_onset', meta: {
      'durationMs': widget.config.eyesOpenFixationMs,
    });
    setState(() => _phase = _EogPhase.eyesOpen);
    _startTimedTick(onTick: () {
      if (_elapsedMs >= widget.config.eyesOpenFixationMs) {
        _endEyesOpen();
      }
    });
  }

  void _endEyesOpen() {
    if (_phase != _EogPhase.eyesOpen) return;
    _timer?.cancel();
    _mark('eyes_open_fixation_end', meta: {'elapsedMs': _elapsedMs});
    _closeSegment('eyes_open_fixation', details: {'elapsedMs': _elapsedMs});
    _goBlinkPrep();
  }

  void _goBlinkPrep() {
    _mark('blink_prep_onset');
    setState(() {
      _phase = _EogPhase.blinkPrep;
      _blinkTaps = 0;
    });
  }

  void _goBlink() {
    _phaseOnset = DateTime.now();
    _elapsedMs = 0;
    _blinkTaps = 0;
    _segmentMarkerBuffer.clear();
    _mark('blink_phase_onset', meta: {
      'requiredTaps': widget.config.requiredBlinkTaps,
      'targetMs': widget.config.blinkPhaseTargetMs,
      'maxMs': widget.config.blinkPhaseMaxMs,
    });
    setState(() => _phase = _EogPhase.blink);
    _startTimedTick(onTick: () {
      if (_elapsedMs >= widget.config.blinkPhaseMaxMs) {
        _endBlink(timedOut: true);
      }
    });
  }

  void _onBlinkTap() {
    if (_phase != _EogPhase.blink) return;
    if (_blinkTaps >= widget.config.requiredBlinkTaps) return;
    _blinkTaps++;
    _mark('blink_tap', meta: {
      'blinkIndex': _blinkTaps,
      'elapsedMs': _elapsedMs,
    });
    setState(() {});
    if (_blinkTaps >= widget.config.requiredBlinkTaps) {
      _endBlink(timedOut: false);
    }
  }

  void _endBlink({required bool timedOut}) {
    if (_phase != _EogPhase.blink) return;
    _timer?.cancel();
    _mark('blink_phase_end', meta: {
      'blinkTaps': _blinkTaps,
      'elapsedMs': _elapsedMs,
      'timedOut': timedOut,
    });
    _closeSegment('blink', details: {
      'blinkTaps': _blinkTaps,
      'elapsedMs': _elapsedMs,
      'timedOut': timedOut,
      'complete': _blinkTaps >= widget.config.requiredBlinkTaps,
    });
    _goCornerPrep();
  }

  void _goCornerPrep() {
    _mark('corner_prep_onset', meta: {'attempt': _cornerAttempt + 1});
    setState(() => _phase = _EogPhase.cornerPrep);
  }

  void _goCorner() {
    _timer?.cancel();
    _cornerAttempt++;
    final seed =
        (_sessionStart.millisecondsSinceEpoch ^ (_cornerAttempt * 0x9E3779B9)) &
            0x7fffffff;
    _sequence = EogCalibSequence.generate(
      seed: seed,
      count: widget.config.cornerDigitCount,
    );
    _digitIndex = 0;
    _centerHeld = false;
    _digitVisible = false;
    _digitOnset = null;
    _releaseRtLogged = false;
    _releaseRtMs = null;
    _phaseOnset = DateTime.now();
    _elapsedMs = 0;
    _segmentMarkerBuffer.clear();
    _mark('corner_attempt_start', meta: {
      'attempt': _cornerAttempt,
      'sequence': _sequence!.toJson(),
      'rtDefinition':
          'digit0: onset_to_center_lift; digit1+: onset_to_click; only first needs center hold',
    });
    setState(() => _phase = _EogPhase.corner);
  }

  void _onCenterDown() {
    if (_phase != _EogPhase.corner || _sequence == null) return;
    _centerHeld = true;
    _mark('center_hold_down', meta: {
      'attempt': _cornerAttempt,
      'digitIndex': _digitIndex,
      'digitAlreadyVisible': _digitVisible,
    });
    // 仅第 1 个数字：按住中央后才突然出现。
    if (_digitIndex == 0 && !_digitVisible) {
      _revealCurrentDigit(triggeredBy: 'center_hold_down');
    }
    setState(() {});
  }

  void _revealCurrentDigit({required String triggeredBy}) {
    if (_sequence == null || _digitVisible) return;
    _digitOnset = DateTime.now();
    _releaseRtLogged = _digitIndex > 0; // 后续数字不依赖中央抬起
    _releaseRtMs = null;
    _digitVisible = true;
    _mark('corner_digit_onset', meta: {
      'attempt': _cornerAttempt,
      ..._sequence!.steps[_digitIndex].toJson(),
      'triggeredBy': triggeredBy,
      'requiresCenterHold': _digitIndex == 0,
    });
  }

  void _onCenterUp() {
    if (_phase != _EogPhase.corner) return;
    final wasHeld = _centerHeld;
    _centerHeld = false;
    if (!wasHeld) {
      setState(() {});
      return;
    }
    // 主反应时只记第 1 个数字：出现 → 松开中央。
    if (_digitIndex == 0 &&
        _digitVisible &&
        _digitOnset != null &&
        !_releaseRtLogged) {
      final rt =
          DateTime.now().difference(_digitOnset!).inMilliseconds.clamp(0, 999999);
      _releaseRtMs = rt;
      _releaseRtLogged = true;
      _mark('center_hold_up', meta: {
        'attempt': _cornerAttempt,
        'digitIndex': _digitIndex,
        'digit': _sequence?.steps[_digitIndex].digit,
        'slot': _sequence?.steps[_digitIndex].slot.code,
        'rtFromDigitOnsetMs': rt,
        'isPrimaryRt': true,
      });
    } else {
      _mark('center_hold_up', meta: {
        'attempt': _cornerAttempt,
        'digitIndex': _digitIndex,
        'digitVisible': _digitVisible,
        'isPrimaryRt': false,
      });
    }
    setState(() {});
  }

  void _onDigitTap(int index) {
    if (_phase != _EogPhase.corner || _sequence == null) return;
    if (!_digitVisible || index != _digitIndex) {
      _mark('corner_click_ignored', meta: {
        'attempt': _cornerAttempt,
        'expectedIndex': _digitIndex,
        'tappedIndex': index,
        'digitVisible': _digitVisible,
        'centerHeld': _centerHeld,
      });
      return;
    }
    if (_centerHeld) {
      _mark('corner_click_while_center_held', meta: {
        'attempt': _cornerAttempt,
        'index': index,
      });
      EasyLoading.showToast('请先松开中央，再去点数字');
      return;
    }
    // 仅第 1 个数字要求先松开中央再点。
    if (_digitIndex == 0 && !_releaseRtLogged) {
      _mark('corner_click_before_center_release', meta: {
        'attempt': _cornerAttempt,
        'index': index,
      });
      EasyLoading.showToast('请先松开中央手指');
      return;
    }
    final step = _sequence!.steps[index];
    final now = DateTime.now();
    final clickRt = _digitOnset == null
        ? null
        : now.difference(_digitOnset!).inMilliseconds;
    _mark('corner_click', meta: {
      'attempt': _cornerAttempt,
      'index': index,
      'digit': step.digit,
      'slot': step.slot.code,
      'releaseRtMs': _releaseRtMs,
      'clickFromDigitOnsetMs': clickRt,
      // 第 1 个主 RT 为抬起；后续主 RT 为点击。
      'primaryRtMs': _digitIndex == 0 ? _releaseRtMs : clickRt,
      'primaryRtKind': _digitIndex == 0 ? 'center_release' : 'digit_click',
    });
    if (index + 1 >= _sequence!.steps.length) {
      _mark('corner_attempt_complete', meta: {'attempt': _cornerAttempt});
      _closeSegment('corner_digits', details: {
        'attempt': _cornerAttempt,
        'sequence': _sequence!.toJson(),
        'completed': true,
      });
      _goVerify();
      return;
    }
    // 下一数字直接出现在下一角（无需再按中央）。
    _digitIndex = index + 1;
    _digitVisible = false;
    _digitOnset = null;
    _releaseRtLogged = false;
    _releaseRtMs = null;
    _revealCurrentDigit(triggeredBy: 'after_previous_click');
    setState(() {});
  }

  void _goVerify() {
    _phaseOnset = DateTime.now();
    _segmentMarkerBuffer.clear();
    _verifyDigits = [];
    _verifyError = null;
    _mark('verify_onset', meta: {
      'attempt': _cornerAttempt,
      'expected': _sequence?.digits,
    });
    setState(() => _phase = _EogPhase.verify);
  }

  void _submitVerify() {
    if (_sequence == null) return;
    final expected = _sequence!.digits;
    final ok = _verifyDigits.length == expected.length &&
        List.generate(expected.length, (i) => _verifyDigits[i] == expected[i])
            .every((e) => e);
    _mark(ok ? 'verify_correct' : 'verify_incorrect', meta: {
      'attempt': _cornerAttempt,
      'expected': expected,
      'entered': List<int>.from(_verifyDigits),
    });
    _cornerAttempts.add({
      'attempt': _cornerAttempt,
      'sequence': _sequence!.toJson(),
      'entered': List<int>.from(_verifyDigits),
      'correct': ok,
    });
    _closeSegment('verify', details: {
      'attempt': _cornerAttempt,
      'correct': ok,
      'expected': expected,
      'entered': List<int>.from(_verifyDigits),
    });
    if (ok) {
      _finishAll();
    } else {
      setState(() {
        _verifyError = '数字不正确，请重新做四角眼动';
      });
      Future.delayed(const Duration(milliseconds: 900), () {
        if (!_active || !mounted) return;
        _goCornerPrep();
      });
    }
  }

  Future<void> _finishAll() async {
    if (!_active) return;
    _active = false;
    _timer?.cancel();
    _mark('session_end', meta: {
      'cornerAttempts': _cornerAttempt,
      'cornerAttemptLog': _cornerAttempts,
    });
    setState(() => _phase = _EogPhase.done);

    await ParadigmEegSessionTracker.instance
        .recordBlockEndAndWriteManifest(blockIndex: 1);
    final recPath = GlobalStates.instance.currentRecord?.storagePath;
    final eegMeta =
        ParadigmEegSessionTracker.instance.buildTrialsDataMetaExtension();
    await RecordManager.instance.safeStopRecord();

    final endMs = DateTime.now().millisecondsSinceEpoch;
    final report = EogCalibReportData(
      recordId: endMs.toString(),
      guineaPigId: GuineaPigCtl.instance.getCurrentGuineaPig().data?.id,
      sessionId: _sessionStart.millisecondsSinceEpoch.toString(),
      startTime: _sessionStart.millisecondsSinceEpoch,
      endTime: endMs,
      sessionMeta: {
        ..._sessionMeta,
        'cornerAttempts': _cornerAttempts,
        'totalCornerAttempts': _cornerAttempt,
      },
      segments: List.from(_segments),
      allMarkers: List.from(_allMarkers),
    );

    final patientName = GuineaPigCtl.instance.getCurrentGuineaPig().data?.name;
    if (report.guineaPigId != null && report.guineaPigId!.isNotEmpty) {
      ParadigmEegSessionTracker.instance.setBehavioralRecordId(report.recordId);
      final localId = await _ctrl.saveToLocal(report);
      if (recPath != null && patientName != null) {
        await ParadigmEegSessionTracker.instance.writeSessionManifestTo(recPath);
        await _ctrl.saveToRecordingFolder(
          report,
          recPath,
          patientName,
          eegSessionMeta: eegMeta,
        );
      }
      await _ctrl.uploadToCloud(localId, eegSessionMeta: eegMeta);
    }
    ParadigmEegSessionTracker.instance.clear();

    if (!mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('校准完成'),
        content: const Text('眼电校准已保存。本范式暂不生成正式报告。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('确定'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  Future<void> _abort() async {
    if (!_active) {
      if (mounted) Navigator.of(context).pop();
      return;
    }
    _active = false;
    _timer?.cancel();
    _mark('session_abort');
    await RecordManager.instance.safeStopRecord();
    ParadigmEegSessionTracker.instance.clear();
    if (mounted) Navigator.of(context).pop();
  }

  // —— UI ——

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) {
        if (!didPop) _abort();
      },
      child: Scaffold(
        backgroundColor: _phase == _EogPhase.eyesClosed
            ? Colors.black
            : Colors.white,
        appBar: _phase == _EogPhase.eyesClosed ||
                _phase == _EogPhase.eyesOpen ||
                _phase == _EogPhase.blink ||
                _phase == _EogPhase.corner
            ? null
            : AppBar(
                title: const Text('眼电校准'),
                leading: IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: _abort,
                ),
              ),
        body: SafeArea(child: _buildBody()),
      ),
    );
  }

  Widget _buildBody() {
    switch (_phase) {
      case _EogPhase.overview:
        return _prepPage(
          title: '即将开始',
          body: '请保持坐姿稳定，按提示完成闭眼、睁眼注视、眨眼与四角数字。\n'
              '整段约 1 分钟。准备好后开始。',
          action: '开始',
          onAction: _goEyesClosedPrep,
        );
      case _EogPhase.eyesClosedPrep:
        return _prepPage(
          title: '闭眼静息',
          body: '请轻轻闭上眼睛，自己默数大约 8 秒。\n'
              '睁开眼睛后点击「继续」。\n'
              '（有效时长约 6–14 秒）',
          action: '我已准备好闭眼',
          onAction: _goEyesClosed,
        );
      case _EogPhase.eyesClosed:
        final canContinue = _elapsedMs >= widget.config.eyesClosedMinMs;
        return ColoredBox(
          color: Colors.black,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('请闭眼 · 默数约 8 秒',
                    style: TextStyle(color: Colors.white70, fontSize: 20)),
                const SizedBox(height: 24),
                if (canContinue)
                  TextButton(
                    onPressed: () => _endEyesClosed(auto: false),
                    child: const Text('我已睁眼，继续',
                        style: TextStyle(color: Colors.white, fontSize: 18)),
                  )
                else
                  Text(
                    '…',
                    style: TextStyle(
                        color: Colors.white.withOpacity(0.35),
                        fontSize: 18),
                  ),
              ],
            ),
          ),
        );
      case _EogPhase.eyesOpenPrep:
        return _prepPage(
          title: '睁眼静息',
          body: '请睁眼，注视屏幕中央十字约 8 秒。\n可自然眨眼，尽量保持头部不动。',
          action: '开始注视',
          onAction: _goEyesOpen,
        );
      case _EogPhase.eyesOpen:
        return _fixationScreen(
          hint: '请注视中央',
          progress: (_elapsedMs / widget.config.eyesOpenFixationMs).clamp(0.0, 1.0),
        );
      case _EogPhase.blinkPrep:
        return _prepPage(
          title: '主动眨眼',
          body: '请注视中央十字，用力完整眨眼 3 次。\n'
              '每眨一次，请立刻点击屏幕一次，便于打标。',
          action: '开始',
          onAction: _goBlink,
        );
      case _EogPhase.blink:
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _onBlinkTap,
          child: _fixationScreen(
            hint: '眨眼后点击屏幕  $_blinkTaps/${widget.config.requiredBlinkTaps}',
            progress:
                (_elapsedMs / widget.config.blinkPhaseTargetMs).clamp(0.0, 1.0),
          ),
        );
      case _EogPhase.cornerPrep:
        return _prepPage(
          title: '四角数字',
          body: '1. 按住中央 → 左上角突然出现第 1 个数字 → 松开中央 → 去点它\n'
              '2. 之后数字会直接出现在下一角（右上→右下→左下→左上），'
              '视线跟着移动并点击，无需再按中央\n'
              '共 5 个数字。结束后需回忆输入。',
          action: _cornerAttempt == 0 ? '开始' : '重新开始四角',
          onAction: _goCorner,
        );
      case _EogPhase.corner:
        return _cornerBoard();
      case _EogPhase.verify:
        return _verifyBoard();
      case _EogPhase.done:
        return const Center(child: CircularProgressIndicator());
    }
  }

  Widget _prepPage({
    required String title,
    required String body,
    required String action,
    required VoidCallback onAction,
  }) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title,
              style:
                  const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Text(body,
              style: const TextStyle(
                  color: AppStyle.textSub, height: 1.5, fontSize: 16)),
          const Spacer(),
          SizedBox(
            height: 52,
            child: ElevatedButton(onPressed: onAction, child: Text(action)),
          ),
        ],
      ),
    );
  }

  Widget _fixationScreen({required String hint, required double progress}) {
    return Stack(
      children: [
        Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('+',
                  style: TextStyle(
                      fontSize: 64,
                      fontWeight: FontWeight.w300,
                      color: _ink)),
              const SizedBox(height: 24),
              Text(hint,
                  style: const TextStyle(color: _accent, fontSize: 16)),
            ],
          ),
        ),
        Positioned(
          left: 24,
          right: 24,
          bottom: 24,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 4,
              backgroundColor: const Color(0xFFE2E8F0),
              color: const Color(0xFF94A3B8),
            ),
          ),
        ),
      ],
    );
  }

  Widget _cornerBoard() {
    final seq = _sequence!;
    final current = seq.steps[_digitIndex];
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        Offset posOf(EogCalibDigitStep step) => Offset(
              step.slot.norm.x * size.width,
              step.slot.norm.y * size.height,
            );
        final center = Offset(size.width / 2, size.height / 2);
        final target = posOf(current);
        final guideFrom = _digitIndex == 0
            ? center
            : posOf(seq.steps[_digitIndex - 1]);
        final canTapDigit = _digitVisible &&
            !_centerHeld &&
            (_digitIndex > 0 || _releaseRtLogged);
        final hint = !_digitVisible
            ? '按住中央，等待第 1 个数字出现'
            : _digitIndex == 0 && _centerHeld
                ? '数字已出现 · 请松开中央再去点击'
                : _digitIndex == 0 && !_releaseRtLogged
                    ? '请松开中央手指'
                    : '请点击数字  ${_digitIndex + 1}/${seq.steps.length}';
        return Stack(
          children: [
            if (_digitVisible)
              CustomPaint(
                size: size,
                painter: _GuideLinePainter(from: guideFrom, to: target),
              ),
            if (_digitVisible)
              Positioned(
                left: target.dx - 28,
                top: target.dy - 28,
                child: _digitButton(
                  label: '${current.digit}',
                  enabled: canTapDigit,
                  onTap: () => _onDigitTap(_digitIndex),
                ),
              ),
            Positioned(
              left: center.dx - 36,
              top: center.dy - 36,
              child: Opacity(
                opacity: _digitIndex == 0 && !_digitVisible
                    ? 1
                    : (_digitIndex == 0 ? 0.55 : 0.25),
                child: Listener(
                  onPointerDown: (_) => _onCenterDown(),
                  onPointerUp: (_) => _onCenterUp(),
                  onPointerCancel: (_) => _onCenterUp(),
                  child: Container(
                    width: 72,
                    height: 72,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _centerHeld
                          ? const Color(0xFF64748B)
                          : const Color(0xFFE2E8F0),
                      border: Border.all(color: _ink, width: 1.5),
                    ),
                    child: Text(
                      _digitIndex == 0 ? (_centerHeld ? '按住中' : '按住') : '',
                      style: TextStyle(
                        color: _centerHeld ? Colors.white : _ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 16,
              right: 16,
              top: 12,
              child: Text(
                hint,
                textAlign: TextAlign.center,
                style: const TextStyle(color: _accent),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _digitButton({
    required String label,
    required bool enabled,
    required VoidCallback onTap,
  }) {
    return Material(
      color: enabled ? Colors.white : Colors.grey.shade100,
      shape: const CircleBorder(),
      elevation: enabled ? 2 : 0,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: enabled ? onTap : null,
        child: SizedBox(
          width: 56,
          height: 56,
          child: Center(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: _ink,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _verifyBoard() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('请输入刚才看到的 5 个数字（按出现顺序）',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          if (_verifyError != null) ...[
            const SizedBox(height: 6),
            Text(_verifyError!,
                style: const TextStyle(color: Colors.redAccent, fontSize: 14)),
          ],
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(widget.config.cornerDigitCount, (i) {
              final filled = i < _verifyDigits.length;
              return Container(
                width: 36,
                height: 44,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  border: Border.all(color: _cellBorder),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  filled ? '${_verifyDigits[i]}' : '',
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.bold),
                ),
              );
            }),
          ),
          const Spacer(),
          // 紧凑数字键盘：固定高度，一屏显示全部按键
          LayoutBuilder(
            builder: (context, constraints) {
              final maxW = math.min(constraints.maxWidth, 320.0);
              return Center(
                child: SizedBox(
                  width: maxW,
                  child: GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 3,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    childAspectRatio: 1.6,
                    children: [
                      for (var d = 1; d <= 9; d++)
                        _keypadKey('$d', () => _pushDigit(d)),
                      _keypadKey('清空', _clearDigits),
                      _keypadKey('0', () => _pushDigit(0)),
                      _keypadKey('删除', _popDigit),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 48,
            child: ElevatedButton(
              onPressed: _verifyDigits.length == widget.config.cornerDigitCount
                  ? _submitVerify
                  : null,
              child: const Text('提交'),
            ),
          ),
        ],
      ),
    );
  }

  static const _cellBorder = Color(0xFFCBD5E1);

  void _pushDigit(int d) {
    if (_verifyDigits.length >= widget.config.cornerDigitCount) return;
    _mark('verify_key', meta: {'digit': d, 'pos': _verifyDigits.length});
    setState(() {
      _verifyDigits = [..._verifyDigits, d];
      _verifyError = null;
    });
  }

  void _popDigit() {
    if (_verifyDigits.isEmpty) return;
    _mark('verify_backspace', meta: {'pos': _verifyDigits.length - 1});
    setState(() {
      _verifyDigits = _verifyDigits.sublist(0, _verifyDigits.length - 1);
    });
  }

  void _clearDigits() {
    _mark('verify_clear');
    setState(() {
      _verifyDigits = [];
      _verifyError = null;
    });
  }

  Widget _keypadKey(String label, VoidCallback onTap) {
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        padding: EdgeInsets.zero,
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      onPressed: onTap,
      child: Text(label, style: const TextStyle(fontSize: 16)),
    );
  }
}

class _GuideLinePainter extends CustomPainter {
  final Offset from;
  final Offset to;
  const _GuideLinePainter({required this.from, required this.to});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF94A3B8).withOpacity(0.35)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(from, to, paint);
    final ang = math.atan2(to.dy - from.dy, to.dx - from.dx);
    const ah = 10.0;
    final p1 = Offset(
      to.dx - ah * math.cos(ang - 0.4),
      to.dy - ah * math.sin(ang - 0.4),
    );
    final p2 = Offset(
      to.dx - ah * math.cos(ang + 0.4),
      to.dy - ah * math.sin(ang + 0.4),
    );
    canvas.drawLine(to, p1, paint);
    canvas.drawLine(to, p2, paint);
  }

  @override
  bool shouldRepaint(covariant _GuideLinePainter oldDelegate) =>
      oldDelegate.from != from || oldDelegate.to != to;
}
