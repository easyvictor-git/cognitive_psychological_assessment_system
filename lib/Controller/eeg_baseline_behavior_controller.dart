import 'dart:convert';
import 'dart:io';

import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:path_provider/path_provider.dart';
import '../Common/Utils/app_offline_mode.dart';

class EegBaselinePhaseMarker {
  final String phase;
  final int onsetMs;
  final Map<String, dynamic>? meta;

  EegBaselinePhaseMarker({required this.phase, required this.onsetMs, this.meta});

  Map<String, dynamic> toJson() => {
        'phase': phase,
        'onsetMs': onsetMs,
        if (meta != null) 'meta': meta,
      };
}

class EegBaselineSegmentData {
  final int segmentIndex;
  final String segmentLabel;
  final int durationMs;
  final int? onsetMs;
  final int endMs;
  final List<EegBaselinePhaseMarker> phaseMarkers;

  EegBaselineSegmentData({
    required this.segmentIndex,
    required this.segmentLabel,
    required this.durationMs,
    this.onsetMs,
    required this.endMs,
    required this.phaseMarkers,
  });

  Map<String, dynamic> toJson() => {
        'segmentIndex': segmentIndex,
        'segmentLabel': segmentLabel,
        'durationMs': durationMs,
        if (onsetMs != null) 'onsetMs': onsetMs,
        'endMs': endMs,
        'phaseMarkers': phaseMarkers.map((m) => m.toJson()).toList(),
      };
}

class EegBaselineReportData {
  final String recordId;
  final String? guineaPigId;
  final String? sessionId;
  final int startTime;
  final int endTime;
  final String paradigmKind;
  final Map<String, dynamic> sessionMeta;
  final List<EegBaselineSegmentData> segments;

  EegBaselineReportData({
    required this.recordId,
    this.guineaPigId,
    this.sessionId,
    required this.startTime,
    required this.endTime,
    required this.paradigmKind,
    required this.sessionMeta,
    required this.segments,
  });
}

class EegBaselineBehaviorController {
  static final EegBaselineBehaviorController _instance = EegBaselineBehaviorController._internal();
  factory EegBaselineBehaviorController() => _instance;
  EegBaselineBehaviorController._internal();

  static const _tableName = 'eeg_baseline_records';
  static const _cloudTable = 't_behavioral_records';

  Future<String> _dir() async {
    final d = Directory('${(await getApplicationDocumentsDirectory()).path}/$_tableName');
    if (!await d.exists()) await d.create(recursive: true);
    return d.path;
  }

  Future<String> saveToLocal(EegBaselineReportData report) async {
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    final now = DateTime.now().millisecondsSinceEpoch;
    final data = {
      'id': id,
      'record_id': report.recordId,
      'guinea_pig_id': report.guineaPigId,
      'session_id': report.sessionId,
      'start_time': report.startTime,
      'end_time': report.endTime,
      'paradigm_kind': report.paradigmKind,
      'session_meta': report.sessionMeta,
      'segment_data': report.segments.map((s) => s.toJson()).toList(),
      'sync_status': 0,
      'create_time': now,
      'update_time': now,
      'cloud_table': _cloudTable,
    };
    await File('${await _dir()}/$id.json').writeAsString(jsonEncode(data));
    return id;
  }

  Future<String?> saveToRecordingFolder(
    EegBaselineReportData report,
    String folder,
    String name, {
    Map<String, dynamic>? eegSessionMeta,
  }) async {
    try {
      final safe = name.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
      final tag = report.paradigmKind.replaceAll(' ', '_');
      final path = '$folder/${tag}_$safe.json';
      await File(path).writeAsString(jsonEncode({
        'paradigm': report.paradigmKind,
        'version': '1.0',
        'subject': name,
        'meta': {...report.sessionMeta, if (eegSessionMeta != null) ...eegSessionMeta},
        'segments': report.segments.map((s) => s.toJson()).toList(),
      }));
      return path;
    } catch (_) {
      return null;
    }
  }

  Future<bool> uploadToCloud(String localId, {Map<String, dynamic>? eegSessionMeta}) async {
    if (!AppOfflineMode.allowCloudUpload) return true; // online mode only
    try {
      final file = File('${await _dir()}/$localId.json');
      if (!await file.exists()) return false;
      final local = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      final res = await EPStudioCtl.instance.supabaseCtl.dbInsert(_cloudTable, {
        'subjectId': local['guinea_pig_id']?.toString() ?? '',
        'sessionId': local['session_id']?.toString() ?? '',
        'paradigmName': local['paradigm_kind']?.toString() ?? 'EEG_Baseline',
        'paradigmVersion': '1.0',
        'trialsData': {
          'meta': {
            ...?local['session_meta'] as Map<String, dynamic>?,
            'recordId': local['record_id'],
            if (eegSessionMeta != null) ...eegSessionMeta,
          },
          'segments': local['segment_data'],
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
