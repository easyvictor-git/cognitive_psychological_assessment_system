import 'dart:math';

import 'package:flutter/material.dart';

import '../Common/Algorithms/paradigm_display_eeg.dart';
import '../Common/Utils/paradigm_insight_copy.dart';
import '../Controller/nback_behavior_controller.dart';
import 'package:cognitive_psychological_assessment_system/Pages/paradigm_display_report.dart';

ParadigmDisplayReportModel buildNbackReportModel({
  required NbackReportData report,
  required ParadigmDisplayEegResult? eegResult,
  required String? eegProcessingError,
  required String endReason,
}) {
  final formal = report.trials.where((t) => !t.isPractice).toList();
  final targets = formal.where((t) => t.isTarget).toList();
  final nontargets = formal.where((t) => !t.isTarget).toList();
  final targetHits = targets.where((t) => t.isCorrect).length;
  final nontargetOk = nontargets.where((t) => t.isCorrect).length;
  final hitRate = targets.isEmpty ? 0.0 : targetHits / targets.length;
  final correctReject =
      nontargets.isEmpty ? 0.0 : nontargetOk / nontargets.length;
  final overallAcc = formal.isEmpty
      ? 0.0
      : formal.where((t) => t.isCorrect).length / formal.length;
  final targetRts = targets
      .where((t) => t.isCorrect && t.rt != null)
      .map((t) => t.rt!.toDouble())
      .toList();
  final medianRt = medianOf(targetRts);
  final rtCv = cvOf(targetRts);

  // 简化 d′：命中率 vs 虚报率（非目标错误）
  final falseAlarms = nontargets.length - nontargetOk;
  final correctedHit = (targetHits + 0.5) / (targets.length + 1);
  final correctedFa = (falseAlarms + 0.5) / (nontargets.length + 1);
  final dPrime = targets.isEmpty || nontargets.isEmpty
      ? 0.0
      : _approxZ(correctedHit) - _approxZ(correctedFa);

  double dPrimeAt(int nLevel) {
    final levelTargets = targets.where((t) => t.nLevel == nLevel).toList();
    final levelNon = nontargets.where((t) => t.nLevel == nLevel).toList();
    if (levelTargets.isEmpty || levelNon.isEmpty) return dPrime;
    final hits = levelTargets.where((t) => t.isCorrect).length;
    final fa = levelNon.length - levelNon.where((t) => t.isCorrect).length;
    final ch = (hits + 0.5) / (levelTargets.length + 1);
    final cf = (fa + 0.5) / (levelNon.length + 1);
    return _approxZ(ch) - _approxZ(cf);
  }

  final nLevels = formal.map((t) => t.nLevel).toSet().toList()..sort();
  final loadDecline = nLevels.length >= 2
      ? dPrimeAt(nLevels.first) - dPrimeAt(nLevels.last)
      : 0.0;
  final loadToleranceRaw = nLevels.length >= 2 ? loadDecline : rtCv;

  final axes = [
    DisplayRadarAxis(
      label: '更新能力',
      score: referencePercentile(dPrime, mean: 2.0, sd: 0.8),
    ),
    DisplayRadarAxis(
      label: '目标识别',
      score: referencePercentile(hitRate, mean: 0.80, sd: 0.12),
    ),
    DisplayRadarAxis(
      label: '抗干扰',
      score: referencePercentile(correctReject, mean: 0.90, sd: 0.08),
    ),
    DisplayRadarAxis(
      label: '反应速度',
      score: referencePercentile(
        medianRt <= 0 ? 520 : medianRt,
        mean: 520,
        sd: 100,
        higherIsBetter: false,
      ),
    ),
    DisplayRadarAxis(
      label: '负荷耐受',
      score: nLevels.length >= 2
          ? referencePercentile(
              loadDecline,
              mean: 0.5,
              sd: 0.4,
              higherIsBetter: false,
            )
          : referencePercentile(
              loadToleranceRaw <= 0 ? 0.24 : loadToleranceRaw,
              mean: 0.24,
              sd: 0.08,
              higherIsBetter: false,
            ),
    ),
  ];
  return ParadigmDisplayReportModel(
    title: 'N-back 评估报告',
    appBarTitle: 'N-back 行为与脑电报告',
    startTimeMs: report.startTime,
    endReason: endReason,
    radarAxes: axes,
    insightPrimary: ParadigmInsightCopy.primary(
      axes: axes,
      radarAbility: const {
        '更新能力': '工作记忆更新能力',
        '目标识别': '目标识别能力',
        '抗干扰': '非目标干扰抑制',
        '反应速度': '信息加工速度',
        '负荷耐受': '负荷上升后的辨别力保持',
      },
      behaviorName: '目标RT中位数',
      behaviorRaw: medianRt <= 0 ? 520 : medianRt,
      behaviorMean: 520,
      behaviorSd: 100,
      behaviorHigherIsBetter: false,
      behaviorAbility: '目标反应效率',
      avoidRadarLabels: const {'反应速度'},
    ),
    insightEeg: ParadigmInsightCopy.eeg(
      hasEeg: eegResult != null,
      markerName: 'P3顶叶激活',
      side: ParadigmInsightCopy.eegSideFromResult(eegResult),
      higherIsBetter: true,
      ability: '工作记忆更新相关神经应答',
    ),
    outcomeTitle: '目标 / 非目标 反应结局',
    outcomes: [
      DisplayOutcomeRow(
        label: '目标',
        goodLabel: '命中 $targetHits',
        badLabel: '漏报 ${targets.length - targetHits}',
        goodRate: hitRate,
        goodColor: const Color(0xFF16A34A),
      ),
      DisplayOutcomeRow(
        label: '非目标',
        goodLabel: '正确抑制 $nontargetOk',
        badLabel: '虚报 $falseAlarms',
        goodRate: correctReject,
        goodColor: const Color(0xFF0891B2),
      ),
    ],
    miniMetrics: [
      ('总正确率', '${(overallAcc * 100).toStringAsFixed(1)}%'),
      ('d′', dPrime.toStringAsFixed(2)),
      ('目标 RT', '${medianRt.toStringAsFixed(0)} ms'),
    ],
    behaviorChart2: () {
      final levels = formal.map((t) => t.nLevel).toSet().toList()..sort();
      final cats = <DisplayCategoryStat>[];
      const palette = [
        Color(0xFF16A34A),
        Color(0xFF0891B2),
        Color(0xFF6366F1),
        Color(0xFFF59E0B),
      ];

      void addCat(String label, List<double> rts, Color color) {
        if (rts.isEmpty) return;
        final q = quartiles(rts);
        cats.add(DisplayCategoryStat(
          label: label,
          median: q.$2,
          q1: q.$1,
          q3: q.$3,
          color: color,
        ));
      }

      if (formal.isEmpty) {
        // leave empty → painter shows 暂无数据
      } else if (levels.length >= 2) {
        for (var i = 0; i < levels.length; i++) {
          final rts = formal
              .where((t) =>
                  t.nLevel == levels[i] &&
                  t.isTarget &&
                  t.isCorrect &&
                  t.rt != null)
              .map((t) => t.rt!.toDouble())
              .where((v) => v.isFinite && v >= 0)
              .toList();
          addCat('${levels[i]}-back', rts, palette[i % palette.length]);
        }
      } else if (formal.length < 2) {
        final rts = formal
            .where((t) => t.isTarget && t.isCorrect && t.rt != null)
            .map((t) => t.rt!.toDouble())
            .where((v) => v.isFinite && v >= 0)
            .toList();
        final label =
            levels.isEmpty ? '总体' : '${levels.first}-back';
        addCat(label, rts, palette[0]);
      } else {
        final mid = formal.length ~/ 2;
        final halves = [
          ('前半', formal.sublist(0, mid)),
          ('后半', formal.sublist(mid)),
        ];
        for (var i = 0; i < halves.length; i++) {
          final rts = halves[i]
              .$2
              .where((t) => t.isTarget && t.isCorrect && t.rt != null)
              .map((t) => t.rt!.toDouble())
              .where((v) => v.isFinite && v >= 0)
              .toList();
          addCat(halves[i].$1, rts, palette[i % palette.length]);
        }
      }
      return DisplayCategoryStatChart(
        title: '目标正确 RT 分布',
        legend: '粗条：IQR　横线：中位数',
        yLabel: 'ms',
        categories: cats,
      );
    }(),
    focusErpLabel: '目标正确',
    controlErpLabel: '非目标正确',
    eegResult: eegResult,
    eegProcessingError: eegProcessingError,
  );
}

double _approxZ(double p) {
  final clamped = p.clamp(0.0001, 0.9999);
  // 简易反函数近似，足够雷达展示
  final t = sqrt(-2 * log(clamped < 0.5 ? clamped : 1 - clamped));
  final z = t -
      (2.515517 + 0.802853 * t + 0.010328 * t * t) /
          (1 + 1.432788 * t + 0.189269 * t * t + 0.001308 * t * t * t);
  return clamped < 0.5 ? -z : z;
}

List<ParadigmTrialOnset> nbackTrialsToOnsets(List<NbackTrialData> trials) {
  return trials
      .map(
        (t) => ParadigmTrialOnset(
          blockIndex: t.blockIndex,
          stimulusOnset: t.stimulusOnset,
          isFocus: t.isTarget,
          isCorrect: t.isCorrect,
          isPractice: t.isPractice,
        ),
      )
      .toList();
}

class NbackCombinedReportView extends StatelessWidget {
  final NbackReportData report;
  final ParadigmDisplayEegResult? eegResult;
  final String? eegProcessingError;
  final String endReason;

  const NbackCombinedReportView({
    super.key,
    required this.report,
    required this.eegResult,
    required this.eegProcessingError,
    required this.endReason,
  });

  @override
  Widget build(BuildContext context) {
    return ParadigmCombinedReportView(
      model: buildNbackReportModel(
        report: report,
        eegResult: eegResult,
        eegProcessingError: eegProcessingError,
        endReason: endReason,
      ),
    );
  }
}

class NbackReportDebugView extends StatefulWidget {
  const NbackReportDebugView({super.key});

  @override
  State<NbackReportDebugView> createState() => _NbackReportDebugViewState();
}

class _NbackReportDebugViewState extends State<NbackReportDebugView> {
  ParadigmDisplayEegResult? _result;
  late final NbackReportData _report;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now().millisecondsSinceEpoch;
    final trials = List.generate(48, (index) {
      final isTarget = index % 4 == 0;
      final correct = index % 9 != 0;
      return NbackTrialData(
        trialIndex: index + 1,
        blockIndex: index < 24 ? 1 : 2,
        isPractice: false,
        nLevel: index < 24 ? 1 : 2,
        condition: isTarget ? 'target' : 'nontarget',
        letter: String.fromCharCode(65 + (index % 8)),
        isTarget: isTarget,
        userResponded: isTarget ? correct : !correct,
        isCorrect: correct,
        stimulusOnset: now + index * 1500,
        trialEnd: now + index * 1500 + 900,
        rt: isTarget && correct ? 480 + index % 140 : null,
        trialSeed: index,
      );
    });
    _report = NbackReportData(
      recordId: 'debug_nback',
      guineaPigId: 'debug',
      sessionId: '$now',
      startTime: now,
      endTime: now + 80000,
      totalTrials: trials.length,
      formalTrials: trials.length,
      practiceTrials: 0,
      sessionMeta: const {'paradigmName': 'NBACK'},
      trials: trials,
      summaryByCondition:
          NbackBehaviorController.computeSummaryByCondition(trials),
    );
    _load();
  }

  Future<void> _load() async {
    final result =
        await ParadigmDisplayEegProcessor.processFromMock(ParadigmDisplayEegProfile.nback);
    if (mounted) setState(() => _result = result);
  }

  @override
  Widget build(BuildContext context) {
    return ParadigmCombinedReportView(
      model: buildNbackReportModel(
        report: _report,
        eegResult: _result,
        eegProcessingError: null,
        endReason: '调试预览',
      ),
    );
  }
}
