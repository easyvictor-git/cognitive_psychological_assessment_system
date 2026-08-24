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
  final accuracy = formal.isEmpty
      ? 0.0
      : formal.where((t) => t.isCorrect && !t.isMiss).length / formal.length;
  final correctRts = formal
      .where((t) => t.isCorrect && !t.isMiss && t.rt != null)
      .map((t) => t.rt!.toDouble())
      .toList();
  final medianCorrectRt = medianOf(correctRts);
  final missRate = formal.isEmpty
      ? 0.0
      : formal.where((t) => t.isMiss).length / formal.length;
  final completeness = 1.0 - missRate;
  double accOf(Iterable<RavenTrialData> xs) {
    final list = xs.toList();
    return list.isEmpty
        ? 0.0
        : list.where((t) => t.isCorrect).length / list.length;
  }

  final setLabels = formal
      .map((t) => t.setLabel.isEmpty ? '未分组' : t.setLabel)
      .toSet()
      .toList()
    ..sort();

  final sessionMs = (report.endTime - report.startTime).clamp(1, 1 << 31);
  final effectiveMin = sessionMs / 60000.0;
  final efficiency = correctCount / effectiveMin;
  final difficulties = formal.map((t) => t.difficulty).toSet().toList()
    ..sort();
  final difficultyDecline = accuracyDeclineAcrossLoads(
    difficulties,
    (d) {
      final group = formal.where((t) => t.difficulty == d).toList();
      return accOf(group);
    },
  );

  final axes = [
    DisplayRadarAxis(
      label: '推理正确',
      score: referencePercentile(accuracy, mean: 0.72, sd: 0.12),
    ),
    DisplayRadarAxis(
      label: '正确速度',
      score: referencePercentile(
        medianCorrectRt <= 0 ? 12000 : medianCorrectRt,
        mean: 12000,
        sd: 3500,
        higherIsBetter: false,
      ),
    ),
    DisplayRadarAxis(
      label: '综合效率',
      score: referencePercentile(efficiency, mean: 1.0, sd: 0.35),
    ),
    DisplayRadarAxis(
      label: '作答完整',
      score: referencePercentile(completeness, mean: 0.95, sd: 0.05),
    ),
    DisplayRadarAxis(
      label: '难题保持',
      score: referencePercentile(
        difficultyDecline,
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
    insightPrimary: '正式题原始分 $correctCount/${formal.length}，正确率 '
        '${(accuracy * 100).toStringAsFixed(1)}%。雷达五维已按参考常模映射到 60–100 分展示，'
        '仍非人群 IQ 或百分位换算；固定版使用原创题，需完成独立信效度标定后才能作组间解释。',
    insightEeg: ParadigmInsightCopy.eeg(
      hasEeg: eegResult != null,
      markerName: '高规则负荷刺激锁定活动',
      side: ParadigmInsightCopy.eegSideFromResult(eegResult),
      higherIsBetter: true,
      ability: '矩阵规则整合相关神经应答',
    ),
    outcomeTitle: '各组原始正确 / 错误·遗漏',
    outcomes: [
      for (var i = 0; i < setLabels.length; i++)
        () {
          final group = formal
              .where((t) =>
                  (t.setLabel.isEmpty ? '未分组' : t.setLabel) == setLabels[i])
              .toList();
          final correct = group.where((t) => t.isCorrect).length;
          return DisplayOutcomeRow(
            label: '${setLabels[i]}组',
            goodLabel: '正确 $correct',
            badLabel: '错误/遗漏 ${group.length - correct}',
            goodRate: accOf(group),
            goodColor:
                i.isEven ? const Color(0xFF16A34A) : const Color(0xFF0891B2),
          );
        }(),
    ],
    miniMetrics: [
      ('正确率', '${(accuracy * 100).toStringAsFixed(1)}%'),
      ('正确 RT', '${medianCorrectRt.toStringAsFixed(0)} ms'),
      ('常模换算', '不适用'),
    ],
    behaviorChart2: () {
      final accPts = <DisplayChartPoint>[];
      final rtPts = <DisplayChartPoint>[];
      for (var i = 0; i < setLabels.length; i++) {
        final group = formal
            .where((t) =>
                (t.setLabel.isEmpty ? '未分组' : t.setLabel) == setLabels[i])
            .toList();
        final acc = group.isEmpty
            ? 0.0
            : group.where((t) => t.isCorrect && !t.isMiss).length /
                group.length;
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
        title: '各组正确率与正确反应时',
        legend: '绿：正确率　青：正确 RT 中位数（右轴）',
        yLabel: '%',
        y2Label: 'ms',
        categoryLabels: [for (final label in setLabels) '$label组'],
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
    focusErpLabel: '高规则负荷(D/E)',
    controlErpLabel: '基础/中等负荷(A-C)',
    eegResult: eegResult,
    eegProcessingError: eegProcessingError,
  );
}

List<ParadigmTrialOnset> ravenTrialsToOnsets(List<RavenTrialData> trials) {
  return trials
      .where((t) => t.stimulusOnset != null)
      .map(
        (t) => ParadigmTrialOnset(
          blockIndex: t.blockIndex,
          stimulusOnset: t.stimulusOnset!,
          isFocus: const {'D', 'E'}.contains(t.setLabel),
          isCorrect: t.isCorrect,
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
