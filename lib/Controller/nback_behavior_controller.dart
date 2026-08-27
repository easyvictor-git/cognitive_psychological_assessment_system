import 'dart:convert';
import 'dart:io';

import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:path_provider/path_provider.dart';
import '../Common/Utils/app_offline_mode.dart';

class NbackPhaseMarker {
  final String phase;
  final int onsetMs;
  final Map<String, dynamic>? meta;

  const NbackPhaseMarker(
      {required this.phase, required this.onsetMs, this.meta});

  Map<String, dynamic> toJson() => {
        'phase': phase,
        'onsetMs': onsetMs,
        if (meta != null && meta!.isNotEmpty) 'meta': meta,
      };
}

class NbackTrialData {
  final int trialIndex;
  final int blockIndex;
  final bool isPractice;
  final int nLevel;
  final String condition;
  final String letter;
  final bool isTarget;
  final bool userResponded;
  final bool isCorrect;
  final int? fixationOnset;
  final int stimulusOnset;
  final int? stimulusOffset;
  final int? responseOnset;
  final int trialEnd;
  final int? rt;
  final int trialSeed;
  final int segmentIndex;
  final int positionInSegment;
  final String lureType;
  final int? lureDistance;
  final String? comparisonLetter;
  final String outcomeLabel;
  final int? soaFromPreviousMs;
  final int scheduledStimulusOnsetIntervalMs;
  final int? actualStimulusDurationMs;
  final bool responseTerminatedTrial;
  final List<NbackPhaseMarker> phaseMarkers;

  NbackTrialData({
    required this.trialIndex,
    required this.blockIndex,
    required this.isPractice,
    required this.nLevel,
    required this.condition,
    required this.letter,
    required this.isTarget,
    required this.userResponded,
    required this.isCorrect,
    this.fixationOnset,
    required this.stimulusOnset,
    this.stimulusOffset,
    this.responseOnset,
    required this.trialEnd,
    this.rt,
    required this.trialSeed,
    this.segmentIndex = 0,
    this.positionInSegment = 0,
    this.lureType = 'legacy_unknown',
    this.lureDistance,
    this.comparisonLetter,
    this.outcomeLabel = '',
    this.soaFromPreviousMs,
    this.scheduledStimulusOnsetIntervalMs = 0,
    this.actualStimulusDurationMs,
    this.responseTerminatedTrial = true,
    this.phaseMarkers = const [],
  });

  Map<String, dynamic> toJson() => {
        'trialIndex': trialIndex,
        'blockIndex': blockIndex,
        'isPractice': isPractice,
        'nLevel': nLevel,
        'condition': condition,
        'letter': letter,
        'isTarget': isTarget,
        'userResponded': userResponded,
        'isCorrect': isCorrect,
        if (fixationOnset != null) 'fixationOnset': fixationOnset,
        'stimulusOnset': stimulusOnset,
        if (stimulusOffset != null) 'stimulusOffset': stimulusOffset,
        if (responseOnset != null) 'responseOnset': responseOnset,
        'trialEnd': trialEnd,
        if (rt != null) 'rt': rt,
        'trialSeed': trialSeed,
        'segmentIndex': segmentIndex,
        'positionInSegment': positionInSegment,
        'lureType': lureType,
        if (lureDistance != null) 'lureDistance': lureDistance,
        if (comparisonLetter != null) 'comparisonLetter': comparisonLetter,
        'outcomeLabel': outcomeLabel.isEmpty
            ? (isTarget
                ? (userResponded ? 'hit' : 'miss')
                : (userResponded ? 'false_alarm' : 'correct_rejection'))
            : outcomeLabel,
        if (soaFromPreviousMs != null) 'soaFromPreviousMs': soaFromPreviousMs,
        'scheduledStimulusOnsetIntervalMs': scheduledStimulusOnsetIntervalMs,
        if (actualStimulusDurationMs != null)
          'actualStimulusDurationMs': actualStimulusDurationMs,
        'responseTerminatedTrial': responseTerminatedTrial,
        'phaseMarkers': phaseMarkers.map((m) => m.toJson()).toList(),
      };
}

class NbackConditionSummary {
  final String condition;
  final int trialCount;
  final double accuracyMean;
  final double? rtMean;

  NbackConditionSummary({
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

class NbackReportData {
  final String recordId;
  final String? guineaPigId;
  final String? sessionId;
  final int startTime;
  final int endTime;
  final int totalTrials;
  final int formalTrials;
  final int practiceTrials;
  final Map<String, dynamic> sessionMeta;
  final List<NbackTrialData> trials;
  final List<NbackConditionSummary> summaryByCondition;

  NbackReportData({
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

class NbackBehaviorController {
  static final NbackBehaviorController _instance =
      NbackBehaviorController._internal();
  factory NbackBehaviorController() => _instance;
  NbackBehaviorController._internal();

  static const String _tableName = 'nback_behavioral_records';
  static const String _cloudTableName = 't_behavioral_records';
  static const String paradigmVersion = '2.0';
  static const int schemaVersion = 2;

  Future<String> _getStoragePath() async {
    final directory = await getApplicationDocumentsDirectory();
    final dir = Directory('${directory.path}/$_tableName');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir.path;
  }

  static List<NbackConditionSummary> computeSummaryByCondition(
      List<NbackTrialData> trials) {
    final formal = trials.where((t) => !t.isPractice).toList();
    return ['target', 'non_target'].map((cond) {
      final group = formal.where((t) => t.condition == cond).toList();
      final acc = group.isEmpty
          ? 0.0
          : group.where((t) => t.isCorrect).length / group.length;
      final rts = group
          .where((t) => t.isTarget && t.rt != null)
          .map((t) => t.rt!)
          .toList();
      return NbackConditionSummary(
        condition: cond,
        trialCount: group.length,
        accuracyMean: acc,
        rtMean: rts.isEmpty ? null : rts.reduce((a, b) => a + b) / rts.length,
      );
    }).toList();
  }

  Future<String> saveToLocal(NbackReportData report) async {
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    final dirPath = await _getStoragePath();
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    await File('$dirPath/$id.json').writeAsString(jsonEncode({
      'schema_version': schemaVersion,
      'paradigm_version': paradigmVersion,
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
    }));
    return id;
  }

  Future<String?> saveToRecordingFolder(
    NbackReportData report,
    String recordingFolderPath,
    String patientName, {
    Map<String, dynamic>? eegSessionMeta,
  }) async {
    try {
      final safeName = patientName.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
      final filePath = '$recordingFolderPath/NBACK_$safeName.json';
      await File(filePath).writeAsString(jsonEncode({
        'paradigm': 'NBACK',
        'version': paradigmVersion,
        'schemaVersion': schemaVersion,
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
        'paradigmName': 'NBACK',
        'paradigmVersion': paradigmVersion,
        'trialsData': {
          'meta': {
            ...?localData['session_meta'] as Map<String, dynamic>?,
            'schemaVersion': schemaVersion,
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
