import 'dart:convert';
import 'dart:io';

import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:path_provider/path_provider.dart';
import '../Common/Utils/app_offline_mode.dart';

class StroopPhaseMarker {
  final String phase;
  final int onsetMs;
  final Map<String, dynamic>? meta;

  const StroopPhaseMarker(
      {required this.phase, required this.onsetMs, this.meta});

  Map<String, dynamic> toJson() => {
        'phase': phase,
        'onsetMs': onsetMs,
        if (meta != null && meta!.isNotEmpty) 'meta': meta,
      };
}

class StroopTrialData {
  final int trialIndex;
  final int blockIndex;
  final bool isPractice;
  final int colorCount;
  final String condition;
  final String word;
  final String wordColorId;
  final String inkColorId;
  final String? responseColorId;
  final bool isCorrect;
  final bool isMiss;
  final int? fixationOnset;
  final int stimulusOnset;
  final int? stimulusOffset;
  final int? responseOnset;
  final int trialEnd;
  final int? rt;
  final int trialSeed;
  final String outcomeLabel;
  final String stimulusOffsetSource;
  final int? actualStimulusDurationMs;
  final List<StroopPhaseMarker> phaseMarkers;

  StroopTrialData({
    required this.trialIndex,
    required this.blockIndex,
    required this.isPractice,
    required this.colorCount,
    required this.condition,
    required this.word,
    required this.wordColorId,
    required this.inkColorId,
    this.responseColorId,
    required this.isCorrect,
    required this.isMiss,
    this.fixationOnset,
    required this.stimulusOnset,
    this.stimulusOffset,
    this.responseOnset,
    required this.trialEnd,
    this.rt,
    required this.trialSeed,
    this.outcomeLabel = '',
    this.stimulusOffsetSource = 'legacy_unknown',
    this.actualStimulusDurationMs,
    this.phaseMarkers = const [],
  });

  Map<String, dynamic> toJson() => {
        'trialIndex': trialIndex,
        'blockIndex': blockIndex,
        'isPractice': isPractice,
        'colorCount': colorCount,
        'condition': condition,
        'word': word,
        'wordColorId': wordColorId,
        'inkColorId': inkColorId,
        if (responseColorId != null) 'responseColorId': responseColorId,
        'isCorrect': isCorrect,
        'isMiss': isMiss,
        if (fixationOnset != null) 'fixationOnset': fixationOnset,
        'stimulusOnset': stimulusOnset,
        if (stimulusOffset != null) 'stimulusOffset': stimulusOffset,
        if (responseOnset != null) 'responseOnset': responseOnset,
        'trialEnd': trialEnd,
        if (rt != null) 'rt': rt,
        'trialSeed': trialSeed,
        'outcomeLabel': outcomeLabel.isEmpty
            ? (isMiss ? 'miss' : (isCorrect ? 'correct' : 'error'))
            : outcomeLabel,
        'stimulusOffsetSource': stimulusOffsetSource,
        if (actualStimulusDurationMs != null)
          'actualStimulusDurationMs': actualStimulusDurationMs,
        'phaseMarkers': phaseMarkers.map((m) => m.toJson()).toList(),
      };
}

class StroopConditionSummary {
  final String condition;
  final int trialCount;
  final double accuracyMean;
  final double? rtMean;

  StroopConditionSummary({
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

class StroopReportData {
  final String recordId;
  final String? guineaPigId;
  final String? sessionId;
  final int startTime;
  final int endTime;
  final int totalTrials;
  final int formalTrials;
  final int practiceTrials;
  final Map<String, dynamic> sessionMeta;
  final List<StroopTrialData> trials;
  final List<StroopConditionSummary> summaryByCondition;
  final double? interferenceRtMs;

  StroopReportData({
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
    this.interferenceRtMs,
  });
}

class StroopBehaviorController {
  static final StroopBehaviorController _instance =
      StroopBehaviorController._internal();
  factory StroopBehaviorController() => _instance;
  StroopBehaviorController._internal();

  static const String _tableName = 'stroop_behavioral_records';
  static const String _cloudTableName = 't_behavioral_records';
  static const String paradigmVersion = '2.0';
  static const int schemaVersion = 2;

  Future<String> _getStoragePath() async {
    final directory = await getApplicationDocumentsDirectory();
    final dir = Directory('${directory.path}/$_tableName');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir.path;
  }

  static List<StroopConditionSummary> computeSummaryByCondition(
      List<StroopTrialData> trials) {
    final formal = trials.where((t) => !t.isPractice).toList();
    final conditions = ['congruent', 'incongruent'];
    return conditions.map((cond) {
      final group = formal
          .where((t) => t.condition == cond && t.isCorrect && t.rt != null)
          .toList();
      final allCond = formal.where((t) => t.condition == cond).toList();
      final acc = allCond.isEmpty
          ? 0.0
          : allCond.where((t) => t.isCorrect).length / allCond.length;
      final rts = group.map((t) => t.rt!).toList();
      return StroopConditionSummary(
        condition: cond,
        trialCount: allCond.length,
        accuracyMean: acc,
        rtMean: rts.isEmpty ? null : rts.reduce((a, b) => a + b) / rts.length,
      );
    }).toList();
  }

  static double? computeInterferenceRt(List<StroopTrialData> trials) {
    final summary = computeSummaryByCondition(trials);
    final congList = summary.where((s) => s.condition == 'congruent').toList();
    final incongList =
        summary.where((s) => s.condition == 'incongruent').toList();
    if (congList.isEmpty || incongList.isEmpty) return null;
    final congRt = congList.first.rtMean;
    final incongRt = incongList.first.rtMean;
    if (congRt == null || incongRt == null) return null;
    return incongRt - congRt;
  }

  Future<String> saveToLocal(StroopReportData report) async {
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    final dirPath = await _getStoragePath();
    final nowMs = DateTime.now().millisecondsSinceEpoch;

    final data = {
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
      if (report.interferenceRtMs != null)
        'interference_rt_ms': report.interferenceRtMs,
      'sync_status': 0,
      'create_time': nowMs,
      'update_time': nowMs,
      'cloud_table': _cloudTableName,
    };

    await File('$dirPath/$id.json').writeAsString(jsonEncode(data));
    return id;
  }

  Future<String?> saveToRecordingFolder(
    StroopReportData report,
    String recordingFolderPath,
    String patientName, {
    Map<String, dynamic>? eegSessionMeta,
  }) async {
    try {
      final safeName = patientName.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
      final filePath = '$recordingFolderPath/STROOP_$safeName.json';

      final data = {
        'paradigm': 'STROOP',
        'version': paradigmVersion,
        'schemaVersion': schemaVersion,
        'subject': patientName,
        'meta': {
          ...report.sessionMeta,
          'totalTrials': report.totalTrials,
          'formalTrials': report.formalTrials,
          'startTime': report.startTime,
          'endTime': report.endTime,
          'recordId': report.recordId,
          'guineaPigId': report.guineaPigId,
          'sessionId': report.sessionId,
          if (report.interferenceRtMs != null)
            'interferenceRtMs': report.interferenceRtMs,
          if (eegSessionMeta != null) ...eegSessionMeta,
        },
        'summaryByCondition':
            report.summaryByCondition.map((s) => s.toJson()).toList(),
        'trials': report.trials.map((t) => t.toJson()).toList(),
      };

      await File(filePath).writeAsString(jsonEncode(data));
      return filePath;
    } catch (e) {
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

      final result = await EPStudioCtl.instance.supabaseCtl.dbInsert(
        _cloudTableName,
        {
          'subjectId': localData['guinea_pig_id']?.toString() ?? '',
          'sessionId': localData['session_id']?.toString() ?? '',
          'paradigmName': 'STROOP',
          'paradigmVersion': paradigmVersion,
          'trialsData': {
            'meta': {
              ...?localData['session_meta'] as Map<String, dynamic>?,
              'totalTrials': localData['total_trials'],
              'formalTrials': localData['formal_trials'],
              'recordId': localData['record_id'],
              'schemaVersion': schemaVersion,
              if (eegSessionMeta != null) ...eegSessionMeta,
            },
            'summaryByCondition': localData['summary_by_condition'],
            'trials': localData['trial_data'],
          },
        },
      );

      if (result.result) {
        final updated = Map<String, dynamic>.from(localData);
        updated['sync_status'] = 1;
        updated['update_time'] = DateTime.now().millisecondsSinceEpoch;
        await file.writeAsString(jsonEncode(updated));
        return true;
      }
      return false;
    } catch (_) {
      return false;
    }
  }
}
