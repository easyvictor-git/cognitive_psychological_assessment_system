import 'dart:convert';
import 'dart:io';

import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:path_provider/path_provider.dart';
import '../Common/Utils/app_offline_mode.dart';

class TmtClickData {
  final int clickIndex;
  final int sequenceTarget;
  final String label;
  final bool isCorrect;
  final int clickOnsetMs;
  final int? rtFromPreviousMs;

  TmtClickData({
    required this.clickIndex,
    required this.sequenceTarget,
    required this.label,
    required this.isCorrect,
    required this.clickOnsetMs,
    this.rtFromPreviousMs,
  });

  Map<String, dynamic> toJson() => {
        'clickIndex': clickIndex,
        'sequenceTarget': sequenceTarget,
        'label': label,
        'isCorrect': isCorrect,
        'clickOnsetMs': clickOnsetMs,
        if (rtFromPreviousMs != null) 'rtFromPreviousMs': rtFromPreviousMs,
      };
}

class TmtPhaseMarker {
  final String phase;
  final int onsetMs;
  final Map<String, dynamic>? meta;

  const TmtPhaseMarker({required this.phase, required this.onsetMs, this.meta});

  Map<String, dynamic> toJson() => {
        'phase': phase,
        'onsetMs': onsetMs,
        if (meta != null && meta!.isNotEmpty) 'meta': meta,
      };
}

class TmtTrialData {
  final int trialIndex;
  final int blockIndex;
  final bool isPractice;
  final String part;
  final int nodeCount;
  final int errorCount;
  final int totalDurationMs;
  final int trialStartMs;
  final int trialEndMs;
  final int layoutSeed;
  final List<TmtClickData> clicks;
  final List<TmtPhaseMarker> phaseMarkers;

  TmtTrialData({
    required this.trialIndex,
    required this.blockIndex,
    required this.isPractice,
    required this.part,
    required this.nodeCount,
    required this.errorCount,
    required this.totalDurationMs,
    required this.trialStartMs,
    required this.trialEndMs,
    required this.layoutSeed,
    required this.clicks,
    this.phaseMarkers = const [],
  });

  Map<String, dynamic> toJson() => {
        'trialIndex': trialIndex,
        'blockIndex': blockIndex,
        'isPractice': isPractice,
        'part': part,
        'nodeCount': nodeCount,
        'errorCount': errorCount,
        'totalDurationMs': totalDurationMs,
        'trialStartMs': trialStartMs,
        'trialEndMs': trialEndMs,
        'layoutSeed': layoutSeed,
        'clicks': clicks.map((c) => c.toJson()).toList(),
        'phaseMarkers': phaseMarkers.map((m) => m.toJson()).toList(),
        'paradigmFamily': 'TMT',
      };
}

class TmtReportData {
  final String recordId;
  final String? guineaPigId;
  final String? sessionId;
  final int startTime;
  final int endTime;
  final int totalTrials;
  final Map<String, dynamic> sessionMeta;
  final List<TmtTrialData> trials;

  TmtReportData({
    required this.recordId,
    this.guineaPigId,
    this.sessionId,
    required this.startTime,
    required this.endTime,
    required this.totalTrials,
    required this.sessionMeta,
    required this.trials,
  });
}

class TmtBehaviorController {
  static final TmtBehaviorController _instance = TmtBehaviorController._internal();
  factory TmtBehaviorController() => _instance;
  TmtBehaviorController._internal();

  static const _tableName = 'tmt_behavioral_records';
  static const _cloudTableName = 't_behavioral_records';

  Future<String> _dir() async {
    final d = Directory('${(await getApplicationDocumentsDirectory()).path}/$_tableName');
    if (!await d.exists()) await d.create(recursive: true);
    return d.path;
  }

  Future<String> saveToLocal(TmtReportData report) async {
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    final data = {
      'id': id,
      'record_id': report.recordId,
      'guinea_pig_id': report.guineaPigId,
      'session_id': report.sessionId,
      'start_time': report.startTime,
      'end_time': report.endTime,
      'total_trials': report.totalTrials,
      'session_meta': report.sessionMeta,
      'trial_data': report.trials.map((t) => t.toJson()).toList(),
      'sync_status': 0,
      'cloud_table': _cloudTableName,
    };
    await File('${await _dir()}/$id.json').writeAsString(jsonEncode(data));
    return id;
  }

  Future<String?> saveToRecordingFolder(
    TmtReportData report,
    String recordingFolderPath,
    String patientName, {
    Map<String, dynamic>? eegSessionMeta,
  }) async {
    try {
      final safeName = patientName.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
      final path = '$recordingFolderPath/TMT_$safeName.json';
      await File(path).writeAsString(jsonEncode({
        'paradigm': 'TMT',
        'version': '1.0',
        'subject': patientName,
        'meta': {...report.sessionMeta, if (eegSessionMeta != null) ...eegSessionMeta},
        'trials': report.trials.map((t) => t.toJson()).toList(),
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
      final localData = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      final result = await EPStudioCtl.instance.supabaseCtl.dbInsert(
        _cloudTableName,
        {
          'subjectId': localData['guinea_pig_id']?.toString() ?? '',
          'sessionId': localData['session_id']?.toString() ?? '',
          'paradigmName': 'TMT',
          'paradigmVersion': '1.0',
          'trialsData': {
            'meta': {
              ...?localData['session_meta'] as Map<String, dynamic>?,
              'recordId': localData['record_id'],
              if (eegSessionMeta != null) ...eegSessionMeta,
            },
            'trials': localData['trial_data'],
          },
        },
      );
      if (result.result) {
        final updated = Map<String, dynamic>.from(localData)..['sync_status'] = 1;
        await file.writeAsString(jsonEncode(updated));
        return true;
      }
      return false;
    } catch (_) {
      return false;
    }
  }
}
