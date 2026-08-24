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
import '../Controller/eeg_record_behavior_controller.dart';
import '../States/global_state.dart';
import 'eeg_record_task_config.dart';

export 'eeg_record_task_config.dart';

class EegRecordPage extends StatelessWidget {
  const EegRecordPage({super.key});

  @override
  Widget build(BuildContext context) => const EegRecordConfigView();
}

class EegRecordConfigView extends StatelessWidget {
  const EegRecordConfigView({super.key});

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
      MaterialPageRoute(builder: (_) => const EegRecordGameEngine()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final fromSetting = context.watch<GlobalState>().fromSetting;
    return Scaffold(
      appBar: AppBar(title: const Text(kEegRecordDisplayTitle)),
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
                      Icon(Icons.fiber_manual_record, color: Colors.redAccent),
                      SizedBox(width: 12),
                      Text(
                        kEegRecordDisplayTitle,
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  SizedBox(height: 12),
                  Text(
                    '仅用于需要连续采集脑电、但不需要认知任务刺激的场景。\n\n'
                    '流程：点击「开始采集」→ 脑电开始录制 → 进行您需要的实验操作 '
                    '→ 点击「结束采集」→ 自动停止录制并上传。\n\n'
                    '本范式不含试次刺激与正式行为学报告。',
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
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppStyle.primaryBlue,
                  foregroundColor: Colors.white,
                ),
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
}

class EegRecordGameEngine extends StatefulWidget {
  const EegRecordGameEngine({super.key});

  @override
  State<EegRecordGameEngine> createState() => _EegRecordGameEngineState();
}

class _EegRecordGameEngineState extends State<EegRecordGameEngine> {
  final _ctrl = EegRecordBehaviorController();
  final _markers = <EegRecordPhaseMarker>[];

  late final DateTime _sessionStart;
  double _frameMs = 16.67;
  bool _active = true;
  bool _finishing = false;
  int _elapsedMs = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _sessionStart = DateTime.now();
    _frameMs = ParadigmGameHelpers.detectFrameCompensationMs();
    ParadigmEegSessionTracker.instance.startSession(
      paradigmName: kEegRecordParadigmName,
      sessionId: _sessionStart.millisecondsSinceEpoch.toString(),
      totalBlocks: 1,
      guineaPigId: GuineaPigCtl.instance.getCurrentGuineaPig().data?.id,
    );
    _mark('session_start');
    _mark('recording_start');
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_active || !mounted) return;
      setState(() {
        _elapsedMs = DateTime.now().difference(_sessionStart).inMilliseconds;
      });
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

  void _mark(String phase, {Map<String, dynamic>? meta}) {
    _markers.add(EegRecordPhaseMarker(
      phase: phase,
      onsetMs: _epoch(),
      meta: meta,
    ));
  }

  String _formatElapsed(int ms) {
    final s = (ms / 1000).floor();
    final m = s ~/ 60;
    final rem = s % 60;
    return '${m.toString().padLeft(2, '0')}:${rem.toString().padLeft(2, '0')}';
  }

  Future<void> _finish() async {
    if (!_active || _finishing) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('结束采集'),
        content: const Text('确认结束本次脑电采集？数据将保存并上传。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('结束采集'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    _finishing = true;
    _active = false;
    _timer?.cancel();
    _mark('recording_stop');
    _mark('session_end');

    EasyLoading.show(status: '正在保存并上传…');
    try {
      await ParadigmEegSessionTracker.instance
          .recordBlockEndAndWriteManifest(blockIndex: 1);
      final recPath = GlobalStates.instance.currentRecord?.storagePath;
      final eegMeta =
          ParadigmEegSessionTracker.instance.buildTrialsDataMetaExtension();
      await RecordManager.instance.safeStopRecord();

      final endMs = DateTime.now().millisecondsSinceEpoch;
      final report = EegRecordReportData(
        recordId: endMs.toString(),
        guineaPigId: GuineaPigCtl.instance.getCurrentGuineaPig().data?.id,
        sessionId: _sessionStart.millisecondsSinceEpoch.toString(),
        startTime: _sessionStart.millisecondsSinceEpoch,
        endTime: endMs,
        durationMs: endMs - _sessionStart.millisecondsSinceEpoch,
        sessionMeta: {
          'title': kEegRecordDisplayTitle,
          'paradigmName': kEegRecordParadigmName,
          'paradigmVersion': kEegRecordParadigmVersion,
          'schemaVersion': EegRecordBehaviorController.schemaVersion,
          'purpose': 'continuous_eeg_only',
        },
        phaseMarkers: List.from(_markers),
      );

      final patientName = GuineaPigCtl.instance.getCurrentGuineaPig().data?.name;
      if (report.guineaPigId != null && report.guineaPigId!.isNotEmpty) {
        ParadigmEegSessionTracker.instance
            .setBehavioralRecordId(report.recordId);
        final localId = await _ctrl.saveToLocal(report);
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
        await _ctrl.uploadToCloud(localId, eegSessionMeta: eegMeta);
      }
      ParadigmEegSessionTracker.instance.clear();
    } finally {
      if (EasyLoading.isShow) EasyLoading.dismiss();
    }

    if (!mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('采集完成'),
        content: Text(
          '本次脑电已停止录制。\n'
          '时长：${_formatElapsed(_elapsedMs)}\n'
          '脑电文件将由 SDK 上传；会话元数据已写入本地与云端。',
        ),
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
    if (_finishing) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('放弃采集'),
        content: const Text('放弃后本次录制将停止，且不保存会话元数据。确定吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('继续采集'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('放弃'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    _active = false;
    _timer?.cancel();
    _mark('session_abort');
    await RecordManager.instance.safeStopRecord();
    ParadigmEegSessionTracker.instance.clear();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) {
        if (!didPop && !_finishing) _abort();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF0F172A),
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          foregroundColor: Colors.white,
          title: const Text(kEegRecordDisplayTitle),
          leading: IconButton(
            icon: const Icon(Icons.close),
            onPressed: _finishing ? null : _abort,
          ),
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const Spacer(),
                Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    color: Colors.redAccent,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.redAccent.withOpacity(0.55),
                        blurRadius: 16,
                        spreadRadius: 4,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  '正在采集脑电',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _formatElapsed(_elapsedMs),
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 40,
                    fontWeight: FontWeight.w300,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  '可进行实验所需操作；完成后点击下方按钮结束。',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white54, height: 1.4),
                ),
                const Spacer(),
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.redAccent,
                    ),
                    onPressed: _finishing ? null : _finish,
                    child: const Text(
                      '结束采集',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
