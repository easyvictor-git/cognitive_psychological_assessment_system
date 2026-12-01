import 'dart:convert';
import 'dart:io';

import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:path_provider/path_provider.dart';

import 'package:cognitive_psychological_assessment_system/Pages/personal_eeg_calib_task_config.dart';
import '../Common/Utils/app_offline_mode.dart';

class PersonalCalibEvent {
  PersonalCalibEvent({
    required this.phase,
    required this.event,
    required this.onsetMs,
    this.scheduledOffsetMs,
    this.repetitionIndex,
    this.meta,
  });

  final String phase;
  final String event;
  final int onsetMs;
  final int? scheduledOffsetMs;
  final int? repetitionIndex;
  final Map<String, dynamic>? meta;

  Map<String, dynamic> toJson() => {
        'phase': phase,
        'event': event,
        'onsetMs': onsetMs,
        if (scheduledOffsetMs != null) 'scheduledOffsetMs': scheduledOffsetMs,
        if (repetitionIndex != null) 'repetitionIndex': repetitionIndex,
        if (meta != null) 'meta': meta,
      };
}

class PersonalCalibPhaseResult {
  PersonalCalibPhaseResult({
    required this.phaseId,
    required this.label,
    this.instructionOnsetMs,
    this.instructionEndMs,
    this.actionOnsetMs,
    this.actionEndMs,
    this.repetitionsExpected,
    this.events = const [],
  });

  final String phaseId;
  final String label;
  final int? instructionOnsetMs;
  final int? instructionEndMs;
  final int? actionOnsetMs;
  final int? actionEndMs;
  final int? repetitionsExpected;
  final List<PersonalCalibEvent> events;

  Map<String, dynamic> toJson() => {
        'phaseId': phaseId,
        'label': label,
        if (instructionOnsetMs != null)
          'instructionOnsetMs': instructionOnsetMs,
        if (instructionEndMs != null) 'instructionEndMs': instructionEndMs,
        if (actionOnsetMs != null) 'actionOnsetMs': actionOnsetMs,
        if (actionEndMs != null) 'actionEndMs': actionEndMs,
        if (repetitionsExpected != null)
          'repetitionsExpected': repetitionsExpected,
        'complianceStatus': 'unknown',
        'events': events.map((e) => e.toJson()).toList(),
      };
}

class PersonalCalibReportData {
  PersonalCalibReportData({
    required this.recordId,
    this.guineaPigId,
    this.sessionId,
    required this.startTime,
    required this.endTime,
    required this.sessionMeta,
    required this.phases,
    required this.allEvents,
    this.aborted = false,
  });

  final String recordId;
  final String? guineaPigId;
  final String? sessionId;
  final int startTime;
  final int endTime;
  final Map<String, dynamic> sessionMeta;
  final List<PersonalCalibPhaseResult> phases;
  final List<PersonalCalibEvent> allEvents;
  final bool aborted;
}

class PersonalEegCalibBehaviorController {
  static final PersonalEegCalibBehaviorController _instance =
      PersonalEegCalibBehaviorController._internal();
  factory PersonalEegCalibBehaviorController() => _instance;
  PersonalEegCalibBehaviorController._internal();

  static const schemaVersion = 2;
  static const _tableName = 'personal_eeg_calib_behavioral_records';
  static const _cloudTable = 't_behavioral_records';

  Future<String> _dir() async {
    final d = Directory(
      '${(await getApplicationDocumentsDirectory()).path}/$_tableName',
    );
    if (!await d.exists()) await d.create(recursive: true);
    return d.path;
  }

  Future<String> saveToLocal(PersonalCalibReportData report) async {
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    final now = DateTime.now().millisecondsSinceEpoch;
    final data = {
      'id': id,
      'record_id': report.recordId,
      'guinea_pig_id': report.guineaPigId,
      'session_id': report.sessionId,
      'start_time': report.startTime,
      'end_time': report.endTime,
      'paradigm_name': kPersonalCalibParadigmName,
      'paradigm_version': kPersonalCalibParadigmVersion,
      'schema_version': schemaVersion,
      'session_meta': report.sessionMeta,
      'phase_results': report.phases.map((p) => p.toJson()).toList(),
      'events': report.allEvents.map((e) => e.toJson()).toList(),
      'aborted': report.aborted,
      'sync_status': 0,
      'create_time': now,
      'update_time': now,
      'cloud_table': _cloudTable,
    };
    await File('${await _dir()}/$id.json').writeAsString(jsonEncode(data));
    return id;
  }

  Future<String?> saveToRecordingFolder(
    PersonalCalibReportData report,
    String folder,
    String name, {
    Map<String, dynamic>? eegSessionMeta,
  }) async {
    try {
      final safe = name.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
      final path = '$folder/${kPersonalCalibParadigmName}_$safe.json';
      await File(path).writeAsString(jsonEncode({
        'paradigm': kPersonalCalibParadigmName,
        'protocolId': kPersonalCalibProtocolId,
        'version': kPersonalCalibParadigmVersion,
        'schemaVersion': schemaVersion,
        'subject': name,
        'meta': {
          ...report.sessionMeta,
          if (eegSessionMeta != null) ...eegSessionMeta,
        },
        'phases': report.phases.map((p) => p.toJson()).toList(),
        'events': report.allEvents.map((e) => e.toJson()).toList(),
        'aborted': report.aborted,
      }));
      return path;
    } catch (_) {
      return null;
    }
  }

  Future<bool> uploadToCloud(String localId,
      {Map<String, dynamic>? eegSessionMeta}) async {
    if (!AppOfflineMode.allowCloudUpload) return true;
    try {
      final file = File('${await _dir()}/$localId.json');
      if (!await file.exists()) return false;
      final raw = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      final meta = Map<String, dynamic>.from(
        raw['session_meta'] as Map? ?? {},
      );
      if (eegSessionMeta != null) meta.addAll(eegSessionMeta);
      final res = await EPStudioCtl.instance.supabaseCtl.dbInsert(_cloudTable, {
        'subjectId': raw['guinea_pig_id']?.toString() ?? '',
        'sessionId': raw['session_id']?.toString() ?? '',
        'paradigmName': kPersonalCalibParadigmName,
        'paradigmVersion': kPersonalCalibParadigmVersion,
        'trialsData': {
          'meta': {
            ...meta,
            'recordId': raw['record_id'],
            'schemaVersion': schemaVersion,
            if (eegSessionMeta != null) ...eegSessionMeta,
          },
          'phases': raw['phase_results'],
          'events': raw['events'],
          'aborted': raw['aborted'] ?? false,
        },
      });
      if (res.result) {
        raw['sync_status'] = 1;
        raw['update_time'] = DateTime.now().millisecondsSinceEpoch;
        raw['session_meta'] = meta;
        await file.writeAsString(jsonEncode(raw));
        return true;
      }
    } catch (e) {
      print('脑电校准行为数据上云失败: $e');
      return false;
    }
    return false;
  }
}
