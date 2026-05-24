import 'dart:convert';
import 'dart:io';

import 'package:epstudio_sdk_flutter/epstudio_sdk_flutter.dart';

/// 一次认知范式测评（可能含多个 Block、多次 start/stop 录制）的 EEG 文件夹索引。
///
/// 每个 Block 结束前调用 [recordBlockEndAndWriteManifest]，在对应录制目录写入：
/// - [paradigmEegBlockFileName]（JSON，便于人工查看）
/// - 向 [infoTxtFileName] 追加一行（随 SDK 作为 INFO 文件上传至 Storage）
class ParadigmEegSessionTracker {
  ParadigmEegSessionTracker._();
  static final ParadigmEegSessionTracker instance = ParadigmEegSessionTracker._();

  static const String paradigmEegBlockFileName = 'paradigm_eeg_block.json';
  static const String paradigmEegSessionFileName = 'paradigm_eeg_session.json';
  static const String infoTxtFileName = 'info.txt';
  static const String infoMetaPrefix = 'PARADIGM_EEG_BLOCK_JSON:';
  static const String infoSessionPrefix = 'PARADIGM_EEG_SESSION_JSON:';

  String? _paradigmName;
  String? _sessionId;
  int? _totalBlocks;
  String? _guineaPigId;
  String? _behavioralRecordId;

  final List<Map<String, dynamic>> _blocks = [];

  List<Map<String, dynamic>> get blocks => List.unmodifiable(_blocks);

  bool get hasSession => _sessionId != null;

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

  void setBehavioralRecordId(String recordId) {
    _behavioralRecordId = recordId;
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
      print('⚠️ [ParadigmEegSessionTracker] 无 storagePath，跳过 block$blockIndex 清单');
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
  }

  /// 写入整次测评汇总（通常放在最后一个 Block 的录制目录，与 SST_*.json 同级）。
  Future<void> writeSessionManifestTo(String recordingFolderPath) async {
    if (_sessionId == null) return;

    final payload = <String, dynamic>{
      'paradigm': _paradigmName,
      'sessionId': _sessionId,
      'behavioralRecordId': _behavioralRecordId,
      'guineaPigId': _guineaPigId,
      'totalBlocks': _totalBlocks,
      'blockCount': _blocks.length,
      'blocks': _blocks,
      'writtenAtMs': DateTime.now().millisecondsSinceEpoch,
      'note':
          '同一 sessionId 的多个 eeg 文件夹通过 blockIndex / storageFolder 区分；'
          '优先读取各文件夹内 paradigm_eeg_block.json 或 info.txt 中 PARADIGM_EEG_BLOCK_JSON 行。',
    };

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

    print('✅ [ParadigmEegSessionTracker] 会话汇总: ${file.path} (+ info.txt)');
  }

  Map<String, dynamic> buildTrialsDataMetaExtension() {
    return {
      if (_sessionId != null) 'eegSessionId': _sessionId,
      if (_totalBlocks != null) 'eegTotalBlocks': _totalBlocks,
      'eegBlockManifests': List<Map<String, dynamic>>.from(_blocks),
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
