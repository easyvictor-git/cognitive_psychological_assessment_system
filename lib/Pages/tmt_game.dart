import 'dart:math';

import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../Colors/app_style.dart';
import '../Common/Utils/paradigm_eeg_session_tracker.dart';
import '../Common/Utils/paradigm_tutorial_start.dart';
import '../Common/Utils/record_manager.dart';
import '../Widget/paradigm_config_widgets.dart';
import '../Widget/paradigm_tutorial_page.dart';
import '../Widget/paradigm_participant_report.dart';
import '../Common/Algorithms/paradigm_display_eeg.dart';
import '../Controller/tmt_behavior_controller.dart';
import '../States/global_state.dart';
import 'tmt_combined_rpt.dart';
import 'tmt_task_config.dart';

export 'tmt_task_config.dart';

class TmtPage extends StatelessWidget {
  const TmtPage({super.key});

  @override
  Widget build(BuildContext context) => const TmtConfigView();
}

class TmtConfigView extends StatefulWidget {
  const TmtConfigView({super.key});

  @override
  State<TmtConfigView> createState() => _TmtConfigViewState();
}

class _TmtConfigViewState extends State<TmtConfigView> {
  static const _paramsKey = 'tmt_params';
  final TmtTaskConfig _config = TmtTaskConfig();

  @override
  void initState() {
    super.initState();
    _loadParams();
  }

  Future<void> _loadParams() async {
    final m = await GlobalState.getInstance().loadGameParams(_paramsKey, _config.toJson());
    if (!mounted) return;
    setState(() => _config.applyPreset(TmtTaskConfig.fromJson(m)));
  }

  @override
  Widget build(BuildContext context) {
    final fromSetting = context.watch<GlobalState>().fromSetting;
    return Scaffold(
      appBar: AppBar(title: const Text('TMT 连线测试')),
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
              children: TmtPresets.all()
                  .map((p) => FilterChip(
                        label: Text(p.presetLabel),
                        selected: _config.presetLabel == p.presetLabel,
                        onSelected: (_) => setState(() => _config.applyPreset(p)),
                      ))
                  .toList(),
            ),
            ExpansionTile(
              title: const Text('Part 与 Block', style: TextStyle(fontWeight: FontWeight.bold)),
              initiallyExpanded: true,
              children: [
                paradigmConfigIntSlider(
                  label: '节点数 (A/B)',
                  value: _config.singleNodeCount,
                  min: 10,
                  max: 25,
                  onChanged: (v) => setState(() {
                    _config.singleNodeCount = v;
                    _config.presetLabel = '';
                  }),
                ),
                paradigmConfigIntSlider(
                  label: '每 Part 重复',
                  value: _config.trialsPerDifficultyLevel,
                  min: 1,
                  max: 4,
                  onChanged: (v) => setState(() {
                    _config.trialsPerDifficultyLevel = v;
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
                SwitchListTile(
                  title: const Text('Part A + B'),
                  subtitle: Text('当前: ${_config.customParts.join(" → ")}'),
                  value: _config.customParts.length > 1,
                  onChanged: (v) => setState(() {
                    _config.customParts = v ? ['A', 'B'] : ['A'];
                    _config.presetLabel = '';
                  }),
                ),
              ],
            ),
            ExpansionTile(
              title: const Text('练习与布局', style: TextStyle(fontWeight: FontWeight.bold)),
              children: [
                SwitchListTile(
                  title: const Text('启用练习 (Part A 短版)'),
                  value: _config.enablePractice,
                  onChanged: (v) => setState(() {
                    _config.enablePractice = v;
                    _config.presetLabel = '';
                  }),
                ),
                if (_config.enablePractice)
                  paradigmConfigIntSlider(
                    label: '练习节点数',
                    value: _config.practiceNodeCount,
                    min: 5,
                    max: 15,
                    onChanged: (v) => setState(() {
                      _config.practiceNodeCount = v;
                      _config.presetLabel = '';
                    }),
                  ),
                paradigmConfigIntSlider(
                  label: '节点半径',
                  value: _config.nodeRadius.round(),
                  min: 16,
                  max: 32,
                  onChanged: (v) => setState(() {
                    _config.nodeRadius = v.toDouble();
                    _config.presetLabel = '';
                  }),
                ),
              ],
            ),
            paradigmConfigEegMarkersTile(markerLines: const [
              'layout_onset — 散点呈现',
              'first_click — 首次点击',
              'trial_end — 连完或退出',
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
                    context.push('/tmt_tutorial_view', extra: _config);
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

class TmtTutorialView extends StatelessWidget {
  final TmtTaskConfig config;
  const TmtTutorialView({super.key, required this.config});

  Future<void> _start(BuildContext context) async {
    await startParadigmFromTutorial(context, gamePage: TmtGameEngine(config: config));
  }

  @override
  Widget build(BuildContext context) {
    return ParadigmTutorialPage(
      title: '连线任务',
      subtitle: '屏幕上散落着数字或字母，请按顺序用手指点过去，越快越好。',
      steps: [
        '第一部分：从 1 开始，依次点 2、3、4……直到 25（只点数字）。',
        '第二部分（若有）：按 1 → A → 2 → B → 3 → C……这样数字和字母交替点。',
        '只能点「当前该点」的那一个；点错会提示，请接着找正确的。',
        '请连续完成，中途尽量不要停顿太久。',
      ],
      tip: '眼睛先找到下一个该点的圆圈，再伸手去点，减少乱点。',
      onStart: _start,
    );
  }
}

class _TmtNode {
  final int sequenceId;
  final String label;
  final Offset pos;
  bool connected;

  _TmtNode({required this.sequenceId, required this.label, required this.pos, this.connected = false});
}

class TmtGameEngine extends StatefulWidget {
  final TmtTaskConfig config;
  const TmtGameEngine({super.key, required this.config});

  @override
  State<TmtGameEngine> createState() => _TmtGameEngineState();
}

class _TmtGameEngineState extends State<TmtGameEngine> {
  late final List<TmtTrialSpec> _schedule;
  int _scheduleIndex = 0;
  bool _isRunning = true;
  TmtTrialSpec? _currentSpec;

  List<_TmtNode> _nodes = [];
  int _targetSeq = 1;
  int _errors = 0;
  int? _trialStartMs;
  int? _lastClickMs;
  final List<TmtClickData> _clicks = [];
  final List<TmtTrialData> _completed = [];
  final TmtBehaviorController _controller = TmtBehaviorController();
  DateTime? _sessionStart;
  bool _layoutReady = false;

  @override
  void initState() {
    super.initState();
    _sessionStart = DateTime.now();
    _schedule = widget.config.buildFullSchedule();
    ParadigmEegSessionTracker.instance.startSession(
      paradigmName: 'TMT',
      sessionId: _sessionStart!.millisecondsSinceEpoch.toString(),
      totalBlocks: widget.config.totalBlocks,
      guineaPigId: GuineaPigCtl.instance.getCurrentGuineaPig().data?.id,
    );
    _beginTrial();
  }

  void _beginTrial() {
    if (!_isRunning || !mounted) return;
    if (_scheduleIndex >= _schedule.length) {
      _finishGame('完成');
      return;
    }
    _currentSpec = _schedule[_scheduleIndex];
    _targetSeq = 1;
    _errors = 0;
    _clicks.clear();
    _layoutReady = false;
    _trialStartMs = DateTime.now().millisecondsSinceEpoch;
    _lastClickMs = _trialStartMs;
    setState(() {});
  }

  void _generateLayout(Size size, TmtTrialSpec spec) {
    if (_layoutReady) return;
    final rng = Random(spec.layoutSeed);
    final pad = 30.0;
    final w = size.width - pad * 2;
    final h = size.height - pad * 2;
    final r = widget.config.nodeRadius;
    final minDist = r * widget.config.minNodeSeparation;
    final nodes = <_TmtNode>[];
    var attempts = 0;
    while (nodes.length < spec.nodeCount && attempts < 3000) {
      attempts++;
      final pos = Offset(pad + rng.nextDouble() * w, pad + rng.nextDouble() * h);
      if (nodes.any((n) => (n.pos - pos).distance < minDist)) continue;
      final id = nodes.length + 1;
      nodes.add(_TmtNode(
        sequenceId: id,
        label: tmtLabelForSequence(id, spec.part),
        pos: pos,
        connected: id == 1,
      ));
    }
    _nodes = nodes;
    _layoutReady = true;
  }

  void _onNodeTap(_TmtNode node) {
    if (!_layoutReady || _currentSpec == null) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    final isCorrect = node.sequenceId == _targetSeq + 1;
    if (isCorrect) {
      node.connected = true;
      _targetSeq++;
      _clicks.add(TmtClickData(
        clickIndex: _clicks.length,
        sequenceTarget: node.sequenceId,
        label: node.label,
        isCorrect: true,
        clickOnsetMs: now,
        rtFromPreviousMs: _lastClickMs != null ? now - _lastClickMs! : null,
      ));
      _lastClickMs = now;
      if (_targetSeq >= _currentSpec!.nodeCount) {
        _completeTrial(now);
        return;
      }
    } else if (node.sequenceId != _targetSeq) {
      _errors++;
      _clicks.add(TmtClickData(
        clickIndex: _clicks.length,
        sequenceTarget: node.sequenceId,
        label: node.label,
        isCorrect: false,
        clickOnsetMs: now,
        rtFromPreviousMs: _lastClickMs != null ? now - _lastClickMs! : null,
      ));
      EasyLoading.showToast('错误');
    }
    setState(() {});
  }

  void _completeTrial(int endMs) {
    final spec = _currentSpec!;
    final startMs = _trialStartMs ?? endMs;
    final markers = <TmtPhaseMarker>[
      TmtPhaseMarker(phase: 'layout_onset', onsetMs: startMs, meta: {'part': spec.partLabel}),
      if (_clicks.isNotEmpty) TmtPhaseMarker(phase: 'first_click', onsetMs: _clicks.first.clickOnsetMs),
      TmtPhaseMarker(phase: 'trial_end', onsetMs: endMs, meta: {'errors': _errors}),
    ];
    _completed.add(TmtTrialData(
      trialIndex: _completed.length,
      blockIndex: spec.blockIndex,
      isPractice: spec.isPractice,
      part: spec.partLabel,
      nodeCount: spec.nodeCount,
      errorCount: _errors,
      totalDurationMs: endMs - startMs,
      trialStartMs: startMs,
      trialEndMs: endMs,
      layoutSeed: spec.layoutSeed,
      clicks: List<TmtClickData>.from(_clicks),
      phaseMarkers: markers,
    ));
    _scheduleIndex++;
    Future.delayed(const Duration(milliseconds: 600), _beginTrial);
  }

  Future<void> _finishGame(String reason) async {
    if (!_isRunning) return;
    _isRunning = false;
    await ParadigmEegSessionTracker.instance.recordBlockEndAndWriteManifest(blockIndex: widget.config.totalBlocks);
    final recordingPath = GlobalStates.instance.currentRecord?.storagePath;
    await RecordManager.instance.safeStopRecord();
    final startMs = _sessionStart!.millisecondsSinceEpoch;
    final report = TmtReportData(
      recordId: DateTime.now().millisecondsSinceEpoch.toString(),
      guineaPigId: GuineaPigCtl.instance.getCurrentGuineaPig().data?.id,
      sessionId: startMs.toString(),
      startTime: startMs,
      endTime: DateTime.now().millisecondsSinceEpoch,
      totalTrials: _completed.length,
      sessionMeta: {'presetLabel': widget.config.presetLabel, 'scheduleSummary': widget.config.scheduleSummary},
      trials: _completed,
    );
    final patientName = GuineaPigCtl.instance.getCurrentGuineaPig().data?.name;
    final eegBlocks = ParadigmEegSessionTracker.instance.blocks
        .map((block) => Map<String, dynamic>.from(block))
        .toList();
    final eegMeta = ParadigmEegSessionTracker.instance.buildTrialsDataMetaExtension();
    if (report.guineaPigId != null && report.guineaPigId!.isNotEmpty) {
      final localId = await _controller.saveToLocal(report);
      if (recordingPath != null && patientName != null) {
        await _controller.saveToRecordingFolder(report, recordingPath, patientName, eegSessionMeta: eegMeta);
      }
      await _controller.uploadToCloud(localId, eegSessionMeta: eegMeta);
    }

    ParadigmDisplayEegResult? eegResult;
    String? eegProcessingError;
    try {
      final eegInput = await ParadigmEegCsvLoader.load(
        blocks: eegBlocks,
        trials: tmtTrialsToOnsets(report.trials),
        recordingPath: recordingPath,
        paradigmLabel: 'TMT',
      );
      eegResult = await ParadigmDisplayEegProcessor.processForReport(
        eegInput.eeg,
        eegInput.epochs,
        ParadigmDisplayEegProfile.tmt,
      );
    } catch (error) {
      eegProcessingError = error.toString();
    }

    ParadigmEegSessionTracker.instance.clear();
    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => TmtCombinedReportView(
            report: report,
            eegResult: eegResult,
            eegProcessingError: eegProcessingError,
            endReason: reason,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final spec = _currentSpec;
    final partColor = spec?.part == TmtPart.partB ? Colors.orangeAccent : Colors.blueAccent;
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: const Color(0xFF1E1E1E),
        appBar: AppBar(
          backgroundColor: Colors.black26,
          title: Text(
            spec == null
                ? 'TMT'
                : '${spec.isPractice ? "练习" : "Block ${spec.blockIndex}"} · Part ${spec.partLabel}',
            style: TextStyle(color: partColor, fontSize: 14),
          ),
          leading: IconButton(
            icon: const Icon(Icons.close, color: Colors.white70),
            onPressed: () => _finishGame('用户退出'),
          ),
        ),
        body: spec == null
            ? const Center(child: CircularProgressIndicator())
            : LayoutBuilder(
                builder: (ctx, constraints) {
                  if (!_layoutReady) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      _generateLayout(Size(constraints.maxWidth, constraints.maxHeight), spec);
                      setState(() {});
                    });
                    return const Center(child: CircularProgressIndicator(color: Colors.white54));
                  }
                  return Stack(
                    children: [
                      CustomPaint(
                        size: Size.infinite,
                        painter: _TmtLinePainter(_nodes, partColor),
                      ),
                      ..._nodes.map((n) => Positioned(
                            left: n.pos.dx - widget.config.nodeRadius,
                            top: n.pos.dy - widget.config.nodeRadius,
                            child: GestureDetector(
                              onTap: () => _onNodeTap(n),
                              child: Container(
                                width: widget.config.nodeRadius * 2,
                                height: widget.config.nodeRadius * 2,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: n.connected ? partColor : Colors.grey.shade700,
                                  border: Border.all(color: Colors.white, width: 2),
                                ),
                                alignment: Alignment.center,
                                child: Text(n.label,
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: n.label.length > 1 ? 11 : 14,
                                    )),
                              ),
                            ),
                          )),
                    ],
                  );
                },
              ),
      ),
    );
  }
}

class _TmtLinePainter extends CustomPainter {
  final List<_TmtNode> nodes;
  final Color color;
  _TmtLinePainter(this.nodes, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withOpacity(0.6)
      ..strokeWidth = 2;
    for (var i = 0; i < nodes.length - 1; i++) {
      if (nodes[i].connected && nodes[i + 1].connected) {
        canvas.drawLine(nodes[i].pos, nodes[i + 1].pos, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _TmtLinePainter old) => true;
}

class TmtReportView extends StatelessWidget {
  final TmtReportData report;
  final String endReason;
  const TmtReportView({super.key, required this.report, required this.endReason});

  @override
  Widget build(BuildContext context) {
    final metrics = report.trials
        .map((t) => ParadigmReportMetric(
              label: 'Part ${t.part} 总用时',
              value: '${(t.totalDurationMs / 1000).toStringAsFixed(1)} 秒',
              hint: '错误 ${t.errorCount} 次 · ${t.clicks.length} 次点击',
              icon: Icons.route_outlined,
            ))
        .toList();
    return ParadigmParticipantReportPage(
      taskTitle: '连线测验 TMT',
      domainLine: '评估视觉搜索、注意转移与处理速度，常用于神经心理筛查',
      endReason: endReason,
      accentStart: const Color(0xFF0D9488),
      accentEnd: const Color(0xFF0F766E),
      summaryMetrics: [
        ParadigmReportMetric(
          label: '完成部分',
          value: '${report.totalTrials}',
          icon: Icons.timeline_outlined,
        ),
      ],
      sections: metrics.isEmpty
          ? []
          : [ParadigmReportSection(title: 'A / B 部分用时', subtitle: '完成时间与错误数为文献标准指标', metrics: metrics)],
      insightLines: const [
        'Part B 在数字与字母间切换，对认知灵活性要求更高。',
        'TMT 与 CANTAB、Halstead-Reitan 等成套测验中的处理速度维度一致。',
      ],
      onDone: () => Navigator.pop(context),
    );
  }
}
