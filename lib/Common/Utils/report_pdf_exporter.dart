import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:screenshot/screenshot.dart';

import 'package:cognitive_psychological_assessment_system/Common/Utils/cloud_download_report_catalog.dart';
import 'package:cognitive_psychological_assessment_system/Common/Utils/report_from_local.dart';
import 'package:cognitive_psychological_assessment_system/Common/Utils/session_data_catalog.dart';
import '../../Pages/print_report_pages.dart';
import '../../Pages/clinical_scale_print_report.dart';
import 'research_combo_protocols.dart';

class ReportPdfExportResult {
  ReportPdfExportResult({
    required this.batchDir,
    required this.okCount,
    required this.failCount,
    required this.errors,
  });

  final Directory batchDir;
  final int okCount;
  final int failCount;
  final List<String> errors;
}

class ReportPdfExporter {
  ReportPdfExporter._();

  static Future<ReportPdfExportResult> export({
    required BuildContext context,
    required List<SessionDataRecord> records,
    void Function(String status)? onProgress,
  }) async {
    final rxwkTotals = records
        .where((r) =>
            r.paradigmCode == 'COGNITIVE_BATTERY' &&
            r.comboProtocolId == kRxwkBreastStudyComboId)
        .toList();
    if (rxwkTotals.isNotEmpty) {
      final comboIds = rxwkTotals.map((r) => r.comboSessionId).toSet();
      final expanded = SessionDataCatalog.expandRxwkExportRecords(
          records,
          await SessionDataCatalog.scan(subjectNameById: {
            for (final r in records) r.guineaPigId: r.subjectName,
          }));
      records = expanded.where((r) {
        if (comboIds.contains(r.comboSessionId)) {
          return CloudDownloadReportCatalog.printableTitles
              .containsKey(r.paradigmCode);
        }
        return true;
      }).toList();
    }
    if (records.isEmpty) {
      throw StateError('没有可导出的会话');
    }
    final batch = await SessionDataCatalog.createReportExportBatchDirectory();
    final screenshot = ScreenshotController();
    final exportedAt = DateTime.now();
    final errors = <String>[];
    final okSessions = <PrintableSession>[];
    final pagesByKey = <String, List<Uint8List>>{};

    for (var i = 0; i < records.length; i++) {
      if (!context.mounted) {
        throw StateError('页面已关闭，导出中断');
      }
      final record = records[i];
      onProgress?.call('生成报告 ${i + 1}/${records.length}（含脑电）…');
      try {
        final session = await ReportFromLocal.load(record);
        if (!context.mounted) {
          throw StateError('页面已关闭，导出中断');
        }
        final pages = <Uint8List>[
          if (record.isClinicalScale)
            await _capture(
                screenshot, context, ClinicalScalePrintReport(session: session))
          else ...[
            await _capture(
              screenshot,
              context,
              PrintReportPage1(session: session),
            ),
            await _capture(
              screenshot,
              context,
              PrintReportPage2(session: session),
            ),
          ],
        ];
        final singleName = _singleFileName(session);
        final subjectDir = Directory(
          '${batch.path}/${printSafeFileName(session.subjectName)}',
        );
        if (!await subjectDir.exists()) {
          await subjectDir.create(recursive: true);
        }
        await File('${subjectDir.path}/$singleName').writeAsBytes(
          await _pdfFromPngs(pages),
        );
        okSessions.add(session);
        pagesByKey[_sessionKey(record)] = pages;
      } catch (e) {
        errors.add('${record.paradigmCode} ${record.subjectName}: $e');
      }
    }

    final bySubject = <String, List<PrintableSession>>{};
    for (final s in okSessions) {
      bySubject.putIfAbsent(s.subjectName, () => []).add(s);
    }

    var subjectIndex = 0;
    for (final entry in bySubject.entries) {
      if (!context.mounted) {
        throw StateError('页面已关闭，导出中断');
      }
      subjectIndex++;
      onProgress?.call('合并被试册 $subjectIndex/${bySubject.length}…');
      final sessions = entry.value
        ..sort((a, b) {
          final c = a.record.paradigmCode.compareTo(b.record.paradigmCode);
          if (c != 0) return c;
          return (a.model.startTimeMs).compareTo(b.model.startTimeMs);
        });
      final cover = await _capture(
        screenshot,
        context,
        PrintCoverPage(
          title: '${entry.key} 综合报告',
          subtitle: '共 ${sessions.length} 项测评 · 量表1页，认知范式2页',
          exportedAt: exportedAt,
          rows: [
            for (final s in sessions)
              (
                s.subjectName,
                '${s.record.paradigmTitle} (${s.record.paradigmCode})',
                printFormatMs(s.model.startTimeMs),
              ),
          ],
        ),
      );
      final booklet = <Uint8List>[cover];
      for (final s in sessions) {
        booklet.addAll(pagesByKey[_sessionKey(s.record)] ?? const []);
      }
      final subjectDir = Directory(
        '${batch.path}/${printSafeFileName(entry.key)}',
      );
      await File(
        '${subjectDir.path}/${printSafeFileName(entry.key)}_综合.pdf',
      ).writeAsBytes(await _pdfFromPngs(booklet));
    }

    onProgress?.call('合并总册…');
    if (!context.mounted) {
      throw StateError('页面已关闭，导出中断');
    }
    final allCover = await _capture(
      screenshot,
      context,
      PrintCoverPage(
        title: '测评报告总册',
        subtitle: '共 ${okSessions.length} 项测评 · ${bySubject.length} 名被试',
        exportedAt: exportedAt,
        rows: [
          for (final s in okSessions)
            (
              s.subjectName,
              '${s.record.paradigmTitle} (${s.record.paradigmCode})',
              printFormatMs(s.model.startTimeMs),
            ),
        ],
      ),
    );
    final master = <Uint8List>[allCover];
    for (final s in okSessions) {
      master.addAll(pagesByKey[_sessionKey(s.record)] ?? const []);
    }
    await File('${batch.path}/总册.pdf').writeAsBytes(await _pdfFromPngs(master));

    await File('${batch.path}/batch_manifest.json').writeAsString(
      const JsonEncoder.withIndent('  ').convert({
        'exportedAt': exportedAt.toIso8601String(),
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
            },
        ],
      }),
    );

    return ReportPdfExportResult(
      batchDir: batch,
      okCount: okSessions.length,
      failCount: errors.length,
      errors: errors,
    );
  }

  /// 把每份 PDF 写到对应云端下载会话目录（范式文件夹内）。
  static Future<ReportPdfExportResult> exportBesideSource({
    required BuildContext context,
    required List<CloudDownloadSession> sessions,
    void Function(String status)? onProgress,
    bool writeSubjectBooklet = true,
  }) async {
    if (sessions.isEmpty) {
      throw StateError('没有可导出的会话');
    }
    final screenshot = ScreenshotController();
    final exportedAt = DateTime.now();
    final errors = <String>[];
    final okSessions = <PrintableSession>[];
    final pagesByKey = <String, List<Uint8List>>{};
    final sessionDirByKey = <String, String>{};
    final comboDirByKey = <String, String>{};

    for (var i = 0; i < sessions.length; i++) {
      if (!context.mounted) {
        throw StateError('页面已关闭，导出中断');
      }
      final item = sessions[i];
      final record = item.record;
      onProgress?.call(
        '生成报告 ${i + 1}/${sessions.length}：${record.subjectName} ${record.paradigmCode}',
      );
      try {
        final session = await ReportFromLocal.load(record);
        if (!context.mounted) {
          throw StateError('页面已关闭，导出中断');
        }
        final pages = <Uint8List>[
          if (record.isClinicalScale)
            await _capture(
                screenshot, context, ClinicalScalePrintReport(session: session))
          else ...[
            await _capture(
              screenshot,
              context,
              PrintReportPage1(session: session),
            ),
            await _capture(
              screenshot,
              context,
              PrintReportPage2(session: session),
            ),
          ],
        ];
        final pdfName = printSafeFileName(
          'App报告_${record.paradigmCode}_${session.subjectName}.pdf',
        );
        final outFile = File(
          '${item.sessionDir}${Platform.pathSeparator}$pdfName',
        );
        await outFile.writeAsBytes(await _pdfFromPngs(pages));
        final key = _sessionKey(record);
        okSessions.add(session);
        pagesByKey[key] = pages;
        sessionDirByKey[key] = item.sessionDir;
        comboDirByKey[key] = item.comboDir;
      } catch (e) {
        errors.add('${record.paradigmCode} ${record.subjectName}: $e');
      }
    }

    if (writeSubjectBooklet) {
      final byCombo = <String, List<PrintableSession>>{};
      for (final s in okSessions) {
        final key = _sessionKey(s.record);
        final combo = comboDirByKey[key] ?? '';
        byCombo.putIfAbsent(combo, () => []).add(s);
      }
      var idx = 0;
      for (final entry in byCombo.entries) {
        if (entry.key.isEmpty || entry.value.isEmpty) continue;
        if (!context.mounted) {
          throw StateError('页面已关闭，导出中断');
        }
        idx++;
        onProgress?.call('合并组合册 $idx/${byCombo.length}…');
        final list = entry.value
          ..sort((a, b) {
            final c = a.record.paradigmCode.compareTo(b.record.paradigmCode);
            if (c != 0) return c;
            return a.model.startTimeMs.compareTo(b.model.startTimeMs);
          });
        final subject = list.first.subjectName;
        final cover = await _capture(
          screenshot,
          context,
          PrintCoverPage(
            title: '$subject 综合报告',
            subtitle: '共 ${list.length} 项测评 · 量表1页，认知范式2页',
            exportedAt: exportedAt,
            rows: [
              for (final s in list)
                (
                  s.subjectName,
                  '${s.record.paradigmTitle} (${s.record.paradigmCode})',
                  printFormatMs(s.model.startTimeMs),
                ),
            ],
          ),
        );
        final booklet = <Uint8List>[cover];
        for (final s in list) {
          booklet.addAll(pagesByKey[_sessionKey(s.record)] ?? const []);
        }
        final bookletName = printSafeFileName('App报告_${subject}_综合.pdf');
        await File(
          '${entry.key}${Platform.pathSeparator}$bookletName',
        ).writeAsBytes(await _pdfFromPngs(booklet));
      }
    }

    final batchDir = sessions.isEmpty
        ? Directory.systemTemp
        : Directory(sessions.first.comboDir);

    await File(
      '${batchDir.path}${Platform.pathSeparator}app_report_batch_manifest.json',
    ).writeAsString(
      const JsonEncoder.withIndent('  ').convert({
        'exportedAt': exportedAt.toIso8601String(),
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
              'sessionDir': sessionDirByKey[_sessionKey(s.record)],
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

  static String _sessionKey(SessionDataRecord r) => '${r.localDir}/${r.id}';

  static String _singleFileName(PrintableSession session) {
    final t = session.record.startTime ??
        session.record.createdAt ??
        DateTime.fromMillisecondsSinceEpoch(
          session.model.startTimeMs <= 0
              ? DateTime.now().millisecondsSinceEpoch
              : session.model.startTimeMs,
        );
    String two(int n) => n.toString().padLeft(2, '0');
    final stamp =
        '${t.year}${two(t.month)}${two(t.day)}T${two(t.hour)}${two(t.minute)}';
    return printSafeFileName(
      '${stamp}_${session.record.paradigmCode}_${session.subjectName}_${session.record.id}.pdf',
    );
  }

  static Future<Uint8List> _capture(
    ScreenshotController controller,
    BuildContext context,
    Widget page,
  ) {
    return controller.captureFromWidget(
      _wrap(context, page),
      context: context,
      delay: const Duration(milliseconds: 100),
      pixelRatio: 2.0,
      targetSize: kPrintA4Size,
    );
  }

  static Widget _wrap(BuildContext context, Widget page) {
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(
        size: kPrintA4Size,
        padding: EdgeInsets.zero,
        viewPadding: EdgeInsets.zero,
        viewInsets: EdgeInsets.zero,
        textScaler: const TextScaler.linear(1),
      ),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Material(
          color: Colors.white,
          child: page,
        ),
      ),
    );
  }

  static Future<Uint8List> _pdfFromPngs(List<Uint8List> pngs) async {
    final doc = pw.Document();
    for (final png in pngs) {
      final image = pw.MemoryImage(png);
      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: pw.EdgeInsets.zero,
          build: (_) => pw.SizedBox(
            width: PdfPageFormat.a4.width,
            height: PdfPageFormat.a4.height,
            child: pw.Image(image, fit: pw.BoxFit.fill),
          ),
        ),
      );
    }
    return doc.save();
  }
}
