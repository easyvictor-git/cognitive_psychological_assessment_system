import 'package:flutter/material.dart';

import '../Common/Algorithms/paradigm_display_eeg.dart';
import '../Common/Utils/paradigm_insight_copy.dart';
import '../Controller/rt_behavior_controller.dart';
import 'package:cognitive_psychological_assessment_system/Pages/paradigm_display_report.dart';

bool _rtIsCorrect(RtTrialData t) {
  if (t.isMiss || t.isPremature) return false;
  if (t.difficultyLevel < 2) return true;
  return t.responseSlot != null &&
      t.stimulusSlot != null &&
      t.responseSlot == t.stimulusSlot;
}

ParadigmDisplayReportModel buildRtReportModel({
  required RtReportData report,
  required ParadigmDisplayEegResult? eegResult,
  required String? eegProcessingError,
  required String endReason,
}) {
  final formal = report.trials.where((t) => !t.isPractice).toList();
  final srt = formal.where((t) => t.difficultyLevel < 2).toList();
  final crt = formal.where((t) => t.difficultyLevel >= 2).toList();
  final srtOk = srt.where(_rtIsCorrect).toList();
  final crtOk = crt.where(_rtIsCorrect).toList();
  final srtAcc = srt.isEmpty ? 0.0 : srtOk.length / srt.length;
  final crtAcc = crt.isEmpty ? 0.0 : crtOk.length / crt.length;
  final srtRts =
      srtOk.where((t) => t.rt != null).map((t) => t.rt!.toDouble()).toList();
  final crtRts =
      crtOk.where((t) => t.rt != null).map((t) => t.rt!.toDouble()).toList();
  final allOk = formal.where(_rtIsCorrect).toList();
  final allRts =
      allOk.where((t) => t.rt != null).map((t) => t.rt!.toDouble()).toList();
  final medianAll = medianOf(allRts);
  final medianSrt = medianOf(srtRts);
  final medianCrt = medianOf(crtRts);
  final choiceCost = (medianCrt > 0 && medianSrt > 0)
      ? medianCrt - medianSrt
      : 0.0;
  final prematureRate = formal.isEmpty
      ? 0.0
      : formal.where((t) => t.isPremature).length / formal.length;
  final rtCv = cvOf(allRts);

  final axes = [
    DisplayRadarAxis(
      label: '反应速度',
      score: referencePercentile(
        medianAll <= 0 ? 320 : medianAll,
        mean: 320,
        sd: 60,
        higherIsBetter: false,
      ),
    ),
    DisplayRadarAxis(
      label: '选择成本',
      score: referencePercentile(
        choiceCost <= 0 ? 60 : choiceCost,
        mean: 80,
        sd: 40,
        higherIsBetter: false,
      ),
    ),
    DisplayRadarAxis(
      label: '反应准确',
      score: referencePercentile(
        crt.isEmpty ? srtAcc : crtAcc,
        mean: 0.95,
        sd: 0.05,
      ),
    ),
    DisplayRadarAxis(
      label: '表现稳定',
      score: referencePercentile(
        rtCv <= 0 ? 0.18 : rtCv,
        mean: 0.18,
        sd: 0.06,
        higherIsBetter: false,
      ),
    ),
    DisplayRadarAxis(
      label: '等待控制',
      score: referencePercentile(
        1 - prematureRate,
        mean: 0.95,
        sd: 0.04,
      ),
    ),
  ];
  return ParadigmDisplayReportModel(
    title: 'RT 评估报告',
    appBarTitle: 'RT 行为与脑电报告',
    startTimeMs: report.startTime,
    endReason: endReason,
    radarAxes: axes,
    insightPrimary: ParadigmInsightCopy.primary(
      axes: axes,
      radarAbility: const {
        '反应速度': '基础反应速度',
        '选择成本': '选择决策成本',
        '反应准确': '反应准确性',
        '表现稳定': '反应稳定性',
        '等待控制': '过早反应控制',
      },
      behaviorName: '选择成本',
      behaviorRaw: choiceCost <= 0 ? 60 : choiceCost,
      behaviorMean: 80,
      behaviorSd: 40,
      behaviorHigherIsBetter: false,
      behaviorAbility: '选择决策效率',
      avoidRadarLabels: const {'选择成本'},
    ),
    insightEeg: ParadigmInsightCopy.eeg(
      hasEeg: eegResult != null,
      markerName: 'P3决策激活',
      side: ParadigmInsightCopy.eegSideFromResult(eegResult),
      higherIsBetter: true,
      ability: '选择反应相关神经应答',
    ),
    outcomeTitle: 'SRT / CRT 反应结局',
    outcomes: [
      DisplayOutcomeRow(
        label: 'SRT',
        goodLabel: '正确 ${srtOk.length}',
        badLabel: '错误 ${srt.length - srtOk.length}',
        goodRate: srtAcc,
        goodColor: const Color(0xFF16A34A),
      ),
      DisplayOutcomeRow(
        label: 'CRT',
        goodLabel: '正确 ${crtOk.length}',
        badLabel: '错误 ${crt.length - crtOk.length}',
        goodRate: crtAcc,
        goodColor: const Color(0xFF0891B2),
      ),
    ],
    miniMetrics: [
      ('SRT RT', '${medianSrt.toStringAsFixed(0)} ms'),
      ('CRT RT', '${medianCrt.toStringAsFixed(0)} ms'),
      ('选择成本', '${choiceCost.toStringAsFixed(0)} ms'),
    ],
    rtTrendTitle: '反应速度与过程稳定性',
    rtTrendLegend: '绿：SRT正确　青：CRT正确　橙：错误/抢跑/漏答',
    rtPoints: [
      for (var i = 0; i < formal.length; i++)
        DisplayRtPoint(
          index: i,
          rt: formal[i].rt?.toDouble(),
          nullBand: (formal[i].isMiss ||
                  formal[i].isPremature ||
                  formal[i].rt == null)
              ? 0.42
              : 0.08,
          color: !_rtIsCorrect(formal[i])
              ? const Color(0xFFF97316)
              : formal[i].difficultyLevel >= 2
                  ? const Color(0xFF0891B2)
                  : const Color(0xFF16A34A),
        ),
    ],
    focusErpLabel: 'CRT正确',
    controlErpLabel: 'SRT正确',
    eegResult: eegResult,
    eegProcessingError: eegProcessingError,
  );
}

List<ParadigmTrialOnset> rtTrialsToOnsets(List<RtTrialData> trials) {
  return trials
      .where((t) => t.stimulusOnset != null)
      .map(
        (t) => ParadigmTrialOnset(
          blockIndex: t.blockIndex,
          stimulusOnset: t.stimulusOnset!,
          isFocus: t.difficultyLevel >= 2,
          isCorrect: _rtIsCorrect(t),
          isPractice: t.isPractice,
        ),
      )
      .toList();
}

class RtCombinedReportView extends StatelessWidget {
  final RtReportData report;
  final ParadigmDisplayEegResult? eegResult;
  final String? eegProcessingError;
  final String endReason;

  const RtCombinedReportView({
    super.key,
    required this.report,
    required this.eegResult,
    required this.eegProcessingError,
    required this.endReason,
  });

  @override
  Widget build(BuildContext context) {
    return ParadigmCombinedReportView(
      model: buildRtReportModel(
        report: report,
        eegResult: eegResult,
        eegProcessingError: eegProcessingError,
        endReason: endReason,
      ),
    );
  }
}

class RtReportDebugView extends StatefulWidget {
  const RtReportDebugView({super.key});

  @override
  State<RtReportDebugView> createState() => _RtReportDebugViewState();
}

class _RtReportDebugViewState extends State<RtReportDebugView> {
  ParadigmDisplayEegResult? _result;
  late final RtReportData _report;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now().millisecondsSinceEpoch;
    final trials = List.generate(40, (i) {
      final isCrt = i % 2 == 1;
      final correct = i % 11 != 0;
      return RtTrialData(
        trialIndex: i + 1,
        blockIndex: i < 20 ? 1 : 2,
        isPractice: false,
        foreperiodMs: 800 + (i % 3) * 200,
        stimulusOnset: now + i * 1200,
        trialEnd: now + i * 1200 + 700,
        rt: correct ? (isCrt ? 380 + i % 90 : 290 + i % 70) : null,
        isMiss: !correct && i % 2 == 0,
        isPremature: !correct && i % 2 == 1,
        difficultyLevel: isCrt ? 2 : 1,
        stimulusSlot: isCrt ? i % 5 : null,
        responseSlot: isCrt ? (correct ? i % 5 : (i + 1) % 5) : null,
        trialSeed: i,
      );
    });
    _report = RtReportData(
      recordId: 'debug_rt',
      guineaPigId: 'debug',
      sessionId: '$now',
      startTime: now,
      endTime: now + 55000,
      totalTrials: trials.length,
      formalTrials: trials.length,
      sessionMeta: const {'paradigmName': 'RT'},
      trials: trials,
      rtMeanMs: RtBehaviorController.computeRtMean(trials),
    );
    _load();
  }

  Future<void> _load() async {
    final result = await ParadigmDisplayEegProcessor.processFromMock(
      ParadigmDisplayEegProfile.rt,
    );
    if (mounted) setState(() => _result = result);
  }

  @override
  Widget build(BuildContext context) {
    return ParadigmCombinedReportView(
      model: buildRtReportModel(
        report: _report,
        eegResult: _result,
        eegProcessingError: null,
        endReason: '调试预览',
      ),
    );
  }
}
