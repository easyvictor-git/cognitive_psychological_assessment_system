import 'package:flutter/material.dart';

import '../Common/Algorithms/paradigm_display_eeg.dart';
import '../Common/Utils/paradigm_insight_copy.dart';
import '../Controller/raven_behavior_controller.dart';
import 'package:cognitive_psychological_assessment_system/Pages/paradigm_display_report.dart';

ParadigmDisplayReportModel buildRavenReportModel({
  required RavenReportData report,
  required ParadigmDisplayEegResult? eegResult,
  required String? eegProcessingError,
  required String endReason,
}) {
  final formal = report.trials.where((t) => !t.isPractice).toList();
  final correctCount = formal.where((t) => t.isCorrect && !t.isMiss).length;
  // 推理正确：遗漏计为错误
  final accuracy =
      formal.isEmpty ? 0.0 : formal.where((t) => t.isCorrect && !t.isMiss).length / formal.length;
  final correctRts = formal
      .where((t) => t.isCorrect && !t.isMiss && t.rt != null)
      .map((t) => t.rt!.toDouble())
      .toList();
  final medianCorrectRt = medianOf(correctRts);

  final answeredRts = formal
      .where((t) => !t.isMiss && t.rt != null)
      .map((t) => t.rt!.toDouble())
      .toList();
  final sumRtMin = answeredRts.isEmpty
      ? 0.0
      : answeredRts.reduce((a, b) => a + b) / 60000.0;
  final efficiency = sumRtMin <= 0 ? 0.0 : correctCount / sumRtMin;

  final missRate =
      formal.isEmpty ? 0.0 : formal.where((t) => t.isMiss).length / formal.length;
  final completeness = 1.0 - missRate;

  // 难题保持：易→难正确率下降幅度（越大越差）
  final diffs = formal.map((t) => t.difficulty).toList()..sort();
  final midDiff = diffs.isEmpty
      ? 0
      : diffs[diffs.length ~/ 2];
  final easy = formal.where((t) => t.difficulty <= midDiff).toList();
  final hard = formal.where((t) => t.difficulty > midDiff).toList();
  double accOf(List<RavenTrialData> xs) => xs.isEmpty
      ? 0.0
      : xs.where((t) => t.isCorrect && !t.isMiss).length / xs.length;
  final easyAcc = accOf(easy);
  final hardAcc = hard.isEmpty ? easyAcc : accOf(hard);
  final hardDecline = easyAcc - hardAcc;

  final easyCorrect = easy.where((t) => t.isCorrect && !t.isMiss).length;
  final hardCorrect = hard.where((t) => t.isCorrect && !t.isMiss).length;

  final axes = [
    DisplayRadarAxis(
      label: '推理正确',
      score: referencePercentile(accuracy, mean: 0.70, sd: 0.15),
    ),
    DisplayRadarAxis(
      label: '正确速度',
      score: referencePercentile(
        medianCorrectRt <= 0 ? 4500 : medianCorrectRt,
        mean: 4500,
        sd: 1500,
        higherIsBetter: false,
      ),
    ),
    DisplayRadarAxis(
      label: '综合效率',
      score: referencePercentile(efficiency, mean: 4.0, sd: 1.5),
    ),
    DisplayRadarAxis(
      label: '作答完整',
      score: referencePercentile(completeness, mean: 0.95, sd: 0.06),
    ),
    DisplayRadarAxis(
      label: '难题保持',
      score: referencePercentile(
        hardDecline,
        mean: 0.15,
        sd: 0.12,
        higherIsBetter: false,
      ),
    ),
  ];

  return ParadigmDisplayReportModel(
    title: 'Raven 评估报告',
    appBarTitle: 'Raven 行为与脑电报告',
    startTimeMs: report.startTime,
    endReason: endReason,
    radarAxes: axes,
    insightPrimary: ParadigmInsightCopy.primary(
      axes: axes,
      radarAbility: const {
        '推理正确': '抽象推理正确性',
        '正确速度': '正确作答速度',
        '综合效率': '单位时间推理效率',
        '作答完整': '作答完整性',
        '难题保持': '难题表现保持',
      },
      behaviorName: '推理正确率',
      behaviorRaw: accuracy,
      behaviorMean: 0.70,
      behaviorSd: 0.15,
      behaviorHigherIsBetter: true,
      behaviorAbility: '流体智力表现',
      avoidRadarLabels: const {'推理正确'},
    ),
    insightEeg: ParadigmInsightCopy.eeg(
      hasEeg: eegResult != null,
      markerName: 'ERN/Pe激活',
      side: ParadigmInsightCopy.eegSideFromResult(eegResult),
      higherIsBetter: true,
      ability: '错误监测相关神经应答',
    ),
    outcomeTitle: '正确 / 错误·遗漏（易难）',
    outcomes: [
      DisplayOutcomeRow(
        label: '易题',
        goodLabel: '正确 $easyCorrect',
        badLabel: '错误/遗漏 ${easy.length - easyCorrect}',
        goodRate: easyAcc,
        goodColor: const Color(0xFF16A34A),
      ),
      DisplayOutcomeRow(
        label: '难题',
        goodLabel: '正确 $hardCorrect',
        badLabel: '错误/遗漏 ${hard.length - hardCorrect}',
        goodRate: hardAcc,
        goodColor: const Color(0xFF0891B2),
      ),
    ],
    miniMetrics: [
      ('正确率', '${(accuracy * 100).toStringAsFixed(1)}%'),
      ('正确 RT', '${medianCorrectRt.toStringAsFixed(0)} ms'),
      ('效率', '${efficiency.toStringAsFixed(1)}/分'),
    ],
    behaviorChart2: () {
      final diffs = formal.map((t) => t.difficulty).toSet().toList()..sort();
      final accPts = <DisplayChartPoint>[];
      final rtPts = <DisplayChartPoint>[];
      for (var i = 0; i < diffs.length; i++) {
        final group = formal.where((t) => t.difficulty == diffs[i]).toList();
        final acc = group.isEmpty
            ? 0.0
            : group.where((t) => t.isCorrect && !t.isMiss).length / group.length;
        final rts = group
            .where((t) => t.isCorrect && !t.isMiss && t.rt != null)
            .map((t) => t.rt!.toDouble())
            .where((v) => v.isFinite && v >= 0)
            .toList();
        accPts.add(DisplayChartPoint(i.toDouble(), acc * 100));
        // No correct RT → gap on right axis (painter skips non-finite).
        rtPts.add(
          DisplayChartPoint(
            i.toDouble(),
            rts.isEmpty ? double.nan : medianOf(rts),
          ),
        );
      }
      return DisplayLineSeriesChart(
        title: '难度与正确率/反应时',
        legend: '绿：正确率　青：正确 RT 中位数（右轴）',
        yLabel: '%',
        y2Label: 'ms',
        categoryLabels: [for (final d in diffs) 'D$d'],
        series: [
          DisplayChartSeries(
            name: '正确率',
            color: const Color(0xFF16A34A),
            points: accPts,
          ),
          DisplayChartSeries(
            name: 'RT',
            color: const Color(0xFF0891B2),
            points: rtPts,
            useRightAxis: true,
          ),
        ],
      );
    }(),
    focusErpLabel: '错误/遗漏',
    controlErpLabel: '正确',
    eegResult: eegResult,
    eegProcessingError: eegProcessingError,
  );
}

List<ParadigmTrialOnset> ravenTrialsToOnsets(List<RavenTrialData> trials) {
  return trials
      .where((t) => (t.responseOnset ?? t.stimulusOnset) != null)
      .map(
        (t) => ParadigmTrialOnset(
          blockIndex: t.blockIndex,
          stimulusOnset: (t.responseOnset ?? t.stimulusOnset)!,
          isFocus: !(t.isCorrect && !t.isMiss),
          isCorrect: true,
          isPractice: t.isPractice,
        ),
      )
      .toList();
}

class RavenCombinedReportView extends StatelessWidget {
  final RavenReportData report;
  final ParadigmDisplayEegResult? eegResult;
  final String? eegProcessingError;
  final String endReason;

  const RavenCombinedReportView({
    super.key,
    required this.report,
    required this.eegResult,
    required this.eegProcessingError,
    required this.endReason,
  });

  @override
  Widget build(BuildContext context) {
    return ParadigmCombinedReportView(
      model: buildRavenReportModel(
        report: report,
        eegResult: eegResult,
        eegProcessingError: eegProcessingError,
        endReason: endReason,
      ),
    );
  }
}

class RavenReportDebugView extends StatefulWidget {
  const RavenReportDebugView({super.key});

  @override
  State<RavenReportDebugView> createState() => _RavenReportDebugViewState();
}

class _RavenReportDebugViewState extends State<RavenReportDebugView> {
  ParadigmDisplayEegResult? _result;
  late final RavenReportData _report;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now().millisecondsSinceEpoch;
    final trials = List.generate(24, (i) {
      final difficulty = 1 + i ~/ 4;
      final miss = i % 9 == 0;
      final correct = !miss && i % 5 != 0;
      final stim = now + i * 5000;
      return RavenTrialData(
        trialIndex: i + 1,
        blockIndex: 1,
        isPractice: false,
        itemIndex: i,
        difficulty: difficulty,
        correctChoice: 0,
        selectedChoice: miss ? null : (correct ? 0 : 1),
        isCorrect: correct,
        isMiss: miss,
        stimulusOnset: stim,
        responseOnset: miss ? null : stim + 2000 + i % 800,
        trialEnd: stim + 4000,
        rt: miss ? null : 2000 + i % 800,
        trialSeed: i,
      );
    });
    _report = RavenReportData(
      recordId: 'debug_raven',
      guineaPigId: 'debug',
      sessionId: '$now',
      startTime: now,
      endTime: now + 120000,
      totalTrials: trials.length,
      formalTrials: trials.length,
      sessionMeta: const {'paradigmName': 'RAVEN'},
      trials: trials,
      accuracy: RavenBehaviorController.computeAccuracy(trials),
    );
    _load();
  }

  Future<void> _load() async {
    final result = await ParadigmDisplayEegProcessor.processFromMock(
      ParadigmDisplayEegProfile.raven,
    );
    if (mounted) setState(() => _result = result);
  }

  @override
  Widget build(BuildContext context) {
    return ParadigmCombinedReportView(
      model: buildRavenReportModel(
        report: _report,
        eegResult: _result,
        eegProcessingError: null,
        endReason: '调试预览',
      ),
    );
  }
}
