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
      home: const iPadNBackUltraDashboard(),
    );
  }
}

class iPadNBackUltraDashboard extends StatelessWidget {
  const iPadNBackUltraDashboard({super.key});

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
                    const Text("N-Back评估报告", style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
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
            labels: ["工作记忆", "注意控制", "信息更新", "处理速度", "反应准确"],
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
                    "诊断摘要：\n本次 N-Back 测试显示您的【工作记忆容量】处于人群前 5% 水平。在前额叶皮层并未检测到显著的疲劳信号。",
                    style: TextStyle(fontSize: 12, height: 1.5, color: Colors.black87, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    "异常标记：\n虽然整体表现优异，但在第 20-30 个试次的高频记忆负荷阶段，Fpz 导联的 Theta 波出现短暂能量跌落，提示瞬时注意力波动，但您随后通过增强前额叶激活成功进行了代偿。",
                    style: TextStyle(fontSize: 11, height: 1.4, color: Colors.black54),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: Colors.indigo.withOpacity(0.05), borderRadius: BorderRadius.circular(8)),
                    child: const Text("建议方案：增加递增负荷的 N-Back 训练以提升工作记忆容量和稳定性。", style: TextStyle(fontSize: 11, color: Colors.indigo)),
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
        Expanded(child: _TimeSeriesCard(
          title: "任务表现维持度", 
          subtitle: "Accuracy Trajectory", 
          child: TaskPerformanceMaintenanceChart(), 
          comment: "此图反映“认知耐力”。在低负荷(1-back)下，准确率保持在95%以上的天花板水平。在高负荷(3-back)下，从Block 4开始，准确率出现显著下滑，表明认知资源耗竭，无法维持高强度的信息刷新。"
        )),
        SizedBox(height: 12),
        Expanded(child: _TimeSeriesCard(
          title: "认知处理效率", 
          subtitle: "Correct Reaction Time Trend", 
          child: CognitiveProcessingEfficiencyChart(), 
          comment: "此图仅包含“做对试次”的反应时。注意3-back(红线)的走势：虽然准确率在下降，但反应时却呈现先慢后快的异常趋势。这通常提示被试在后期放弃了“谨慎思考”，转为冲动反应（牺牲准确率换取速度），或者是彻底的认知疲劳导致无法进行深层加工。"
        )),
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
    final targetPoints = <Offset>[];
    final nonTargetPoints = <Offset>[];
    
    for (int i = 0; i <= trialCount; i++) {
      final x = padding + i / trialCount * chartWidth;
      
      // 目标刺激（红色）：反应时较长
      double targetRT = 650 + random.nextDouble() * 150 + (i > 20 && i < 26 ? 100 : 0);
      final targetY = padding + chartHeight - (targetRT - 300) / 600 * chartHeight;
      targetPoints.add(Offset(x, targetY));
      
      // 非目标刺激（蓝色）：反应时较短
      double nonTargetRT = 450 + random.nextDouble() * 100;
      final nonTargetY = padding + chartHeight - (nonTargetRT - 300) / 600 * chartHeight;
      nonTargetPoints.add(Offset(x, nonTargetY));
    }
    
    // 绘制目标刺激的线（红色）
    final targetPath = Path();
    targetPath.moveTo(targetPoints[0].dx, targetPoints[0].dy);
    for (int i = 1; i < targetPoints.length; i++) {
      targetPath.lineTo(targetPoints[i].dx, targetPoints[i].dy);
    }
    canvas.drawPath(targetPath, Paint()..color = Colors.red..style = PaintingStyle.stroke..strokeWidth = 2);
    
    // 绘制非目标刺激的线（蓝色）
    final nonTargetPath = Path();
    nonTargetPath.moveTo(nonTargetPoints[0].dx, nonTargetPoints[0].dy);
    for (int i = 1; i < nonTargetPoints.length; i++) {
      nonTargetPath.lineTo(nonTargetPoints[i].dx, nonTargetPoints[i].dy);
    }
    canvas.drawPath(nonTargetPath, Paint()..color = Colors.blue..style = PaintingStyle.stroke..strokeWidth = 2);
    
    // 绘制数据点
    for (final point in targetPoints) {
      canvas.drawCircle(point, 2, Paint()..color = Colors.red);
    }
    for (final point in nonTargetPoints) {
      canvas.drawCircle(point, 2, Paint()..color = Colors.blue);
    }
    
    // 绘制图例（移动到底部）
    final legendY = h - padding + 30;
    final legendX = padding + chartWidth / 2 - 60;
    
    // 目标刺激图例
    canvas.drawCircle(Offset(legendX, legendY), 4, Paint()..color = Colors.red);
    TextPainter(
      text: const TextSpan(text: '目标刺激 (Target)', style: TextStyle(fontSize: 8, color: Colors.black)),
      textDirection: TextDirection.ltr,
    )..layout()..paint(canvas, Offset(legendX + 10, legendY - 4));
    
    // 非目标刺激图例
    canvas.drawCircle(Offset(legendX + 130, legendY), 4, Paint()..color = Colors.blue);
    TextPainter(
      text: const TextSpan(text: '非目标刺激 (Non-Target)', style: TextStyle(fontSize: 8, color: Colors.black)),
      textDirection: TextDirection.ltr,
    )..layout()..paint(canvas, Offset(legendX + 140, legendY - 4));
    
    // 绘制平均值（移动到底部）
    final targetAvg = 738;
    final nonTargetAvg = 596;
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
    
    // 绘制纵坐标刻度（左侧：准确率%）
    final accuracyValues = [0, 20, 40, 60, 80, 100];
    for (final value in accuracyValues) {
      final y = padding + chartHeight - (value / 100) * chartHeight;
      // 移除横线绘制
      TextPainter(
        text: TextSpan(text: '$value%', style: const TextStyle(fontSize: 8, color: Colors.grey)),
        textDirection: TextDirection.ltr,
      )..layout()..paint(canvas, Offset(padding - 35, y - 4));
    }
    
    // 绘制纵坐标刻度（右侧：记忆负荷）
    final memoryLoadValues = [0, 0.5, 1.0, 1.5, 2.0, 2.5, 3.0];
    for (final value in memoryLoadValues) {
      final y = padding + chartHeight - (value / 3.0) * chartHeight;
      TextPainter(
        text: TextSpan(text: '${value.toInt()}', style: const TextStyle(fontSize: 8, color: Colors.grey)),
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
    
    // 生成准确率数据（柱状图）
    final random = Random(42);
    final barWidth = chartWidth / trialCount;
    for (int i = 0; i < trialCount; i++) {
      final x = padding + i * barWidth;
      // 准确率保持在较高水平
      final accuracy = 85 + random.nextDouble() * 15;
      final barHeight = (accuracy / 100) * chartHeight;
      final rect = Rect.fromLTWH(x, padding + chartHeight - barHeight, barWidth - 1, barHeight);
      canvas.drawRect(rect, Paint()..color = Colors.green.withOpacity(0.4));
    }
    
    // 生成记忆负荷数据（折线图）
    final memoryLoadPoints = <Offset>[];
    for (int i = 0; i < trialCount; i++) {
      final x = padding + i / (trialCount - 1) * chartWidth;
      // 记忆负荷在1-2之间波动
      final memoryLoad = 1.0 + random.nextDouble() * 1.0 + (i > 20 && i < 25 ? 0.5 : 0);
      final y = padding + chartHeight - (memoryLoad / 3.0) * chartHeight;
      memoryLoadPoints.add(Offset(x, y));
    }
    
    // 绘制记忆负荷折线
    final memoryLoadPath = Path();
    memoryLoadPath.moveTo(memoryLoadPoints[0].dx, memoryLoadPoints[0].dy);
    for (int i = 1; i < memoryLoadPoints.length; i++) {
      memoryLoadPath.lineTo(memoryLoadPoints[i].dx, memoryLoadPoints[i].dy);
    }
    canvas.drawPath(memoryLoadPath, Paint()..color = Colors.orange..style = PaintingStyle.stroke..strokeWidth = 2);
    
    // 绘制记忆负荷数据点（圆点）
    for (final point in memoryLoadPoints) {
      canvas.drawCircle(point, 2, Paint()..color = Colors.orange);
    }
    
    // 绘制图例（移动到底部）
    final legendY = h - padding + 30;
    final legendX = padding + chartWidth / 2 - 100;
    
    // 准确率图例
    canvas.drawRect(Rect.fromLTWH(legendX, legendY - 4, 12, 8), Paint()..color = Colors.green.withOpacity(0.4));
    TextPainter(
      text: const TextSpan(text: '准确率 (Accuracy)', style: TextStyle(fontSize: 8, color: Colors.black)),
      textDirection: TextDirection.ltr,
    )..layout()..paint(canvas, Offset(legendX + 16, legendY - 4));
    
    // 记忆负荷图例
    canvas.drawCircle(Offset(legendX + 140, legendY), 4, Paint()..color = Colors.orange);
    TextPainter(
      text: const TextSpan(text: '记忆负荷 (Memory Load)', style: TextStyle(fontSize: 8, color: Colors.black)),
      textDirection: TextDirection.ltr,
    )..layout()..paint(canvas, Offset(legendX + 150, legendY - 4));
    
    // 绘制右侧纵坐标标题
    TextPainter(
      text: const TextSpan(text: '记忆负荷', style: TextStyle(fontSize: 8, color: Colors.grey)),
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
            child: const Text("ERP波形显示清晰的N200和P300成分，其中P300波幅较大，表明工作记忆更新过程正常激活。波形形态规则，无明显异常，符合认知任务的典型ERP特征。", style: TextStyle(fontSize: 10, color: Colors.black87, height: 1.4)),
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
      path.cubicTo(w*0.2, midY + 30 + noise(), w*0.25, midY + 25 + noise(), w*0.3, midY + noise());
      path.cubicTo(w*0.5, midY - 15 + noise(), w*0.55, midY + 45 + noise(), w*0.6, midY + 35 + noise());
      path.quadraticBezierTo(w*0.8, midY + noise(), w, midY);
      canvas.drawPath(path, singleTrialPaint);
    }
    final pathTarget = Path();
    pathTarget.moveTo(0, midY);
    pathTarget.cubicTo(w*0.2, midY + 30, w*0.25, midY + 25, w*0.3, midY);
    pathTarget.cubicTo(w*0.5, midY - 15, w*0.55, midY + 50, w*0.6, midY + 40);
    pathTarget.quadraticBezierTo(w*0.8, midY, w, midY);
    final pathNonTarget = Path();
    pathNonTarget.moveTo(0, midY);
    pathNonTarget.cubicTo(w*0.2, midY + 15, w*0.25, midY + 10, w*0.3, midY);
    pathNonTarget.cubicTo(w*0.5, midY - 5, w*0.55, midY + 15, w*0.6, midY + 10);
    pathNonTarget.quadraticBezierTo(w*0.8, midY, w, midY);
    canvas.drawPath(pathNonTarget, Paint()..color = Colors.blue.withOpacity(0.6)..style = PaintingStyle.stroke..strokeWidth = 2);
    canvas.drawPath(pathTarget, Paint()..color = Colors.redAccent..style = PaintingStyle.stroke..strokeWidth = 2.5);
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
            child: const Text("Theta波在额叶区域（Fp1、F3）的能量较高，特别是在工作记忆编码和提取阶段，表明前额叶皮层参与了记忆加工过程。整体Theta波能量分布符合N-Back任务的典型模式。", style: TextStyle(fontSize: 10, color: Colors.black87, height: 1.4)),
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
      bool isTarget = random.nextBool();
      List<Color> colors;
      List<double> stops;
      if (isTarget) {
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

class TaskPerformanceMaintenanceChart extends StatelessWidget {
  const TaskPerformanceMaintenanceChart({super.key});
  @override
  Widget build(BuildContext context) {
    return CustomPaint(size: Size.infinite, painter: TaskPerformanceMaintenancePainter());
  }
}

class TaskPerformanceMaintenancePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final padding = 40.0;
    final chartWidth = w - padding * 2;
    final chartHeight = h - padding * 2;

    final blocks = ['Block 1', 'Block 2', 'Block 3', 'Block 4', 'Block 5', 'Block 6'];
    final accData = {
      '1back': [98.0, 99.0, 98.0, 99.0, 97.0, 98.0],
      '2back': [90.0, 92.0, 91.0, 88.0, 85.0, 83.0],
      '3back': [75.0, 72.0, 68.0, 55.0, 48.0, 42.0],
    };
    final colors = {
      '1back': const Color(0xFF2ecc71),
      '2back': const Color(0xFFf39c12),
      '3back': const Color(0xFFe74c3c),
    };

    final accuracyValues = [0, 20, 40, 60, 80, 100];
    for (final value in accuracyValues) {
      final y = padding + chartHeight - (value / 100) * chartHeight;
      TextPainter(
        text: TextSpan(text: '$value%', style: const TextStyle(fontSize: 8, color: Colors.grey)),
        textDirection: TextDirection.ltr,
      )..layout()..paint(canvas, Offset(padding - 35, y - 4));
    }

    for (int i = 0; i < blocks.length; i++) {
      final x = padding + i / (blocks.length - 1) * chartWidth;
      TextPainter(
        text: TextSpan(text: blocks[i], style: const TextStyle(fontSize: 8, color: Colors.grey)),
        textDirection: TextDirection.ltr,
      )..layout()..paint(canvas, Offset(x - 20, h - padding + 5));
    }

    _drawLine(canvas, accData['1back']!, colors['1back']!, padding, chartWidth, chartHeight, 1);
    _drawLine(canvas, accData['2back']!, colors['2back']!, padding, chartWidth, chartHeight, 1);
    _drawLine(canvas, accData['3back']!, colors['3back']!, padding, chartWidth, chartHeight, 2.5);

    final legendY = h - padding + 30;
    final legendX = padding + 20;
    canvas.drawCircle(Offset(legendX, legendY), 4, Paint()..color = colors['1back']!);
    TextPainter(
      text: const TextSpan(text: '1-back', style: TextStyle(fontSize: 8, color: Colors.black)),
      textDirection: TextDirection.ltr,
    )..layout()..paint(canvas, Offset(legendX + 10, legendY - 4));
    canvas.drawCircle(Offset(legendX + 60, legendY), 4, Paint()..color = colors['2back']!);
    TextPainter(
      text: const TextSpan(text: '2-back', style: TextStyle(fontSize: 8, color: Colors.black)),
      textDirection: TextDirection.ltr,
    )..layout()..paint(canvas, Offset(legendX + 70, legendY - 4));
    canvas.drawCircle(Offset(legendX + 120, legendY), 4, Paint()..color = colors['3back']!);
    TextPainter(
      text: const TextSpan(text: '3-back', style: TextStyle(fontSize: 8, color: Colors.black)),
      textDirection: TextDirection.ltr,
    )..layout()..paint(canvas, Offset(legendX + 130, legendY - 4));
  }

  void _drawLine(Canvas canvas, List<double> data, Color color, double padding, double chartWidth, double chartHeight, double strokeWidth) {
    final path = Path();
    for (int i = 0; i < data.length; i++) {
      final x = padding + i / (data.length - 1) * chartWidth;
      final y = padding + chartHeight - (data[i] / 100) * chartHeight;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
      canvas.drawCircle(Offset(x, y), 3, Paint()..color = color);
    }
    canvas.drawPath(path, Paint()..color = color..style = PaintingStyle.stroke..strokeWidth = strokeWidth);
  }

  @override
  bool shouldRepaint(old) => false;
}

class CognitiveProcessingEfficiencyChart extends StatelessWidget {
  const CognitiveProcessingEfficiencyChart({super.key});
  @override
  Widget build(BuildContext context) {
    return CustomPaint(size: Size.infinite, painter: CognitiveProcessingEfficiencyPainter());
  }
}

class CognitiveProcessingEfficiencyPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final padding = 40.0;
    final chartWidth = w - padding * 2;
    final chartHeight = h - padding * 2;

    final blocks = ['Block 1', 'Block 2', 'Block 3', 'Block 4', 'Block 5', 'Block 6'];
    final rtData = {
      '1back': [420.0, 415.0, 410.0, 412.0, 415.0, 418.0],
      '2back': [650.0, 630.0, 610.0, 600.0, 595.0, 605.0],
      '3back': [850.0, 880.0, 920.0, 950.0, 910.0, 890.0],
    };
    final colors = {
      '1back': const Color(0xFF2ecc71),
      '2back': const Color(0xFFf39c12),
      '3back': const Color(0xFFe74c3c),
    };

    final rtValues = [300, 400, 500, 600, 700, 800, 900, 1000];
    for (final value in rtValues) {
      final y = padding + chartHeight - (value - 300) / 700 * chartHeight;
      TextPainter(
        text: TextSpan(text: '$value', style: const TextStyle(fontSize: 8, color: Colors.grey)),
        textDirection: TextDirection.ltr,
      )..layout()..paint(canvas, Offset(padding - 35, y - 4));
    }

    for (int i = 0; i < blocks.length; i++) {
      final x = padding + i / (blocks.length - 1) * chartWidth;
      TextPainter(
        text: TextSpan(text: blocks[i], style: const TextStyle(fontSize: 8, color: Colors.grey)),
        textDirection: TextDirection.ltr,
      )..layout()..paint(canvas, Offset(x - 20, h - padding + 5));
    }

    _drawLine(canvas, rtData['1back']!, colors['1back']!, padding, chartWidth, chartHeight, 1);
    _drawLine(canvas, rtData['2back']!, colors['2back']!, padding, chartWidth, chartHeight, 1);
    _drawLine(canvas, rtData['3back']!, colors['3back']!, padding, chartWidth, chartHeight, 2.5);

    final legendY = h - padding + 30;
    final legendX = padding + 20;
    canvas.drawCircle(Offset(legendX, legendY), 4, Paint()..color = colors['1back']!);
    TextPainter(
      text: const TextSpan(text: '1-back', style: TextStyle(fontSize: 8, color: Colors.black)),
      textDirection: TextDirection.ltr,
    )..layout()..paint(canvas, Offset(legendX + 10, legendY - 4));
    canvas.drawCircle(Offset(legendX + 60, legendY), 4, Paint()..color = colors['2back']!);
    TextPainter(
      text: const TextSpan(text: '2-back', style: TextStyle(fontSize: 8, color: Colors.black)),
      textDirection: TextDirection.ltr,
    )..layout()..paint(canvas, Offset(legendX + 70, legendY - 4));
    canvas.drawCircle(Offset(legendX + 120, legendY), 4, Paint()..color = colors['3back']!);
    TextPainter(
      text: const TextSpan(text: '3-back', style: TextStyle(fontSize: 8, color: Colors.black)),
      textDirection: TextDirection.ltr,
    )..layout()..paint(canvas, Offset(legendX + 130, legendY - 4));
  }

  void _drawLine(Canvas canvas, List<double> data, Color color, double padding, double chartWidth, double chartHeight, double strokeWidth) {
    final path = Path();
    for (int i = 0; i < data.length; i++) {
      final x = padding + i / (data.length - 1) * chartWidth;
      final y = padding + chartHeight - (data[i] - 300) / 700 * chartHeight;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
      canvas.drawCircle(Offset(x, y), 3, Paint()..color = color);
    }
    canvas.drawPath(path, Paint()..color = color..style = PaintingStyle.stroke..strokeWidth = strokeWidth);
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
