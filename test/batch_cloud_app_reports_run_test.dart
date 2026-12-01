import 'dart:io';

import 'package:cognitive_psychological_assessment_system/Common/Utils/cloud_download_report_catalog.dart';
import 'package:cognitive_psychological_assessment_system/Common/Utils/report_pdf_exporter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// 在测试绑定里真实跑一遍截图→PDF，写入云端下载目录。
/// 用法：
///   flutter test test/batch_cloud_app_reports_run_test.dart --reporter expanded
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('batch export App PDFs beside cloud download sessions',
      (tester) async {
    const root = r'F:\denoise\data_for_all\date_cloud_cog';
    expect(Directory(root).existsSync(), isTrue, reason: '下载根目录不存在');

    final sessions = await CloudDownloadReportCatalog.scan(root);
    expect(sessions, isNotEmpty, reason: '未扫到可出报告会话');
    // ignore: avoid_print
    print('扫描到 ${sessions.length} 个会话');

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 800,
            height: 600,
            child: Center(child: Text('batch-report-host')),
          ),
        ),
      ),
    );
    await tester.pump();

    final ctx = tester.element(find.text('batch-report-host'));
    final result = await ReportPdfExporter.exportBesideSource(
      context: ctx,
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

    expect(result.okCount, greaterThan(0));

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
    expect(pdfCount, greaterThan(0));
    expect(result.failCount, 0,
        reason: '有失败会话：\n${result.errors.join('\n')}');
  }, timeout: const Timeout(Duration(minutes: 45)));
}
