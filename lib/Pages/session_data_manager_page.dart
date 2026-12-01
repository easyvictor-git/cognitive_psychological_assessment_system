import 'package:cognitive_psychological_assessment_system/Common/Utils/session_data_catalog.dart';
import 'package:cognitive_psychological_assessment_system/Common/Utils/report_pdf_exporter.dart';
import 'package:epstudio_sdk_flutter/epstudio_sdk_flutter.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';

enum _SelectKind { none, data, report }

class _MgrColors {
  static const Color bg = Color(0xFFF2F4F7);
  static const Color primaryBlue = Color(0xFF0066CC);
  static const Color textMain = Color(0xFF1A202C);
  static const Color textSub = Color(0xFF718096);
}

/// 本地测评会话管理：按被试/范式查看、打开目录、导出数据包。
class SessionDataManagerPage extends StatefulWidget {
  const SessionDataManagerPage({super.key});

  @override
  State<SessionDataManagerPage> createState() => _SessionDataManagerPageState();
}

class _SessionDataManagerPageState extends State<SessionDataManagerPage> {
  bool _loading = true;
  String? _error;
  List<SessionDataRecord> _all = const [];
  String _query = '';

  /// 空 = 全部范式；非空 = 多选范式 code
  final Set<String> _selectedParadigms = {};

  /// null = 同步全部；synced / pending
  String? _syncFilter;

  /// 空 = 全部被试；非空 = 多选 guineaPigId
  final Set<String> _selectedSubjects = {};
  String _docsRoot = '';
  String _exportRoot = '';

  /// 列表多选：数据包 / PDF 报告（互斥）
  _SelectKind _selectKind = _SelectKind.none;
  final Set<String> _checkedRecordKeys = {};
  bool get _selectMode => _selectKind != _SelectKind.none;
  SessionExportLayout _exportLayout = SessionExportLayout.paradigmThenSubject;
  SessionVideoExportMode _videoExportMode = SessionVideoExportMode.none;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Map<String, String> _subjectNames() {
    final map = <String, String>{};
    try {
      final raw = GlobalStates.instance.guineaPig;
      for (final entry in raw.entries) {
        final value = entry.value;
        String id = '';
        String name = '';
        try {
          id = value.id?.toString() ?? '';
        } catch (_) {
          id = entry.key.toString();
        }
        try {
          name = value.name?.toString() ?? '';
        } catch (_) {}
        if (id.isEmpty) id = entry.key.toString();
        if (id.isNotEmpty) {
          map[id] = name.isNotEmpty ? name : id;
        }
      }
    } catch (_) {}
    return map;
  }

  Future<void> _reload() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final docs = await SessionDataCatalog.documentsRoot();
      final exportRoot = await SessionDataCatalog.exportStorageRoot();
      final list =
          await SessionDataCatalog.scan(subjectNameById: _subjectNames());
      if (!mounted) return;
      setState(() {
        _docsRoot = docs;
        _exportRoot = exportRoot;
        _all = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  bool _matchSync(SessionDataRecord r) {
    if (_syncFilter == 'synced') return r.isSynced;
    if (_syncFilter == 'pending') return r.syncStatus == 0;
    return true;
  }

  bool _matchParadigm(SessionDataRecord r) {
    if (_selectedParadigms.isEmpty) return true;
    return _selectedParadigms.contains(r.paradigmCode);
  }

  bool _matchSubject(SessionDataRecord r) {
    if (_selectedSubjects.isEmpty) return true;
    return _selectedSubjects.contains(r.guineaPigId);
  }

  List<SessionDataRecord> get _filtered {
    return _all.where((r) {
      if (!_matchParadigm(r)) return false;
      if (!_matchSubject(r)) return false;
      if (!_matchSync(r)) return false;
      if (_query.trim().isNotEmpty) {
        final q = _query.trim().toLowerCase();
        final blob = [
          r.subjectName,
          r.guineaPigId,
          r.paradigmTitle,
          r.paradigmCode,
          r.sessionId,
          r.id,
          r.filePath,
        ].join(' ').toLowerCase();
        if (!blob.contains(q)) return false;
      }
      return true;
    }).toList();
  }

  /// 范式弹窗：有无数据只看「同步 + 被试」当前选择（忽略范式自身筛选）
  bool _paradigmHasData(String code) {
    return _all.any((r) {
      if (r.paradigmCode != code) return false;
      if (!_matchSync(r)) return false;
      if (!_matchSubject(r)) return false;
      return true;
    });
  }

  /// 被试弹窗：有无数据只看「同步 + 范式」；无数据则不展示
  bool _subjectHasData(String subjectId) {
    return _all.any((r) {
      if (r.guineaPigId != subjectId) return false;
      if (!_matchSync(r)) return false;
      if (!_matchParadigm(r)) return false;
      return true;
    });
  }

  Map<String, String> get _allSubjectOptions {
    final map = <String, String>{};
    for (final r in _all) {
      if (r.guineaPigId.isNotEmpty) {
        map[r.guineaPigId] = r.subjectName;
      }
    }
    return map;
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filtered;

    return Scaffold(
      backgroundColor: _MgrColors.bg,
      appBar: AppBar(
        title: const Text('数据管理'),
        backgroundColor: Colors.white,
        foregroundColor: _MgrColors.textMain,
        elevation: 0.5,
        actions: [
          IconButton(
            tooltip: '刷新',
            onPressed: _loading ? null : _reload,
            icon: const Icon(CupertinoIcons.refresh),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CupertinoActivityIndicator())
          : _error != null
              ? Center(child: Text('加载失败：$_error'))
              : Column(
                  children: [
                    _buildHeader(filtered.length),
                    _buildFilters(),
                    _buildBatchToolbar(filtered),
                    if (_selectMode) _buildSelectBar(filtered),
                    Expanded(
                      child: filtered.isEmpty
                          ? const Center(
                              child: Text(
                                '没有匹配的本地记录',
                                style: TextStyle(color: _MgrColors.textSub),
                              ),
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                              itemCount: filtered.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 10),
                              itemBuilder: (context, index) {
                                final record = filtered[index];
                                final key = _recordKey(record);
                                return _SessionCard(
                                  record: record,
                                  selectMode: _selectMode,
                                  selected: _checkedRecordKeys.contains(key),
                                  onToggleSelect: () {
                                    setState(() {
                                      if (_checkedRecordKeys.contains(key)) {
                                        _checkedRecordKeys.remove(key);
                                      } else {
                                        _checkedRecordKeys.add(key);
                                      }
                                    });
                                  },
                                  onOpen: () {
                                    if (_selectMode) {
                                      setState(() {
                                        if (_checkedRecordKeys.contains(key)) {
                                          _checkedRecordKeys.remove(key);
                                        } else {
                                          _checkedRecordKeys.add(key);
                                        }
                                      });
                                    } else {
                                      _openDetail(record);
                                    }
                                  },
                                );
                              },
                            ),
                    ),
                  ],
                ),
    );
  }

  String _recordKey(SessionDataRecord r) => '${r.localDir}/${r.id}';

  Widget _buildBatchToolbar(List<SessionDataRecord> filtered) {
    return Container(
      width: double.infinity,
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () => _toggleSelect(_SelectKind.data),
                icon: Icon(
                  _selectKind == _SelectKind.data
                      ? CupertinoIcons.xmark_circle
                      : CupertinoIcons.checkmark_square,
                  size: 16,
                ),
                label: Text(
                  _selectKind == _SelectKind.data ? '退出多选' : '多选导出',
                ),
              ),
              OutlinedButton.icon(
                onPressed: _openExportSettings,
                icon: const Icon(CupertinoIcons.gear, size: 16),
                label: Text(
                  _exportLayout == SessionExportLayout.paradigmThenSubject
                      ? '设置:范式→被试 · ${_videoExportMode.shortLabel}'
                      : '设置:被试→范式 · ${_videoExportMode.shortLabel}',
                ),
              ),
              OutlinedButton.icon(
                onPressed: () => _openDeleteBatches(
                  title: '多删导出批次',
                  hint: '勾选要删除的数据包「yyyyMMdd_n」整包目录（不可恢复）。',
                  emptyToast: '暂无数据包导出批次可删',
                  load: SessionDataCatalog.listExportBatches,
                ),
                icon: const Icon(CupertinoIcons.trash, size: 16),
                label: const Text('多删导出'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () => _toggleSelect(_SelectKind.report),
                icon: Icon(
                  _selectKind == _SelectKind.report
                      ? CupertinoIcons.xmark_circle
                      : CupertinoIcons.doc_text,
                  size: 16,
                ),
                label: Text(
                  _selectKind == _SelectKind.report ? '退出多选' : '多选导出报告',
                ),
              ),
              OutlinedButton.icon(
                onPressed: () => _openDeleteBatches(
                  title: '多删报告批次',
                  hint: '勾选要删除的报告「yyyyMMdd_n」整包目录（不可恢复）。',
                  emptyToast: '暂无报告导出批次可删',
                  load: SessionDataCatalog.listReportExportBatches,
                ),
                icon: const Icon(CupertinoIcons.trash, size: 16),
                label: const Text('多删导出报告'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _toggleSelect(_SelectKind kind) {
    setState(() {
      if (_selectKind == kind) {
        _selectKind = _SelectKind.none;
        _checkedRecordKeys.clear();
      } else {
        _selectKind = kind;
        _checkedRecordKeys.clear();
      }
    });
  }

  Widget _buildSelectBar(List<SessionDataRecord> filtered) {
    final keys = filtered.map(_recordKey).toSet();
    final selectedCount =
        _checkedRecordKeys.where((k) => keys.contains(k)).length;
    final allSelected = filtered.isNotEmpty && selectedCount == filtered.length;
    final isReport = _selectKind == _SelectKind.report;

    return Container(
      width: double.infinity,
      color: isReport ? const Color(0xFFEFFAF3) : const Color(0xFFEEF5FF),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Row(
        children: [
          TextButton(
            onPressed: filtered.isEmpty
                ? null
                : () {
                    setState(() {
                      if (allSelected) {
                        _checkedRecordKeys.removeAll(keys);
                      } else {
                        _checkedRecordKeys.addAll(keys);
                      }
                    });
                  },
            child: Text(allSelected ? '取消全选' : '全选当前列表'),
          ),
          Text(
            isReport ? '已选 $selectedCount（报告）' : '已选 $selectedCount',
            style: const TextStyle(color: _MgrColors.textSub, fontSize: 13),
          ),
          const Spacer(),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: _MgrColors.primaryBlue,
              foregroundColor: Colors.white,
            ),
            onPressed: selectedCount == 0
                ? null
                : (isReport
                    ? _batchExportSelectedReports
                    : _batchExportSelected),
            icon: Icon(
              isReport
                  ? CupertinoIcons.doc_text
                  : CupertinoIcons.square_arrow_down,
              size: 16,
            ),
            label: Text(isReport ? '批量导出报告' : '批量导出'),
          ),
        ],
      ),
    );
  }

  Future<void> _openExportSettings() async {
    final result = await showDialog<
        ({
          SessionExportLayout layout,
          SessionVideoExportMode video,
        })>(
      context: context,
      builder: (ctx) {
        var layout = _exportLayout;
        var video = _videoExportMode;
        return StatefulBuilder(
          builder: (context, setLocal) {
            return AlertDialog(
              title: const Text('导出设置'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '目录结构',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                        color: _MgrColors.textSub,
                      ),
                    ),
                    RadioListTile<SessionExportLayout>(
                      value: SessionExportLayout.paradigmThenSubject,
                      groupValue: layout,
                      title: const Text('范式 → 被试'),
                      subtitle: const Text('STROOP/张三/会话包/…'),
                      onChanged: (v) => setLocal(() => layout = v!),
                    ),
                    RadioListTile<SessionExportLayout>(
                      value: SessionExportLayout.subjectThenParadigm,
                      groupValue: layout,
                      title: const Text('被试 → 范式'),
                      subtitle: const Text('张三/STROOP/会话包/…'),
                      onChanged: (v) => setLocal(() => layout = v!),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      '视频导出',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                        color: _MgrColors.textSub,
                      ),
                    ),
                    RadioListTile<SessionVideoExportMode>(
                      value: SessionVideoExportMode.none,
                      groupValue: video,
                      title: const Text('不导出视频'),
                      subtitle: const Text('只导出行为学 / EEG（默认）'),
                      onChanged: (v) => setLocal(() => video = v!),
                    ),
                    RadioListTile<SessionVideoExportMode>(
                      value: SessionVideoExportMode.videoOnly,
                      groupValue: video,
                      title: const Text('只导出视频'),
                      subtitle: const Text(
                        '含被试/范式/sessionId/storageFolder 等配对信息，便于对接云端其它数据',
                      ),
                      onChanged: (v) => setLocal(() => video = v!),
                    ),
                    RadioListTile<SessionVideoExportMode>(
                      value: SessionVideoExportMode.all,
                      groupValue: video,
                      title: const Text('全部导出'),
                      subtitle: const Text('行为学 + EEG + 本地视频'),
                      onChanged: (v) => setLocal(() => video = v!),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      '每次导出会新建「内部存储/Documents/认知心理评估/session_exports/yyyyMMdd_n」。'
                      '视频仅本地保留、不上云；「只导出视频」时务必保留 video_pairing.json。',
                      style: TextStyle(fontSize: 12, color: _MgrColors.textSub),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('取消'),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.pop(
                    ctx,
                    (layout: layout, video: video),
                  ),
                  child: const Text('确定'),
                ),
              ],
            );
          },
        );
      },
    );
    if (result != null && mounted) {
      setState(() {
        _exportLayout = result.layout;
        _videoExportMode = result.video;
      });
    }
  }

  Future<void> _batchExportSelected() async {
    final keys = _checkedRecordKeys.toSet();
    final records =
        _filtered.where((r) => keys.contains(_recordKey(r))).toList();
    if (records.isEmpty) {
      EasyLoading.showToast('请先勾选要导出的会话');
      return;
    }
    EasyLoading.show(status: '导出中…');
    try {
      final batch = await SessionDataCatalog.exportBatch(
        records,
        layout: _exportLayout,
        videoMode: _videoExportMode,
      );
      EasyLoading.dismiss();
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('批量导出完成'),
          content: SelectableText(
            '所选记录已导出；RXWK 总清单会自动包含同会话量表、范式和质控记录。\n批次目录：\n${batch.path}',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                Clipboard.setData(ClipboardData(text: batch.path));
                EasyLoading.showToast('路径已复制');
              },
              child: const Text('复制路径'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                SessionDataCatalog.revealPath(batch.path);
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
      setState(() {
        _selectKind = _SelectKind.none;
        _checkedRecordKeys.clear();
      });
    } catch (e) {
      EasyLoading.dismiss();
      EasyLoading.showToast('导出失败：$e');
    }
  }

  Future<void> _batchExportSelectedReports() async {
    final keys = _checkedRecordKeys.toSet();
    final records =
        _filtered.where((r) => keys.contains(_recordKey(r))).toList();
    if (records.isEmpty) {
      EasyLoading.showToast('请先勾选要导出的会话');
      return;
    }
    await _runReportExport(records);
  }

  Future<void> _runReportExport(List<SessionDataRecord> records) async {
    EasyLoading.show(status: '正在生成 PDF…');
    try {
      final result = await ReportPdfExporter.export(
        context: context,
        records: records,
        onProgress: (s) => EasyLoading.show(status: s),
      );
      EasyLoading.dismiss();
      if (!mounted) return;
      final extra = result.errors.isEmpty
          ? ''
          : '\n失败 ${result.failCount} 条：\n${result.errors.take(6).join('\n')}';
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('报告导出完成'),
          content: SelectableText(
            '成功 ${result.okCount} 条$extra\n\n批次目录：\n${result.batchDir.path}',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                Clipboard.setData(
                  ClipboardData(text: result.batchDir.path),
                );
                EasyLoading.showToast('路径已复制');
              },
              child: const Text('复制路径'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                SessionDataCatalog.revealPath(result.batchDir.path);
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
      setState(() {
        _selectKind = _SelectKind.none;
        _checkedRecordKeys.clear();
      });
    } catch (e) {
      EasyLoading.dismiss();
      EasyLoading.showToast('报告导出失败：$e');
    }
  }

  Future<void> _openDeleteBatches({
    required String title,
    required String hint,
    required String emptyToast,
    required Future<List<SessionExportBatch>> Function() load,
  }) async {
    EasyLoading.show(status: '读取导出批次…');
    List<SessionExportBatch> batches;
    try {
      batches = await load();
    } catch (e) {
      EasyLoading.dismiss();
      EasyLoading.showToast('读取失败：$e');
      return;
    }
    EasyLoading.dismiss();
    if (!mounted) return;

    if (batches.isEmpty) {
      EasyLoading.showToast(emptyToast);
      return;
    }

    final selected = <String>{};
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setLocal) {
            return AlertDialog(
              title: Text(title),
              content: SizedBox(
                width: 420,
                height: 360,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hint,
                      style: const TextStyle(
                        fontSize: 12,
                        color: _MgrColors.textSub,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: ListView.builder(
                        itemCount: batches.length,
                        itemBuilder: (_, i) {
                          final b = batches[i];
                          final checked = selected.contains(b.path);
                          return CheckboxListTile(
                            dense: true,
                            value: checked,
                            title: Text(b.name),
                            subtitle: Text(
                              b.path,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 11),
                            ),
                            onChanged: (v) {
                              setLocal(() {
                                if (v == true) {
                                  selected.add(b.path);
                                } else {
                                  selected.remove(b.path);
                                }
                              });
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('取消'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red[700],
                    foregroundColor: Colors.white,
                  ),
                  onPressed:
                      selected.isEmpty ? null : () => Navigator.pop(ctx, true),
                  child: Text('下一步（已选 ${selected.length}）'),
                ),
              ],
            );
          },
        );
      },
    );
    if (confirmed != true || selected.isEmpty || !mounted) return;

    final names = batches
        .where((b) => selected.contains(b.path))
        .map((b) => b.name)
        .join('、');

    final second = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('确认删除？'),
        content: Text('将永久删除以下导出批次：\n$names'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red[700]),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('继续确认'),
          ),
        ],
      ),
    );
    if (second != true || !mounted) return;

    final controller = TextEditingController();
    final third = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('最后确认'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('请输入大写 DELETE 以删除：\n$names'),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              decoration: const InputDecoration(
                hintText: 'DELETE',
                border: OutlineInputBorder(),
              ),
              autofocus: true,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red[700]),
            onPressed: () {
              if (controller.text.trim() == 'DELETE') {
                Navigator.pop(ctx, true);
              } else {
                EasyLoading.showToast('请输入 DELETE');
              }
            },
            child: const Text('永久删除'),
          ),
        ],
      ),
    );
    if (third != true || !mounted) return;

    EasyLoading.show(status: '删除中…');
    try {
      await SessionDataCatalog.deleteExportBatches(selected);
      EasyLoading.dismiss();
      EasyLoading.showToast('已删除 ${selected.length} 个导出批次');
    } catch (e) {
      EasyLoading.dismiss();
      EasyLoading.showToast('删除失败：$e');
    }
  }

  Widget _buildHeader(int count) {
    return Container(
      width: double.infinity,
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '共 ${_all.length} 条本地会话 · 当前显示 $count 条',
            style: const TextStyle(
              fontSize: 13,
              color: _MgrColors.textSub,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _exportRoot.isEmpty
                ? ''
                : '数据包：$_exportRoot/session_exports；PDF 报告：$_exportRoot/report_exports（平板文件管理：内部存储 → Documents → 认知心理评估）',
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11, color: Colors.grey[500]),
          ),
        ],
      ),
    );
  }

  Widget _buildFilters() {
    final paradigmPickLabel = _selectedParadigms.isEmpty
        ? '范式选择'
        : '范式选择(${_selectedParadigms.length})';
    final subjectPickLabel = _selectedSubjects.isEmpty
        ? '被试选择'
        : '被试选择(${_selectedSubjects.length})';

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            decoration: InputDecoration(
              hintText: '搜索被试 / 范式 / sessionId',
              prefixIcon: const Icon(CupertinoIcons.search, size: 18),
              isDense: true,
              filled: true,
              fillColor: _MgrColors.bg,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide.none,
              ),
            ),
            onChanged: (v) => setState(() => _query = v),
          ),
          const SizedBox(height: 10),
          // 第一行：范式
          Row(
            children: [
              _chip(
                label: '全部范式',
                selected: _selectedParadigms.isEmpty,
                onTap: () => setState(() => _selectedParadigms.clear()),
              ),
              _chip(
                label: paradigmPickLabel,
                selected: _selectedParadigms.isNotEmpty,
                onTap: _openParadigmPicker,
              ),
            ],
          ),
          const SizedBox(height: 6),
          // 第二行：同步
          Row(
            children: [
              _chip(
                label: '同步:全部',
                selected: _syncFilter == null,
                onTap: () => setState(() {
                  _syncFilter = null;
                  _pruneSubjectsWithoutData();
                }),
              ),
              _chip(
                label: '已上云',
                selected: _syncFilter == 'synced',
                onTap: () => setState(() {
                  _syncFilter = 'synced';
                  _pruneSubjectsWithoutData();
                }),
              ),
              _chip(
                label: '未同步',
                selected: _syncFilter == 'pending',
                onTap: () => setState(() {
                  _syncFilter = 'pending';
                  _pruneSubjectsWithoutData();
                }),
              ),
            ],
          ),
          const SizedBox(height: 6),
          // 第三行：被试
          Row(
            children: [
              _chip(
                label: '全部被试',
                selected: _selectedSubjects.isEmpty,
                onTap: () => setState(() => _selectedSubjects.clear()),
              ),
              _chip(
                label: subjectPickLabel,
                selected: _selectedSubjects.isNotEmpty,
                onTap: _openSubjectPicker,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _chip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ChoiceChip(
        label: Text(label, style: const TextStyle(fontSize: 12)),
        selected: selected,
        onSelected: (_) => onTap(),
        selectedColor: _MgrColors.primaryBlue.withOpacity(0.15),
        labelStyle: TextStyle(
          color: selected ? _MgrColors.primaryBlue : _MgrColors.textSub,
          fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
        ),
        visualDensity: VisualDensity.compact,
      ),
    );
  }

  Future<void> _openParadigmPicker() async {
    // 全部已知范式（含当前无数据的）
    final options = <_PickOption>[];
    final byCode = <String, String>{};
    for (final e in SessionDataCatalog.paradigmDirs.entries) {
      byCode[e.value.$1] = e.value.$2;
    }
    // 也纳入扫描到但未在目录表的
    for (final r in _all) {
      byCode.putIfAbsent(r.paradigmCode, () => r.paradigmTitle);
    }
    final codes = byCode.keys.toList()..sort();
    for (final code in codes) {
      options.add(
        _PickOption(
          id: code,
          label: byCode[code] ?? code,
          subLabel: code,
          hasData: _paradigmHasData(code),
        ),
      );
    }

    final result = await showDialog<Set<String>>(
      context: context,
      builder: (ctx) => _SquareMultiPickDialog(
        title: '选择范式',
        hint: '实线=当前条件下有数据；虚线=暂无数据（仍可选）',
        options: options,
        initiallySelected: Set<String>.from(_selectedParadigms),
        hideWhenNoData: false,
      ),
    );
    if (result == null || !mounted) return;
    setState(() {
      _selectedParadigms
        ..clear()
        ..addAll(result);
      _pruneSubjectsWithoutData();
    });
  }

  void _pruneSubjectsWithoutData() {
    _selectedSubjects.removeWhere((id) => !_subjectHasData(id));
  }

  Future<void> _openSubjectPicker() async {
    final allSubjects = _allSubjectOptions;
    final options = <_PickOption>[];
    final ids = allSubjects.keys.toList()
      ..sort((a, b) => (allSubjects[a] ?? a).compareTo(allSubjects[b] ?? b));
    for (final id in ids) {
      final has = _subjectHasData(id);
      if (!has) continue; // 无数据不显示
      options.add(
        _PickOption(
          id: id,
          label: allSubjects[id] ?? id,
          subLabel: id.length > 10 ? '${id.substring(0, 8)}…' : id,
          hasData: true,
        ),
      );
    }

    if (options.isEmpty) {
      EasyLoading.showToast('当前条件下没有可选被试');
      return;
    }

    final result = await showDialog<Set<String>>(
      context: context,
      builder: (ctx) => _SquareMultiPickDialog(
        title: '选择被试',
        hint: '仅显示当前条件下有数据的被试',
        options: options,
        initiallySelected: Set<String>.from(_selectedSubjects)
          ..removeWhere((id) => !options.any((o) => o.id == id)),
        hideWhenNoData: true,
      ),
    );
    if (result == null || !mounted) return;
    setState(() {
      _selectedSubjects
        ..clear()
        ..addAll(result);
    });
  }

  Future<void> _openDetail(SessionDataRecord record) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.72,
          minChildSize: 0.45,
          maxChildSize: 0.95,
          builder: (context, controller) {
            return _SessionDetailSheet(
              record: record,
              scrollController: controller,
              exportLayout: _exportLayout,
              videoExportMode: _videoExportMode,
              onExported: () {},
            );
          },
        );
      },
    );
  }
}

class _PickOption {
  const _PickOption({
    required this.id,
    required this.label,
    required this.subLabel,
    required this.hasData,
  });
  final String id;
  final String label;
  final String subLabel;
  final bool hasData;
}

/// 方形多选弹窗：有数据实线框，无数据虚线框（被试侧可不展示无数据项）
class _SquareMultiPickDialog extends StatefulWidget {
  const _SquareMultiPickDialog({
    required this.title,
    required this.hint,
    required this.options,
    required this.initiallySelected,
    required this.hideWhenNoData,
  });

  final String title;
  final String hint;
  final List<_PickOption> options;
  final Set<String> initiallySelected;
  final bool hideWhenNoData;

  @override
  State<_SquareMultiPickDialog> createState() => _SquareMultiPickDialogState();
}

class _SquareMultiPickDialogState extends State<_SquareMultiPickDialog> {
  late final Set<String> _selected;

  @override
  void initState() {
    super.initState();
    _selected = Set<String>.from(widget.initiallySelected);
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.hideWhenNoData
        ? widget.options.where((o) => o.hasData).toList()
        : widget.options;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420, maxHeight: 520),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.title,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: _MgrColors.textMain,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                widget.hint,
                style: const TextStyle(fontSize: 12, color: _MgrColors.textSub),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: GridView.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    childAspectRatio: 1.15,
                  ),
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final opt = items[index];
                    final selected = _selected.contains(opt.id);
                    return _PickTile(
                      option: opt,
                      selected: selected,
                      onTap: () {
                        setState(() {
                          if (selected) {
                            _selected.remove(opt.id);
                          } else {
                            _selected.add(opt.id);
                          }
                        });
                      },
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  TextButton(
                    onPressed: () => setState(() => _selected.clear()),
                    child: const Text('清空'),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('取消'),
                  ),
                  const SizedBox(width: 4),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _MgrColors.primaryBlue,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () => Navigator.pop(context, _selected),
                    child: const Text('确定'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PickTile extends StatelessWidget {
  const _PickTile({
    required this.option,
    required this.selected,
    required this.onTap,
  });

  final _PickOption option;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dashed = !option.hasData;
    final borderColor = selected
        ? _MgrColors.primaryBlue
        : (dashed ? _MgrColors.textSub : const Color(0xFFCBD5E0));
    final bg =
        selected ? _MgrColors.primaryBlue.withOpacity(0.08) : Colors.white;

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: CustomPaint(
          painter: dashed
              ? _DashedRRectPainter(
                  color: borderColor,
                  radius: 10,
                  strokeWidth: selected ? 1.8 : 1.2,
                )
              : null,
          child: Container(
            decoration: dashed
                ? null
                : BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: borderColor,
                      width: selected ? 1.8 : 1,
                    ),
                  ),
            padding: const EdgeInsets.all(8),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  option.label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color:
                        selected ? _MgrColors.primaryBlue : _MgrColors.textMain,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  option.subLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10,
                    color: dashed ? _MgrColors.textSub : Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DashedRRectPainter extends CustomPainter {
  _DashedRRectPainter({
    required this.color,
    required this.radius,
    required this.strokeWidth,
  });

  final Color color;
  final double radius;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(strokeWidth / 2, strokeWidth / 2, size.width - strokeWidth,
          size.height - strokeWidth),
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      const dash = 4.0;
      const gap = 3.0;
      while (distance < metric.length) {
        final next = distance + dash;
        canvas.drawPath(
          metric.extractPath(distance, next.clamp(0, metric.length)),
          paint,
        );
        distance = next + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRRectPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.radius != radius ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}

class _SessionCard extends StatelessWidget {
  const _SessionCard({
    required this.record,
    required this.onOpen,
    this.selectMode = false,
    this.selected = false,
    this.onToggleSelect,
  });

  final SessionDataRecord record;
  final VoidCallback onOpen;
  final bool selectMode;
  final bool selected;
  final VoidCallback? onToggleSelect;

  @override
  Widget build(BuildContext context) {
    final time = SessionDataCatalog.formatDateTime(record.sortTime);
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (selectMode) ...[
                    Checkbox(
                      value: selected,
                      onChanged: (_) => onToggleSelect?.call(),
                      visualDensity: VisualDensity.compact,
                    ),
                    const SizedBox(width: 4),
                  ],
                  Expanded(
                    child: Text(
                      '${record.paradigmTitle} · ${record.paradigmCode}',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: _MgrColors.textMain,
                      ),
                    ),
                  ),
                  _StatusPill(
                    label: record.syncLabel,
                    ok: record.isSynced,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                '被试：${record.subjectName}',
                style: const TextStyle(fontSize: 13, color: _MgrColors.textSub),
              ),
              const SizedBox(height: 2),
              Text(
                '时间：$time',
                style: const TextStyle(fontSize: 13, color: _MgrColors.textSub),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Icon(
                    CupertinoIcons.waveform_path_ecg,
                    size: 14,
                    color: record.hasLocalEeg
                        ? _MgrColors.primaryBlue
                        : Colors.grey,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    record.eegBlocks.isEmpty
                        ? 'EEG 路径未关联（未必没录）'
                        : 'EEG ${record.eegBlocks.length} 块'
                            '${record.hasLocalEeg ? '（本地可打开）' : '（本地目录缺失）'}'
                            '${record.hasLocalVideo ? ' · 有视频' : ''}',
                    style: TextStyle(
                      fontSize: 12,
                      color: record.hasLocalEeg
                          ? _MgrColors.primaryBlue
                          : Colors.grey[600],
                    ),
                  ),
                  const Spacer(),
                  const Icon(CupertinoIcons.chevron_right,
                      size: 14, color: Colors.grey),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label, required this.ok});
  final String label;
  final bool ok;

  @override
  Widget build(BuildContext context) {
    final color = ok ? const Color(0xFF1B7F4E) : const Color(0xFFB35A00);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style:
            TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _SessionDetailSheet extends StatefulWidget {
  const _SessionDetailSheet({
    required this.record,
    required this.scrollController,
    required this.onExported,
    required this.exportLayout,
    required this.videoExportMode,
  });

  final SessionDataRecord record;
  final ScrollController scrollController;
  final VoidCallback onExported;
  final SessionExportLayout exportLayout;
  final SessionVideoExportMode videoExportMode;

  @override
  State<_SessionDetailSheet> createState() => _SessionDetailSheetState();
}

class _SessionDetailSheetState extends State<_SessionDetailSheet> {
  bool _exporting = false;

  SessionDataRecord get record => widget.record;

  Future<void> _copy(String text, String tip) async {
    await Clipboard.setData(ClipboardData(text: text));
    EasyLoading.showToast(tip);
  }

  Future<void> _reveal(String path) async {
    final ok = await SessionDataCatalog.revealPath(path);
    if (!mounted) return;
    EasyLoading.showToast(
      ok
          ? (Theme.of(context).platform == TargetPlatform.android ||
                  Theme.of(context).platform == TargetPlatform.iOS
              ? '路径已复制'
              : '已尝试打开')
          : '无法打开，已尝试复制路径',
    );
  }

  Future<void> _export() async {
    setState(() => _exporting = true);
    try {
      final batch = await SessionDataCatalog.exportBatch(
        [record],
        layout: widget.exportLayout,
        videoMode: widget.videoExportMode,
      );
      widget.onExported();
      if (!mounted) return;
      EasyLoading.showToast('已导出');
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('导出完成'),
          content: SelectableText('批次目录：\n${batch.path}'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _copy(batch.path, '路径已复制');
              },
              child: const Text('复制路径'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _reveal(batch.path);
              },
              child: const Text('打开目录'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('关闭'),
            ),
          ],
        ),
      );
    } catch (e) {
      EasyLoading.showToast('导出失败：$e');
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = record;
    return ListView(
      controller: widget.scrollController,
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      children: [
        Center(
          child: Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          '${r.paradigmTitle}（${r.paradigmCode}）',
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: _MgrColors.textMain,
          ),
        ),
        const SizedBox(height: 8),
        _kv('被试', r.subjectName),
        _kv('被试 ID', r.guineaPigId.isEmpty ? '—' : r.guineaPigId),
        _kv('Session ID', r.sessionId.isEmpty ? '—' : r.sessionId),
        _kv('本地记录 ID', r.id),
        _kv('开始', SessionDataCatalog.formatDateTime(r.startTime)),
        _kv('结束', SessionDataCatalog.formatDateTime(r.endTime)),
        _kv('创建', SessionDataCatalog.formatDateTime(r.createdAt)),
        _kv('同步', r.syncLabel),
        _kv('云端表', r.cloudTable),
        const SizedBox(height: 12),
        const Text('行为学文件', style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        _pathBox(r.filePath),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: () => _reveal(r.filePath),
              icon: const Icon(CupertinoIcons.folder, size: 16),
              label: const Text('打开行为文件位置'),
            ),
            OutlinedButton.icon(
              onPressed: () => _copy(r.filePath, '路径已复制'),
              icon: const Icon(CupertinoIcons.doc_on_doc, size: 16),
              label: const Text('复制路径'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        const Text('EEG 录制目录', style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        if (r.eegBlocks.isEmpty)
          const Text(
            '未找到可关联的 EEG 路径索引。\n'
            '这通常不代表没录脑电：脑电在 SDK 录制目录，行为学 JSON 以前没写 storagePath。\n'
            '请点右上角刷新；若仍没有，再完整跑一次该范式（新版本会回写路径）。'
            '云端一般仍有 record/<folder>/。',
            style:
                TextStyle(fontSize: 12, color: _MgrColors.textSub, height: 1.4),
          )
        else
          ...r.eegBlocks.map((b) {
            final path = b.storagePath ?? '';
            return Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: _MgrColors.bg,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Block ${b.blockIndex ?? '?'}'
                    '${b.localExists ? ' · 本地存在' : ' · 本地缺失'}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  if (path.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    SelectableText(path, style: const TextStyle(fontSize: 11)),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      children: [
                        TextButton(
                          onPressed: b.localExists ? () => _reveal(path) : null,
                          child: const Text('打开'),
                        ),
                        TextButton(
                          onPressed: () => _copy(path, '路径已复制'),
                          child: const Text('复制'),
                        ),
                      ],
                    ),
                  ],
                  if (b.cloudStoragePrefix != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      '云端：${b.cloudStoragePrefix}',
                      style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                    ),
                  ],
                ],
              ),
            );
          }),
        if (r.cloudStoragePrefixes.isNotEmpty) ...[
          const SizedBox(height: 8),
          const Text('云端 Storage 前缀',
              style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          ...r.cloudStoragePrefixes.map(
            (p) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: SelectableText(p, style: const TextStyle(fontSize: 12)),
            ),
          ),
        ],
        const SizedBox(height: 18),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: _MgrColors.primaryBlue,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            onPressed: _exporting ? null : _export,
            icon: _exporting
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(CupertinoIcons.square_arrow_down),
            label: Text(_exporting
                ? '导出中…'
                : (record.paradigmCode == 'COGNITIVE_BATTERY' &&
                        record.comboProtocolId == 'combo_rxwk_breast_study'
                    ? '导出 RXWK 整套（含量表）'
                    : '导出数据包（结果 + EEG）')),
          ),
        ),
      ],
    );
  }

  Widget _kv(String k, String v) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 88,
            child: Text(k, style: const TextStyle(color: _MgrColors.textSub)),
          ),
          Expanded(
            child: SelectableText(
              v,
              style: const TextStyle(color: _MgrColors.textMain),
            ),
          ),
        ],
      ),
    );
  }

  Widget _pathBox(String path) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: _MgrColors.bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: SelectableText(path, style: const TextStyle(fontSize: 11)),
    );
  }
}
