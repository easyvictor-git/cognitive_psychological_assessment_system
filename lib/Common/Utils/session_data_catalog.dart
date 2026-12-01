import 'dart:convert';
import 'dart:io';

import 'package:epstudio_sdk_flutter/epstudio_sdk_flutter.dart' show FileUtil;
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

import 'paradigm_eeg_session_tracker.dart';
import 'local_video_keep.dart';
import 'research_combo_protocols.dart';
import '../../Controller/clinical_scale_record_controller.dart';

/// 导出批次内目录层级。
enum SessionExportLayout {
  /// 范式 / 被试 / 会话包
  paradigmThenSubject,

  /// 被试 / 范式 / 会话包
  subjectThenParadigm,
}

/// 导出时视频处理策略。
enum SessionVideoExportMode {
  /// 不导出视频（默认；其它数据照常）
  none,

  /// 只导出视频 + 配对元数据（供与云端其它数据脚本合并）
  videoOnly,

  /// 行为 / EEG / 视频全部导出
  all,
}

extension SessionVideoExportModeX on SessionVideoExportMode {
  String get label {
    switch (this) {
      case SessionVideoExportMode.none:
        return '不导出视频';
      case SessionVideoExportMode.videoOnly:
        return '只导出视频';
      case SessionVideoExportMode.all:
        return '全部导出';
    }
  }

  String get shortLabel {
    switch (this) {
      case SessionVideoExportMode.none:
        return '视频:关';
      case SessionVideoExportMode.videoOnly:
        return '视频:仅';
      case SessionVideoExportMode.all:
        return '视频:全';
    }
  }
}

/// 一次导出批次目录信息（如 `20260817_1`）
class SessionExportBatch {
  SessionExportBatch({
    required this.name,
    required this.path,
    required this.modifiedAt,
  });

  final String name;
  final String path;
  final DateTime? modifiedAt;
}

/// 本地测评会话目录项（行为学 JSON + 可选 EEG 文件夹）。
class SessionDataRecord {
  SessionDataRecord({
    required this.id,
    required this.paradigmCode,
    required this.paradigmTitle,
    required this.localDir,
    required this.filePath,
    required this.guineaPigId,
    required this.subjectName,
    required this.sessionId,
    required this.createdAt,
    required this.startTime,
    required this.endTime,
    required this.syncStatus,
    required this.cloudTable,
    required this.eegBlocks,
    required this.cloudStoragePrefixes,
    required this.raw,
  });

  final String id;
  final String paradigmCode;
  final String paradigmTitle;
  final String localDir;
  final String filePath;
  final String guineaPigId;
  final String subjectName;
  final String sessionId;
  final DateTime? createdAt;
  final DateTime? startTime;
  final DateTime? endTime;

  /// 0 未同步 / 1 已同步 / null 未知
  final int? syncStatus;
  final String cloudTable;
  final List<SessionEegBlock> eegBlocks;
  final List<String> cloudStoragePrefixes;
  final Map<String, dynamic> raw;

  bool get isSynced => syncStatus == 1;
  bool get hasLocalEeg => eegBlocks.any((b) => b.localExists);
  bool get hasLocalVideo => eegBlocks.any((b) => b.hasLocalVideo);
  bool get isClinicalScale => paradigmCode == 'PHQ9' || paradigmCode == 'GAD7';

  Map<String, dynamic> get sessionMeta {
    for (final key in ['session_meta', 'sessionMeta', 'meta', 'manifest']) {
      if (raw[key] is Map) return Map<String, dynamic>.from(raw[key] as Map);
    }
    return const {};
  }

  String get comboSessionId => sessionMeta['comboSessionId']?.toString() ?? '';
  String get comboProtocolId =>
      sessionMeta['comboProtocolId']?.toString() ?? '';

  String get syncLabel {
    if (syncStatus == 1) return '已上云';
    if (syncStatus == 0) return '未同步';
    return '未知';
  }

  DateTime? get sortTime => endTime ?? startTime ?? createdAt;
}

class SessionEegBlock {
  SessionEegBlock({
    required this.blockIndex,
    required this.storagePath,
    required this.storageFolder,
    required this.cloudStoragePrefix,
    required this.localExists,
  });

  final int? blockIndex;
  final String? storagePath;
  final String? storageFolder;
  final String? cloudStoragePrefix;
  final bool localExists;

  bool get hasLocalVideo => LocalVideoKeep.hasLocalVideoSync(storagePath);
}

/// 扫描 Documents 下各范式行为学目录 + eeg_session_index，并提供导出/打开。
class SessionDataCatalog {
  SessionDataCatalog._();

  static const String exportRootDir = 'session_exports';
  static const String reportExportRootDir = 'report_exports';

  /// folderName → (code, title)
  static const Map<String, (String, String)> paradigmDirs = {
    'stroop_behavioral_records': ('STROOP', '色词干扰'),
    'gonogo_behavioral_records': ('GONOGO', '快速刹车'),
    'sst_behavioral_records': ('SST', '停止信号'),
    'flanker_behavioral_records': ('FLANKER', '箭头冲突'),
    'wcst_behavioral_records': ('WCST', '威斯康星分类'),
    'nback_behavioral_records': ('NBACK', '工作记忆'),
    'swm_behavioral_records': ('SWM', '空间工作记忆'),
    'pal_behavioral_records': ('PAL', '配对联结学习'),
    'dms_behavioral_records': ('DMS', '延迟匹配'),
    'rvp_behavioral_records': ('RVP', '数字哨兵'),
    'mot_behavioral_records': ('MOT', '多目标追踪'),
    'dotprobe_behavioral_records': ('DOTPROBE', '点探测'),
    'tmt_behavioral_records': ('TMT', '连线任务'),
    'igt_behavioral_records': ('IGT', '爱荷华赌博'),
    'cgt_behavioral_records': ('CGT', '剑桥赌博'),
    'rt_behavioral_records': ('RT', '反应时间'),
    'motor_behavioral_records': ('MOTOR', '运动控制'),
    'soc_behavioral_records': ('SOC', '剑桥袜袋'),
    'raven_behavioral_records': ('RAVEN', '瑞文矩阵'),
    'fear_image_records': ('FEARIMAGE', '恐惧图片'),
    'eeg_baseline_records': ('EEGBASELINE', 'EEG 基线'),
    'eog_calib_behavioral_records': ('EOG_CALIB', '眼电校准'),
    'personal_eeg_calib_behavioral_records': ('EEG_PERSONAL_CALIB', '脑电校准'),
    'lead_off_records': ('LEADOFF', '阻抗检测'),
    'combo_battery_records': ('COGNITIVE_BATTERY', '综合评估总清单'),
    'phq9_behavioral_records': ('PHQ9', 'PHQ-9 抑郁症筛查'),
    'gad7_behavioral_records': ('GAD7', 'GAD-7 焦虑筛查'),
    'eeg_record_behavioral_records': ('EEG_Record', '脑电采集'),
  };

  static Future<String> documentsRoot() async {
    final d = await getApplicationDocumentsDirectory();
    return d.path;
  }

  /// 用户能在文件管理器看到的导出根目录。
  /// Android：内部存储/Documents/认知心理评估
  /// 其它平台：应用 Documents
  static Future<String> exportStorageRoot() async {
    if (Platform.isAndroid) {
      await _ensurePublicStoragePermission();
      final public = await _androidPublicStorageRoot();
      if (public != null) {
        final dest = Directory('$public/Documents/认知心理评估');
        if (!await dest.exists()) {
          await dest.create(recursive: true);
        }
        return dest.path;
      }
    }
    return documentsRoot();
  }

  static Future<String?> _androidPublicStorageRoot() async {
    try {
      final ext = await getExternalStorageDirectory();
      if (ext == null) return null;
      // .../Android/data/<pkg>/files → 向上四级到 /storage/emulated/0
      var dir = Directory(ext.path);
      for (var i = 0; i < 4; i++) {
        final parent = dir.parent;
        if (parent.path == dir.path) break;
        dir = parent;
      }
      if (dir.path.contains('Android')) return null;
      return dir.path;
    } catch (_) {
      return null;
    }
  }

  static Future<void> _ensurePublicStoragePermission() async {
    try {
      if (await Permission.manageExternalStorage.isDenied ||
          await Permission.manageExternalStorage.isRestricted) {
        await Permission.manageExternalStorage.request();
      }
      if (await Permission.storage.isDenied) {
        await Permission.storage.request();
      }
    } catch (_) {}
  }

  static Future<Directory> _exportRootDirectory() async {
    final root = await exportStorageRoot();
    final dir = Directory('$root/$exportRootDir');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  static Future<Directory> _reportExportRootDirectory() async {
    final root = await exportStorageRoot();
    final dir = Directory('$root/$reportExportRootDir');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  static Future<List<SessionDataRecord>> scan({
    Map<String, String>? subjectNameById,
  }) async {
    final root = await documentsRoot();
    final eegBySession = await _loadEegIndex(root);
    final names = subjectNameById ?? const <String, String>{};
    final out = <SessionDataRecord>[];

    for (final entry in paradigmDirs.entries) {
      final dir = Directory('$root/${entry.key}');
      if (!await dir.exists()) continue;
      final (code, title) = entry.value;

      await for (final entity in dir.list()) {
        if (entity is! File || !entity.path.toLowerCase().endsWith('.json')) {
          continue;
        }
        try {
          final raw =
              jsonDecode(await entity.readAsString()) as Map<String, dynamic>;
          final id = raw['id']?.toString() ??
              entity.uri.pathSegments.last.replaceAll('.json', '');
          final guineaPigId = raw['guinea_pig_id']?.toString() ??
              raw['guineaPigId']?.toString() ??
              '';
          final sessionId = raw['session_id']?.toString() ??
              raw['sessionId']?.toString() ??
              '';
          final sync = _asInt(raw['sync_status'] ?? raw['syncStatus']);
          final created = _parseTime(raw['create_time'] ?? raw['createTime']);
          final start = _parseTime(raw['start_time'] ?? raw['startTime']);
          final end = _parseTime(raw['end_time'] ?? raw['endTime']);

          final eegBlocks = _resolveEegBlocks(
            sessionId: sessionId,
            localRaw: raw,
            eegIndex: eegBySession[sessionId],
          );
          final cloudPrefixes = eegBlocks
              .map((b) => b.cloudStoragePrefix)
              .whereType<String>()
              .where((s) => s.isNotEmpty)
              .toSet()
              .toList();

          out.add(
            SessionDataRecord(
              id: id,
              paradigmCode: code,
              paradigmTitle: title,
              localDir: entry.key,
              filePath: entity.path,
              guineaPigId: guineaPigId,
              subjectName: names[guineaPigId] ??
                  raw['subject_name']?.toString() ??
                  (guineaPigId.isEmpty ? '未绑定被试' : guineaPigId),
              sessionId: sessionId,
              createdAt: created,
              startTime: start,
              endTime: end,
              syncStatus: sync,
              cloudTable: raw['cloud_table']?.toString() ??
                  raw['cloudTable']?.toString() ??
                  't_behavioral_records',
              eegBlocks: eegBlocks,
              cloudStoragePrefixes: cloudPrefixes,
              raw: raw,
            ),
          );
        } catch (_) {
          // skip corrupt file
        }
      }
    }

    out.addAll(recoverRxwkScaleRecords(out));
    out.sort((a, b) {
      final ta = a.sortTime?.millisecondsSinceEpoch ?? 0;
      final tb = b.sortTime?.millisecondsSinceEpoch ?? 0;
      return tb.compareTo(ta);
    });
    return out;
  }

  /// 只读补出旧 RXWK 总清单中的量表，已有独立镜像时不重复。
  static List<SessionDataRecord> recoverRxwkScaleRecords(
      List<SessionDataRecord> records) {
    final recovered = <SessionDataRecord>[];
    final seen = {
      for (final r in records) '${r.comboSessionId}|${r.paradigmCode}',
    };
    for (final battery in records) {
      if (battery.paradigmCode != 'COGNITIVE_BATTERY' ||
          battery.comboProtocolId != kRxwkBreastStudyComboId) continue;
      final manifest = battery.sessionMeta;
      final completed = manifest['completedItems'];
      if (completed is! List) continue;
      for (final item in completed.whereType<Map>()) {
        final raw = ClinicalScaleRecordController.recoverFromCompletedItem(
          item: Map<String, dynamic>.from(item),
          comboManifest: manifest,
          subjectId: battery.guineaPigId,
          subjectName: battery.subjectName,
        );
        if (raw == null) continue;
        final code = raw['paradigm_name'].toString();
        if (!seen.add('${battery.comboSessionId}|$code')) continue;
        recovered.add(SessionDataRecord(
          id: raw['id'].toString(),
          paradigmCode: code,
          paradigmTitle: code == 'PHQ9' ? 'PHQ-9 抑郁症筛查' : 'GAD-7 焦虑筛查',
          localDir: ClinicalScaleRecordController.directoryFor(code),
          filePath: battery.filePath,
          guineaPigId: battery.guineaPigId,
          subjectName: battery.subjectName,
          sessionId: raw['session_id'].toString(),
          createdAt: _parseTime(raw['create_time']),
          startTime: null,
          endTime: _parseTime(raw['end_time']),
          syncStatus: null,
          cloudTable: ClinicalScaleRecordController.cloudTable,
          eegBlocks: const [],
          cloudStoragePrefixes: const [],
          raw: raw,
        ));
      }
    }
    return recovered;
  }

  /// 选择 RXWK 总清单导出时，自动带上同一组合的量表、范式和质控记录。
  /// 其它组合以及单条范式选择的导出行为不变。
  static List<SessionDataRecord> expandRxwkExportRecords(
    List<SessionDataRecord> selected,
    List<SessionDataRecord> available,
  ) {
    final comboIds = selected
        .where((r) =>
            r.paradigmCode == 'COGNITIVE_BATTERY' &&
            r.comboProtocolId == kRxwkBreastStudyComboId)
        .map((r) => r.comboSessionId)
        .where((id) => id.isNotEmpty)
        .toSet();
    final pool = [...available, ...recoverRxwkScaleRecords(available)];
    final result = <SessionDataRecord>[];
    final seen = <String>{};
    for (final r in [
      ...selected,
      ...pool.where((r) =>
          comboIds.contains(r.comboSessionId) &&
          r.comboProtocolId == kRxwkBreastStudyComboId)
    ]) {
      if (seen.add('${r.paradigmCode}|${r.sessionId}|${r.id}')) result.add(r);
    }
    return result;
  }

  static Future<Map<String, Map<String, dynamic>>> _loadEegIndex(
    String root,
  ) async {
    final map = <String, Map<String, dynamic>>{};

    Future<void> ingestSessionPayload(
      Map<String, dynamic> data, {
      String? fallbackStoragePath,
    }) async {
      final sid = data['sessionId']?.toString() ?? '';
      if (sid.isEmpty) return;

      // 补全 blocks 里缺失的 storagePath（清单就在录制目录内时）
      final blocksNode = data['blocks'];
      if (blocksNode is List && fallbackStoragePath != null) {
        final fixed = <Map<String, dynamic>>[];
        for (final item in blocksNode) {
          if (item is! Map) continue;
          final m = Map<String, dynamic>.from(item);
          final path = m['storagePath']?.toString();
          if (path == null || path.isEmpty) {
            m['storagePath'] = fallbackStoragePath;
          }
          fixed.add(m);
        }
        data = Map<String, dynamic>.from(data);
        data['blocks'] = fixed;
      }

      final existing = map[sid];
      if (existing == null) {
        map[sid] = data;
        return;
      }
      final blocks = <Map<String, dynamic>>[];
      final seen = <String>{};
      void addBlocks(dynamic node) {
        if (node is! List) return;
        for (final item in node) {
          if (item is! Map) continue;
          final m = Map<String, dynamic>.from(item);
          final key = m['storagePath']?.toString() ??
              m['storageFolder']?.toString() ??
              jsonEncode(m);
          if (!seen.add(key)) continue;
          blocks.add(m);
        }
      }

      addBlocks(existing['blocks']);
      addBlocks(data['blocks']);
      existing.addAll(data);
      existing['blocks'] = blocks;
      map[sid] = existing;
    }

    Future<void> ingestFile(File file, {String? fallbackStoragePath}) async {
      try {
        final data =
            jsonDecode(await file.readAsString()) as Map<String, dynamic>;
        final sid = data['sessionId']?.toString() ??
            file.uri.pathSegments.last.replaceAll('.json', '');
        if (sid.isEmpty) return;
        data['sessionId'] = sid;
        await ingestSessionPayload(
          data,
          fallbackStoragePath: fallbackStoragePath,
        );
      } catch (_) {}
    }

    // 1) Documents/eeg_session_index
    final indexDir = Directory(
      '$root/${ParadigmEegSessionTracker.eegSessionIndexDir}',
    );
    if (await indexDir.exists()) {
      await for (final entity in indexDir.list()) {
        if (entity is File && entity.path.toLowerCase().endsWith('.json')) {
          await ingestFile(entity);
        }
      }
    }

    // 2) SDK 录制根：<position>/data/<folder>/paradigm_eeg_session.json
    //    历史测评通常只有这里有路径；行为学 JSON 本身往往不写 storagePath。
    for (final scanRoot in await _eegScanRoots(root)) {
      final candidates = <Directory>[
        scanRoot,
        Directory('${scanRoot.path}${Platform.pathSeparator}data'),
      ];
      for (final base in candidates) {
        if (!await base.exists()) continue;
        try {
          await for (final entity in base.list()) {
            if (entity is! Directory) continue;
            final sessionFile = File(
              '${entity.path}${Platform.pathSeparator}'
              '${ParadigmEegSessionTracker.paradigmEegSessionFileName}',
            );
            if (await sessionFile.exists()) {
              await ingestFile(
                sessionFile,
                fallbackStoragePath: entity.path,
              );
              continue;
            }
            final blockFile = File(
              '${entity.path}${Platform.pathSeparator}'
              '${ParadigmEegSessionTracker.paradigmEegBlockFileName}',
            );
            if (!await blockFile.exists()) continue;
            try {
              final block = jsonDecode(await blockFile.readAsString());
              if (block is! Map) continue;
              final m = Map<String, dynamic>.from(block);
              final sid = m['sessionId']?.toString() ?? '';
              if (sid.isEmpty) continue;
              m['storagePath'] ??= entity.path;
              await ingestSessionPayload({
                'sessionId': sid,
                'paradigm': m['paradigm'],
                'guineaPigId': m['guineaPigId'],
                'blocks': [m],
              }, fallbackStoragePath: entity.path);
            } catch (_) {}
          }
        } catch (_) {}
      }
    }

    return map;
  }

  static Future<List<Directory>> _eegScanRoots(String documentsRoot) async {
    final roots = <Directory>[Directory(documentsRoot)];
    try {
      final ext = await getExternalStorageDirectory();
      if (ext != null && ext.path.isNotEmpty) {
        roots.add(ext);
      }
    } catch (_) {}
    try {
      final pos = await FileUtil.getPosition();
      if (pos.isNotEmpty) {
        roots.add(Directory(pos));
      }
    } catch (_) {}
    final seen = <String>{};
    final out = <Directory>[];
    for (final d in roots) {
      final key = d.path.replaceAll('\\', '/').toLowerCase();
      if (seen.add(key)) out.add(d);
    }
    _cachedScanRoots
      ..clear()
      ..addAll(out.map((d) => d.path));
    return out;
  }

  static List<SessionEegBlock> _resolveEegBlocks({
    required String sessionId,
    required Map<String, dynamic> localRaw,
    required Map<String, dynamic>? eegIndex,
  }) {
    final manifests = <Map<String, dynamic>>[];

    void collect(dynamic node) {
      if (node is List) {
        for (final item in node) {
          if (item is Map) {
            final m = Map<String, dynamic>.from(item);
            if (m.containsKey('storagePath') ||
                m.containsKey('storageFolder') ||
                m.containsKey('cloudStoragePrefix')) {
              manifests.add(m);
            }
          }
        }
      }
    }

    collect(localRaw['eegBlockManifests']);
    collect(localRaw['eeg_block_manifests']);
    final sessionMeta = localRaw['session_meta'] ?? localRaw['sessionMeta'];
    if (sessionMeta is Map) {
      collect(sessionMeta['eegBlockManifests']);
    }
    final eegMeta = localRaw['eeg_session_meta'] ?? localRaw['eegSessionMeta'];
    if (eegMeta is Map) {
      collect(eegMeta['eegBlockManifests']);
    }
    if (eegIndex != null) {
      collect(eegIndex['blocks']);
      collect(eegIndex['eegBlockManifests']);
    }

    // de-dupe by storagePath/folder
    final seen = <String>{};
    final blocks = <SessionEegBlock>[];
    for (final m in manifests) {
      var path = m['storagePath']?.toString();
      final folder = m['storageFolder']?.toString();
      // 仅有 folder 名时尝试拼 SDK data 根
      if ((path == null || path.isEmpty) &&
          folder != null &&
          folder.isNotEmpty) {
        path = _guessStoragePathSync(folder);
      }
      final key =
          (path?.isNotEmpty == true) ? path! : (folder ?? jsonEncode(m));
      if (!seen.add(key)) continue;
      final exists =
          path != null && path.isNotEmpty && Directory(path).existsSync();
      var cloudPrefix = m['cloudStoragePrefix']?.toString();
      if ((cloudPrefix == null || cloudPrefix.isEmpty) &&
          folder != null &&
          folder.isNotEmpty) {
        cloudPrefix = 'record/$folder';
      }
      blocks.add(
        SessionEegBlock(
          blockIndex: _asInt(m['blockIndex']),
          storagePath: path,
          storageFolder: folder,
          cloudStoragePrefix: cloudPrefix,
          localExists: exists,
        ),
      );
    }
    blocks.sort((a, b) => (a.blockIndex ?? 0).compareTo(b.blockIndex ?? 0));
    return blocks;
  }

  static final List<String> _cachedScanRoots = [];

  static String? _guessStoragePathSync(String folder) {
    for (final root in _cachedScanRoots) {
      final p =
          '$root${Platform.pathSeparator}data${Platform.pathSeparator}$folder';
      if (Directory(p).existsSync()) return p;
      final p2 = '$root${Platform.pathSeparator}$folder';
      if (Directory(p2).existsSync()) return p2;
    }
    return null;
  }

  /// 将行为 JSON + 仍存在的 EEG 目录复制到 Documents/session_exports/...
  ///
  /// 默认：新建当天批次目录 `yyyyMMdd_n`，再按 [layout] 放入会话包。
  /// [videoMode] 控制是否带上本地 `Video/`（云端本就不含视频）。
  static Future<Directory> exportPackage(
    SessionDataRecord record, {
    SessionExportLayout layout = SessionExportLayout.paradigmThenSubject,
    SessionVideoExportMode videoMode = SessionVideoExportMode.none,
    Directory? batchDir,
  }) async {
    final batch = batchDir ?? await createExportBatchDirectory();
    final sessionDir = await _exportRecordIntoBatch(
      batch: batch,
      record: record,
      layout: layout,
      videoMode: videoMode,
    );
    if (record.paradigmCode == 'COGNITIVE_BATTERY' &&
        record.comboProtocolId == kRxwkBreastStudyComboId) {
      final related = expandRxwkExportRecords(
          [record],
          await scan(
            subjectNameById: {record.guineaPigId: record.subjectName},
          ));
      for (final child in related) {
        if (child.paradigmCode == record.paradigmCode &&
            child.id == record.id) {
          continue;
        }
        await _exportRecordIntoBatch(
          batch: batch,
          record: child,
          layout: layout,
          videoMode: videoMode,
        );
      }
    }
    // 兼容旧调用：返回会话包目录；批次路径在 parent.parent.parent
    return sessionDir;
  }

  /// 批量导出到同一批次目录。返回批次根目录。
  static Future<Directory> exportBatch(
    List<SessionDataRecord> records, {
    SessionExportLayout layout = SessionExportLayout.paradigmThenSubject,
    SessionVideoExportMode videoMode = SessionVideoExportMode.none,
  }) async {
    if (records.any((r) =>
        r.paradigmCode == 'COGNITIVE_BATTERY' &&
        r.comboProtocolId == kRxwkBreastStudyComboId)) {
      records = expandRxwkExportRecords(
          records,
          await scan(
            subjectNameById: {
              for (final r in records) r.guineaPigId: r.subjectName,
            },
          ));
    }
    final batch = await createExportBatchDirectory();
    for (final record in records) {
      await _exportRecordIntoBatch(
        batch: batch,
        record: record,
        layout: layout,
        videoMode: videoMode,
      );
    }
    await File('${batch.path}/batch_manifest.json').writeAsString(
      const JsonEncoder.withIndent('  ').convert({
        'exportedAt': DateTime.now().toIso8601String(),
        'layout': layout.name,
        'videoMode': videoMode.name,
        'count': records.length,
        'records': records
            .map(
              (r) => {
                'id': r.id,
                'paradigm': r.paradigmCode,
                'paradigmTitle': r.paradigmTitle,
                'subjectId': r.guineaPigId,
                'subjectName': r.subjectName,
                'sessionId': r.sessionId,
                'comboSessionId': r.comboSessionId,
                'hasLocalVideo': r.hasLocalVideo,
                'cloudStoragePrefixes': r.cloudStoragePrefixes,
              },
            )
            .toList(),
      }),
    );
    return batch;
  }

  /// `内部存储/Documents/认知心理评估/session_exports/yyyyMMdd_n`
  static Future<Directory> createExportBatchDirectory() async {
    return _createDatedBatchDirectory(await _exportRootDirectory());
  }

  /// `内部存储/Documents/认知心理评估/report_exports/yyyyMMdd_n`
  static Future<Directory> createReportExportBatchDirectory() async {
    return _createDatedBatchDirectory(await _reportExportRootDirectory());
  }

  static Future<Directory> _createDatedBatchDirectory(Directory parent) async {
    if (!await parent.exists()) {
      await parent.create(recursive: true);
    }
    final now = DateTime.now();
    final day =
        '${now.year.toString().padLeft(4, '0')}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';
    var n = 1;
    while (true) {
      final dir = Directory('${parent.path}/${day}_$n');
      if (!await dir.exists()) {
        await dir.create(recursive: true);
        return dir;
      }
      n++;
      if (n > 9999) {
        throw StateError('当天导出批次过多');
      }
    }
  }

  static Future<List<SessionExportBatch>> listExportBatches() async {
    return _listDatedBatches(await _exportRootDirectory());
  }

  static Future<List<SessionExportBatch>> listReportExportBatches() async {
    return _listDatedBatches(await _reportExportRootDirectory());
  }

  static Future<List<SessionExportBatch>> _listDatedBatches(
    Directory exportRoot,
  ) async {
    if (!await exportRoot.exists()) return const [];
    final out = <SessionExportBatch>[];
    await for (final entity in exportRoot.list()) {
      if (entity is! Directory) continue;
      final name = entity.path.split(RegExp(r'[\\/]')).last;
      // yyyyMMdd_n
      if (!RegExp(r'^\d{8}_\d+$').hasMatch(name)) continue;
      DateTime? modified;
      try {
        modified = await entity.stat().then((s) => s.modified);
      } catch (_) {}
      out.add(SessionExportBatch(
        name: name,
        path: entity.path,
        modifiedAt: modified,
      ));
    }
    out.sort((a, b) {
      final ta = a.modifiedAt?.millisecondsSinceEpoch ?? 0;
      final tb = b.modifiedAt?.millisecondsSinceEpoch ?? 0;
      return tb.compareTo(ta);
    });
    return out;
  }

  static Future<void> deleteExportBatches(Iterable<String> batchPaths) async {
    for (final p in batchPaths) {
      final dir = Directory(p);
      if (await dir.exists()) {
        await dir.delete(recursive: true);
      }
    }
  }

  static String safePathSegment(String raw) {
    final s = raw.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_').trim();
    return s.isEmpty ? 'unknown' : s;
  }

  static Future<Directory> _exportRecordIntoBatch({
    required Directory batch,
    required SessionDataRecord record,
    required SessionExportLayout layout,
    SessionVideoExportMode videoMode = SessionVideoExportMode.none,
  }) async {
    final stamp = DateTime.now()
        .toIso8601String()
        .replaceAll(':', '')
        .replaceAll('.', '')
        .replaceAll('-', '');
    final safeSubject = safePathSegment(record.subjectName);
    final paradigm = safePathSegment(record.paradigmCode);
    final packageName =
        '${stamp}_${record.paradigmCode}_${safeSubject}_${record.id}';

    final String nest;
    switch (layout) {
      case SessionExportLayout.paradigmThenSubject:
        nest = '$paradigm/$safeSubject/$packageName';
        break;
      case SessionExportLayout.subjectThenParadigm:
        nest = '$safeSubject/$paradigm/$packageName';
        break;
    }

    final dest = Directory('${batch.path}/$nest');
    if (await dest.exists()) {
      await dest.delete(recursive: true);
    }
    await dest.create(recursive: true);

    final videoFilesExported = <Map<String, dynamic>>[];

    if (videoMode != SessionVideoExportMode.videoOnly) {
      final behaviorDest =
          File('${dest.path}/behavioral_${record.paradigmCode}.json');
      if (record.isClinicalScale) {
        await behaviorDest.writeAsString(jsonEncode(record.raw));
        await _exportScaleReadableFiles(record, dest);
      } else {
        await File(record.filePath).copy(behaviorDest.path);
      }
    }

    for (final block in record.eegBlocks) {
      final srcPath = block.storagePath;
      if (srcPath == null || srcPath.isEmpty) continue;
      final src = Directory(srcPath);
      if (!await src.exists()) continue;
      final name = block.storageFolder?.isNotEmpty == true
          ? block.storageFolder!
          : 'block_${block.blockIndex ?? blocksSafeName(srcPath)}';

      if (videoMode == SessionVideoExportMode.videoOnly) {
        final copied = await _copyVideoOnly(
          src,
          Directory('${dest.path}/video_$name'),
          block: block,
          record: record,
        );
        videoFilesExported.addAll(copied);
        continue;
      }

      final target = Directory('${dest.path}/eeg_$name');
      await _copyDirectory(
        src,
        target,
        includeVideo: videoMode == SessionVideoExportMode.all,
      );
      if (videoMode == SessionVideoExportMode.all && block.hasLocalVideo) {
        videoFilesExported.add({
          'blockIndex': block.blockIndex,
          'storageFolder': block.storageFolder,
          'cloudStoragePrefix': block.cloudStoragePrefix,
          'exportRel': 'eeg_$name/${LocalVideoKeep.videoDirName}',
        });
      }
    }

    final manifest = <String, dynamic>{
      'exportedAt': DateTime.now().toIso8601String(),
      'layout': layout.name,
      'videoMode': videoMode.name,
      'batchDir': batch.path,
      'paradigm': record.paradigmCode,
      'paradigmTitle': record.paradigmTitle,
      'subjectId': record.guineaPigId,
      'subjectName': record.subjectName,
      'sessionId': record.sessionId,
      'comboSessionId': record.comboSessionId,
      'comboProtocolId': record.comboProtocolId,
      'localRecordId': record.id,
      'syncStatus': record.syncStatus,
      'cloudTable': record.cloudTable,
      'sourceBehavioralPath': videoMode == SessionVideoExportMode.videoOnly
          ? null
          : record.filePath,
      'startTime': record.startTime?.toIso8601String(),
      'endTime': record.endTime?.toIso8601String(),
      'createdAt': record.createdAt?.toIso8601String(),
      'eegBlocks': record.eegBlocks
          .map(
            (b) => {
              'blockIndex': b.blockIndex,
              'storagePath': b.storagePath,
              'storageFolder': b.storageFolder,
              'cloudStoragePrefix': b.cloudStoragePrefix,
              'localExists': b.localExists,
              'hasLocalVideo': b.hasLocalVideo,
            },
          )
          .toList(),
      'cloudStoragePrefixes': record.cloudStoragePrefixes,
      'videoFiles': videoFilesExported,
      'pairingHint': videoMode == SessionVideoExportMode.videoOnly
          ? '本地仅视频；请用 subjectId / sessionId / storageFolder / paradigm / '
              'localRecordId / cloudStoragePrefix 与云端行为学、EEG 配对。'
          : null,
    };
    await File('${dest.path}/export_manifest.json').writeAsString(
      const JsonEncoder.withIndent('  ').convert(manifest),
    );

    // 只导出视频时再写一份醒目的配对文件
    if (videoMode == SessionVideoExportMode.videoOnly) {
      await File('${dest.path}/video_pairing.json').writeAsString(
        const JsonEncoder.withIndent('  ').convert({
          'schema': 'local_video_pairing_v1',
          'localOnly': true,
          'cloudUpload': false,
          ...manifest,
        }),
      );
    }

    return dest;
  }

  static Future<void> _exportScaleReadableFiles(
      SessionDataRecord record, Directory dest) async {
    final report = record.raw['report'] is Map
        ? Map<String, dynamic>.from(record.raw['report'] as Map)
        : <String, dynamic>{};
    final rows = record.raw['trial_data'] as List? ?? const [];
    final text = StringBuffer()
      ..writeln(record.paradigmTitle)
      ..writeln('被试：${record.subjectName}')
      ..writeln('组合会话：${record.comboSessionId}')
      ..writeln(
          '总分：${report['totalScore'] ?? '—'}/${report['maxScore'] ?? '—'}')
      ..writeln('分级：${report['severityLevel'] ?? '—'}')
      ..writeln('解读：${report['desc'] ?? ''}')
      ..writeln('\n逐题结果（题号从1开始）：');
    for (final row in rows.whereType<Map>()) {
      text.writeln('${row['questionIndex']}. ${row['question'] ?? ''} '
          '${row['answerLabel'] ?? ''}（${row['score']}分）');
    }
    await File('${dest.path}/report_${record.paradigmCode}.txt')
        .writeAsString(text.toString());
    await File('${dest.path}/report_${record.paradigmCode}.json')
        .writeAsString(const JsonEncoder.withIndent('  ').convert(report));
  }

  /// 仅复制 Video/ 与 pairing；返回导出条目摘要。
  static Future<List<Map<String, dynamic>>> _copyVideoOnly(
    Directory src,
    Directory dest, {
    required SessionEegBlock block,
    required SessionDataRecord record,
  }) async {
    final videoSrc = Directory(
      '${src.path}${Platform.pathSeparator}${LocalVideoKeep.videoDirName}',
    );
    if (!await videoSrc.exists()) return const [];
    final videoDest = Directory(
      '${dest.path}${Platform.pathSeparator}${LocalVideoKeep.videoDirName}',
    );
    await _copyDirectory(videoSrc, videoDest, includeVideo: true);

    final files = <String>[];
    await for (final e in videoDest.list()) {
      if (e is File) {
        final name = e.path.split(RegExp(r'[\\/]')).last;
        if (LocalVideoKeep.isVideoFileName(name) ||
            name == LocalVideoKeep.pairingFileName) {
          files.add(name);
        }
      }
    }

    await File('${dest.path}/block_pairing.json').writeAsString(
      const JsonEncoder.withIndent('  ').convert({
        'schema': 'local_video_pairing_v1',
        'localOnly': true,
        'subjectId': record.guineaPigId,
        'subjectName': record.subjectName,
        'sessionId': record.sessionId,
        'paradigm': record.paradigmCode,
        'paradigmTitle': record.paradigmTitle,
        'localRecordId': record.id,
        'blockIndex': block.blockIndex,
        'storageFolder': block.storageFolder,
        'cloudStoragePrefix': block.cloudStoragePrefix,
        'storagePath': block.storagePath,
        'startTime': record.startTime?.toIso8601String(),
        'endTime': record.endTime?.toIso8601String(),
        'videoFiles':
            files.where((f) => LocalVideoKeep.isVideoFileName(f)).toList(),
      }),
    );

    return [
      {
        'blockIndex': block.blockIndex,
        'storageFolder': block.storageFolder,
        'cloudStoragePrefix': block.cloudStoragePrefix,
        'exportRel': dest.path.split(RegExp(r'[\\/]')).last,
        'files': files,
      },
    ];
  }

  static String blocksSafeName(String path) {
    return path
        .split(RegExp(r'[\\/]'))
        .where((s) => s.isNotEmpty)
        .last
        .replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
  }

  static Future<void> _copyDirectory(
    Directory src,
    Directory dest, {
    bool includeVideo = false,
  }) async {
    await dest.create(recursive: true);
    await for (final entity in src.list(recursive: false)) {
      final name = entity.uri.pathSegments.isNotEmpty
          ? entity.uri.pathSegments.last
          : entity.path.split(RegExp(r'[\\/]')).last;
      if (name.isEmpty) continue;
      if (!includeVideo) {
        if (entity is Directory && LocalVideoKeep.isVideoDirName(name)) {
          continue;
        }
        if (entity is File && LocalVideoKeep.isVideoFileName(name)) {
          continue;
        }
      }
      if (entity is File) {
        await entity.copy('${dest.path}/$name');
      } else if (entity is Directory) {
        await _copyDirectory(
          entity,
          Directory('${dest.path}/$name'),
          includeVideo: includeVideo,
        );
      }
    }
  }

  static Future<bool> revealPath(String path) async {
    try {
      if (Platform.isWindows) {
        final result = await Process.run('explorer', [path]);
        return result.exitCode == 0 || result.exitCode == 1;
        // explorer often returns 1 even when opened
      }
      if (Platform.isMacOS) {
        final result = await Process.run('open', [path]);
        return result.exitCode == 0;
      }
      if (Platform.isLinux) {
        final result = await Process.run('xdg-open', [path]);
        return result.exitCode == 0;
      }
      // mobile: copy path
      await Clipboard.setData(ClipboardData(text: path));
      return true;
    } catch (_) {
      try {
        await Clipboard.setData(ClipboardData(text: path));
        return true;
      } catch (_) {
        return false;
      }
    }
  }

  static Future<List<String>> listFolderFiles(String path,
      {int limit = 40}) async {
    final dir = Directory(path);
    if (!await dir.exists()) return const [];
    final names = <String>[];
    await for (final entity in dir.list(recursive: true)) {
      if (entity is File) {
        names.add(entity.path
            .substring(path.length)
            .replaceFirst(RegExp(r'^[\\/]'), ''));
        if (names.length >= limit) break;
      }
    }
    names.sort();
    return names;
  }

  static int? _asInt(dynamic v) {
    if (v == null) return null;
    if (v is int) return v;
    return int.tryParse(v.toString());
  }

  static DateTime? _parseTime(dynamic v) {
    if (v == null) return null;
    if (v is int) {
      if (v > 1000000000000) return DateTime.fromMillisecondsSinceEpoch(v);
      if (v > 1000000000) return DateTime.fromMillisecondsSinceEpoch(v * 1000);
    }
    final s = v.toString();
    final asInt = int.tryParse(s);
    if (asInt != null) {
      if (asInt > 1000000000000) {
        return DateTime.fromMillisecondsSinceEpoch(asInt);
      }
      if (asInt > 1000000000) {
        return DateTime.fromMillisecondsSinceEpoch(asInt * 1000);
      }
    }
    return DateTime.tryParse(s);
  }

  static String formatDateTime(DateTime? dt) {
    if (dt == null) return '—';
    String two(int n) => n.toString().padLeft(2, '0');
    return '${dt.year}-${two(dt.month)}-${two(dt.day)} '
        '${two(dt.hour)}:${two(dt.minute)}:${two(dt.second)}';
  }
}
