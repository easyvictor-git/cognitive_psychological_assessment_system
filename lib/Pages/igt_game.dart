import 'dart:math';

import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../Colors/app_style.dart';
import '../Common/Algorithms/paradigm_display_eeg.dart';
import '../Common/Utils/paradigm_eeg_session_tracker.dart';
import '../Common/Utils/paradigm_tutorial_start.dart';
import '../Common/Utils/record_manager.dart';
import '../Widget/paradigm_config_widgets.dart';
import '../Widget/paradigm_tutorial_page.dart';
import '../Widget/paradigm_participant_report.dart';
import '../Controller/igt_behavior_controller.dart';
import '../States/global_state.dart';
import 'package:cognitive_psychological_assessment_system/Pages/igt_combined_rpt.dart';
import 'igt_task_config.dart';

export 'igt_task_config.dart';

class IgtPage extends StatelessWidget {
  const IgtPage({super.key});

  @override
  Widget build(BuildContext context) => const IgtConfigView();
}

class IgtConfigView extends StatefulWidget {
  const IgtConfigView({super.key});

  @override
  State<IgtConfigView> createState() => _IgtConfigViewState();
}

class _IgtConfigViewState extends State<IgtConfigView> {
  static const _paramsKey = 'igt_params';
  final IgtTaskConfig _config = IgtTaskConfig();

  @override
  void initState() {
    super.initState();
    _loadParams();
  }

  Future<void> _loadParams() async {
    final m = await GlobalState.getInstance()
        .loadGameParams(_paramsKey, _config.toJson());
    if (!mounted) return;
    setState(() => _config.applyPreset(IgtTaskConfig.fromJson(m)));
  }

  @override
  Widget build(BuildContext context) {
    final fromSetting = context.watch<GlobalState>().fromSetting;
    return Scaffold(
      appBar: AppBar(title: const Text('IGT 决策任务')),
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
              children: IgtPresets.all()
                  .map((p) => FilterChip(
                        label: Text(p.presetLabel),
                        selected: _config.presetLabel == p.presetLabel,
                        onSelected: (_) =>
                            setState(() => _config.applyPreset(p)),
                      ))
                  .toList(),
            ),
            ExpansionTile(
              title: const Text('选择与 Block',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              initiallyExpanded: true,
              children: [
                paradigmConfigIntSlider(
                  label: '正式选择次数',
                  value: _config.singleChoiceCount,
                  min: 20,
                  max: 100,
                  step: 10,
                  onChanged: (v) => setState(() {
                    _config.singleChoiceCount = v;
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
                paradigmConfigIntSlider(
                  label: '起始金额',
                  value: _config.startingMoney,
                  min: 500,
                  max: 4000,
                  step: 500,
                  onChanged: (v) => setState(() {
                    _config.startingMoney = v;
                    _config.presetLabel = '';
                  }),
                ),
              ],
            ),
            ExpansionTile(
              title: const Text('练习',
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
                  paradigmConfigIntSlider(
                    label: '练习选择数',
                    value: _config.practiceChoices,
                    min: 4,
                    max: 20,
                    onChanged: (v) => setState(() {
                      _config.practiceChoices = v;
                      _config.presetLabel = '';
                    }),
                  ),
              ],
            ),
            paradigmConfigEegMarkersTile(markerLines: const [
              'choice_onset — 点选牌堆',
              'feedback_end — 盈亏反馈结束',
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
                    context.push('/igt_tutorial_view', extra: _config);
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

class IgtTutorialView extends StatelessWidget {
  final IgtTaskConfig config;
  final bool isInComboMode;
  final void Function(Map<String, dynamic> data)? onCompleted;
  final String? teachingVideoAsset;
  final String? startButtonLabel;
  final bool previewOnly;
  const IgtTutorialView({
    super.key,
    required this.config,
    this.isInComboMode = false,
    this.onCompleted,
    this.teachingVideoAsset,
    this.startButtonLabel,
    this.previewOnly = false,
  });

  Future<void> _start(BuildContext context) async {
    await startParadigmFromTutorial(
      context,
      gamePage: IgtGameEngine(
        config: config,
        isInComboMode: isInComboMode,
        onCompleted: onCompleted,
        teachingMaterialId: teachingVideoAsset == null
            ? 'igt_text_neutral_v1'
            : 'igt_video_rule_disclosure_v1',
      ),
      teachingVideoAsset: teachingVideoAsset,
      previewOnly: previewOnly,
      onPreviewCompleted: onCompleted,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ParadigmTutorialPage(
      automaticallyImplyLeading: !isInComboMode,
      startButtonLabel: startButtonLabel ??
          (teachingVideoAsset == null ? '进入范式练习和范式' : '进入教学视频'),
      title: '爱荷华赌博',
      subtitle: '反复从四副牌里选一副，有的牌长期更划算，有的短期诱人但长期吃亏。',
      steps: [
        '屏幕上有 A、B、C、D 四副牌，每次请选其中一副。',
        '选完后会显示你赢或输了多少「游戏币」，余额会更新。',
        '规则不会提前告诉你，只能通过多次选择慢慢摸索。',
        '起始有 ${config.startingMoney} 游戏币，结束时余额越高越好。',
        if (config.hideFormalProgress) '任务会连续进行多次选择，达到预定次数后自动结束。',
        '没有「撤销」：选完就进入下一次。',
      ],
      tip: '不要只盯最近一次输赢，留意哪副牌长期更稳。',
      onStart: _start,
    );
  }
}

class IgtGameEngine extends StatefulWidget {
  final IgtTaskConfig config;
  final bool isInComboMode;
  final void Function(Map<String, dynamic> data)? onCompleted;
  final String teachingMaterialId;
  const IgtGameEngine({
    super.key,
    required this.config,
    this.isInComboMode = false,
    this.onCompleted,
    this.teachingMaterialId = 'igt_text_neutral_v1',
  });

  @override
  State<IgtGameEngine> createState() => _IgtGameEngineState();
}

class _IgtGameEngineState extends State<IgtGameEngine> {
  late final List<IgtChoiceSpec> _schedule;
  int _scheduleIndex = 0;
  bool _isRunning = true;
  int _money = 0;
  String? _lastFeedback;
  Color _feedbackColor = Colors.transparent;
  final List<IgtTrialData> _completed = [];
  final IgtBehaviorController _controller = IgtBehaviorController();
  DateTime? _sessionStart;
  final _rng = Random();
  final Map<String, int> _deckDrawCounts = {'A': 0, 'B': 0, 'C': 0, 'D': 0};
  bool _acceptingChoice = true;

  @override
  void initState() {
    super.initState();
    _sessionStart = DateTime.now();
    _money = widget.config.startingMoney;
    _schedule = widget.config.buildFullSchedule();
    ParadigmEegSessionTracker.instance.startSession(
      paradigmName: 'IGT',
      sessionId: _sessionStart!.millisecondsSinceEpoch.toString(),
      totalBlocks: widget.config.totalBlocks,
      guineaPigId: GuineaPigCtl.instance.getCurrentGuineaPig().data?.id,
    );
  }

  IgtChoiceSpec? get _currentSpec =>
      _scheduleIndex < _schedule.length ? _schedule[_scheduleIndex] : null;

  Future<void> _onDeckTap(String deckId) async {
    if (!_isRunning || !_acceptingChoice || _scheduleIndex >= _schedule.length)
      return;
    final deckDrawIndex = _deckDrawCounts[deckId] ?? 0;
    if (widget.config.useClassicPayoffSchedule &&
        deckDrawIndex >= widget.config.maxDrawsPerDeck) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('这副牌已经抽完，请选择其他牌堆')),
      );
      return;
    }
    _acceptingChoice = false;
    final spec = _schedule[_scheduleIndex];
    final choiceOnset = DateTime.now().millisecondsSinceEpoch;
    final isBad = deckId == 'A' || deckId == 'B';
    final clarity = spec.penaltyClarity;
    var winAmount = 0;
    var punishAmount = 0;
    if (widget.config.useClassicPayoffSchedule) {
      final payoff = widget.config.payoffForDeck(deckId, deckDrawIndex);
      winAmount = payoff.reward;
      punishAmount = payoff.penalty;
    } else {
      final winBase =
          isBad ? widget.config.baseWinBad : widget.config.baseWinGood;
      winAmount = winBase + (_rng.nextInt(10) - 5);
      if (_rng.nextDouble() < widget.config.punishProbability) {
        punishAmount = isBad
            ? (winAmount * clarity * (0.8 + _rng.nextDouble() * 0.4)).round()
            : (winAmount * (0.2 + _rng.nextDouble())).round();
      }
    }
    final net = winAmount - punishAmount;
    _deckDrawCounts[deckId] = deckDrawIndex + 1;
    setState(() {
      _money += net;
      _lastFeedback = punishAmount > 0
          ? '赢 +$winAmount　罚 -$punishAmount　净 ${net >= 0 ? "+$net" : net}'
          : '赢 +$winAmount';
      _feedbackColor = net >= 0 ? Colors.green : Colors.red;
    });
    await WidgetsBinding.instance.endOfFrame;
    final feedbackOnset = DateTime.now().millisecondsSinceEpoch;
    await Future.delayed(
        Duration(milliseconds: widget.config.feedbackDurationMs));
    final feedbackEnd = DateTime.now().millisecondsSinceEpoch;
    _completed.add(IgtTrialData(
      trialIndex: _completed.length,
      blockIndex: spec.blockIndex,
      isPractice: spec.isPractice,
      deckId: deckId,
      isBadDeck: isBad,
      netChange: net,
      balanceAfter: _money,
      penaltyClarity: clarity,
      rewardAmount: winAmount,
      penaltyAmount: punishAmount,
      deckDrawIndex: deckDrawIndex + 1,
      choiceOnset: choiceOnset,
      feedbackOnset: feedbackOnset,
      feedbackEnd: feedbackEnd,
      phaseMarkers: [
        IgtPhaseMarker(
            phase: 'choice_onset',
            onsetMs: choiceOnset,
            meta: {'deck': deckId}),
        IgtPhaseMarker(
            phase: 'reward_onset',
            onsetMs: feedbackOnset,
            meta: {'reward': winAmount}),
        if (punishAmount > 0)
          IgtPhaseMarker(
              phase: 'penalty_onset',
              onsetMs: feedbackOnset,
              meta: {'penalty': punishAmount}),
        IgtPhaseMarker(
            phase: 'feedback_onset',
            onsetMs: feedbackOnset,
            meta: {'net': net}),
        IgtPhaseMarker(
            phase: 'feedback_end', onsetMs: feedbackEnd, meta: {'net': net}),
      ],
    ));
    _scheduleIndex++;
    if (_scheduleIndex >= _schedule.length) {
      if (mounted) setState(() => _lastFeedback = null);
      await _finishGame('完成所有选择');
      return;
    }
    if (mounted) setState(() => _lastFeedback = null);
    _acceptingChoice = true;
  }

  Future<void> _finishGame(String reason) async {
    if (!_isRunning) return;
    _isRunning = false;
    await ParadigmEegSessionTracker.instance
        .recordBlockEndAndWriteManifest(blockIndex: widget.config.totalBlocks);
    final recordingPath = GlobalStates.instance.currentRecord?.storagePath;
    await RecordManager.instance.safeStopRecord();
    final startMs = _sessionStart!.millisecondsSinceEpoch;
    final trials = List<IgtTrialData>.from(_completed);
    final report = IgtReportData(
      recordId: DateTime.now().millisecondsSinceEpoch.toString(),
      guineaPigId: GuineaPigCtl.instance.getCurrentGuineaPig().data?.id,
      sessionId: startMs.toString(),
      startTime: startMs,
      endTime: DateTime.now().millisecondsSinceEpoch,
      totalChoices: trials.length,
      finalBalance: _money,
      badDeckChoices: trials.where((t) => t.isBadDeck).length,
      goodDeckChoices: trials.where((t) => !t.isBadDeck).length,
      sessionMeta: {
        'schemaVersion': 2,
        'presetLabel': widget.config.presetLabel,
        'endReason': reason,
        'protocolId': widget.config.useClassicPayoffSchedule
            ? 'igt_classic_10_card_schedule_repeated_v1'
            : 'igt_legacy_random_penalty',
        'teachingMaterialId': widget.teachingMaterialId,
        'useClassicPayoffSchedule': widget.config.useClassicPayoffSchedule,
        'feedbackDurationMs': widget.config.feedbackDurationMs,
        'maxDrawsPerDeck': widget.config.maxDrawsPerDeck,
      },
      trials: trials,
    );
    final eegBlocks = ParadigmEegSessionTracker.instance.blocks
        .map((block) => Map<String, dynamic>.from(block))
        .toList();
    final patientName = GuineaPigCtl.instance.getCurrentGuineaPig().data?.name;
    final eegMeta =
        ParadigmEegSessionTracker.instance.buildTrialsDataMetaExtension();
    String? localRecordId;
    if (report.guineaPigId != null && report.guineaPigId!.isNotEmpty) {
      ParadigmEegSessionTracker.instance.setBehavioralRecordId(report.recordId);
      localRecordId = await _controller.saveToLocal(report);
      if (recordingPath != null && patientName != null) {
        await ParadigmEegSessionTracker.instance
            .writeSessionManifestTo(recordingPath);
        await _controller.saveToRecordingFolder(
            report, recordingPath, patientName,
            eegSessionMeta: eegMeta);
      }
      await _controller.uploadToCloud(localRecordId, eegSessionMeta: eegMeta);
    }

    if (widget.isInComboMode && widget.onCompleted != null) {
      ParadigmEegSessionTracker.instance.clear();
      if (!mounted) return;
      final cb = widget.onCompleted!;
      Navigator.of(context).pop();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        cb({
          'paradigmId': 'igt',
          'name': 'IGT 爱荷华赌博',
          'recordId': report.recordId,
          'localRecordId': localRecordId,
          'sessionId': report.sessionId,
          'totalChoices': report.totalChoices,
          'finalBalance': report.finalBalance,
          'eegBlockManifests': eegMeta['eegBlockManifests'],
        });
      });
      return;
    }

    ParadigmDisplayEegResult? eegResult;
    String? eegProcessingError;
    try {
      final eegInput = await ParadigmEegCsvLoader.load(
        blocks: eegBlocks,
        trials: igtTrialsToOnsets(report.trials),
        recordingPath: recordingPath,
        paradigmLabel: 'IGT',
      );
      eegResult = await ParadigmDisplayEegProcessor.processForReport(
        eegInput.eeg,
        eegInput.epochs,
        ParadigmDisplayEegProfile.igt,
      );
    } catch (error) {
      eegProcessingError = error.toString();
    }

    ParadigmEegSessionTracker.instance.clear();
    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => IgtCombinedReportView(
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
    return PopScope(
      canPop: false,
      child: Scaffold(
        appBar: AppBar(
          title: Text(spec == null
              ? 'IGT'
              : widget.config.hideFormalProgress && !spec.isPractice
                  ? 'IGT 爱荷华赌博'
                  : '${spec.isPractice ? "练习" : "Block ${spec.blockIndex}"} · $_scheduleIndex/${_schedule.length}'),
          leading: IconButton(
              icon: const Icon(Icons.close),
              onPressed: () => _finishGame('用户退出')),
        ),
        body: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              color: Colors.white,
              width: double.infinity,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('当前资金',
                          style: TextStyle(color: Colors.grey, fontSize: 13)),
                      Text('\$$_money',
                          style: const TextStyle(
                              fontSize: 28, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  if (spec != null && !widget.config.useClassicPayoffSchedule)
                    Text('清晰度 ${spec.penaltyClarity.toStringAsFixed(1)}',
                        style: const TextStyle(
                            color: AppStyle.textSub, fontSize: 13)),
                ],
              ),
            ),
            Expanded(
              child: Stack(
                alignment: Alignment.center,
                children: [
                  if (_lastFeedback != null)
                    Text(
                      _lastFeedback!,
                      style: TextStyle(
                          fontSize: 48,
                          fontWeight: FontWeight.bold,
                          color: _feedbackColor),
                    )
                  else
                    const Text(
                      '请从下方选择一副牌',
                      style: TextStyle(fontSize: 16, color: AppStyle.textSub),
                    ),
                ],
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    const gap = 10.0;
                    final cardW = (constraints.maxWidth - gap * 3) / 4;
                    final cardH = cardW * 1.42;
                    final showHint = spec?.isPractice ?? false;
                    return Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: ['A', 'B', 'C', 'D'].map((id) {
                        final isLast = id == 'D';
                        return Padding(
                          padding: EdgeInsets.only(right: isLast ? 0 : gap),
                          child: _IgtDeckCard(
                            deckId: id,
                            width: cardW,
                            height: cardH,
                            isRisky: id == 'A' || id == 'B',
                            showHint: showHint &&
                                !widget.config.useClassicPayoffSchedule,
                            neutralAppearance:
                                widget.config.useClassicPayoffSchedule,
                            onTap: () => _onDeckTap(id),
                          ),
                        );
                      }).toList(),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 扑克牌风格的 IGT 牌堆选项（底栏四选一，与 WCST 分类键布局一致）。
class _IgtDeckCard extends StatelessWidget {
  final String deckId;
  final double width;
  final double height;
  final bool isRisky;
  final bool showHint;
  final bool neutralAppearance;
  final VoidCallback onTap;

  const _IgtDeckCard({
    required this.deckId,
    required this.width,
    required this.height,
    required this.isRisky,
    required this.showHint,
    this.neutralAppearance = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final accent = neutralAppearance
        ? const Color(0xFF334155)
        : isRisky
            ? const Color(0xFFB71C1C)
            : const Color(0xFF1B5E20);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Ink(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: accent.withOpacity(0.35), width: 1.5),
            boxShadow: const [
              BoxShadow(
                  color: Colors.black12, blurRadius: 8, offset: Offset(0, 3)),
            ],
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(9),
                  child:
                      CustomPaint(painter: _IgtCardBackPainter(accent: accent)),
                ),
              ),
              Positioned(
                left: 6,
                top: 4,
                child: Text(
                  deckId,
                  style: TextStyle(
                    fontSize: width * 0.28,
                    fontWeight: FontWeight.w800,
                    color: accent,
                    height: 1,
                  ),
                ),
              ),
              Positioned(
                right: 6,
                bottom: 4,
                child: Transform.rotate(
                  angle: pi,
                  child: Text(
                    deckId,
                    style: TextStyle(
                      fontSize: width * 0.28,
                      fontWeight: FontWeight.w800,
                      color: accent,
                      height: 1,
                    ),
                  ),
                ),
              ),
              if (showHint)
                Center(
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.88),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      isRisky ? '高奖高罚' : '低奖低罚',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: width * 0.11,
                          color: accent,
                          fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _IgtCardBackPainter extends CustomPainter {
  final Color accent;

  _IgtCardBackPainter({required this.accent});

  @override
  void paint(Canvas canvas, Size size) {
    final bg = Paint()..color = accent.withOpacity(0.06);
    canvas.drawRect(Offset.zero & size, bg);

    final line = Paint()
      ..color = accent.withOpacity(0.14)
      ..strokeWidth = 1.2;
    const step = 10.0;
    for (var x = -size.height; x < size.width + size.height; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x + size.height, size.height), line);
      canvas.drawLine(Offset(x, size.height), Offset(x + size.height, 0), line);
    }

    final center = Offset(size.width / 2, size.height / 2);
    final diamond = Paint()
      ..color = accent.withOpacity(0.22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final r = size.shortestSide * 0.18;
    final path = Path()
      ..moveTo(center.dx, center.dy - r)
      ..lineTo(center.dx + r, center.dy)
      ..lineTo(center.dx, center.dy + r)
      ..lineTo(center.dx - r, center.dy)
      ..close();
    canvas.drawPath(path, diamond);
  }

  @override
  bool shouldRepaint(covariant _IgtCardBackPainter old) => old.accent != accent;
}

class IgtReportView extends StatelessWidget {
  final IgtReportData report;
  final String endReason;
  const IgtReportView(
      {super.key, required this.report, required this.endReason});

  @override
  Widget build(BuildContext context) {
    final prudent = report.goodDeckChoices;
    final risky = report.badDeckChoices;
    final prudentPct =
        report.totalChoices > 0 ? prudent / report.totalChoices * 100 : 0.0;
    return ParadigmParticipantReportPage(
      taskTitle: '爱荷华赌博 IGT',
      domainLine: '评估在不确定奖惩下的决策学习与风险权衡，是决策神经科学标志任务',
      endReason: endReason,
      accentStart: const Color(0xFF059669),
      accentEnd: const Color(0xFF047857),
      heroLabel: '最终资金',
      heroValue: '\$${report.finalBalance}',
      heroHint: '长期收益取决于能否逐渐偏向稳健牌组',
      summaryMetrics: [
        ParadigmReportMetric(
          label: '总选择次数',
          value: '${report.totalChoices}',
          icon: Icons.style_outlined,
        ),
        ParadigmReportMetric(
          label: '稳健牌组选择',
          value: '$prudent 次',
          hint: '约占 ${prudentPct.toStringAsFixed(0)}%',
          icon: Icons.trending_up,
          accent: const Color(0xFF059669),
        ),
        ParadigmReportMetric(
          label: '高风险牌组选择',
          value: '$risky 次',
          hint: '文献中用于刻画冲动与学习曲线',
          icon: Icons.warning_amber_outlined,
          accent: const Color(0xFFD97706),
        ),
      ],
      insightLines: const [
        '任务模拟真实生活中的「高收益伴随高损失」决策情境。',
        'IGT 被广泛用于成瘾、前额叶损伤与情绪决策研究，您的选择序列具有重要科学价值。',
      ],
      onDone: () => Navigator.pop(context),
    );
  }
}
