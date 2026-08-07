import 'package:flutter/material.dart';

import '../Common/Algorithms/paradigm_display_eeg.dart';
import '../Common/Utils/paradigm_insight_copy.dart';
import '../Controller/mot_behavior_controller.dart';
import 'package:cognitive_psychological_assessment_system/Pages/paradigm_display_report.dart';

ParadigmDisplayReportModel buildMotReportModel({
  required MOTReportData report,
  required ParadigmDisplayEegResult? eegResult,
  required String? eegProcessingError,
  required String endReason,
}) {
  final formal = report.trials.where((t) => !t.isPractice).toList();
  final f1Mean = formal.isEmpty
      ? 0.0
      : formal.map((t) => t.accuracy).reduce((a, b) => a + b) / formal.length;
  double recallMean = 0;
  double precisionMean = 0;
  if (formal.isNotEmpty) {
    final recalls = <double>[];
    final precisions = <double>[];
    for (final t in formal) {
      final targets = t.targetBallIds.toSet();
      final selected = t.selectedBallIds.toSet();
      final hit = targets.intersection(selected).length;
      recalls.add(targets.isEmpty ? 0.0 : hit / targets.length);
      precisions.add(selected.isEmpty ? 0.0 : hit / selected.length);
    }
    recallMean = recalls.reduce((a, b) => a + b) / recalls.length;
    precisionMean = precisions.reduce((a, b) => a + b) / precisions.length;
  }
  final rts = formal
      .where((t) => t.rt != null)
      .map((t) => t.rt!.toDouble())
      .toList();
  final medianRt = medianOf(rts);
  final loads = formal.map((t) => t.targetLoad).toSet().toList()..sort();
  double loadSlope = 0;
  if (loads.length >= 2) {
    final byLoad = {
      for (final load in loads)
        load: formal.where((t) => t.targetLoad == load).toList(),
    };
    final low = byLoad[loads.first]!;
    final high = byLoad[loads.last]!;
    final lowF1 = low.isEmpty
        ? 0.0
        : low.map((t) => t.accuracy).reduce((a, b) => a + b) / low.length;
    final highF1 = high.isEmpty
        ? 0.0
        : high.map((t) => t.accuracy).reduce((a, b) => a + b) / high.length;
    loadSlope = lowF1 - highF1;
  }

  final axes = [
    DisplayRadarAxis(
      label: '追踪准确',
      score: referencePercentile(f1Mean, mean: 0.75, sd: 0.12),
    ),
    DisplayRadarAxis(
      label: '目标找回',
      score: referencePercentile(recallMean, mean: 0.78, sd: 0.12),
    ),
    DisplayRadarAxis(
      label: '选择精度',
      score: referencePercentile(precisionMean, mean: 0.80, sd: 0.10),
    ),
    DisplayRadarAxis(
      label: '确认速度',
      score: referencePercentile(
        medianRt <= 0 ? 1800 : medianRt,
        mean: 1800,
        sd: 500,
        higherIsBetter: false,
      ),
    ),
    DisplayRadarAxis(
      label: '负荷韧性',
      score: referencePercentile(
        loadSlope < 0 ? 0 : loadSlope,
        mean: 0.15,
        sd: 0.12,
        higherIsBetter: false,
      ),
    ),
  ];
  return ParadigmDisplayReportModel(
    title: 'MOT 评估报告',
    appBarTitle: 'MOT 行为与脑电报告',
    startTimeMs: report.startTime,
    endReason: endReason,
    radarAxes: axes,
    insightPrimary: ParadigmInsightCopy.primary(
      axes: axes,
      radarAbility: const {
        '追踪准确': '多目标追踪准确性',
        '目标找回': '目标识别找回',
        '选择精度': '目标选择精度',
        '确认速度': '确认反应速度',
        '负荷韧性': '负荷下表现韧性',
      },
      behaviorName: '确认潜伏期',
      behaviorRaw: medianRt <= 0 ? 1800 : medianRt,
      behaviorMean: 1800,
      behaviorSd: 500,
      behaviorHigherIsBetter: false,
      behaviorAbility: '追踪确认效率',
      avoidRadarLabels: const {'确认速度'},
    ),
    insightEeg: ParadigmInsightCopy.eeg(
      hasEeg: eegResult != null,
      markerName: '追踪相关激活',
      side: ParadigmInsightCopy.eegSideFromResult(eegResult),
      higherIsBetter: true,
      ability: '动态注意分配神经应答',
    ),
    outcomeTitle: '低负荷 / 高负荷 表现',
    outcomes: () {
      final byLoad = List.of(report.summaryByLoad)
        ..sort((a, b) => a.targetLoad.compareTo(b.targetLoad));
      if (byLoad.isEmpty) {
        return [
          DisplayOutcomeRow(
            label: '总体',
            goodLabel: 'F1 ${(f1Mean * 100).toStringAsFixed(0)}%',
            badLabel:
                '损失 ${((1 - f1Mean).clamp(0.0, 1.0) * 100).toStringAsFixed(0)}%',
            goodRate: f1Mean,
            goodColor: const Color(0xFF16A34A),
          ),
        ];
      }
      final low = byLoad.first;
      final high = byLoad.last;
      return [
        DisplayOutcomeRow(
          label: '低负荷${low.targetLoad}',
          goodLabel: 'F1 ${(low.accuracyMean * 100).toStringAsFixed(0)}%',
          badLabel:
              '损失 ${((1 - low.accuracyMean).clamp(0.0, 1.0) * 100).toStringAsFixed(0)}%',
          goodRate: low.accuracyMean.clamp(0.0, 1.0),
          goodColor: const Color(0xFF16A34A),
        ),
        DisplayOutcomeRow(
          label: '高负荷${high.targetLoad}',
          goodLabel: 'F1 ${(high.accuracyMean * 100).toStringAsFixed(0)}%',
          badLabel:
              '损失 ${((1 - high.accuracyMean).clamp(0.0, 1.0) * 100).toStringAsFixed(0)}%',
          goodRate: high.accuracyMean.clamp(0.0, 1.0),
          goodColor: const Color(0xFF0891B2),
        ),
      ];
    }(),
    miniMetrics: [
      ('F1', '${(f1Mean * 100).toStringAsFixed(1)}%'),
      ('负荷斜率', loadSlope.toStringAsFixed(2)),
      ('确认 RT', '${medianRt.toStringAsFixed(0)} ms'),
    ],
    behaviorChart2: () {
      final loadKeys = formal.map((t) => t.targetLoad).toSet().toList()..sort();
      final pts = <DisplayChartPoint>[];
      for (var i = 0; i < loadKeys.length; i++) {
        final group = formal.where((t) => t.targetLoad == loadKeys[i]).toList();
        final f1 = group.isEmpty
            ? 0.0
            : group.map((t) => t.accuracy).reduce((a, b) => a + b) / group.length;
        pts.add(DisplayChartPoint(i.toDouble(), f1 * 100));
      }
      return DisplayLineSeriesChart(
        title: '目标负荷与 F1',
        legend: '绿：各 targetLoad 下平均 F1',
        yLabel: '%',
        categoryLabels: [for (final k in loadKeys) '$k'],
        series: [
          DisplayChartSeries(
            name: 'F1',
            color: const Color(0xFF16A34A),
            points: pts,
          ),
        ],
      );
    }(),
    focusErpLabel: '高负荷',
    controlErpLabel: '低负荷',
    eegResult: eegResult,
    eegProcessingError: eegProcessingError,
  );
}

List<ParadigmTrialOnset> motTrialsToOnsets(List<MOTTrialData> trials) {
  final formalLoads = trials
      .where((t) => !t.isPractice)
      .map((t) => t.targetLoad)
      .toList()
    ..sort();
  final cut = formalLoads.isEmpty
      ? 4
      : formalLoads[formalLoads.length ~/ 2];
  return trials
      .map(
        (t) => ParadigmTrialOnset(
          blockIndex: 1,
          stimulusOnset: t.cueOnset,
          isFocus: t.targetLoad >= cut,
          isCorrect: t.accuracy >= 0.5,
          isPractice: t.isPractice,
        ),
      )
      .toList();
}

class MotCombinedReportView extends StatelessWidget {
  final MOTReportData report;
  final ParadigmDisplayEegResult? eegResult;
  final String? eegProcessingError;
  final String endReason;

  const MotCombinedReportView({
    super.key,
    required this.report,
    required this.eegResult,
    required this.eegProcessingError,
    required this.endReason,
  });

  @override
  Widget build(BuildContext context) {
    return ParadigmCombinedReportView(
      model: buildMotReportModel(
        report: report,
        eegResult: eegResult,
        eegProcessingError: eegProcessingError,
        endReason: endReason,
      ),
    );
  }
}

class MotReportDebugView extends StatefulWidget {
  const MotReportDebugView({super.key});

  @override
  State<MotReportDebugView> createState() => _MotReportDebugViewState();
}

class _MotReportDebugViewState extends State<MotReportDebugView> {
  ParadigmDisplayEegResult? _result;
  late final MOTReportData _report;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now().millisecondsSinceEpoch;
    final trials = List.generate(24, (i) {
      final load = [2, 3, 4, 5][i % 4];
      final targets = List.generate(load, (j) => j);
      final selected = List.generate(load, (j) => j % 2 == 0 ? j : j + 1);
      final hit = targets.toSet().intersection(selected.toSet()).length;
      final precision = selected.isEmpty ? 0.0 : hit / selected.length;
      final recall = targets.isEmpty ? 0.0 : hit / targets.length;
      final f1 = (precision + recall) == 0
          ? 0.0
          : 2 * precision * recall / (precision + recall);
      return MOTTrialData(
        trialIndex: i + 1,
        targetLoad: load,
        isPractice: false,
        targetBallIds: targets,
        selectedBallIds: selected,
        correctCount: hit,
        accuracy: f1,
        cueOnset: now + i * 8000,
        cueOffset: now + i * 8000 + 1000,
        motionOnset: now + i * 8000 + 1000,
        motionOffset: now + i * 8000 + 5000,
        confirmOnset: now + i * 8000 + 6500,
        trialEnd: now + i * 8000 + 7000,
        rt: 1200 + i % 400,
        trialSeed: i,
        clicks: const [],
      );
    });
    _report = MOTReportData(
      recordId: 'debug_mot',
      guineaPigId: 'debug',
      sessionId: '$now',
      startTime: now,
      endTime: now + 200000,
      totalTrials: trials.length,
      formalTrials: trials.length,
      practiceTrials: 0,
      sessionMeta: const {'paradigmName': 'MOT'},
      trials: trials,
      summaryByLoad: MOTBehaviorController.computeSummaryByLoad(trials),
    );
    _load();
  }

  Future<void> _load() async {
    final result = await ParadigmDisplayEegProcessor.processFromMock(
      ParadigmDisplayEegProfile.mot,
    );
    if (mounted) setState(() => _result = result);
  }

  @override
  Widget build(BuildContext context) {
    return ParadigmCombinedReportView(
      model: buildMotReportModel(
        report: _report,
        eegResult: _result,
        eegProcessingError: null,
        endReason: '调试预览',
      ),
    );
  }
}
