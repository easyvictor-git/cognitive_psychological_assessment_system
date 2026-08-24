import 'dart:math';

import 'package:flutter/material.dart';

import '../Common/Algorithms/gonogo_eeg_processor.dart';
import '../Common/Algorithms/paradigm_display_eeg.dart';
import '../Common/Utils/paradigm_insight_copy.dart';
import '../Controller/gonogo_behavior_controller.dart';
import 'package:cognitive_psychological_assessment_system/Pages/paradigm_display_report.dart';

ParadigmDisplayReportModel buildGonogoReportModel({
  required GonogoReportData report,
  required String endReason,
  String? eegProcessingError,
  ParadigmDisplayEegResult? eegResult,
}) {
  final metrics = _GonogoMetrics.fromReport(report);
  const radarLabels = ['抑制控制', '执行可靠', '辨别能力', '反应速度', '持续稳定'];
  final axes = List.generate(
    metrics.radarScores.length,
    (i) => DisplayRadarAxis(
      label: radarLabels[i],
      score: metrics.radarScores[i],
    ),
  );
  return ParadigmDisplayReportModel(
    title: 'Go/No-Go 评估报告',
    appBarTitle: 'Go/No-Go 行为与脑电报告',
    startTimeMs: report.startTime,
    endReason: endReason,
    radarAxes: axes,
    insightPrimary: ParadigmInsightCopy.primary(
      axes: axes,
      radarAbility: const {
        '抑制控制': '冲动抑制能力',
        '执行可靠': '执行准确性',
        '辨别能力': '刺激辨别能力',
        '反应速度': '反应加工速度',
        '持续稳定': '表现稳定性',
      },
      behaviorName: '辨别指数 d′',
      behaviorRaw: metrics.dPrime,
      behaviorMean: 2.2,
      behaviorSd: 0.7,
      behaviorHigherIsBetter: true,
      behaviorAbility: '刺激辨别能力',
      avoidRadarLabels: const {'辨别能力'},
    ),
    insightEeg: ParadigmInsightCopy.eeg(
      hasEeg: eegResult != null,
      markerName: 'N2窗前额激活',
      side: ParadigmInsightCopy.eegSideFromResult(eegResult),
      higherIsBetter: true,
      ability: '抑制相关神经应答',
    ),
    outcomeTitle: 'Go / No-Go 反应结局',
    outcomes: [
      DisplayOutcomeRow(
        label: 'Go',
        goodLabel: '命中 ${metrics.goHits}',
        badLabel: '遗漏 ${metrics.goMisses}',
        goodRate: metrics.goHitRate,
        goodColor: const Color(0xFF16A34A),
      ),
      DisplayOutcomeRow(
        label: 'No-Go',
        goodLabel: '正确抑制 ${metrics.noGoCorrect}',
        badLabel: '冲动错误 ${metrics.noGoFalseAlarms}',
        goodRate: metrics.noGoCorrectRate,
        goodColor: const Color(0xFF0891B2),
      ),
    ],
    miniMetrics: [
      ('辨别指数 d′', metrics.dPrime.toStringAsFixed(2)),
      ('Go RT 中位数', '${metrics.medianGoRt.toStringAsFixed(0)} ms'),
      ('RT 变异系数', metrics.rtCv.toStringAsFixed(2)),
    ],
    rtTrendTitle: '反应速度与抑制过程',
    rtTrendLegend: '绿：Go 命中　青：No-Go 正确抑制　橙：遗漏/冲动错误',
    rtPoints: [
      for (var i = 0; i < metrics.formalTrials.length; i++)
        DisplayRtPoint(
          index: i,
          rt: metrics.formalTrials[i].rt?.toDouble(),
          nullBand: !metrics.formalTrials[i].isGo &&
                  metrics.formalTrials[i].isCorrect
              ? 0.55
              : 0.08,
          color: !metrics.formalTrials[i].isCorrect
              ? const Color(0xFFF97316)
              : metrics.formalTrials[i].isGo
                  ? const Color(0xFF16A34A)
                  : const Color(0xFF0891B2),
        ),
    ],
    focusErpLabel: 'No-Go 正确抑制',
    controlErpLabel: 'Go 命中',
    eegResult: eegResult,
    eegProcessingError: eegProcessingError,
  );
}

class GonogoCombinedReportView extends StatelessWidget {
  final GonogoReportData report;
  final GonogoEEGResult? eegResult;
  final String? eegProcessingError;
  final String endReason;

  const GonogoCombinedReportView({
    super.key,
    required this.report,
    required this.eegResult,
    required this.eegProcessingError,
    required this.endReason,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2F2F7),
      appBar: AppBar(
        title: const Text('Go/No-Go 行为与脑电报告'),
        automaticallyImplyLeading: false,
        actions: [
          TextButton.icon(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.check),
            label: const Text('完成'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: GonogoReportContent(
        report: report,
        eegResult: eegResult,
        eegProcessingError: eegProcessingError,
        endReason: endReason,
      ),
    );
  }
}

class GonogoReportContent extends StatelessWidget {
  final GonogoReportData report;
  final GonogoEEGResult? eegResult;
  final String? eegProcessingError;
  final String endReason;

  const GonogoReportContent({
    super.key,
    required this.report,
    this.eegResult,
    this.eegProcessingError,
    this.endReason = '调试预览',
  });

  @override
  Widget build(BuildContext context) {
    final metrics = _GonogoMetrics.fromReport(report);
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 1050;
        if (!wide) {
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _ReportHeader(report: report, endReason: endReason),
              const SizedBox(height: 14),
              _RadarCard(metrics: metrics),
              const SizedBox(height: 12),
              _InsightCard(metrics: metrics, eegResult: eegResult),
              const SizedBox(height: 12),
              _OutcomeCard(metrics: metrics),
              const SizedBox(height: 12),
              _RtTrendCard(trials: metrics.formalTrials),
              const SizedBox(height: 12),
              _TopographyCard(result: eegResult),
              const SizedBox(height: 12),
              _EegQualityCard(
                result: eegResult,
                processingError: eegProcessingError,
              ),
              const SizedBox(height: 12),
              _ErpCard(result: eegResult),
              const SizedBox(height: 12),
              _PowerStackCard(result: eegResult),
            ],
          );
        }
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _ReportHeader(report: report, endReason: endReason),
              const SizedBox(height: 14),
              const Row(
                children: [
                  Expanded(
                    flex: 28,
                    child: _SectionHeader('综合评价 (Overall Evaluation)'),
                  ),
                  SizedBox(width: 16),
                  Expanded(
                    flex: 38,
                    child: _SectionHeader('行为学表现 (Behavioral Performance)'),
                  ),
                  SizedBox(width: 16),
                  Expanded(
                    flex: 34,
                    child: _SectionHeader('脑生理指标 (Neuro-Metrics)'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      flex: 28,
                      child: SingleChildScrollView(
                        child: Column(
                          children: [
                            _RadarCard(metrics: metrics),
                            const SizedBox(height: 12),
                            _InsightCard(
                              metrics: metrics,
                              eegResult: eegResult,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      flex: 38,
                      child: SingleChildScrollView(
                        child: Column(
                          children: [
                            _OutcomeCard(metrics: metrics),
                            const SizedBox(height: 12),
                            _RtTrendCard(trials: metrics.formalTrials),
                            const SizedBox(height: 12),
                            _TopographyCard(result: eegResult),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      flex: 34,
                      child: SingleChildScrollView(
                        child: Column(
                          children: [
                            _EegQualityCard(
                              result: eegResult,
                              processingError: eegProcessingError,
                            ),
                            const SizedBox(height: 12),
                            _ErpCard(result: eegResult),
                            const SizedBox(height: 12),
                            _PowerStackCard(result: eegResult),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _GonogoMetrics {
  final List<GonogoTrialData> formalTrials;
  final int goTrials;
  final int goHits;
  final int noGoTrials;
  final int noGoCorrect;
  final double goHitRate;
  final double noGoCorrectRate;
  final double dPrime;
  final double medianGoRt;
  final double rtCv;
  final List<double> radarScores;

  const _GonogoMetrics({
    required this.formalTrials,
    required this.goTrials,
    required this.goHits,
    required this.noGoTrials,
    required this.noGoCorrect,
    required this.goHitRate,
    required this.noGoCorrectRate,
    required this.dPrime,
    required this.medianGoRt,
    required this.rtCv,
    required this.radarScores,
  });

  int get noGoFalseAlarms => noGoTrials - noGoCorrect;
  int get goMisses => goTrials - goHits;
  int get overallScore => radarScores.isEmpty
      ? 0
      : (radarScores.reduce((a, b) => a + b) / 5).round();

  static _GonogoMetrics fromReport(GonogoReportData report) {
    final formal = report.trials.where((trial) => !trial.isPractice).toList();
    final go = formal.where((trial) => trial.isGo).toList();
    final noGo = formal.where((trial) => !trial.isGo).toList();
    final goHits = go.where((trial) => trial.isCorrect).length;
    final noGoCorrect = noGo.where((trial) => trial.isCorrect).length;
    final hitRate = go.isEmpty ? 0.0 : goHits / go.length;
    final correctRejectRate = noGo.isEmpty ? 0.0 : noGoCorrect / noGo.length;
    final correctedHitRate = (goHits + 0.5) / (go.length + 1);
    final falseAlarms = noGo.length - noGoCorrect;
    final correctedFalseAlarmRate = (falseAlarms + 0.5) / (noGo.length + 1);
    final dPrime = go.isEmpty || noGo.isEmpty
        ? 0.0
        : _normalQuantile(correctedHitRate) -
            _normalQuantile(correctedFalseAlarmRate);
    final correctRts = go
        .where((trial) => trial.isCorrect && trial.rt != null)
        .map((trial) => trial.rt!.toDouble())
        .toList();
    final medianRt = _median(correctRts);
    final meanRt = correctRts.isEmpty
        ? 0.0
        : correctRts.reduce((a, b) => a + b) / correctRts.length;
    final variance = correctRts.length < 2
        ? 0.0
        : correctRts
                .map((value) => pow(value - meanRt, 2).toDouble())
                .reduce((a, b) => a + b) /
            (correctRts.length - 1);
    final cv = meanRt <= 0 ? 0.0 : sqrt(variance) / meanRt;

    // 展示参考参数：原始指标按文献常模 mean/sd 得 z，再经 tanh 软饱和映射到约 60–100（均值 80）。
    // 后续接入医院自有常模时只需替换这五组 mean/sd。
    final scores = [
      _referenceRadarScore(correctRejectRate, mean: 0.85, sd: 0.10),
      _referenceRadarScore(hitRate, mean: 0.95, sd: 0.05),
      _referenceRadarScore(dPrime, mean: 2.20, sd: 0.70),
      _referenceRadarScore(
        medianRt <= 0 ? 420 : medianRt,
        mean: 420,
        sd: 80,
        higherIsBetter: false,
      ),
      _referenceRadarScore(
        cv <= 0 ? 0.22 : cv,
        mean: 0.22,
        sd: 0.07,
        higherIsBetter: false,
      ),
    ];
    return _GonogoMetrics(
      formalTrials: formal,
      goTrials: go.length,
      goHits: goHits,
      noGoTrials: noGo.length,
      noGoCorrect: noGoCorrect,
      goHitRate: hitRate,
      noGoCorrectRate: correctRejectRate,
      dPrime: dPrime,
      medianGoRt: medianRt,
      rtCv: cv,
      radarScores: scores,
    );
  }
}

/// 常模雷达分：均值 → 80，软饱和逼近 60 / 100。
/// score = 80 + 20 · tanh(z / 2)
double _referenceRadarScore(
  double raw, {
  required double mean,
  required double sd,
  bool higherIsBetter = true,
}) {
  if (!raw.isFinite || sd <= 0) return 80;
  var z = (raw - mean) / sd;
  if (!higherIsBetter) z = -z;
  return (80 + 20 * _tanh(z / 2)).clamp(60.0, 100.0);
}

double _tanh(double x) {
  if (x > 20) return 1;
  if (x < -20) return -1;
  final e2 = exp(2 * x);
  return (e2 - 1) / (e2 + 1);
}

double _normalQuantile(double probability) {
  final p = probability.clamp(0.000001, 0.999999);
  const a = [
    -39.6968302866538,
    220.946098424521,
    -275.928510446969,
    138.357751867269,
    -30.6647980661472,
    2.50662827745924,
  ];
  const b = [
    -54.4760987982241,
    161.585836858041,
    -155.698979859887,
    66.8013118877197,
    -13.2806815528857,
  ];
  const c = [
    -0.00778489400243029,
    -0.322396458041136,
    -2.40075827716184,
    -2.54973253934373,
    4.37466414146497,
    2.93816398269878,
  ];
  const d = [
    0.00778469570904146,
    0.32246712907004,
    2.445134137143,
    3.75440866190742,
  ];
  const low = 0.02425;
  const high = 1 - low;
  if (p < low) {
    final q = sqrt(-2 * log(p));
    return (((((c[0] * q + c[1]) * q + c[2]) * q + c[3]) * q + c[4]) * q +
            c[5]) /
        ((((d[0] * q + d[1]) * q + d[2]) * q + d[3]) * q + 1);
  }
  if (p > high) {
    final q = sqrt(-2 * log(1 - p));
    return -(((((c[0] * q + c[1]) * q + c[2]) * q + c[3]) * q + c[4]) * q +
            c[5]) /
        ((((d[0] * q + d[1]) * q + d[2]) * q + d[3]) * q + 1);
  }
  final q = p - 0.5;
  final r = q * q;
  return (((((a[0] * r + a[1]) * r + a[2]) * r + a[3]) * r + a[4]) * r + a[5]) *
      q /
      (((((b[0] * r + b[1]) * r + b[2]) * r + b[3]) * r + b[4]) * r + 1);
}

double _median(List<double> values) {
  if (values.isEmpty) return 0;
  final sorted = List<double>.from(values)..sort();
  final middle = sorted.length ~/ 2;
  return sorted.length.isOdd
      ? sorted[middle]
      : (sorted[middle - 1] + sorted[middle]) / 2;
}

class _ReportHeader extends StatelessWidget {
  final GonogoReportData report;
  final String endReason;

  const _ReportHeader({required this.report, required this.endReason});

  @override
  Widget build(BuildContext context) {
    final date = DateTime.fromMillisecondsSinceEpoch(report.startTime);
    String two(int value) => value.toString().padLeft(2, '0');
    final subject = currentReportSubjectName();
    return Wrap(
      spacing: 10,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        const Icon(Icons.psychology, color: Color(0xFF0E7490), size: 28),
        const Text(
          'Go/No-Go 评估报告',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
        ),
        Chip(
          avatar: const Icon(Icons.person_outline, size: 16),
          label: Text('被试：$subject'),
        ),
        Text(
          '${date.year}-${two(date.month)}-${two(date.day)} '
          '${two(date.hour)}:${two(date.minute)}',
          style: const TextStyle(color: Colors.black54),
        ),
        Chip(label: Text(endReason)),
        const Chip(
          avatar: Icon(Icons.monitor_heart_outlined, size: 16),
          label: Text('行为 + EEG'),
        ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String text;

  const _SectionHeader(this.text);

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: Colors.black54,
          letterSpacing: 0.4,
        ),
      );
}

class _ReportCard extends StatelessWidget {
  final Widget child;

  const _ReportCard({required this.child});

  @override
  Widget build(BuildContext context) => Card(
        margin: EdgeInsets.zero,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: Color(0x14000000)),
        ),
        child: Padding(padding: const EdgeInsets.all(14), child: child),
      );
}

class _RadarCard extends StatelessWidget {
  final _GonogoMetrics metrics;

  const _RadarCard({required this.metrics});

  @override
  Widget build(BuildContext context) {
    return _ReportCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '认知效能综合得分',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 270,
            width: double.infinity,
            child: CustomPaint(
              painter: _RadarPainter(
                scores: metrics.radarScores,
                labels: const ['抑制控制', '执行可靠', '辨别能力', '反应速度', '持续稳定'],
                totalScore: metrics.overallScore,
              ),
            ),
          ),
          const Text(
            '各维度由原始指标按参考均值和标准差转换为正态百分位；总分为五维均值。',
            style: TextStyle(fontSize: 10, color: Colors.black54),
          ),
        ],
      ),
    );
  }
}

class _RadarPainter extends CustomPainter {
  final List<double> scores;
  final List<String> labels;
  final int totalScore;

  const _RadarPainter({
    required this.scores,
    required this.labels,
    required this.totalScore,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2 + 4);
    final radius = min(size.width, size.height) / 2 - 30;
    for (var level = 1; level <= 4; level++) {
      _polygon(
        canvas,
        center,
        radius * level / 4,
        Paint()
          ..color = Colors.blueGrey.withOpacity(0.16)
          ..style = PaintingStyle.stroke,
      );
    }
    final dataPath = Path();
    for (var index = 0; index < 5; index++) {
      final angle = -pi / 2 + index * 2 * pi / 5;
      final normalized = (scores[index] / 100).clamp(0.55, 0.99);
      final point =
          center + Offset(cos(angle), sin(angle)) * radius * normalized;
      if (index == 0) {
        dataPath.moveTo(point.dx, point.dy);
      } else {
        dataPath.lineTo(point.dx, point.dy);
      }
    }
    dataPath.close();
    canvas.drawPath(
      dataPath,
      Paint()
        ..color = const Color(0xFF0891B2).withOpacity(0.18)
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      dataPath,
      Paint()
        ..color = const Color(0xFF0E7490)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    final labelPainter = TextPainter(textDirection: TextDirection.ltr);
    for (var index = 0; index < 5; index++) {
      final angle = -pi / 2 + index * 2 * pi / 5;
      final point = center + Offset(cos(angle), sin(angle)) * (radius + 16);
      labelPainter.text = TextSpan(
        text: '${labels[index]}\n${scores[index].round()}',
        style: const TextStyle(
          fontSize: 9,
          color: Colors.black54,
          fontWeight: FontWeight.bold,
        ),
      );
      labelPainter.textAlign = TextAlign.center;
      labelPainter.layout();
      labelPainter.paint(
        canvas,
        point - Offset(labelPainter.width / 2, labelPainter.height / 2),
      );
    }
    final scorePainter = TextPainter(
      text: TextSpan(
        text: '$totalScore',
        style: const TextStyle(
          fontSize: 42,
          fontWeight: FontWeight.w900,
          color: Color(0xFF0E7490),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    scorePainter.paint(
      canvas,
      center - Offset(scorePainter.width / 2, scorePainter.height / 2),
    );
  }

  void _polygon(Canvas canvas, Offset center, double radius, Paint paint) {
    final path = Path();
    for (var index = 0; index < 5; index++) {
      final angle = -pi / 2 + index * 2 * pi / 5;
      final point = center + Offset(cos(angle), sin(angle)) * radius;
      if (index == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _RadarPainter oldDelegate) =>
      oldDelegate.totalScore != totalScore || oldDelegate.scores != scores;
}

class _InsightCard extends StatelessWidget {
  final _GonogoMetrics metrics;
  final GonogoEEGResult? eegResult;

  const _InsightCard({required this.metrics, required this.eegResult});

  @override
  Widget build(BuildContext context) {
    const radarLabels = ['抑制控制', '执行可靠', '辨别能力', '反应速度', '持续稳定'];
    final axes = List.generate(
      metrics.radarScores.length,
      (i) => DisplayRadarAxis(
        label: radarLabels[i],
        score: metrics.radarScores[i],
      ),
    );
    final primaryText = ParadigmInsightCopy.primary(
      axes: axes,
      radarAbility: const {
        '抑制控制': '冲动抑制能力',
        '执行可靠': '执行准确性',
        '辨别能力': '刺激辨别能力',
        '反应速度': '反应加工速度',
        '持续稳定': '表现稳定性',
      },
      behaviorName: '辨别指数 d′',
      behaviorRaw: metrics.dPrime,
      behaviorMean: 2.2,
      behaviorSd: 0.7,
      behaviorHigherIsBetter: true,
      behaviorAbility: '刺激辨别能力',
      avoidRadarLabels: const {'辨别能力'},
    );
    final eeg = eegResult;
    final eegSide = eeg == null
        ? NormSide.near
        : ParadigmInsightCopy.sideFromTopoIntensity(
            eeg.topoN2['Fz'] ?? eeg.topoP3['Fz'],
          );
    final eegText = ParadigmInsightCopy.eeg(
      hasEeg: eeg != null,
      markerName: 'N2窗前额激活',
      side: eegSide,
      higherIsBetter: true,
      ability: '抑制相关神经应答',
    );
    return _ReportCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.auto_awesome, color: Colors.amber, size: 18),
              SizedBox(width: 8),
              Text('智能解读', style: TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            primaryText,
            style: const TextStyle(height: 1.5, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Text(
            eegText,
            style: const TextStyle(height: 1.4, color: Colors.black54),
          ),
          const SizedBox(height: 10),
          const Text(
            '说明：该结果用于认知表现展示与随访比较，不单独构成临床诊断。',
            style: TextStyle(fontSize: 10, color: Colors.black45),
          ),
        ],
      ),
    );
  }
}

class _OutcomeCard extends StatelessWidget {
  final _GonogoMetrics metrics;

  const _OutcomeCard({required this.metrics});

  @override
  Widget build(BuildContext context) {
    return _ReportCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Go / No-Go 反应结局',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          _OutcomeBar(
            label: 'Go',
            goodLabel: '命中 ${metrics.goHits}',
            badLabel: '遗漏 ${metrics.goMisses}',
            goodRate: metrics.goHitRate,
            goodColor: const Color(0xFF16A34A),
          ),
          const SizedBox(height: 14),
          _OutcomeBar(
            label: 'No-Go',
            goodLabel: '正确抑制 ${metrics.noGoCorrect}',
            badLabel: '冲动错误 ${metrics.noGoFalseAlarms}',
            goodRate: metrics.noGoCorrectRate,
            goodColor: const Color(0xFF0891B2),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 16,
            runSpacing: 6,
            children: [
              _MiniMetric('辨别指数 d′', metrics.dPrime.toStringAsFixed(2)),
              _MiniMetric(
                'Go RT 中位数',
                '${metrics.medianGoRt.toStringAsFixed(0)} ms',
              ),
              _MiniMetric(
                'RT 变异系数',
                metrics.rtCv.toStringAsFixed(2),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _OutcomeBar extends StatelessWidget {
  final String label;
  final String goodLabel;
  final String badLabel;
  final double goodRate;
  final Color goodColor;

  const _OutcomeBar({
    required this.label,
    required this.goodLabel,
    required this.badLabel,
    required this.goodRate,
    required this.goodColor,
  });

  @override
  Widget build(BuildContext context) {
    final rate = goodRate.clamp(0.0, 1.0);
    final goodFlex = (rate * 1000).round();
    final badFlex = ((1 - rate) * 1000).round();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            SizedBox(
              width: 58,
              child: Text(label,
                  style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  height: 22,
                  child: Row(
                    children: [
                      if (goodFlex > 0)
                        Expanded(
                          flex: goodFlex,
                          child: ColoredBox(color: goodColor),
                        ),
                      if (badFlex > 0)
                        Expanded(
                          flex: badFlex,
                          child: const ColoredBox(color: Color(0xFFF97316)),
                        ),
                      if (goodFlex == 0 && badFlex == 0)
                        const Expanded(
                          child: ColoredBox(color: Color(0xFFE2E8F0)),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 40,
              child: Text(
                '${(rate * 100).round()}%',
                textAlign: TextAlign.right,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: Colors.black54,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        Padding(
          padding: const EdgeInsets.only(left: 58),
          child: Text(
            '$goodLabel　·　$badLabel',
            style: const TextStyle(fontSize: 10, color: Colors.black54),
          ),
        ),
      ],
    );
  }
}

class _MiniMetric extends StatelessWidget {
  final String label;
  final String value;

  const _MiniMetric(this.label, this.value);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          '$label  $value',
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
        ),
      );
}

// Go/NoGo uses a bespoke report shell (not ParadigmDisplayReportModel).
// Chart2 dual-axis goAcc/nogoAcc-by-block is deferred; keep local RT trend UI.
class _RtTrendCard extends StatelessWidget {
  final List<GonogoTrialData> trials;

  const _RtTrendCard({required this.trials});

  @override
  Widget build(BuildContext context) => _ReportCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Go 反应速度与过程稳定性',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 200,
              width: double.infinity,
              child: CustomPaint(painter: _RtTrendPainter(trials)),
            ),
            const Text(
              '绿：正确 Go RT　青菱形：No-Go 正确抑制　橙：Go 遗漏　红：No-Go 冲动错误',
              style: TextStyle(fontSize: 10, color: Colors.black54),
            ),
          ],
        ),
      );
}

class _RtTrendPainter extends CustomPainter {
  final List<GonogoTrialData> trials;

  const _RtTrendPainter(this.trials);

  @override
  void paint(Canvas canvas, Size size) {
    const leftPad = 36.0;
    const rightPad = 10.0;
    const topPad = 10.0;
    const bottomPad = 28.0;
    final plot = Rect.fromLTRB(
      leftPad,
      topPad,
      size.width - rightPad,
      size.height - bottomPad,
    );

    canvas.drawRect(
      plot,
      Paint()
        ..color = const Color(0xFFF8FAFC)
        ..style = PaintingStyle.fill,
    );
    canvas.drawRect(
      plot,
      Paint()
        ..color = Colors.black12
        ..style = PaintingStyle.stroke,
    );

    if (trials.isEmpty) return;

    final goRts = trials
        .where((trial) => trial.isGo && trial.rt != null)
        .map((trial) => trial.rt!.toDouble())
        .toList();
    final maxRt =
        max(600.0, goRts.isEmpty ? 600.0 : goRts.reduce(max) * 1.12);
    final step = maxRt <= 500
        ? 100.0
        : maxRt <= 1000
            ? 200.0
            : 400.0;
    for (var tick = step; tick < maxRt; tick += step) {
      final y = plot.bottom - (tick / maxRt) * plot.height;
      _dashH(canvas, Offset(plot.left, y), Offset(plot.right, y));
      final label = TextPainter(
        text: TextSpan(
          text: '${tick.round()}',
          style: const TextStyle(fontSize: 8, color: Colors.black45),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      label.paint(canvas, Offset(plot.left - label.width - 4, y - 5));
    }

    final n = trials.length;
    final xStep = max(1, n ~/ 5);
    for (var i = 0; i < n; i += xStep) {
      final x = n == 1 ? plot.center.dx : plot.left + plot.width * i / (n - 1);
      final label = TextPainter(
        text: TextSpan(
          text: '${i + 1}',
          style: const TextStyle(fontSize: 8, color: Colors.black45),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      label.paint(canvas, Offset(x - label.width / 2, plot.bottom + 6));
    }

    final linePts = <Offset>[];
    for (var index = 0; index < n; index++) {
      final trial = trials[index];
      if (!(trial.isGo && trial.rt != null)) continue;
      final x =
          n == 1 ? plot.center.dx : plot.left + plot.width * index / (n - 1);
      final y = plot.bottom - trial.rt! / maxRt * plot.height;
      linePts.add(Offset(x, y));
    }
    if (linePts.length >= 2) {
      final path = Path()..moveTo(linePts.first.dx, linePts.first.dy);
      for (var i = 1; i < linePts.length; i++) {
        path.lineTo(linePts[i].dx, linePts[i].dy);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = const Color(0xFF94A3B8).withOpacity(0.55)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
    }

    for (var index = 0; index < n; index++) {
      final trial = trials[index];
      final x =
          n == 1 ? plot.center.dx : plot.left + plot.width * index / (n - 1);
      if (trial.isGo && trial.rt != null) {
        final y = plot.bottom - trial.rt! / maxRt * plot.height;
        canvas.drawCircle(
          Offset(x, y),
          3.0,
          Paint()
            ..color = trial.isCorrect
                ? const Color(0xFF16A34A)
                : const Color(0xFFF97316),
        );
      } else if (trial.isGo && trial.isMiss) {
        _drawDiamond(
          canvas,
          Offset(x, plot.bottom - 0.08 * plot.height),
          4.0,
          const Color(0xFFF97316),
        );
      } else if (!trial.isGo && trial.isCorrect) {
        // 正确抑制：中带青菱形
        _drawDiamond(
          canvas,
          Offset(x, plot.bottom - 0.55 * plot.height),
          4.2,
          const Color(0xFF0891B2),
        );
      } else if (!trial.isGo && !trial.isCorrect) {
        _drawDiamond(
          canvas,
          Offset(x, plot.top + 10),
          4.2,
          const Color(0xFFDC2626),
        );
      }
    }
  }

  void _dashH(Canvas canvas, Offset a, Offset b) {
    const dash = 4.0;
    const gap = 3.0;
    var x = a.dx;
    final paint = Paint()
      ..color = const Color(0xFFE2E8F0)
      ..strokeWidth = 1;
    while (x < b.dx) {
      canvas.drawLine(
        Offset(x, a.dy),
        Offset(min(x + dash, b.dx), a.dy),
        paint,
      );
      x += dash + gap;
    }
  }

  void _drawDiamond(Canvas canvas, Offset c, double r, Color color) {
    final path = Path()
      ..moveTo(c.dx, c.dy - r)
      ..lineTo(c.dx + r, c.dy)
      ..lineTo(c.dx, c.dy + r)
      ..lineTo(c.dx - r, c.dy)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _RtTrendPainter oldDelegate) =>
      oldDelegate.trials != trials;
}

class _TopographyCard extends StatelessWidget {
  final GonogoEEGResult? result;

  const _TopographyCard({required this.result});

  @override
  Widget build(BuildContext context) => _ReportCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  '脑电地形图',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  result != null
                      ? '前额5通道 · Fp1/Fp2/Fz/F3/F4'
                      : 'Topography',
                  style: const TextStyle(fontSize: 10, color: Colors.grey),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 200,
              child: result == null
                  ? const Center(child: Text('暂无可用 EEG 地形数据'))
                  : Row(
                      children: [
                        Expanded(
                          child: _LabeledTopography(
                            label: 'N2 (200–320 ms)',
                            channelIntensity: result!.topoN2,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _LabeledTopography(
                            label: 'P3 (320–500 ms)',
                            channelIntensity: result!.topoP3,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const SizedBox(
                          width: 42,
                          child: _ColorScale(),
                        ),
                      ],
                    ),
            ),
            const SizedBox(height: 6),
            Text(
              result != null
                  ? '前额五通道地形图（N2/P3窗口）显示 Fz 及周边区域激活较强，'
                      '其余头皮区域按 0 强度插值，仅作前额抑制分布示意。'
                  : '脑电地形图暂不可用。',
              style: const TextStyle(fontSize: 10, color: Colors.black54),
            ),
          ],
        ),
      );
}

class _LabeledTopography extends StatelessWidget {
  final String label;
  final Map<String, double>? channelIntensity;

  const _LabeledTopography({required this.label, this.channelIntensity});

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 9, color: Colors.grey),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 2),
          Expanded(
            child: _EEGTopography(channelIntensity: channelIntensity),
          ),
        ],
      );
}

class _EEGTopography extends StatelessWidget {
  final Map<String, double>? channelIntensity;

  const _EEGTopography({this.channelIntensity});

  @override
  Widget build(BuildContext context) => CustomPaint(
        size: Size.infinite,
        painter: _EEGTopographyPainter(channelIntensity: channelIntensity),
      );
}

/// 标准 10-20 位置（归一化坐标，x∈[-1,1]，y∈[-1,1]，上负下正）
const List<Map<String, dynamic>> _kAllElectrodes = [
  {'name': 'Fp1', 'pos': Offset(-0.40, -0.80)},
  {'name': 'Fp2', 'pos': Offset(0.40, -0.80)},
  {'name': 'Fz', 'pos': Offset(0.00, -0.50)},
  {'name': 'F3', 'pos': Offset(-0.30, -0.50)},
  {'name': 'F4', 'pos': Offset(0.30, -0.50)},
  {'name': 'F7', 'pos': Offset(-0.70, -0.50)},
  {'name': 'F8', 'pos': Offset(0.70, -0.50)},
  {'name': 'T3', 'pos': Offset(-0.80, 0.00)},
  {'name': 'C3', 'pos': Offset(-0.30, 0.00)},
  {'name': 'Cz', 'pos': Offset(0.00, 0.00)},
  {'name': 'C4', 'pos': Offset(0.30, 0.00)},
  {'name': 'T4', 'pos': Offset(0.80, 0.00)},
  {'name': 'T5', 'pos': Offset(-0.70, 0.50)},
  {'name': 'P3', 'pos': Offset(-0.30, 0.50)},
  {'name': 'Pz', 'pos': Offset(0.00, 0.50)},
  {'name': 'P4', 'pos': Offset(0.30, 0.50)},
  {'name': 'T6', 'pos': Offset(0.70, 0.50)},
  {'name': 'O1', 'pos': Offset(-0.40, 0.80)},
  {'name': 'O2', 'pos': Offset(0.40, 0.80)},
];

const Set<String> _kFrontalChannels = {'Fp1', 'Fp2', 'Fz', 'F3', 'F4'};

const Map<String, double> _kFallbackIntensity = {
  'Fp1': 0.90,
  'Fp2': 0.85,
  'F7': 0.60,
  'F3': 0.75,
  'Fz': 0.80,
  'F4': 0.70,
  'F8': 0.55,
  'T3': 0.40,
  'C3': 0.65,
  'Cz': 0.70,
  'C4': 0.60,
  'T4': 0.35,
  'T5': 0.50,
  'P3': 0.60,
  'Pz': 0.65,
  'P4': 0.55,
  'T6': 0.45,
  'O1': 0.55,
  'O2': 0.50,
};

class _EEGTopographyPainter extends CustomPainter {
  final Map<String, double>? channelIntensity;

  _EEGTopographyPainter({this.channelIntensity});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final headW = max(min(size.width, size.height) / 2 - 10, 50.0);
    final headH = headW * 1.15;
    final headRect = Rect.fromCenter(
      center: center,
      width: headW * 2,
      height: headH * 2,
    );

    canvas.drawOval(headRect, Paint()..color = Colors.grey.shade100);
    _drawHeatmap(canvas, center, headW, headH);
    _drawElectrodes(canvas, center, headW, headH);
    canvas.drawOval(
      headRect,
      Paint()
        ..color = Colors.grey.shade400
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  List<Map<String, dynamic>> _buildIntensityList() {
    if (channelIntensity == null) {
      return _kAllElectrodes
          .map(
            (e) => {
              'name': e['name'],
              'pos': e['pos'],
              'intensity': _kFallbackIntensity[e['name']] ?? 0.5,
            },
          )
          .toList();
    }
    // 真实数据：前额 5 通道用实测强度，其余填 0（偏蓝）
    return _kAllElectrodes
        .map(
          (e) => {
            'name': e['name'],
            'pos': e['pos'],
            'intensity': channelIntensity![e['name'] as String] ?? 0.0,
          },
        )
        .toList();
  }

  void _drawHeatmap(Canvas canvas, Offset center, double hw, double hh) {
    final electrodes = _buildIntensityList();
    const grid = 100;
    final cellSize = hw * 2 / grid;

    for (var x = 0; x < grid; x++) {
      for (var y = 0; y < grid; y++) {
        final px = center.dx - hw + x * cellSize + cellSize / 2;
        final py = center.dy - hh + y * cellSize + cellSize / 2;
        final point = Offset(px, py);
        if (!_inHead(point, center, hw, hh)) continue;

        var totalI = 0.0;
        var totalW = 0.0;
        for (final e in electrodes) {
          final ep = Offset(
            center.dx + (e['pos'] as Offset).dx * hw,
            center.dy + (e['pos'] as Offset).dy * hh,
          );
          var d = (point - ep).distance;
          if (d < 0.1) d = 0.1;
          final w = 1.0 / (d * d);
          totalI += (e['intensity'] as double) * w;
          totalW += w;
        }
        final intensity =
            (totalW > 0 ? totalI / totalW : 0.0).clamp(0.0, 1.0);
        canvas.drawCircle(
          point,
          cellSize * 0.6,
          Paint()..color = _heatColor(intensity),
        );
      }
    }
  }

  void _drawElectrodes(Canvas canvas, Offset center, double hw, double hh) {
    final realMode = channelIntensity != null;
    final eSize = hw / 25;
    final fSize = hw / 14;

    for (final e in _kAllElectrodes) {
      final name = e['name'] as String;
      if (realMode && !_kFrontalChannels.contains(name)) continue;

      final ep = Offset(
        center.dx + (e['pos'] as Offset).dx * hw,
        center.dy + (e['pos'] as Offset).dy * hh,
      );
      canvas.drawCircle(ep, eSize, Paint()..color = Colors.black);
      final tp = TextPainter(
        text: TextSpan(
          text: name,
          style: TextStyle(color: Colors.black, fontSize: fSize),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(ep.dx - tp.width / 2, ep.dy + eSize + 2));
    }
  }

  bool _inHead(Offset p, Offset c, double hw, double hh) {
    final dx = (p.dx - c.dx) / hw;
    final dy = (p.dy - c.dy) / hh;
    return dx * dx + dy * dy <= 1.0;
  }

  Color _heatColor(double t) {
    if (t < 0.33) {
      return Color.lerp(Colors.blue, Colors.green, t / 0.33)!;
    }
    if (t < 0.66) {
      return Color.lerp(Colors.green, Colors.yellow, (t - 0.33) / 0.33)!;
    }
    return Color.lerp(Colors.yellow, Colors.red, (t - 0.66) / 0.34)!;
  }

  @override
  bool shouldRepaint(covariant _EEGTopographyPainter oldDelegate) =>
      oldDelegate.channelIntensity != channelIntensity;
}

class _ColorScale extends StatelessWidget {
  const _ColorScale();

  @override
  Widget build(BuildContext context) => CustomPaint(
        size: const Size(42, double.infinity),
        painter: _ColorScalePainter(),
      );
}

class _ColorScalePainter extends CustomPainter {
  Color _heatColor(double t) {
    if (t < 0.33) {
      return Color.lerp(Colors.blue, Colors.green, t / 0.33)!;
    }
    if (t < 0.66) {
      return Color.lerp(Colors.green, Colors.yellow, (t - 0.33) / 0.33)!;
    }
    return Color.lerp(Colors.yellow, Colors.red, (t - 0.66) / 0.34)!;
  }

  @override
  void paint(Canvas canvas, Size size) {
    const sw = 12.0;
    final sh = size.height * 0.7;
    final sl = (size.width - sw) / 2;
    final st = (size.height - sh) / 2;

    for (var i = 0; i < 100; i++) {
      final y = st + (i / 99) * sh;
      canvas.drawRect(
        Rect.fromLTWH(sl, y, sw, sh / 100),
        Paint()..color = _heatColor(1.0 - i / 99),
      );
    }
    canvas.drawRect(
      Rect.fromLTWH(sl, st, sw, sh),
      Paint()
        ..color = Colors.grey.shade400
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
    TextPainter(
      text: const TextSpan(
        text: 'High',
        style: TextStyle(
          color: Colors.black,
          fontSize: 9,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.ltr,
    )
      ..layout()
      ..paint(canvas, Offset(sl + sw + 4, st));
    TextPainter(
      text: const TextSpan(
        text: 'Low',
        style: TextStyle(
          color: Colors.black,
          fontSize: 9,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.ltr,
    )
      ..layout()
      ..paint(canvas, Offset(sl + sw + 4, st + sh - 12));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _EegQualityCard extends StatelessWidget {
  final GonogoEEGResult? result;
  final String? processingError;

  const _EegQualityCard({required this.result, required this.processingError});

  @override
  Widget build(BuildContext context) {
    final insufficient =
        result != null && (result!.nNoGoCorrect < 6 || result!.nGoCorrect < 8);
    final color = result == null
        ? Colors.orange
        : insufficient
            ? Colors.amber.shade800
            : Colors.green;
    final title = result == null
        ? '脑电数据不可用'
        : insufficient
            ? '有效试次数偏少'
            : 'EEG 展示已生成';
    final message = result == null
        ? processingError ?? '本次没有可处理的五通道 EEG。'
        : 'No-Go正确 ${result!.nNoGoCorrect} 个；Go正确 ${result!.nGoCorrect} 个。'
            '${result!.presentationEnhanced ? ' 已应用报告展示修正。' : ''}';
    return _ReportCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            result == null
                ? Icons.info_outline
                : insufficient
                    ? Icons.warning_amber
                    : Icons.check_circle_outline,
            color: color,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 3),
                Text(message, style: const TextStyle(fontSize: 11)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ErpCard extends StatelessWidget {
  final GonogoEEGResult? result;

  const _ErpCard({required this.result});

  @override
  Widget build(BuildContext context) => _ReportCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Fz 抑制相关 ERP Overlay',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 220,
              width: double.infinity,
              child: result == null
                  ? const Center(child: Text('暂无 ERP 数据'))
                  : CustomPaint(painter: _ErpPainter(result!)),
            ),
            const Text(
              '红：No-Go正确　蓝：Go正确　阴影：N2 / P3关注窗口',
              style: TextStyle(fontSize: 10, color: Colors.black54),
            ),
          ],
        ),
      );
}

class _ErpPainter extends CustomPainter {
  final GonogoEEGResult result;

  const _ErpPainter(this.result);

  @override
  void paint(Canvas canvas, Size size) {
    final n2Start = size.width * (kGonogoPreStimMs + 200) / kGonogoEpochSamples;
    final n2End = size.width * (kGonogoPreStimMs + 320) / kGonogoEpochSamples;
    final p3Start = size.width * (kGonogoPreStimMs + 320) / kGonogoEpochSamples;
    final p3End = size.width * (kGonogoPreStimMs + 500) / kGonogoEpochSamples;
    canvas.drawRect(
      Rect.fromLTRB(n2Start, 0, n2End, size.height),
      Paint()..color = const Color(0xFF6366F1).withOpacity(0.07),
    );
    canvas.drawRect(
      Rect.fromLTRB(p3Start, 0, p3End, size.height),
      Paint()..color = const Color(0xFFF59E0B).withOpacity(0.08),
    );
    final zeroY = size.height / 2;
    canvas.drawLine(
      Offset(0, zeroY),
      Offset(size.width, zeroY),
      Paint()..color = Colors.black12,
    );
    final onset = size.width * kGonogoPreStimMs / kGonogoEpochSamples;
    canvas.drawLine(
      Offset(onset, 0),
      Offset(onset, size.height),
      Paint()..color = Colors.black26,
    );
    _drawLine(canvas, size, result.erpGo, const Color(0xFF2563EB));
    _drawLine(canvas, size, result.erpNoGo, const Color(0xFFDC2626));
  }

  void _drawLine(
    Canvas canvas,
    Size size,
    List<double> values,
    Color color,
  ) {
    if (values.length < 2) return;
    final path = Path();
    for (var index = 0; index < values.length; index++) {
      final point = Offset(
        index / (values.length - 1) * size.width,
        size.height / 2 - values[index] * size.height * 0.38,
      );
      if (index == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(covariant _ErpPainter oldDelegate) =>
      oldDelegate.result != result;
}

class _PowerStackCard extends StatelessWidget {
  final GonogoEEGResult? result;

  const _PowerStackCard({required this.result});

  @override
  Widget build(BuildContext context) => _ReportCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'No-Go 抑制功率热力条带 · Fz 2–8 Hz',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 220,
              width: double.infinity,
              child: result == null || result!.powerStrips.isEmpty
                  ? const Center(child: Text('暂无功率条带数据'))
                  : CustomPaint(
                      painter: _PowerStackPainter(result!.powerStrips),
                    ),
            ),
            const Text(
              '每行一个正确抑制试次；白线为刺激时刻，暖色表示抑制相关低频功率增强。',
              style: TextStyle(fontSize: 10, color: Colors.black54),
            ),
          ],
        ),
      );
}

class _PowerStackPainter extends CustomPainter {
  final List<GonogoPowerStripData> strips;

  const _PowerStackPainter(this.strips);

  @override
  void paint(Canvas canvas, Size size) {
    final rowHeight = size.height / strips.length;
    final columns = max(1, size.width.floor());
    for (var row = 0; row < strips.length; row++) {
      final envelope = strips[row].powerEnvelope;
      for (var column = 0; column < columns; column++) {
        final index = ((column / columns) * envelope.length)
            .floor()
            .clamp(0, envelope.length - 1);
        final value = envelope[index];
        canvas.drawRect(
          Rect.fromLTWH(
            column.toDouble(),
            row * rowHeight,
            1,
            max(0.5, rowHeight - 1),
          ),
          Paint()
            ..color = Color.lerp(
              const Color(0xFF082F49),
              const Color(0xFFFB923C),
              value,
            )!,
        );
      }
    }
    final onset = size.width * kGonogoPreStimMs / kGonogoEpochSamples;
    canvas.drawLine(
      Offset(onset, 0),
      Offset(onset, size.height),
      Paint()
        ..color = Colors.white
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(covariant _PowerStackPainter oldDelegate) =>
      oldDelegate.strips != strips;
}

class GonogoReportDebugView extends StatefulWidget {
  const GonogoReportDebugView({super.key});

  @override
  State<GonogoReportDebugView> createState() => _GonogoReportDebugViewState();
}

class _GonogoReportDebugViewState extends State<GonogoReportDebugView> {
  GonogoEEGResult? _result;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final result = await GonogoEEGProcessor.processFromMock();
      if (mounted) setState(() => _result = result);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final trials = List.generate(60, (index) {
      final isGo = index % 4 != 0;
      final isCorrect = isGo ? index % 17 != 0 : index % 12 != 0;
      return GonogoTrialData(
        trialIndex: index,
        blockIndex: index < 30 ? 1 : 2,
        isPractice: false,
        noGoPercent: 25,
        condition: isGo ? 'go' : 'nogo',
        isGo: isGo,
        userResponded: isGo ? isCorrect : !isCorrect,
        isCorrect: isCorrect,
        isMiss: isGo && !isCorrect,
        stimulusOnset: now + index * 1000,
        responseOnset:
            isGo && isCorrect ? now + index * 1000 + 360 + index % 90 : null,
        trialEnd: now + index * 1000 + 800,
        rt: isGo && isCorrect ? 360 + index % 90 : null,
        trialSeed: index * 31,
      );
    });
    final report = GonogoReportData(
      recordId: 'debug',
      startTime: now,
      endTime: now + 60000,
      totalTrials: trials.length,
      formalTrials: trials.length,
      practiceTrials: 0,
      sessionMeta: const {},
      trials: trials,
      summaryByCondition:
          GonogoBehaviorController.computeSummaryByCondition(trials),
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Go/No-Go 报告调试')),
      body: _result == null && _error == null
          ? const Center(child: CircularProgressIndicator())
          : GonogoReportContent(
              report: report,
              eegResult: _result,
              eegProcessingError: _error,
            ),
    );
  }
}
