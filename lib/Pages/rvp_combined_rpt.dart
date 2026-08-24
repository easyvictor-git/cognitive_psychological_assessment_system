import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../Common/Algorithms/paradigm_display_eeg.dart';
import '../Common/Utils/paradigm_insight_copy.dart';
import '../Controller/rvp_behavior_controller.dart';
import 'package:cognitive_psychological_assessment_system/Pages/paradigm_display_report.dart';

ParadigmDisplayReportModel buildRvpReportModel({
  required RvpReportData report,
  required ParadigmDisplayEegResult? eegResult,
  required String? eegProcessingError,
  required String endReason,
}) {
  final formal = report.trials.where((t) => !t.isPractice).toList();
  final hits = formal.where((t) => t.trialType == 'hit').toList();
  final misses = formal.where((t) => t.trialType == 'miss').toList();
  final fas = formal.where((t) => t.trialType == 'false_alarm').toList();
  final crs = formal.where((t) => t.trialType == 'correct_rejection').toList();
  final hitCount = hits.length;
  final missCount = misses.length;
  final faCount = fas.length;
  final anchors = hitCount + missCount;
  final hitRate = anchors == 0 ? 0.0 : hitCount / anchors;
  final correctRejectionCount = crs.length;
  final nonTargets = math.max(1, correctRejectionCount + faCount);
  final faRate = faCount / nonTargets;
  final aPrime = RvpBehaviorController.computeAPrime(
        hitCount,
        missCount,
        faCount,
        correctRejectionCount,
      ) ??
      0.5;
  final hitRts =
      hits.where((t) => t.rt != null).map((t) => t.rt!.toDouble()).toList();
  final medianRt = medianOf(hitRts);
  final rtCv = cvOf(hitRts);

  final axes = [
    DisplayRadarAxis(
      label: '辨别能力',
      score: referencePercentile(aPrime, mean: 0.90, sd: 0.08),
    ),
    DisplayRadarAxis(
      label: '目标捕获',
      score: referencePercentile(hitRate, mean: 0.80, sd: 0.12),
    ),
    DisplayRadarAxis(
      label: '反应抑制',
      score: referencePercentile(
        faRate,
        mean: 0.05,
        sd: 0.04,
        higherIsBetter: false,
      ),
    ),
    DisplayRadarAxis(
      label: '加工速度',
      score: referencePercentile(
        medianRt <= 0 ? 420 : medianRt,
        mean: 420,
        sd: 80,
        higherIsBetter: false,
      ),
    ),
    DisplayRadarAxis(
      label: '注意稳定',
      score: referencePercentile(
        rtCv <= 0 ? 0.22 : rtCv,
        mean: 0.22,
        sd: 0.07,
        higherIsBetter: false,
      ),
    ),
  ];
  return ParadigmDisplayReportModel(
    title: 'RVP 评估报告',
    appBarTitle: 'RVP 行为与脑电报告',
    startTimeMs: report.startTime,
    endReason: endReason,
    radarAxes: axes,
    insightPrimary: ParadigmInsightCopy.primary(
      axes: axes,
      radarAbility: const {
        '辨别能力': '目标辨别能力',
        '目标捕获': '持续注意捕获',
        '反应抑制': '虚报抑制能力',
        '加工速度': '信息加工速度',
        '注意稳定': '注意稳定性',
      },
      behaviorName: '虚报率',
      behaviorRaw: faRate,
      behaviorMean: 0.05,
      behaviorSd: 0.04,
      behaviorHigherIsBetter: false,
      behaviorAbility: '虚报控制能力',
      avoidRadarLabels: const {'反应抑制'},
    ),
    insightEeg: ParadigmInsightCopy.eeg(
      hasEeg: eegResult != null,
      markerName: 'P3顶叶激活',
      side: ParadigmInsightCopy.eegSideFromResult(eegResult),
      higherIsBetter: true,
      ability: '目标检测相关神经应答',
    ),
    outcomeTitle: '目标检测 / 虚报结局',
    outcomes: [
      DisplayOutcomeRow(
        label: '目标',
        goodLabel: '命中 $hitCount',
        badLabel: '漏报 $missCount',
        goodRate: hitRate,
        goodColor: const Color(0xFF16A34A),
      ),
      DisplayOutcomeRow(
        label: '抑制',
        goodLabel: '正确抑制 $correctRejectionCount',
        badLabel: '虚报 $faCount',
        goodRate: (1 - faRate).clamp(0.0, 1.0),
        goodColor: const Color(0xFF0891B2),
      ),
    ],
    miniMetrics: [
      ('A′', aPrime.toStringAsFixed(2)),
      ('命中 RT', '${medianRt.toStringAsFixed(0)} ms'),
      ('数字流', '${report.totalDigits}'),
    ],
    behaviorChart2: () {
      final blocks = formal.map((t) => t.blockIndex).toSet().toList()..sort();
      final pts = <DisplayChartPoint>[];
      for (var i = 0; i < blocks.length; i++) {
        final group = formal.where((t) => t.blockIndex == blocks[i]).toList();
        final hitN = group.where((t) => t.trialType == 'hit').length;
        final missN = group.where((t) => t.trialType == 'miss').length;
        final anchors = hitN + missN;
        final rate = anchors == 0 ? 0.0 : hitN / anchors;
        pts.add(DisplayChartPoint(i.toDouble(), rate * 100));
      }
      return DisplayLineSeriesChart(
        title: '区块命中率',
        legend: '绿：各 block 命中率（hit/(hit+miss)）',
        yLabel: '%',
        categoryLabels: [for (final b in blocks) 'B$b'],
        series: [
          DisplayChartSeries(
            name: '命中率',
            color: const Color(0xFF16A34A),
            points: pts,
          ),
        ],
      );
    }(),
    focusErpLabel: '目标锚点',
    controlErpLabel: '非目标数字',
    eegResult: eegResult,
    eegProcessingError: eegProcessingError,
  );
}

List<ParadigmTrialOnset> rvpTrialsToOnsets(List<RvpTrialData> trials) {
  return trials
      .where((t) =>
          t.digitOnset != null &&
          (t.isTargetAnchor || t.trialType == 'correct_rejection'))
      .map(
        (t) => ParadigmTrialOnset(
          blockIndex: t.blockIndex,
          stimulusOnset: t.digitOnset!,
          isFocus: t.isTargetAnchor,
          isCorrect: t.trialType == 'hit' || t.trialType == 'correct_rejection',
          isPractice: t.isPractice,
        ),
      )
      .toList();
}

class RvpCombinedReportView extends StatelessWidget {
  final RvpReportData report;
  final ParadigmDisplayEegResult? eegResult;
  final String? eegProcessingError;
  final String endReason;

  const RvpCombinedReportView({
    super.key,
    required this.report,
    required this.eegResult,
    required this.eegProcessingError,
    this.endReason = '完成测评',
  });

  @override
  Widget build(BuildContext context) {
    return ParadigmCombinedReportView(
      model: buildRvpReportModel(
        report: report,
        eegResult: eegResult,
        eegProcessingError: eegProcessingError,
        endReason: endReason,
      ),
    );
  }
}

class RvpReportDebugView extends StatefulWidget {
  const RvpReportDebugView({super.key});

  @override
  State<RvpReportDebugView> createState() => _RvpReportDebugViewState();
}

class _RvpReportDebugViewState extends State<RvpReportDebugView> {
  ParadigmDisplayEegResult? _result;
  late final RvpReportData _report;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now().millisecondsSinceEpoch;
    final trials = <RvpTrialData>[];
    for (var i = 0; i < 40; i++) {
      final type = i % 5 == 0
          ? 'miss'
          : i % 7 == 0
              ? 'false_alarm'
              : 'hit';
      trials.add(RvpTrialData(
        trialIndex: i + 1,
        blockIndex: i < 20 ? 1 : 2,
        isPractice: false,
        trialType: type,
        targetSequenceKey: type == 'false_alarm' ? null : '3-5-7',
        anchorDigit: 7,
        digitOnset: now + i * 900,
        responseOnset: type == 'miss' ? null : now + i * 900 + 380,
        rt: type == 'hit'
            ? 360 + i % 100
            : (type == 'false_alarm' ? 280 : null),
        globalDigitIndex: i * 3 + 2,
      ));
    }
    final hits = trials.where((t) => t.trialType == 'hit').length;
    final misses = trials.where((t) => t.trialType == 'miss').length;
    final fas = trials.where((t) => t.trialType == 'false_alarm').length;
    _report = RvpReportData(
      recordId: 'debug_rvp',
      guineaPigId: 'debug',
      sessionId: '$now',
      startTime: now,
      endTime: now + 50000,
      totalDigits: 240,
      anchorCount: hits + misses,
      hitCount: hits,
      missCount: misses,
      falseAlarmCount: fas,
      totalBlocks: 2,
      sessionMeta: const {'paradigmName': 'RVP'},
      trials: trials,
    );
    _load();
  }

  Future<void> _load() async {
    final result = await ParadigmDisplayEegProcessor.processFromMock(
      ParadigmDisplayEegProfile.rvp,
    );
    if (mounted) setState(() => _result = result);
  }

  @override
  Widget build(BuildContext context) {
    return ParadigmCombinedReportView(
      model: buildRvpReportModel(
        report: _report,
        eegResult: _result,
        eegProcessingError: null,
        endReason: '调试预览',
      ),
    );
  }
}
