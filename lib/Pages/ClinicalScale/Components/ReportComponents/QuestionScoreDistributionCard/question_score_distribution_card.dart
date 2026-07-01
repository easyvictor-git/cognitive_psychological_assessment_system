import 'package:cognitive_psychological_assessment_system/Pages/ClinicalScale/Components/ReportComponents/GlassCard/glass_card.dart';
import 'package:flutter/material.dart';

class QuestionScoreDistributionCard extends StatelessWidget {
  const QuestionScoreDistributionCard({
    super.key,
    required this.resultData,
    required this.questionScores,
    this.minScore = 0,
    required this.maxScore,
  });

  final Map<String, dynamic> resultData;
  final List<int> questionScores;
  final int minScore;
  final int maxScore;

  @override
  Widget build(BuildContext context) {
    final Color themeColor = resultData['color'];
    return GlassCard(
      padding: 20,
      child: Column(
        children: [
          Text(
            "题目得分分布",
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.grey[800],
            ),
          ),
          const SizedBox(height: 20),
          Container(
            width: double.infinity,
            height: 200,
            child: ScoreLineChart(
              themeColor: themeColor,
              questionScores: questionScores,
              minScore: minScore,
              maxScore: maxScore,
            ),
          ),
        ],
      ),
    );
  }
}

// ----------------------
// 分数连线图组件
// ----------------------
class ScoreLineChart extends StatelessWidget {
  final Color themeColor;
  final List<int> questionScores;
  final int minScore;
  final int maxScore;

  const ScoreLineChart({
    super.key,
    required this.themeColor,
    required this.questionScores,
    this.minScore = 0,
    required this.maxScore,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      child: CustomPaint(
        painter: LineChartPainter(
          scores: questionScores,
          minScore: minScore,
          maxScore: maxScore,
          themeColor: themeColor,
        ),
      ),
    );
  }
}

class LineChartPainter extends CustomPainter {
  final List<int> scores;
  final int minScore;
  final int maxScore;
  final Color themeColor;

  LineChartPainter({
    required this.scores,
    this.minScore = 0,
    required this.maxScore,
    required this.themeColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double width = size.width;
    final double height = size.height;
    final double padding = 40;
    final double chartWidth = width - padding * 2;
    final double chartHeight = height - padding * 2;

    // 计算分数范围
    final double scoreRange = (maxScore - minScore).toDouble();
    // 避免除零错误
    if (scoreRange == 0) return;

    // 绘制坐标轴
    final Paint axisPaint = Paint()
      ..color = Colors.grey[300]!
      ..strokeWidth = 2;

    // X轴
    canvas.drawLine(
      Offset(padding, height - padding),
      Offset(width - padding, height - padding),
      axisPaint,
    );

    // Y轴
    canvas.drawLine(
      Offset(padding, padding),
      Offset(padding, height - padding),
      axisPaint,
    );

    // 绘制Y轴刻度和标签
    final TextPainter textPainter = TextPainter(
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    );

    // 动态计算Y轴刻度（建议显示5个刻度）
    for (int i = 0; i <= 4; i++) {
      final int scoreValue = minScore + (i * (maxScore - minScore) ~/ 4);
      // Y坐标：最小值在底部，最大值在顶部
      final double y = height - padding -
          ((scoreValue - minScore) / scoreRange) * chartHeight;

      canvas.drawLine(
        Offset(padding - 5, y),
        Offset(padding, y),
        axisPaint,
      );

      textPainter.text = TextSpan(
        text: "$scoreValue",
        style: TextStyle(
          color: Colors.grey[600],
          fontSize: 12,
        ),
      );
      textPainter.layout();
      textPainter.paint(
        canvas,
        Offset(padding - 25, y - textPainter.height / 2),
      );
    }

    // 绘制X轴刻度和标签
    for (int i = 0; i < scores.length; i++) {
      final double x = padding + (i / (scores.length - 1)) * chartWidth;
      canvas.drawLine(
        Offset(x, height - padding),
        Offset(x, height - padding + 5),
        axisPaint,
      );

      textPainter.text = TextSpan(
        text: "${i + 1}",
        style: TextStyle(
          color: Colors.grey[600],
          fontSize: 12,
        ),
      );
      textPainter.layout();
      textPainter.paint(
        canvas,
        Offset(x - textPainter.width / 2, height - padding + 10),
      );
    }

    // 绘制Y轴单位标签
    textPainter.text = TextSpan(
      text: "分数",
      style: TextStyle(
        color: Colors.grey[600],
        fontSize: 12,
        fontWeight: FontWeight.bold,
      ),
    );
    textPainter.layout();
    textPainter.paint(
      canvas,
      Offset(padding - 30, padding - 30),
    );

    // 绘制X轴单位标签
    textPainter.text = TextSpan(
      text: "题目数量",
      style: TextStyle(
        color: Colors.grey[600],
        fontSize: 12,
        fontWeight: FontWeight.bold,
      ),
    );
    textPainter.layout();
    textPainter.paint(
      canvas,
      Offset(width - padding - textPainter.width / 2, height - padding + 30),
    );

    // 绘制数据线
    final Paint linePaint = Paint()
      ..color = themeColor
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;

    // 绘制点
    final Paint pointPaint = Paint()
      ..color = themeColor
      ..style = PaintingStyle.fill;

    final double pointRadius = 4;

    // 绘制连线
    for (int i = 0; i < scores.length - 1; i++) {
      final double x1 = padding + (i / (scores.length - 1)) * chartWidth;
      final double y1 = height - padding -
          ((scores[i] - minScore) / scoreRange) * chartHeight;
      final double x2 = padding + ((i + 1) / (scores.length - 1)) * chartWidth;
      final double y2 = height - padding -
          ((scores[i + 1] - minScore) / scoreRange) * chartHeight;

      canvas.drawLine(Offset(x1, y1), Offset(x2, y2), linePaint);
    }

    // 绘制数据点
    for (int i = 0; i < scores.length; i++) {
      final double x = padding + (i / (scores.length - 1)) * chartWidth;
      final double y = height - padding -
          ((scores[i] - minScore) / scoreRange) * chartHeight;

      canvas.drawCircle(Offset(x, y), pointRadius, pointPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return oldDelegate != this;
  }
}


