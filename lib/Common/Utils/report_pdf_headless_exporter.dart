import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'cloud_download_report_catalog.dart';
import 'report_from_local.dart';
import 'report_pdf_exporter.dart';
import 'session_data_catalog.dart';
import '../../Pages/paradigm_display_report.dart';
import '../../Pages/print_report_pages.dart';

/// 无 GUI / 无截图的批量 PDF（电脑批处理用）。
/// 指标与解读走 [ReportFromLocal]（与 App 同款数据管线）；版式为 A4 文本报告。
class ReportPdfHeadlessExporter {
  ReportPdfHeadlessExporter._();

  static pw.Font? _font;
  static pw.Font? _fontBold;

  static Future<void> _ensureFonts() async {
    if (_font != null) return;
    // 只用 .ttf；.ttc 会触发 FormatException: Unexpected extension byte
    final candidates = <String>[
      r'C:\Windows\Fonts\simhei.ttf',
      r'C:\Windows\Fonts\simfang.ttf',
      r'C:\Windows\Fonts\simkai.ttf',
      r'C:\Windows\Fonts\STXIHEI.TTF',
      r'C:\Windows\Fonts\STSONG.TTF',
      r'C:\Windows\Fonts\msyh.ttf',
    ];
    for (final path in candidates) {
      final f = File(path);
      if (!await f.exists()) continue;
      try {
        final bytes = ByteData.view((await f.readAsBytes()).buffer);
        _font = pw.Font.ttf(bytes);
        _fontBold = _font;
        return;
      } catch (e) {
        // ignore: avoid_print
        print('字体加载失败 $path: $e');
      }
    }
    throw StateError(
      '未找到可用中文 TTF 字体（已试 simhei/simfang/…）。'
      '请确认 C:\\Windows\\Fonts\\simhei.ttf 存在。',
    );
  }

  static Future<ReportPdfExportResult> exportBesideSource({
    required List<CloudDownloadSession> sessions,
    void Function(String status)? onProgress,
    bool writeSubjectBooklet = true,
  }) async {
    if (sessions.isEmpty) {
      throw StateError('没有可导出的会话');
    }
    await _ensureFonts();
    final exportedAt = DateTime.now();
    final errors = <String>[];
    final okSessions = <PrintableSession>[];
    final pdfBytesByKey = <String, Uint8List>{};
    final sessionDirByKey = <String, String>{};
    final comboDirByKey = <String, String>{};

    for (var i = 0; i < sessions.length; i++) {
      final item = sessions[i];
      final record = item.record;
      onProgress?.call(
        '生成报告 ${i + 1}/${sessions.length}：${record.subjectName} ${record.paradigmCode}',
      );
      try {
        final session = await ReportFromLocal.load(record);
        final bytes = await _pdfForSession(session);
        final pdfName = printSafeFileName(
          'App报告_${record.paradigmCode}_${session.subjectName}.pdf',
        );
        await File('${item.sessionDir}${Platform.pathSeparator}$pdfName')
            .writeAsBytes(bytes);
        final key = '${record.localDir}/${record.id}';
        okSessions.add(session);
        pdfBytesByKey[key] = bytes;
        sessionDirByKey[key] = item.sessionDir;
        comboDirByKey[key] = item.comboDir;
      } catch (e) {
        errors.add('${record.paradigmCode} ${record.subjectName}: $e');
      }
    }

    if (writeSubjectBooklet) {
      final byCombo = <String, List<PrintableSession>>{};
      for (final s in okSessions) {
        final key = '${s.record.localDir}/${s.record.id}';
        byCombo.putIfAbsent(comboDirByKey[key] ?? '', () => []).add(s);
      }
      var idx = 0;
      for (final entry in byCombo.entries) {
        if (entry.key.isEmpty || entry.value.isEmpty) continue;
        idx++;
        onProgress?.call('合并组合册 $idx/${byCombo.length}…');
        final list = entry.value
          ..sort((a, b) {
            final c = a.record.paradigmCode.compareTo(b.record.paradigmCode);
            if (c != 0) return c;
            return a.model.startTimeMs.compareTo(b.model.startTimeMs);
          });
        final subject = list.first.subjectName;
        final booklet = pw.Document();
        booklet.addPage(_coverPage(subject, list, exportedAt));
        for (final s in list) {
          final key = '${s.record.localDir}/${s.record.id}';
          final single = pdfBytesByKey[key];
          if (single == null) continue;
          // 单份已是完整 PDF；组合册改为重新排版，避免嵌套 PDF 复杂化。
          _addSessionPages(booklet, s);
        }
        final bookletName = printSafeFileName('App报告_${subject}_综合.pdf');
        await File('${entry.key}${Platform.pathSeparator}$bookletName')
            .writeAsBytes(await booklet.save());
      }
    }

    final batchDir = Directory(sessions.first.comboDir);
    await File(
      '${batchDir.path}${Platform.pathSeparator}app_report_batch_manifest.json',
    ).writeAsString(
      const JsonEncoder.withIndent('  ').convert({
        'exportedAt': exportedAt.toIso8601String(),
        'mode': 'headless',
        'okCount': okSessions.length,
        'failCount': errors.length,
        'errors': errors,
        'records': [
          for (final s in okSessions)
            {
              'id': s.record.id,
              'paradigm': s.record.paradigmCode,
              'subjectName': s.subjectName,
              'sessionId': s.record.sessionId,
              'sessionDir':
                  sessionDirByKey['${s.record.localDir}/${s.record.id}'],
            },
        ],
      }),
    );

    return ReportPdfExportResult(
      batchDir: batchDir,
      okCount: okSessions.length,
      failCount: errors.length,
      errors: errors,
    );
  }

  static Future<Uint8List> _pdfForSession(PrintableSession session) async {
    final doc = pw.Document();
    _addSessionPages(doc, session);
    return doc.save();
  }

  static void _addSessionPages(pw.Document doc, PrintableSession session) {
    final m = session.model;
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (_) => pw.DefaultTextStyle(
          style: pw.TextStyle(font: _font, fontSize: 10, height: 1.35),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              _header(session, '第 1 页 / 共 2 页'),
              pw.SizedBox(height: 10),
              pw.Text(
                '认知效能  ${m.overallScore}',
                style: pw.TextStyle(font: _fontBold, fontSize: 16),
              ),
              pw.SizedBox(height: 6),
              ...m.radarAxes.map(
                (a) => pw.Padding(
                  padding: const pw.EdgeInsets.only(bottom: 4),
                  child: pw.Row(
                    children: [
                      pw.SizedBox(width: 88, child: pw.Text(a.label)),
                      pw.Expanded(
                        child: pw.Stack(
                          children: [
                            pw.Container(
                              height: 10,
                              color: PdfColor.fromInt(0xFFE2E8F0),
                            ),
                            pw.Container(
                              height: 10,
                              width: (a.score.clamp(0, 100) / 100) * 320,
                              color: PdfColor.fromInt(0xFF3182CE),
                            ),
                          ],
                        ),
                      ),
                      pw.SizedBox(width: 8),
                      pw.Text(a.score.round().toString()),
                    ],
                  ),
                ),
              ),
              pw.SizedBox(height: 12),
              pw.Text('智能解读',
                  style: pw.TextStyle(font: _fontBold, fontSize: 12)),
              pw.SizedBox(height: 4),
              pw.Text('${m.insightPrimary}\n${m.insightEeg}'),
              pw.SizedBox(height: 4),
              pw.Text(
                '用于表现展示与随访比较，不单独构成临床诊断。',
                style: pw.TextStyle(
                  font: _font,
                  fontSize: 8,
                  color: PdfColor.fromInt(0xFF718096),
                ),
              ),
              pw.SizedBox(height: 12),
              pw.Text(m.outcomeTitle.isEmpty ? '行为结局' : m.outcomeTitle,
                  style: pw.TextStyle(font: _fontBold, fontSize: 12)),
              pw.SizedBox(height: 4),
              ...m.outcomes.take(6).map(_outcomeLine),
              pw.SizedBox(height: 10),
              pw.Wrap(
                spacing: 10,
                runSpacing: 6,
                children: [
                  for (final item in m.miniMetrics.take(6))
                    pw.Container(
                      padding: const pw.EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: pw.BoxDecoration(
                        border: pw.Border.all(
                            color: PdfColor.fromInt(0xFFCBD5E0)),
                        borderRadius: pw.BorderRadius.circular(4),
                      ),
                      child: pw.Text('${item.$1}: ${item.$2}'),
                    ),
                ],
              ),
              pw.SizedBox(height: 12),
              pw.Text(
                m.behaviorChart2.title.isEmpty
                    ? '行为过程'
                    : m.behaviorChart2.title,
                style: pw.TextStyle(font: _fontBold, fontSize: 12),
              ),
              if (m.behaviorChart2.legend.isNotEmpty)
                pw.Text(m.behaviorChart2.legend,
                    style: pw.TextStyle(
                        font: _font,
                        fontSize: 8,
                        color: PdfColor.fromInt(0xFF718096))),
              pw.SizedBox(height: 4),
              pw.Text(_chartSummary(m),
                  style: pw.TextStyle(font: _font, fontSize: 9)),
            ],
          ),
        ),
      ),
    );

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (_) => pw.DefaultTextStyle(
          style: pw.TextStyle(font: _font, fontSize: 10, height: 1.35),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              _header(session, '第 2 页 / 共 2 页'),
              pw.SizedBox(height: 10),
              pw.Text('脑电摘要',
                  style: pw.TextStyle(font: _fontBold, fontSize: 14)),
              pw.SizedBox(height: 6),
              if (m.eegProcessingError != null &&
                  m.eegProcessingError!.trim().isNotEmpty)
                pw.Text('EEG 处理：${m.eegProcessingError}')
              else if (m.eegResult == null)
                pw.Text('本次无可用脑电剖面（行为学报告仍完整）。')
              else ...[
                pw.Text(
                  '焦点条件：${m.focusErpLabel}　对照：${m.controlErpLabel}',
                ),
                pw.SizedBox(height: 6),
                pw.Text(
                  '已生成与 App 相同数据管线的脑电结果；'
                  '地形图/ERP 曲线请在 App「数据管理→导出报告」查看像素级版式，'
                  '或后续启用 Windows GUI 截图导出。',
                ),
              ],
              pw.SizedBox(height: 16),
              pw.Text('会话信息',
                  style: pw.TextStyle(font: _fontBold, fontSize: 12)),
              pw.SizedBox(height: 4),
              pw.Text('被试：${session.subjectName}'),
              pw.Text(
                  '范式：${session.record.paradigmTitle} (${session.record.paradigmCode})'),
              pw.Text('sessionId：${session.record.sessionId}'),
              pw.Text('开始：${printFormatMs(m.startTimeMs)}'),
              pw.Text('结束原因：${m.endReason}'),
              pw.SizedBox(height: 16),
              pw.Text(
                '本 PDF 由电脑批处理生成：行为指标 / 雷达分 / 解读文案与 App 报告同源（ReportFromLocal）。',
                style: pw.TextStyle(
                  font: _font,
                  fontSize: 8,
                  color: PdfColor.fromInt(0xFF718096),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static pw.Widget _header(PrintableSession session, String page) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              session.model.title.isEmpty
                  ? session.record.paradigmTitle
                  : session.model.title,
              style: pw.TextStyle(font: _fontBold, fontSize: 14),
            ),
            pw.Text(page, style: pw.TextStyle(font: _font, fontSize: 9)),
          ],
        ),
        pw.Text(
          '${session.subjectName} · ${session.record.paradigmCode}',
          style: pw.TextStyle(
            font: _font,
            fontSize: 9,
            color: PdfColor.fromInt(0xFF4A5568),
          ),
        ),
        pw.Divider(),
      ],
    );
  }

  static pw.Widget _outcomeLine(DisplayOutcomeRow row) {
    final pct = (row.goodRate * 100).toStringAsFixed(0);
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 3),
      child: pw.Text(
        '${row.label}:  ${row.goodLabel} $pct%  /  ${row.badLabel} ${100 - row.goodRate * 100}',
      ),
    );
  }

  static String _chartSummary(ParadigmDisplayReportModel m) {
    final chart = m.behaviorChart2;
    if (chart is DisplayRtTrendChart && chart.points.isNotEmpty) {
      final rts = chart.points
          .map((p) => p.rt)
          .whereType<double>()
          .where((v) => v > 0)
          .toList();
      if (rts.isEmpty) return 'RT 趋势点 ${chart.points.length} 个';
      final mean = rts.reduce((a, b) => a + b) / rts.length;
      return 'RT 趋势：n=${rts.length}，均值 ${mean.toStringAsFixed(0)} ms';
    }
    if (chart is DisplayLineSeriesChart) {
      return '折线序列：${chart.series.length} 条';
    }
    if (chart is DisplayCategoryStatChart) {
      return '分类统计：${chart.categories.length} 类';
    }
    if (chart is DisplaySequenceChart) {
      return '序列图：${chart.points.length} 点';
    }
    return chart.legend.isEmpty ? '见 App 交互报告中的过程图。' : chart.legend;
  }

  static pw.Page _coverPage(
    String subject,
    List<PrintableSession> list,
    DateTime exportedAt,
  ) {
    return pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(36),
      build: (_) => pw.DefaultTextStyle(
        style: pw.TextStyle(font: _font, fontSize: 11, height: 1.4),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.SizedBox(height: 48),
            pw.Text('$subject 综合报告',
                style: pw.TextStyle(font: _fontBold, fontSize: 22)),
            pw.SizedBox(height: 8),
            pw.Text(
              '共 ${list.length} 项测评 · 导出 ${printFormatDateTime(exportedAt)}',
            ),
            pw.SizedBox(height: 24),
            ...list.map(
              (s) => pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 6),
                child: pw.Text(
                  '- ${s.record.paradigmTitle} (${s.record.paradigmCode})  '
                  '${printFormatMs(s.model.startTimeMs)}',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
