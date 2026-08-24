import 'package:flutter/material.dart';

import '../Common/Algorithms/paradigm_display_eeg.dart';
import '../Common/Utils/paradigm_insight_copy.dart';
import '../Controller/swm_behavior_controller.dart';
import 'package:cognitive_psychological_assessment_system/Pages/paradigm_display_report.dart';

ParadigmDisplayReportModel buildSwmReportModel({
  required SwmReportData report,
  required ParadigmDisplayEegResult? eegResult,
  required String? eegProcessingError,
  required String endReason,
}) {
  final formal = report.trials.where((t) => !t.isPractice).toList();
  final completion = report.completionRate ??
      (formal.isEmpty
          ? 0.0
          : formal.where((t) => t.completed).length / formal.length);
  final meanWithin = report.meanWithinErrors ??
      (formal.isEmpty
          ? 0.0
          : formal.map((t) => t.withinErrors).reduce((a, b) => a + b) /
              formal.length);
  final meanBetween = report.meanBetweenErrors ??
      (formal.isEmpty
          ? 0.0
          : formal.map((t) => t.betweenErrors).reduce((a, b) => a + b) /
              formal.length);
  final strategyEligible = formal.where((t) => t.boxCount >= 6).toList();
  final meanStrategy = report.meanStrategy ??
      (strategyEligible.isEmpty
          ? 0.0
          : strategyEligible
                  .map((t) => t.strategyScore)
                  .reduce((a, b) => a + b) /
              strategyEligible.length);
  final totalTouches = formal.fold<int>(0, (a, t) => a + t.touches.length);
  final minTouches = formal.fold<int>(0, (a, t) => a + t.tokensRequired);
  final excessRatio = totalTouches <= 0
      ? 0.0
      : ((totalTouches - minTouches).clamp(0, totalTouches)) / totalTouches;
  final tokensFound = formal.fold<int>(0, (a, t) => a + t.tokensFound);
  final totalMs = formal.fold<int>(0, (a, t) => a + (t.durationMs ?? 0));
  final tokensPerMin = totalMs <= 0 ? 0.0 : tokensFound / (totalMs / 60000.0);
  final completionEff = completion * tokensPerMin;
  final durations = formal
      .where((t) => t.durationMs != null)
      .map((t) => t.durationMs!.toDouble())
      .toList();
  final medianDur = medianOf(durations);

  final axes = [
    DisplayRadarAxis(
      label: '位置记忆',
      score: referencePercentile(
        meanBetween,
        mean: 2.5,
        sd: 1.5,
        higherIsBetter: false,
      ),
    ),
    DisplayRadarAxis(
      label: '搜索监控',
      score: referencePercentile(
        meanWithin,
        mean: 1.5,
        sd: 1.2,
        higherIsBetter: false,
      ),
    ),
    DisplayRadarAxis(
      label: '搜索策略',
      score: referencePercentile(
        meanStrategy,
        mean: 3.0,
        sd: 1.5,
        higherIsBetter: false,
      ),
    ),
    DisplayRadarAxis(
      label: '搜索效率',
      score: referencePercentile(
        excessRatio,
        mean: 0.25,
        sd: 0.15,
        higherIsBetter: false,
      ),
    ),
    DisplayRadarAxis(
      label: '完成效能',
      score: referencePercentile(completionEff, mean: 8.0, sd: 3.0),
    ),
  ];
  return ParadigmDisplayReportModel(
    title: 'SWM 评估报告',
    appBarTitle: 'SWM 行为与脑电报告',
    startTimeMs: report.startTime,
    endReason: endReason,
    radarAxes: axes,
    insightPrimary: ParadigmInsightCopy.primary(
      axes: axes,
      radarAbility: const {
        '位置记忆': '空间位置记忆',
        '搜索监控': '搜索过程监控',
        '搜索策略': '系统化搜索策略',
        '搜索效率': '搜索执行效率',
        '完成效能': '任务完成能力',
      },
      behaviorName: 'Between错误',
      behaviorRaw: meanBetween,
      behaviorMean: 2.5,
      behaviorSd: 1.5,
      behaviorHigherIsBetter: false,
      behaviorAbility: '空间位置记忆',
      avoidRadarLabels: const {'位置记忆'},
    ),
    insightEeg: ParadigmInsightCopy.eeg(
      hasEeg: eegResult != null,
      markerName: '额顶Theta激活',
      side: ParadigmInsightCopy.eegSideFromResult(eegResult),
      higherIsBetter: true,
      ability: '工作记忆维持相关神经应答',
    ),
    outcomeTitle: '完成 / 错误结构',
    outcomes: [
      DisplayOutcomeRow(
        label: '完成',
        goodLabel: '完成 ${formal.where((t) => t.completed).length}',
        badLabel: '未完成 ${formal.where((t) => !t.completed).length}',
        goodRate: completion,
        goodColor: const Color(0xFF16A34A),
      ),
      DisplayOutcomeRow(
        label: '记忆',
        goodLabel:
            '无Between ${formal.where((t) => t.betweenErrors == 0).length}',
        badLabel: '有Between ${formal.where((t) => t.betweenErrors > 0).length}',
        goodRate: formal.isEmpty
            ? 0.0
            : formal.where((t) => t.betweenErrors == 0).length / formal.length,
        goodColor: const Color(0xFF0891B2),
      ),
    ],
    miniMetrics: [
      ('多余点击比', excessRatio.toStringAsFixed(2)),
      ('完成效能', completionEff.toStringAsFixed(1)),
      ('Within', meanWithin.toStringAsFixed(1)),
      ('Between', meanBetween.toStringAsFixed(1)),
      ('题时', '${medianDur.toStringAsFixed(0)} ms'),
    ],
    behaviorChart2: () {
      final boxes = formal.map((t) => t.boxCount).toSet().toList()..sort();
      final betweenPts = <DisplayChartPoint>[];
      final withinPts = <DisplayChartPoint>[];
      for (var i = 0; i < boxes.length; i++) {
        final group = formal.where((t) => t.boxCount == boxes[i]).toList();
        final b = group.isEmpty
            ? 0.0
            : group
                    .map((t) => t.betweenErrors.toDouble())
                    .reduce((a, c) => a + c) /
                group.length;
        final w = group.isEmpty
            ? 0.0
            : group
                    .map((t) => t.withinErrors.toDouble())
                    .reduce((a, c) => a + c) /
                group.length;
        betweenPts.add(DisplayChartPoint(i.toDouble(), b));
        withinPts.add(DisplayChartPoint(i.toDouble(), w));
      }
      return DisplayLineSeriesChart(
        title: '盒子数与错误结构',
        legend: '绿：平均 Between　青：平均 Within',
        yLabel: '次',
        categoryLabels: [for (final b in boxes) '$b'],
        series: [
          DisplayChartSeries(
            name: 'Between',
            color: const Color(0xFF16A34A),
            points: betweenPts,
          ),
          DisplayChartSeries(
            name: 'Within',
            color: const Color(0xFF0891B2),
            points: withinPts,
          ),
        ],
      );
    }(),
    focusErpLabel: '高负荷完成',
    controlErpLabel: '低负荷完成',
    eegResult: eegResult,
    eegProcessingError: eegProcessingError,
  );
}

List<ParadigmTrialOnset> swmTrialsToOnsets(List<SwmTrialData> trials) {
  return trials
      .where((t) => t.searchDisplayOnset != null)
      .map(
        (t) => ParadigmTrialOnset(
          blockIndex: t.blockIndex,
          stimulusOnset: t.searchDisplayOnset!,
          isFocus: t.boxCount >= 6,
          isCorrect: t.completed && !t.timedOut,
          isPractice: t.isPractice,
        ),
      )
      .toList();
}

class SwmCombinedReportView extends StatelessWidget {
  final SwmReportData report;
  final ParadigmDisplayEegResult? eegResult;
  final String? eegProcessingError;
  final String endReason;

  const SwmCombinedReportView({
    super.key,
    required this.report,
    required this.eegResult,
    required this.eegProcessingError,
    required this.endReason,
  });

  @override
  Widget build(BuildContext context) {
    return ParadigmCombinedReportView(
      model: buildSwmReportModel(
        report: report,
        eegResult: eegResult,
        eegProcessingError: eegProcessingError,
        endReason: endReason,
      ),
    );
  }
}

class SwmReportDebugView extends StatefulWidget {
  const SwmReportDebugView({super.key});

  @override
  State<SwmReportDebugView> createState() => _SwmReportDebugViewState();
}

class _SwmReportDebugViewState extends State<SwmReportDebugView> {
  ParadigmDisplayEegResult? _result;
  late final SwmReportData _report;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now().millisecondsSinceEpoch;
    final trials = List.generate(16, (i) {
      final boxes = [4, 6, 8][i % 3];
      return SwmTrialData(
        trialIndex: i + 1,
        blockIndex: i < 8 ? 1 : 2,
        problemIndex: i + 1,
        isPractice: false,
        boxCount: boxes,
        tokensRequired: boxes,
        tokensFound: boxes,
        withinErrors: i % 4,
        betweenErrors: i % 3,
        strategyScore: 20 + i % 15,
        completed: i % 7 != 0,
        searchDisplayOnset: now + i * 5000,
        trialEnd: now + i * 5000 + 4000,
        durationMs: 3000 + i * 120,
        trialSeed: i,
        touches: List.generate(
          boxes + i % 3,
          (j) => SwmTouchRecord(
            boxIndex: j % boxes,
            timestampMs: now + i * 5000 + j * 400,
            outcome: 'found_token',
          ),
        ),
      );
    });
    _report = SwmBehaviorController.buildReport(
      recordId: 'debug_swm',
      guineaPigId: 'debug',
      sessionId: '$now',
      startTime: now,
      endTime: now + 90000,
      sessionMeta: const {'paradigmName': 'SWM'},
      trials: trials,
    );
    _load();
  }

  Future<void> _load() async {
    final result = await ParadigmDisplayEegProcessor.processFromMock(
      ParadigmDisplayEegProfile.swm,
    );
    if (mounted) setState(() => _result = result);
  }

  @override
  Widget build(BuildContext context) {
    return ParadigmCombinedReportView(
      model: buildSwmReportModel(
        report: _report,
        eegResult: _result,
        eegProcessingError: null,
        endReason: '调试预览',
      ),
    );
  }
}
