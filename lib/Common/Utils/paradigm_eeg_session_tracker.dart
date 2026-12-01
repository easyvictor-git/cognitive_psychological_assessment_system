import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:epstudio_sdk_flutter/epstudio_sdk_flutter.dart';
import 'package:path_provider/path_provider.dart';

/// 一次认知范式测评（可能含多个 Block、多次 start/stop 录制）的 EEG 文件夹索引。
///
/// 每个 Block 结束前调用 [recordBlockEndAndWriteManifest]，在对应录制目录写入：
/// - [paradigmEegBlockFileName]（JSON，便于人工查看）
/// - 向 [infoTxtFileName] 追加一行（随 SDK 作为 INFO 文件上传至 Storage）
///
/// 同时写入应用 Documents/[eegSessionIndexDir]/`<sessionId>.json`，
/// 供「数据管理」页按 session 找回本地 EEG 路径。
class ParadigmEegSessionTracker {
  ParadigmEegSessionTracker._();
  static final ParadigmEegSessionTracker instance =
      ParadigmEegSessionTracker._();

  static const String paradigmEegBlockFileName = 'paradigm_eeg_block.json';
  static const String paradigmEegSessionFileName = 'paradigm_eeg_session.json';
  static const String infoTxtFileName = 'info.txt';
  static const String infoMetaPrefix = 'PARADIGM_EEG_BLOCK_JSON:';
  static const String infoSessionPrefix = 'PARADIGM_EEG_SESSION_JSON:';
  static const String eegSessionIndexDir = 'eeg_session_index';

  String? _paradigmName;
  String? _sessionId;
  int? _totalBlocks;
  String? _guineaPigId;
  String? _behavioralRecordId;
  Map<String, dynamic> _runContext = const {};

  final List<Map<String, dynamic>> _blocks = [];

  List<Map<String, dynamic>> get blocks => List.unmodifiable(_blocks);

  bool get hasSession => _sessionId != null;

  String? get paradigmName => _paradigmName;
  String? get sessionId => _sessionId;
  String? get guineaPigId => _guineaPigId;
  String? get behavioralRecordId => _behavioralRecordId;

  /// 组合级上下文不会随单个范式 [clear] 清除，保证整套任务共享配对键。
  void setRunContext(Map<String, dynamic> context) {
    _runContext = Map<String, dynamic>.from(context);
  }

  void clearRunContext() {
    _runContext = const {};
  }

  void startSession({
    required String paradigmName,
    required String sessionId,
    required int totalBlocks,
    String? guineaPigId,
    String? behavioralRecordId,
  }) {
    _paradigmName = paradigmName;
    _sessionId = sessionId;
    _totalBlocks = totalBlocks;
    _guineaPigId = guineaPigId;
    _behavioralRecordId = behavioralRecordId;
    _blocks.clear();
  }

  /// 行为学本地 ID 产生后调用：回写内存 block、磁盘 block JSON，并 patch 本地行为学记录。
  void setBehavioralRecordId(String recordId) {
    _behavioralRecordId = recordId;
    for (final b in _blocks) {
      b['behavioralRecordId'] = recordId;
    }
    unawaited(_persistBehavioralIdUpdate());
  }

  Future<void> _persistBehavioralIdUpdate() async {
    for (final entry in _blocks) {
      final path = entry['storagePath']?.toString();
      if (path == null || path.isEmpty) continue;
      try {
        final jsonText = const JsonEncoder.withIndent('  ').convert(entry);
        await File('$path/$paradigmEegBlockFileName').writeAsString(jsonText);
      } catch (e) {
        print(
            '⚠️ [ParadigmEegSessionTracker] 回写 block behavioralRecordId 失败: $e');
      }
    }
    await _writeDocumentsSessionIndex();
  }

  void clear() {
    _paradigmName = null;
    _sessionId = null;
    _totalBlocks = null;
    _guineaPigId = null;
    _behavioralRecordId = null;
    _blocks.clear();
  }

  /// 在当前 Block 录制结束前调用（须在 [RecordManager.safeStopRecord] 之前）。
  Future<void> recordBlockEndAndWriteManifest({
    required int blockIndex,
  }) async {
    final record = GlobalStates.instance.currentRecord;
    final storagePath = record?.storagePath;
    if (storagePath == null || storagePath.isEmpty) {
      print(
          '⚠️ [ParadigmEegSessionTracker] 无 storagePath，跳过 block$blockIndex 清单');
      return;
    }

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final storageFolder = record?.folder;
    final entry = <String, dynamic>{
      'paradigm': _paradigmName ?? 'Unknown',
      'sessionId': _sessionId,
      'behavioralRecordId': _behavioralRecordId,
      'guineaPigId': _guineaPigId,
      'blockIndex': blockIndex,
      'totalBlocks': _totalBlocks,
      'eegRecordId': record?.id,
      'storageFolder': storageFolder,
      'storagePath': storagePath,
      'recordCreateTime': record?.createTime,
      'manifestWrittenAtMs': nowMs,
      'cloudStoragePrefix': storageFolder != null && storageFolder.isNotEmpty
          ? 'record/$storageFolder'
          : null,
      ..._runContext,
    };

    _blocks.add(entry);

    final jsonText = const JsonEncoder.withIndent('  ').convert(entry);
    final blockFile = File('$storagePath/$paradigmEegBlockFileName');
    await blockFile.writeAsString(jsonText);

    await _appendInfoTxtLine(storagePath, entry);

    print(
      '✅ [ParadigmEegSessionTracker] Block $blockIndex 清单已写入 '
      '${storageFolder ?? storagePath} ($paradigmEegBlockFileName + info.txt)',
    );

    await _writeDocumentsSessionIndex();
  }

  /// 写入整次测评汇总（通常放在最后一个 Block 的录制目录，与 SST_*.json 同级）。
  Future<void> writeSessionManifestTo(String recordingFolderPath) async {
    if (_sessionId == null) return;

    final payload = _sessionPayload();

    final jsonText = const JsonEncoder.withIndent('  ').convert(payload);
    final file = File('$recordingFolderPath/$paradigmEegSessionFileName');
    await file.writeAsString(jsonText);

    final infoFile = File('$recordingFolderPath/$infoTxtFileName');
    final sessionLine = '\n$infoSessionPrefix ${jsonEncode(payload)}\n';
    if (await infoFile.exists()) {
      await infoFile.writeAsString(sessionLine, mode: FileMode.append);
    } else {
      await infoFile.writeAsString('范式 EEG 会话汇总\n$sessionLine');
    }

    await _writeDocumentsSessionIndex(payload: payload);

    print('✅ [ParadigmEegSessionTracker] 会话汇总: ${file.path} (+ info.txt)');
  }

  Map<String, dynamic> _sessionPayload() {
    return <String, dynamic>{
      'paradigm': _paradigmName,
      'sessionId': _sessionId,
      'behavioralRecordId': _behavioralRecordId,
      'guineaPigId': _guineaPigId,
      'totalBlocks': _totalBlocks,
      'blockCount': _blocks.length,
      'blocks': List<Map<String, dynamic>>.from(_blocks),
      'writtenAtMs': DateTime.now().millisecondsSinceEpoch,
      ..._runContext,
      'note': '同一 sessionId 的多个 eeg 文件夹通过 blockIndex / storageFolder 区分；'
          '优先读取各文件夹内 paradigm_eeg_block.json 或 info.txt 中 PARADIGM_EEG_BLOCK_JSON 行。',
    };
  }

  /// Documents/eeg_session_index/<sessionId>.json — 数据管理页索引
  Future<void> _writeDocumentsSessionIndex(
      {Map<String, dynamic>? payload}) async {
    final sessionId = _sessionId;
    if (sessionId == null || sessionId.isEmpty) return;
    try {
      final docs = await getApplicationDocumentsDirectory();
      final dir = Directory('${docs.path}/$eegSessionIndexDir');
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      final data = payload ?? _sessionPayload();
      final file = File('${dir.path}/$sessionId.json');
      await file.writeAsString(
        const JsonEncoder.withIndent('  ').convert(data),
      );
      await _patchBehavioralRecordsWithEegMeta(docs.path, sessionId);
    } catch (e) {
      print('⚠️ [ParadigmEegSessionTracker] 写入 eeg_session_index 失败: $e');
    }
  }

  /// 把 EEG 路径写回 Documents 行为学 JSON，避免管理页只能看到「无 EEG 索引」。
  Future<void> _patchBehavioralRecordsWithEegMeta(
    String documentsPath,
    String sessionId,
  ) async {
    final meta = buildTrialsDataMetaExtension();
    final root = Directory(documentsPath);
    if (!await root.exists()) return;

    await for (final entity in root.list()) {
      if (entity is! Directory) continue;
      final name = entity.path.split(RegExp(r'[\\/]')).last;
      final isBeh = name.endsWith('_behavioral_records') ||
          name == 'fear_image_records' ||
          name == 'eeg_baseline_records' ||
          name == 'combo_battery_records' ||
          name == 'personal_eeg_calib_behavioral_records';
      if (!isBeh) continue;

      await for (final fileEntity in entity.list()) {
        if (fileEntity is! File ||
            !fileEntity.path.toLowerCase().endsWith('.json')) {
          continue;
        }
        try {
          final raw = jsonDecode(await fileEntity.readAsString());
          if (raw is! Map) continue;
          final data = Map<String, dynamic>.from(raw);
          final sid = data['session_id']?.toString() ??
              data['sessionId']?.toString() ??
              '';
          final rid = data['record_id']?.toString() ??
              data['recordId']?.toString() ??
              '';
          final matchSession = sid == sessionId;
          final matchRecord =
              _behavioralRecordId != null && rid == _behavioralRecordId;
          if (!matchSession && !matchRecord) continue;
          data['eeg_session_meta'] = meta;
          data['update_time'] = DateTime.now().millisecondsSinceEpoch;
          await fileEntity.writeAsString(jsonEncode(data));
          print(
            '✅ [ParadigmEegSessionTracker] 已回写 eeg_session_meta → ${fileEntity.path}',
          );
        } catch (_) {}
      }
    }
  }

  Map<String, dynamic> buildTrialsDataMetaExtension() {
    return {
      if (_sessionId != null) 'eegSessionId': _sessionId,
      if (_totalBlocks != null) 'eegTotalBlocks': _totalBlocks,
      if (_behavioralRecordId != null)
        'behavioralRecordId': _behavioralRecordId,
      'eegBlockManifests': List<Map<String, dynamic>>.from(_blocks),
      ..._runContext,
    };
  }

  Future<void> _appendInfoTxtLine(
    String storagePath,
    Map<String, dynamic> entry,
  ) async {
    final infoFile = File('$storagePath/$infoTxtFileName');
    final compact = jsonEncode(entry);
    final line = '\n$infoMetaPrefix $compact\n';
    if (await infoFile.exists()) {
      await infoFile.writeAsString(line, mode: FileMode.append);
    } else {
      await infoFile.writeAsString('范式 EEG Block 元数据\n$line');
    }
  }
}
