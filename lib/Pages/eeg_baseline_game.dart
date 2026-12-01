import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../Colors/app_style.dart';
import '../Common/Utils/paradigm_eeg_session_tracker.dart';
import '../Common/Utils/paradigm_game_helpers.dart';
import '../Common/Utils/paradigm_tutorial_copy.dart';
import '../Common/Utils/paradigm_tutorial_start.dart';
import '../Common/Utils/record_manager.dart';
import '../Controller/eeg_baseline_behavior_controller.dart';
import '../States/global_state.dart';
import '../Widget/paradigm_participant_report.dart';
import '../Widget/paradigm_tutorial_page.dart';

enum EegBaselineKind {
  eyesClosed,
  eyesOpen,
  cornerSaccade,
}

/// 闭眼提示音协议的稳定摘要字段。真实对齐仍以 phaseMarkers 中的实际事件为准。
Map<String, int> buildEegBaselineCueTimingMeta({
  required int prepMs,
  required int closedMs,
  required int openMs,
}) =>
    {
      'prepMs': prepMs,
      'closedMs': closedMs,
      'openMs': openMs,
      'beepAtMs': prepMs + closedMs,
      'totalDurationMs': prepMs + closedMs + openMs,
    };

extension EegBaselineKindMeta on EegBaselineKind {
  String get title {
    switch (this) {
      case EegBaselineKind.eyesClosed:
        return '闭眼静息';
      case EegBaselineKind.eyesOpen:
        return '睁眼静息';
      case EegBaselineKind.cornerSaccade:
        return '四角眼动';
    }
  }

  String get paradigmCode {
    switch (this) {
      case EegBaselineKind.eyesClosed:
        return 'EEG_EyesClosed';
      case EegBaselineKind.eyesOpen:
        return 'EEG_EyesOpen';
      case EegBaselineKind.cornerSaccade:
        return 'EEG_CornerSaccade';
    }
  }

  String get description {
    switch (this) {
      case EegBaselineKind.eyesClosed:
        return '请被试舒适坐好并轻轻闭眼，持续 10 秒，用于采集闭眼静息基线。';
      case EegBaselineKind.eyesOpen:
        return '被试注视屏幕中央十字 10 秒，可正常眨眼，用于采集睁眼静息与眨眼相关信号。';
      case EegBaselineKind.cornerSaccade:
        return '被试依次顺时针注视屏幕四角注视点，每点 3 秒，同时仅显示一个，用于眼动/眼电标定。';
    }
  }

  IconData get icon {
    switch (this) {
      case EegBaselineKind.eyesClosed:
        return Icons.visibility_off;
      case EegBaselineKind.eyesOpen:
        return Icons.remove_red_eye;
      case EegBaselineKind.cornerSaccade:
        return Icons.open_in_full;
    }
  }
}

class EegEyesClosedPage extends StatelessWidget {
  const EegEyesClosedPage({super.key});
  @override
  Widget build(BuildContext context) =>
      const EegBaselineConfigView(kind: EegBaselineKind.eyesClosed);
}

class EegEyesOpenPage extends StatelessWidget {
  const EegEyesOpenPage({super.key});
  @override
  Widget build(BuildContext context) =>
      const EegBaselineConfigView(kind: EegBaselineKind.eyesOpen);
}

class EegCornerSaccadePage extends StatelessWidget {
  const EegCornerSaccadePage({super.key});
  @override
  Widget build(BuildContext context) =>
      const EegBaselineConfigView(kind: EegBaselineKind.cornerSaccade);
}

/// 组合评估用：说明页 → 闭眼/睁眼静息。
/// [openEyeCueProtocol]：六院 45s（前5s提示闭眼 → 中间35s闭眼 → 第40s提示音睁眼 → 再提示进入下一范式）。
/// [compactOpenEyeCue]：速度测试用短版提示音协议（流程相同，总时长约 8s）。
class EegBaselineTutorialView extends StatelessWidget {
  final EegBaselineKind kind;
  final int durationMs;
  final bool isInComboMode;
  final bool openEyeCueProtocol;
  final bool compactOpenEyeCue;
  final bool spokenCueProtocol;
  final void Function(Map<String, dynamic> data)? onCompleted;
  final String? startButtonLabel;

  const EegBaselineTutorialView({
    super.key,
    required this.kind,
    this.durationMs = 10000,
    this.isInComboMode = false,
    this.openEyeCueProtocol = false,
    this.compactOpenEyeCue = false,
    this.spokenCueProtocol = false,
    this.onCompleted,
    this.startButtonLabel,
  });

  Future<void> _start(BuildContext context) async {
    await startParadigmFromTutorial(
      context,
      gamePage: EegBaselineGameEngine(
        kind: kind,
        durationMs: durationMs,
        isInComboMode: isInComboMode,
        openEyeCueProtocol: openEyeCueProtocol,
        compactOpenEyeCue: compactOpenEyeCue,
        spokenCueProtocol: spokenCueProtocol,
        onCompleted: onCompleted,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (openEyeCueProtocol && kind == EegBaselineKind.eyesClosed) {
      final title = compactOpenEyeCue ? '闭眼静息（速度测试短协议）' : '闭眼静息';
      final briefCombo = isInComboMode && !compactOpenEyeCue;
      return ParadigmTutorialPage(
        automaticallyImplyLeading: !isInComboMode,
        startButtonLabel:
            startButtonLabel ?? (isInComboMode ? '开始闭眼静息' : '开始测评'),
        title: title,
        subtitle: spokenCueProtocol
            ? '听到“请闭眼放松”后闭眼，听到“请睁眼准备测评”后睁眼。'
            : briefCombo
                ? '闭眼休息，听到提示音后再睁眼。'
                : '中间请保持闭眼；听到提示音后再睁眼。',
        steps: briefCombo
            ? const [
                '坐好，尽量少动，轻轻闭眼。',
                '保持闭眼直到听到「嘀」声，再睁眼。',
                '全程无需按键，按提示自动进行。',
              ]
            : [
                '坐好，尽量少动。',
                '开始后前几秒：请轻轻闭眼休息，并记住——听到声音后再睁眼。',
                '之后请保持闭眼，直到听到“嘀”的提示音。',
                '听到提示音后请睁眼；屏幕会提示可以进入下一个任务。',
                if (compactOpenEyeCue) '本段为速度测试短时程，流程与正式版相同。',
              ],
        tip: briefCombo ? null : '两段闭眼静息夹在任务之间，用于短时脑电状态比较。',
        onStart: _start,
      );
    }
    final secs = (durationMs / 1000).round();
    return ParadigmTutorialPage(
      automaticallyImplyLeading: !isInComboMode,
      startButtonLabel:
          startButtonLabel ?? (isInComboMode ? '进入范式练习和范式' : '开始测评'),
      title: kind.title,
      subtitle: kind == EegBaselineKind.eyesClosed
          ? '接下来请轻轻闭眼休息 $secs 秒，保持安静，尽量不要动。'
          : '接下来请睁眼注视屏幕中央 $secs 秒，可正常眨眼。',
      steps: [
        '坐姿放松，尽量少动。',
        if (kind == EegBaselineKind.eyesClosed) '听到/看到提示后轻轻闭眼，直到提示结束。',
        if (kind != EegBaselineKind.eyesClosed) '注视中央十字，不要刻意扫视屏幕。',
        '倒计时结束后自动开始，无需按键。',
        '采集约持续 ${ParadigmTutorialCopy.durationMs(durationMs)}。',
      ],
      tip: '两段静息用于任务之间的短时脑电状态比较，不是标准长时静息。',
      onStart: _start,
    );
  }
}

class EegBaselineConfigView extends StatelessWidget {
  final EegBaselineKind kind;
  const EegBaselineConfigView({super.key, required this.kind});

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
      MaterialPageRoute(builder: (_) => EegBaselineGameEngine(kind: kind)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final fromSetting = context.watch<GlobalState>().fromSetting;
    return Scaffold(
      appBar: AppBar(title: Text(kind.title)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: AppStyle.cardDecoration,
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.blueGrey.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child:
                        Icon(kind.icon, size: 32, color: Colors.blueGrey[700]),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(kind.title,
                            style: const TextStyle(
                                fontSize: 18, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 6),
                        Text(kind.description,
                            style: const TextStyle(
                                color: AppStyle.textSub, height: 1.45)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: AppStyle.cardDecoration,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('流程',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text(_flowSummary(kind),
                      style: const TextStyle(
                          color: AppStyle.textSub, height: 1.5)),
                  const Divider(height: 24),
                  const Text('EEG 标记',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text(_markerSummary(kind),
                      style: const TextStyle(
                          color: AppStyle.textSub,
                          height: 1.5,
                          fontFamily: 'monospace',
                          fontSize: 12)),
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
                child: Text(fromSetting ? '返回' : '开始采集'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _flowSummary(EegBaselineKind k) {
    switch (k) {
      case EegBaselineKind.eyesClosed:
        return '1. 屏幕提示「请闭眼」\n2. 3 秒倒计时\n3. 闭眼静息 10 秒（黑屏）\n4. 结束并保存标记';
      case EegBaselineKind.eyesOpen:
        return '1. 提示注视中央十字、可正常眨眼\n2. 3 秒倒计时\n3. 中央注视 10 秒\n4. 结束并保存标记';
      case EegBaselineKind.cornerSaccade:
        return '1. 提示顺时针看四角\n2. 3 秒倒计时\n3. 左上→右上→右下→左下，各 3 秒\n4. 结束并保存标记';
    }
  }

  String _markerSummary(EegBaselineKind k) {
    switch (k) {
      case EegBaselineKind.eyesClosed:
        return 'instruction_onset → countdown_end → baseline_onset → baseline_end';
      case EegBaselineKind.eyesOpen:
        return 'instruction_onset → countdown_end → fixation_onset → trial_end';
      case EegBaselineKind.cornerSaccade:
        return 'instruction_onset → countdown_end → fixation_onset (TL/TR/BR/BL) → trial_end';
    }
  }
}

enum _RunPhase {
  instruction,
  countdown,
  running,
  cuePrep,
  cueClosed,
  cueOpen,
  awaitNext,
  done,
}

class _CornerSpec {
  final String label;
  final Alignment alignment;
  const _CornerSpec(this.label, this.alignment);
}

const _cornersClockwise = [
  _CornerSpec('TL', Alignment.topLeft),
  _CornerSpec('TR', Alignment.topRight),
  _CornerSpec('BR', Alignment.bottomRight),
  _CornerSpec('BL', Alignment.bottomLeft),
];

class EegBaselineGameEngine extends StatefulWidget {
  final EegBaselineKind kind;
  final int durationMs;
  final bool isInComboMode;
  final bool openEyeCueProtocol;

  /// 速度测试：保留提示音睁眼协议，但压缩各段时长。
  final bool compactOpenEyeCue;
  final bool spokenCueProtocol;
  final void Function(Map<String, dynamic> data)? onCompleted;

  const EegBaselineGameEngine({
    super.key,
    required this.kind,
    this.durationMs = 10000,
    this.isInComboMode = false,
    this.openEyeCueProtocol = false,
    this.compactOpenEyeCue = false,
    this.spokenCueProtocol = false,
    this.onCompleted,
  });

  @override
  State<EegBaselineGameEngine> createState() => _EegBaselineGameEngineState();
}

class _EegBaselineGameEngineState extends State<EegBaselineGameEngine> {
  static const _countdownSec = 3;
  static const _cornerDurationMs = 3000;
  static const _cuePrepMsFull = 5000;
  static const _cueOpenMsFull = 5000;
  static const _cuePrepMsCompact = 2000;
  static const _cueClosedMsCompact = 5000;
  static const _cueOpenMsCompact = 1000;
  static const _cueBeepAsset = 'sounds/eyes_open_cue.wav';
  static const _spokenCueRoot = 'audio/personal_calib/zh-CN/v1';

  int get _cuePrepMs => widget.spokenCueProtocol
      ? 3000
      : widget.compactOpenEyeCue
          ? _cuePrepMsCompact
          : _cuePrepMsFull;
  int get _cueOpenMs => widget.spokenCueProtocol
      ? 3000
      : widget.compactOpenEyeCue
          ? _cueOpenMsCompact
          : _cueOpenMsFull;

  /// 组合传入的 [durationMs] 表示闭眼保持时长；准备/睁眼提示另计。
  int get _closedHoldMs {
    if (!widget.openEyeCueProtocol) return widget.durationMs;
    if (widget.compactOpenEyeCue) return _cueClosedMsCompact;
    return widget.durationMs;
  }

  int get _eyesDurationMs => widget.openEyeCueProtocol
      ? (_cuePrepMs + _closedHoldMs + _cueOpenMs)
      : widget.durationMs;

  _RunPhase _phase = _RunPhase.instruction;
  int _countdown = _countdownSec;
  int _remainingMs = 0;
  int _cornerIndex = 0;
  int _elapsedCueMs = 0;
  Timer? _timer;
  bool _active = true;
  bool _beepPlayed = false;
  double _frameMs = 16.67;
  final _audio = AudioPlayer();

  late final DateTime _sessionStart;
  final _segments = <EegBaselineSegmentData>[];
  final _ctrl = EegBaselineBehaviorController();
  DateTime? _instructionOnset;
  DateTime? _countdownEnd;
  DateTime? _baselineOnset;
  final _phaseMarkers = <EegBaselinePhaseMarker>[];
  Map<String, dynamic>? _pendingComboData;
  bool _continueSubmitted = false;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _sessionStart = DateTime.now();
    _frameMs = ParadigmGameHelpers.detectFrameCompensationMs();
    ParadigmEegSessionTracker.instance.startSession(
      paradigmName: widget.kind.paradigmCode,
      sessionId: _sessionStart.millisecondsSinceEpoch.toString(),
      totalBlocks: 1,
      guineaPigId: GuineaPigCtl.instance.getCurrentGuineaPig().data?.id,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _instructionOnset = DateTime.now();
      _phaseMarkers.add(EegBaselinePhaseMarker(
        phase: 'instruction_onset',
        onsetMs: _epoch(_instructionOnset),
      ));
      if (widget.openEyeCueProtocol &&
          widget.kind == EegBaselineKind.eyesClosed) {
        _beginCueProtocol();
      } else {
        _beginCountdown();
      }
    });
  }

  @override
  void dispose() {
    _active = false;
    _timer?.cancel();
    _audio.dispose();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  int _epoch(DateTime? t) => ParadigmGameHelpers.compensatedEpoch(t, _frameMs);

  Future<void> _playOpenEyeBeep() async {
    try {
      await _audio.stop();
      await _audio.play(AssetSource(widget.spokenCueProtocol
          ? '$_spokenCueRoot/eyes_closed_end.mp3'
          : _cueBeepAsset));
    } catch (e) {
      debugPrint('eyes-open beep failed: ');
      SystemSound.play(SystemSoundType.alert);
    }
  }

  void _beginCueProtocol() {
    _baselineOnset = DateTime.now();
    _elapsedCueMs = 0;
    _beepPlayed = false;
    _phaseMarkers.add(EegBaselinePhaseMarker(
      phase: 'cue_prep_onset',
      onsetMs: _epoch(_baselineOnset),
      meta: {
        'prepMs': _cuePrepMs,
        'closedMs': _closedHoldMs,
        'openMs': _cueOpenMs,
      },
    ));
    if (widget.spokenCueProtocol) {
      final now = DateTime.now();
      _phaseMarkers.add(EegBaselinePhaseMarker(
        phase: 'close_eye_audio_onset',
        onsetMs: _epoch(now),
        meta: const {'audioKey': 'eyes_closed_start'},
      ));
      _audio.play(AssetSource('$_spokenCueRoot/eyes_closed_start.mp3'));
    }
    setState(() {
      _phase = _RunPhase.cuePrep;
      _remainingMs = _cuePrepMs;
    });
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 100), (t) {
      if (!_active || !mounted) {
        t.cancel();
        return;
      }
      _elapsedCueMs += 100;
      setState(() {
        if (_phase == _RunPhase.cuePrep) {
          _remainingMs = (_cuePrepMs - _elapsedCueMs).clamp(0, _cuePrepMs);
        } else if (_phase == _RunPhase.cueClosed) {
          _remainingMs = (_cuePrepMs + _closedHoldMs - _elapsedCueMs)
              .clamp(0, _closedHoldMs);
        } else if (_phase == _RunPhase.cueOpen) {
          _remainingMs = (_eyesDurationMs - _elapsedCueMs).clamp(0, _cueOpenMs);
        }
      });

      if (_elapsedCueMs >= _cuePrepMs && _phase == _RunPhase.cuePrep) {
        _phaseMarkers.add(EegBaselinePhaseMarker(
          phase: 'baseline_onset',
          onsetMs: _epoch(DateTime.now()),
        ));
        setState(() => _phase = _RunPhase.cueClosed);
      }

      if (_elapsedCueMs >= _cuePrepMs + _closedHoldMs && !_beepPlayed) {
        _beepPlayed = true;
        _phaseMarkers.add(EegBaselinePhaseMarker(
          phase: 'open_eye_cue',
          onsetMs: _epoch(DateTime.now()),
        ));
        _playOpenEyeBeep();
        setState(() => _phase = _RunPhase.cueOpen);
      }

      if (_elapsedCueMs >= _eyesDurationMs) {
        t.cancel();
        _finishSegment(
          label: 'eyes_closed_cue',
          durationMs: _eyesDurationMs,
        );
      }
    });
  }

  void _beginCountdown() {
    setState(() {
      _phase = _RunPhase.countdown;
      _countdown = _countdownSec;
    });
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!_active || !mounted) {
        t.cancel();
        return;
      }
      if (_countdown <= 1) {
        t.cancel();
        _countdownEnd = DateTime.now();
        _phaseMarkers.add(EegBaselinePhaseMarker(
          phase: 'countdown_end',
          onsetMs: _epoch(_countdownEnd),
        ));
        _beginRunning();
      } else {
        setState(() => _countdown--);
      }
    });
  }

  void _beginRunning() {
    if (widget.kind == EegBaselineKind.cornerSaccade) {
      _cornerIndex = 0;
      _showCorner(0);
      return;
    }
    _baselineOnset = DateTime.now();
    _phaseMarkers.add(EegBaselinePhaseMarker(
      phase: widget.kind == EegBaselineKind.eyesClosed
          ? 'baseline_onset'
          : 'fixation_onset',
      onsetMs: _epoch(_baselineOnset),
    ));
    setState(() {
      _phase = _RunPhase.running;
      _remainingMs = _eyesDurationMs;
    });
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 100), (t) {
      if (!_active || !mounted) {
        t.cancel();
        return;
      }
      setState(() => _remainingMs -= 100);
      if (_remainingMs <= 0) {
        t.cancel();
        _finishSegment(
          label: widget.kind == EegBaselineKind.eyesClosed
              ? 'eyes_closed'
              : 'central_fixation',
          durationMs: _eyesDurationMs,
        );
      }
    });
  }

  void _showCorner(int index) {
    _baselineOnset = DateTime.now();
    final corner = _cornersClockwise[index];
    _phaseMarkers.add(EegBaselinePhaseMarker(
      phase: 'fixation_onset',
      onsetMs: _epoch(_baselineOnset),
      meta: {'corner': corner.label, 'index': index},
    ));
    setState(() {
      _phase = _RunPhase.running;
      _cornerIndex = index;
      _remainingMs = _cornerDurationMs;
    });
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 100), (t) {
      if (!_active || !mounted) {
        t.cancel();
        return;
      }
      setState(() => _remainingMs -= 100);
      if (_remainingMs <= 0) {
        t.cancel();
        final end = DateTime.now();
        _phaseMarkers.add(EegBaselinePhaseMarker(
          phase: 'segment_end',
          onsetMs: _epoch(end),
          meta: {'corner': corner.label, 'index': index},
        ));
        _segments.add(EegBaselineSegmentData(
          segmentIndex: index,
          segmentLabel: corner.label,
          durationMs: _cornerDurationMs,
          onsetMs: _epoch(_baselineOnset),
          endMs: _epoch(end),
          phaseMarkers: List.from(_phaseMarkers),
        ));
        if (index + 1 < _cornersClockwise.length) {
          _showCorner(index + 1);
        } else {
          final end = DateTime.now();
          _phaseMarkers.add(
              EegBaselinePhaseMarker(phase: 'trial_end', onsetMs: _epoch(end)));
          _finishAll();
        }
      }
    });
  }

  void _finishSegment({required String label, required int durationMs}) {
    final end = DateTime.now();
    _phaseMarkers.add(EegBaselinePhaseMarker(
      phase: widget.kind == EegBaselineKind.eyesClosed
          ? 'baseline_end'
          : 'trial_end',
      onsetMs: _epoch(end),
    ));
    _segments.add(EegBaselineSegmentData(
      segmentIndex: 0,
      segmentLabel: label,
      durationMs: durationMs,
      onsetMs: _epoch(_baselineOnset),
      endMs: _epoch(end),
      phaseMarkers: List.from(_phaseMarkers),
    ));
    _finishAll();
  }

  Future<void> _finishAll() async {
    if (!_active) return;
    _active = false;
    _timer?.cancel();
    setState(() => _phase = _RunPhase.done);

    await ParadigmEegSessionTracker.instance
        .recordBlockEndAndWriteManifest(blockIndex: 1);
    final recPath = GlobalStates.instance.currentRecord?.storagePath;
    final eegMeta =
        ParadigmEegSessionTracker.instance.buildTrialsDataMetaExtension();
    await RecordManager.instance.safeStopRecord();
    if (widget.isInComboMode) {
      EasyLoading.show(status: '保存数据中...');
    }

    final endMs = DateTime.now().millisecondsSinceEpoch;
    final cueTiming = buildEegBaselineCueTimingMeta(
      prepMs: _cuePrepMs,
      closedMs: _closedHoldMs,
      openMs: _cueOpenMs,
    );
    final report = EegBaselineReportData(
      recordId: endMs.toString(),
      guineaPigId: GuineaPigCtl.instance.getCurrentGuineaPig().data?.id,
      sessionId: _sessionStart.millisecondsSinceEpoch.toString(),
      startTime: _sessionStart.millisecondsSinceEpoch,
      endTime: endMs,
      paradigmKind: widget.kind.paradigmCode,
      sessionMeta: {
        'title': widget.kind.title,
        'kind': widget.kind.name,
        'countdownSec': _countdownSec,
        'openEyeCueProtocol': widget.openEyeCueProtocol,
        'spokenCueProtocol': widget.spokenCueProtocol,
        if (widget.openEyeCueProtocol) ...cueTiming,
        if (widget.kind != EegBaselineKind.cornerSaccade)
          'durationMs': _eyesDurationMs,
        if (widget.kind == EegBaselineKind.cornerSaccade)
          'cornerDurationMs': _cornerDurationMs,
      },
      segments: List.from(_segments),
    );

    final patientName = GuineaPigCtl.instance.getCurrentGuineaPig().data?.name;
    String? localRecordId;
    if (report.guineaPigId != null && report.guineaPigId!.isNotEmpty) {
      localRecordId = await _ctrl.saveToLocal(report);
      ParadigmEegSessionTracker.instance.setBehavioralRecordId(localRecordId);
      if (recPath != null && patientName != null) {
        await ParadigmEegSessionTracker.instance
            .writeSessionManifestTo(recPath);
        await _ctrl.saveToRecordingFolder(
          report,
          recPath,
          patientName,
          eegSessionMeta: eegMeta,
        );
      }
      await _ctrl.uploadToCloud(localRecordId, eegSessionMeta: eegMeta);
    }

    ParadigmEegSessionTracker.instance.clear();

    if (EasyLoading.isShow) EasyLoading.dismiss();
    if (!mounted) return;

    if (widget.isInComboMode && widget.onCompleted != null) {
      final data = <String, dynamic>{
        'paradigmId': widget.kind == EegBaselineKind.eyesClosed
            ? 'eeg_eyes_closed'
            : widget.kind.paradigmCode.toLowerCase(),
        'name': '${widget.kind.title} ${(_eyesDurationMs / 1000).round()}s',
        'durationMs': _eyesDurationMs,
        'sessionId': report.sessionId,
        'localRecordId': localRecordId,
        'eegBlockManifests': eegMeta['eegBlockManifests'],
        'totalTrials': report.segments.length,
        'color': const Color(0xFF607D8B),
        'metrics': {
          '时长': '${(_eyesDurationMs / 1000).round()} s',
          '段数': '${report.segments.length}',
        },
      };
      if (widget.openEyeCueProtocol) {
        _pendingComboData = data;
        setState(() => _phase = _RunPhase.awaitNext);
        return;
      }
      final cb = widget.onCompleted;
      Navigator.of(context).pop();
      cb!(data);
      return;
    }

    final nav = Navigator.of(context);
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => ParadigmParticipantReportPage(
          taskTitle: widget.kind.title,
          domainLine: widget.kind.description,
          endReason: '基线采集已完成',
          accentStart: const Color(0xFF64748B),
          accentEnd: const Color(0xFF475569),
          summaryMetrics: [
            ParadigmReportMetric(
              label: '范式',
              value: widget.kind.title,
              icon: widget.kind.icon,
            ),
            ParadigmReportMetric(
              label: '段数',
              value: '${report.segments.length}',
              icon: Icons.timeline,
            ),
            ParadigmReportMetric(
              label: '总时长',
              value:
                  '${((endMs - report.startTime) / 1000).toStringAsFixed(1)} s',
              icon: Icons.timer_outlined,
            ),
          ],
          onDone: () {
            nav.popUntil((route) => route.isFirst);
          },
        ),
      ),
    );
  }

  void _continueToNextParadigm() {
    if (_continueSubmitted) return;
    final data = _pendingComboData;
    final cb = widget.onCompleted;
    if (data == null || cb == null) return;
    _continueSubmitted = true;
    _pendingComboData = null;
    if (mounted) setState(() {});
    Navigator.of(context).pop();
    cb(data);
  }

  Widget _buildFixation({double size = 28}) {
    return Text(
      '+',
      style: TextStyle(
        color: Colors.white,
        fontSize: size,
        fontWeight: FontWeight.w300,
        height: 1,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (_phase == _RunPhase.instruction) _buildInstruction(),
            if (_phase == _RunPhase.countdown) _buildCountdown(),
            if (_phase == _RunPhase.running) _buildRunning(),
            if (_phase == _RunPhase.cuePrep) _buildCuePrep(),
            if (_phase == _RunPhase.cueClosed) _buildCueClosed(),
            if (_phase == _RunPhase.cueOpen) _buildCueOpen(),
            if (_phase == _RunPhase.awaitNext) _buildAwaitNext(),
            if (_phase == _RunPhase.done)
              const Center(
                  child: CircularProgressIndicator(color: Colors.white54)),
          ],
        ),
      ),
    );
  }

  Widget _buildCuePrep() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              '请轻轻闭眼休息',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white, fontSize: 28, height: 1.4),
            ),
            const SizedBox(height: 16),
            const Text(
              '听到提示音后再睁眼',
              textAlign: TextAlign.center,
              style:
                  TextStyle(color: Colors.white70, fontSize: 20, height: 1.4),
            ),
            const SizedBox(height: 28),
            Text(
              '${(_remainingMs / 1000).ceil()}',
              style: const TextStyle(color: Colors.white38, fontSize: 40),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCueClosed() {
    return const Center(
      child: Text(
        '请保持闭眼',
        style: TextStyle(color: Colors.white24, fontSize: 22),
      ),
    );
  }

  Widget _buildCueOpen() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: const [
            Text(
              '请睁眼',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 36,
                  fontWeight: FontWeight.w600),
            ),
            SizedBox(height: 16),
            Text(
              '稍候将提示进入下一个任务',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70, fontSize: 18),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAwaitNext() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              '闭眼静息已完成',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            const Text(
              '可以进入下一个范式了',
              style: TextStyle(color: Colors.white70, fontSize: 18),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _continueSubmitted ? null : _continueToNextParadigm,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppStyle.primaryBlue,
                  foregroundColor: Colors.white,
                ),
                child: _continueSubmitted
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.white,
                        ),
                      )
                    : const Text('进入下一个范式', style: TextStyle(fontSize: 18)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInstruction() {
    final text = switch (widget.kind) {
      EegBaselineKind.eyesClosed => '请舒适坐好，轻轻闭上眼睛',
      EegBaselineKind.eyesOpen => '请注视中央十字\n可以正常眨眼',
      EegBaselineKind.cornerSaccade => '请依次顺时针注视四角注视点',
    };
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style:
              const TextStyle(color: Colors.white70, fontSize: 22, height: 1.5),
        ),
      ),
    );
  }

  Widget _buildCountdown() {
    return Center(
      child: Text(
        '$_countdown',
        style: const TextStyle(
            color: Colors.white, fontSize: 72, fontWeight: FontWeight.w200),
      ),
    );
  }

  Widget _buildRunning() {
    switch (widget.kind) {
      case EegBaselineKind.eyesClosed:
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                '请保持闭眼',
                style: TextStyle(color: Colors.white38, fontSize: 20),
              ),
              const SizedBox(height: 16),
              Text(
                '${(_remainingMs / 1000).ceil()}',
                style: const TextStyle(color: Colors.white24, fontSize: 48),
              ),
            ],
          ),
        );
      case EegBaselineKind.eyesOpen:
        return Stack(
          fit: StackFit.expand,
          children: [
            Center(child: _buildFixation(size: 36)),
            Positioned(
              bottom: 48,
              left: 24,
              right: 24,
              child: Text(
                '请注视中央十字，可以正常眨眼',
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: Colors.white.withOpacity(0.55), fontSize: 16),
              ),
            ),
            Positioned(
              top: 24,
              right: 24,
              child: Text(
                '${(_remainingMs / 1000).ceil()}s',
                style: const TextStyle(color: Colors.white38, fontSize: 16),
              ),
            ),
          ],
        );
      case EegBaselineKind.cornerSaccade:
        final corner = _cornersClockwise[_cornerIndex];
        return Stack(
          fit: StackFit.expand,
          children: [
            Align(
              alignment: corner.alignment,
              child: Padding(
                padding: const EdgeInsets.all(48),
                child: _buildFixation(),
              ),
            ),
            Positioned(
              top: 24,
              left: 0,
              right: 0,
              child: Text(
                '请看 ${corner.label}  (${_cornerIndex + 1}/4)',
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: Colors.white.withOpacity(0.5), fontSize: 15),
              ),
            ),
          ],
        );
    }
  }
}
