import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';

import '../Common/Utils/cloud_download_report_catalog.dart';
import '../Common/Utils/report_pdf_exporter.dart';
import '../Common/Utils/session_data_catalog.dart';

/// Windows / 电脑端：扫描云端下载根目录，批量生成与 App 同款 PDF。
class CloudBatchReportPage extends StatefulWidget {
  const CloudBatchReportPage({super.key});

  @override
  State<CloudBatchReportPage> createState() => _CloudBatchReportPageState();
}

class _CloudBatchReportPageState extends State<CloudBatchReportPage> {
  final _rootCtrl = TextEditingController(
    text: r'F:\denoise\data_for_all\date_cloud_cog',
  );
  List<CloudDownloadSession> _sessions = const [];
  final _selected = <String>{};
  String _status = '';
  bool _busy = false;

  @override
  void dispose() {
    _rootCtrl.dispose();
    super.dispose();
  }

  String _key(CloudDownloadSession s) =>
      '${s.record.subjectName}|${s.record.paradigmCode}|${s.record.sessionId}';

  Future<void> _scan() async {
    setState(() {
      _busy = true;
      _status = '扫描中…';
      _sessions = const [];
      _selected.clear();
    });
    try {
      final list = await CloudDownloadReportCatalog.scan(_rootCtrl.text.trim());
      setState(() {
        _sessions = list;
        _selected.addAll(list.map(_key));
        _status = '找到 ${list.length} 个可出报告会话';
      });
    } catch (e) {
      setState(() => _status = '扫描失败：$e');
    } finally {
      setState(() => _busy = false);
    }
  }

  Future<void> _export() async {
    final picked = _sessions.where((s) => _selected.contains(_key(s))).toList();
    if (picked.isEmpty) {
      EasyLoading.showToast('请先勾选要生成的会话');
      return;
    }
    setState(() => _busy = true);
    EasyLoading.show(status: '生成报告…');
    try {
      final result = await ReportPdfExporter.exportBesideSource(
        context: context,
        sessions: picked,
        onProgress: (s) {
          if (!mounted) return;
          setState(() => _status = s);
          EasyLoading.show(status: s);
        },
      );
      EasyLoading.dismiss();
      if (!mounted) return;
      final extra = result.errors.isEmpty
          ? ''
          : '\n\n失败 ${result.failCount}：\n${result.errors.take(8).join('\n')}';
      setState(() {
        _status =
            '完成：成功 ${result.okCount}，失败 ${result.failCount}。PDF 已写入各范式会话目录。';
      });
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('批量报告完成'),
          content: SelectableText(
            '成功 ${result.okCount} 条$extra\n\n示例目录：\n${result.batchDir.path}',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: result.batchDir.path));
                Navigator.pop(ctx);
              },
              child: const Text('复制路径'),
            ),
            TextButton(
              onPressed: () {
                SessionDataCatalog.revealPath(result.batchDir.path);
                Navigator.pop(ctx);
              },
              child: const Text('打开目录'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('关闭'),
            ),
          ],
        ),
      );
    } catch (e) {
      EasyLoading.dismiss();
      if (mounted) setState(() => _status = '导出失败：$e');
      EasyLoading.showError('$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bySubject = <String, List<CloudDownloadSession>>{};
    for (final s in _sessions) {
      bySubject.putIfAbsent(s.record.subjectName, () => []).add(s);
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('云端下载 → App 报告'),
        actions: [
          TextButton(
            onPressed: _busy ? null : _scan,
            child: const Text('扫描', style: TextStyle(color: Colors.white)),
          ),
          TextButton(
            onPressed: _busy || _selected.isEmpty ? null : _export,
            child: const Text('生成 PDF', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _rootCtrl,
              decoration: const InputDecoration(
                labelText: '云端下载根目录',
                border: OutlineInputBorder(),
                helperText: r'例如 F:\denoise\data_for_all\date_cloud_cog',
              ),
            ),
            const SizedBox(height: 12),
            Text(
              _status.isEmpty
                  ? '先点「扫描」，再勾选需要的范式，点「生成 PDF」。'
                  : _status,
              style: TextStyle(
                color: _status.contains('失败')
                    ? Colors.red[700]
                    : Colors.grey[800],
              ),
            ),
            const SizedBox(height: 8),
            if (_sessions.isNotEmpty)
              Row(
                children: [
                  TextButton(
                    onPressed: _busy
                        ? null
                        : () => setState(
                              () => _selected.addAll(_sessions.map(_key)),
                            ),
                    child: const Text('全选'),
                  ),
                  TextButton(
                    onPressed: _busy ? null : () => setState(_selected.clear),
                    child: const Text('清空'),
                  ),
                  Text(
                    '已选 ${_selected.length} / ${_sessions.length}',
                    style: const TextStyle(color: Colors.black54),
                  ),
                ],
              ),
            const SizedBox(height: 8),
            Expanded(
              child: _sessions.isEmpty
                  ? const Center(child: Text('尚未扫描到会话'))
                  : ListView(
                      children: [
                        for (final entry in bySubject.entries) ...[
                          Padding(
                            padding: const EdgeInsets.only(top: 12, bottom: 4),
                            child: Text(
                              entry.key,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          for (final s in entry.value)
                            CheckboxListTile(
                              dense: true,
                              value: _selected.contains(_key(s)),
                              onChanged: _busy
                                  ? null
                                  : (v) {
                                      setState(() {
                                        final k = _key(s);
                                        if (v == true) {
                                          _selected.add(k);
                                        } else {
                                          _selected.remove(k);
                                        }
                                      });
                                    },
                              title: Text(
                                '${s.record.paradigmTitle} (${s.record.paradigmCode})',
                              ),
                              subtitle: Text(
                                '${s.record.sessionId}\n${s.sessionDir}',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              secondary: Icon(
                                s.record.hasLocalEeg
                                    ? Icons.memory
                                    : Icons.warning_amber,
                                color: s.record.hasLocalEeg
                                    ? Colors.green
                                    : Colors.orange,
                              ),
                            ),
                        ],
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
