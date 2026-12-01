import 'dart:convert';
import 'dart:io';

import 'package:epstudio_sdk_flutter/epstudio_sdk_flutter.dart';

import 'paradigm_eeg_session_tracker.dart';

/// 本地视频保留与配对元数据（不上云）。
///
/// SDK 上传清单只扫 EEG/Gyro 等数据类型目录，不含 `Video/`；
/// 此处再写 [pairingFileName]，便于本地导出后与云端行为/EEG 脚本配对。
class LocalVideoKeep {
  LocalVideoKeep._();

  static const videoDirName = 'Video';
  static const pairingFileName = 'video_pairing.json';

  static bool isVideoDirName(String name) =>
      name.toLowerCase() == videoDirName.toLowerCase();

  static bool isVideoFileName(String name) {
    final n = name.toLowerCase();
    return n.endsWith('.mp4') ||
        n.endsWith('.mov') ||
        n.endsWith('.mkv') ||
        n.endsWith('.webm');
  }

  /// 在停录后调用（[storagePath] 需在 stop 前缓存）：若存在 Video 则写配对 JSON。
  static Future<File?> writePairingForStoragePath(
    String storagePath, {
    String? storageFolder,
    String? recordId,
    String? recordName,
    Map<String, dynamic>? extra,
  }) async {
    final videoDir = Directory(
      '$storagePath${Platform.pathSeparator}$videoDirName',
    );
    if (!await videoDir.exists()) return null;

    final mp4s = <String>[];
    await for (final e in videoDir.list()) {
      if (e is File) {
        final name = e.path.split(RegExp(r'[\\/]')).last;
        if (isVideoFileName(name)) mp4s.add(name);
      }
    }
    if (mp4s.isEmpty) return null;

    final tracker = ParadigmEegSessionTracker.instance;
    final guineaPigId = tracker.guineaPigId ??
        GlobalStates.instance.guineaPigId ??
        '';
    String subjectName = guineaPigId;
    try {
      final g = GlobalStates.instance.guineaPig[guineaPigId];
      final n = g?.name?.toString();
      if (n != null && n.isNotEmpty) subjectName = n;
    } catch (_) {}

    final folder = (storageFolder != null && storageFolder.isNotEmpty)
        ? storageFolder
        : storagePath
            .split(RegExp(r'[\\/]'))
            .where((s) => s.isNotEmpty)
            .last;

    final payload = <String, dynamic>{
      'schema': 'local_video_pairing_v1',
      'localOnly': true,
      'cloudUpload': false,
      'writtenAt': DateTime.now().toIso8601String(),
      'subjectId': guineaPigId,
      'subjectName': subjectName,
      'sessionId': tracker.sessionId ?? '',
      'paradigm': tracker.paradigmName,
      'behavioralRecordId': tracker.behavioralRecordId,
      'storagePath': storagePath,
      'storageFolder': folder,
      'cloudStoragePrefix':
          folder.isNotEmpty ? 'record/$folder' : null,
      'recordId': recordId,
      'recordName': recordName,
      'videoFiles': mp4s,
      'note':
          '视频仅本地保留；用 subjectId / sessionId / storageFolder / paradigm / '
          'behavioralRecordId 与云端行为学、EEG 配对分析。',
      if (extra != null) ...extra,
    };

    final file = File(
      '${videoDir.path}${Platform.pathSeparator}$pairingFileName',
    );
    await file.writeAsString(
      const JsonEncoder.withIndent('  ').convert(payload),
    );
    print('🎥 [LocalVideoKeep] pairing → ${file.path}');
    return file;
  }

  static Future<List<File>> listVideosInStoragePath(String storagePath) async {
    final videoDir = Directory(
      '$storagePath${Platform.pathSeparator}$videoDirName',
    );
    if (!await videoDir.exists()) return const [];
    final out = <File>[];
    await for (final e in videoDir.list()) {
      if (e is File) {
        final name = e.path.split(RegExp(r'[\\/]')).last;
        if (isVideoFileName(name)) out.add(e);
      }
    }
    return out;
  }

  static bool hasLocalVideoSync(String? storagePath) {
    if (storagePath == null || storagePath.isEmpty) return false;
    final videoDir = Directory(
      '$storagePath${Platform.pathSeparator}$videoDirName',
    );
    if (!videoDir.existsSync()) return false;
    try {
      for (final e in videoDir.listSync()) {
        if (e is File &&
            isVideoFileName(e.path.split(RegExp(r'[\\/]')).last)) {
          return true;
        }
      }
    } catch (_) {}
    return false;
  }
}
