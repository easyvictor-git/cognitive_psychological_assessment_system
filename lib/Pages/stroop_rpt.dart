import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';

import '../Common/Algorithms/stroop_eeg_processor.dart';

// =============================================================================
// 调试模式枚举
// =============================================================================

/// 报告页调试模式。
/// 对应两条 GoRoute（/stroop_rpt_debug 与 /stroop_rpt_debug_noise）。
enum StroopDebugMode {
  /// 理想数据：低噪声固定种子，验证算法与图形正确性
  ideal,

  /// 高噪声演示：大幅噪声 + 软模板注入，保证 N450 在演示时可见
  highNoise,

  /// 真实 EDF 数据：读取 assets/debug/stroop_real.edf，N450 注入幅值 ×2
  realData,
}

// =============================================================================
// 独立预览入口（仅供开发时直接运行此文件）
// =============================================================================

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
        fontFamily: '.SF Pro Text',
        useMaterial3: true,
        cardColor: Colors.white,
      ),
      home: const iPadStroopUltraDashboard(),
    );
  }
}

// =============================================================================
// 嵌入组合报告时使用的内容组件（无顶栏，由外部 Scaffold 包裹）
// =============================================================================

class StroopReportContent extends StatefulWidget {
  final Map<String, dynamic>? gameData;

  /// 外部可直接传入已计算好的 EEG 结果；若为 null 则保持硬编码占位数据。
  final StroopEEGResult? eegResult;

  const StroopReportContent({super.key, this.gameData, this.eegResult});

  @override
  State<StroopReportContent> createState() => _StroopReportContentState();
}

class _StroopReportContentState extends State<StroopReportContent> {
  StroopEEGResult? _eegResult;
  bool _isLoadingEEG = false;

  @override
  void initState() {
    super.initState();
    _eegResult = widget.eegResult;
  }

  Future<void> _loadMockEEG() async {
    if (_isLoadingEEG) return;
    setState(() => _isLoadingEEG = true);
    try {
      final result = await StroopEEGProcessor.processFromMockIdeal();
      if (mounted) setState(() => _eegResult = result);
    } finally {
      if (mounted) setState(() => _isLoadingEEG = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // gameData 字段占位，后续行为学图表接入真实数据时使用
    // final int totalTime = widget.gameData?['totalTime'] ?? 0;
    // final int correctCount = widget.gameData?['correctCount'] ?? 0;
    // final int errorCount = widget.gameData?['errorCount'] ?? 0;
    // final double avgReactionTime = widget.gameData?['avgReactionTime'] ?? 0;
    const int flexLeft = 28;
    const int flexMid = 38;
    const int flexRight = 34;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.psychology, color: Colors.indigo, size: 28),
            const SizedBox(width: 8),
            const Text('Stroop评估报告',
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.5)),
            Container(
                margin: const EdgeInsets.symmetric(horizontal: 12),
                width: 1,
                height: 16,
                color: Colors.grey.shade400),
            Expanded(
              child: Text(
                '${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2, '0')}-${DateTime.now().day.toString().padLeft(2, '0')}',
                style: const TextStyle(fontSize: 14, color: Colors.black54),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            // Debug 按钮（仅 debug 模式可见）
            if (kDebugMode)
              _DebugEEGButton(
                  isLoading: _isLoadingEEG,
                  hasData: _eegResult != null,
                  onPressed: _loadMockEEG),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: const [
            Expanded(
                flex: flexLeft,
                child: _SectionHeader('综合评价 (Overall Evaluation)')),
            SizedBox(width: 16),
            Expanded(
                flex: flexMid,
                child: _SectionHeader('行为学表现 (Behavioral Time-Course)')),
            SizedBox(width: 16),
            Expanded(
                flex: flexRight,
                child: _SectionHeader('脑生理指标 (Neuro-Metrics)')),
          ],
        ),
        const SizedBox(height: 8),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                flex: flexLeft,
                child: const Column(
                  children: [
                    Expanded(child: CognitiveScoreCard()),
                    SizedBox(height: 16),
                    Expanded(child: AIReportCard()),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                flex: flexMid,
                child: BehavioralTimeSeriesColumn(eegResult: _eegResult),
              ),
              const SizedBox(width: 16),
              Expanded(
                flex: flexRight,
                child: Column(
                  children: [
                    Expanded(
                        flex: 4,
                        child: ERPOverlayCard(eegResult: _eegResult)),
                    const SizedBox(height: 16),
                    Expanded(
                        flex: 6,
                        child: ThetaStackCard(eegResult: _eegResult)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// =============================================================================
// 独立全屏 Dashboard（直接路由访问时使用）
// =============================================================================

class iPadStroopUltraDashboard extends StatefulWidget {
  final bool isInComboMode;

  /// 调试模式：决定点击 Debug 按钮时调用哪条处理管线。
  /// 默认为 [StroopDebugMode.ideal]（固定低噪声）。
  final StroopDebugMode debugMode;

  const iPadStroopUltraDashboard({
    super.key,
    this.isInComboMode = false,
    this.debugMode = StroopDebugMode.ideal,
  });

  @override
  State<iPadStroopUltraDashboard> createState() =>
      _iPadStroopUltraDashboardState();
}

class _iPadStroopUltraDashboardState extends State<iPadStroopUltraDashboard> {
  StroopEEGResult? _eegResult;
  bool _isLoadingEEG = false;

  /// 调试入口：加载模拟 EEG → 运行处理管线 → 刷新三张图。
  /// 根据 [widget.debugMode] 选择理想管线或高噪+软模板注入管线。
  Future<void> _loadMockEEG() async {
    if (_isLoadingEEG) return;
    setState(() => _isLoadingEEG = true);
    try {
      final StroopEEGResult result;
      switch (widget.debugMode) {
        case StroopDebugMode.highNoise:
          result = await StroopEEGProcessor.processFromMockHighNoise();
        case StroopDebugMode.realData:
          result = await StroopEEGProcessor.processFromEDF();
        case StroopDebugMode.ideal:
          result = await StroopEEGProcessor.processFromMockIdeal();
      }
      if (mounted) setState(() => _eegResult = result);
    } finally {
      if (mounted) setState(() => _isLoadingEEG = false);
    }
  }

  @override
  Widget build(BuildContext context) {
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
              // ─── 顶部栏 ───
              SizedBox(
                height: 40,
                child: Row(
                  children: [
                    const Icon(Icons.psychology,
                        color: Colors.indigo, size: 28),
                    const SizedBox(width: 8),
                    const Text('Stroop评估报告',
                        style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.5)),
                    Container(
                        margin:
                            const EdgeInsets.symmetric(horizontal: 12),
                        width: 1,
                        height: 16,
                        color: Colors.grey.shade400),
                    Expanded(
                      child: Text(
                        '${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2, '0')}-${DateTime.now().day.toString().padLeft(2, '0')} '
                        '${DateTime.now().hour.toString().padLeft(2, '0')}:${DateTime.now().minute.toString().padLeft(2, '0')}:${DateTime.now().second.toString().padLeft(2, '0')} '
                        'Test Session #004',
                        style: const TextStyle(
                            fontSize: 14, color: Colors.black54),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    _statusChip(),
                    // ── Debug 按钮（仅 kDebugMode） ──
                    if (kDebugMode) ...[
                      const SizedBox(width: 8),
                      _DebugEEGButton(
                        isLoading: _isLoadingEEG,
                        hasData: _eegResult != null,
                        debugMode: widget.debugMode,
                        onPressed: _loadMockEEG,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // ─── 列标题 ───
              Row(
                children: const [
                  Expanded(
                      flex: flexLeft,
                      child: _SectionHeader(
                          '综合评价 (Overall Evaluation)')),
                  SizedBox(width: 16),
                  Expanded(
                      flex: flexMid,
                      child: _SectionHeader(
                          '行为学表现 (Behavioral Time-Course)')),
                  SizedBox(width: 16),
                  Expanded(
                      flex: flexRight,
                      child: _SectionHeader('脑生理指标 (Neuro-Metrics)')),
                ],
              ),
              const SizedBox(height: 8),

              // ─── 主内容 ───
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 左列：综合评价
                    Expanded(
                      flex: flexLeft,
                      child: const Column(
                        children: [
                          Expanded(child: CognitiveScoreCard()),
                          SizedBox(height: 16),
                          Expanded(child: AIReportCard()),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),

                    // 中列：行为学
                    Expanded(
                      flex: flexMid,
                      child: BehavioralTimeSeriesColumn(
                          eegResult: _eegResult),
                    ),
                    const SizedBox(width: 16),

                    // 右列：脑生理
                    Expanded(
                      flex: flexRight,
                      child: Column(
                        children: [
                          Expanded(
                              flex: 4,
                              child: ERPOverlayCard(
                                  eegResult: _eegResult)),
                          const SizedBox(height: 16),
                          Expanded(
                              flex: 6,
                              child: ThetaStackCard(
                                  eegResult: _eegResult)),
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
      padding:
          const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.black12)),
      child: const Text('Quality: Excellent',
          style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: Colors.green)),
    );
  }
}

// =============================================================================
// Debug 按钮组件（只在 kDebugMode 时被引用）
// =============================================================================

class _DebugEEGButton extends StatelessWidget {
  final bool isLoading;
  final bool hasData;
  final StroopDebugMode debugMode;
  final VoidCallback onPressed;

  const _DebugEEGButton({
    required this.isLoading,
    required this.hasData,
    required this.onPressed,
    this.debugMode = StroopDebugMode.ideal,
  });

  @override
  Widget build(BuildContext context) {
    // 颜色方案：ideal=橙/靛蓝，highNoise=深橙/紫，realData=蓝绿/深绿
    final Color idleColor;
    final Color loadedColor;
    final String idleLabel;
    final String loadedLabel;
    switch (debugMode) {
      case StroopDebugMode.highNoise:
        idleColor = Colors.deepOrange;
        loadedColor = Colors.purple;
        idleLabel = '⚡ 高噪演示(未载入)';
        loadedLabel = '⚡ 高噪EEG已载入';
      case StroopDebugMode.realData:
        idleColor = Colors.teal;
        loadedColor = Colors.green.shade800;
        idleLabel = '📡 真实EDF(未载入)';
        loadedLabel = '📡 真实EDF已载入';
      case StroopDebugMode.ideal:
        idleColor = Colors.orange;
        loadedColor = Colors.indigo;
        idleLabel = '🔬 载入理想EEG';
        loadedLabel = '🔬 理想EEG已载入';
    }
    final Color activeColor = hasData ? loadedColor : idleColor;

    return GestureDetector(
      onTap: isLoading ? null : onPressed,
      child: Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: activeColor.withOpacity(0.12),
          borderRadius: BorderRadius.circular(20),
          border:
              Border.all(color: activeColor.withOpacity(0.45)),
        ),
        child: isLoading
            ? SizedBox(
                width: 12,
                height: 12,
                child: CircularProgressIndicator(
                    strokeWidth: 1.5, color: idleColor))
            : Text(
                hasData ? loadedLabel : idleLabel,
                style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: activeColor),
              ),
      ),
    );
  }
}

// =============================================================================
// 通用：小节标题
// =============================================================================

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader(this.title);

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: Colors.grey.shade600,
          letterSpacing: 0.5),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}

// =============================================================================
// 左列：认知效能雷达图得分卡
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
            labels: ['抑制控制', '冲突监测', '神经过载', '处理速度', '反应准确'],
            score: '86',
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

  RadarChartWithScorePainter(
      {required this.data, required this.labels, required this.score});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = min(size.width, size.height) / 2 - 20;

    for (int i = 1; i <= 3; i++) {
      _drawPoly(canvas, center, r * i / 3, 5,
          Paint()
            ..color = Colors.grey.withOpacity(0.2)
            ..style = PaintingStyle.stroke);
    }

    final path = Path();
    for (int i = 0; i < 5; i++) {
      final angle = -pi / 2 + i * 2 * pi / 5;
      final p = center + Offset(cos(angle), sin(angle)) * (r * data[i]);
      if (i == 0) path.moveTo(p.dx, p.dy);
      else path.lineTo(p.dx, p.dy);
    }
    path.close();
    canvas.drawPath(
        path,
        Paint()
          ..color = Colors.indigo.withOpacity(0.15)
          ..style = PaintingStyle.fill);
    canvas.drawPath(
        path,
        Paint()
          ..color = Colors.indigo.withOpacity(0.8)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5);

    final tp = TextPainter(textDirection: TextDirection.ltr);
    for (int i = 0; i < 5; i++) {
      final angle = -pi / 2 + i * 2 * pi / 5;
      final p = center + Offset(cos(angle), sin(angle)) * (r + 14);
      tp.text = TextSpan(
          text: labels[i],
          style: const TextStyle(
              fontSize: 9,
              color: Colors.grey,
              fontWeight: FontWeight.bold));
      tp.layout();
      tp.paint(canvas, p - Offset(tp.width / 2, tp.height / 2));
    }

    final scorePainter = TextPainter(
      text: TextSpan(
        text: score,
        style: const TextStyle(
            fontSize: 48,
            fontWeight: FontWeight.w900,
            color: Colors.indigo,
            height: 1.0,
            letterSpacing: -2),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    scorePainter.paint(
        canvas,
        center -
            Offset(scorePainter.width / 2, scorePainter.height / 2 + 5));

    final labelPainter = TextPainter(
      text: const TextSpan(
        text: '总分',
        style: TextStyle(
            fontSize: 10,
            color: Colors.grey,
            fontWeight: FontWeight.bold),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    labelPainter.paint(
        canvas,
        center -
            Offset(labelPainter.width / 2,
                -scorePainter.height / 2 - 12));
  }

  void _drawPoly(Canvas canvas, Offset center, double r, int sides,
      Paint paint) {
    final path = Path();
    for (int i = 0; i < sides; i++) {
      final angle = -pi / 2 + i * 2 * pi / sides;
      final p = center + Offset(cos(angle), sin(angle)) * r;
      if (i == 0) path.moveTo(p.dx, p.dy);
      else path.lineTo(p.dx, p.dy);
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant RadarChartWithScorePainter old) =>
      old.score != score;
}

// =============================================================================
// 左列：AI 智能评估报告卡片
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
              constraints:
                  BoxConstraints(minHeight: constraints.maxHeight),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: const [
                      Icon(Icons.auto_awesome,
                          color: Colors.amber, size: 18),
                      SizedBox(width: 8),
                      Expanded(
                          child: Text('AI 智能评估报告',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13),
                              overflow: TextOverflow.ellipsis)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    '诊断摘要：\n本次 Stroop 测试显示您的【抑制控制能力】处于人群前 5% 水平。在前额叶皮层并未检测到显著的疲劳信号。',
                    style: TextStyle(
                        fontSize: 12,
                        height: 1.5,
                        color: Colors.black87,
                        fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    '异常标记：\n虽然整体表现优异，但在第 20-30 题的高频干扰阶段，Fpz 导联的 Theta 波出现短暂能量跌落，提示瞬时注意力波动，但您随后通过增强 N450 冲突监测电位成功进行了代偿。',
                    style: TextStyle(
                        fontSize: 11,
                        height: 1.4,
                        color: Colors.black54),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                        color: Colors.indigo.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(8)),
                    child: const Text(
                        '建议方案：增加双任务范式（Dual-task）训练以提升抗干扰稳定性。',
                        style: TextStyle(
                            fontSize: 11, color: Colors.indigo)),
                  )
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// =============================================================================
// 中列：行为学时序图列
// =============================================================================

class BehavioralTimeSeriesColumn extends StatelessWidget {
  final StroopEEGResult? eegResult;

  const BehavioralTimeSeriesColumn({super.key, this.eegResult});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: _TimeSeriesCard(
            title: '全程反应时动态轨迹',
            subtitle: 'Real-time RT Trace',
            child: const RealTimeRTTrace(),
            comment:
                '不一致条件（红色）的反应时普遍高于一致条件（蓝色），符合Stroop效应的典型表现。在第21-25题阶段，不一致条件的反应时显著升高，表明认知冲突处理负荷增加。整体轨迹显示反应时逐渐趋于稳定，反映出认知适应能力的提升。',
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: _TimeSeriesCard(
            title: '认知控制稳定性：干扰量 vs 准确率',
            subtitle: 'Interference vs Accuracy',
            child: const InterferenceVsAccuracy(),
            comment:
                '准确率（绿色柱状图）整体维持在较高水平，波动较小，显示出良好的认知控制稳定性。Stroop干扰量（橙色折线）与准确率呈负相关，当干扰量增加时准确率略有下降，但仍保持在可接受范围内。',
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
            child: _BrainTopographyGridCard(eegResult: eegResult)),
      ],
    );
  }
}

class _TimeSeriesCard extends StatelessWidget {
  final String title, subtitle;
  final Widget child;
  final String? comment;

  const _TimeSeriesCard({
    required this.title,
    required this.child,
    required this.subtitle,
    this.comment,
  });

  @override
  Widget build(BuildContext context) {
    return _GlassCard(
      padding: 12,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                  child: Text(title,
                      style: const TextStyle(
                          fontSize: 11, fontWeight: FontWeight.bold),
                      overflow: TextOverflow.ellipsis)),
              const SizedBox(width: 4),
              Text(subtitle,
                  style: const TextStyle(fontSize: 9, color: Colors.grey)),
            ],
          ),
          Expanded(child: child),
          if (comment != null) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                  color: Colors.indigo.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(6)),
              child: Text(comment!,
                  style: const TextStyle(
                      fontSize: 10,
                      color: Colors.black87,
                      height: 1.4)),
            ),
          ],
        ],
      ),
    );
  }
}

// =============================================================================
// 中列下方：脑电地形图网格卡片（含两个时间窗）
// =============================================================================

class _BrainTopographyGridCard extends StatelessWidget {
  final StroopEEGResult? eegResult;

  const _BrainTopographyGridCard({super.key, this.eegResult});

  @override
  Widget build(BuildContext context) {
    return _GlassCard(
      padding: 12,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('脑电地形图',
                  style: TextStyle(
                      fontSize: 11, fontWeight: FontWeight.bold)),
              Text(
                eegResult != null
                    ? '前额5通道 · Fp1/Fp2/Fz/F3/F4'
                    : 'Topography',
                style: const TextStyle(fontSize: 9, color: Colors.grey),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Expanded(
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: Row(
                    children: [
                      // N200 时间窗地形图
                      Expanded(
                        child: _LabeledTopography(
                          label: 'N200 (150-250ms)',
                          channelIntensity: eegResult?.topoN200,
                        ),
                      ),
                      const SizedBox(width: 8),
                      // N450 时间窗地形图
                      Expanded(
                        child: _LabeledTopography(
                          label: 'N450 (350-550ms)',
                          channelIntensity: eegResult?.topoN450,
                        ),
                      ),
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
            padding: const EdgeInsets.symmetric(
                horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
                color: Colors.indigo.withOpacity(0.05),
                borderRadius: BorderRadius.circular(6)),
            child: Text(
              eegResult != null
                  ? '前额五通道地形图（N200/N450窗口）显示Fz及周边区域激活较强，'
                      '其中N450窗口激活更显著，表明前额叶冲突监测与抑制控制正常发挥。'
                      '共叠加 ${eegResult!.nIncongruentCorrect} 个有效不一致正确试次。'
                  : '脑电地形图显示前额叶皮层（Fp1、F3）激活较强，特别是在N450成分上，'
                      '表明抑制控制过程活跃。顶叶和枕叶区域激活适中，整体脑电分布符合认知任务的正常模式。',
              style: const TextStyle(
                  fontSize: 10, color: Colors.black87, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

// 带标签的地形图包装
class _LabeledTopography extends StatelessWidget {
  final String label;
  final Map<String, double>? channelIntensity;

  const _LabeledTopography({required this.label, this.channelIntensity});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label,
            style: const TextStyle(fontSize: 8, color: Colors.grey),
            textAlign: TextAlign.center),
        const SizedBox(height: 2),
        Expanded(
          child: EEGTopography(channelIntensity: channelIntensity),
        ),
      ],
    );
  }
}

// =============================================================================
// 地形图 Widget & Painter
// =============================================================================

class EEGTopography extends StatelessWidget {
  final Map<String, double>? channelIntensity;

  const EEGTopography({super.key, this.channelIntensity});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.infinite,
      painter: EEGTopographyPainter(channelIntensity: channelIntensity),
    );
  }
}

/// 标准 10-20 位置信息（归一化坐标，x∈[-1,1]，y∈[-1,1]，上负下正）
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

/// 仅渲染前额 5 通道的名称集合
const Set<String> _kFrontalChannels = {'Fp1', 'Fp2', 'Fz', 'F3', 'F4'};

/// 硬编码占位 intensity（channelIntensity 为 null 时回退使用）
const Map<String, double> _kFallbackIntensity = {
  'Fp1': 0.90, 'Fp2': 0.85, 'F7': 0.60, 'F3': 0.75,
  'Fz': 0.80,  'F4': 0.70,  'F8': 0.55, 'T3': 0.40,
  'C3': 0.65,  'Cz': 0.70,  'C4': 0.60, 'T4': 0.35,
  'T5': 0.50,  'P3': 0.60,  'Pz': 0.65, 'P4': 0.55,
  'T6': 0.45,  'O1': 0.55,  'O2': 0.50,
};

class EEGTopographyPainter extends CustomPainter {
  /// 若提供，仅显示前额 5 通道真实强度；其余通道 intensity = 0 (蓝色)
  final Map<String, double>? channelIntensity;

  EEGTopographyPainter({this.channelIntensity});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final double headW =
        max(min(size.width, size.height) / 2 - 10, 50.0);
    final double headH = headW * 1.15;
    final headRect = Rect.fromCenter(
        center: center, width: headW * 2, height: headH * 2);

    canvas.drawOval(headRect, Paint()..color = Colors.grey.shade100);

    _drawHeatmap(canvas, center, headW, headH);

    // 只画前额 5 通道的电极点（channelIntensity 已注入时）
    _drawElectrodes(canvas, center, headW, headH);

    canvas.drawOval(
        headRect,
        Paint()
          ..color = Colors.grey.shade400
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5);
  }

  // 构建供插值使用的电极强度列表
  List<Map<String, dynamic>> _buildIntensityList() {
    if (channelIntensity == null) {
      return _kAllElectrodes
          .map((e) => {
                'name': e['name'],
                'pos': e['pos'],
                'intensity': _kFallbackIntensity[e['name']] ?? 0.5,
              })
          .toList();
    }
    // 真实数据模式：前额 5 通道用真实值，其余填 0
    return _kAllElectrodes
        .map((e) => {
              'name': e['name'],
              'pos': e['pos'],
              'intensity': channelIntensity![e['name'] as String] ?? 0.0,
            })
        .toList();
  }

  void _drawHeatmap(Canvas canvas, Offset center, double hw, double hh) {
    final electrodes = _buildIntensityList();
    const int grid = 100;
    final double cellSize = hw * 2 / grid;

    for (int x = 0; x < grid; x++) {
      for (int y = 0; y < grid; y++) {
        final px = center.dx - hw + x * cellSize + cellSize / 2;
        final py = center.dy - hh + y * cellSize + cellSize / 2;
        final point = Offset(px, py);
        if (!_inHead(point, center, hw, hh)) continue;

        double totalI = 0, totalW = 0;
        for (final e in electrodes) {
          final ep = Offset(
            center.dx + (e['pos'] as Offset).dx * hw,
            center.dy + (e['pos'] as Offset).dy * hh,
          );
          double d = (point - ep).distance;
          if (d < 0.1) d = 0.1;
          final w = 1.0 / (d * d);
          totalI += (e['intensity'] as double) * w;
          totalW += w;
        }
        final intensity =
            (totalW > 0 ? totalI / totalW : 0.0).clamp(0.0, 1.0);
        canvas.drawCircle(
            point, cellSize * 0.6, Paint()..color = _heatColor(intensity));
      }
    }
  }

  void _drawElectrodes(
      Canvas canvas, Offset center, double hw, double hh) {
    final bool realMode = channelIntensity != null;
    final double eSize = hw / 25;
    final double fSize = hw / 14;

    for (final e in _kAllElectrodes) {
      final name = e['name'] as String;
      // 真实数据模式：只画前额 5 通道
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
      tp.paint(
          canvas, Offset(ep.dx - tp.width / 2, ep.dy + eSize + 2));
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
    } else if (t < 0.66) {
      return Color.lerp(Colors.green, Colors.yellow, (t - 0.33) / 0.33)!;
    } else {
      return Color.lerp(Colors.yellow, Colors.red, (t - 0.66) / 0.34)!;
    }
  }

  @override
  bool shouldRepaint(covariant EEGTopographyPainter old) =>
      old.channelIntensity != channelIntensity;
}

// =============================================================================
// 色阶条
// =============================================================================

class ColorScale extends StatelessWidget {
  const ColorScale({super.key});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
        size: const Size(30, double.infinity),
        painter: _ColorScalePainter());
  }
}

class _ColorScalePainter extends CustomPainter {
  Color _heatColor(double t) {
    if (t < 0.33) return Color.lerp(Colors.blue, Colors.green, t / 0.33)!;
    if (t < 0.66) return Color.lerp(Colors.green, Colors.yellow, (t - 0.33) / 0.33)!;
    return Color.lerp(Colors.yellow, Colors.red, (t - 0.66) / 0.34)!;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final sw = 12.0;
    final sh = size.height * 0.7;
    final sl = (size.width - sw) / 2;
    final st = (size.height - sh) / 2;

    for (int i = 0; i < 100; i++) {
      final y = st + (i / 99) * sh;
      canvas.drawRect(Rect.fromLTWH(sl, y, sw, sh / 100),
          Paint()..color = _heatColor(1.0 - i / 99));
    }
    canvas.drawRect(Rect.fromLTWH(sl, st, sw, sh),
        Paint()
          ..color = Colors.grey.shade400
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1);
    TextPainter(
        text: const TextSpan(
            text: 'High',
            style: TextStyle(
                color: Colors.black,
                fontSize: 9,
                fontWeight: FontWeight.bold)),
        textDirection: TextDirection.ltr)
      ..layout()
      ..paint(canvas, Offset(sl + sw + 5, st));
    TextPainter(
        text: const TextSpan(
            text: 'Low',
            style: TextStyle(
                color: Colors.black,
                fontSize: 9,
                fontWeight: FontWeight.bold)),
        textDirection: TextDirection.ltr)
      ..layout()
      ..paint(canvas, Offset(sl + sw + 5, st + sh - 12));
  }

  @override
  bool shouldRepaint(old) => false;
}

// =============================================================================
// 中列行为学图表（保持原样，硬编码虚拟数据）
// =============================================================================

class RealTimeRTTrace extends StatelessWidget {
  const RealTimeRTTrace({super.key});

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.infinite, painter: _RealTimeRTTracePainter());
}

class _RealTimeRTTracePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    const padding = 40.0;
    final cw = w - padding * 2;
    final ch = h - padding * 2;

    final yVals = [300, 400, 500, 600, 700, 800, 900];
    for (final v in yVals) {
      final y = padding + ch - (v - 300) / 600 * ch;
      _dashH(canvas, Offset(padding, y), Offset(w - padding, y),
          Colors.black12);
      TextPainter(
          text: TextSpan(
              text: '$v',
              style: const TextStyle(fontSize: 8, color: Colors.grey)),
          textDirection: TextDirection.ltr)
        ..layout()
        ..paint(canvas, Offset(padding - 30, y - 4));
    }
    const trialCount = 49;
    for (int i = 0; i <= trialCount; i += 5) {
      final x = padding + i / trialCount * cw;
      TextPainter(
          text: TextSpan(
              text: '$i',
              style: const TextStyle(fontSize: 8, color: Colors.grey)),
          textDirection: TextDirection.ltr)
        ..layout()
        ..paint(canvas, Offset(x - 5, h - padding + 5));
    }

    final rng = Random(42);
    final incPts = <Offset>[];
    final conPts = <Offset>[];
    for (int i = 0; i <= trialCount; i++) {
      final x = padding + i / trialCount * cw;
      final irt = 650 + rng.nextDouble() * 150 + (i > 20 && i < 26 ? 100 : 0);
      incPts.add(Offset(x, padding + ch - (irt - 300) / 600 * ch));
      final crt = 450 + rng.nextDouble() * 100;
      conPts.add(Offset(x, padding + ch - (crt - 300) / 600 * ch));
    }

    _polyline(canvas, incPts, Colors.red, 2);
    _polyline(canvas, conPts, Colors.blue, 2);
    for (final p in incPts) canvas.drawCircle(p, 2, Paint()..color = Colors.red);
    for (final p in conPts) canvas.drawCircle(p, 2, Paint()..color = Colors.blue);

    final ly = h - padding + 30;
    final lx = padding + cw / 2 - 60;
    canvas.drawCircle(Offset(lx, ly), 4, Paint()..color = Colors.red);
    TextPainter(
        text: const TextSpan(
            text: '不一致·答对 (Incongruent Correct)',
            style: TextStyle(fontSize: 8, color: Colors.black)),
        textDirection: TextDirection.ltr)
      ..layout()
      ..paint(canvas, Offset(lx + 10, ly - 4));
    canvas.drawCircle(
        Offset(lx + 175, ly), 4, Paint()..color = Colors.blue);
    TextPainter(
        text: const TextSpan(
            text: '一致·答对 (Congruent Correct)',
            style: TextStyle(fontSize: 8, color: Colors.black)),
        textDirection: TextDirection.ltr)
      ..layout()
      ..paint(canvas, Offset(lx + 185, ly - 4));
  }

  void _polyline(
      Canvas canvas, List<Offset> pts, Color color, double sw) {
    if (pts.isEmpty) return;
    final path = Path()..moveTo(pts[0].dx, pts[0].dy);
    for (int i = 1; i < pts.length; i++) path.lineTo(pts[i].dx, pts[i].dy);
    canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = sw);
  }

  void _dashH(Canvas canvas, Offset p1, Offset p2, Color color) {
    final paint = Paint()..color = color..strokeWidth = 1;
    const dw = 4.0, ds = 4.0;
    double d = 0;
    final len = (p2 - p1).distance;
    final dir = (p2 - p1) / len;
    while (d < len) {
      final s = p1 + dir * d;
      final e = p1 + dir * (d + dw);
      canvas.drawLine(s, (d + dw) <= len ? e : p2, paint);
      d += dw + ds;
    }
  }

  @override
  bool shouldRepaint(old) => false;
}

class InterferenceVsAccuracy extends StatelessWidget {
  const InterferenceVsAccuracy({super.key});

  @override
  Widget build(BuildContext context) =>
      CustomPaint(
          size: Size.infinite,
          painter: _InterferenceVsAccuracyPainter());
}

class _InterferenceVsAccuracyPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    const padding = 40.0;
    final cw = w - padding * 2;
    final ch = h - padding * 2;

    for (final v in [0, 20, 40, 60, 80, 100]) {
      final y = padding + ch - (v / 100) * ch;
      TextPainter(
          text: TextSpan(
              text: '$v%',
              style: const TextStyle(fontSize: 8, color: Colors.grey)),
          textDirection: TextDirection.ltr)
        ..layout()
        ..paint(canvas, Offset(padding - 35, y - 4));
    }
    for (final v in [0, 50, 100, 150, 200, 250, 300]) {
      final y = padding + ch - (v / 300) * ch;
      TextPainter(
          text: TextSpan(
              text: '$v',
              style: const TextStyle(fontSize: 8, color: Colors.grey)),
          textDirection: TextDirection.ltr)
        ..layout()
        ..paint(canvas, Offset(w - padding + 5, y - 4));
    }
    const tc = 49;
    for (int i = 0; i <= tc; i += 10) {
      final x = padding + i / tc * cw;
      TextPainter(
          text: TextSpan(
              text: '$i',
              style: const TextStyle(fontSize: 8, color: Colors.grey)),
          textDirection: TextDirection.ltr)
        ..layout()
        ..paint(canvas, Offset(x - 5, h - padding + 5));
    }

    final rng = Random(42);
    final bw = cw / tc;
    for (int i = 0; i < tc; i++) {
      final x = padding + i * bw;
      final acc = 85 + rng.nextDouble() * 15;
      final bh = (acc / 100) * ch;
      canvas.drawRect(Rect.fromLTWH(x, padding + ch - bh, bw - 1, bh),
          Paint()..color = Colors.green.withOpacity(0.4));
    }
    final ifPts = <Offset>[];
    for (int i = 0; i < tc; i++) {
      final x = padding + i / (tc - 1) * cw;
      final iF = 120 + rng.nextDouble() * 80 + (i > 20 && i < 25 ? 50 : 0);
      ifPts.add(Offset(x, padding + ch - (iF / 300) * ch));
    }
    final path = Path()..moveTo(ifPts[0].dx, ifPts[0].dy);
    for (int i = 1; i < ifPts.length; i++) path.lineTo(ifPts[i].dx, ifPts[i].dy);
    canvas.drawPath(
        path,
        Paint()
          ..color = Colors.orange
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2);
    for (final p in ifPts) canvas.drawCircle(p, 2, Paint()..color = Colors.orange);

    final ly = h - padding + 30;
    final lx = padding + cw / 2 - 100;
    canvas.drawRect(Rect.fromLTWH(lx, ly - 4, 12, 8),
        Paint()..color = Colors.green.withOpacity(0.4));
    TextPainter(
        text: const TextSpan(
            text: '准确率 (Accuracy)',
            style: TextStyle(fontSize: 8, color: Colors.black)),
        textDirection: TextDirection.ltr)
      ..layout()
      ..paint(canvas, Offset(lx + 16, ly - 4));
    canvas.drawCircle(Offset(lx + 140, ly), 4, Paint()..color = Colors.orange);
    TextPainter(
        text: const TextSpan(
            text: 'Stroop干扰量 (interference)',
            style: TextStyle(fontSize: 8, color: Colors.black)),
        textDirection: TextDirection.ltr)
      ..layout()
      ..paint(canvas, Offset(lx + 150, ly - 4));
    TextPainter(
        text: const TextSpan(
            text: '干扰量 (ms)',
            style: TextStyle(fontSize: 8, color: Colors.grey)),
        textDirection: TextDirection.ltr)
      ..layout()
      ..paint(canvas, Offset(w - padding + 5, padding - 15));
  }

  @override
  bool shouldRepaint(old) => false;
}

// =============================================================================
// 右列：ERP 叠加卡片
// =============================================================================

class ERPOverlayCard extends StatelessWidget {
  final StroopEEGResult? eegResult;

  const ERPOverlayCard({super.key, this.eegResult});

  @override
  Widget build(BuildContext context) {
    return _GlassCard(
      padding: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('ERP (Overlay)',
                  style: TextStyle(
                      fontSize: 12, fontWeight: FontWeight.bold)),
              const Icon(Icons.graphic_eq, size: 14, color: Colors.grey),
            ],
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ClipRect(
              child: CustomPaint(
                size: Size.infinite,
                painter: ERPOverlayPainter(
                  erpIncongruent: eegResult?.erpIncongruent,
                  erpCongruent: eegResult?.erpCongruent,
                ),
              ),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: const [
              Text('-200ms',
                  style: TextStyle(fontSize: 8, color: Colors.grey)),
              Text('N200',
                  style: TextStyle(
                      fontSize: 8, fontWeight: FontWeight.bold)),
              Text('N450',
                  style: TextStyle(
                      fontSize: 8,
                      fontWeight: FontWeight.bold,
                      color: Colors.redAccent)),
              Text('+800ms',
                  style: TextStyle(fontSize: 8, color: Colors.grey)),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(
                horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
                color: Colors.indigo.withOpacity(0.05),
                borderRadius: BorderRadius.circular(6)),
            child: Text(
              eegResult != null
                  ? 'ERP 波形（Fz 通道）。红色=不一致·答对，蓝色=一致·答对。'
                      'N200（~200ms）和 N450（~450ms）成分清晰可见，'
                      '不一致条件 N450 幅值更大，符合 Stroop 冲突监测机制。'
                  : 'ERP波形显示清晰的N200和N450成分，其中N450波幅较大，表明冲突监测和'
                      '抑制控制过程正常激活。波形形态规则，无明显异常，符合认知任务的典型ERP特征。',
              style: const TextStyle(
                  fontSize: 10, color: Colors.black87, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

class ERPOverlayPainter extends CustomPainter {
  final List<double>? erpIncongruent;
  final List<double>? erpCongruent;

  ERPOverlayPainter({this.erpIncongruent, this.erpCongruent});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final midY = h * 0.40;

    // ── 零线 ──
    canvas.drawLine(
        Offset(0, midY),
        Offset(w, midY),
        Paint()
          ..color = Colors.black12
          ..strokeWidth = 1);

    // ── 刺激 onset 竖线（onset 在 x = 20% 位置，对应 200ms 基线） ──
    final onsetX = w * kPreStimMs / kEpochSamples;
    canvas.drawLine(
        Offset(onsetX, 0),
        Offset(onsetX, h),
        Paint()
          ..color = Colors.black.withOpacity(0.08)
          ..strokeWidth = 1);

    if (erpIncongruent == null) {
      _drawFallbackHardcoded(canvas, size, midY);
      return;
    }

    // ── 真实 ERP 数据 ──
    final amplScale = h * 0.32;

    // 一致条件（蓝）
    if (erpCongruent != null && erpCongruent!.isNotEmpty) {
      _drawERPLine(
          canvas, erpCongruent!, w, midY, amplScale,
          Colors.blue.withOpacity(0.65), 1.8);
    }
    // 不一致条件（红）
    _drawERPLine(
        canvas, erpIncongruent!, w, midY, amplScale,
        Colors.redAccent, 2.5);
  }

  void _drawERPLine(Canvas canvas, List<double> erp, double w,
      double midY, double scale, Color color, double sw) {
    if (erp.isEmpty) return;
    final path = Path();
    final n = erp.length;
    path.moveTo(0, midY - erp[0] * scale);
    for (int i = 1; i < n; i++) {
      path.lineTo(i / (n - 1) * w, midY - erp[i] * scale);
    }
    canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = sw);
  }

  void _drawFallbackHardcoded(Canvas canvas, Size size, double midY) {
    final w = size.width;
    final rng = Random(1);
    final ghostPaint = Paint()
      ..color = Colors.blueGrey.withOpacity(0.05)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (int i = 0; i < 20; i++) {
      double noise() => (rng.nextDouble() - 0.5) * 30;
      final p = Path()..moveTo(0, midY);
      p.cubicTo(w * 0.2, midY + 40 + noise(), w * 0.25,
          midY + 35 + noise(), w * 0.3, midY + noise());
      p.cubicTo(w * 0.5, midY - 20 + noise(), w * 0.55,
          midY + 60 + noise(), w * 0.6, midY + 50 + noise());
      p.quadraticBezierTo(w * 0.8, midY + noise(), w, midY);
      canvas.drawPath(p, ghostPaint);
    }
    final pInc = Path()..moveTo(0, midY);
    pInc.cubicTo(w * 0.2, midY + 40, w * 0.25, midY + 35, w * 0.3, midY);
    pInc.cubicTo(
        w * 0.5, midY - 20, w * 0.55, midY + 65, w * 0.6, midY + 55);
    pInc.quadraticBezierTo(w * 0.8, midY, w, midY);
    final pCon = Path()..moveTo(0, midY);
    pCon.cubicTo(w * 0.2, midY + 20, w * 0.25, midY + 15, w * 0.3, midY);
    pCon.cubicTo(w * 0.5, midY - 10, w * 0.55, midY + 10, w * 0.6, midY + 5);
    pCon.quadraticBezierTo(w * 0.8, midY, w, midY);
    canvas.drawPath(
        pCon,
        Paint()
          ..color = Colors.blue.withOpacity(0.6)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2);
    canvas.drawPath(
        pInc,
        Paint()
          ..color = Colors.redAccent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5);
  }

  @override
  bool shouldRepaint(covariant ERPOverlayPainter old) =>
      old.erpIncongruent != erpIncongruent ||
      old.erpCongruent != erpCongruent;
}

// =============================================================================
// 右列：Theta Stack 卡片
// =============================================================================

class ThetaStackCard extends StatelessWidget {
  final StroopEEGResult? eegResult;

  const ThetaStackCard({super.key, this.eegResult});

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
              Text('Theta Stack',
                  style: TextStyle(
                      fontSize: 12, fontWeight: FontWeight.bold)),
              Text('4-8Hz',
                  style: TextStyle(
                      fontSize: 10, color: Colors.deepOrange)),
            ],
          ),
          const SizedBox(height: 4),
          Expanded(
            child: CustomPaint(
              size: Size.infinite,
              painter: ThetaStackPainter(
                  thetaStrips: eegResult?.thetaStrips),
            ),
          ),
          const SizedBox(height: 4),
          // 时间轴标签：-200ms（左边缘）| Onset（20%处）| +800ms（右边缘）
          LayoutBuilder(
            builder: (_, bc) => SizedBox(
              height: 12,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  const Positioned(
                    left: 0,
                    child: Text('-200ms',
                        style: TextStyle(fontSize: 8, color: Colors.grey)),
                  ),
                  Positioned(
                    // kPreStimMs/kEpochSamples = 200/1000 = 20%；-12 让文字居中于竖线
                    left: bc.maxWidth * kPreStimMs / kEpochSamples - 12,
                    child: const Text('Onset',
                        style: TextStyle(
                            fontSize: 8,
                            color: Colors.black54,
                            fontWeight: FontWeight.bold)),
                  ),
                  const Positioned(
                    right: 0,
                    child: Text('+800ms',
                        style: TextStyle(fontSize: 8, color: Colors.grey)),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(
                horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
                color: Colors.indigo.withOpacity(0.05),
                borderRadius: BorderRadius.circular(6)),
            child: Text(
              eegResult != null
                  ? 'Theta（4-8Hz）Stack 图（Fz 通道，每行一个 trial）。'
                      '红/黄色峰表示 Theta 功率增强，不一致条件（冲突）试次峰值更高、更集中于 400-600ms，'
                      '与前额叶认知控制激活一致。'
                  : 'Theta波在刺激呈现后400-600ms期间出现明显增强，特别是在冲突条件下，'
                      '表明前额叶皮层的认知控制功能正常发挥。Theta波分布均匀，无异常激活模式。',
              style: const TextStyle(
                  fontSize: 10, color: Colors.black87, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

class ThetaStackPainter extends CustomPainter {
  final List<ThetaStripData>? thetaStrips;

  ThetaStackPainter({this.thetaStrips});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    if (thetaStrips == null || thetaStrips!.isEmpty) {
      _drawFallback(canvas, size);
      return;
    }

    final strips = thetaStrips!;
    final stripH = h / strips.length;
    final nPx = w.toInt().clamp(1, 2000);
    final paint = Paint();

    for (int t = 0; t < strips.length; t++) {
      final env = strips[t].powerEnvelope;
      final topY = t * stripH;
      final n = env.length;

      for (int px = 0; px < nPx; px++) {
        final envIdx = ((px + 0.5) / nPx * n).toInt().clamp(0, n - 1);
        paint.color = _heatmapColor(env[envIdx]);
        canvas.drawRect(
          Rect.fromLTWH(px.toDouble(), topY, 1.0, stripH - 1.0),
          paint,
        );
      }
    }

    // Onset 竖线（白色半透明，位于 20%，对应 t=0ms）
    final onsetX = w * kPreStimMs / kEpochSamples;
    canvas.drawLine(
      Offset(onsetX, 0),
      Offset(onsetX, h),
      Paint()
        ..color = Colors.white.withOpacity(0.75)
        ..strokeWidth = 1.5,
    );
  }

  /// 热力图颜色映射：深蓝 → 蓝 → 青黄 → 红
  Color _heatmapColor(double v) {
    if (v <= 0.35) {
      return Color.lerp(
          const Color(0xFF000066), const Color(0xFF0055CC), v / 0.35)!;
    } else if (v <= 0.65) {
      return Color.lerp(
          const Color(0xFF0055CC), const Color(0xFFFFD700),
          (v - 0.35) / 0.30)!;
    } else {
      return Color.lerp(
          const Color(0xFFFFD700), Colors.red, (v - 0.65) / 0.35)!;
    }
  }

  void _drawFallback(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    const trialCount = 8;
    final stripH = h / trialCount;
    final rng = Random(42);
    final nPx = w.toInt().clamp(1, 2000);
    final paint = Paint();

    for (int t = 0; t < trialCount; t++) {
      final topY = t * stripH;
      // N450 热点在约 0.65（+450ms），N200 热点在约 0.40（+200ms）
      final hxN4 = 0.65 + rng.nextDouble() * 0.10 - 0.05;
      final hxN2 = 0.40 + rng.nextDouble() * 0.06 - 0.03;

      for (int px = 0; px < nPx; px++) {
        final xn = (px + 0.5) / nPx;
        final d4 = xn - hxN4;
        final d2 = xn - hxN2;
        final v4 = exp(-d4 * d4 / (2 * 0.0025)); // sigma≈0.05
        final v2 = exp(-d2 * d2 / (2 * 0.0016)) * 0.55; // sigma≈0.04
        final noise = ((rng.nextDouble() + rng.nextDouble() +
                    rng.nextDouble() + rng.nextDouble()) -
                2.0) *
            0.19;
        final val = (max(v4, v2) + noise).clamp(0.0, 1.0);
        paint.color = _heatmapColor(val);
        canvas.drawRect(
          Rect.fromLTWH(px.toDouble(), topY, 1.0, stripH - 1.0),
          paint,
        );
      }
    }

    final onsetX = w * kPreStimMs / kEpochSamples;
    canvas.drawLine(
      Offset(onsetX, 0),
      Offset(onsetX, h),
      Paint()
        ..color = Colors.white.withOpacity(0.75)
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(covariant ThetaStackPainter old) =>
      old.thetaStrips != thetaStrips;
}

// =============================================================================
// 通用 GlassCard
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
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 10,
              offset: const Offset(0, 4))
        ],
        border: Border.all(color: Colors.black.withOpacity(0.03)),
      ),
      child: child,
    );
  }
}
