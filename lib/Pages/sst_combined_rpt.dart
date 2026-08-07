import 'package:flutter/material.dart';

import '../Common/Algorithms/paradigm_display_eeg.dart';
import '../Common/Utils/paradigm_insight_copy.dart';
import '../Controller/sst_behavior_controller.dart';
import 'package:cognitive_psychological_assessment_system/Pages/paradigm_display_report.dart';

ParadigmDisplayReportModel buildSstReportModel({
  required SSTReportData report,
  required ParadigmDisplayEegResult? eegResult,
  required String? eegProcessingError,
  required String endReason,
}) {
  final go = report.trials.where((t) => t.condition == 'Go').toList();
  final stop = report.trials.where((t) => t.condition == 'Stop').toList();
  final goHits = go.where((t) => t.isCorrect).length;
  final stopOk = stop.where((t) => t.outcome == 'stopSuccess').length;
  final goAcc = report.goAccuracy;
  final stopRate = report.stopSuccessRate;
  final meanGoRt = report.meanGoRt;
  final ssrt = report.ssrtEstimated;
  final goRts = go
      .where((t) => t.isCorrect && t.rt != null)
      .map((t) => t.rt!.toDouble())
      .toList();
  final rtCv = cvOf(goRts);

  final axes = [
    DisplayRadarAxis(
      label: '停止抑制',
      score: referencePercentile(stopRate, mean: 0.50, sd: 0.12),
    ),
    DisplayRadarAxis(
      label: 'Go执行',
      score: referencePercentile(goAcc, mean: 0.92, sd: 0.06),
    ),
    DisplayRadarAxis(
      label: 'SSRT效能',
      score: referencePercentile(
        ssrt <= 0 ? 220 : ssrt,
        mean: 220,
        sd: 50,
        higherIsBetter: false,
      ),
    ),
    DisplayRadarAxis(
      label: '反应速度',
      score: referencePercentile(
        meanGoRt <= 0 ? 420 : meanGoRt,
        mean: 420,
        sd: 70,
        higherIsBetter: false,
      ),
    ),
    DisplayRadarAxis(
      label: '持续稳定',
      score: referencePercentile(
        rtCv <= 0 ? 0.20 : rtCv,
        mean: 0.20,
        sd: 0.06,
        higherIsBetter: false,
      ),
    ),
  ];
  return ParadigmDisplayReportModel(
    title: 'SST 评估报告',
    appBarTitle: 'SST 行为与脑电报告',
    startTimeMs: report.startTime,
    endReason: endReason,
    radarAxes: axes,
    insightPrimary: ParadigmInsightCopy.primary(
      axes: axes,
      radarAbility: const {
        '停止抑制': '反应停止能力',
        'Go执行': 'Go试次执行准确性',
        'SSRT效能': '反应抑制速度',
        '反应速度': '信息加工速度',
        '持续稳定': '表现稳定性',
      },
      behaviorName: 'SSRT',
      behaviorRaw: ssrt <= 0 ? 220 : ssrt,
      behaviorMean: 220,
      behaviorSd: 50,
      behaviorHigherIsBetter: false,
      behaviorAbility: '反应抑制速度',
      avoidRadarLabels: const {'SSRT效能'},
    ),
    insightEeg: ParadigmInsightCopy.eeg(
      hasEeg: eegResult != null,
      markerName: 'Stop-P3窗前额激活',
      side: ParadigmInsightCopy.eegSideFromResult(eegResult),
      higherIsBetter: true,
      ability: '抑制实施相关神经应答',
    ),
    outcomeTitle: 'Go / Stop 反应结局',
    outcomes: [
      DisplayOutcomeRow(
        label: 'Go',
        goodLabel: '正确 $goHits',
        badLabel: '错误 ${go.length - goHits}',
        goodRate: goAcc,
        goodColor: const Color(0xFF16A34A),
      ),
      DisplayOutcomeRow(
        label: 'Stop',
        goodLabel: '成功抑制 $stopOk',
        badLabel: '失败 ${stop.length - stopOk}',
        goodRate: stopRate,
        goodColor: const Color(0xFF0891B2),
      ),
    ],
    miniMetrics: [
      ('SSRT', '${ssrt.toStringAsFixed(0)} ms'),
      ('Go RT', '${meanGoRt.toStringAsFixed(0)} ms'),
      ('终末 SSD', '${report.ssdFinal.toStringAsFixed(0)} ms'),
    ],
    rtTrendTitle: 'Go 反应速度与抑制过程',
    rtTrendLegend: '绿：Go正确　青菱形：Stop成功　橙：Stop失败/Go错误',
    rtPoints: [
      for (var i = 0; i < report.trials.length; i++)
        DisplayRtPoint(
          index: i,
          rt: report.trials[i].rt?.toDouble(),
          nullBand: report.trials[i].outcome == 'stopSuccess' ? 0.55 : 0.08,
          color: report.trials[i].condition == 'Stop'
              ? (report.trials[i].outcome == 'stopSuccess'
                  ? const Color(0xFF0891B2)
                  : const Color(0xFFF97316))
              : (report.trials[i].isCorrect
                  ? const Color(0xFF16A34A)
                  : const Color(0xFFF97316)),
        ),
    ],
    focusErpLabel: 'Stop成功',
    controlErpLabel: 'Go正确',
    eegResult: eegResult,
    eegProcessingError: eegProcessingError,
  );
}

/// SST：Stop 以 stop 信号触发时刻（triggerTime）为锁时更贴合抑制成分。
List<ParadigmTrialOnset> sstTrialsToOnsets(List<SSTTrialData> trials) {
  return trials
      .map(
        (t) => ParadigmTrialOnset(
          blockIndex: t.blockIndex,
          stimulusOnset:
              t.condition == 'Stop' ? t.triggerTime : t.startTime,
          isFocus: t.condition == 'Stop',
          isCorrect: t.isCorrect,
          isPractice: false,
        ),
      )
      .toList();
}

class SstCombinedReportView extends StatelessWidget {
  final SSTReportData report;
  final ParadigmDisplayEegResult? eegResult;
  final String? eegProcessingError;
  final String endReason;

  const SstCombinedReportView({
    super.key,
    required this.report,
    required this.eegResult,
    required this.eegProcessingError,
    required this.endReason,
  });

  @override
  Widget build(BuildContext context) {
    return ParadigmCombinedReportView(
      model: buildSstReportModel(
        report: report,
        eegResult: eegResult,
        eegProcessingError: eegProcessingError,
        endReason: endReason,
      ),
    );
  }
}

class SstReportDebugView extends StatefulWidget {
  const SstReportDebugView({super.key});

  @override
  State<SstReportDebugView> createState() => _SstReportDebugViewState();
}

class _SstReportDebugViewState extends State<SstReportDebugView> {
  ParadigmDisplayEegResult? _result;
  late final SSTReportData _report;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now().millisecondsSinceEpoch;
    final trials = List.generate(40, (index) {
      final isStop = index % 4 == 0;
      final correct = isStop ? index % 2 == 0 : index % 13 != 0;
      return SSTTrialData(
        trialIndex: index + 1,
        blockIndex: index < 20 ? 1 : 2,
        condition: isStop ? 'Stop' : 'Go',
        ssd: 200 + (index % 5) * 50,
        startTime: now + index * 1400,
        triggerTime: now + index * 1400 + (isStop ? 250 : 0),
        rt: isStop ? (correct ? null : 320 + index % 80) : (correct ? 360 + index % 90 : null),
        userChoice: correct || !isStop ? 'left' : 'right',
        isCorrect: correct,
        outcome: isStop
            ? (correct ? 'stopSuccess' : 'stopFailure')
            : (correct ? 'goCorrect' : 'goOmission'),
      );
    });
    _report = SSTBehaviorController().calculateMetrics(
      trials: trials,
      totalBlocks: 2,
      initialSsd: 250,
      recordId: 'debug_sst',
      guineaPigId: 'debug',
      sessionId: '$now',
    );
    _load();
  }

  Future<void> _load() async {
    final result =
        await ParadigmDisplayEegProcessor.processFromMock(ParadigmDisplayEegProfile.sst);
    if (mounted) setState(() => _result = result);
  }

  @override
  Widget build(BuildContext context) {
    return ParadigmCombinedReportView(
      model: buildSstReportModel(
        report: _report,
        eegResult: _result,
        eegProcessingError: null,
        endReason: '调试预览',
      ),
    );
  }
}
