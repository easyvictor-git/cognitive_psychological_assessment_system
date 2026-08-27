import 'dart:convert';
import 'dart:io';

import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:path_provider/path_provider.dart';
import '../Common/Utils/app_offline_mode.dart';

class GonogoPhaseMarker {
  final String phase;
  final int onsetMs;
  final Map<String, dynamic>? meta;

  const GonogoPhaseMarker({
    required this.phase,
    required this.onsetMs,
    this.meta,
  });

  Map<String, dynamic> toJson() => {
        'phase': phase,
        'onsetMs': onsetMs,
        if (meta != null && meta!.isNotEmpty) 'meta': meta,
      };
}

class GonogoTrialData {
  final int trialIndex;
  final int blockIndex;
  final bool isPractice;
  final int noGoPercent;
  final String condition;
  final bool isGo;
  final bool userResponded;
  final bool isCorrect;
  final bool isMiss;
  final int? fixationOnset;
  final int stimulusOnset;
  final int? stimulusOffset;
  final String stimulusOffsetSource;
  final int? responseOnset;
  final int trialEnd;
  final int? rt;
  final int trialSeed;
  final String outcomeLabel;
  final int responseCount;
  final int? actualStimulusDurationMs;
  final int? onsetToOnsetMs;
  final List<GonogoPhaseMarker> phaseMarkers;

  GonogoTrialData({
    required this.trialIndex,
    required this.blockIndex,
    required this.isPractice,
    required this.noGoPercent,
    required this.condition,
    required this.isGo,
    required this.userResponded,
    required this.isCorrect,
    required this.isMiss,
    this.fixationOnset,
    required this.stimulusOnset,
    this.stimulusOffset,
    this.stimulusOffsetSource = 'legacy_unknown',
    this.responseOnset,
    required this.trialEnd,
    this.rt,
    required this.trialSeed,
    String? outcomeLabel,
    this.responseCount = 0,
    this.actualStimulusDurationMs,
    this.onsetToOnsetMs,
    this.phaseMarkers = const [],
  }) : outcomeLabel = outcomeLabel ??
            (isGo
                ? (isCorrect ? 'go_hit' : 'go_miss')
                : (isCorrect ? 'nogo_correct_rejection' : 'nogo_false_alarm'));

  Map<String, dynamic> toJson() => {
        'trialIndex': trialIndex,
        'blockIndex': blockIndex,
        'isPractice': isPractice,
        'noGoPercent': noGoPercent,
        'condition': condition,
        'isGo': isGo,
        'userResponded': userResponded,
        'isCorrect': isCorrect,
        'isMiss': isMiss,
        if (fixationOnset != null) 'fixationOnset': fixationOnset,
        'stimulusOnset': stimulusOnset,
        if (stimulusOffset != null) 'stimulusOffset': stimulusOffset,
        'stimulusOffsetSource': stimulusOffsetSource,
        if (responseOnset != null) 'responseOnset': responseOnset,
        'trialEnd': trialEnd,
        if (rt != null) 'rt': rt,
        'trialSeed': trialSeed,
        'outcomeLabel': outcomeLabel,
        'responseCount': responseCount,
        if (actualStimulusDurationMs != null)
          'actualStimulusDurationMs': actualStimulusDurationMs,
        if (onsetToOnsetMs != null) 'onsetToOnsetMs': onsetToOnsetMs,
        'phaseMarkers': phaseMarkers.map((m) => m.toJson()).toList(),
      };
}

class GonogoConditionSummary {
  final String condition;
  final int trialCount;
  final double accuracyMean;
  final double? rtMean;

  GonogoConditionSummary({
    required this.condition,
    required this.trialCount,
    required this.accuracyMean,
    this.rtMean,
  });

  Map<String, dynamic> toJson() => {
        'condition': condition,
        'trialCount': trialCount,
        'accuracyMean': accuracyMean,
        if (rtMean != null) 'rtMean': rtMean,
      };
}

class GonogoReportData {
  final String recordId;
  final String? guineaPigId;
  final String? sessionId;
  final int startTime;
  final int endTime;
  final int totalTrials;
  final int formalTrials;
  final int practiceTrials;
  final Map<String, dynamic> sessionMeta;
  final List<GonogoTrialData> trials;
  final List<GonogoConditionSummary> summaryByCondition;

  GonogoReportData({
    required this.recordId,
    this.guineaPigId,
    this.sessionId,
    required this.startTime,
    required this.endTime,
    required this.totalTrials,
    required this.formalTrials,
    required this.practiceTrials,
    required this.sessionMeta,
    required this.trials,
    required this.summaryByCondition,
  });
}

class GonogoBehaviorController {
  static final GonogoBehaviorController _instance =
      GonogoBehaviorController._internal();
  factory GonogoBehaviorController() => _instance;
  GonogoBehaviorController._internal();

  static const String _tableName = 'gonogo_behavioral_records';
  static const String _cloudTableName = 't_behavioral_records';

  Future<String> _getStoragePath() async {
    final directory = await getApplicationDocumentsDirectory();
    final dir = Directory('${directory.path}/$_tableName');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir.path;
  }

  static List<GonogoConditionSummary> computeSummaryByCondition(
      List<GonogoTrialData> trials) {
    final formal = trials.where((t) => !t.isPractice).toList();
    return ['go', 'nogo'].map((cond) {
      final group = formal.where((t) => t.condition == cond).toList();
      final acc = group.isEmpty
          ? 0.0
          : group.where((t) => t.isCorrect).length / group.length;
      final rts =
          group.where((t) => t.isGo && t.rt != null).map((t) => t.rt!).toList();
      return GonogoConditionSummary(
        condition: cond,
        trialCount: group.length,
        accuracyMean: acc,
        rtMean: rts.isEmpty ? null : rts.reduce((a, b) => a + b) / rts.length,
      );
    }).toList();
  }

  Future<String> saveToLocal(GonogoReportData report) async {
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    final dirPath = await _getStoragePath();
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final data = {
      'id': id,
      'record_id': report.recordId,
      'guinea_pig_id': report.guineaPigId,
      'session_id': report.sessionId,
      'start_time': report.startTime,
      'end_time': report.endTime,
      'total_trials': report.totalTrials,
      'formal_trials': report.formalTrials,
      'practice_trials': report.practiceTrials,
      'session_meta': report.sessionMeta,
      'trial_data': report.trials.map((t) => t.toJson()).toList(),
      'summary_by_condition':
          report.summaryByCondition.map((s) => s.toJson()).toList(),
      'sync_status': 0,
      'create_time': nowMs,
      'update_time': nowMs,
      'cloud_table': _cloudTableName,
    };
    await File('$dirPath/$id.json').writeAsString(jsonEncode(data));
    return id;
  }

  Future<String?> saveToRecordingFolder(
    GonogoReportData report,
    String recordingFolderPath,
    String patientName, {
    Map<String, dynamic>? eegSessionMeta,
  }) async {
    try {
      final safeName = patientName.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
      final filePath = '$recordingFolderPath/GONOGO_$safeName.json';
      await File(filePath).writeAsString(jsonEncode({
        'paradigm': 'GONOGO',
        'version': '2.0',
        'schemaVersion': 2,
        'subject': patientName,
        'meta': {
          ...report.sessionMeta,
          'recordId': report.recordId,
          if (eegSessionMeta != null) ...eegSessionMeta,
        },
        'summaryByCondition':
            report.summaryByCondition.map((s) => s.toJson()).toList(),
        'trials': report.trials.map((t) => t.toJson()).toList(),
      }));
      return filePath;
    } catch (_) {
      return null;
    }
  }

  Future<bool> uploadToCloud(String localId,
      {Map<String, dynamic>? eegSessionMeta}) async {
    if (!AppOfflineMode.allowCloudUpload) return true; // online mode only
    try {
      final dirPath = await _getStoragePath();
      final file = File('$dirPath/$localId.json');
      if (!await file.exists()) return false;
      final localData =
          jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      final result =
          await EPStudioCtl.instance.supabaseCtl.dbInsert(_cloudTableName, {
        'subjectId': localData['guinea_pig_id']?.toString() ?? '',
        'sessionId': localData['session_id']?.toString() ?? '',
        'paradigmName': 'GONOGO',
        'paradigmVersion': '2.0',
        'trialsData': {
          'meta': {
            ...?localData['session_meta'] as Map<String, dynamic>?,
            if (eegSessionMeta != null) ...eegSessionMeta,
          },
          'summaryByCondition': localData['summary_by_condition'],
          'trials': localData['trial_data'],
        },
      });
      if (result.result) {
        final updated = Map<String, dynamic>.from(localData);
        updated['sync_status'] = 1;
        await file.writeAsString(jsonEncode(updated));
        return true;
      }
      return false;
    } catch (_) {
      return false;
    }
  }
}
