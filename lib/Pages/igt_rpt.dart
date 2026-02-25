import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: const Color(0xFFF2F2F7),
        // 兼容中英文字体
        fontFamily:  ui.window.locale.languageCode == 'zh' ? 'PingFang SC' : '.SF Pro Text',
        useMaterial3: true,
        cardColor: Colors.white,
      ),
      home: const iPadIGTUltraDashboard(),
    );
  }
}

class iPadIGTUltraDashboard extends StatelessWidget {
  const iPadIGTUltraDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    // 调整列宽比例以适应长文本
    const int flexLeft = 28;
    const int flexMid = 38;
    const int flexRight = 34;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. 全局顶部栏
              SizedBox(
                height: 40,
                child: Row(
                  children: [
                    const Icon(Icons.psychology, color: Colors.indigo, size: 28),
                    const SizedBox(width: 8),
                    // 标题保持不换行，超出省略
                    const Text("IGT评估报告", style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
                    Container(margin: const EdgeInsets.symmetric(horizontal: 12), width: 1, height: 16, color: Colors.grey.shade400),
                    // 使用 Expanded 让日期占据剩余空间，防止溢出
                    const Expanded(
                      child: Text(
                        "2023-10-27 Test Session #004",
                        style: TextStyle(fontSize: 14, color: Colors.black54),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    _statusChip(),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // 2. 核心标题对齐行
              Row(
                children: const [
                  Expanded(flex: flexLeft, child: _SectionHeader("综合评价 (Overall Evaluation)")),
                  SizedBox(width: 16),
                  Expanded(flex: flexMid, child: _SectionHeader("行为学表现 (Behavioral Time-Course)")),
                  SizedBox(width: 16),
                  Expanded(flex: flexRight, child: _SectionHeader("脑生理指标 (Neuro-Metrics)")),
                ],
              ),
              const SizedBox(height: 8),

              // 3. 主要内容区
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // ====== 左列：综合评价 (修复了高度溢出) ======
                    Expanded(
                      flex: flexLeft,
                      child: Column(
                        children: [
                          Expanded(child: const CognitiveScoreCard()),
                          const SizedBox(height: 16),
                          Expanded(child: const AIReportCard()),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),

                    // ====== 中列：行为学 ======
                    const Expanded(
                      flex: flexMid,
                      child: BehavioralTimeSeriesColumn(),
                    ),
                    const SizedBox(width: 16),

                    // ====== 右列：脑生理 ======
                    Expanded(
                      flex: flexRight,
                      child: Column(
                        children: const [
                          Expanded(flex: 4, child: ERPOverlayCard()),
                          SizedBox(height: 16),
                          Expanded(flex: 6, child: ThetaStackCard()),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statusChip() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.black12)),
      child: const Text("Quality: Excellent", style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.green)),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader(this.title);
  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey.shade600, letterSpacing: 0.5),
      maxLines: 1,
      overflow: TextOverflow.ellipsis, // 关键修复：防止标题溢出
    );
  }
}

// =============================================================================
// 左列：认知效能综合得分卡片
// =============================================================================

class CognitiveScoreCard extends StatelessWidget {
  const CognitiveScoreCard({super.key});

  @override
  Widget build(BuildContext context) {
    return _GlassCard(
      padding: 16,
      child: SizedBox(
        width: double.infinity,
        child: CustomPaint(
          painter: RadarChartWithScorePainter(
            data: [0.9, 0.75, 0.6, 0.85, 0.8],
            labels: ["风险决策", "情绪调节", "预期评估", "反馈学习", "冲动控制"],
            score: "86",
          ),
        ),
      ),
    );
  }
}

class RadarChartWithScorePainter extends CustomPainter {
  final List<double> data;
  final List<String> labels;
  final String score;
  RadarChartWithScorePainter({required this.data, required this.labels, required this.score});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = min(size.width, size.height) / 2 - 20;

    // 绘制背景网格
    for (int i = 1; i <= 3; i++) {
      _drawPoly(canvas, center, r * i / 3, 5, Paint()..color = Colors.grey.withOpacity(0.2)..style = PaintingStyle.stroke);
    }

    // 绘制数据区域
    final path = Path();
    for (int i = 0; i < 5; i++) {
      final angle = -pi / 2 + i * 2 * pi / 5;
      final p = center + Offset(cos(angle), sin(angle)) * (r * data[i]);
      if (i == 0) path.moveTo(p.dx, p.dy); else path.lineTo(p.dx, p.dy);
    }
    path.close();
    canvas.drawPath(path, Paint()..color = Colors.indigo.withOpacity(0.15)..style = PaintingStyle.fill);
    canvas.drawPath(path, Paint()..color = Colors.indigo.withOpacity(0.8)..style = PaintingStyle.stroke..strokeWidth = 1.5);

    // 绘制标签
    final tp = TextPainter(textDirection: TextDirection.ltr);
    for (int i = 0; i < 5; i++) {
      final angle = -pi / 2 + i * 2 * pi / 5;
      final p = center + Offset(cos(angle), sin(angle)) * (r + 14);
      tp.text = TextSpan(text: labels[i], style: const TextStyle(fontSize: 9, color: Colors.grey, fontWeight: FontWeight.bold));
      tp.layout();
      tp.paint(canvas, p - Offset(tp.width / 2, tp.height / 2));
    }

    // 绘制中心分数
    final scorePainter = TextPainter(
      text: TextSpan(
        text: score,
        style: const TextStyle(fontSize: 48, fontWeight: FontWeight.w900, color: Colors.indigo, height: 1.0, letterSpacing: -2),
      ),
      textDirection: TextDirection.ltr,
    );
    scorePainter.layout();
    scorePainter.paint(canvas, center - Offset(scorePainter.width / 2, scorePainter.height / 2 + 5));

    final labelPainter = TextPainter(
      text: const TextSpan(
        text: "总分",
        style: TextStyle(fontSize: 10, color: Colors.grey, fontWeight: FontWeight.bold),
      ),
      textDirection: TextDirection.ltr,
    );
    labelPainter.layout();
    labelPainter.paint(canvas, center - Offset(labelPainter.width / 2, -scorePainter.height / 2 - 12));
  }

  void _drawPoly(Canvas canvas, Offset center, double r, int sides, Paint paint) {
    final path = Path();
    for (int i = 0; i < sides; i++) {
      final angle = -pi / 2 + i * 2 * pi / sides;
      final p = center + Offset(cos(angle), sin(angle)) * r;
      if (i == 0) path.moveTo(p.dx, p.dy); else path.lineTo(p.dx, p.dy);
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  void _drawDashedLine(Canvas canvas, Offset p1, Offset p2, Color color) {
    final p = Paint()..color = color..strokeWidth = 1;
    double dashWidth = 4, dashSpace = 4;
    double distance = 0;
    final direction = p2 - p1;
    final totalDistance = direction.distance;
    if (totalDistance == 0) return;
    final normalizedDirection = direction / totalDistance;
    
    while (distance < totalDistance) {
      final start = p1 + normalizedDirection * distance;
      final end = p1 + normalizedDirection * (distance + dashWidth);
      if ((end - p1).distance <= totalDistance) {
        canvas.drawLine(start, end, p);
      } else {
        final remainingDistance = totalDistance - distance;
        final adjustedEnd = p1 + normalizedDirection * (distance + remainingDistance);
        canvas.drawLine(start, adjustedEnd, p);
        break;
      }
      distance += dashWidth + dashSpace;
    }
  }
  
  @override
  bool shouldRepaint(old) => false;
}

// =============================================================================
// 左列：AI智能评估报告卡片
// =============================================================================

class AIReportCard extends StatelessWidget {
  const AIReportCard({super.key});

  @override
  Widget build(BuildContext context) {
    return _GlassCard(
      padding: 16,
      child: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: const [
                      Icon(Icons.auto_awesome, color: Colors.amber, size: 18),
                      SizedBox(width: 8),
                      Expanded(child: Text("AI 智能评估报告", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13), overflow: TextOverflow.ellipsis)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    "诊断摘要：\n本次 IGT 测试显示您的【风险决策能力】处于人群前 5% 水平。在腹内侧前额叶皮层并未检测到显著的情绪调节异常。",
                    style: TextStyle(fontSize: 12, height: 1.5, color: Colors.black87, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    "异常标记：\n虽然整体表现优异，但在第 20-30 个试次的高频风险选择阶段，Fpz 导联的 Theta 波出现短暂能量跌落，提示瞬时情绪波动，但您随后通过增强反馈学习机制成功进行了代偿。",
                    style: TextStyle(fontSize: 11, height: 1.4, color: Colors.black54),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: Colors.indigo.withOpacity(0.05), borderRadius: BorderRadius.circular(8)),
                    child: const Text("建议方案：增加不确定性决策训练以提升在模糊情境下的决策稳定性。", style: TextStyle(fontSize: 11, color: Colors.indigo)),
                  )
                ],
              ),
            ),
          );
        }
      ),
    );
  }
}

// =============================================================================
// 中列：行为学时序图 (修复标题行溢出)
// =============================================================================

class BehavioralTimeSeriesColumn extends StatelessWidget {
  const BehavioralTimeSeriesColumn({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: const [
        Expanded(child: _TimeSeriesCard(title: "风险学习曲线", subtitle: "Net Score Evolution", child: RiskLearningCurve(), comment: "此图反映被试构建“风险直觉”的过程。初始阶段（Block 1-2）净得分下降，表现出对不利选项的探索；从Block 3开始净得分显著回升，表明被试已识别出有利/不利选项，并切换至更优决策策略。这是学习能力和适应性的重要标志。")),
        SizedBox(height: 12),
        Expanded(child: _TimeSeriesCard(title: "逐次选牌路径与反馈", subtitle: "Trial-by-Trial Card Selection", child: DecisionTraceAndFeedback(), comment: "横轴为100个试次，纵轴为4个牌堆。绿色圆点代表正反馈（赢钱），红色圆圈代表负反馈（输钱）。注意：被试在第40-50个试次后逐渐避开Deck A和Deck B（不利牌堆），这一策略转换通常对应显著的P300波幅变化（反馈评估）。")),
        SizedBox(height: 12),
        Expanded(child: _BrainTopographyGridCard()),
      ],
    );
  }
}

class _TimeSeriesCard extends StatelessWidget {
  final String title, subtitle;
  final Widget child;
  final String? comment;
  const _TimeSeriesCard({required this.title, required this.child, required this.subtitle, this.comment});
  @override
  Widget build(BuildContext context) {
    return _GlassCard(
      padding: 12,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 修复：使用 Expanded 避免标题被副标题挤出屏幕
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                  child: Text(title, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis)
              ),
              const SizedBox(width: 4),
              Text(subtitle, style: const TextStyle(fontSize: 9, color: Colors.grey)),
            ],
          ),
          Expanded(child: child),
          if (comment != null) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.indigo.withOpacity(0.05),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(comment!, style: const TextStyle(fontSize: 10, color: Colors.black87, height: 1.4)),
            ),
          ],
        ],
      ),
    );
  }
}

class _BrainTopographyGridCard extends StatelessWidget {
  const _BrainTopographyGridCard({super.key});

  @override
  Widget build(BuildContext context) {
    return _GlassCard(
      padding: 12,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: const [
              Text("脑电地形图", style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
              Text("Topography", style: TextStyle(fontSize: 9, color: Colors.grey)),
            ],
          ),
          const SizedBox(height: 8),
          Expanded(
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: Row(
                    children: const [
                      Expanded(child: EEGTopography()),
                      SizedBox(width: 8),
                      Expanded(child: EEGTopography()),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  flex: 0,
                  child: ColorScale(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.indigo.withOpacity(0.05),
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Text("脑电地形图显示前额叶皮层（Fp1、F3）激活较强，特别是在P300成分上，表明工作记忆更新过程活跃。顶叶和枕叶区域激活适中，整体脑电分布符合认知任务的正常模式。", style: TextStyle(fontSize: 10, color: Colors.black87, height: 1.4)),
          ),
        ],
      ),
    );
  }
}

class EEGTopography extends StatelessWidget {
  const EEGTopography({super.key});
  @override
  Widget build(BuildContext context) {
    return CustomPaint(size: Size.infinite, painter: EEGTopographyPainter());
  }
}

class EEGTopographyPainter extends CustomPainter {
  // 10-20电极系统的标准位置
  final List<Map<String, dynamic>> electrodePositions = [
    {"name": "Fp1", "pos": Offset(-0.4, -0.8), "intensity": 0.9},
    {"name": "Fp2", "pos": Offset(0.4, -0.8), "intensity": 0.85},
    {"name": "F7", "pos": Offset(-0.7, -0.5), "intensity": 0.6},
    {"name": "F3", "pos": Offset(-0.3, -0.5), "intensity": 0.75},
    {"name": "Fz", "pos": Offset(0.0, -0.5), "intensity": 0.8},
    {"name": "F4", "pos": Offset(0.3, -0.5), "intensity": 0.7},
    {"name": "F8", "pos": Offset(0.7, -0.5), "intensity": 0.55},
    {"name": "T3", "pos": Offset(-0.8, 0.0), "intensity": 0.4},
    {"name": "C3", "pos": Offset(-0.3, 0.0), "intensity": 0.65},
    {"name": "Cz", "pos": Offset(0.0, 0.0), "intensity": 0.7},
    {"name": "C4", "pos": Offset(0.3, 0.0), "intensity": 0.6},
    {"name": "T4", "pos": Offset(0.8, 0.0), "intensity": 0.35},
    {"name": "T5", "pos": Offset(-0.7, 0.5), "intensity": 0.5},
    {"name": "P3", "pos": Offset(-0.3, 0.5), "intensity": 0.6},
    {"name": "Pz", "pos": Offset(0.0, 0.5), "intensity": 0.65},
    {"name": "P4", "pos": Offset(0.3, 0.5), "intensity": 0.55},
    {"name": "T6", "pos": Offset(0.7, 0.5), "intensity": 0.45},
    {"name": "O1", "pos": Offset(-0.4, 0.8), "intensity": 0.55},
    {"name": "O2", "pos": Offset(0.4, 0.8), "intensity": 0.5},
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final double headWidth = max(min(size.width, size.height) / 2 - 10, 50.0);
    final double headHeight = headWidth * 1.15;

    final headRect = Rect.fromCenter(
        center: center,
        width: headWidth * 2,
        height: headHeight * 2
    );
    canvas.drawOval(headRect, Paint()..color = Colors.grey.shade100);

    _drawInterpolatedHeatmap(canvas, center, headWidth, headHeight);

    _drawElectrodes(canvas, center, headWidth, headHeight);

    canvas.drawOval(headRect, Paint()..color = Colors.grey.shade400..style = PaintingStyle.stroke..strokeWidth = 1.5);
  }

  void _drawInterpolatedHeatmap(Canvas canvas, Offset center, double headWidth, double headHeight) {
    final int gridSize = 100;
    final double cellSize = headWidth * 2 / gridSize;

    for (int x = 0; x < gridSize; x++) {
      for (int y = 0; y < gridSize; y++) {
        final double gridX = center.dx - headWidth + x * cellSize + cellSize / 2;
        final double gridY = center.dy - headHeight + y * cellSize + cellSize / 2;
        final Offset point = Offset(gridX, gridY);

        if (_isPointInHead(point, center, headWidth, headHeight)) {
          double intensity = _calculateInterpolatedIntensity(point, center, headWidth, headHeight);
          intensity = intensity.clamp(0.0, 1.0);

          final Color color = _getColorFromIntensity(intensity);

          final double dotSize = cellSize * 1.2;
          canvas.drawCircle(point, dotSize / 2, Paint()..color = color);
        }
      }
    }
  }

  double _calculateInterpolatedIntensity(Offset point, Offset center, double headWidth, double headHeight) {
    double totalIntensity = 0.0;
    double totalWeight = 0.0;

    for (var electrode in electrodePositions) {
      final Offset electrodeOffset = Offset(
          center.dx + (electrode["pos"] as Offset).dx * headWidth,
          center.dy + (electrode["pos"] as Offset).dy * headHeight
      );

      double distance = (point - electrodeOffset).distance;
      if (distance < 0.1) distance = 0.1;

      double weight = 1.0 / (distance * distance);
      totalIntensity += (electrode["intensity"] as double) * weight;
      totalWeight += weight;
    }

    return totalWeight > 0 ? totalIntensity / totalWeight : 0.0;
  }

  Color _getColorFromIntensity(double intensity) {
    if (intensity < 0.33) {
      double t = intensity / 0.33;
      return Color.lerp(Colors.blue, Colors.green, t)!;
    } else if (intensity < 0.66) {
      double t = (intensity - 0.33) / 0.33;
      return Color.lerp(Colors.green, Colors.yellow, t)!;
    } else {
      double t = (intensity - 0.66) / 0.34;
      return Color.lerp(Colors.yellow, Colors.red, t)!;
    }
  }

  void _drawElectrodes(Canvas canvas, Offset center, double headWidth, double headHeight) {
    final double electrodeSize = headWidth / 25;
    final double fontSize = headWidth / 14;
    for (var electrode in electrodePositions) {
      final Offset electrodeOffset = Offset(
          center.dx + (electrode["pos"] as Offset).dx * headWidth,
          center.dy + (electrode["pos"] as Offset).dy * headHeight
      );

      canvas.drawCircle(electrodeOffset, electrodeSize, Paint()..color = Colors.black);

      final TextPainter textPainter = TextPainter(
          text: TextSpan(
              text: electrode["name"] as String,
              style: TextStyle(color: Colors.black, fontSize: fontSize)
          ),
          textDirection: TextDirection.ltr
      )..layout();

      textPainter.paint(
          canvas,
          Offset(
              electrodeOffset.dx - textPainter.width / 2,
              electrodeOffset.dy + electrodeSize + 2
          )
      );
    }
  }

  bool _isPointInHead(Offset point, Offset center, double headWidth, double headHeight) {
    final double dx = (point.dx - center.dx) / headWidth;
    final double dy = (point.dy - center.dy) / headHeight;
    return dx * dx + dy * dy <= 1.0;
  }

  @override
  bool shouldRepaint(old) => false;
}

class ColorScale extends StatelessWidget {
  const ColorScale({super.key});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(size: const Size(30, double.infinity), painter: ColorScalePainter());
  }
}

class ColorScalePainter extends CustomPainter {
  Color _getColorFromIntensity(double intensity) {
    if (intensity < 0.33) {
      double t = intensity / 0.33;
      return Color.lerp(Colors.blue, Colors.green, t)!;
    } else if (intensity < 0.66) {
      double t = (intensity - 0.33) / 0.33;
      return Color.lerp(Colors.green, Colors.yellow, t)!;
    } else {
      double t = (intensity - 0.66) / 0.34;
      return Color.lerp(Colors.yellow, Colors.red, t)!;
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final double scaleWidth = 12.0;
    final double scaleHeight = size.height * 0.7;
    final double scaleLeft = (size.width - scaleWidth) / 2;
    final double scaleTop = (size.height - scaleHeight) / 2;

    for (int i = 0; i < 100; i++) {
      final double y = scaleTop + (i / 99) * scaleHeight;
      final double intensity = 1.0 - (i / 99);
      final Color color = _getColorFromIntensity(intensity);

      canvas.drawRect(
          Rect.fromLTWH(scaleLeft, y, scaleWidth, scaleHeight / 100),
          Paint()..color = color
      );
    }

    canvas.drawRect(
        Rect.fromLTWH(scaleLeft, scaleTop, scaleWidth, scaleHeight),
        Paint()..color = Colors.grey.shade400..style = PaintingStyle.stroke..strokeWidth = 1
    );

    TextPainter(text: const TextSpan(text: "High", style: TextStyle(color: Colors.black, fontSize: 9, fontWeight: FontWeight.bold)), textDirection: TextDirection.ltr)..layout()..paint(canvas, Offset(scaleLeft + scaleWidth + 5, scaleTop));
    TextPainter(text: const TextSpan(text: "Low", style: TextStyle(color: Colors.black, fontSize: 9, fontWeight: FontWeight.bold)), textDirection: TextDirection.ltr)..layout()..paint(canvas, Offset(scaleLeft + scaleWidth + 5, scaleTop + scaleHeight - 12));
  }

  @override
  bool shouldRepaint(old) => false;
}

class RTTimeSeries extends StatelessWidget {
  const RTTimeSeries({super.key});
  @override
  Widget build(BuildContext context) {
    return CustomPaint(size: Size.infinite, painter: RTTimeSeriesPainter());
  }
}
class RTTimeSeriesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    canvas.drawLine(Offset(0, h), Offset(w, h), Paint()..color = Colors.black12);
    final path = Path();
    final random = Random(42);
    final count = 30;
    final points = <Offset>[];
    for(int i=0; i<count; i++) {
      double x = w * (i / (count-1));
      double fatigue = (i > 10 && i < 20) ? 0.3 : 0.0;
      double yNorm = 0.5 + (random.nextDouble() * 0.2 - 0.1) - fatigue;
      points.add(Offset(x, h * yNorm));
    }
    path.moveTo(points[0].dx, points[0].dy);
    for(int i=1; i<points.length; i++) path.lineTo(points[i].dx, points[i].dy);
    canvas.drawPath(path, Paint()..color = Colors.indigo..style = PaintingStyle.stroke..strokeWidth = 2);
    for(var p in points) canvas.drawCircle(p, 2, Paint()..color = Colors.indigo);
    _drawDashedLine(canvas, Offset(0, h*0.4), Offset(w, h*0.4), Colors.grey.withOpacity(0.3));
  }
  void _drawDashedLine(Canvas canvas, Offset p1, Offset p2, Color color) {
    final p = Paint()..color = color..strokeWidth = 1;
    double dashWidth = 4, dashSpace = 4, distance = 0;
    while (distance < p2.dx) {
      canvas.drawLine(Offset(distance, p1.dy), Offset(distance + dashWidth, p1.dy), p);
      distance += dashWidth + dashSpace;
    }
  }
  @override
  bool shouldRepaint(old) => false;
}

class RealTimeRTTrace extends StatelessWidget {
  const RealTimeRTTrace({super.key});
  @override
  Widget build(BuildContext context) {
    return CustomPaint(size: Size.infinite, painter: RealTimeRTTracePainter());
  }
}
class RealTimeRTTracePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final padding = 40.0;
    final chartWidth = w - padding * 2;
    final chartHeight = h - padding * 2;
    
    // 绘制网格线
    // 移除背景填充，只保留网格线
    
    // 绘制纵坐标刻度和横线（虚线）
    final yValues = [300, 400, 500, 600, 700, 800, 900];
    for (final value in yValues) {
      final y = padding + chartHeight - (value - 300) / 600 * chartHeight;
      // 绘制横线（虚线）
      _drawDashedLine(canvas, Offset(padding, y), Offset(w - padding, y), Colors.black12);
      TextPainter(
        text: TextSpan(text: '$value', style: const TextStyle(fontSize: 8, color: Colors.grey)),
        textDirection: TextDirection.ltr,
      )..layout()..paint(canvas, Offset(padding - 30, y - 4));
    }
    
    // 绘制横坐标刻度（题目数），移除竖线
    final trialCount = 49;
    for (int i = 0; i <= trialCount; i += 5) {
      final x = padding + i / trialCount * chartWidth;
      // 移除竖线绘制
      TextPainter(
        text: TextSpan(text: '$i', style: const TextStyle(fontSize: 8, color: Colors.grey)),
        textDirection: TextDirection.ltr,
      )..layout()..paint(canvas, Offset(x - 5, h - padding + 5));
    }
    
    // 移除中间虚线
    // final midX = padding + 25 / trialCount * chartWidth;
    // _drawDashedLine(canvas, Offset(midX, padding), Offset(midX, h - padding), Colors.grey.withOpacity(0.3));
    
    // 生成数据点
    final random = Random(42);
    final disadvantageousPoints = <Offset>[];
    final advantageousPoints = <Offset>[];
    
    for (int i = 0; i <= trialCount; i++) {
      final x = padding + i / trialCount * chartWidth;
      
      // 不利选项（红色）：反应时较长
      double disadvantageousRT = 650 + random.nextDouble() * 150 + (i > 20 && i < 26 ? 100 : 0);
      final disadvantageousY = padding + chartHeight - (disadvantageousRT - 300) / 600 * chartHeight;
      disadvantageousPoints.add(Offset(x, disadvantageousY));
      
      // 有利选项（蓝色）：反应时较短
      double advantageousRT = 450 + random.nextDouble() * 100;
      final advantageousY = padding + chartHeight - (advantageousRT - 300) / 600 * chartHeight;
      advantageousPoints.add(Offset(x, advantageousY));
    }
    
    // 绘制不利选项的线（红色）
    final disadvantageousPath = Path();
    disadvantageousPath.moveTo(disadvantageousPoints[0].dx, disadvantageousPoints[0].dy);
    for (int i = 1; i < disadvantageousPoints.length; i++) {
      disadvantageousPath.lineTo(disadvantageousPoints[i].dx, disadvantageousPoints[i].dy);
    }
    canvas.drawPath(disadvantageousPath, Paint()..color = Colors.red..style = PaintingStyle.stroke..strokeWidth = 2);
    
    // 绘制有利选项的线（蓝色）
    final advantageousPath = Path();
    advantageousPath.moveTo(advantageousPoints[0].dx, advantageousPoints[0].dy);
    for (int i = 1; i < advantageousPoints.length; i++) {
      advantageousPath.lineTo(advantageousPoints[i].dx, advantageousPoints[i].dy);
    }
    canvas.drawPath(advantageousPath, Paint()..color = Colors.blue..style = PaintingStyle.stroke..strokeWidth = 2);
    
    // 绘制数据点
    for (final point in disadvantageousPoints) {
      canvas.drawCircle(point, 2, Paint()..color = Colors.red);
    }
    for (final point in advantageousPoints) {
      canvas.drawCircle(point, 2, Paint()..color = Colors.blue);
    }
    
    // 绘制图例（移动到底部）
    final legendY = h - padding + 30;
    final legendX = padding + chartWidth / 2 - 60;
    
    // 不利选项图例
    canvas.drawCircle(Offset(legendX, legendY), 4, Paint()..color = Colors.red);
    TextPainter(
      text: const TextSpan(text: '不利选项 (Disadvantageous)', style: TextStyle(fontSize: 8, color: Colors.black)),
      textDirection: TextDirection.ltr,
    )..layout()..paint(canvas, Offset(legendX + 10, legendY - 4));
    
    // 有利选项图例
    canvas.drawCircle(Offset(legendX + 130, legendY), 4, Paint()..color = Colors.blue);
    TextPainter(
      text: const TextSpan(text: '有利选项 (Advantageous)', style: TextStyle(fontSize: 8, color: Colors.black)),
      textDirection: TextDirection.ltr,
    )..layout()..paint(canvas, Offset(legendX + 140, legendY - 4));
    
    // 绘制平均值（移动到底部）
    final disadvantageousAvg = 738;
    final advantageousAvg = 596;
    TextPainter(
      text: TextSpan(text: '738', style: const TextStyle(fontSize: 8, color: Colors.black)),
      textDirection: TextDirection.ltr,
    )..layout()..paint(canvas, Offset(legendX + 100, legendY - 4));
    TextPainter(
      text: TextSpan(text: '596', style: const TextStyle(fontSize: 8, color: Colors.black)),
      textDirection: TextDirection.ltr,
    )..layout()..paint(canvas, Offset(legendX + 230, legendY - 4));
  }
  
  void _drawDashedLine(Canvas canvas, Offset p1, Offset p2, Color color) {
    final p = Paint()..color = color..strokeWidth = 1;
    double dashWidth = 4, dashSpace = 4;
    double distance = 0;
    final direction = p2 - p1;
    final totalDistance = direction.distance;
    if (totalDistance == 0) return;
    final normalizedDirection = direction / totalDistance;
    
    while (distance < totalDistance) {
      final start = p1 + normalizedDirection * distance;
      final end = p1 + normalizedDirection * (distance + dashWidth);
      if ((end - p1).distance <= totalDistance) {
        canvas.drawLine(start, end, p);
      } else {
        final remainingDistance = totalDistance - distance;
        final adjustedEnd = p1 + normalizedDirection * (distance + remainingDistance);
        canvas.drawLine(start, adjustedEnd, p);
        break;
      }
      distance += dashWidth + dashSpace;
    }
  }
  
  @override
  bool shouldRepaint(old) => false;
}

class InterferenceVsAccuracy extends StatelessWidget {
  const InterferenceVsAccuracy({super.key});
  @override
  Widget build(BuildContext context) {
    return CustomPaint(size: Size.infinite, painter: InterferenceVsAccuracyPainter());
  }
}
class InterferenceVsAccuracyPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final padding = 40.0;
    final chartWidth = w - padding * 2;
    final chartHeight = h - padding * 2;
    
    // 绘制纵坐标刻度（左侧：收益）
    final rewardValues = [0, 20, 40, 60, 80, 100, 120];
    for (final value in rewardValues) {
      final y = padding + chartHeight - (value / 120) * chartHeight;
      // 移除横线绘制
      TextPainter(
        text: TextSpan(text: '$value', style: const TextStyle(fontSize: 8, color: Colors.grey)),
        textDirection: TextDirection.ltr,
      )..layout()..paint(canvas, Offset(padding - 35, y - 4));
    }
    
    // 绘制纵坐标刻度（右侧：风险选择比例）
    final riskValues = [0, 10, 20, 30, 40, 50, 60];
    for (final value in riskValues) {
      final y = padding + chartHeight - (value / 60) * chartHeight;
      TextPainter(
        text: TextSpan(text: '$value%', style: const TextStyle(fontSize: 8, color: Colors.grey)),
        textDirection: TextDirection.ltr,
      )..layout()..paint(canvas, Offset(w - padding + 5, y - 4));
    }
    
    // 绘制横坐标刻度（题目数）
    final trialCount = 49;
    for (int i = 0; i <= trialCount; i += 10) {
      final x = padding + i / trialCount * chartWidth;
      TextPainter(
        text: TextSpan(text: '$i', style: const TextStyle(fontSize: 8, color: Colors.grey)),
        textDirection: TextDirection.ltr,
      )..layout()..paint(canvas, Offset(x - 5, h - padding + 5));
    }
    
    // 生成收益数据（柱状图）
    final random = Random(42);
    final barWidth = chartWidth / trialCount;
    for (int i = 0; i < trialCount; i++) {
      final x = padding + i * barWidth;
      // 收益保持在较高水平
      final reward = 60 + random.nextDouble() * 40;
      final barHeight = (reward / 120) * chartHeight;
      final rect = Rect.fromLTWH(x, padding + chartHeight - barHeight, barWidth - 1, barHeight);
      canvas.drawRect(rect, Paint()..color = Colors.green.withOpacity(0.4));
    }
    
    // 生成风险选择比例数据（折线图）
    final riskPoints = <Offset>[];
    for (int i = 0; i < trialCount; i++) {
      final x = padding + i / (trialCount - 1) * chartWidth;
      // 风险选择比例在20-40%之间波动
      final risk = 20 + random.nextDouble() * 20 + (i > 20 && i < 25 ? 10 : 0);
      final y = padding + chartHeight - (risk / 60) * chartHeight;
      riskPoints.add(Offset(x, y));
    }
    
    // 绘制风险选择比例折线
    final riskPath = Path();
    riskPath.moveTo(riskPoints[0].dx, riskPoints[0].dy);
    for (int i = 1; i < riskPoints.length; i++) {
      riskPath.lineTo(riskPoints[i].dx, riskPoints[i].dy);
    }
    canvas.drawPath(riskPath, Paint()..color = Colors.orange..style = PaintingStyle.stroke..strokeWidth = 2);
    
    // 绘制风险选择比例数据点（圆点）
    for (final point in riskPoints) {
      canvas.drawCircle(point, 2, Paint()..color = Colors.orange);
    }
    
    // 绘制图例（移动到底部）
    final legendY = h - padding + 30;
    final legendX = padding + chartWidth / 2 - 100;
    
    // 收益图例
    canvas.drawRect(Rect.fromLTWH(legendX, legendY - 4, 12, 8), Paint()..color = Colors.green.withOpacity(0.4));
    TextPainter(
      text: const TextSpan(text: '收益 (Reward)', style: TextStyle(fontSize: 8, color: Colors.black)),
      textDirection: TextDirection.ltr,
    )..layout()..paint(canvas, Offset(legendX + 16, legendY - 4));
    
    // 风险选择比例图例
    canvas.drawCircle(Offset(legendX + 140, legendY), 4, Paint()..color = Colors.orange);
    TextPainter(
      text: const TextSpan(text: '风险选择比例 (Risk Choice)', style: TextStyle(fontSize: 8, color: Colors.black)),
      textDirection: TextDirection.ltr,
    )..layout()..paint(canvas, Offset(legendX + 150, legendY - 4));
    
    // 绘制右侧纵坐标标题
    TextPainter(
      text: const TextSpan(text: '风险选择比例', style: TextStyle(fontSize: 8, color: Colors.grey)),
      textDirection: TextDirection.ltr,
    )..layout()..paint(canvas, Offset(w - padding + 5, padding - 15));
  }
  
  void _drawDashedLine(Canvas canvas, Offset p1, Offset p2, Color color) {
    final p = Paint()..color = color..strokeWidth = 1;
    double dashWidth = 4, dashSpace = 4;
    double distance = 0;
    final direction = p2 - p1;
    final totalDistance = direction.distance;
    if (totalDistance == 0) return;
    final normalizedDirection = direction / totalDistance;
    
    while (distance < totalDistance) {
      final start = p1 + normalizedDirection * distance;
      final end = p1 + normalizedDirection * (distance + dashWidth);
      if ((end - p1).distance <= totalDistance) {
        canvas.drawLine(start, end, p);
      } else {
        final remainingDistance = totalDistance - distance;
        final adjustedEnd = p1 + normalizedDirection * (distance + remainingDistance);
        canvas.drawLine(start, adjustedEnd, p);
        break;
      }
      distance += dashWidth + dashSpace;
    }
  }
  
  @override
  bool shouldRepaint(old) => false;
}

class AccuracyBarcode extends StatelessWidget {
  const AccuracyBarcode({super.key});
  @override
  Widget build(BuildContext context) {
    return CustomPaint(size: Size.infinite, painter: AccuracyBarcodePainter());
  }
}
class AccuracyBarcodePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final barW = w / 30 - 2;
    for(int i=0; i<30; i++) {
      bool isError = (i == 5 || i == 18 || i == 25);
      final color = isError ? Colors.redAccent : Colors.teal;
      final height = isError ? size.height * 0.4 : size.height * 0.8;
      final rect = Rect.fromLTWH(i * (w/30), size.height - height, barW, height);
      canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(2)), Paint()..color = color.withOpacity(isError?0.8:0.4));
    }
    TextPainter(text: const TextSpan(text: "Correct", style: TextStyle(color: Colors.teal, fontSize: 8)), textDirection: TextDirection.ltr)..layout()..paint(canvas, const Offset(0, 0));
  }
  @override
  bool shouldRepaint(old) => false;
}

// =============================================================================
// 右列：脑电生理 (修复标题溢出)
// =============================================================================

class ERPOverlayCard extends StatelessWidget {
  const ERPOverlayCard({super.key});
  @override
  Widget build(BuildContext context) {
    return _GlassCard(
      padding: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: const [
              Text("ERP (Overlay)", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
              Icon(Icons.graphic_eq, size: 14, color: Colors.grey),
            ],
          ),
          const SizedBox(height: 8),
          Expanded(child: ClipRect(child: CustomPaint(size: Size.infinite, painter: ERPOverlayPainter()))),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: const [
              Text("0ms", style: TextStyle(fontSize: 8, color: Colors.grey)),
              Text("N200", style: TextStyle(fontSize: 8, fontWeight: FontWeight.bold)),
              Text("P300", style: TextStyle(fontSize: 8, fontWeight: FontWeight.bold, color: Colors.blue)),
              Text("800ms", style: TextStyle(fontSize: 8, color: Colors.grey)),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.indigo.withOpacity(0.05),
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Text("ERP波形显示清晰的N200和P300成分，其中P300波幅较大，表明反馈评估和风险处理过程正常激活。波形形态规则，无明显异常，符合决策任务的典型ERP特征。", style: TextStyle(fontSize: 10, color: Colors.black87, height: 1.4)),
          ),
        ],
      ),
    );
  }
}

class ERPOverlayPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final midY = h * 0.4;
    final random = Random(1);
    final singleTrialPaint = Paint()..color = Colors.blueGrey.withOpacity(0.05)..style = PaintingStyle.stroke..strokeWidth = 1;
    for(int start=0; start<20; start++) {
      final path = Path();
      path.moveTo(0, midY);
      double noise() => (random.nextDouble() - 0.5) * 30;
      path.cubicTo(w*0.2, midY + 35 + noise(), w*0.25, midY + 30 + noise(), w*0.3, midY + noise());
      path.cubicTo(w*0.5, midY - 20 + noise(), w*0.55, midY + 50 + noise(), w*0.6, midY + 40 + noise());
      path.quadraticBezierTo(w*0.8, midY + noise(), w, midY);
      canvas.drawPath(path, singleTrialPaint);
    }
    final pathDisadvantageous = Path();
    pathDisadvantageous.moveTo(0, midY);
    pathDisadvantageous.cubicTo(w*0.2, midY + 35, w*0.25, midY + 30, w*0.3, midY);
    pathDisadvantageous.cubicTo(w*0.5, midY - 20, w*0.55, midY + 55, w*0.6, midY + 45);
    pathDisadvantageous.quadraticBezierTo(w*0.8, midY, w, midY);
    final pathAdvantageous = Path();
    pathAdvantageous.moveTo(0, midY);
    pathAdvantageous.cubicTo(w*0.2, midY + 15, w*0.25, midY + 10, w*0.3, midY);
    pathAdvantageous.cubicTo(w*0.5, midY - 5, w*0.55, midY + 25, w*0.6, midY + 15);
    pathAdvantageous.quadraticBezierTo(w*0.8, midY, w, midY);
    canvas.drawPath(pathAdvantageous, Paint()..color = Colors.blue.withOpacity(0.6)..style = PaintingStyle.stroke..strokeWidth = 2);
    canvas.drawPath(pathDisadvantageous, Paint()..color = Colors.redAccent..style = PaintingStyle.stroke..strokeWidth = 2.5);
  }
  @override
  bool shouldRepaint(old) => false;
}

class ThetaStackCard extends StatelessWidget {
  const ThetaStackCard({super.key});
  @override
  Widget build(BuildContext context) {
    return _GlassCard(
      padding: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: const [
              Text("Theta Stack", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
              Text("4-8Hz", style: TextStyle(fontSize: 10, color: Colors.deepOrange)),
            ],
          ),
          const SizedBox(height: 4),
          Expanded(child: CustomPaint(size: Size.infinite, painter: ThetaStackPainter())),
          const SizedBox(height: 4),
          Row(
            children: const [
              Expanded(child: Text("Stim Onset", style: TextStyle(fontSize: 8, color: Colors.grey))),
              Text("800ms", style: TextStyle(fontSize: 8, color: Colors.grey)),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.indigo.withOpacity(0.05),
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Text("Theta波在腹内侧前额叶皮层（Fz）的能量较高，特别是在风险评估和反馈处理阶段，表明情绪调节过程活跃。整体Theta波能量分布符合IGT任务的典型模式。", style: TextStyle(fontSize: 10, color: Colors.black87, height: 1.4)),
          ),
        ],
      ),
    );
  }
}

class ThetaStackPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final int trialCount = 12;
    final double stripHeight = size.height / trialCount;
    final random = Random(42);
    for (int t = 0; t < trialCount; t++) {
      double topY = t * stripHeight;
      double hotspotX = 0.4 + (random.nextDouble() * 0.2 - 0.1);
      bool isDisadvantageous = random.nextBool();
      List<Color> colors;
      List<double> stops;
      if (isDisadvantageous) {
        colors = [Colors.blue.shade900, Colors.green, Colors.yellow, Colors.red, Colors.blue.shade900];
        stops = [0.0, hotspotX - 0.15, hotspotX, hotspotX + 0.15, 1.0];
      } else {
        colors = [Colors.blue.shade900, Colors.teal, Colors.green, Colors.teal, Colors.blue.shade900];
        stops = [0.0, hotspotX - 0.1, hotspotX, hotspotX + 0.1, 1.0];
      }
      final shader = ui.Gradient.linear(Offset(0, topY), Offset(w, topY), colors, stops);
      final paint = Paint()..shader = shader;
      canvas.drawRect(Rect.fromLTWH(0, topY, w, stripHeight - 2), paint);
    }
    canvas.drawLine(Offset(0, 0), Offset(0, size.height), Paint()..color = Colors.black..strokeWidth=2);
  }
  @override
  bool shouldRepaint(old) => false;
}

class RiskLearningCurve extends StatelessWidget {
  const RiskLearningCurve({super.key});
  @override
  Widget build(BuildContext context) {
    return CustomPaint(size: Size.infinite, painter: RiskLearningCurvePainter());
  }
}

class RiskLearningCurvePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final padding = 40.0;
    final chartWidth = w - padding * 2;
    final chartHeight = h - padding * 2;

    final blocks = ['Block 1\n(1-20)', 'Block 2\n(21-40)', 'Block 3\n(41-60)', 'Block 4\n(61-80)', 'Block 5\n(81-100)'];
    final blockScores = [0.0, -4.0, 2.0, 6.0, 8.0];
    final color = const Color(0xFF8e44ad);

    final minScore = -6.0;
    final maxScore = 10.0;
    final scoreRange = maxScore - minScore;

    for (double value = -6.0; value <= 10.0; value += 2.0) {
      final y = padding + chartHeight - (value - minScore) / scoreRange * chartHeight;
      _drawDashedLine(canvas, Offset(padding, y), Offset(w - padding, y), Colors.black12);
      TextPainter(
        text: TextSpan(text: '${value.toInt()}', style: const TextStyle(fontSize: 8, color: Colors.grey)),
        textDirection: TextDirection.ltr,
      )..layout()..paint(canvas, Offset(padding - 25, y - 4));
    }

    for (int i = 0; i < blocks.length; i++) {
      final x = padding + i / (blocks.length - 1) * chartWidth;
      TextPainter(
        text: TextSpan(text: blocks[i], style: const TextStyle(fontSize: 8, color: Colors.grey)),
        textDirection: TextDirection.ltr,
      )..layout()..paint(canvas, Offset(x - 20, h - padding + 5));
    }

    final zeroY = padding + chartHeight - (0.0 - minScore) / scoreRange * chartHeight;
    canvas.drawLine(Offset(padding, zeroY), Offset(w - padding, zeroY), Paint()..color = Colors.grey..strokeWidth = 1);

    final points = <Offset>[];
    for (int i = 0; i < blockScores.length; i++) {
      final x = padding + i / (blockScores.length - 1) * chartWidth;
      final y = padding + chartHeight - (blockScores[i] - minScore) / scoreRange * chartHeight;
      points.add(Offset(x, y));
    }

    final path = Path();
    path.moveTo(points.first.dx, points.first.dy);

    for (int i = 1; i < points.length; i++) {
      final p0 = i > 1 ? points[i - 2] : points[i - 1];
      final p1 = points[i - 1];
      final p2 = points[i];
      final p3 = i < points.length - 1 ? points[i + 1] : points[i];

      final cp1 = Offset(
        p1.dx + (p2.dx - p0.dx) / 6.0,
        p1.dy + (p2.dy - p0.dy) / 6.0,
      );
      final cp2 = Offset(
        p2.dx - (p3.dx - p1.dx) / 6.0,
        p2.dy - (p3.dy - p1.dy) / 6.0,
      );

      path.cubicTo(cp1.dx, cp1.dy, cp2.dx, cp2.dy, p2.dx, p2.dy);
    }

    final areaPath = Path.from(path);
    areaPath.lineTo(points.last.dx, zeroY);
    areaPath.lineTo(points.first.dx, zeroY);
    areaPath.close();
    canvas.drawPath(areaPath, Paint()..color = color.withOpacity(0.3)..style = PaintingStyle.fill);

    canvas.drawPath(path, Paint()..color = color..style = PaintingStyle.stroke..strokeWidth = 3);

    for (final point in points) {
      canvas.drawCircle(point, 6, Paint()..color = color);
    }
  }

  void _drawDashedLine(Canvas canvas, Offset p1, Offset p2, Color color) {
    final p = Paint()..color = color..strokeWidth = 1;
    double dashWidth = 4, dashSpace = 4, distance = 0;
    final direction = p2 - p1;
    final totalDistance = direction.distance;
    if (totalDistance == 0) return;
    final normalizedDirection = direction / totalDistance;

    while (distance < totalDistance) {
      final start = p1 + normalizedDirection * distance;
      final end = p1 + normalizedDirection * (distance + dashWidth);
      if ((end - p1).distance <= totalDistance) {
        canvas.drawLine(start, end, p);
      } else {
        final remainingDistance = totalDistance - distance;
        final adjustedEnd = p1 + normalizedDirection * (distance + remainingDistance);
        canvas.drawLine(start, adjustedEnd, p);
        break;
      }
      distance += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(old) => false;
}

class DecisionTraceAndFeedback extends StatelessWidget {
  const DecisionTraceAndFeedback({super.key});
  @override
  Widget build(BuildContext context) {
    return CustomPaint(size: Size.infinite, painter: DecisionTraceAndFeedbackPainter());
  }
}

class DecisionTraceAndFeedbackPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final padding = 40.0;
    final leftPadding = 100.0;
    final chartWidth = w - leftPadding - padding;
    final chartHeight = h - padding * 2;

    final decks = ['Deck D (Good)', 'Deck C (Good)', 'Deck B (Bad)', 'Deck A (Bad)'];
    final deckYIndex = {'A': 3, 'B': 2, 'C': 1, 'D': 0};
    final random = Random(42);

    for (int i = 0; i < decks.length; i++) {
      final y = padding + i / (decks.length - 1) * chartHeight;
      _drawDashedLine(canvas, Offset(leftPadding, y), Offset(w - padding, y), Colors.black12);
      TextPainter(
        text: TextSpan(text: decks[i], style: const TextStyle(fontSize: 8, color: Colors.grey, fontWeight: FontWeight.bold)),
        textDirection: TextDirection.ltr,
      )..layout()..paint(canvas, Offset(padding, y - 4));
    }

    for (int i = 0; i <= 100; i += 20) {
      final x = leftPadding + i / 100 * chartWidth;
      TextPainter(
        text: TextSpan(text: '$i', style: const TextStyle(fontSize: 8, color: Colors.grey)),
        textDirection: TextDirection.ltr,
      )..layout()..paint(canvas, Offset(x - 5, h - padding + 5));
    }

    for (int trial = 1; trial <= 100; trial++) {
      String deck;
      bool isLoss = false;
      int amount = 50;

      if (trial <= 20) {
        deck = ['A', 'B', 'C', 'D'][random.nextInt(4)];
      } else if (trial <= 40) {
        deck = random.nextDouble() > 0.6 ? ['A', 'B'][random.nextInt(2)] : ['C', 'D'][random.nextInt(2)];
      } else {
        deck = random.nextDouble() > 0.8 ? ['A', 'B'][random.nextInt(2)] : ['C', 'D'][random.nextInt(2)];
      }

      if ((deck == 'A' || deck == 'B') && random.nextDouble() > 0.6) {
        isLoss = true;
        amount = -250;
      }
      if ((deck == 'C' || deck == 'D') && random.nextDouble() > 0.8) {
        isLoss = true;
        amount = -50;
      }

      final x = leftPadding + trial / 100 * chartWidth;
      final y = padding + deckYIndex[deck]! / 3 * chartHeight;
      final color = isLoss ? const Color(0xFFe74c3c) : const Color(0xFF27ae60);
      final size = isLoss ? 12.0 : 8.0;

      canvas.drawCircle(Offset(x, y), size / 2, Paint()..color = color);
      if (isLoss) {
        canvas.drawCircle(Offset(x, y), size / 2 + 2, Paint()..color = color.withOpacity(0.3)..style = PaintingStyle.stroke..strokeWidth = 2);
      }
    }
  }

  void _drawDashedLine(Canvas canvas, Offset p1, Offset p2, Color color) {
    final p = Paint()..color = color..strokeWidth = 1;
    double dashWidth = 4, dashSpace = 4, distance = 0;
    final direction = p2 - p1;
    final totalDistance = direction.distance;
    if (totalDistance == 0) return;
    final normalizedDirection = direction / totalDistance;

    while (distance < totalDistance) {
      final start = p1 + normalizedDirection * distance;
      final end = p1 + normalizedDirection * (distance + dashWidth);
      if ((end - p1).distance <= totalDistance) {
        canvas.drawLine(start, end, p);
      } else {
        final remainingDistance = totalDistance - distance;
        final adjustedEnd = p1 + normalizedDirection * (distance + remainingDistance);
        canvas.drawLine(start, adjustedEnd, p);
        break;
      }
      distance += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(old) => false;
}

class _GlassCard extends StatelessWidget {
  final Widget child;
  final double padding;
  const _GlassCard({required this.child, required this.padding});
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8, offset: const Offset(0, 2)),
        ],
      ),
      padding: EdgeInsets.all(padding),
      child: child,
    );
  }
}
