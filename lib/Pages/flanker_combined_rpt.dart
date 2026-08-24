import 'package:flutter/material.dart';

import '../Common/Algorithms/paradigm_display_eeg.dart';
import '../Common/Utils/paradigm_insight_copy.dart';
import '../Controller/flanker_behavior_controller.dart';
import 'package:cognitive_psychological_assessment_system/Pages/paradigm_display_report.dart';

ParadigmDisplayReportModel buildFlankerReportModel({
  required FlankerReportData report,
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
  final interference =
      report.interferenceRtMs ?? (incongRt > 0 && congRt > 0 ? incongRt - congRt : 0);
  final overallAcc = formal.isEmpty
      ? 0.0
      : formal.where((t) => t.isCorrect).length / formal.length;
  final allCorrectRts = formal
      .where((t) => t.isCorrect && t.rt != null)
      .map((t) => t.rt!.toDouble())
      .toList();
  final rtCv = cvOf(allCorrectRts);
  final accInterference = congAcc - incongAcc;
  final overallScoreAxes = [
    DisplayRadarAxis(
      label: '冲突抑制',
      score: referencePercentile(
        interference <= 0 ? 45 : interference,
        mean: 55,
        sd: 25,
        higherIsBetter: false,
      ),
    ),
    DisplayRadarAxis(
      label: '抗干扰准确',
      score: referencePercentile(
        accInterference,
        mean: 0.05,
        sd: 0.05,
        higherIsBetter: false,
      ),
    ),
    DisplayRadarAxis(
      label: '选择准确',
      score: referencePercentile(overallAcc, mean: 0.90, sd: 0.07),
    ),
    DisplayRadarAxis(
      label: '反应速度',
      score: referencePercentile(
        incongRt <= 0 ? 480 : incongRt,
        mean: 480,
        sd: 90,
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
  ];
  return ParadigmDisplayReportModel(
    title: 'Flanker 评估报告',
    appBarTitle: 'Flanker 行为与脑电报告',
    startTimeMs: report.startTime,
    endReason: endReason,
    radarAxes: overallScoreAxes,
    insightPrimary: ParadigmInsightCopy.primary(
      axes: overallScoreAxes,
      radarAbility: const {
        '冲突抑制': '冲突抑制能力',
        '抗干扰准确': '冲突条件准确优势',
        '选择准确': '目标选择准确性',
        '反应速度': '信息加工速度',
        '反应稳定': '表现稳定性',
      },
      behaviorName: '干扰效应',
      behaviorRaw: interference <= 0 ? 55 : interference.toDouble(),
      behaviorMean: 55,
      behaviorSd: 25,
      behaviorHigherIsBetter: false,
      behaviorAbility: '抗干扰效率',
      avoidRadarLabels: const {'冲突抑制'},
    ),
    insightEeg: ParadigmInsightCopy.eeg(
      hasEeg: eegResult != null,
      markerName: 'N2窗前额激活',
      side: ParadigmInsightCopy.eegSideFromResult(eegResult),
      higherIsBetter: true,
      ability: '冲突监控神经应答',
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

List<ParadigmTrialOnset> flankerTrialsToOnsets(List<FlankerTrialData> trials) {
  return trials
      .map(
        (t) => ParadigmTrialOnset(
          blockIndex: t.blockIndex,
          stimulusOnset: t.stimulusOnset,
          isFocus: t.condition == 'incongruent',
          isCorrect: t.isCorrect,
          isPractice: t.isPractice,
        ),
      )
      .toList();
}

class FlankerCombinedReportView extends StatelessWidget {
  final FlankerReportData report;
  final ParadigmDisplayEegResult? eegResult;
  final String? eegProcessingError;
  final String endReason;

  const FlankerCombinedReportView({
    super.key,
    required this.report,
    required this.eegResult,
    required this.eegProcessingError,
    required this.endReason,
  });

  @override
  Widget build(BuildContext context) {
    return ParadigmCombinedReportView(
      model: buildFlankerReportModel(
        report: report,
        eegResult: eegResult,
        eegProcessingError: eegProcessingError,
        endReason: endReason,
      ),
    );
  }
}

class FlankerReportDebugView extends StatefulWidget {
  const FlankerReportDebugView({super.key});

  @override
  State<FlankerReportDebugView> createState() => _FlankerReportDebugViewState();
}

class _FlankerReportDebugViewState extends State<FlankerReportDebugView> {
  ParadigmDisplayEegResult? _result;
  late final FlankerReportData _report;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now().millisecondsSinceEpoch;
    final trials = List.generate(40, (index) {
      final incongruent = index % 3 == 0;
      final correct = index % 11 != 0;
      return FlankerTrialData(
        trialIndex: index + 1,
        blockIndex: index < 20 ? 1 : 2,
        isPractice: false,
        soaMs: 500,
        condition: incongruent ? 'incongruent' : 'congruent',
        centerDirection: 'left',
        arrowPattern: incongruent ? '>>><>' : '<<<<<',
        responseDirection: correct ? 'left' : 'right',
        isCorrect: correct,
        isMiss: false,
        stimulusOnset: now + index * 1200,
        trialEnd: now + index * 1200 + 800,
        rt: correct ? 380 + index % 120 : null,
        trialSeed: index,
      );
    });
    _report = FlankerReportData(
      recordId: 'debug_flanker',
      guineaPigId: 'debug',
      sessionId: '$now',
      startTime: now,
      endTime: now + 60000,
      totalTrials: trials.length,
      formalTrials: trials.length,
      practiceTrials: 0,
      sessionMeta: const {'paradigmName': 'FLANKER'},
      trials: trials,
      summaryByCondition:
          FlankerBehaviorController.computeSummaryByCondition(trials),
      interferenceRtMs:
          FlankerBehaviorController.computeInterferenceRt(trials),
    );
    _load();
  }

  Future<void> _load() async {
    final result =
        await ParadigmDisplayEegProcessor.processFromMock(ParadigmDisplayEegProfile.flanker);
    if (mounted) setState(() => _result = result);
  }

  @override
  Widget build(BuildContext context) {
    return ParadigmCombinedReportView(
      model: buildFlankerReportModel(
        report: _report,
        eegResult: _result,
        eegProcessingError: null,
        endReason: '调试预览',
      ),
    );
  }
}
