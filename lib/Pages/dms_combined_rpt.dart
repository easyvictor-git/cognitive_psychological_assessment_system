import 'dart:math';

import 'package:flutter/material.dart';

import '../Common/Algorithms/paradigm_display_eeg.dart';
import '../Common/Utils/paradigm_insight_copy.dart';
import '../Controller/dms_behavior_controller.dart';
import 'package:cognitive_psychological_assessment_system/Pages/paradigm_display_report.dart';

ParadigmDisplayReportModel buildDmsReportModel({
  required DmsReportData report,
  required ParadigmDisplayEegResult? eegResult,
  required String? eegProcessingError,
  required String endReason,
}) {
  final formal = report.trials.where((t) => !t.isPractice).toList();
  final match = formal.where((t) => t.isMatch).toList();
  final nonMatch = formal.where((t) => !t.isMatch).toList();
  final matchOk = match.where((t) => t.isCorrect && !t.isMiss).length;
  final nonMatchOk = nonMatch.where((t) => t.isCorrect && !t.isMiss).length;
  final matchAcc = match.isEmpty ? 0.0 : matchOk / match.length;
  final nonMatchAcc = nonMatch.isEmpty ? 0.0 : nonMatchOk / nonMatch.length;
  final overallAcc = formal.isEmpty
      ? 0.0
      : formal.where((t) => t.isCorrect && !t.isMiss).length / formal.length;
  final correctRts = formal
      .where((t) => t.isCorrect && !t.isMiss && t.rt != null)
      .map((t) => t.rt!.toDouble())
      .toList();
  final medianRt = medianOf(correctRts);
  final longDelay = formal.where((t) => t.delaySec >= 4).toList();
  final shortDelay = formal.where((t) => t.delaySec < 4).toList();
  final longAcc = longDelay.isEmpty
      ? overallAcc
      : longDelay.where((t) => t.isCorrect && !t.isMiss).length / longDelay.length;
  final shortAcc = shortDelay.isEmpty
      ? overallAcc
      : shortDelay.where((t) => t.isCorrect && !t.isMiss).length / shortDelay.length;
  final retentionGap = shortAcc - longAcc;

  // Error recovery after previous error; reset across blocks.
  var afterErr = 0;
  var recoverOk = 0;
  for (var i = 1; i < formal.length; i++) {
    if (formal[i].blockIndex != formal[i - 1].blockIndex) continue;
    final prevErr = !(formal[i - 1].isCorrect && !formal[i - 1].isMiss);
    if (!prevErr) continue;
    afterErr++;
    if (formal[i].isCorrect && !formal[i].isMiss) recoverOk++;
  }
  final errorRecovery = afterErr == 0 ? 0.8 : recoverOk / afterErr;

  final hit = (matchOk + 0.5) / (match.length + 1);
  final fa = ((nonMatch.length - nonMatchOk) + 0.5) / (nonMatch.length + 1);
  final dPrime = match.isEmpty || nonMatch.isEmpty
      ? 0.0
      : _approxZ(hit) - _approxZ(fa);

  final axes = [
    DisplayRadarAxis(
      label: '识别准确',
      score: referencePercentile(overallAcc, mean: 0.88, sd: 0.08),
    ),
    DisplayRadarAxis(
      label: '记忆保持',
      score: referencePercentile(
        retentionGap < 0 ? 0 : retentionGap,
        mean: 0.08,
        sd: 0.08,
        higherIsBetter: false,
      ),
    ),
    DisplayRadarAxis(
      label: '辨别能力',
      score: referencePercentile(dPrime, mean: 2.0, sd: 0.8),
    ),
    DisplayRadarAxis(
      label: '判断速度',
      score: referencePercentile(
        medianRt <= 0 ? 750 : medianRt,
        mean: 750,
        sd: 150,
        higherIsBetter: false,
      ),
    ),
    DisplayRadarAxis(
      label: '错误恢复',
      score: referencePercentile(errorRecovery, mean: 0.75, sd: 0.12),
    ),
  ];
  return ParadigmDisplayReportModel(
    title: 'DMS 评估报告',
    appBarTitle: 'DMS 行为与脑电报告',
    startTimeMs: report.startTime,
    endReason: endReason,
    radarAxes: axes,
    insightPrimary: ParadigmInsightCopy.primary(
      axes: axes,
      radarAbility: const {
        '识别准确': '样本识别准确性',
        '记忆保持': '延迟记忆保持',
        '辨别能力': '信号辨别能力',
        '判断速度': '判断反应速度',
        '错误恢复': '错误后恢复能力',
      },
      behaviorName: '辨别指数 d′',
      behaviorRaw: dPrime,
      behaviorMean: 2.0,
      behaviorSd: 0.8,
      behaviorHigherIsBetter: true,
      behaviorAbility: '延迟匹配辨别能力',
      avoidRadarLabels: const {'辨别能力'},
    ),
    insightEeg: ParadigmInsightCopy.eeg(
      hasEeg: eegResult != null,
      markerName: 'P3顶叶激活',
      side: ParadigmInsightCopy.eegSideFromResult(eegResult),
      higherIsBetter: true,
      ability: '识别比较相关神经应答',
    ),
    outcomeTitle: '匹配 / 非匹配 反应结局',
    outcomes: [
      DisplayOutcomeRow(
        label: '匹配',
        goodLabel: '正确 $matchOk',
        badLabel: '错误 ${match.length - matchOk}',
        goodRate: matchAcc,
        goodColor: const Color(0xFF16A34A),
      ),
      DisplayOutcomeRow(
        label: '非匹配',
        goodLabel: '正确 $nonMatchOk',
        badLabel: '错误 ${nonMatch.length - nonMatchOk}',
        goodRate: nonMatchAcc,
        goodColor: const Color(0xFF0891B2),
      ),
    ],
    miniMetrics: [
      ('总正确率', '${(overallAcc * 100).toStringAsFixed(1)}%'),
      ('d′', dPrime.toStringAsFixed(2)),
      ('保持差', '${(retentionGap * 100).toStringAsFixed(1)}%'),
      ('错误恢复', '${(errorRecovery * 100).toStringAsFixed(0)}%'),
      ('测试 RT', '${medianRt.toStringAsFixed(0)} ms'),
    ],
    behaviorChart2: () {
      final delays = formal.map((t) => t.delaySec).toSet().toList()..sort();
      final pts = <DisplayChartPoint>[];
      for (var i = 0; i < delays.length; i++) {
        final group = formal.where((t) => t.delaySec == delays[i]).toList();
        final acc = group.isEmpty
            ? 0.0
            : group.where((t) => t.isCorrect && !t.isMiss).length / group.length;
        pts.add(DisplayChartPoint(i.toDouble(), acc * 100));
      }
      return DisplayLineSeriesChart(
        title: '延迟时长与正确率',
        legend: '绿：各 delaySec 组正确率',
        yLabel: '%',
        categoryLabels: [for (final d in delays) '${d}s'],
        series: [
          DisplayChartSeries(
            name: '正确率',
            color: const Color(0xFF16A34A),
            points: pts,
          ),
        ],
      );
    }(),
    focusErpLabel: '非匹配正确',
    controlErpLabel: '匹配正确',
    eegResult: eegResult,
    eegProcessingError: eegProcessingError,
  );
}

double _approxZ(double p) {
  final clamped = p.clamp(0.0001, 0.9999);
  final t = sqrt(-2 * log(clamped < 0.5 ? clamped : 1 - clamped));
  final z = t -
      (2.515517 + 0.802853 * t + 0.010328 * t * t) /
          (1 + 1.432788 * t + 0.189269 * t * t + 0.001308 * t * t * t);
  return clamped < 0.5 ? -z : z;
}

List<ParadigmTrialOnset> dmsTrialsToOnsets(List<DmsTrialData> trials) {
  return trials
      .where((t) => t.testOnset != null)
      .map(
        (t) => ParadigmTrialOnset(
          blockIndex: t.blockIndex,
          stimulusOnset: t.testOnset!,
          isFocus: !t.isMatch,
          isCorrect: t.isCorrect && !t.isMiss,
          isPractice: t.isPractice,
        ),
      )
      .toList();
}

class DmsCombinedReportView extends StatelessWidget {
  final DmsReportData report;
  final ParadigmDisplayEegResult? eegResult;
  final String? eegProcessingError;
  final String endReason;

  const DmsCombinedReportView({
    super.key,
    required this.report,
    required this.eegResult,
    required this.eegProcessingError,
    required this.endReason,
  });

  @override
  Widget build(BuildContext context) {
    return ParadigmCombinedReportView(
      model: buildDmsReportModel(
        report: report,
        eegResult: eegResult,
        eegProcessingError: eegProcessingError,
        endReason: endReason,
      ),
    );
  }
}

class DmsReportDebugView extends StatefulWidget {
  const DmsReportDebugView({super.key});

  @override
  State<DmsReportDebugView> createState() => _DmsReportDebugViewState();
}

class _DmsReportDebugViewState extends State<DmsReportDebugView> {
  ParadigmDisplayEegResult? _result;
  late final DmsReportData _report;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now().millisecondsSinceEpoch;
    final trials = List.generate(36, (i) {
      final isMatch = i % 2 == 0;
      final correct = i % 9 != 0;
      return DmsTrialData(
        trialIndex: i + 1,
        blockIndex: i < 18 ? 1 : 2,
        isPractice: false,
        delaySec: i % 3 == 0 ? 0 : (i % 3 == 1 ? 4 : 12),
        condition: isMatch ? 'match' : 'non_match',
        gridMode: 'single',
        nonMatchDifficulty: 'easy',
        sampleCells: const [],
        testCells: const [],
        sampleShape: 'circle',
        sampleColor: 0xFF0000FF,
        testShape: 'circle',
        testColor: 0xFF0000FF,
        isMatch: isMatch,
        userSaidMatch: correct ? isMatch : !isMatch,
        isCorrect: correct,
        isMiss: false,
        testOnset: now + i * 1600,
        trialEnd: now + i * 1600 + 900,
        rt: correct ? 620 + i % 180 : null,
        trialSeed: i,
      );
    });
    _report = DmsReportData(
      recordId: 'debug_dms',
      guineaPigId: 'debug',
      sessionId: '$now',
      startTime: now,
      endTime: now + 70000,
      totalTrials: trials.length,
      formalTrials: trials.length,
      practiceTrials: 0,
      sessionMeta: const {'paradigmName': 'DMS'},
      trials: trials,
      summaryByCondition:
          DmsBehaviorController.computeSummaryByCondition(trials),
    );
    _load();
  }

  Future<void> _load() async {
    final result = await ParadigmDisplayEegProcessor.processFromMock(
      ParadigmDisplayEegProfile.dms,
    );
    if (mounted) setState(() => _result = result);
  }

  @override
  Widget build(BuildContext context) {
    return ParadigmCombinedReportView(
      model: buildDmsReportModel(
        report: _report,
        eegResult: _result,
        eegProcessingError: null,
        endReason: '调试预览',
      ),
    );
  }
}
