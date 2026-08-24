import 'package:flutter/material.dart';

import '../Common/Algorithms/paradigm_display_eeg.dart';
import '../Controller/pal_behavior_controller.dart';
import 'paradigm_display_report.dart';

double _summaryDouble(Map<String, dynamic> summary, String key) {
  final value = summary[key];
  return value is num ? value.toDouble() : 0;
}

int _summaryInt(Map<String, dynamic> summary, String key) {
  final value = summary[key];
  return value is num ? value.toInt() : 0;
}

ParadigmDisplayReportModel buildPalReportModel({
  required PalReportData report,
  required ParadigmDisplayEegResult? eegResult,
  required String? eegProcessingError,
  required String endReason,
}) {
  final formal = report.trials.where((t) => !t.isPractice).toList();
  final firstAttempt = formal.where((t) => t.isFirstAttempt).toList();
  final correct = formal.where((t) => t.isCorrect && !t.isMiss).toList();
  final errors = formal.where((t) => !t.isCorrect || t.isMiss).toList();
  final firstCorrect =
      firstAttempt.where((t) => t.isCorrect && !t.isMiss).toList();
  final firstErrors =
      firstAttempt.where((t) => !t.isCorrect || t.isMiss).toList();
  final summary = report.summary.isEmpty
      ? computePalSummary(report.trials, report.stageAttempts)
      : report.summary;

  final overallAccuracy = _summaryDouble(summary, 'overallAccuracy');
  final firstAccuracy = _summaryDouble(summary, 'firstAttemptAccuracy');
  final totalErrors = _summaryInt(summary, 'totalErrors');
  final stagesAttempted = _summaryInt(summary, 'stagesAttempted');
  final stagesCompleted = _summaryInt(summary, 'stagesCompleted');
  final totalStagePresentations =
      _summaryInt(summary, 'totalStagePresentations');
  final maxLoad = _summaryInt(summary, 'maxPatternCountCompleted');
  final meanAttempts = _summaryDouble(summary, 'meanAttemptsToSuccess');
  final loads = formal.map((t) => t.patternCount).toSet().toList()..sort();
  final recallRts = formal
      .where((t) => t.isCorrect && !t.isMiss && t.rt != null)
      .map((t) => t.rt!.toDouble())
      .toList();
  final medianRecallRt = medianOf(recallRts);

  final loadDecline = accuracyDeclineAcrossLoads(
    loads,
    (load) {
      final first = firstAttempt.where((t) => t.patternCount == load).toList();
      if (first.isEmpty) return 0.0;
      return first.where((t) => t.isCorrect && !t.isMiss).length / first.length;
    },
  );

  final axes = [
    DisplayRadarAxis(
      label: '一次记住',
      score: referencePercentile(firstAccuracy, mean: 0.62, sd: 0.14),
    ),
    DisplayRadarAxis(
      label: '配对准确',
      score: referencePercentile(overallAccuracy, mean: 0.78, sd: 0.12),
    ),
    DisplayRadarAxis(
      label: '学习效率',
      score: referencePercentile(
        meanAttempts <= 0 ? 2.0 : meanAttempts,
        mean: 2.0,
        sd: 0.8,
        higherIsBetter: false,
      ),
    ),
    DisplayRadarAxis(
      label: '记忆容量',
      score: referencePercentile(
        loadDecline,
        mean: 0.18,
        sd: 0.12,
        higherIsBetter: false,
      ),
    ),
    DisplayRadarAxis(
      label: '回忆速度',
      score: referencePercentile(
        medianRecallRt <= 0 ? 4500 : medianRecallRt,
        mean: 4500,
        sd: 1200,
        higherIsBetter: false,
      ),
    ),
  ];

  final taskStopped = summary['taskDiscontinued'] == true;
  final insight = formal.isEmpty
      ? '没有可用于汇总的正式回忆数据。'
      : '首次回忆正确率 ${(firstAccuracy * 100).toStringAsFixed(1)}%，'
          '最高完成 $maxLoad 个图形的位置联结；'
          '共记录 $totalErrors 次错误'
          '${taskStopped ? '，任务未完成全部预定阶段。' : '。'}';
  final eegInsight = eegResult == null
      ? '本次没有形成可用的前额脑电汇总。'
      : '脑电以中央提示图形出现时刻锁定，报告比较高负荷（6–8个图形）与低负荷（1–3个图形）；前额5导结果不外推为顶叶记忆成分。';

  final accuracyPoints = <DisplayChartPoint>[];
  final errorPoints = <DisplayChartPoint>[];
  for (var i = 0; i < loads.length; i++) {
    final load = loads[i];
    final first = firstAttempt.where((t) => t.patternCount == load).toList();
    final loadAccuracy = first.isEmpty
        ? 0.0
        : first.where((t) => t.isCorrect && !t.isMiss).length / first.length;
    final loadErrors = formal
        .where((t) => t.patternCount == load && (!t.isCorrect || t.isMiss))
        .length;
    accuracyPoints.add(DisplayChartPoint(i.toDouble(), loadAccuracy * 100));
    errorPoints.add(DisplayChartPoint(i.toDouble(), loadErrors.toDouble()));
  }

  return ParadigmDisplayReportModel(
    title: 'PAL 图形位置记忆报告',
    appBarTitle: 'PAL 行为与脑电报告',
    startTimeMs: report.startTime,
    endReason: endReason,
    radarAxes: axes,
    insightPrimary: insight,
    insightEeg: eegInsight,
    outcomeTitle: '位置回忆结局',
    outcomes: [
      DisplayOutcomeRow(
        label: '首次尝试',
        goodLabel: '正确 ${firstCorrect.length}',
        badLabel: '错误 ${firstErrors.length}',
        goodRate: firstAccuracy,
        goodColor: const Color(0xFF0891B2),
      ),
      DisplayOutcomeRow(
        label: '全部尝试',
        goodLabel: '正确 ${correct.length}',
        badLabel: '错误 ${errors.length}',
        goodRate: overallAccuracy,
        goodColor: const Color(0xFF16A34A),
      ),
    ],
    miniMetrics: [
      ('首次记忆分数', '${firstCorrect.length}/${firstAttempt.length}'),
      ('原始总错误', '$totalErrors'),
      ('阶段呈现总数', '$totalStagePresentations'),
      ('完成阶段', '$stagesCompleted/$stagesAttempted'),
    ],
    behaviorChart2: DisplayLineSeriesChart(
      title: '不同记忆负荷下的首次正确率与总错误',
      legend: '绿：首次尝试正确率（左轴）；橙：包括重学在内的原始错误数（右轴）',
      yLabel: '%',
      y2Label: '错误数',
      categoryLabels: [for (final load in loads) '$load'],
      series: [
        DisplayChartSeries(
          name: '首次正确率',
          color: const Color(0xFF16A34A),
          points: accuracyPoints,
        ),
        DisplayChartSeries(
          name: '错误数',
          color: const Color(0xFFF97316),
          points: errorPoints,
          useRightAxis: true,
        ),
      ],
    ),
    focusErpLabel: '高负荷（6–8图形）',
    controlErpLabel: '低负荷（1–3图形）',
    eegResult: eegResult,
    eegProcessingError: eegProcessingError,
  );
}

List<ParadigmTrialOnset> palTrialsToOnsets(List<PalTrialData> trials) {
  return trials
      .where(
        (t) =>
            !t.isPractice &&
            t.isFirstAttempt &&
            t.recallOnset != null &&
            !t.isMiss &&
            (t.patternCount <= 3 || t.patternCount >= 6),
      )
      .map(
        (t) => ParadigmTrialOnset(
          blockIndex: t.blockIndex,
          stimulusOnset: t.recallOnset!,
          isFocus: t.patternCount >= 6,
          isCorrect: t.isCorrect,
          isPractice: false,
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
    final trials = <PalTrialData>[];
    var index = 0;
    for (final load in const [1, 2, 3, 6, 8]) {
      for (var item = 0; item < load; item++) {
        index++;
        final correct = (index + load) % 5 != 0;
        trials.add(
          PalTrialData(
            trialIndex: index,
            blockIndex: 1,
            isPractice: false,
            stageId: 'debug_l$load',
            stageAttemptId: 'debug_l${load}_a1',
            stageIndexInBlock: load,
            patternCount: load,
            boxCount: load > 6 ? 8 : 6,
            attemptIndex: 1,
            recallOrderIndex: item,
            patternId: item,
            patternSeed: load * 100 + item,
            correctBoxIndex: item % (load > 6 ? 8 : 6),
            selectedBoxIndex:
                correct ? item % (load > 6 ? 8 : 6) : (item + 1) % 6,
            isCorrect: correct,
            isMiss: false,
            recallOnset: now + index * 1800,
            responseEnabledOnset: now + index * 1800 + 650,
            responseOnset: now + index * 1800 + 1100,
            trialEnd: now + index * 1800 + 1200,
            rt: 1100,
            decisionRt: 450,
            stageSeed: load * 1000,
          ),
        );
      }
    }
    _report = PalReportData(
      recordId: 'debug_pal',
      guineaPigId: 'debug',
      sessionId: '$now',
      startTime: now,
      endTime: now + 90000,
      totalTrials: trials.length,
      formalTrials: trials.length,
      sessionMeta: const {'paradigmName': 'PAL'},
      trials: trials,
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
