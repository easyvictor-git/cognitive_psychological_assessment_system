import 'package:flutter/material.dart';

import '../Common/Algorithms/paradigm_display_eeg.dart';
import '../Common/Utils/paradigm_insight_copy.dart';
import '../Controller/igt_behavior_controller.dart';
import 'package:cognitive_psychological_assessment_system/Pages/paradigm_display_report.dart';

ParadigmDisplayReportModel buildIgtReportModel({
  required IgtReportData report,
  required ParadigmDisplayEegResult? eegResult,
  required String? eegProcessingError,
  required String endReason,
}) {
  final formal = report.trials.where((t) => !t.isPractice).toList();
  final good = formal.where((t) => !t.isBadDeck).length;
  final bad = formal.where((t) => t.isBadDeck).length;
  final netScore = (report.goodDeckChoices - report.badDeckChoices).toDouble();
  final goodRate = formal.isEmpty ? 0.0 : good / formal.length;
  final meanNet =
      formal.isEmpty ? 0.0 : meanOf(formal.map((t) => t.netChange.toDouble()).toList());

  // 学习进步：末五分位净优势 − 首五分位净优势（优势牌 +1，不利牌 −1）
  double quintileNet(List<IgtTrialData> slice) {
    if (slice.isEmpty) return 0;
    return slice.fold<double>(0, (a, t) => a + (t.isBadDeck ? -1.0 : 1.0));
  }

  final q = (formal.length / 5).floor().clamp(1, formal.isEmpty ? 1 : formal.length);
  final learning = formal.length < 2
      ? 0.0
      : quintileNet(formal.sublist(formal.length - q)) -
          quintileNet(formal.sublist(0, q));

  // 反馈调整：不利牌亏损后，下一试选优势牌比例
  var afterLoss = 0;
  var nextGood = 0;
  for (var i = 0; i < formal.length - 1; i++) {
    if (formal[i].netChange < 0 && formal[i].isBadDeck) {
      afterLoss++;
      if (!formal[i + 1].isBadDeck) nextGood++;
    }
  }
  final feedbackAdj = afterLoss == 0 ? 0.7 : nextGood / afterLoss;

  final axes = [
    DisplayRadarAxis(
      label: '长期决策',
      score: referencePercentile(netScore, mean: 10, sd: 20),
    ),
    DisplayRadarAxis(
      label: '学习进步',
      score: referencePercentile(learning, mean: 2, sd: 4),
    ),
    DisplayRadarAxis(
      label: '优势选择',
      score: referencePercentile(goodRate, mean: 0.55, sd: 0.12),
    ),
    DisplayRadarAxis(
      label: '收益表现',
      score: referencePercentile(meanNet, mean: 5, sd: 25),
    ),
    DisplayRadarAxis(
      label: '反馈调整',
      score: referencePercentile(feedbackAdj, mean: 0.55, sd: 0.15),
    ),
  ];

  final lossCount = formal.where((t) => t.netChange < 0).length;

  return ParadigmDisplayReportModel(
    title: 'IGT 评估报告',
    appBarTitle: 'IGT 行为与脑电报告',
    startTimeMs: report.startTime,
    endReason: endReason,
    radarAxes: axes,
    insightPrimary: ParadigmInsightCopy.primary(
      axes: axes,
      radarAbility: const {
        '长期决策': '长期决策优势',
        '学习进步': '经验学习进步',
        '优势选择': '优势牌选择倾向',
        '收益表现': '收益累积表现',
        '反馈调整': '损失后策略调整',
      },
      behaviorName: '净优势分',
      behaviorRaw: netScore,
      behaviorMean: 10,
      behaviorSd: 20,
      behaviorHigherIsBetter: true,
      behaviorAbility: '风险决策学习',
      avoidRadarLabels: const {'长期决策'},
    ),
    insightEeg: ParadigmInsightCopy.eeg(
      hasEeg: eegResult != null,
      markerName: 'FRN反馈激活',
      side: ParadigmInsightCopy.eegSideFromResult(eegResult),
      higherIsBetter: true,
      ability: '损失反馈相关神经应答',
    ),
    outcomeTitle: '优势牌 / 不利牌 选择结局',
    outcomes: [
      DisplayOutcomeRow(
        label: '优势牌',
        goodLabel: '选择 $good',
        badLabel: '不利牌 $bad',
        goodRate: goodRate,
        goodColor: const Color(0xFF16A34A),
      ),
      DisplayOutcomeRow(
        label: '收益',
        goodLabel: '获利 ${formal.length - lossCount}',
        badLabel: '亏损 $lossCount',
        goodRate: formal.isEmpty ? 0.0 : (formal.length - lossCount) / formal.length,
        goodColor: const Color(0xFF0891B2),
      ),
    ],
    miniMetrics: [
      ('净优势分', netScore.toStringAsFixed(0)),
      ('优势选择', '${(goodRate * 100).toStringAsFixed(0)}%'),
      ('期末资金', '\$${report.finalBalance}'),
    ],
    behaviorChart2: () {
      const decks = ['A', 'B', 'C', 'D'];
      return DisplaySequenceChart(
        title: '牌组选择序列与资金',
        legend:
            '点：牌组试次（绿优势/青不利/橙亏损）　线：资金余额',
        categoryLabels: decks,
        points: [
          for (var i = 0; i < formal.length; i++)
            DisplaySequencePoint(
              index: i,
              categoryIndex: () {
                final id = formal[i].deckId.toUpperCase();
                final letter = id.isEmpty ? '?' : id[0];
                final idx = decks.indexOf(letter);
                return idx < 0 ? (formal[i].isBadDeck ? 0 : 2) : idx;
              }(),
              color: formal[i].netChange < 0
                  ? const Color(0xFFF97316)
                  : formal[i].isBadDeck
                      ? const Color(0xFF0891B2)
                      : const Color(0xFF16A34A),
              size: formal[i].netChange < 0 ? 1.3 : 1.0,
            ),
        ],
        overlayLine: [
          for (var i = 0; i < formal.length; i++)
            DisplayChartPoint(i.toDouble(), formal[i].balanceAfter.toDouble()),
        ],
        overlayLabel: '资金',
      );
    }(),
    focusErpLabel: '损失反馈',
    controlErpLabel: '收益反馈',
    eegResult: eegResult,
    eegProcessingError: eegProcessingError,
  );
}

int? _igtErpOnset(IgtTrialData t) {
  for (final m in t.phaseMarkers) {
    if (m.phase.toLowerCase().contains('feedback')) return m.onsetMs;
  }
  return t.choiceOnset ?? t.feedbackEnd;
}

List<ParadigmTrialOnset> igtTrialsToOnsets(List<IgtTrialData> trials) {
  return trials
      .where((t) => _igtErpOnset(t) != null)
      .map(
        (t) => ParadigmTrialOnset(
          blockIndex: t.blockIndex,
          stimulusOnset: _igtErpOnset(t)!,
          isFocus: t.netChange < 0,
          isCorrect: true,
          isPractice: t.isPractice,
        ),
      )
      .toList();
}

class IgtCombinedReportView extends StatelessWidget {
  final IgtReportData report;
  final ParadigmDisplayEegResult? eegResult;
  final String? eegProcessingError;
  final String endReason;

  const IgtCombinedReportView({
    super.key,
    required this.report,
    required this.eegResult,
    required this.eegProcessingError,
    required this.endReason,
  });

  @override
  Widget build(BuildContext context) {
    return ParadigmCombinedReportView(
      model: buildIgtReportModel(
        report: report,
        eegResult: eegResult,
        eegProcessingError: eegProcessingError,
        endReason: endReason,
      ),
    );
  }
}

class IgtReportDebugView extends StatefulWidget {
  const IgtReportDebugView({super.key});

  @override
  State<IgtReportDebugView> createState() => _IgtReportDebugViewState();
}

class _IgtReportDebugViewState extends State<IgtReportDebugView> {
  ParadigmDisplayEegResult? _result;
  late final IgtReportData _report;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now().millisecondsSinceEpoch;
    var balance = 2000;
    final trials = List.generate(40, (i) {
      final bad = i % 3 == 0;
      final net = bad ? (i % 5 == 0 ? -250 : 100) : (i % 7 == 0 ? -50 : 50);
      balance += net;
      final choice = now + i * 1500;
      final fb = choice + 600;
      return IgtTrialData(
        trialIndex: i + 1,
        blockIndex: i < 20 ? 1 : 2,
        isPractice: false,
        deckId: bad ? 'A' : 'C',
        isBadDeck: bad,
        netChange: net,
        balanceAfter: balance,
        penaltyClarity: 1.0,
        choiceOnset: choice,
        feedbackEnd: fb,
        phaseMarkers: [
          IgtPhaseMarker(phase: 'choice_onset', onsetMs: choice),
          IgtPhaseMarker(phase: 'feedback_end', onsetMs: fb, meta: {'net': net}),
        ],
      );
    });
    _report = IgtReportData(
      recordId: 'debug_igt',
      guineaPigId: 'debug',
      sessionId: '$now',
      startTime: now,
      endTime: now + 60000,
      totalChoices: trials.length,
      finalBalance: balance,
      badDeckChoices: trials.where((t) => t.isBadDeck).length,
      goodDeckChoices: trials.where((t) => !t.isBadDeck).length,
      sessionMeta: const {'paradigmName': 'IGT'},
      trials: trials,
    );
    _load();
  }

  Future<void> _load() async {
    final result = await ParadigmDisplayEegProcessor.processFromMock(
      ParadigmDisplayEegProfile.igt,
    );
    if (mounted) setState(() => _result = result);
  }

  @override
  Widget build(BuildContext context) {
    return ParadigmCombinedReportView(
      model: buildIgtReportModel(
        report: _report,
        eegResult: _result,
        eegProcessingError: null,
        endReason: '调试预览',
      ),
    );
  }
}
