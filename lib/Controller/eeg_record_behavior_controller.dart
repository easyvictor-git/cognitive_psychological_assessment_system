import 'dart:convert';
import 'dart:io';

import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:path_provider/path_provider.dart';

import '../Pages/eeg_record_task_config.dart';
import '../Common/Utils/app_offline_mode.dart';

class EegRecordPhaseMarker {
  final String phase;
  final int onsetMs;
  final Map<String, dynamic>? meta;

  EegRecordPhaseMarker({
    required this.phase,
    required this.onsetMs,
    this.meta,
  });

  Map<String, dynamic> toJson() => {
        'phase': phase,
        'onsetMs': onsetMs,
        if (meta != null) 'meta': meta,
      };
}

class EegRecordReportData {
  final String recordId;
  final String? guineaPigId;
  final String? sessionId;
  final int startTime;
  final int endTime;
  final int durationMs;
  final Map<String, dynamic> sessionMeta;
  final List<EegRecordPhaseMarker> phaseMarkers;

  EegRecordReportData({
    required this.recordId,
    this.guineaPigId,
    this.sessionId,
    required this.startTime,
    required this.endTime,
    required this.durationMs,
    required this.sessionMeta,
    required this.phaseMarkers,
  });
}

class EegRecordBehaviorController {
  static final EegRecordBehaviorController _instance =
      EegRecordBehaviorController._internal();
  factory EegRecordBehaviorController() => _instance;
  EegRecordBehaviorController._internal();

  static const schemaVersion = 1;
  static const paradigmVersion = kEegRecordParadigmVersion;
  static const _tableName = 'eeg_record_behavioral_records';
  static const _cloudTable = 't_behavioral_records';

  Future<String> _dir() async {
    final d = Directory(
        '${(await getApplicationDocumentsDirectory()).path}/$_tableName');
    if (!await d.exists()) await d.create(recursive: true);
    return d.path;
  }

  Future<String> saveToLocal(EegRecordReportData report) async {
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    final now = DateTime.now().millisecondsSinceEpoch;
    final data = {
      'id': id,
      'record_id': report.recordId,
      'guinea_pig_id': report.guineaPigId,
      'session_id': report.sessionId,
      'start_time': report.startTime,
      'end_time': report.endTime,
      'duration_ms': report.durationMs,
      'paradigm_name': kEegRecordParadigmName,
      'paradigm_version': paradigmVersion,
      'schema_version': schemaVersion,
      'session_meta': report.sessionMeta,
      'phase_markers': report.phaseMarkers.map((m) => m.toJson()).toList(),
      'sync_status': 0,
      'create_time': now,
      'update_time': now,
      'cloud_table': _cloudTable,
    };
    await File('${await _dir()}/$id.json').writeAsString(jsonEncode(data));
    return id;
  }

  Future<String?> saveToRecordingFolder(
    EegRecordReportData report,
    String folder,
    String name, {
    Map<String, dynamic>? eegSessionMeta,
  }) async {
    try {
      final safe = name.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
      final path = '$folder/${kEegRecordParadigmName}_$safe.json';
      await File(path).writeAsString(jsonEncode({
        'paradigm': kEegRecordParadigmName,
        'version': paradigmVersion,
        'schemaVersion': schemaVersion,
        'subject': name,
        'meta': {
          ...report.sessionMeta,
          'startTime': report.startTime,
          'endTime': report.endTime,
          'durationMs': report.durationMs,
          if (eegSessionMeta != null) ...eegSessionMeta,
        },
        'phaseMarkers': report.phaseMarkers.map((m) => m.toJson()).toList(),
      }));
      return path;
    } catch (_) {
      return null;
    }
  }

  Future<bool> uploadToCloud(String localId,
      {Map<String, dynamic>? eegSessionMeta}) async {
    if (!AppOfflineMode.allowCloudUpload) return true; // online mode only
    try {
      final file = File('${await _dir()}/$localId.json');
      if (!await file.exists()) return false;
      final local =
          jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      final res = await EPStudioCtl.instance.supabaseCtl.dbInsert(_cloudTable, {
        'subjectId': local['guinea_pig_id']?.toString() ?? '',
        'sessionId': local['session_id']?.toString() ?? '',
        'paradigmName': kEegRecordParadigmName,
        'paradigmVersion': paradigmVersion,
        'trialsData': {
          'meta': {
            ...?local['session_meta'] as Map<String, dynamic>?,
            'recordId': local['record_id'],
            'schemaVersion': schemaVersion,
            'durationMs': local['duration_ms'],
            if (eegSessionMeta != null) ...eegSessionMeta,
          },
          'segments': [
            {
              'segmentIndex': 0,
              'segmentLabel': 'continuous_eeg',
              'onsetMs': local['start_time'],
              'endMs': local['end_time'],
              'durationMs': local['duration_ms'],
            },
          ],
          'phaseMarkers': local['phase_markers'],
        },
      });
      if (res.result) {
        local['sync_status'] = 1;
        local['update_time'] = DateTime.now().millisecondsSinceEpoch;
        await file.writeAsString(jsonEncode(local));
        return true;
      }
    } catch (_) {}
    return false;
  }
}
