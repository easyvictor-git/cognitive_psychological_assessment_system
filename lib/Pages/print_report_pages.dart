import 'package:flutter/material.dart';

import '../Common/Utils/session_data_catalog.dart';
import 'paradigm_display_report.dart';

/// A4 逻辑像素（与 PdfPageFormat.a4 一致），截图像素再乘 pixelRatio。
const Size kPrintA4Size = Size(595.27, 841.89);

String printSafeFileName(String raw) {
  final t = raw.trim().isEmpty ? '未命名' : raw.trim();
  return t.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
}

String printFormatDateTime(DateTime? t) {
  if (t == null) return '—';
  String two(int n) => n.toString().padLeft(2, '0');
  return '${t.year}-${two(t.month)}-${two(t.day)} ${two(t.hour)}:${two(t.minute)}';
}

String printFormatMs(int ms) {
  if (ms <= 0) return '—';
  return printFormatDateTime(DateTime.fromMillisecondsSinceEpoch(ms));
}

class PrintableSession {
  const PrintableSession({
    required this.record,
    required this.model,
  });

  final SessionDataRecord record;
  final ParadigmDisplayReportModel model;

  String get subjectName {
    final fromModel = model.subjectName.trim();
    if (fromModel.isNotEmpty) return fromModel;
    final fromRecord = record.subjectName.trim();
    if (fromRecord.isNotEmpty) return fromRecord;
    return record.guineaPigId.isNotEmpty ? record.guineaPigId : '未命名被试';
  }
}

class PrintA4Frame extends StatelessWidget {
  const PrintA4Frame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: kPrintA4Size.width,
      height: kPrintA4Size.height,
      child: ColoredBox(
        color: Colors.white,
        child: ClipRect(
          child: DefaultTextStyle(
            style: const TextStyle(
              color: Color(0xFF1A202C),
              fontSize: 11,
              height: 1.3,
              decoration: TextDecoration.none,
            ),
            child: IconTheme(
              data: const IconThemeData(color: Color(0xFF1A202C), size: 16),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

class PrintReportPage1 extends StatelessWidget {
  const PrintReportPage1({super.key, required this.session});

  final PrintableSession session;

  @override
  Widget build(BuildContext context) {
    final model = session.model;
    final outcomes = model.outcomes.take(3).toList();
    final chart = model.behaviorChart2;
    return PrintA4Frame(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 16, 22, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _PrintHeader(session: session, pageLabel: '第 1 页 / 共 2 页'),
            const SizedBox(height: 8),
            Expanded(
              flex: 7,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    flex: 42,
                    child: _PrintPanel(
                      title: '认知效能  ${model.overallScore}',
                      child: SizedBox.expand(
                        child: CustomPaint(
                          painter: DisplayRadarPainter(
                            scores:
                                model.radarAxes.map((a) => a.score).toList(),
                            labels:
                                model.radarAxes.map((a) => a.label).toList(),
                            totalScore: model.overallScore,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 58,
                    child: _PrintPanel(
                      title: '智能解读',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: _PrintScrollText(
                              '${model.insightPrimary}\n${model.insightEeg}',
                              weight: FontWeight.w600,
                              size: 10,
                            ),
                          ),
                          const Text(
                            '用于表现展示与随访比较，不单独构成临床诊断。',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 8.5,
                              color: Color(0xFF718096),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            _PrintPanel(
              title: model.outcomeTitle,
              fixedHeight: 118,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < outcomes.length; i++) ...[
                    if (i > 0) const SizedBox(height: 4),
                    _PrintOutcomeBar(row: outcomes[i]),
                  ],
                  if (outcomes.isEmpty)
                    const Expanded(
                      child: Center(
                        child: Text(
                          '无结局条数据',
                          style: TextStyle(color: Color(0xFFA0AEC0)),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            SizedBox(
              height: 44,
              child: _PrintMiniMetrics(
                items: model.miniMetrics.take(4).toList(),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              flex: 9,
              child: _PrintChartPanel(
                title: chart.title.isEmpty ? '行为过程图' : chart.title,
                legend: chart.legend,
                painter: displayBehaviorChartPainter(chart),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class PrintReportPage2 extends StatelessWidget {
  const PrintReportPage2({super.key, required this.session});

  final PrintableSession session;

  @override
  Widget build(BuildContext context) {
    final model = session.model;
    final eeg = model.eegResult;
    final quality = model.eegProcessingError != null
        ? '脑电处理提示：${model.eegProcessingError}'
        : eeg == null
            ? '本地未找到可处理的脑电文件，本页为占位。有录制数据时会自动画出地形图、ERP 与时频功率。'
            : '${model.focusErpLabel} 正确 ${eeg.nFocusCorrect} 个；'
                '${model.controlErpLabel} 正确 ${eeg.nControlCorrect} 个。'
                '${eeg.presentationEnhanced ? ' 已启用展示增强。' : ''}';
    return PrintA4Frame(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 16, 22, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _PrintHeader(session: session, pageLabel: '第 2 页 / 共 2 页'),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
              decoration: BoxDecoration(
                color: const Color(0xFFF7FAFC),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Text(
                quality,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 10,
                  color: Color(0xFF4A5568),
                  height: 1.35,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              flex: 11,
              child: _PrintPanel(
                title: '脑电地形图 · 前额 5 通道',
                child: eeg == null
                    ? const _PrintEmpty('无脑电地形图')
                    : Row(
                        children: [
                          Expanded(
                            child: _PrintTopoCell(
                              label: eeg.earlyTopoLabel,
                              intensity: eeg.topoEarly,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _PrintTopoCell(
                              label: eeg.lateTopoLabel,
                              intensity: eeg.topoLate,
                            ),
                          ),
                          const SizedBox(width: 6),
                          SizedBox(
                            width: 36,
                            child: SizedBox.expand(
                              child: CustomPaint(
                                painter: const DisplayEegColorScalePainter(),
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              flex: 10,
              child: _PrintChartPanel(
                title: 'ERP 波形',
                legend: eeg == null
                    ? '无 ERP'
                    : '红：${model.focusErpLabel}　蓝：${model.controlErpLabel}　阴影：关注窗口',
                painter: eeg == null ? null : DisplayErpPainter(eeg),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              flex: 8,
              child: _PrintChartPanel(
                title: eeg?.powerBandLabel ?? '时频功率',
                legend: eeg == null ? '无时频图' : '黄点：功率热点　竖线：刺激 onset',
                painter: eeg == null || eeg.powerStrips.isEmpty
                    ? null
                    : DisplayPowerStackPainter(eeg.powerStrips),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PrintChartPanel extends StatelessWidget {
  const _PrintChartPanel({
    required this.title,
    required this.legend,
    required this.painter,
  });

  final String title;
  final String legend;
  final CustomPainter? painter;

  @override
  Widget build(BuildContext context) {
    return _PrintPanel(
      title: title,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ColoredBox(
              color: const Color(0xFFF8FAFC),
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: painter == null
                    ? const _PrintEmpty('本次未生成该图')
                    : SizedBox.expand(child: CustomPaint(painter: painter)),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            legend,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 9,
              color: Color(0xFF4A5568),
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }
}

class _PrintTopoCell extends StatelessWidget {
  const _PrintTopoCell({required this.label, required this.intensity});

  final String label;
  final Map<String, double> intensity;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 9, color: Color(0xFF718096)),
        ),
        const SizedBox(height: 2),
        Expanded(
          child: SizedBox.expand(
            child: CustomPaint(
              painter: DisplayEegTopographyPainter(channelIntensity: intensity),
            ),
          ),
        ),
      ],
    );
  }
}

class _PrintEmpty extends StatelessWidget {
  const _PrintEmpty(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        text,
        style: const TextStyle(color: Color(0xFFA0AEC0), fontSize: 11),
      ),
    );
  }
}

class PrintCoverPage extends StatelessWidget {
  const PrintCoverPage({
    super.key,
    required this.title,
    required this.subtitle,
    required this.exportedAt,
    required this.rows,
  });

  final String title;
  final String subtitle;
  final DateTime exportedAt;
  final List<(String, String, String)> rows;

  @override
  Widget build(BuildContext context) {
    final shown = rows.take(18).toList();
    final extra = rows.length - shown.length;
    return PrintA4Frame(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(36, 40, 36, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              '认知心理评估',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                letterSpacing: 2,
                color: Color(0xFF0891B2),
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                height: 1.2,
                color: Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, color: Color(0xFF4A5568)),
            ),
            const SizedBox(height: 6),
            Text(
              '导出时间  ${printFormatDateTime(exportedAt)}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11, color: Color(0xFF718096)),
            ),
            const SizedBox(height: 22),
            Container(height: 1, color: const Color(0xFFE2E8F0)),
            const SizedBox(height: 14),
            const Text(
              '目录',
              maxLines: 1,
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            _tocHeader(),
            const SizedBox(height: 4),
            Expanded(
              child: Column(
                children: [
                  for (final row in shown)
                    SizedBox(
                      height: 24,
                      child: Row(
                        children: [
                          Expanded(
                            flex: 4,
                            child: Text(
                              row.$1,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 11),
                            ),
                          ),
                          Expanded(
                            flex: 4,
                            child: Text(
                              row.$2,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 11),
                            ),
                          ),
                          Expanded(
                            flex: 3,
                            child: Text(
                              row.$3,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.right,
                              style: const TextStyle(
                                fontSize: 10,
                                color: Color(0xFF718096),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (extra > 0)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        '另有 $extra 项见各单份 PDF / 被试综合册。',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10,
                          color: Color(0xFF718096),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const Text(
              '每项测评打印 2 页：第 1 页为雷达、解读与行为图；第 2 页为脑电地形图、ERP 与时频功率。',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 10, color: Color(0xFFA0AEC0)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tocHeader() {
    const style = TextStyle(
      fontSize: 10,
      color: Color(0xFF718096),
      fontWeight: FontWeight.w600,
    );
    return const SizedBox(
      height: 18,
      child: Row(
        children: [
          Expanded(flex: 4, child: Text('被试', style: style)),
          Expanded(flex: 4, child: Text('范式', style: style)),
          Expanded(
            flex: 3,
            child: Text('测评时间', style: style, textAlign: TextAlign.right),
          ),
        ],
      ),
    );
  }
}

class _PrintHeader extends StatelessWidget {
  const _PrintHeader({required this.session, required this.pageLabel});

  final PrintableSession session;
  final String pageLabel;

  @override
  Widget build(BuildContext context) {
    final model = session.model;
    return SizedBox(
      height: 54,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  model.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    _chip(session.subjectName),
                    const SizedBox(width: 6),
                    _chip(session.record.paradigmTitle),
                    const SizedBox(width: 6),
                    Flexible(
                      child: _chip(printFormatMs(model.startTimeMs)),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                pageLabel,
                style: const TextStyle(fontSize: 10, color: Color(0xFF718096)),
              ),
              const SizedBox(height: 6),
              Text(
                model.endReason,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 10, color: Color(0xFFA0AEC0)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _chip(String text) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 160),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFFEEF2FF),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: Color(0xFF1E3A8A),
        ),
      ),
    );
  }
}

class _PrintPanel extends StatelessWidget {
  const _PrintPanel({
    required this.title,
    required this.child,
    this.fixedHeight,
  });

  final String title;
  final Widget child;
  final double? fixedHeight;

  @override
  Widget build(BuildContext context) {
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 6),
        Expanded(child: ClipRect(child: child)),
      ],
    );
    final decorated = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        color: Colors.white,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
        child: body,
      ),
    );
    if (fixedHeight != null) {
      return SizedBox(height: fixedHeight, child: decorated);
    }
    return decorated;
  }
}

class _PrintScrollText extends StatelessWidget {
  const _PrintScrollText(
    this.text, {
    this.weight,
    this.size = 11,
    this.color,
  });

  final String text;
  final FontWeight? weight;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: Text(
        text,
        overflow: TextOverflow.fade,
        style: TextStyle(
          fontSize: size,
          fontWeight: weight,
          color: color ?? const Color(0xFF1A202C),
          height: 1.4,
        ),
      ),
    );
  }
}

class _PrintOutcomeBar extends StatelessWidget {
  const _PrintOutcomeBar({required this.row});

  final DisplayOutcomeRow row;

  @override
  Widget build(BuildContext context) {
    final rate = row.goodRate.clamp(0.0, 1.0);
    final goodFlex = (rate * 1000).round();
    final badFlex = ((1 - rate) * 1000).round();
    return SizedBox(
      height: 36,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Row(
              children: [
                SizedBox(
                  width: 64,
                  child: Text(
                    row.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 11,
                    ),
                  ),
                ),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: SizedBox(
                      height: 14,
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
                  width: 36,
                  child: Text(
                    '${(rate * 100).round()}%',
                    textAlign: TextAlign.right,
                    maxLines: 1,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Text(
            '${row.goodLabel}  ·  ${row.badLabel}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 9, color: Color(0xFF718096)),
          ),
        ],
      ),
    );
  }
}

class _PrintMiniMetrics extends StatelessWidget {
  const _PrintMiniMetrics({required this.items});

  final List<(String, String)> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Row(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    items[i].$1,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 9,
                      color: Color(0xFF718096),
                    ),
                  ),
                  Text(
                    items[i].$2,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
