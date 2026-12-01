import 'dart:convert';
import 'dart:io';

import 'package:cognitive_psychological_assessment_system/Common/Utils/session_data_catalog.dart';

/// 云端下载目录 → [SessionDataRecord]，供 App 同款 PDF 批量生成。
///
/// 期望布局：
/// ```
/// <root>/<subject>/SIXTH_HOSPITAL/combo_*/<PARADIGM>/<session>/
///   <PARADIGM>_<subject>.json
///   export_manifest.json
///   block_1/*.csv
/// ```
class CloudDownloadReportCatalog {
  CloudDownloadReportCatalog._();

  /// 有打印报告壳的范式（六院正式版关心的行为范式）。
  static const Map<String, String> printableTitles = {
    'GONOGO': '快速刹车',
    'STROOP': '色词干扰',
    'RVP': '数字哨兵',
    'CGT': '剑桥赌博',
    'WCST': '威斯康星分类',
    'NBACK': '工作记忆',
    'SWM': '空间工作记忆',
    'MOT': '多目标追踪',
    'SST': '停止信号',
    'FLANKER': '箭头冲突',
    'PAL': '配对联结学习',
    'DMS': '延迟匹配',
    'DOTPROBE': '点探测',
    'TMT': '连线任务',
    'IGT': '爱荷华赌博',
    'RT': '反应时间',
    'MOTOR': '运动控制',
    'SOC': '剑桥袜袋',
    'RAVEN': '瑞文矩阵',
    'PHQ9': 'PHQ-9 抑郁症筛查',
    'GAD7': 'GAD-7 焦虑筛查',
  };

  static Future<List<CloudDownloadSession>> scan(String rootPath) async {
    final root = Directory(rootPath);
    if (!await root.exists()) {
      throw StateError('下载根目录不存在：$rootPath');
    }

    final out = <CloudDownloadSession>[];
    await for (final subjectEntity in root.list()) {
      if (subjectEntity is! Directory) continue;
      final subjectName =
          subjectEntity.uri.pathSegments.where((s) => s.isNotEmpty).last;
      await for (final mid in subjectEntity.list(recursive: false)) {
        if (mid is! Directory) continue;
        // …/SIXTH_HOSPITAL 或直接 combo_*
        final comboDirs = <Directory>[];
        final name = _dirName(mid);
        if (name.startsWith('combo_')) {
          comboDirs.add(mid);
        } else {
          await for (final c in mid.list()) {
            if (c is Directory && _dirName(c).startsWith('combo_')) {
              comboDirs.add(c);
            }
          }
        }
        for (final combo in comboDirs) {
          out.addAll(await _scanCombo(combo, subjectName));
        }
      }
    }

    out.sort((a, b) {
      final s = a.record.subjectName.compareTo(b.record.subjectName);
      if (s != 0) return s;
      final p = a.record.paradigmCode.compareTo(b.record.paradigmCode);
      if (p != 0) return p;
      return a.record.sessionId.compareTo(b.record.sessionId);
    });
    return out;
  }

  static Future<List<CloudDownloadSession>> _scanCombo(
    Directory comboDir,
    String fallbackSubject,
  ) async {
    final sessions = <CloudDownloadSession>[];
    await for (final paradigmDir in comboDir.list()) {
      if (paradigmDir is! Directory) continue;
      final code = _dirName(paradigmDir).toUpperCase();
      final title = printableTitles[code];
      if (title == null) continue;

      await for (final sessionDir in paradigmDir.list()) {
        if (sessionDir is! Directory) continue;
        final jsonFile = await _findBehavioralJson(sessionDir, code);
        if (jsonFile == null) continue;

        try {
          final raw = jsonDecode(await jsonFile.readAsString());
          if (raw is! Map) continue;
          final data = Map<String, dynamic>.from(raw);
          final manifest = await _readManifest(sessionDir);
          final subjectName = manifest?['subjectName']?.toString() ??
              data['subject']?.toString() ??
              fallbackSubject;
          String guineaPigId = manifest?['subjectId']?.toString() ??
              data['guinea_pig_id']?.toString() ??
              '';
          if (guineaPigId.isEmpty && data['meta'] is Map) {
            guineaPigId =
                (data['meta'] as Map)['guineaPigId']?.toString() ?? '';
          }
          final sessionId = data['session_id']?.toString() ??
              data['sessionId']?.toString() ??
              manifest?['sessionId']?.toString() ??
              _dirName(sessionDir);
          final id = data['cloud_record_id']?.toString() ??
              data['id']?.toString() ??
              '${code}_$sessionId';

          final eegBlocks = await _resolveBlocks(sessionDir, data, manifest);
          final (start, end) = _timeRange(data);

          // 统一成 ReportFromLocal 更易读的字段。
          data.putIfAbsent('session_meta', () => data['meta'] ?? const {});
          data.putIfAbsent('guinea_pig_id', () => guineaPigId);
          data.putIfAbsent('session_id', () => sessionId);
          if (start != null) data.putIfAbsent('start_time', () => start);
          if (end != null) data.putIfAbsent('end_time', () => end);

          final record = SessionDataRecord(
            id: id,
            paradigmCode: code,
            paradigmTitle: title,
            localDir: sessionDir.path,
            filePath: jsonFile.path,
            guineaPigId: guineaPigId,
            subjectName: subjectName,
            sessionId: sessionId,
            createdAt: start != null
                ? DateTime.fromMillisecondsSinceEpoch(start)
                : null,
            startTime: start != null
                ? DateTime.fromMillisecondsSinceEpoch(start)
                : null,
            endTime:
                end != null ? DateTime.fromMillisecondsSinceEpoch(end) : null,
            syncStatus: 1,
            cloudTable: 't_behavioral_records',
            eegBlocks: eegBlocks,
            cloudStoragePrefixes: eegBlocks
                .map((b) => b.cloudStoragePrefix)
                .whereType<String>()
                .where((s) => s.isNotEmpty)
                .toList(),
            raw: data,
          );
          sessions.add(CloudDownloadSession(
            record: record,
            sessionDir: sessionDir.path,
            comboDir: comboDir.path,
          ));
        } catch (_) {
          // skip corrupt session
        }
      }
    }
    return sessions;
  }

  static Future<File?> _findBehavioralJson(
      Directory sessionDir, String code) async {
    File? best;
    await for (final e in sessionDir.list()) {
      if (e is! File) continue;
      final name = e.uri.pathSegments.last;
      if (!name.toLowerCase().endsWith('.json')) continue;
      if (name == 'export_manifest.json' || name == 'eeg_block_map.json') {
        continue;
      }
      if (name.toUpperCase().startsWith('${code}_')) {
        return e;
      }
      best ??= e;
    }
    return best;
  }

  static Future<Map<String, dynamic>?> _readManifest(
      Directory sessionDir) async {
    final f =
        File('${sessionDir.path}${Platform.pathSeparator}export_manifest.json');
    if (!await f.exists()) return null;
    try {
      final raw = jsonDecode(await f.readAsString());
      if (raw is Map) return Map<String, dynamic>.from(raw);
    } catch (_) {}
    return null;
  }

  static Future<List<SessionEegBlock>> _resolveBlocks(
    Directory sessionDir,
    Map<String, dynamic> data,
    Map<String, dynamic>? manifest,
  ) async {
    final out = <SessionEegBlock>[];
    final seen = <int>{};

    Future<void> add(int index, {String? folder, String? prefix}) async {
      if (!seen.add(index)) return;
      final blockDir = Directory(
        '${sessionDir.path}${Platform.pathSeparator}block_$index',
      );
      final exists = await blockDir.exists();
      out.add(SessionEegBlock(
        blockIndex: index,
        storagePath: exists ? blockDir.path : null,
        storageFolder: folder,
        cloudStoragePrefix: prefix,
        localExists: exists,
      ));
    }

    final meta = data['meta'] is Map
        ? Map<String, dynamic>.from(data['meta'] as Map)
        : <String, dynamic>{};
    final manifests = meta['eegBlockManifests'];
    if (manifests is List) {
      for (final item in manifests) {
        if (item is! Map) continue;
        final m = Map<String, dynamic>.from(item);
        final idx = (m['blockIndex'] as num?)?.toInt() ?? 1;
        await add(
          idx,
          folder: m['storageFolder']?.toString(),
          prefix: m['cloudStoragePrefix']?.toString(),
        );
      }
    }

    final eegBlocks = manifest?['eegBlocks'];
    if (eegBlocks is List) {
      for (final item in eegBlocks) {
        if (item is! Map) continue;
        final m = Map<String, dynamic>.from(item);
        final idx = (m['blockIndex'] as num?)?.toInt() ?? 1;
        await add(
          idx,
          folder: m['storageFolder']?.toString(),
          prefix: m['cloudStoragePrefix']?.toString(),
        );
      }
    }

    // 兜底：扫描 block_* 目录
    await for (final e in sessionDir.list()) {
      if (e is! Directory) continue;
      final name = _dirName(e);
      final match =
          RegExp(r'^block_(\d+)$', caseSensitive: false).firstMatch(name);
      if (match == null) continue;
      await add(int.parse(match.group(1)!));
    }

    if (out.isEmpty) {
      out.add(SessionEegBlock(
        blockIndex: 1,
        storagePath: null,
        storageFolder: null,
        cloudStoragePrefix: null,
        localExists: false,
      ));
    }
    out.sort((a, b) => (a.blockIndex ?? 0).compareTo(b.blockIndex ?? 0));
    return out;
  }

  static (int?, int?) _timeRange(Map<String, dynamic> data) {
    final trials = data['trials'] ?? data['trial_data'];
    if (trials is! List || trials.isEmpty) return (null, null);
    int? minOnset;
    int? maxEnd;
    for (final t in trials) {
      if (t is! Map) continue;
      final onset = (t['stimulusOnset'] as num?)?.toInt() ??
          (t['onsetMs'] as num?)?.toInt();
      final end = (t['trialEnd'] as num?)?.toInt() ?? onset;
      if (onset != null) {
        minOnset =
            minOnset == null ? onset : (onset < minOnset ? onset : minOnset);
      }
      if (end != null) {
        maxEnd = maxEnd == null ? end : (end > maxEnd ? end : maxEnd);
      }
    }
    return (minOnset, maxEnd);
  }

  static String _dirName(Directory d) {
    final segs = d.uri.pathSegments.where((s) => s.isNotEmpty).toList();
    return segs.isEmpty ? d.path : segs.last;
  }
}

class CloudDownloadSession {
  CloudDownloadSession({
    required this.record,
    required this.sessionDir,
    required this.comboDir,
  });

  final SessionDataRecord record;
  final String sessionDir;
  final String comboDir;
}
