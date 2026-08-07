import 'package:flutter/material.dart';

import '../Common/Algorithms/paradigm_display_eeg.dart';
import '../Common/Utils/paradigm_insight_copy.dart';
import '../Controller/wcst_behavior_controller.dart';
import 'package:cognitive_psychological_assessment_system/Pages/paradigm_display_report.dart';

ParadigmDisplayReportModel buildWcstReportModel({
  required WcstReportData report,
  required ParadigmDisplayEegResult? eegResult,
  required String? eegProcessingError,
  required String endReason,
}) {
  final formal = report.trials.where((t) => !t.isPractice).toList();
  final correct = formal.where((t) => t.isCorrect).length;
  final accuracy =
      formal.isEmpty ? report.accuracy : correct / formal.length;
  final perse = formal.where((t) => t.isPerseverative).length;
  final perseRate = formal.isEmpty ? 0.0 : perse / formal.length;
  final nonPerseErrors =
      formal.where((t) => !t.isCorrect && !t.isPerseverative).length;
  final nonPerseRate =
      formal.isEmpty ? 0.0 : nonPerseErrors / formal.length;
  final categories = report.categoriesCompleted.toDouble();
  final correctRts = formal
      .where((t) => t.isCorrect && t.rt != null)
      .map((t) => t.rt!.toDouble())
      .toList();
  final medianRt = medianOf(correctRts);

  // 首类别完成试次：连续正确达到切换前的试次数近似
  var firstCategoryTrials = formal.length.toDouble();
  var streak = 0;
  for (var i = 0; i < formal.length; i++) {
    if (formal[i].isCorrect) {
      streak++;
      if (streak >= 10) {
        firstCategoryTrials = (i + 1).toDouble();
        break;
      }
    } else {
      streak = 0;
    }
  }

  // FMS: streak >= 5 and < 10 then error (Failure to Maintain Set).
  var fmsCount = 0;
  streak = 0;
  for (final trial in formal) {
    if (trial.isCorrect) {
      streak++;
    } else {
      if (streak >= 5 && streak < 10) fmsCount++;
      streak = 0;
    }
  }
  final fmsRate = formal.isEmpty ? 0.0 : fmsCount / formal.length;

  final axes = [
    DisplayRadarAxis(
      label: '规则达成',
      score: referencePercentile(categories, mean: 4.5, sd: 1.5),
    ),
    DisplayRadarAxis(
      label: '转换灵活',
      score: referencePercentile(
        perseRate,
        mean: 0.12,
        sd: 0.08,
        higherIsBetter: false,
      ),
    ),
    DisplayRadarAxis(
      label: '概念形成',
      score: referencePercentile(
        firstCategoryTrials,
        mean: 18,
        sd: 8,
        higherIsBetter: false,
      ),
    ),
    DisplayRadarAxis(
      label: '定势维持',
      score: referencePercentile(
        fmsRate,
        mean: 0.05,
        sd: 0.04,
        higherIsBetter: false,
      ),
    ),
    DisplayRadarAxis(
      label: '学习效率',
      score: referencePercentile(
        nonPerseRate,
        mean: 0.15,
        sd: 0.08,
        higherIsBetter: false,
      ),
    ),
  ];
  return ParadigmDisplayReportModel(
    title: 'WCST 评估报告',
    appBarTitle: 'WCST 行为与脑电报告',
    startTimeMs: report.startTime,
    endReason: endReason,
    radarAxes: axes,
    insightPrimary: ParadigmInsightCopy.primary(
      axes: axes,
      radarAbility: const {
        '规则达成': '规则习得能力',
        '转换灵活': '认知转换灵活性',
        '概念形成': '概念形成速度',
        '定势维持': '定势维持失败控制',
        '学习效率': '非固着学习效率',
      },
      behaviorName: '固着错误率',
      behaviorRaw: perseRate,
      behaviorMean: 0.12,
      behaviorSd: 0.08,
      behaviorHigherIsBetter: false,
      behaviorAbility: '认知灵活性',
      avoidRadarLabels: const {'转换灵活'},
    ),
    insightEeg: ParadigmInsightCopy.eeg(
      hasEeg: eegResult != null,
      markerName: 'FRN反馈激活',
      side: ParadigmInsightCopy.eegSideFromResult(eegResult),
      higherIsBetter: true,
      ability: '规则更新相关神经应答',
    ),
    outcomeTitle: '正确 / 错误反应结局',
    outcomes: [
      DisplayOutcomeRow(
        label: '正确',
        goodLabel: '正确 $correct',
        badLabel: '错误 ${formal.length - correct}',
        goodRate: accuracy,
        goodColor: const Color(0xFF16A34A),
      ),
      DisplayOutcomeRow(
        label: '固着错误',
        goodLabel: '非固着错误 $nonPerseErrors',
        badLabel: '固着错误 $perse',
        goodRate: (1 - perseRate).clamp(0.0, 1.0),
        goodColor: const Color(0xFF0891B2),
      ),
    ],
    miniMetrics: [
      ('类别数', '${report.categoriesCompleted}'),
      ('FMS', '$fmsCount'),
      ('正确率', '${(accuracy * 100).toStringAsFixed(1)}%'),
      ('正确 RT', '${medianRt.toStringAsFixed(0)} ms'),
    ],
    behaviorChart2: () {
      const window = 10;
      final pts = <DisplayChartPoint>[];
      for (var i = 0; i < formal.length; i++) {
        final start = i - window + 1;
        final slice = formal.sublist(start < 0 ? 0 : start, i + 1);
        final acc = slice.where((t) => t.isCorrect).length / slice.length;
        pts.add(DisplayChartPoint(i.toDouble(), acc * 100));
      }
      return DisplayLineSeriesChart(
        title: '滚动正确率（窗口 10）',
        legend: '绿：近 10 试次正确率',
        yLabel: '%',
        series: [
          DisplayChartSeries(
            name: '滚动正确率',
            color: const Color(0xFF16A34A),
            points: pts,
          ),
        ],
      );
    }(),
    focusErpLabel: '错误反馈',
    controlErpLabel: '正确反馈',
    eegResult: eegResult,
    eegProcessingError: eegProcessingError,
  );
}

List<ParadigmTrialOnset> wcstTrialsToOnsets(List<WcstTrialData> trials) {
  return trials
      .where((t) => t.responseOnset != null)
      .map(
        (t) => ParadigmTrialOnset(
          blockIndex: t.blockIndex,
          stimulusOnset: t.responseOnset!,
          isFocus: !t.isCorrect,
          isCorrect: true,
          isPractice: t.isPractice,
        ),
      )
      .toList();
}

class WcstCombinedReportView extends StatelessWidget {
  final WcstReportData report;
  final ParadigmDisplayEegResult? eegResult;
  final String? eegProcessingError;
  final String endReason;

  const WcstCombinedReportView({
    super.key,
    required this.report,
    required this.eegResult,
    required this.eegProcessingError,
    required this.endReason,
  });

  @override
  Widget build(BuildContext context) {
    return ParadigmCombinedReportView(
      model: buildWcstReportModel(
        report: report,
        eegResult: eegResult,
        eegProcessingError: eegProcessingError,
        endReason: endReason,
      ),
    );
  }
}

class WcstReportDebugView extends StatefulWidget {
  const WcstReportDebugView({super.key});

  @override
  State<WcstReportDebugView> createState() => _WcstReportDebugViewState();
}

class _WcstReportDebugViewState extends State<WcstReportDebugView> {
  ParadigmDisplayEegResult? _result;
  late final WcstReportData _report;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now().millisecondsSinceEpoch;
    final trials = List.generate(48, (i) {
      final correct = i % 5 != 0;
      final perse = !correct && i % 3 == 0;
      return WcstTrialData(
        trialIndex: i + 1,
        blockIndex: 1,
        isPractice: false,
        cardIndex: i,
        rule: ['color', 'shape', 'number'][i ~/ 16 % 3],
        keyIndex: i % 4,
        isCorrect: correct,
        isPerseverative: perse,
        cardOnset: now + i * 1400,
        responseOnset: now + i * 1400 + 700,
        rt: 500 + i % 200,
      );
    });
    _report = WcstReportData(
      recordId: 'debug_wcst',
      guineaPigId: 'debug',
      sessionId: '$now',
      startTime: now,
      endTime: now + 80000,
      totalTrials: trials.length,
      categoriesCompleted: 4,
      perseverativeErrors: trials.where((t) => t.isPerseverative).length,
      accuracy: trials.where((t) => t.isCorrect).length / trials.length,
      sessionMeta: const {'paradigmName': 'WCST'},
      trials: trials,
    );
    _load();
  }

  Future<void> _load() async {
    final result = await ParadigmDisplayEegProcessor.processFromMock(
      ParadigmDisplayEegProfile.wcst,
    );
    if (mounted) setState(() => _result = result);
  }

  @override
  Widget build(BuildContext context) {
    return ParadigmCombinedReportView(
      model: buildWcstReportModel(
        report: _report,
        eegResult: _result,
        eegProcessingError: null,
        endReason: '调试预览',
      ),
    );
  }
}
