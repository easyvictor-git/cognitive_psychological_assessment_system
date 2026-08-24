import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../Common/Algorithms/paradigm_display_eeg.dart';
import '../Common/Utils/paradigm_insight_copy.dart';
import '../Controller/cgt_behavior_controller.dart';
import 'package:cognitive_psychological_assessment_system/Pages/paradigm_display_report.dart';

String? _majorityColor(CgtTrialData t) {
  if (t.redCount == t.blueCount) return null;
  return t.redCount > t.blueCount ? 'red' : 'blue';
}

/// 近似下注前积分：赢则 pointsAfter − bet，输则 pointsAfter + bet
int? _pointsBefore(CgtTrialData t) {
  if (t.pointsBefore > 0) return t.pointsBefore;
  if (t.betAmount == null || t.won == null) return null;
  return t.won! ? t.pointsAfter - t.betAmount! : t.pointsAfter + t.betAmount!;
}

double? _betRatio(CgtTrialData t) {
  if (t.betPercent != null) return t.betPercent! / 100.0;
  final before = _pointsBefore(t);
  final bet = t.betAmount;
  if (bet == null || bet <= 0) return null;
  if (before != null && before > 0) return bet / before;
  return bet / 100.0;
}

ParadigmDisplayReportModel buildCgtReportModel({
  required CgtReportData report,
  required ParadigmDisplayEegResult? eegResult,
  required String? eegProcessingError,
  required String endReason,
}) {
  final formal = report.trials.where((t) => !t.isPractice).toList();
  final unequal = formal.where((t) => t.redCount != t.blueCount).toList();
  final majorityChoices = unequal.where((t) {
    final maj = _majorityColor(t);
    return maj != null && t.chosenColor == maj && !t.isMiss;
  }).toList();
  final decisionQuality =
      unequal.isEmpty ? 0.0 : majorityChoices.length / unequal.length;

  final majBetRatios =
      majorityChoices.map(_betRatio).whereType<double>().toList();
  final riskTaking = majBetRatios.isEmpty ? 0.25 : meanOf(majBetRatios);

  // Rogers/公开 CGT 口径：[(2×9:1)+(8:2)−(7:3)−(2×6:4)] / 平均下注。
  double meanBetForMajorityCount(int majorityCount) {
    final values = majorityChoices
        .where((t) => math.max(t.redCount, t.blueCount) == majorityCount)
        .map(_betRatio)
        .whereType<double>()
        .toList();
    return values.isEmpty ? double.nan : meanOf(values);
  }

  final bet91 = meanBetForMajorityCount(9);
  final bet82 = meanBetForMajorityCount(8);
  final bet73 = meanBetForMajorityCount(7);
  final bet64 = meanBetForMajorityCount(6);
  var riskAdjust = 0.0;
  if (![bet91, bet82, bet73, bet64].any((v) => v.isNaN)) {
    final averageBet = meanOf([bet91, bet82, bet73, bet64]);
    if (averageBet > 0) {
      riskAdjust = (2 * bet91 + bet82 - bet73 - 2 * bet64) / averageBet;
    }
  }

  final ascendingBets = majorityChoices
      .where((t) => t.betAscending)
      .map(_betRatio)
      .whereType<double>()
      .toList();
  final descendingBets = majorityChoices
      .where((t) => !t.betAscending)
      .map(_betRatio)
      .whereType<double>()
      .toList();
  final delayAversion = ascendingBets.isEmpty || descendingBets.isEmpty
      ? 0.0
      : meanOf(descendingBets) - meanOf(ascendingBets);

  final majRts = majorityChoices
      .where((t) => (t.colorDecisionRt ?? t.rt) != null)
      .map((t) => (t.colorDecisionRt ?? t.rt)!.toDouble())
      .toList();
  final medianRt = medianOf(majRts);

  final missRate = formal.isEmpty
      ? 0.0
      : formal.where((t) => t.isMiss).length / formal.length;
  final impulseControl = 1.0 - missRate;

  final wonTrials = formal.where((t) => t.won == true).length;
  final lostTrials = formal.where((t) => t.won == false).length;
  final decided = wonTrials + lostTrials;
  final winRate = decided == 0 ? 0.0 : wonTrials / decided;

  final axes = [
    DisplayRadarAxis(
      label: '决策质量',
      score: referencePercentile(decisionQuality, mean: 0.75, sd: 0.12),
    ),
    DisplayRadarAxis(
      label: '风险承担',
      score: referencePercentile(riskTaking, mean: 0.35, sd: 0.15),
    ),
    DisplayRadarAxis(
      label: '风险调节',
      score: referencePercentile(riskAdjust, mean: 0.08, sd: 0.10),
    ),
    DisplayRadarAxis(
      label: '决策效率',
      score: referencePercentile(
        medianRt <= 0 ? 1200 : medianRt,
        mean: 1200,
        sd: 400,
        higherIsBetter: false,
      ),
    ),
    DisplayRadarAxis(
      label: '冲动控制',
      score: referencePercentile(impulseControl, mean: 0.92, sd: 0.08),
    ),
  ];

  return ParadigmDisplayReportModel(
    title: 'CGT 评估报告',
    appBarTitle: 'CGT 行为与脑电报告',
    startTimeMs: report.startTime,
    endReason: endReason,
    radarAxes: axes,
    insightPrimary: ParadigmInsightCopy.primary(
      axes: axes,
      radarAbility: const {
        '决策质量': '多数色决策质量',
        '风险承担': '风险承担倾向',
        '风险调节': '概率敏感风险调节',
        '决策效率': '决策加工速度',
        '冲动控制': '冲动抑制控制',
      },
      behaviorName: '多数选择正确率',
      behaviorRaw: decisionQuality,
      behaviorMean: 0.75,
      behaviorSd: 0.12,
      behaviorHigherIsBetter: true,
      behaviorAbility: '风险决策质量',
      avoidRadarLabels: const {'决策质量'},
    ),
    insightEeg: ParadigmInsightCopy.eeg(
      hasEeg: eegResult != null,
      markerName: 'FRN反馈激活',
      side: ParadigmInsightCopy.eegSideFromResult(eegResult),
      higherIsBetter: true,
      ability: '输赢反馈相关神经应答',
    ),
    outcomeTitle: '多数选择 / 输赢结局',
    outcomes: [
      DisplayOutcomeRow(
        label: '多数选择',
        goodLabel: '多数 ${majorityChoices.length}',
        badLabel: '少数 ${unequal.length - majorityChoices.length}',
        goodRate: decisionQuality,
        goodColor: const Color(0xFF16A34A),
      ),
      DisplayOutcomeRow(
        label: '输赢',
        goodLabel: '赢 $wonTrials',
        badLabel: '输 $lostTrials',
        goodRate: winRate,
        goodColor: const Color(0xFF0891B2),
      ),
    ],
    miniMetrics: [
      ('最终得分', '${report.finalPoints}'),
      ('多数正确率', '${(decisionQuality * 100).toStringAsFixed(0)}%'),
      ('风险调节', riskAdjust.toStringAsFixed(2)),
      ('延迟厌恶', delayAversion.toStringAsFixed(2)),
    ],
    behaviorChart2: () {
      final bets = formal
          .map((t) => (t.betAmount ?? 0).toDouble())
          .where((b) => b > 0)
          .toList();
      final maxBet = bets.isEmpty ? 1.0 : bets.reduce((a, b) => a > b ? a : b);
      return DisplaySequenceChart(
        title: '得分过程与输赢序列',
        legend: '点：试次结局（绿赢/橙输/灰遗漏）大小~下注　线：积分',
        categoryLabels: const ['赢', '输', '遗漏'],
        points: [
          for (var i = 0; i < formal.length; i++)
            DisplaySequencePoint(
              index: i,
              categoryIndex: formal[i].isMiss || formal[i].won == null
                  ? 2
                  : (formal[i].won == true ? 0 : 1),
              color: formal[i].isMiss || formal[i].won == null
                  ? const Color(0xFF94A3B8)
                  : formal[i].won == true
                      ? const Color(0xFF16A34A)
                      : const Color(0xFFF97316),
              size: 0.6 +
                  0.9 * ((formal[i].betAmount ?? 0) / maxBet).clamp(0.0, 1.0),
            ),
        ],
        overlayLine: [
          for (var i = 0; i < formal.length; i++)
            DisplayChartPoint(i.toDouble(), formal[i].pointsAfter.toDouble()),
        ],
        overlayLabel: '积分',
      );
    }(),
    focusErpLabel: '损失结果',
    controlErpLabel: '赢取结果',
    eegResult: eegResult,
    eegProcessingError: eegProcessingError,
  );
}

List<ParadigmTrialOnset> cgtTrialsToOnsets(List<CgtTrialData> trials) {
  return trials
      .where((t) => t.outcomeOnset != null && t.won != null)
      .map(
        (t) => ParadigmTrialOnset(
          blockIndex: t.blockIndex,
          stimulusOnset: t.outcomeOnset!,
          isFocus: t.won == false,
          isCorrect: true,
          isPractice: t.isPractice,
        ),
      )
      .toList();
}

class CgtCombinedReportView extends StatelessWidget {
  final CgtReportData report;
  final ParadigmDisplayEegResult? eegResult;
  final String? eegProcessingError;
  final String endReason;

  const CgtCombinedReportView({
    super.key,
    required this.report,
    required this.eegResult,
    required this.eegProcessingError,
    required this.endReason,
  });

  @override
  Widget build(BuildContext context) {
    return ParadigmCombinedReportView(
      model: buildCgtReportModel(
        report: report,
        eegResult: eegResult,
        eegProcessingError: eegProcessingError,
        endReason: endReason,
      ),
    );
  }
}

class CgtReportDebugView extends StatefulWidget {
  const CgtReportDebugView({super.key});

  @override
  State<CgtReportDebugView> createState() => _CgtReportDebugViewState();
}

class _CgtReportDebugViewState extends State<CgtReportDebugView> {
  ParadigmDisplayEegResult? _result;
  late final CgtReportData _report;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now().millisecondsSinceEpoch;
    var points = 100;
    final trials = List.generate(36, (i) {
      final red = 5 + (i % 5);
      final blue = 10 - red;
      final maj = red >= blue ? 'red' : 'blue';
      final miss = i % 11 == 0;
      final choseMaj = i % 4 != 0;
      final chosen =
          miss ? null : (choseMaj ? maj : (maj == 'red' ? 'blue' : 'red'));
      final bet = miss ? null : 10 + (i % 5) * 5;
      final won = miss || chosen == null
          ? null
          : (chosen == maj ? i % 3 != 0 : i % 5 == 0);
      if (won == true) points += bet!;
      if (won == false) points -= bet!;
      final decision = now + i * 1600;
      return CgtTrialData(
        trialIndex: i + 1,
        blockIndex: i < 18 ? 1 : 2,
        isPractice: false,
        redCount: red,
        blueCount: blue,
        winningColor: maj,
        betAmount: bet,
        chosenColor: chosen,
        won: won,
        pointsAfter: points,
        isMiss: miss,
        decisionOnset: decision,
        outcomeOnset: decision + 800,
        trialEnd: decision + 1200,
        rt: miss ? null : 700 + i % 400,
        trialSeed: i,
      );
    });
    _report = CgtReportData(
      recordId: 'debug_cgt',
      guineaPigId: 'debug',
      sessionId: '$now',
      startTime: now,
      endTime: now + 60000,
      totalTrials: trials.length,
      formalTrials: trials.length,
      sessionMeta: const {'paradigmName': 'CGT'},
      trials: trials,
      finalPoints: points,
    );
    _load();
  }

  Future<void> _load() async {
    final result = await ParadigmDisplayEegProcessor.processFromMock(
      ParadigmDisplayEegProfile.cgt,
    );
    if (mounted) setState(() => _result = result);
  }

  @override
  Widget build(BuildContext context) {
    return ParadigmCombinedReportView(
      model: buildCgtReportModel(
        report: _report,
        eegResult: _result,
        eegProcessingError: null,
        endReason: '调试预览',
      ),
    );
  }
}
