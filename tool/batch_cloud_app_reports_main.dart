import 'package:cognitive_psychological_assessment_system/Common/Utils/cloud_download_report_catalog.dart';
import 'package:cognitive_psychological_assessment_system/Common/Utils/report_pdf_exporter.dart';
import 'package:flutter/material.dart';

/// 独立 Windows 入口：启动后用 App 同款截图报告批量出 PDF。
///
/// ```bash
/// flutter run -d windows -t tool/batch_cloud_app_reports_main.dart
/// ```
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const _BatchApp());
}

class _BatchApp extends StatelessWidget {
  const _BatchApp();

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: _BatchHome(),
    );
  }
}

class _BatchHome extends StatefulWidget {
  const _BatchHome();

  @override
  State<_BatchHome> createState() => _BatchHomeState();
}

class _BatchHomeState extends State<_BatchHome> {
  static const root = r'F:\denoise\data_for_all\date_cloud_cog';
  String _log = '准备中…';
  bool _done = false;
  int _ok = 0;
  int _fail = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _run());
  }

  Future<void> _run() async {
    try {
      setState(() => _log = '扫描 $root …');
      final sessions = await CloudDownloadReportCatalog.scan(root);
      setState(() => _log = '找到 ${sessions.length} 个会话，开始截图生成 PDF…');
      if (!mounted) return;
      final result = await ReportPdfExporter.exportBesideSource(
        context: context,
        sessions: sessions,
        onProgress: (s) {
          if (mounted) setState(() => _log = s);
          // ignore: avoid_print
          print(s);
        },
      );
      _ok = result.okCount;
      _fail = result.failCount;
      final buf = StringBuffer()
        ..writeln('完成：成功 $_ok，失败 $_fail')
        ..writeln('PDF 已写入各范式会话目录（App 截图版）');
      for (final e in result.errors) {
        buf.writeln('FAIL: $e');
        // ignore: avoid_print
        print('FAIL: $e');
      }
      setState(() {
        _log = buf.toString();
        _done = true;
      });
      // ignore: avoid_print
      print(buf);
      // ignore: avoid_print
      print('BATCH_EXIT ok=$_ok fail=$_fail');
    } catch (e, st) {
      setState(() {
        _log = '失败：$e\n$st';
        _done = true;
      });
      // ignore: avoid_print
      print('BATCH FATAL: $e\n$st');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _done ? '批量报告已结束' : '正在用 App 报告页截图生成 PDF…',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: SingleChildScrollView(
                child: Text(_log, style: const TextStyle(fontSize: 14, height: 1.4)),
              ),
            ),
            if (!_done) const LinearProgressIndicator(),
            if (_done)
              Text(
                'ok=$_ok fail=$_fail',
                style: TextStyle(
                  color: _fail == 0 ? Colors.green[800] : Colors.red[800],
                  fontWeight: FontWeight.w600,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
