import 'dart:async';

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
import '../Controller/eeg_baseline_behavior_controller.dart';
import '../States/global_state.dart';
import '../Widget/paradigm_participant_report.dart';

enum EegBaselineKind {
  eyesClosed,
  eyesOpen,
  cornerSaccade,
}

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
  Widget build(BuildContext context) => const EegBaselineConfigView(kind: EegBaselineKind.eyesClosed);
}

class EegEyesOpenPage extends StatelessWidget {
  const EegEyesOpenPage({super.key});
  @override
  Widget build(BuildContext context) => const EegBaselineConfigView(kind: EegBaselineKind.eyesOpen);
}

class EegCornerSaccadePage extends StatelessWidget {
  const EegCornerSaccadePage({super.key});
  @override
  Widget build(BuildContext context) => const EegBaselineConfigView(kind: EegBaselineKind.cornerSaccade);
}

class EegBaselineConfigView extends StatelessWidget {
  final EegBaselineKind kind;
  const EegBaselineConfigView({super.key, required this.kind});

  Future<void> _start(BuildContext context) async {
    final p = await GlobalState.getInstance().loadGameParams('common_params_deviceId', {'deviceId': ''});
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
                    child: Icon(kind.icon, size: 32, color: Colors.blueGrey[700]),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(kind.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 6),
                        Text(kind.description, style: const TextStyle(color: AppStyle.textSub, height: 1.45)),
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
                  const Text('流程', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text(_flowSummary(kind), style: const TextStyle(color: AppStyle.textSub, height: 1.5)),
                  const Divider(height: 24),
                  const Text('EEG 标记', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text(_markerSummary(kind), style: const TextStyle(color: AppStyle.textSub, height: 1.5, fontFamily: 'monospace', fontSize: 12)),
                ],
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: fromSetting ? () => context.pop() : () => _start(context),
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

enum _RunPhase { instruction, countdown, running, done }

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
  const EegBaselineGameEngine({super.key, required this.kind});

  @override
  State<EegBaselineGameEngine> createState() => _EegBaselineGameEngineState();
}

class _EegBaselineGameEngineState extends State<EegBaselineGameEngine> {
  static const _countdownSec = 3;
  static const _eyesDurationMs = 10000;
  static const _cornerDurationMs = 3000;

  _RunPhase _phase = _RunPhase.instruction;
  int _countdown = _countdownSec;
  int _remainingMs = 0;
  int _cornerIndex = 0;
  Timer? _timer;
  bool _active = true;
  double _frameMs = 16.67;

  late final DateTime _sessionStart;
  final _segments = <EegBaselineSegmentData>[];
  final _ctrl = EegBaselineBehaviorController();
  DateTime? _instructionOnset;
  DateTime? _countdownEnd;
  DateTime? _baselineOnset;
  final _phaseMarkers = <EegBaselinePhaseMarker>[];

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
      _beginCountdown();
    });
  }

  @override
  void dispose() {
    _active = false;
    _timer?.cancel();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  int _epoch(DateTime? t) => ParadigmGameHelpers.compensatedEpoch(t, _frameMs);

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
      phase: widget.kind == EegBaselineKind.eyesClosed ? 'baseline_onset' : 'fixation_onset',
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
          label: widget.kind == EegBaselineKind.eyesClosed ? 'eyes_closed' : 'central_fixation',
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
          _phaseMarkers.add(EegBaselinePhaseMarker(phase: 'trial_end', onsetMs: _epoch(end)));
          _finishAll();
        }
      }
    });
  }

  void _finishSegment({required String label, required int durationMs}) {
    final end = DateTime.now();
    _phaseMarkers.add(EegBaselinePhaseMarker(
      phase: widget.kind == EegBaselineKind.eyesClosed ? 'baseline_end' : 'trial_end',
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

    await ParadigmEegSessionTracker.instance.recordBlockEndAndWriteManifest(blockIndex: 1);
    final recPath = GlobalStates.instance.currentRecord?.storagePath;
    await RecordManager.instance.safeStopRecord();

    final endMs = DateTime.now().millisecondsSinceEpoch;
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
        if (widget.kind != EegBaselineKind.cornerSaccade) 'durationMs': _eyesDurationMs,
        if (widget.kind == EegBaselineKind.cornerSaccade) 'cornerDurationMs': _cornerDurationMs,
      },
      segments: List.from(_segments),
    );

    final patientName = GuineaPigCtl.instance.getCurrentGuineaPig().data?.name;
    if (report.guineaPigId != null && report.guineaPigId!.isNotEmpty) {
      final localId = await _ctrl.saveToLocal(report);
      if (recPath != null && patientName != null) {
        await _ctrl.saveToRecordingFolder(report, recPath, patientName);
      }
      await _ctrl.uploadToCloud(localId);
    }

    if (!mounted) return;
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
              value: '${((endMs - report.startTime) / 1000).toStringAsFixed(1)} s',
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
            if (_phase == _RunPhase.done) const Center(child: CircularProgressIndicator(color: Colors.white54)),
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
          style: const TextStyle(color: Colors.white70, fontSize: 22, height: 1.5),
        ),
      ),
    );
  }

  Widget _buildCountdown() {
    return Center(
      child: Text(
        '$_countdown',
        style: const TextStyle(color: Colors.white, fontSize: 72, fontWeight: FontWeight.w200),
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
                style: TextStyle(color: Colors.white.withOpacity(0.55), fontSize: 16),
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
                style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 15),
              ),
            ),
          ],
        );
    }
  }
}
