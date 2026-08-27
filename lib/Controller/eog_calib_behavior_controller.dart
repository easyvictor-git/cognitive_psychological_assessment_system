import 'dart:convert';
import 'dart:io';

import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:path_provider/path_provider.dart';

import '../Pages/eog_calib_task_config.dart';
import '../Common/Utils/app_offline_mode.dart';

class EogCalibPhaseMarker {
  final String phase;
  final int onsetMs;
  final Map<String, dynamic>? meta;

  EogCalibPhaseMarker({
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

class EogCalibSegmentData {
  final int segmentIndex;
  final String segmentLabel;
  final int? onsetMs;
  final int endMs;
  final int durationMs;
  final Map<String, dynamic> details;
  final List<EogCalibPhaseMarker> phaseMarkers;

  EogCalibSegmentData({
    required this.segmentIndex,
    required this.segmentLabel,
    this.onsetMs,
    required this.endMs,
    required this.durationMs,
    this.details = const {},
    required this.phaseMarkers,
  });

  Map<String, dynamic> toJson() => {
        'segmentIndex': segmentIndex,
        'segmentLabel': segmentLabel,
        if (onsetMs != null) 'onsetMs': onsetMs,
        'endMs': endMs,
        'durationMs': durationMs,
        'details': details,
        'phaseMarkers': phaseMarkers.map((m) => m.toJson()).toList(),
      };
}

class EogCalibReportData {
  final String recordId;
  final String? guineaPigId;
  final String? sessionId;
  final int startTime;
  final int endTime;
  final Map<String, dynamic> sessionMeta;
  final List<EogCalibSegmentData> segments;
  final List<EogCalibPhaseMarker> allMarkers;

  EogCalibReportData({
    required this.recordId,
    this.guineaPigId,
    this.sessionId,
    required this.startTime,
    required this.endTime,
    required this.sessionMeta,
    required this.segments,
    required this.allMarkers,
  });
}

class EogCalibBehaviorController {
  static final EogCalibBehaviorController _instance =
      EogCalibBehaviorController._internal();
  factory EogCalibBehaviorController() => _instance;
  EogCalibBehaviorController._internal();

  static const schemaVersion = 1;
  static const paradigmVersion = kEogCalibParadigmVersion;
  static const _tableName = 'eog_calib_behavioral_records';
  static const _cloudTable = 't_behavioral_records';

  Future<String> _dir() async {
    final d = Directory(
        '${(await getApplicationDocumentsDirectory()).path}/$_tableName');
    if (!await d.exists()) await d.create(recursive: true);
    return d.path;
  }

  Future<String> saveToLocal(EogCalibReportData report) async {
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    final now = DateTime.now().millisecondsSinceEpoch;
    final data = {
      'id': id,
      'record_id': report.recordId,
      'guinea_pig_id': report.guineaPigId,
      'session_id': report.sessionId,
      'start_time': report.startTime,
      'end_time': report.endTime,
      'paradigm_name': kEogCalibParadigmName,
      'paradigm_version': paradigmVersion,
      'schema_version': schemaVersion,
      'session_meta': report.sessionMeta,
      'segment_data': report.segments.map((s) => s.toJson()).toList(),
      'phase_markers': report.allMarkers.map((m) => m.toJson()).toList(),
      'sync_status': 0,
      'create_time': now,
      'update_time': now,
      'cloud_table': _cloudTable,
    };
    await File('${await _dir()}/$id.json').writeAsString(jsonEncode(data));
    return id;
  }

  Future<String?> saveToRecordingFolder(
    EogCalibReportData report,
    String folder,
    String name, {
    Map<String, dynamic>? eegSessionMeta,
  }) async {
    try {
      final safe = name.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
      final path = '$folder/${kEogCalibParadigmName}_$safe.json';
      await File(path).writeAsString(jsonEncode({
        'paradigm': kEogCalibParadigmName,
        'version': paradigmVersion,
        'schemaVersion': schemaVersion,
        'subject': name,
        'meta': {
          ...report.sessionMeta,
          if (eegSessionMeta != null) ...eegSessionMeta,
        },
        'segments': report.segments.map((s) => s.toJson()).toList(),
        'phaseMarkers': report.allMarkers.map((m) => m.toJson()).toList(),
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
      final local = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      final res = await EPStudioCtl.instance.supabaseCtl.dbInsert(_cloudTable, {
        'subjectId': local['guinea_pig_id']?.toString() ?? '',
        'sessionId': local['session_id']?.toString() ?? '',
        'paradigmName': kEogCalibParadigmName,
        'paradigmVersion': paradigmVersion,
        'trialsData': {
          'meta': {
            ...?local['session_meta'] as Map<String, dynamic>?,
            'recordId': local['record_id'],
            'schemaVersion': schemaVersion,
            if (eegSessionMeta != null) ...eegSessionMeta,
          },
          'segments': local['segment_data'],
          'phaseMarkers': local['phase_markers'],
        },
      });
      if (res.result) {
        local['sync_status'] = 1;
        await file.writeAsString(jsonEncode(local));
        return true;
      }
    } catch (_) {}
    return false;
  }
}
