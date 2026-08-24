import 'package:flutter/material.dart';

import '../Common/Algorithms/paradigm_display_eeg.dart';
import '../Common/Utils/paradigm_insight_copy.dart';
import '../Controller/stroop_behavior_controller.dart';
import 'package:cognitive_psychological_assessment_system/Pages/paradigm_display_report.dart';

ParadigmDisplayReportModel buildStroopReportModel({
  required StroopReportData report,
  required ParadigmDisplayEegResult? eegResult,
  required String? eegProcessingError,
  required String endReason,
}) {
  final formal = report.trials.where((t) => !t.isPractice).toList();
  final cong = formal.where((t) => t.condition == 'congruent').toList();
  final incong = formal.where((t) => t.condition == 'incongruent').toList();
  final congCorrect = cong.where((t) => t.isCorrect).length;
  final incongCorrect = incong.where((t) => t.isCorrect).length;
  final congAcc = cong.isEmpty ? 0.0 : congCorrect / cong.length;
  final incongAcc = incong.isEmpty ? 0.0 : incongCorrect / incong.length;
  final congRts = cong
      .where((t) => t.isCorrect && t.rt != null)
      .map((t) => t.rt!.toDouble())
      .toList();
  final incongRts = incong
      .where((t) => t.isCorrect && t.rt != null)
      .map((t) => t.rt!.toDouble())
      .toList();
  final congRt = medianOf(congRts);
  final incongRt = medianOf(incongRts);
  final interference = report.interferenceRtMs ??
      (incongRt > 0 && congRt > 0 ? incongRt - congRt : 0.0);
  final overallAcc = formal.isEmpty
      ? 0.0
      : formal.where((t) => t.isCorrect).length / formal.length;
  final allCorrectRts = formal
      .where((t) => t.isCorrect && t.rt != null)
      .map((t) => t.rt!.toDouble())
      .toList();
  final rtCv = cvOf(allCorrectRts);
  final medianRt = medianOf(allCorrectRts);
  final accInterference = congAcc - incongAcc;
  final inverseEfficiency = overallAcc <= 0
      ? 800.0
      : (medianRt <= 0 ? 650.0 : medianRt) / overallAcc;

  final axes = [
    DisplayRadarAxis(
      label: '干扰抑制',
      score: referencePercentile(
        interference <= 0 ? 70 : interference,
        mean: 70,
        sd: 30,
        higherIsBetter: false,
      ),
    ),
    DisplayRadarAxis(
      label: '冲突准确',
      score: referencePercentile(
        accInterference,
        mean: 0.05,
        sd: 0.05,
        higherIsBetter: false,
      ),
    ),
    DisplayRadarAxis(
      label: '反应速度',
      score: referencePercentile(
        incongRt <= 0 ? 650 : incongRt,
        mean: 650,
        sd: 120,
        higherIsBetter: false,
      ),
    ),
    DisplayRadarAxis(
      label: '反应稳定',
      score: referencePercentile(
        rtCv <= 0 ? 0.22 : rtCv,
        mean: 0.22,
        sd: 0.07,
        higherIsBetter: false,
      ),
    ),
    DisplayRadarAxis(
      label: '综合效率',
      score: referencePercentile(
        inverseEfficiency,
        mean: 720,
        sd: 180,
        higherIsBetter: false,
      ),
    ),
  ];
  return ParadigmDisplayReportModel(
    title: 'Stroop 评估报告',
    appBarTitle: 'Stroop 行为与脑电报告',
    startTimeMs: report.startTime,
    endReason: endReason,
    radarAxes: axes,
    insightPrimary: ParadigmInsightCopy.primary(
      axes: axes,
      radarAbility: const {
        '干扰抑制': '冲突干扰抑制',
        '冲突准确': '冲突条件准确优势',
        '反应速度': '信息加工速度',
        '反应稳定': '反应时稳定性',
        '综合效率': '速度—准确综合效率',
      },
      behaviorName: '干扰效应',
      behaviorRaw: interference <= 0 ? 70 : interference,
      behaviorMean: 70,
      behaviorSd: 30,
      behaviorHigherIsBetter: false,
      behaviorAbility: '抗干扰效率',
      avoidRadarLabels: const {'干扰抑制'},
    ),
    insightEeg: ParadigmInsightCopy.eeg(
      hasEeg: eegResult != null,
      markerName: 'N450窗前额激活',
      side: ParadigmInsightCopy.eegSideFromResult(eegResult),
      higherIsBetter: true,
      ability: '冲突监测相关神经应答',
    ),
    outcomeTitle: '一致 / 不一致 反应结局',
    outcomes: [
      DisplayOutcomeRow(
        label: '一致',
        goodLabel: '正确 $congCorrect',
        badLabel: '错误 ${cong.length - congCorrect}',
        goodRate: congAcc,
        goodColor: const Color(0xFF16A34A),
      ),
      DisplayOutcomeRow(
        label: '不一致',
        goodLabel: '正确 $incongCorrect',
        badLabel: '错误 ${incong.length - incongCorrect}',
        goodRate: incongAcc,
        goodColor: const Color(0xFF0891B2),
      ),
    ],
    miniMetrics: [
      ('总正确率', '${(overallAcc * 100).toStringAsFixed(1)}%'),
      ('干扰效应', '${interference.toStringAsFixed(0)} ms'),
      ('RT 变异', rtCv.toStringAsFixed(2)),
    ],
    rtTrendTitle: '反应速度与冲突过程',
    rtTrendLegend: '绿：一致正确　青：不一致正确　橙：错误/遗漏',
    rtPoints: [
      for (var i = 0; i < formal.length; i++)
        DisplayRtPoint(
          index: i,
          rt: formal[i].rt?.toDouble(),
          color: !formal[i].isCorrect
              ? const Color(0xFFF97316)
              : formal[i].condition == 'incongruent'
                  ? const Color(0xFF0891B2)
                  : const Color(0xFF16A34A),
        ),
    ],
    focusErpLabel: '不一致正确',
    controlErpLabel: '一致正确',
    eegResult: eegResult,
    eegProcessingError: eegProcessingError,
  );
}

/// 与旧 StroopEegCsvAdapter 一致：排除练习与遗漏试次。
List<ParadigmTrialOnset> stroopTrialsToOnsets(List<StroopTrialData> trials) {
  return trials
      .where((t) => !t.isPractice && !t.isMiss)
      .map(
        (t) => ParadigmTrialOnset(
          blockIndex: t.blockIndex,
          stimulusOnset: t.stimulusOnset,
          isFocus: t.condition == 'incongruent',
          isCorrect: t.isCorrect,
          isPractice: false,
        ),
      )
      .toList();
}

class StroopCombinedReportView extends StatelessWidget {
  final StroopReportData report;
  final ParadigmDisplayEegResult? eegResult;
  final String? eegProcessingError;
  final String endReason;

  const StroopCombinedReportView({
    super.key,
    required this.report,
    required this.eegResult,
    required this.eegProcessingError,
    required this.endReason,
  });

  @override
  Widget build(BuildContext context) {
    return ParadigmCombinedReportView(
      model: buildStroopReportModel(
        report: report,
        eegResult: eegResult,
        eegProcessingError: eegProcessingError,
        endReason: endReason,
      ),
    );
  }
}

class StroopReportDebugView extends StatefulWidget {
  const StroopReportDebugView({super.key});

  @override
  State<StroopReportDebugView> createState() => _StroopReportDebugViewState();
}

class _StroopReportDebugViewState extends State<StroopReportDebugView> {
  ParadigmDisplayEegResult? _result;
  late final StroopReportData _report;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now().millisecondsSinceEpoch;
    final trials = List.generate(48, (index) {
      final incongruent = index % 3 != 0;
      final correct = index % 9 != 0;
      return StroopTrialData(
        trialIndex: index + 1,
        blockIndex: index < 24 ? 1 : 2,
        isPractice: false,
        colorCount: 4,
        condition: incongruent ? 'incongruent' : 'congruent',
        word: '红',
        wordColorId: incongruent ? 'blue' : 'red',
        inkColorId: 'red',
        responseColorId: correct ? 'red' : 'blue',
        isCorrect: correct,
        isMiss: !correct && index % 17 == 0,
        stimulusOnset: now + index * 1400,
        trialEnd: now + index * 1400 + 900,
        rt: correct ? 520 + (index % 140) + (incongruent ? 80 : 0) : null,
        trialSeed: index,
      );
    });
    _report = StroopReportData(
      recordId: 'debug_stroop',
      guineaPigId: 'debug',
      sessionId: '$now',
      startTime: now,
      endTime: now + 70000,
      totalTrials: trials.length,
      formalTrials: trials.length,
      practiceTrials: 0,
      sessionMeta: const {'paradigmName': 'STROOP'},
      trials: trials,
      summaryByCondition:
          StroopBehaviorController.computeSummaryByCondition(trials),
      interferenceRtMs:
          StroopBehaviorController.computeInterferenceRt(trials),
    );
    _load();
  }

  Future<void> _load() async {
    final result = await ParadigmDisplayEegProcessor.processFromMock(
      ParadigmDisplayEegProfile.stroop,
    );
    if (mounted) setState(() => _result = result);
  }

  @override
  Widget build(BuildContext context) {
    return ParadigmCombinedReportView(
      model: buildStroopReportModel(
        report: _report,
        eegResult: _result,
        eegProcessingError: null,
        endReason: '调试预览',
      ),
    );
  }
}
