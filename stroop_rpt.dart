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
      home: const iPadStroopUltraDashboard(),
    );
  }
}

// 用于嵌入组合报告的游戏报告内容组件
class StroopReportContent extends StatelessWidget {
  final Map<String, dynamic>? gameData;

  const StroopReportContent({super.key, this.gameData});

  @override
  Widget build(BuildContext context) {
    // 从gameData中获取游戏结果数据
    int totalTime = gameData?['totalTime'] ?? 0;
    int correctCount = gameData?['correctCount'] ?? 0;
    int errorCount = gameData?['errorCount'] ?? 0;
    double avgReactionTime = gameData?['avgReactionTime'] ?? 0;
    const int flexLeft = 28;
    const int flexMid = 38;
    const int flexRight = 34;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 标题行
        Row(
          children: [
            const Icon(Icons.psychology, color: Colors.indigo, size: 28),
            const SizedBox(width: 8),
            const Text("Stroop评估报告", style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
            Container(margin: const EdgeInsets.symmetric(horizontal: 12), width: 1, height: 16, color: Colors.grey.shade400),
            Expanded(
              child: Text(
                "${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2, '0')}-${DateTime.now().day.toString().padLeft(2, '0')}",
                style: const TextStyle(fontSize: 14, color: Colors.black54),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // 核心标题对齐行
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

        // 主要内容区
        const Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 左列：综合评价
            Expanded(
              flex: flexLeft,
              child: Column(
                children: [
                  Expanded(child: CognitiveScoreCard()),
                  SizedBox(height: 16),
                  Expanded(child: AIReportCard()),
                ],
              ),
            ),
            SizedBox(width: 16),

            // 中列：行为学
            Expanded(
              flex: flexMid,
              child: BehavioralTimeSeriesColumn(),
            ),
            SizedBox(width: 16),

            // 右列：脑生理
            Expanded(
              flex: flexRight,
              child: Column(
                children: [
                  Expanded(flex: 4, child: ERPOverlayCard()),
                  SizedBox(height: 16),
                  Expanded(flex: 6, child: ThetaStackCard()),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class iPadStroopUltraDashboard extends StatelessWidget {
  final bool isInComboMode;
  const iPadStroopUltraDashboard({super.key, this.isInComboMode = false});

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
                    const Text("Stroop评估报告", style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
                    Container(margin: const EdgeInsets.symmetric(horizontal: 12), width: 1, height: 16, color: Colors.grey.shade400),
                    // 使用 Expanded 让日期占据剩余空间，防止溢出
                    Expanded(
                      child: Text(
                        "${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2, '0')}-${DateTime.now().day.toString().padLeft(2, '0')} ${DateTime.now().hour.toString().padLeft(2, '0')}:${DateTime.now().minute.toString().padLeft(2, '0')}:${DateTime.now().second.toString().padLeft(2, '0')} Test Session #004",
                        style: const TextStyle(fontSize: 14, color: Colors.black54),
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
            labels: ["抑制控制", "冲突监测", "神经过载", "处理速度", "反应准确"],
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
                    "诊断摘要：\n本次 Stroop 测试显示您的【抑制控制能力】处于人群前 5% 水平。在前额叶皮层并未检测到显著的疲劳信号。",
                    style: TextStyle(fontSize: 12, height: 1.5, color: Colors.black87, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    "异常标记：\n虽然整体表现优异，但在第 20-30 题的高频干扰阶段，Fpz 导联的 Theta 波出现短暂能量跌落，提示瞬时注意力波动，但您随后通过增强 N450 冲突监测电位成功进行了代偿。",
                    style: TextStyle(fontSize: 11, height: 1.4, color: Colors.black54),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: Colors.indigo.withOpacity(0.05), borderRadius: BorderRadius.circular(8)),
                    child: const Text("建议方案：增加双任务范式（Dual-task）训练以提升抗干扰稳定性。", style: TextStyle(fontSize: 11, color: Colors.indigo)),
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
        Expanded(child: _TimeSeriesCard(title: "全程反应时动态轨迹", subtitle: "Real-time RT Trace", child: RealTimeRTTrace(), comment: "不一致条件（红色）的反应时普遍高于一致条件（蓝色），符合Stroop效应的典型表现。在第21-25题阶段，不一致条件的反应时显著升高，表明认知冲突处理负荷增加。整体轨迹显示反应时逐渐趋于稳定，反映出认知适应能力的提升。")),
        SizedBox(height: 12),
        Expanded(child: _TimeSeriesCard(title: "认知控制稳定性：干扰量 vs 准确率", subtitle: "Interference vs Accuracy", child: InterferenceVsAccuracy(), comment: "准确率（绿色柱状图）整体维持在较高水平，波动较小，显示出良好的认知控制稳定性。Stroop干扰量（橙色折线）与准确率呈负相关，当干扰量增加时准确率略有下降，但仍保持在可接受范围内。")),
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
            child: const Text("脑电地形图显示前额叶皮层（Fp1、F3）激活较强，特别是在N450成分上，表明抑制控制过程活跃。顶叶和枕叶区域激活适中，整体脑电分布符合认知任务的正常模式。", style: TextStyle(fontSize: 10, color: Colors.black87, height: 1.4)),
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
    final incongruentPoints = <Offset>[];
    final congruentPoints = <Offset>[];
    
    for (int i = 0; i <= trialCount; i++) {
      final x = padding + i / trialCount * chartWidth;
      
      // 不一致条件（红色）：反应时较长
      double incongruentRT = 650 + random.nextDouble() * 150 + (i > 20 && i < 26 ? 100 : 0);
      final incongruentY = padding + chartHeight - (incongruentRT - 300) / 600 * chartHeight;
      incongruentPoints.add(Offset(x, incongruentY));
      
      // 一致条件（蓝色）：反应时较短
      double congruentRT = 450 + random.nextDouble() * 100;
      final congruentY = padding + chartHeight - (congruentRT - 300) / 600 * chartHeight;
      congruentPoints.add(Offset(x, congruentY));
    }
    
    // 绘制不一致条件的线（红色）
    final incongruentPath = Path();
    incongruentPath.moveTo(incongruentPoints[0].dx, incongruentPoints[0].dy);
    for (int i = 1; i < incongruentPoints.length; i++) {
      incongruentPath.lineTo(incongruentPoints[i].dx, incongruentPoints[i].dy);
    }
    canvas.drawPath(incongruentPath, Paint()..color = Colors.red..style = PaintingStyle.stroke..strokeWidth = 2);
    
    // 绘制一致条件的线（蓝色）
    final congruentPath = Path();
    congruentPath.moveTo(congruentPoints[0].dx, congruentPoints[0].dy);
    for (int i = 1; i < congruentPoints.length; i++) {
      congruentPath.lineTo(congruentPoints[i].dx, congruentPoints[i].dy);
    }
    canvas.drawPath(congruentPath, Paint()..color = Colors.blue..style = PaintingStyle.stroke..strokeWidth = 2);
    
    // 绘制数据点
    for (final point in incongruentPoints) {
      canvas.drawCircle(point, 2, Paint()..color = Colors.red);
    }
    for (final point in congruentPoints) {
      canvas.drawCircle(point, 2, Paint()..color = Colors.blue);
    }
    
    // 绘制图例（移动到底部）
    final legendY = h - padding + 30;
    final legendX = padding + chartWidth / 2 - 60;
    
    // 不一致图例
    canvas.drawCircle(Offset(legendX, legendY), 4, Paint()..color = Colors.red);
    TextPainter(
      text: const TextSpan(text: '不一致 (Incongruent)', style: TextStyle(fontSize: 8, color: Colors.black)),
      textDirection: TextDirection.ltr,
    )..layout()..paint(canvas, Offset(legendX + 10, legendY - 4));
    
    // 一致图例
    canvas.drawCircle(Offset(legendX + 130, legendY), 4, Paint()..color = Colors.blue);
    TextPainter(
      text: const TextSpan(text: '一致 (Congruent)', style: TextStyle(fontSize: 8, color: Colors.black)),
      textDirection: TextDirection.ltr,
    )..layout()..paint(canvas, Offset(legendX + 140, legendY - 4));
    
    // 绘制平均值（移动到底部）
    final incongruentAvg = 738;
    final congruentAvg = 596;
    TextPainter(
      text: TextSpan(text: '738', style: const TextStyle(fontSize: 8, color: Colors.black)),
      textDirection: TextDirection.ltr,
    )..layout()..paint(canvas, Offset(legendX + 100, legendY - 4));
    TextPainter(
      text: TextSpan(text: '596', style: const TextStyle(fontSize: 8, color: Colors.black)),
      textDirection: TextDirection.ltr,
    )..layout()..paint(canvas, Offset(legendX + 230, legendY - 4));
    
    // 移除标题
    // TextPainter(
    //   text: const TextSpan(text: '36', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.black)),
    //   textDirection: TextDirection.ltr,
    // )..layout()..paint(canvas, Offset(legendX - 20, legendY - 6));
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
    
    // 绘制纵坐标刻度（右侧：干扰量ms）
    final interferenceValues = [0, 50, 100, 150, 200, 250, 300];
    for (final value in interferenceValues) {
      final y = padding + chartHeight - (value / 300) * chartHeight;
      TextPainter(
        text: TextSpan(text: '$value', style: const TextStyle(fontSize: 8, color: Colors.grey)),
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
    
    // 生成干扰量数据（折线图）
    final interferencePoints = <Offset>[];
    for (int i = 0; i < trialCount; i++) {
      final x = padding + i / (trialCount - 1) * chartWidth;
      // 干扰量在100-200ms之间波动
      final interference = 120 + random.nextDouble() * 80 + (i > 20 && i < 25 ? 50 : 0);
      final y = padding + chartHeight - (interference / 300) * chartHeight;
      interferencePoints.add(Offset(x, y));
    }
    
    // 绘制干扰量折线
    final interferencePath = Path();
    interferencePath.moveTo(interferencePoints[0].dx, interferencePoints[0].dy);
    for (int i = 1; i < interferencePoints.length; i++) {
      interferencePath.lineTo(interferencePoints[i].dx, interferencePoints[i].dy);
    }
    canvas.drawPath(interferencePath, Paint()..color = Colors.orange..style = PaintingStyle.stroke..strokeWidth = 2);
    
    // 绘制干扰量数据点（圆点）
    for (final point in interferencePoints) {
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
    
    // 干扰量图例
    canvas.drawCircle(Offset(legendX + 140, legendY), 4, Paint()..color = Colors.orange);
    TextPainter(
      text: const TextSpan(text: 'Stroop干扰量 (interference)', style: TextStyle(fontSize: 8, color: Colors.black)),
      textDirection: TextDirection.ltr,
    )..layout()..paint(canvas, Offset(legendX + 150, legendY - 4));
    
    // 绘制右侧纵坐标标题
    TextPainter(
      text: const TextSpan(text: '干扰量 (ms)', style: TextStyle(fontSize: 8, color: Colors.grey)),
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
              Text("N450", style: TextStyle(fontSize: 8, fontWeight: FontWeight.bold, color: Colors.redAccent)),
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
            child: const Text("ERP波形显示清晰的N200和N450成分，其中N450波幅较大，表明冲突监测和抑制控制过程正常激活。波形形态规则，无明显异常，符合认知任务的典型ERP特征。", style: TextStyle(fontSize: 10, color: Colors.black87, height: 1.4)),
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
      path.cubicTo(w*0.2, midY + 40 + noise(), w*0.25, midY + 35 + noise(), w*0.3, midY + noise());
      path.cubicTo(w*0.5, midY - 20 + noise(), w*0.55, midY + 60 + noise(), w*0.6, midY + 50 + noise());
      path.quadraticBezierTo(w*0.8, midY + noise(), w, midY);
      canvas.drawPath(path, singleTrialPaint);
    }
    final pathInc = Path();
    pathInc.moveTo(0, midY);
    pathInc.cubicTo(w*0.2, midY + 40, w*0.25, midY + 35, w*0.3, midY);
    pathInc.cubicTo(w*0.5, midY - 20, w*0.55, midY + 65, w*0.6, midY + 55);
    pathInc.quadraticBezierTo(w*0.8, midY, w, midY);
    final pathCon = Path();
    pathCon.moveTo(0, midY);
    pathCon.cubicTo(w*0.2, midY + 20, w*0.25, midY + 15, w*0.3, midY);
    pathCon.cubicTo(w*0.5, midY - 10, w*0.55, midY + 10, w*0.6, midY + 5);
    pathCon.quadraticBezierTo(w*0.8, midY, w, midY);
    canvas.drawPath(pathCon, Paint()..color = Colors.blue.withOpacity(0.6)..style = PaintingStyle.stroke..strokeWidth = 2);
    canvas.drawPath(pathInc, Paint()..color = Colors.redAccent..style = PaintingStyle.stroke..strokeWidth = 2.5);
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
            child: const Text("Theta波在刺激呈现后400-600ms期间出现明显增强，特别是在冲突条件下，表明前额叶皮层的认知控制功能正常发挥。Theta波分布均匀，无异常激活模式。", style: TextStyle(fontSize: 10, color: Colors.black87, height: 1.4)),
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
      bool isConflict = random.nextBool();
      List<Color> colors;
      List<double> stops;
      if (isConflict) {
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

// =============================================================================
// 通用组件
// =============================================================================

class _GlassCard extends StatelessWidget {
  final Widget child;
  final double padding;
  const _GlassCard({required this.child, this.padding = 0});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(padding),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))],
        border: Border.all(color: Colors.black.withOpacity(0.03)),
      ),
      child: child,
    );
  }
}

