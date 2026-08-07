import 'package:flutter/material.dart';

import '../Common/Algorithms/paradigm_display_eeg.dart';
import '../Common/Utils/paradigm_insight_copy.dart';
import '../Controller/tmt_behavior_controller.dart';
import 'package:cognitive_psychological_assessment_system/Pages/paradigm_display_report.dart';

ParadigmDisplayReportModel buildTmtReportModel({
  required TmtReportData report,
  required ParadigmDisplayEegResult? eegResult,
  required String? eegProcessingError,
  required String endReason,
}) {
  final formal = report.trials.where((t) => !t.isPractice).toList();
  final partA = formal.where((t) => t.part.toUpperCase() == 'A').toList();
  final partB = formal.where((t) => t.part.toUpperCase() == 'B').toList();

  double secondsPerLink(List<TmtTrialData> parts) {
    if (parts.isEmpty) return 0;
    final values = parts
        .where((t) => t.nodeCount > 1)
        .map((t) => t.totalDurationMs / (t.nodeCount - 1) / 1000.0)
        .toList();
    return meanOf(values);
  }

  final aSpl = secondsPerLink(partA);
  final bSpl = secondsPerLink(partB);
  final meanA = partA.isEmpty
      ? 0.0
      : meanOf(partA.map((t) => t.totalDurationMs.toDouble()).toList());
  final meanB = partB.isEmpty
      ? 0.0
      : meanOf(partB.map((t) => t.totalDurationMs.toDouble()).toList());
  final switchCost =
      (partA.isEmpty || partB.isEmpty) ? 0.0 : meanB - meanA;
  final baRatio = meanA <= 0 ? 0.0 : meanB / meanA;
  final totalClicks = formal.fold<int>(0, (a, t) => a + t.clicks.length);
  final totalErrors = formal.fold<int>(0, (a, t) => a + t.errorCount);
  final errorRate = totalClicks == 0 ? 0.0 : totalErrors / totalClicks;
  final interLink = <double>[];
  for (final t in formal) {
    for (final c in t.clicks) {
      if (c.isCorrect && c.rtFromPreviousMs != null) {
        interLink.add(c.rtFromPreviousMs!.toDouble());
      }
    }
  }
  final fluencyCv = cvOf(interLink);

  final axes = [
    DisplayRadarAxis(
      label: '基础速度',
      score: referencePercentile(
        aSpl <= 0 ? 1.2 : aSpl,
        mean: 1.2,
        sd: 0.4,
        higherIsBetter: false,
      ),
    ),
    DisplayRadarAxis(
      label: '交替速度',
      score: referencePercentile(
        bSpl <= 0 ? 2.4 : bSpl,
        mean: 2.4,
        sd: 0.8,
        higherIsBetter: false,
      ),
    ),
    DisplayRadarAxis(
      label: '切换成本',
      score: referencePercentile(
        switchCost <= 0 ? 15000 : switchCost,
        mean: 20000,
        sd: 10000,
        higherIsBetter: false,
      ),
    ),
    DisplayRadarAxis(
      label: '执行准确',
      score: referencePercentile(
        errorRate,
        mean: 0.08,
        sd: 0.06,
        higherIsBetter: false,
      ),
    ),
    DisplayRadarAxis(
      label: '连接流畅',
      score: referencePercentile(
        fluencyCv <= 0 ? 0.30 : fluencyCv,
        mean: 0.30,
        sd: 0.12,
        higherIsBetter: false,
      ),
    ),
  ];
  return ParadigmDisplayReportModel(
    title: 'TMT 评估报告',
    appBarTitle: 'TMT 行为与脑电报告',
    startTimeMs: report.startTime,
    endReason: endReason,
    radarAxes: axes,
    insightPrimary: ParadigmInsightCopy.primary(
      axes: axes,
      radarAbility: const {
        '基础速度': 'Part A基础速度',
        '交替速度': 'Part B交替速度',
        '切换成本': '认知切换成本',
        '执行准确': '连线执行准确性',
        '连接流畅': '连接节奏流畅性',
      },
      behaviorName: '切换成本',
      behaviorRaw: switchCost <= 0 ? 15000 : switchCost,
      behaviorMean: 20000,
      behaviorSd: 10000,
      behaviorHigherIsBetter: false,
      behaviorAbility: '认知切换效率',
      avoidRadarLabels: const {'切换成本'},
    ),
    insightEeg: ParadigmInsightCopy.eeg(
      hasEeg: eegResult != null,
      markerName: 'P3切换激活',
      side: ParadigmInsightCopy.eegSideFromResult(eegResult),
      higherIsBetter: true,
      ability: '认知切换相关神经应答',
    ),
    outcomeTitle: 'Part A / Part B 表现',
    outcomes: [
      DisplayOutcomeRow(
        label: 'Part A',
        goodLabel: '正确 ${partA.fold<int>(0, (a, t) => a + t.clicks.where((c) => c.isCorrect).length)}',
        badLabel: '错误 ${partA.fold<int>(0, (a, t) => a + t.errorCount)}',
        goodRate: () {
          final clicks = partA.fold<int>(0, (a, t) => a + t.clicks.length);
          final errors = partA.fold<int>(0, (a, t) => a + t.errorCount);
          return clicks == 0 ? 0.0 : (1 - errors / clicks).clamp(0.0, 1.0);
        }(),
        goodColor: const Color(0xFF16A34A),
      ),
      DisplayOutcomeRow(
        label: 'Part B',
        goodLabel: '正确 ${partB.fold<int>(0, (a, t) => a + t.clicks.where((c) => c.isCorrect).length)}',
        badLabel: '错误 ${partB.fold<int>(0, (a, t) => a + t.errorCount)}',
        goodRate: () {
          final clicks = partB.fold<int>(0, (a, t) => a + t.clicks.length);
          final errors = partB.fold<int>(0, (a, t) => a + t.errorCount);
          return clicks == 0 ? 0.0 : (1 - errors / clicks).clamp(0.0, 1.0);
        }(),
        goodColor: const Color(0xFF0891B2),
      ),
    ],
    miniMetrics: [
      ('A 速度', '${aSpl.toStringAsFixed(2)} s/连'),
      ('B 速度', '${bSpl.toStringAsFixed(2)} s/连'),
      ('B−A', '${(switchCost / 1000).toStringAsFixed(1)} s'),
      ('B/A', baRatio.toStringAsFixed(2)),
    ],
    rtTrendTitle: '正确点击间隔过程',
    rtTrendLegend: '绿：Part A　青：Part B　橙菱形：错误点击（无间隔）',
    rtPoints: [
      for (var seq = 0, ti = 0; ti < formal.length; ti++)
        for (final c in formal[ti].clicks)
          DisplayRtPoint(
            index: seq++,
            rt: c.isCorrect ? c.rtFromPreviousMs?.toDouble() : null,
            nullBand: c.isCorrect ? 0.08 : 0.12,
            color: !c.isCorrect
                ? const Color(0xFFF97316)
                : formal[ti].part.toUpperCase() == 'B'
                    ? const Color(0xFF0891B2)
                    : const Color(0xFF16A34A),
          ),
    ],
    focusErpLabel: 'Part B 正确点击',
    controlErpLabel: 'Part A 正确点击',
    eegResult: eegResult,
    eegProcessingError: eegProcessingError,
  );
}

List<ParadigmTrialOnset> tmtTrialsToOnsets(List<TmtTrialData> trials) {
  final out = <ParadigmTrialOnset>[];
  for (final t in trials) {
    var lastOnset = 0;
    for (final c in t.clicks.where((c) => c.isCorrect)) {
      if (lastOnset > 0 && c.clickOnsetMs - lastOnset < 1000) {
        lastOnset = c.clickOnsetMs;
        continue;
      }
      out.add(ParadigmTrialOnset(
        blockIndex: t.blockIndex,
        stimulusOnset: c.clickOnsetMs,
        isFocus: t.part.toUpperCase() == 'B',
        isCorrect: true,
        isPractice: t.isPractice,
      ));
      lastOnset = c.clickOnsetMs;
    }
  }
  return out;
}

class TmtCombinedReportView extends StatelessWidget {
  final TmtReportData report;
  final ParadigmDisplayEegResult? eegResult;
  final String? eegProcessingError;
  final String endReason;

  const TmtCombinedReportView({
    super.key,
    required this.report,
    required this.eegResult,
    required this.eegProcessingError,
    required this.endReason,
  });

  @override
  Widget build(BuildContext context) {
    return ParadigmCombinedReportView(
      model: buildTmtReportModel(
        report: report,
        eegResult: eegResult,
        eegProcessingError: eegProcessingError,
        endReason: endReason,
      ),
    );
  }
}

class TmtReportDebugView extends StatefulWidget {
  const TmtReportDebugView({super.key});

  @override
  State<TmtReportDebugView> createState() => _TmtReportDebugViewState();
}

class _TmtReportDebugViewState extends State<TmtReportDebugView> {
  ParadigmDisplayEegResult? _result;
  late final TmtReportData _report;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now().millisecondsSinceEpoch;
    final trials = <TmtTrialData>[
      for (final part in ['A', 'B'])
        TmtTrialData(
          trialIndex: part == 'A' ? 1 : 2,
          blockIndex: 1,
          isPractice: false,
          part: part,
          nodeCount: 25,
          errorCount: part == 'A' ? 1 : 3,
          totalDurationMs: part == 'A' ? 35000 : 72000,
          trialStartMs: now,
          trialEndMs: now + (part == 'A' ? 35000 : 72000),
          layoutSeed: 1,
          clicks: List.generate(
            25,
            (i) => TmtClickData(
              clickIndex: i + 1,
              sequenceTarget: i + 1,
              label: '$i',
              isCorrect: i % 11 != 0,
              clickOnsetMs: now + i * (part == 'A' ? 1200 : 2500),
              rtFromPreviousMs: part == 'A' ? 900 + i % 200 : 1800 + i % 400,
            ),
          ),
        ),
    ];
    _report = TmtReportData(
      recordId: 'debug_tmt',
      guineaPigId: 'debug',
      sessionId: '$now',
      startTime: now,
      endTime: now + 120000,
      totalTrials: trials.length,
      sessionMeta: const {'paradigmName': 'TMT'},
      trials: trials,
    );
    _load();
  }

  Future<void> _load() async {
    final result = await ParadigmDisplayEegProcessor.processFromMock(
      ParadigmDisplayEegProfile.tmt,
    );
    if (mounted) setState(() => _result = result);
  }

  @override
  Widget build(BuildContext context) {
    return ParadigmCombinedReportView(
      model: buildTmtReportModel(
        report: _report,
        eegResult: _result,
        eegProcessingError: null,
        endReason: '调试预览',
      ),
    );
  }
}
