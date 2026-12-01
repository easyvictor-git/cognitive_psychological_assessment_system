import 'dart:io';

import 'package:cognitive_psychological_assessment_system/Common/Utils/cloud_download_report_catalog.dart';
import 'package:cognitive_psychological_assessment_system/Common/Utils/report_pdf_headless_exporter.dart';
import 'package:flutter_test/flutter_test.dart';

/// 电脑批处理：无 GUI 截图，直接把 App 同源报告 PDF 写到下载目录。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('headless batch export App PDFs to cloud download folders', () async {
    const root = r'F:\denoise\data_for_all\date_cloud_cog';
    expect(Directory(root).existsSync(), isTrue);

    final sessions = await CloudDownloadReportCatalog.scan(root);
    // ignore: avoid_print
    print('扫描到 ${sessions.length} 个会话');
    expect(sessions.length, greaterThanOrEqualTo(5));

    final result = await ReportPdfHeadlessExporter.exportBesideSource(
      sessions: sessions,
      onProgress: (s) {
        // ignore: avoid_print
        print(s);
      },
    );

    // ignore: avoid_print
    print('完成 ok=${result.okCount} fail=${result.failCount}');
    for (final e in result.errors) {
      // ignore: avoid_print
      print('FAIL: $e');
    }

    var pdfCount = 0;
    for (final s in sessions) {
      final dir = Directory(s.sessionDir);
      if (!dir.existsSync()) continue;
      for (final f in dir.listSync()) {
        if (f is File &&
            f.path.toLowerCase().endsWith('.pdf') &&
            f.uri.pathSegments.last.contains('App报告')) {
          pdfCount++;
          // ignore: avoid_print
          print('PDF: ${f.path}');
        }
      }
    }

    expect(result.okCount, sessions.length,
        reason: '失败：\n${result.errors.join('\n')}');
    expect(result.failCount, 0);
    expect(pdfCount, greaterThanOrEqualTo(sessions.length));
  }, timeout: const Timeout(Duration(minutes: 45)));
}
