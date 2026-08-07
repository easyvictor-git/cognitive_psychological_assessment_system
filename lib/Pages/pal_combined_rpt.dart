import 'package:flutter/material.dart';

import '../Common/Algorithms/paradigm_display_eeg.dart';
import '../Common/Utils/paradigm_insight_copy.dart';
import '../Controller/pal_behavior_controller.dart';
import 'package:cognitive_psychological_assessment_system/Pages/paradigm_display_report.dart';

ParadigmDisplayReportModel buildPalReportModel({
  required PalReportData report,
  required ParadigmDisplayEegResult? eegResult,
  required String? eegProcessingError,
  required String endReason,
}) {
  final formal = report.trials.where((t) => !t.isPractice).toList();
  final correct = formal.where((t) => t.isCorrect && !t.isMiss).toList();
  final errors = formal.where((t) => !t.isCorrect || t.isMiss).toList();
  final accuracy = report.accuracy ??
      (formal.isEmpty ? 0.0 : correct.length / formal.length);
  final firstPass = formal.where((t) => t.recallIndexInStage == 0).toList();
  final firstPassAcc = firstPass.isEmpty
      ? accuracy
      : firstPass.where((t) => t.isCorrect && !t.isMiss).length /
          firstPass.length;
  final correctRts = correct
      .where((t) => t.rt != null)
      .map((t) => t.rt!.toDouble())
      .toList();
  final medianRt = medianOf(correctRts);
  final rtCv = cvOf(correctRts);
  final loads = formal.map((t) => t.pairCount).toSet().toList()..sort();
  double loadSlope = 0;
  if (loads.length >= 2) {
    final accs = loads.map((load) {
      final group = formal.where((t) => t.pairCount == load).toList();
      if (group.isEmpty) return 0.0;
      return group.where((t) => t.isCorrect && !t.isMiss).length / group.length;
    }).toList();
    loadSlope = accs.first - accs.last;
  }
  final stages = formal.map((t) => t.stageId).toSet().length;

  final axes = [
    DisplayRadarAxis(
      label: '一次记住',
      score: referencePercentile(firstPassAcc, mean: 0.75, sd: 0.12),
    ),
    DisplayRadarAxis(
      label: '配对准确',
      score: referencePercentile(accuracy, mean: 0.82, sd: 0.10),
    ),
    DisplayRadarAxis(
      label: '学习效率',
      score: referencePercentile(
        stages.toDouble(),
        mean: 4,
        sd: 1.5,
        higherIsBetter: false,
      ),
    ),
    DisplayRadarAxis(
      label: '记忆容量',
      score: referencePercentile(
        loadSlope < 0 ? 0 : loadSlope,
        mean: 0.15,
        sd: 0.12,
        higherIsBetter: false,
      ),
    ),
    DisplayRadarAxis(
      label: '回忆速度',
      score: referencePercentile(
        medianRt <= 0 ? 900 : medianRt,
        mean: 900,
        sd: 200,
        higherIsBetter: false,
      ),
    ),
  ];
  return ParadigmDisplayReportModel(
    title: 'PAL 评估报告',
    appBarTitle: 'PAL 行为与脑电报告',
    startTimeMs: report.startTime,
    endReason: endReason,
    radarAxes: axes,
    insightPrimary: ParadigmInsightCopy.primary(
      axes: axes,
      radarAbility: const {
        '一次记住': '首轮编码能力',
        '配对准确': '配对回忆准确性',
        '学习效率': '学习阶段效率',
        '记忆容量': '负荷记忆容量',
        '回忆速度': '回忆反应速度',
      },
      behaviorName: '学习阶段数',
      behaviorRaw: stages.toDouble(),
      behaviorMean: 4,
      behaviorSd: 1.5,
      behaviorHigherIsBetter: false,
      behaviorAbility: '联想学习效率',
      avoidRadarLabels: const {'学习效率'},
    ),
    insightEeg: ParadigmInsightCopy.eeg(
      hasEeg: eegResult != null,
      markerName: 'P3顶叶激活',
      side: ParadigmInsightCopy.eegSideFromResult(eegResult),
      higherIsBetter: true,
      ability: '记忆提取相关神经应答',
    ),
    outcomeTitle: '回忆正确 / 错误结局',
    outcomes: [
      DisplayOutcomeRow(
        label: '正确',
        goodLabel: '正确 ${correct.length}',
        badLabel: '错误 ${errors.length}',
        goodRate: accuracy,
        goodColor: const Color(0xFF16A34A),
      ),
      DisplayOutcomeRow(
        label: '首轮',
        goodLabel:
            '正确 ${firstPass.where((t) => t.isCorrect && !t.isMiss).length}',
        badLabel:
            '错误 ${firstPass.where((t) => !t.isCorrect || t.isMiss).length}',
        goodRate: firstPassAcc,
        goodColor: const Color(0xFF0891B2),
      ),
    ],
    miniMetrics: [
      ('正确率', '${(accuracy * 100).toStringAsFixed(1)}%'),
      ('阶段数', '$stages'),
      ('回忆 RT', '${medianRt.toStringAsFixed(0)} ms'),
      ('RT 变异', rtCv.toStringAsFixed(2)),
    ],
    behaviorChart2: () {
      final loadKeys = formal.map((t) => t.pairCount).toSet().toList()..sort();
      final accPts = <DisplayChartPoint>[];
      for (var i = 0; i < loadKeys.length; i++) {
        final group = formal.where((t) => t.pairCount == loadKeys[i]).toList();
        final acc = group.isEmpty
            ? 0.0
            : group.where((t) => t.isCorrect && !t.isMiss).length / group.length;
        accPts.add(DisplayChartPoint(i.toDouble(), acc * 100));
      }
      return DisplayLineSeriesChart(
        title: '加荷（配对数）与正确率',
        legend: '绿：各配对数下正确率（热力图待补）',
        yLabel: '%',
        categoryLabels: [for (final k in loadKeys) '$k'],
        series: [
          DisplayChartSeries(
            name: '正确率',
            color: const Color(0xFF16A34A),
            points: accPts,
          ),
        ],
      );
    }(),
    focusErpLabel: '正确回忆',
    controlErpLabel: '错误回忆',
    eegResult: eegResult,
    eegProcessingError: eegProcessingError,
  );
}

List<ParadigmTrialOnset> palTrialsToOnsets(List<PalTrialData> trials) {
  return trials
      .where((t) => t.recallOnset != null && !t.isMiss)
      .map(
        (t) => ParadigmTrialOnset(
          blockIndex: t.blockIndex,
          stimulusOnset: t.recallOnset!,
          isFocus: t.isCorrect,
          isCorrect: true,
          isPractice: t.isPractice,
        ),
      )
      .toList();
}

class PalCombinedReportView extends StatelessWidget {
  final PalReportData report;
  final ParadigmDisplayEegResult? eegResult;
  final String? eegProcessingError;
  final String endReason;

  const PalCombinedReportView({
    super.key,
    required this.report,
    required this.eegResult,
    required this.eegProcessingError,
    required this.endReason,
  });

  @override
  Widget build(BuildContext context) {
    return ParadigmCombinedReportView(
      model: buildPalReportModel(
        report: report,
        eegResult: eegResult,
        eegProcessingError: eegProcessingError,
        endReason: endReason,
      ),
    );
  }
}

class PalReportDebugView extends StatefulWidget {
  const PalReportDebugView({super.key});

  @override
  State<PalReportDebugView> createState() => _PalReportDebugViewState();
}

class _PalReportDebugViewState extends State<PalReportDebugView> {
  ParadigmDisplayEegResult? _result;
  late final PalReportData _report;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now().millisecondsSinceEpoch;
    final trials = List.generate(32, (i) {
      final correct = i % 5 != 0;
      final pairs = [1, 2, 3, 6][i % 4];
      return PalTrialData(
        trialIndex: i + 1,
        blockIndex: i < 16 ? 1 : 2,
        isPractice: false,
        stageId: 'stage_$pairs',
        pairCount: pairs,
        recallIndexInStage: i % 3,
        cueBoxIndex: 0,
        correctBoxIndex: 1,
        selectedBoxIndex: correct ? 1 : 2,
        isCorrect: correct,
        isMiss: false,
        recallOnset: now + i * 1800,
        trialEnd: now + i * 1800 + 1000,
        rt: correct ? 780 + i % 220 : 950 + i % 180,
        trialSeed: i,
      );
    });
    _report = PalReportData(
      recordId: 'debug_pal',
      guineaPigId: 'debug',
      sessionId: '$now',
      startTime: now,
      endTime: now + 70000,
      totalTrials: trials.length,
      formalTrials: trials.length,
      sessionMeta: const {'paradigmName': 'PAL'},
      trials: trials,
      accuracy: PalBehaviorController.computeAccuracy(trials),
    );
    _load();
  }

  Future<void> _load() async {
    final result = await ParadigmDisplayEegProcessor.processFromMock(
      ParadigmDisplayEegProfile.pal,
    );
    if (mounted) setState(() => _result = result);
  }

  @override
  Widget build(BuildContext context) {
    return ParadigmCombinedReportView(
      model: buildPalReportModel(
        report: _report,
        eegResult: _result,
        eegProcessingError: null,
        endReason: '调试预览',
      ),
    );
  }
}
