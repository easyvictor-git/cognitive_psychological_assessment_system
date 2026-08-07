import 'package:flutter/material.dart';

import '../Common/Algorithms/paradigm_display_eeg.dart';
import '../Common/Utils/paradigm_insight_copy.dart';
import '../Controller/soc_behavior_controller.dart';
import 'package:cognitive_psychological_assessment_system/Pages/paradigm_display_report.dart';

ParadigmDisplayReportModel buildSocReportModel({
  required SocReportData report,
  required ParadigmDisplayEegResult? eegResult,
  required String? eegProcessingError,
  required String endReason,
}) {
  final formal = report.trials.where((t) => !t.isPractice).toList();
  final solved = formal.where((t) => t.solved && !t.timedOut).toList();
  final solveRate =
      formal.isEmpty ? 0.0 : solved.length / formal.length;
  final optimal = solved.where((t) => t.excessMoves == 0).length;
  final optimalRate = solved.isEmpty ? 0.0 : optimal / solved.length;
  final planningEff = solved.isEmpty
      ? 0.0
      : solved
              .map((t) => t.moveCount <= 0
                  ? 0.0
                  : (t.minMoves / t.moveCount).clamp(0.0, 1.0))
              .reduce((a, b) => a + b) /
          solved.length;
  final illegal = formal.fold<int>(0, (a, t) => a + t.illegalMoveAttempts);
  final validMoves = formal.fold<int>(0, (a, t) => a + t.moveCount);
  final illegalInhib =
      validMoves == 0 ? 1.0 : 1 / (1 + illegal / validMoves);
  final meanExcess = report.meanExcessMoves ??
      (solved.isEmpty
          ? 0.0
          : solved.map((t) => t.excessMoves).reduce((a, b) => a + b) /
              solved.length);
  final hard = formal.where((t) => t.minMoves >= 4).toList();
  final hardSolve = hard.isEmpty
      ? solveRate
      : hard.where((t) => t.solved && !t.timedOut).length / hard.length;
  final solveTimes = solved
      .where((t) => t.solveTimeMs != null)
      .map((t) => t.solveTimeMs!.toDouble() / (t.minMoves == 0 ? 1 : t.minMoves))
      .toList();
  final medianSolvePerMove = medianOf(solveTimes);

  final axes = [
    DisplayRadarAxis(
      label: '解题成功',
      score: referencePercentile(solveRate, mean: 0.85, sd: 0.12),
    ),
    DisplayRadarAxis(
      label: '规划效率',
      score: referencePercentile(planningEff, mean: 0.70, sd: 0.15),
    ),
    DisplayRadarAxis(
      label: '规则控制',
      score: referencePercentile(illegalInhib, mean: 0.92, sd: 0.06),
    ),
    DisplayRadarAxis(
      label: '执行速度',
      score: referencePercentile(
        medianSolvePerMove <= 0 ? 2500 : medianSolvePerMove,
        mean: 2500,
        sd: 800,
        higherIsBetter: false,
      ),
    ),
    DisplayRadarAxis(
      label: '难题保持',
      score: referencePercentile(hardSolve, mean: 0.70, sd: 0.15),
    ),
  ];
  return ParadigmDisplayReportModel(
    title: 'SOC 评估报告',
    appBarTitle: 'SOC 行为与脑电报告',
    startTimeMs: report.startTime,
    endReason: endReason,
    radarAxes: axes,
    insightPrimary: ParadigmInsightCopy.primary(
      axes: axes,
      radarAbility: const {
        '解题成功': '问题解决成功率',
        '规划效率': '前瞻规划效率',
        '规则控制': '规则遵循控制',
        '执行速度': '解题执行速度',
        '难题保持': '难题表现保持',
      },
      behaviorName: '额外步数',
      behaviorRaw: meanExcess,
      behaviorMean: 2.0,
      behaviorSd: 1.5,
      behaviorHigherIsBetter: false,
      behaviorAbility: '规划执行效率',
      avoidRadarLabels: const {'规划效率'},
    ),
    insightEeg: ParadigmInsightCopy.eeg(
      hasEeg: eegResult != null,
      markerName: '额叶Theta激活',
      side: ParadigmInsightCopy.eegSideFromResult(eegResult),
      higherIsBetter: true,
      ability: '前瞻规划相关神经应答',
    ),
    outcomeTitle: '解题 / 规划结局',
    outcomes: [
      DisplayOutcomeRow(
        label: '解决',
        goodLabel: '解决 ${solved.length}',
        badLabel: '未解 ${formal.length - solved.length}',
        goodRate: solveRate,
        goodColor: const Color(0xFF16A34A),
      ),
      DisplayOutcomeRow(
        label: '最优',
        goodLabel: '最优 $optimal',
        badLabel: '非最优 ${solved.length - optimal}',
        goodRate: optimalRate,
        goodColor: const Color(0xFF0891B2),
      ),
    ],
    miniMetrics: [
      ('规划效率', '${(planningEff * 100).toStringAsFixed(0)}%'),
      ('额外步', meanExcess.toStringAsFixed(1)),
      ('非法抑制', '${(illegalInhib * 100).toStringAsFixed(0)}%'),
      ('难题解决', '${(hardSolve * 100).toStringAsFixed(0)}%'),
    ],
    behaviorChart2: () {
      final keys = formal.map((t) => t.minMoves).toSet().toList()..sort();
      final solvePts = <DisplayChartPoint>[];
      final excessPts = <DisplayChartPoint>[];
      for (var i = 0; i < keys.length; i++) {
        final group = formal.where((t) => t.minMoves == keys[i]).toList();
        final solvedG =
            group.where((t) => t.solved && !t.timedOut).toList();
        final rate = group.isEmpty ? 0.0 : solvedG.length / group.length;
        final excess = solvedG.isEmpty
            ? 0.0
            : solvedG.map((t) => t.excessMoves.toDouble()).reduce((a, b) => a + b) /
                solvedG.length;
        solvePts.add(DisplayChartPoint(i.toDouble(), rate * 100));
        excessPts.add(DisplayChartPoint(i.toDouble(), excess));
      }
      return DisplayLineSeriesChart(
        title: '难度（minMoves）与解题/额外步',
        legend: '绿：解题率　青：平均额外步（右轴）',
        yLabel: '%',
        y2Label: '步',
        categoryLabels: [for (final k in keys) '$k'],
        series: [
          DisplayChartSeries(
            name: '解题率',
            color: const Color(0xFF16A34A),
            points: solvePts,
          ),
          DisplayChartSeries(
            name: '额外步',
            color: const Color(0xFF0891B2),
            points: excessPts,
            useRightAxis: true,
          ),
        ],
      );
    }(),
    focusErpLabel: '难题 (minMoves≥4)',
    controlErpLabel: '易题',
    eegResult: eegResult,
    eegProcessingError: eegProcessingError,
  );
}

List<ParadigmTrialOnset> socTrialsToOnsets(List<SocTrialData> trials) {
  return trials
      .where((t) => t.problemOnset != null)
      .map(
        (t) => ParadigmTrialOnset(
          blockIndex: t.blockIndex,
          stimulusOnset: t.problemOnset!,
          isFocus: t.minMoves >= 4,
          isCorrect: t.solved && !t.timedOut,
          isPractice: t.isPractice,
        ),
      )
      .toList();
}

class SocCombinedReportView extends StatelessWidget {
  final SocReportData report;
  final ParadigmDisplayEegResult? eegResult;
  final String? eegProcessingError;
  final String endReason;

  const SocCombinedReportView({
    super.key,
    required this.report,
    required this.eegResult,
    required this.eegProcessingError,
    required this.endReason,
  });

  @override
  Widget build(BuildContext context) {
    return ParadigmCombinedReportView(
      model: buildSocReportModel(
        report: report,
        eegResult: eegResult,
        eegProcessingError: eegProcessingError,
        endReason: endReason,
      ),
    );
  }
}

class SocReportDebugView extends StatefulWidget {
  const SocReportDebugView({super.key});

  @override
  State<SocReportDebugView> createState() => _SocReportDebugViewState();
}

class _SocReportDebugViewState extends State<SocReportDebugView> {
  ParadigmDisplayEegResult? _result;
  late final SocReportData _report;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now().millisecondsSinceEpoch;
    final trials = List.generate(12, (i) {
      final minMoves = [2, 3, 4, 5][i % 4];
      final solved = i % 6 != 0;
      final moves = solved ? minMoves + i % 3 : minMoves + 4;
      return SocTrialData(
        trialIndex: i + 1,
        blockIndex: i < 6 ? 1 : 2,
        isPractice: false,
        problemIndex: i + 1,
        minMoves: minMoves,
        moveCount: moves,
        illegalMoveAttempts: i % 4,
        solved: solved,
        timedOut: !solved,
        problemOnset: now + i * 15000,
        firstMoveOnset: now + i * 15000 + 2000,
        solveOnset: solved ? now + i * 15000 + 8000 : null,
        trialEnd: now + i * 15000 + 10000,
        solveTimeMs: solved ? 6000 + i * 200 : null,
        trialSeed: i,
      );
    });
    _report = SocReportData(
      recordId: 'debug_soc',
      guineaPigId: 'debug',
      sessionId: '$now',
      startTime: now,
      endTime: now + 200000,
      totalTrials: trials.length,
      formalTrials: trials.length,
      sessionMeta: const {'paradigmName': 'SOC'},
      trials: trials,
      meanExcessMoves: SocBehaviorController.computeMeanExcessMoves(trials),
    );
    _load();
  }

  Future<void> _load() async {
    final result = await ParadigmDisplayEegProcessor.processFromMock(
      ParadigmDisplayEegProfile.soc,
    );
    if (mounted) setState(() => _result = result);
  }

  @override
  Widget build(BuildContext context) {
    return ParadigmCombinedReportView(
      model: buildSocReportModel(
        report: _report,
        eegResult: _result,
        eegProcessingError: null,
        endReason: '调试预览',
      ),
    );
  }
}
