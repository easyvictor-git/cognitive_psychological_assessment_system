import 'package:flutter/material.dart';

import '../Common/Algorithms/paradigm_display_eeg.dart';
import '../Common/Utils/paradigm_insight_copy.dart';
import '../Controller/dotprobe_behavior_controller.dart';
import 'package:cognitive_psychological_assessment_system/Pages/paradigm_display_report.dart';

ParadigmDisplayReportModel buildDotProbeReportModel({
  required DotProbeReportData report,
  required ParadigmDisplayEegResult? eegResult,
  required String? eegProcessingError,
  required String endReason,
}) {
  final formal = report.trials.where((t) => !t.isPractice).toList();
  final cong = formal.where((t) => t.condition == 'congruent').toList();
  final incong = formal.where((t) => t.condition == 'incongruent').toList();
  final congOk = cong.where((t) => t.isCorrect && !t.isMiss).length;
  final incongOk = incong.where((t) => t.isCorrect && !t.isMiss).length;
  final congAcc = cong.isEmpty ? 0.0 : congOk / cong.length;
  final incongAcc = incong.isEmpty ? 0.0 : incongOk / incong.length;
  final overallAcc = formal.isEmpty
      ? 0.0
      : formal.where((t) => t.isCorrect && !t.isMiss).length / formal.length;
  final missRate = formal.isEmpty
      ? 0.0
      : formal.where((t) => t.isMiss).length / formal.length;
  final congRts = cong
      .where((t) => t.isCorrect && !t.isMiss && t.rt != null)
      .map((t) => t.rt!.toDouble())
      .toList();
  final incongRts = incong
      .where((t) => t.isCorrect && !t.isMiss && t.rt != null)
      .map((t) => t.rt!.toDouble())
      .toList();
  final bias = report.attentionBiasRtMs ??
      (incongRts.isEmpty || congRts.isEmpty
          ? 0.0
          : medianOf(incongRts) - medianOf(congRts));
  final allRts = formal
      .where((t) => t.isCorrect && !t.isMiss && t.rt != null)
      .map((t) => t.rt!.toDouble())
      .toList();
  final medianRt = medianOf(allRts);
  final rtCv = cvOf(allRts);

  final axes = [
    DisplayRadarAxis(
      label: '偏向方向',
      score: referencePercentile(
        bias.abs() <= 0 ? 12 : bias.abs(),
        mean: 25,
        sd: 20,
        higherIsBetter: false,
      ),
    ),
    DisplayRadarAxis(
      label: '定位准确',
      score: referencePercentile(overallAcc, mean: 0.95, sd: 0.05),
    ),
    DisplayRadarAxis(
      label: '反应速度',
      score: referencePercentile(
        medianRt <= 0 ? 420 : medianRt,
        mean: 420,
        sd: 70,
        higherIsBetter: false,
      ),
    ),
    DisplayRadarAxis(
      label: '注意稳定',
      score: referencePercentile(
        rtCv <= 0 ? 0.20 : rtCv,
        mean: 0.20,
        sd: 0.06,
        higherIsBetter: false,
      ),
    ),
    DisplayRadarAxis(
      label: '漏答控制',
      score: referencePercentile(
        missRate,
        mean: 0.05,
        sd: 0.04,
        higherIsBetter: false,
      ),
    ),
  ];

  return ParadigmDisplayReportModel(
    title: 'Dot-Probe 评估报告',
    appBarTitle: 'Dot-Probe 行为与脑电报告',
    startTimeMs: report.startTime,
    endReason: endReason,
    radarAxes: axes,
    insightPrimary: ParadigmInsightCopy.primary(
      axes: axes,
      radarAbility: {
        '偏向方向': bias >= 0 ? '情绪趋向偏向' : '情绪回避偏向',
        '定位准确': '探针定位准确性',
        '反应速度': '信息加工速度',
        '注意稳定': '注意稳定性',
        '漏答控制': '漏答控制能力',
      },
      behaviorName: '偏向方向',
      behaviorRaw: bias,
      behaviorMean: 0,
      behaviorSd: 25,
      behaviorHigherIsBetter: false,
      behaviorAbility: bias >= 0 ? '情绪趋向注意偏向' : '情绪回避注意偏向',
      avoidRadarLabels: const {'偏向方向'},
    ),
    insightEeg: ParadigmInsightCopy.eeg(
      hasEeg: eegResult != null,
      markerName: 'P3注意分配激活',
      side: ParadigmInsightCopy.eegSideFromResult(eegResult),
      higherIsBetter: true,
      ability: '注意偏向相关神经应答',
    ),
    outcomeTitle: '一致 / 不一致 探针结局',
    outcomes: [
      DisplayOutcomeRow(
        label: '一致',
        goodLabel: '正确 $congOk',
        badLabel: '错误 ${cong.length - congOk}',
        goodRate: congAcc,
        goodColor: const Color(0xFF16A34A),
      ),
      DisplayOutcomeRow(
        label: '不一致',
        goodLabel: '正确 $incongOk',
        badLabel: '错误 ${incong.length - incongOk}',
        goodRate: incongAcc,
        goodColor: const Color(0xFF0891B2),
      ),
    ],
    miniMetrics: [
      ('偏向方向', '${bias >= 0 ? '+' : ''}${bias.toStringAsFixed(0)} ms'),
      ('正确率', '${(overallAcc * 100).toStringAsFixed(1)}%'),
      ('探针 RT', '${medianRt.toStringAsFixed(0)} ms'),
    ],
    rtTrendTitle: '探针反应速度与偏向过程',
    rtTrendLegend: '绿：一致正确　青：不一致正确　橙：错误/漏答',
    rtPoints: [
      for (var i = 0; i < formal.length; i++)
        DisplayRtPoint(
          index: i,
          rt: formal[i].rt?.toDouble(),
          nullBand: (formal[i].isMiss || formal[i].rt == null) ? 0.42 : 0.08,
          color: !(formal[i].isCorrect && !formal[i].isMiss)
              ? const Color(0xFFF97316)
              : formal[i].condition == 'incongruent'
                  ? const Color(0xFF0891B2)
                  : const Color(0xFF16A34A),
        ),
    ],
    focusErpLabel: '不一致正确',
    controlErpLabel: '一致正确',
    eegResult: eegResult,
    eegProcessingError: eegProcessingError,
  );
}

List<ParadigmTrialOnset> dotProbeTrialsToOnsets(List<DotProbeTrialData> trials) {
  return trials
      .where((t) => t.probeOnset != null)
      .map(
        (t) => ParadigmTrialOnset(
          blockIndex: t.blockIndex,
          stimulusOnset: t.probeOnset!,
          isFocus: t.condition == 'incongruent',
          isCorrect: t.isCorrect && !t.isMiss,
          isPractice: t.isPractice,
        ),
      )
      .toList();
}

class DotProbeCombinedReportView extends StatelessWidget {
  final DotProbeReportData report;
  final ParadigmDisplayEegResult? eegResult;
  final String? eegProcessingError;
  final String endReason;

  const DotProbeCombinedReportView({
    super.key,
    required this.report,
    required this.eegResult,
    required this.eegProcessingError,
    required this.endReason,
  });

  @override
  Widget build(BuildContext context) {
    return ParadigmCombinedReportView(
      model: buildDotProbeReportModel(
        report: report,
        eegResult: eegResult,
        eegProcessingError: eegProcessingError,
        endReason: endReason,
      ),
    );
  }
}

class DotProbeReportDebugView extends StatefulWidget {
  const DotProbeReportDebugView({super.key});

  @override
  State<DotProbeReportDebugView> createState() =>
      _DotProbeReportDebugViewState();
}

class _DotProbeReportDebugViewState extends State<DotProbeReportDebugView> {
  ParadigmDisplayEegResult? _result;
  late final DotProbeReportData _report;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now().millisecondsSinceEpoch;
    final trials = List.generate(40, (i) {
      final incongruent = i % 2 == 1;
      final correct = i % 12 != 0;
      return DotProbeTrialData(
        trialIndex: i + 1,
        blockIndex: i < 20 ? 1 : 2,
        isPractice: false,
        stimDurationMs: 500,
        condition: incongruent ? 'incongruent' : 'congruent',
        emotionalWord: '疼痛',
        neutralWord: '桌子',
        emotionalSide: 'left',
        probeSide: incongruent ? 'right' : 'left',
        responseSide: correct
            ? (incongruent ? 'right' : 'left')
            : (incongruent ? 'left' : 'right'),
        isCorrect: correct,
        isMiss: false,
        probeOnset: now + i * 1400,
        trialEnd: now + i * 1400 + 800,
        rt: correct ? (incongruent ? 430 + i % 80 : 400 + i % 70) : null,
        trialSeed: i,
      );
    });
    _report = DotProbeReportData(
      recordId: 'debug_dotprobe',
      guineaPigId: 'debug',
      sessionId: '$now',
      startTime: now,
      endTime: now + 60000,
      totalTrials: trials.length,
      formalTrials: trials.length,
      practiceTrials: 0,
      sessionMeta: const {'paradigmName': 'DOTPROBE'},
      trials: trials,
      summaryByCondition:
          DotProbeBehaviorController.computeSummaryByCondition(trials),
      attentionBiasRtMs:
          DotProbeBehaviorController.computeAttentionBiasRt(trials),
    );
    _load();
  }

  Future<void> _load() async {
    final result = await ParadigmDisplayEegProcessor.processFromMock(
      ParadigmDisplayEegProfile.dotprobe,
    );
    if (mounted) setState(() => _result = result);
  }

  @override
  Widget build(BuildContext context) {
    return ParadigmCombinedReportView(
      model: buildDotProbeReportModel(
        report: _report,
        eegResult: _result,
        eegProcessingError: null,
        endReason: '调试预览',
      ),
    );
  }
}
