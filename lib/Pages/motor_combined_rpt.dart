import 'package:flutter/material.dart';

import '../Common/Algorithms/paradigm_display_eeg.dart';
import '../Common/Utils/paradigm_insight_copy.dart';
import '../Controller/motor_behavior_controller.dart';
import 'package:cognitive_psychological_assessment_system/Pages/paradigm_display_report.dart';

bool _isLeft(MotorTrialData t) => t.targetNormX < 0.5;

ParadigmDisplayReportModel buildMotorReportModel({
  required MotorReportData report,
  required ParadigmDisplayEegResult? eegResult,
  required String? eegProcessingError,
  required String endReason,
}) {
  final formal = report.trials.where((t) => !t.isPractice).toList();
  final rts = formal
      .where((t) => t.rt != null)
      .map((t) => t.rt!.toDouble())
      .toList();
  final medianRt = medianOf(rts);
  final rtCv = cvOf(rts);

  final distances = formal
      .where((t) => t.distancePx != null)
      .map((t) => t.distancePx!)
      .toList();
  final medianDist = distances.isEmpty
      ? (report.meanSpatialErrorPx ?? 0.0)
      : medianOf(distances);

  final responseRate =
      formal.isEmpty ? 0.0 : formal.where((t) => t.rt != null).length / formal.length;

  final leftRts = formal
      .where((t) => _isLeft(t) && t.rt != null)
      .map((t) => t.rt!.toDouble())
      .toList();
  final rightRts = formal
      .where((t) => !_isLeft(t) && t.rt != null)
      .map((t) => t.rt!.toDouble())
      .toList();
  final leftMed = medianOf(leftRts);
  final rightMed = medianOf(rightRts);
  final lrImbalance = (leftMed > 0 && rightMed > 0)
      ? (leftMed - rightMed).abs()
      : 0.0;

  final left = formal.where(_isLeft).toList();
  final right = formal.where((t) => !_isLeft(t)).toList();
  final leftHit = left.where((t) => t.isHit).length;
  final rightHit = right.where((t) => t.isHit).length;
  final leftRate = left.isEmpty ? 0.0 : leftHit / left.length;
  final rightRate = right.isEmpty ? 0.0 : rightHit / right.length;

  final axes = [
    DisplayRadarAxis(
      label: '反应速度',
      score: referencePercentile(
        medianRt <= 0 ? 450 : medianRt,
        mean: 450,
        sd: 120,
        higherIsBetter: false,
      ),
    ),
    DisplayRadarAxis(
      label: '点击精度',
      score: referencePercentile(
        medianDist <= 0 ? 12 : medianDist,
        mean: 12,
        sd: 8,
        higherIsBetter: false,
      ),
    ),
    DisplayRadarAxis(
      label: '反应稳定',
      score: referencePercentile(
        rtCv <= 0 ? 0.22 : rtCv,
        mean: 0.22,
        sd: 0.08,
        higherIsBetter: false,
      ),
    ),
    DisplayRadarAxis(
      label: '完成情况',
      score: referencePercentile(responseRate, mean: 0.95, sd: 0.05),
    ),
    DisplayRadarAxis(
      label: '左右均衡',
      score: referencePercentile(
        lrImbalance <= 0 ? 30 : lrImbalance,
        mean: 40,
        sd: 30,
        higherIsBetter: false,
      ),
    ),
  ];

  return ParadigmDisplayReportModel(
    title: 'Motor 评估报告',
    appBarTitle: 'Motor 行为与脑电报告',
    startTimeMs: report.startTime,
    endReason: endReason,
    radarAxes: axes,
    insightPrimary: ParadigmInsightCopy.primary(
      axes: axes,
      radarAbility: const {
        '反应速度': '感觉运动反应速度',
        '点击精度': '空间点击精度',
        '反应稳定': '反应时稳定性',
        '完成情况': '任务完成度',
        '左右均衡': '左右反应均衡性',
      },
      behaviorName: '中位反应时',
      behaviorRaw: medianRt <= 0 ? 450 : medianRt,
      behaviorMean: 450,
      behaviorSd: 120,
      behaviorHigherIsBetter: false,
      behaviorAbility: '感觉运动效率',
      avoidRadarLabels: const {'反应速度'},
    ),
    insightEeg: ParadigmInsightCopy.eeg(
      hasEeg: eegResult != null,
      markerName: 'MRCP/运动相关电位',
      side: ParadigmInsightCopy.eegSideFromResult(eegResult),
      higherIsBetter: true,
      ability: '运动准备相关神经应答',
    ),
    outcomeTitle: '左目标 / 右目标 反应结局',
    outcomes: [
      DisplayOutcomeRow(
        label: '左目标',
        goodLabel: '命中 $leftHit',
        badLabel: '未中 ${left.length - leftHit}',
        goodRate: leftRate,
        goodColor: const Color(0xFF16A34A),
      ),
      DisplayOutcomeRow(
        label: '右目标',
        goodLabel: '命中 $rightHit',
        badLabel: '未中 ${right.length - rightHit}',
        goodRate: rightRate,
        goodColor: const Color(0xFF0891B2),
      ),
    ],
    miniMetrics: [
      ('中位 RT', '${medianRt.toStringAsFixed(0)} ms'),
      ('空间误差', '${medianDist.toStringAsFixed(1)} px'),
      ('应答率', '${(responseRate * 100).toStringAsFixed(0)}%'),
    ],
    rtTrendTitle: '反应速度与左右目标过程',
    rtTrendLegend: '绿：左目标　青：右目标　橙：未应答',
    rtPoints: [
      for (var i = 0; i < formal.length; i++)
        DisplayRtPoint(
          index: i,
          rt: formal[i].rt?.toDouble(),
          nullBand: 0.12,
          color: formal[i].rt == null
              ? const Color(0xFFF97316)
              : _isLeft(formal[i])
                  ? const Color(0xFF16A34A)
                  : const Color(0xFF0891B2),
        ),
    ],
    focusErpLabel: '左目标反应',
    controlErpLabel: '右目标反应',
    eegResult: eegResult,
    eegProcessingError: eegProcessingError,
  );
}

List<ParadigmTrialOnset> motorTrialsToOnsets(List<MotorTrialData> trials) {
  return trials
      .where((t) => (t.responseOnset ?? t.stimulusOnset) != null)
      .map(
        (t) => ParadigmTrialOnset(
          blockIndex: t.blockIndex,
          stimulusOnset: (t.responseOnset ?? t.stimulusOnset)!,
          isFocus: _isLeft(t),
          isCorrect: t.rt != null || t.responseOnset != null,
          isPractice: t.isPractice,
        ),
      )
      .toList();
}

class MotorCombinedReportView extends StatelessWidget {
  final MotorReportData report;
  final ParadigmDisplayEegResult? eegResult;
  final String? eegProcessingError;
  final String endReason;

  const MotorCombinedReportView({
    super.key,
    required this.report,
    required this.eegResult,
    required this.eegProcessingError,
    required this.endReason,
  });

  @override
  Widget build(BuildContext context) {
    return ParadigmCombinedReportView(
      model: buildMotorReportModel(
        report: report,
        eegResult: eegResult,
        eegProcessingError: eegProcessingError,
        endReason: endReason,
      ),
    );
  }
}

class MotorReportDebugView extends StatefulWidget {
  const MotorReportDebugView({super.key});

  @override
  State<MotorReportDebugView> createState() => _MotorReportDebugViewState();
}

class _MotorReportDebugViewState extends State<MotorReportDebugView> {
  ParadigmDisplayEegResult? _result;
  late final MotorReportData _report;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now().millisecondsSinceEpoch;
    final trials = List.generate(24, (i) {
      final left = i % 2 == 0;
      final miss = i % 10 == 0;
      final stim = now + i * 1200;
      final rt = miss ? null : 380 + i % 150;
      return MotorTrialData(
        trialIndex: i + 1,
        blockIndex: 1,
        isPractice: false,
        difficultyLevel: 1,
        targetNormX: left ? 0.3 : 0.7,
        targetNormY: 0.5,
        targetDiameterDp: 48,
        touchNormX: miss ? null : (left ? 0.31 : 0.69),
        touchNormY: miss ? null : 0.51,
        distancePx: miss ? null : 4.0 + i % 8,
        isHit: !miss,
        stimulusOnset: stim,
        responseOnset: miss ? null : stim + (rt ?? 0),
        trialEnd: stim + 800,
        rt: rt,
        trialSeed: i,
      );
    });
    _report = MotorReportData(
      recordId: 'debug_motor',
      guineaPigId: 'debug',
      sessionId: '$now',
      startTime: now,
      endTime: now + 40000,
      totalTrials: trials.length,
      formalTrials: trials.length,
      sessionMeta: const {'paradigmName': 'MOTOR'},
      trials: trials,
      hitRate: MotorBehaviorController.hitRate(trials),
      rtMeanMs: MotorBehaviorController.rtMean(trials),
      meanSpatialErrorPx: MotorBehaviorController.meanSpatialErrorPx(trials),
    );
    _load();
  }

  Future<void> _load() async {
    final result = await ParadigmDisplayEegProcessor.processFromMock(
      ParadigmDisplayEegProfile.motor,
    );
    if (mounted) setState(() => _result = result);
  }

  @override
  Widget build(BuildContext context) {
    return ParadigmCombinedReportView(
      model: buildMotorReportModel(
        report: _report,
        eegResult: _result,
        eegProcessingError: null,
        endReason: '调试预览',
      ),
    );
  }
}
