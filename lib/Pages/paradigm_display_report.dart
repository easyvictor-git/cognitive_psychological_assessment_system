import 'dart:math';

import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:flutter/material.dart';

import '../Common/Algorithms/paradigm_display_eeg.dart';

/// 报告抬头用的当前被试姓名；未选则为「未选择被试」。
String currentReportSubjectName() {
  try {
    final name = GuineaPigCtl.instance.getCurrentGuineaPig().data?.name;
    final text = name?.toString().trim() ?? '';
    if (text.isNotEmpty) return text;
  } catch (_) {}
  return '未选择被试';
}

/// 雷达图单维：前端显示名 + 原始指标分（0–100 百分位）
class DisplayRadarAxis {
  final String label;
  final double score;

  const DisplayRadarAxis({required this.label, required this.score});
}

class DisplayOutcomeRow {
  final String label;
  final String goodLabel;
  final String badLabel;
  final double goodRate;
  final Color goodColor;

  const DisplayOutcomeRow({
    required this.label,
    required this.goodLabel,
    required this.badLabel,
    required this.goodRate,
    required this.goodColor,
  });
}

class DisplayRtPoint {
  final int index;
  final double? rt;
  final Color color;

  /// [rt] 为 null 时的纵向位置（相对图高，0=底，1=顶），用于抑制成功/正确拒斥等无 RT 事件。
  final double nullBand;

  const DisplayRtPoint({
    required this.index,
    required this.rt,
    required this.color,
    this.nullBand = 0.08,
  });
}

abstract class DisplayBehaviorChart2 {
  const DisplayBehaviorChart2();
  String get title;
  String get legend;
}

class DisplayRtTrendChart extends DisplayBehaviorChart2 {
  @override
  final String title;
  @override
  final String legend;
  final List<DisplayRtPoint> points;

  const DisplayRtTrendChart({
    required this.title,
    required this.legend,
    required this.points,
  });
}

class DisplayChartPoint {
  final double x;
  final double y;

  const DisplayChartPoint(this.x, this.y);
}

class DisplayChartSeries {
  final String name;
  final Color color;
  final List<DisplayChartPoint> points;
  final bool useRightAxis;

  const DisplayChartSeries({
    required this.name,
    required this.color,
    required this.points,
    this.useRightAxis = false,
  });
}

/// Multi-series line (optional dual Y). X can be category indices with [categoryLabels].
class DisplayLineSeriesChart extends DisplayBehaviorChart2 {
  @override
  final String title;
  @override
  final String legend;
  final String yLabel;
  final String? y2Label;
  final List<String>? categoryLabels;
  final List<DisplayChartSeries> series;

  const DisplayLineSeriesChart({
    required this.title,
    required this.legend,
    required this.yLabel,
    this.y2Label,
    this.categoryLabels,
    required this.series,
  });
}

/// Simplified box/violin stand-in: median + IQR bar per category.
class DisplayCategoryStat {
  final String label;
  final double median;
  final double q1;
  final double q3;
  final Color color;

  const DisplayCategoryStat({
    required this.label,
    required this.median,
    required this.q1,
    required this.q3,
    required this.color,
  });
}

class DisplayCategoryStatChart extends DisplayBehaviorChart2 {
  @override
  final String title;
  @override
  final String legend;
  final String yLabel;
  final List<DisplayCategoryStat> categories;

  const DisplayCategoryStatChart({
    required this.title,
    required this.legend,
    required this.yLabel,
    required this.categories,
  });
}

class DisplaySequencePoint {
  final int index;
  final int categoryIndex;
  final Color color;
  final double size;

  const DisplaySequencePoint({
    required this.index,
    required this.categoryIndex,
    required this.color,
    this.size = 1.0,
  });
}

/// Sequence / bubble track with optional continuous overlay (e.g. balance line on right axis).
class DisplaySequenceChart extends DisplayBehaviorChart2 {
  @override
  final String title;
  @override
  final String legend;
  final List<String> categoryLabels;
  final List<DisplaySequencePoint> points;
  final List<DisplayChartPoint>? overlayLine;
  final String? overlayLabel;

  const DisplaySequenceChart({
    required this.title,
    required this.legend,
    required this.categoryLabels,
    required this.points,
    this.overlayLine,
    this.overlayLabel,
  });
}

class ParadigmDisplayReportModel {
  final String title;
  final String appBarTitle;
  final int startTimeMs;
  final String endReason;
  final String subjectName;
  final List<DisplayRadarAxis> radarAxes;
  final String insightPrimary;
  final String insightEeg;
  final String outcomeTitle;
  final List<DisplayOutcomeRow> outcomes;
  final List<(String, String)> miniMetrics;
  final DisplayBehaviorChart2 behaviorChart2;
  final String rtTrendTitle;
  final String rtTrendLegend;
  final List<DisplayRtPoint> rtPoints;
  final String focusErpLabel;
  final String controlErpLabel;
  final ParadigmDisplayEegResult? eegResult;
  final String? eegProcessingError;

  ParadigmDisplayReportModel({
    required this.title,
    required this.appBarTitle,
    required this.startTimeMs,
    required this.endReason,
    this.subjectName = '',
    required this.radarAxes,
    required this.insightPrimary,
    required this.insightEeg,
    required this.outcomeTitle,
    required this.outcomes,
    required this.miniMetrics,
    DisplayBehaviorChart2? behaviorChart2,
    this.rtTrendTitle = '',
    this.rtTrendLegend = '',
    this.rtPoints = const [],
    required this.focusErpLabel,
    required this.controlErpLabel,
    required this.eegResult,
    required this.eegProcessingError,
  }) : behaviorChart2 = behaviorChart2 ??
            DisplayRtTrendChart(
              title: rtTrendTitle,
              legend: rtTrendLegend,
              points: rtPoints,
            );

  int get overallScore {
    if (radarAxes.isEmpty) return 0;
    final sum = radarAxes.fold<double>(0, (a, b) => a + b.score);
    return (sum / radarAxes.length).round();
  }
}

/// 常模雷达分：均值 → 80，软饱和并 **钳制在 60–100**。
///
/// [z] = (raw − mean) / sd；若 [higherIsBetter] 为 false 则取 −z。
/// score = clamp(80 + 20 · tanh(z / 2), 60, 100)
double referencePercentile(
  double raw, {
  required double mean,
  required double sd,
  bool higherIsBetter = true,
}) {
  if (!raw.isFinite || sd <= 0) return 80;
  var z = (raw - mean) / sd;
  if (!higherIsBetter) z = -z;
  final score = 80 + 20 * _tanh(z / 2);
  return score.clamp(60.0, 100.0);
}

/// 负荷/难度升高时准确率衰减（低负荷减高负荷）；越大表示衰减越严重。
double accuracyDeclineAcrossLoads(
  List<int> loads,
  double Function(int load) accuracyAt,
) {
  if (loads.length < 2) return 0.0;
  final sorted = List<int>.from(loads)..sort();
  return (accuracyAt(sorted.first) - accuracyAt(sorted.last)).clamp(-1.0, 1.0);
}

double _tanh(double x) {
  if (x > 20) return 1;
  if (x < -20) return -1;
  final e2 = exp(2 * x);
  return (e2 - 1) / (e2 + 1);
}

double medianOf(List<double> values) {
  if (values.isEmpty) return 0;
  final sorted = List<double>.from(values)..sort();
  final middle = sorted.length ~/ 2;
  return sorted.length.isOdd
      ? sorted[middle]
      : (sorted[middle - 1] + sorted[middle]) / 2;
}

(double q1, double med, double q3) quartiles(List<double> xs) {
  if (xs.isEmpty) return (0.0, 0.0, 0.0);
  final sorted = List<double>.from(xs)..sort();
  double at(double p) {
    if (sorted.length == 1) return sorted.first;
    final i = (sorted.length - 1) * p;
    final lo = i.floor();
    final hi = i.ceil();
    if (lo == hi) return sorted[lo];
    return sorted[lo] + (sorted[hi] - sorted[lo]) * (i - lo);
  }

  return (at(0.25), at(0.5), at(0.75));
}

double meanOf(List<double> values) {
  if (values.isEmpty) return 0;
  return values.reduce((a, b) => a + b) / values.length;
}

double cvOf(List<double> values) {
  if (values.length < 2) return 0;
  final mean = meanOf(values);
  if (mean <= 0) return 0;
  final variance = values
          .map((v) => pow(v - mean, 2).toDouble())
          .reduce((a, b) => a + b) /
      (values.length - 1);
  return sqrt(variance) / mean;
}

class ParadigmCombinedReportView extends StatelessWidget {
  final ParadigmDisplayReportModel model;

  const ParadigmCombinedReportView({super.key, required this.model});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2F2F7),
      appBar: AppBar(
        title: Text(model.appBarTitle),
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
      body: ParadigmDisplayReportContent(model: model),
    );
  }
}

class ParadigmDisplayReportContent extends StatelessWidget {
  final ParadigmDisplayReportModel model;

  const ParadigmDisplayReportContent({super.key, required this.model});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 1050;
        if (!wide) {
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _Header(model: model),
              const SizedBox(height: 14),
              _RadarCard(model: model),
              const SizedBox(height: 12),
              _InsightCard(model: model),
              const SizedBox(height: 12),
              _OutcomeCard(model: model),
              const SizedBox(height: 12),
              _BehaviorChart2Card(chart: model.behaviorChart2),
              const SizedBox(height: 12),
              _TopographyCard(result: model.eegResult),
              const SizedBox(height: 12),
              _EegQualityCard(
                result: model.eegResult,
                processingError: model.eegProcessingError,
                focusLabel: model.focusErpLabel,
                controlLabel: model.controlErpLabel,
              ),
              const SizedBox(height: 12),
              _ErpCard(
                result: model.eegResult,
                focusLabel: model.focusErpLabel,
                controlLabel: model.controlErpLabel,
              ),
              const SizedBox(height: 12),
              _PowerStackCard(result: model.eegResult),
            ],
          );
        }
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Header(model: model),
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
                            _RadarCard(model: model),
                            const SizedBox(height: 12),
                            _InsightCard(model: model),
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
                            _OutcomeCard(model: model),
                            const SizedBox(height: 12),
                            _BehaviorChart2Card(chart: model.behaviorChart2),
                            const SizedBox(height: 12),
                            _TopographyCard(result: model.eegResult),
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
                              result: model.eegResult,
                              processingError: model.eegProcessingError,
                              focusLabel: model.focusErpLabel,
                              controlLabel: model.controlErpLabel,
                            ),
                            const SizedBox(height: 12),
                            _ErpCard(
                              result: model.eegResult,
                              focusLabel: model.focusErpLabel,
                              controlLabel: model.controlErpLabel,
                            ),
                            const SizedBox(height: 12),
                            _PowerStackCard(result: model.eegResult),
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

class _Header extends StatelessWidget {
  final ParadigmDisplayReportModel model;
  const _Header({required this.model});

  @override
  Widget build(BuildContext context) {
    final date = DateTime.fromMillisecondsSinceEpoch(model.startTimeMs);
    String two(int v) => v.toString().padLeft(2, '0');
    final subject = model.subjectName.trim().isNotEmpty
        ? model.subjectName.trim()
        : currentReportSubjectName();
    return Wrap(
      spacing: 10,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        const Icon(Icons.psychology, color: Color(0xFF0E7490), size: 28),
        Text(
          model.title,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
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
        Chip(label: Text(model.endReason)),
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
  final ParadigmDisplayReportModel model;
  const _RadarCard({required this.model});

  @override
  Widget build(BuildContext context) {
    return _ReportCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('认知效能综合得分', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          SizedBox(
            height: 270,
            width: double.infinity,
            child: CustomPaint(
              painter: DisplayRadarPainter(
                scores: model.radarAxes.map((a) => a.score).toList(),
                labels: model.radarAxes.map((a) => a.label).toList(),
                totalScore: model.overallScore,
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

class DisplayRadarPainter extends CustomPainter {
  final List<double> scores;
  final List<String> labels;
  final int totalScore;

  const DisplayRadarPainter({
    required this.scores,
    required this.labels,
    required this.totalScore,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final n = min(5, min(scores.length, labels.length));
    if (n == 0) return;
    final center = Offset(size.width / 2, size.height / 2 + 4);
    final radius = min(size.width, size.height) / 2 - 30;
    for (var level = 1; level <= 4; level++) {
      _polygon(
        canvas,
        center,
        radius * level / 4,
        n,
        Paint()
          ..color = Colors.blueGrey.withOpacity(0.16)
          ..style = PaintingStyle.stroke,
      );
    }
    final dataPath = Path();
    for (var i = 0; i < n; i++) {
      final angle = -pi / 2 + i * 2 * pi / n;
      final normalized = (scores[i] / 100).clamp(0.55, 0.99);
      final point =
          center + Offset(cos(angle), sin(angle)) * radius * normalized;
      if (i == 0) {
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
    for (var i = 0; i < n; i++) {
      final angle = -pi / 2 + i * 2 * pi / n;
      final point = center + Offset(cos(angle), sin(angle)) * (radius + 16);
      labelPainter.text = TextSpan(
        text: '${labels[i]}\n${scores[i].round()}',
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
    // Keep the center score inside the innermost pentagon so it does not
    // cover the five-axis plot. Innermost grid radius is radius/4.
    final scoreSize = (radius * 0.18).clamp(13.0, 20.0);
    final scorePainter = TextPainter(
      text: TextSpan(
        text: '$totalScore',
        style: TextStyle(
          fontSize: scoreSize,
          fontWeight: FontWeight.w800,
          color: const Color(0xFF0E7490),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    scorePainter.paint(
      canvas,
      center - Offset(scorePainter.width / 2, scorePainter.height / 2),
    );
  }

  void _polygon(
    Canvas canvas,
    Offset center,
    double radius,
    int n,
    Paint paint,
  ) {
    final path = Path();
    for (var i = 0; i < n; i++) {
      final angle = -pi / 2 + i * 2 * pi / n;
      final point = center + Offset(cos(angle), sin(angle)) * radius;
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant DisplayRadarPainter oldDelegate) =>
      oldDelegate.totalScore != totalScore || oldDelegate.scores != scores;
}

class _InsightCard extends StatelessWidget {
  final ParadigmDisplayReportModel model;
  const _InsightCard({required this.model});

  @override
  Widget build(BuildContext context) {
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
            model.insightPrimary,
            style: const TextStyle(height: 1.5, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Text(
            model.insightEeg,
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
  final ParadigmDisplayReportModel model;
  const _OutcomeCard({required this.model});

  @override
  Widget build(BuildContext context) {
    return _ReportCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            model.outcomeTitle,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < model.outcomes.length; i++) ...[
            if (i > 0) const SizedBox(height: 14),
            _OutcomeBar(row: model.outcomes[i]),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 16,
            runSpacing: 6,
            children: [
              for (final m in model.miniMetrics)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${m.$1}  ${m.$2}',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _OutcomeBar extends StatelessWidget {
  final DisplayOutcomeRow row;
  const _OutcomeBar({required this.row});

  @override
  Widget build(BuildContext context) {
    final rate = row.goodRate.clamp(0.0, 1.0);
    final goodFlex = (rate * 1000).round();
    final badFlex = ((1 - rate) * 1000).round();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            SizedBox(
              width: 72,
              child: Text(
                row.label,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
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
                          child: ColoredBox(color: row.goodColor),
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
          padding: const EdgeInsets.only(left: 72),
          child: Text(
            '${row.goodLabel}　·　${row.badLabel}',
            style: const TextStyle(fontSize: 10, color: Colors.black54),
          ),
        ),
      ],
    );
  }
}

class _BehaviorChart2Card extends StatelessWidget {
  final DisplayBehaviorChart2 chart;
  const _BehaviorChart2Card({required this.chart});

  @override
  Widget build(BuildContext context) {
    final painter = displayBehaviorChartPainter(chart);
    return _ReportCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            chart.title,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 220,
            width: double.infinity,
            child: CustomPaint(painter: painter),
          ),
          Text(
            chart.legend,
            softWrap: true,
            style: const TextStyle(fontSize: 10, color: Colors.black54, height: 1.35),
          ),
        ],
      ),
    );
  }
}

CustomPainter displayBehaviorChartPainter(DisplayBehaviorChart2 chart) {
  return switch (chart) {
    DisplayRtTrendChart c => DisplayRtTrendPainter(c.points),
    DisplayLineSeriesChart c => DisplayLineSeriesPainter(c),
    DisplayCategoryStatChart c => DisplayCategoryStatPainter(c),
    DisplaySequenceChart c => DisplaySequencePainter(c),
    _ => DisplayRtTrendPainter(const []),
  };
}

class DisplayRtTrendPainter extends CustomPainter {
  final List<DisplayRtPoint> points;
  const DisplayRtTrendPainter(this.points);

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

    if (points.isEmpty) {
      _chartDrawEmpty(canvas, plot);
      return;
    }

    final rts = points
        .where((p) => p.rt != null && p.rt!.isFinite && p.rt! >= 0)
        .map((p) => p.rt!)
        .toList();
    final maxRt = rts.isEmpty ? 800.0 : max(400.0, rts.reduce(max) * 1.12);
    if (!maxRt.isFinite || maxRt <= 0) {
      _chartDrawEmpty(canvas, plot);
      return;
    }
    final yTicks = _niceTicks(maxRt);

    for (final tick in yTicks) {
      final y = plot.bottom - (tick / maxRt) * plot.height;
      _dashH(canvas, Offset(plot.left, y), Offset(plot.right, y));
      final label = TextPainter(
        text: TextSpan(
          text: tick >= 1000 ? tick.toStringAsFixed(0) : '${tick.round()}',
          style: const TextStyle(fontSize: 8, color: Colors.black45),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      label.paint(canvas, Offset(plot.left - label.width - 4, y - 5));
    }

    final n = points.length;
    final xStep = max(1, n ~/ 5);
    for (var i = 0; i < n; i += xStep) {
      final x = _xFor(i, n, plot);
      final label = TextPainter(
        text: TextSpan(
          text: '${i + 1}',
          style: const TextStyle(fontSize: 8, color: Colors.black45),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      label.paint(canvas, Offset(x - label.width / 2, plot.bottom + 6));
    }
    final unit = TextPainter(
      text: const TextSpan(
        text: 'ms',
        style: TextStyle(fontSize: 8, color: Colors.black45),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    unit.paint(canvas, Offset(4, topPad - 2));

    // 淡色折线连接有 RT 的点，便于看过程趋势
    final linePts = <Offset>[];
    for (var i = 0; i < n; i++) {
      final p = points[i];
      final rt = p.rt;
      if (rt == null || !rt.isFinite || rt < 0) continue;
      linePts.add(Offset(_xFor(i, n, plot), _yForRt(rt, maxRt, plot)));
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

    for (var i = 0; i < n; i++) {
      final point = points[i];
      final x = _xFor(i, n, plot);
      final rt = point.rt;
      if (rt == null || !rt.isFinite || rt < 0) {
        final y = plot.bottom - point.nullBand.clamp(0.0, 1.0) * plot.height;
        _drawDiamond(canvas, Offset(x, y), 4.2, point.color);
        continue;
      }
      final y = _yForRt(rt, maxRt, plot);
      canvas.drawCircle(Offset(x, y), 3.2, Paint()..color = point.color);
      canvas.drawCircle(
        Offset(x, y),
        3.2,
        Paint()
          ..color = Colors.white.withOpacity(0.35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8,
      );
    }
  }

  double _xFor(int i, int n, Rect plot) {
    if (n <= 1) return plot.center.dx;
    return plot.left + plot.width * (i / (n - 1));
  }

  double _yForRt(double rt, double maxRt, Rect plot) =>
      plot.bottom - (rt / maxRt).clamp(0.0, 1.0) * plot.height;

  List<double> _niceTicks(double maxRt) {
    final step = maxRt <= 500
        ? 100.0
        : maxRt <= 1000
            ? 200.0
            : maxRt <= 2000
                ? 400.0
                : 500.0;
    final ticks = <double>[];
    for (var v = step; v < maxRt; v += step) {
      ticks.add(v);
    }
    if (ticks.isEmpty) ticks.add(maxRt / 2);
    return ticks;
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
  bool shouldRepaint(covariant DisplayRtTrendPainter oldDelegate) =>
      oldDelegate.points != points;
}

class DisplayLineSeriesPainter extends CustomPainter {
  final DisplayLineSeriesChart chart;
  const DisplayLineSeriesPainter(this.chart);

  @override
  void paint(Canvas canvas, Size size) {
    final hasRight = chart.series.any((s) => s.useRightAxis);
    const leftPad = 40.0;
    final rightPad = hasRight ? 40.0 : 12.0;
    const topPad = 12.0;
    const bottomPad = 28.0;
    final plot = Rect.fromLTRB(
      leftPad,
      topPad,
      size.width - rightPad,
      size.height - bottomPad,
    );
    _chartFillPlot(canvas, plot);

    final allPts = chart.series
        .expand((s) => s.points)
        .where((p) => p.x.isFinite && p.y.isFinite)
        .toList();
    if (allPts.isEmpty) {
      _chartDrawEmpty(canvas, plot);
      return;
    }

    final leftSeries = chart.series.where((s) => !s.useRightAxis).toList();
    final rightSeries = chart.series.where((s) => s.useRightAxis).toList();
    final leftYs = leftSeries
        .expand((s) => s.points.map((p) => p.y))
        .where((y) => y.isFinite)
        .toList();
    final rightYs = rightSeries
        .expand((s) => s.points.map((p) => p.y))
        .where((y) => y.isFinite)
        .toList();
    final xs = allPts.map((p) => p.x).toList();
    final minX = xs.reduce(min);
    final maxX = xs.reduce(max);

    // Left/right scales stay independent; empty side gets a sane placeholder.
    final leftRange = _chartAxisRange(leftYs.isEmpty ? const [0.0, 1.0] : leftYs);
    final rightRange =
        _chartAxisRange(rightYs.isEmpty ? const [0.0, 1.0] : rightYs);

    for (final tick in _chartTicks(leftRange.$1, leftRange.$2)) {
      final y = _chartMapY(tick, leftRange.$1, leftRange.$2, plot);
      _chartDashH(canvas, Offset(plot.left, y), Offset(plot.right, y));
      _chartAxisLabel(
        canvas,
        _chartFmt(tick),
        Offset(plot.left - 4, y),
        alignRight: true,
      );
    }
    if (hasRight && rightYs.isNotEmpty) {
      for (final tick in _chartTicks(rightRange.$1, rightRange.$2)) {
        final y = _chartMapY(tick, rightRange.$1, rightRange.$2, plot);
        _chartAxisLabel(
          canvas,
          _chartFmt(tick),
          Offset(plot.right + 4, y),
          alignRight: false,
        );
      }
    }

    final labels = chart.categoryLabels;
    if (labels != null && labels.isNotEmpty) {
      for (var i = 0; i < labels.length; i++) {
        final x = _chartMapX(
          i.toDouble(),
          0,
          max(1, labels.length - 1).toDouble(),
          plot,
        );
        _chartAxisLabel(
          canvas,
          labels[i],
          Offset(x, plot.bottom + 6),
          center: true,
        );
      }
    } else {
      for (final tick in _chartTicks(minX, maxX)) {
        final x = _chartMapX(tick, minX, maxX, plot);
        _chartAxisLabel(
          canvas,
          _chartFmt(tick),
          Offset(x, plot.bottom + 6),
          center: true,
        );
      }
    }

    _chartAxisLabel(canvas, chart.yLabel, Offset(4, topPad - 2));
    if (chart.y2Label != null && rightYs.isNotEmpty) {
      _chartAxisLabel(
        canvas,
        chart.y2Label!,
        Offset(size.width - 4, topPad - 2),
        alignRight: true,
      );
    }

    for (final series in chart.series) {
      if (series.points.isEmpty) continue;
      final range = series.useRightAxis ? rightRange : leftRange;
      final path = Path();
      var started = false;
      for (final p in series.points) {
        if (!p.x.isFinite || !p.y.isFinite) {
          started = false;
          continue;
        }
        final o = Offset(
          _chartMapX(p.x, minX, maxX, plot),
          _chartMapY(p.y, range.$1, range.$2, plot),
        );
        if (!started) {
          path.moveTo(o.dx, o.dy);
          started = true;
        } else {
          path.lineTo(o.dx, o.dy);
        }
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = series.color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
      for (final p in series.points) {
        if (!p.x.isFinite || !p.y.isFinite) continue;
        final o = Offset(
          _chartMapX(p.x, minX, maxX, plot),
          _chartMapY(p.y, range.$1, range.$2, plot),
        );
        canvas.drawCircle(o, 3.0, Paint()..color = series.color);
      }
    }
  }

  @override
  bool shouldRepaint(covariant DisplayLineSeriesPainter oldDelegate) =>
      oldDelegate.chart != chart;
}

class DisplayCategoryStatPainter extends CustomPainter {
  final DisplayCategoryStatChart chart;
  const DisplayCategoryStatPainter(this.chart);

  @override
  void paint(Canvas canvas, Size size) {
    const leftPad = 40.0;
    const rightPad = 12.0;
    const topPad = 12.0;
    const bottomPad = 28.0;
    final plot = Rect.fromLTRB(
      leftPad,
      topPad,
      size.width - rightPad,
      size.height - bottomPad,
    );
    _chartFillPlot(canvas, plot);
    if (chart.categories.isEmpty) {
      _chartDrawEmpty(canvas, plot);
      return;
    }

    final ys = <double>[];
    for (final c in chart.categories) {
      final q1 = min(c.q1, c.q3);
      final q3 = max(c.q1, c.q3);
      final med = c.median;
      for (final v in [q1, med, q3]) {
        if (v.isFinite) ys.add(v);
      }
    }
    if (ys.isEmpty) {
      _chartDrawEmpty(canvas, plot);
      return;
    }
    final range = _chartAxisRange(ys);
    for (final tick in _chartTicks(range.$1, range.$2)) {
      final y = _chartMapY(tick, range.$1, range.$2, plot);
      _chartDashH(canvas, Offset(plot.left, y), Offset(plot.right, y));
      _chartAxisLabel(
        canvas,
        _chartFmt(tick),
        Offset(plot.left - 4, y),
        alignRight: true,
      );
    }
    _chartAxisLabel(canvas, chart.yLabel, Offset(4, topPad - 2));

    final n = chart.categories.length;
    for (var i = 0; i < n; i++) {
      final c = chart.categories[i];
      var q1 = c.q1.isFinite ? c.q1 : 0.0;
      var q3 = c.q3.isFinite ? c.q3 : 0.0;
      var med = c.median.isFinite ? c.median : 0.0;
      if (q1 > q3) {
        final tmp = q1;
        q1 = q3;
        q3 = tmp;
      }
      med = med.clamp(q1, q3);
      final x = plot.left + plot.width * ((i + 0.5) / n);
      final y1 = _chartMapY(q1, range.$1, range.$2, plot);
      final y3 = _chartMapY(q3, range.$1, range.$2, plot);
      final yMed = _chartMapY(med, range.$1, range.$2, plot);
      canvas.drawLine(
        Offset(x, y1),
        Offset(x, y3),
        Paint()
          ..color = c.color.withOpacity(0.85)
          ..strokeWidth = 10
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawLine(
        Offset(x - 10, yMed),
        Offset(x + 10, yMed),
        Paint()
          ..color = c.color
          ..strokeWidth = 2.5
          ..strokeCap = StrokeCap.round,
      );
      _chartAxisLabel(canvas, c.label, Offset(x, plot.bottom + 6), center: true);
    }
  }

  @override
  bool shouldRepaint(covariant DisplayCategoryStatPainter oldDelegate) =>
      oldDelegate.chart != chart;
}

class DisplaySequencePainter extends CustomPainter {
  final DisplaySequenceChart chart;
  const DisplaySequencePainter(this.chart);

  @override
  void paint(Canvas canvas, Size size) {
    final hasOverlay = chart.overlayLine != null &&
        chart.overlayLine!.any((p) => p.x.isFinite && p.y.isFinite);
    const leftPad = 44.0;
    final rightPad = hasOverlay ? 40.0 : 12.0;
    const topPad = 12.0;
    const bottomPad = 28.0;
    final plot = Rect.fromLTRB(
      leftPad,
      topPad,
      size.width - rightPad,
      size.height - bottomPad,
    );
    _chartFillPlot(canvas, plot);

    final cats = chart.categoryLabels;
    if (cats.isEmpty || chart.points.isEmpty) {
      _chartDrawEmpty(canvas, plot);
      return;
    }

    final nCat = cats.length;
    for (var i = 0; i < nCat; i++) {
      final y = plot.top + plot.height * ((i + 0.5) / nCat);
      _chartDashH(canvas, Offset(plot.left, y), Offset(plot.right, y));
      _chartAxisLabel(
        canvas,
        cats[i],
        Offset(plot.left - 4, y),
        alignRight: true,
      );
    }

    final maxIndex = chart.points.map((p) => p.index).reduce(max);
    final xMax = max(1, maxIndex).toDouble();
    final xStep = max(1, maxIndex ~/ 5);
    for (var i = 0; i <= maxIndex; i += xStep) {
      final x = _chartMapX(i.toDouble(), 0, xMax, plot);
      _chartAxisLabel(
        canvas,
        '${i + 1}',
        Offset(x, plot.bottom + 6),
        center: true,
      );
    }

    if (hasOverlay) {
      final overlay = chart.overlayLine!
          .where((p) => p.x.isFinite && p.y.isFinite)
          .toList();
      if (overlay.isEmpty) {
        // Keep category track; skip broken overlay.
      } else {
        final ys = overlay.map((p) => p.y).toList();
        final range = _chartAxisRange(ys);
        for (final tick in _chartTicks(range.$1, range.$2)) {
          final y = _chartMapY(tick, range.$1, range.$2, plot);
          _chartAxisLabel(
            canvas,
            _chartFmt(tick),
            Offset(plot.right + 4, y),
            alignRight: false,
          );
        }
        final path = Path();
        for (var i = 0; i < overlay.length; i++) {
          final p = overlay[i];
          final o = Offset(
            _chartMapX(p.x, 0, xMax, plot),
            _chartMapY(p.y, range.$1, range.$2, plot),
          );
          if (i == 0) {
            path.moveTo(o.dx, o.dy);
          } else {
            path.lineTo(o.dx, o.dy);
          }
        }
        canvas.drawPath(
          path,
          Paint()
            ..color = const Color(0xFF64748B)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6,
        );
        if (chart.overlayLabel != null) {
          _chartAxisLabel(
            canvas,
            chart.overlayLabel!,
            Offset(size.width - 4, topPad - 2),
            alignRight: true,
          );
        }
      }
    }

    for (final p in chart.points) {
      final cat = p.categoryIndex.clamp(0, nCat - 1);
      final x = _chartMapX(p.index.toDouble(), 0, xMax, plot);
      final y = plot.top + plot.height * ((cat + 0.5) / nCat);
      final r = 3.2 * p.size.clamp(0.5, 1.5);
      canvas.drawCircle(Offset(x, y), r, Paint()..color = p.color);
      canvas.drawCircle(
        Offset(x, y),
        r,
        Paint()
          ..color = Colors.white.withOpacity(0.35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8,
      );
    }
  }

  @override
  bool shouldRepaint(covariant DisplaySequencePainter oldDelegate) =>
      oldDelegate.chart != chart;
}

void _chartFillPlot(Canvas canvas, Rect plot) {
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
}

void _chartDrawEmpty(Canvas canvas, Rect plot) {
  final empty = TextPainter(
    text: const TextSpan(
      text: '暂无数据',
      style: TextStyle(fontSize: 11, color: Colors.black38),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  empty.paint(
    canvas,
    Offset(
      plot.center.dx - empty.width / 2,
      plot.center.dy - empty.height / 2,
    ),
  );
}

(double, double) _chartAxisRange(List<double> ys) {
  final finite = ys.where((y) => y.isFinite).toList();
  if (finite.isEmpty) return (0.0, 1.0);
  var lo = finite.reduce(min);
  var hi = finite.reduce(max);
  if ((hi - lo).abs() < 1e-9) {
    final pad = max(1.0, lo.abs() * 0.08);
    lo -= pad;
    hi += pad;
  } else {
    final pad = (hi - lo) * 0.08;
    lo -= pad;
    hi += pad;
  }
  if (!lo.isFinite || !hi.isFinite || hi <= lo) return (0.0, 1.0);
  return (lo, hi);
}

List<double> _chartTicks(double lo, double hi) {
  if (!lo.isFinite || !hi.isFinite) return const [0.0, 1.0];
  final span = hi - lo;
  if (span <= 0) return [lo.isFinite ? lo : 0.0];
  final rough = span / 4;
  if (!rough.isFinite || rough <= 0) return [(lo + hi) / 2];
  final mag = pow(10, (log(rough) / ln10).floor()).toDouble();
  if (!mag.isFinite || mag <= 0) return [(lo + hi) / 2];
  var step = mag;
  if (rough / mag >= 5) {
    step = 5 * mag;
  } else if (rough / mag >= 2) {
    step = 2 * mag;
  }
  final start = (lo / step).ceil() * step;
  final ticks = <double>[];
  for (var v = start; v <= hi + 1e-9; v += step) {
    if (v.isFinite) ticks.add(v);
    if (ticks.length > 12) break;
  }
  if (ticks.isEmpty) ticks.add((lo + hi) / 2);
  return ticks;
}

double _chartMapX(double x, double minX, double maxX, Rect plot) {
  final span = max(1e-9, maxX - minX);
  return plot.left + plot.width * ((x - minX) / span);
}

double _chartMapY(double y, double minY, double maxY, Rect plot) {
  final span = max(1e-9, maxY - minY);
  return plot.bottom - plot.height * ((y - minY) / span);
}

String _chartFmt(double v) {
  if (v.abs() >= 1000) return v.toStringAsFixed(0);
  if (v.abs() >= 10) return v.toStringAsFixed(v == v.roundToDouble() ? 0 : 1);
  return v.toStringAsFixed(v.abs() >= 1 ? 1 : 2);
}

void _chartAxisLabel(
  Canvas canvas,
  String text,
  Offset anchor, {
  bool alignRight = false,
  bool center = false,
}) {
  final tp = TextPainter(
    text: TextSpan(
      text: text,
      style: const TextStyle(fontSize: 8, color: Colors.black45),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  var dx = anchor.dx;
  if (alignRight) dx -= tp.width;
  if (center) dx -= tp.width / 2;
  tp.paint(canvas, Offset(dx, anchor.dy - (center || alignRight ? 5 : 0)));
}

void _chartDashH(Canvas canvas, Offset a, Offset b) {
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

class _TopographyCard extends StatelessWidget {
  final ParadigmDisplayEegResult? result;
  const _TopographyCard({required this.result});

  @override
  Widget build(BuildContext context) {
    if (result == null) {
      return const _ReportCard(
        child: Text('脑电地形图：本次未生成脑电结果',
            style: TextStyle(color: Colors.black54)),
      );
    }
    return _ReportCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('脑电地形图',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              const Text(
                '前额5通道 · Fp1/Fp2/Fz/F3/F4',
                style: TextStyle(fontSize: 10, color: Colors.grey),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 200,
            child: Row(
              children: [
                Expanded(
                  child: _LabeledTopography(
                    label: result!.earlyTopoLabel,
                    channelIntensity: result!.topoEarly,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _LabeledTopography(
                    label: result!.lateTopoLabel,
                    channelIntensity: result!.topoLate,
                  ),
                ),
                const SizedBox(width: 8),
                const SizedBox(width: 42, child: _ColorScale()),
              ],
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            '前额五通道地形图显示 Fz 及周边区域激活较强，'
            '其余头皮区域按 0 强度插值，仅作前额分布示意。',
            style: TextStyle(fontSize: 10, color: Colors.black54),
          ),
        ],
      ),
    );
  }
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
        painter: DisplayEegTopographyPainter(channelIntensity: channelIntensity),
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

class DisplayEegTopographyPainter extends CustomPainter {
  final Map<String, double>? channelIntensity;

  DisplayEegTopographyPainter({this.channelIntensity});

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
  bool shouldRepaint(covariant DisplayEegTopographyPainter oldDelegate) =>
      oldDelegate.channelIntensity != channelIntensity;
}

class _ColorScale extends StatelessWidget {
  const _ColorScale();

  @override
  Widget build(BuildContext context) => CustomPaint(
        size: const Size(42, double.infinity),
        painter: DisplayEegColorScalePainter(),
      );
}

class DisplayEegColorScalePainter extends CustomPainter {
  const DisplayEegColorScalePainter();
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
  final ParadigmDisplayEegResult? result;
  final String? processingError;
  final String focusLabel;
  final String controlLabel;

  const _EegQualityCard({
    required this.result,
    required this.processingError,
    required this.focusLabel,
    required this.controlLabel,
  });

  @override
  Widget build(BuildContext context) {
    final text = processingError != null
        ? '脑电处理提示：$processingError'
        : result == null
            ? '本次未获得可展示的脑电结果。'
            : '$focusLabel 可用于 ERP 叠加 ${result!.nFocusCorrect} 个；'
                '$controlLabel 可用于 ERP 叠加 ${result!.nControlCorrect} 个'
                '（按刺激 onset 对齐后的正确试次，可能略少于行为学正确数）。'
                '${result!.presentationEnhanced ? ' 已启用展示增强。' : ''}';
    final warn = result != null &&
        (result!.nFocusCorrect < 4 || result!.nControlCorrect < 6);
    return _ReportCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('脑电数据质量', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text(text, style: const TextStyle(height: 1.4)),
          if (warn) ...[
            const SizedBox(height: 8),
            const Text(
              '可用于叠加的有效试次偏少，图示更偏展示参考；行为正确数请以上方行为学表现为准。',
              style: TextStyle(fontSize: 11, color: Color(0xFFB45309)),
            ),
          ],
        ],
      ),
    );
  }
}

class _ErpCard extends StatelessWidget {
  final ParadigmDisplayEegResult? result;
  final String focusLabel;
  final String controlLabel;

  const _ErpCard({
    required this.result,
    required this.focusLabel,
    required this.controlLabel,
  });

  @override
  Widget build(BuildContext context) {
    if (result == null) {
      return const _ReportCard(
        child: Text('ERP：本次未生成脑电结果', style: TextStyle(color: Colors.black54)),
      );
    }
    return _ReportCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('ERP 波形（展示增强）', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          SizedBox(
            height: 180,
            width: double.infinity,
            child: CustomPaint(painter: DisplayErpPainter(result!)),
          ),
          Text(
            '红：$focusLabel　蓝：$controlLabel　阴影：关注窗口',
            style: const TextStyle(fontSize: 10, color: Colors.black54),
          ),
        ],
      ),
    );
  }
}

class DisplayErpPainter extends CustomPainter {
  final ParadigmDisplayEegResult result;
  const DisplayErpPainter(this.result);

  @override
  void paint(Canvas canvas, Size size) {
    final n2Start =
        size.width * (kParadigmPreStimMs + 180) / kParadigmEpochSamples;
    final n2End =
        size.width * (kParadigmPreStimMs + 320) / kParadigmEpochSamples;
    final p3Start =
        size.width * (kParadigmPreStimMs + 320) / kParadigmEpochSamples;
    final p3End =
        size.width * (kParadigmPreStimMs + 550) / kParadigmEpochSamples;
    canvas.drawRect(
      Rect.fromLTRB(n2Start, 0, n2End, size.height),
      Paint()..color = const Color(0x22F59E0B),
    );
    canvas.drawRect(
      Rect.fromLTRB(p3Start, 0, p3End, size.height),
      Paint()..color = const Color(0x220891B2),
    );
    final midY = size.height / 2;
    canvas.drawLine(
      Offset(0, midY),
      Offset(size.width, midY),
      Paint()..color = Colors.black12,
    );
    final onset = size.width * kParadigmPreStimMs / kParadigmEpochSamples;
    canvas.drawLine(
      Offset(onset, 0),
      Offset(onset, size.height),
      Paint()
        ..color = Colors.black26
        ..strokeWidth = 1,
    );
    _drawLine(canvas, size, result.erpControl, const Color(0xFF2563EB));
    _drawLine(canvas, size, result.erpFocus, const Color(0xFFDC2626));
  }

  void _drawLine(Canvas canvas, Size size, List<double> series, Color color) {
    if (series.isEmpty) return;
    final path = Path();
    for (var i = 0; i < series.length; i++) {
      final x = size.width * i / (series.length - 1);
      final y = size.height / 2 - series[i] * (size.height * 0.42);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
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
  bool shouldRepaint(covariant DisplayErpPainter oldDelegate) =>
      oldDelegate.result != result;
}

class _PowerStackCard extends StatelessWidget {
  final ParadigmDisplayEegResult? result;
  const _PowerStackCard({required this.result});

  @override
  Widget build(BuildContext context) {
    if (result == null || result!.powerStrips.isEmpty) {
      return const _ReportCard(
        child: Text('时频功率：本次未生成脑电结果', style: TextStyle(color: Colors.black54)),
      );
    }
    return _ReportCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            result!.powerBandLabel,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 160,
            width: double.infinity,
            child: CustomPaint(
              painter: DisplayPowerStackPainter(result!.powerStrips),
            ),
          ),
        ],
      ),
    );
  }
}

class DisplayPowerStackPainter extends CustomPainter {
  final List<ParadigmPowerStripData> strips;
  const DisplayPowerStackPainter(this.strips);

  @override
  void paint(Canvas canvas, Size size) {
    if (strips.isEmpty) return;
    final rowH = size.height / strips.length;
    final onset = size.width * kParadigmPreStimMs / kParadigmEpochSamples;
    for (var r = 0; r < strips.length; r++) {
      final strip = strips[r];
      final top = r * rowH;
      for (var i = 0; i < strip.powerEnvelope.length; i++) {
        final x0 = size.width * i / strip.powerEnvelope.length;
        final x1 = size.width * (i + 1) / strip.powerEnvelope.length;
        final v = strip.powerEnvelope[i].clamp(0.0, 1.0);
        canvas.drawRect(
          Rect.fromLTRB(x0, top + 1, x1, top + rowH - 1),
          Paint()
            ..color = Color.lerp(
              const Color(0xFFF8FAFC),
              const Color(0xFF0E7490),
              v,
            )!,
        );
      }
      canvas.drawCircle(
        Offset(size.width * strip.hotspotX, top + rowH / 2),
        3 + strip.intensity * 3,
        Paint()..color = const Color(0xFFF59E0B),
      );
    }
    canvas.drawLine(
      Offset(onset, 0),
      Offset(onset, size.height),
      Paint()
        ..color = Colors.white70
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(covariant DisplayPowerStackPainter oldDelegate) =>
      oldDelegate.strips != strips;
}
