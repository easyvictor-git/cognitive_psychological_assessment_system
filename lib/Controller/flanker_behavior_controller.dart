import 'dart:convert';
import 'dart:io';

import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:path_provider/path_provider.dart';
import '../Common/Utils/app_offline_mode.dart';

class FlankerTrialData {
  final int trialIndex;
  final int blockIndex;
  final bool isPractice;
  final int soaMs;
  final String condition;
  final String centerDirection;
  final String arrowPattern;
  final String? responseDirection;
  final bool isCorrect;
  final bool isMiss;
  final int? fixationOnset;
  final int stimulusOnset;
  final int? responseOnset;
  final int trialEnd;
  final int? rt;
  final int trialSeed;

  FlankerTrialData({
    required this.trialIndex,
    required this.blockIndex,
    required this.isPractice,
    required this.soaMs,
    required this.condition,
    required this.centerDirection,
    required this.arrowPattern,
    this.responseDirection,
    required this.isCorrect,
    required this.isMiss,
    this.fixationOnset,
    required this.stimulusOnset,
    this.responseOnset,
    required this.trialEnd,
    this.rt,
    required this.trialSeed,
  });

  Map<String, dynamic> toJson() => {
        'trialIndex': trialIndex,
        'blockIndex': blockIndex,
        'isPractice': isPractice,
        'soaMs': soaMs,
        'condition': condition,
        'centerDirection': centerDirection,
        'arrowPattern': arrowPattern,
        if (responseDirection != null) 'responseDirection': responseDirection,
        'isCorrect': isCorrect,
        'isMiss': isMiss,
        if (fixationOnset != null) 'fixationOnset': fixationOnset,
        'stimulusOnset': stimulusOnset,
        if (responseOnset != null) 'responseOnset': responseOnset,
        'trialEnd': trialEnd,
        if (rt != null) 'rt': rt,
        'trialSeed': trialSeed,
      };
}

class FlankerConditionSummary {
  final String condition;
  final int trialCount;
  final double accuracyMean;
  final double? rtMean;

  FlankerConditionSummary({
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

class FlankerReportData {
  final String recordId;
  final String? guineaPigId;
  final String? sessionId;
  final int startTime;
  final int endTime;
  final int totalTrials;
  final int formalTrials;
  final int practiceTrials;
  final Map<String, dynamic> sessionMeta;
  final List<FlankerTrialData> trials;
  final List<FlankerConditionSummary> summaryByCondition;
  final double? interferenceRtMs;

  FlankerReportData({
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

class FlankerBehaviorController {
  static final FlankerBehaviorController _instance = FlankerBehaviorController._internal();
  factory FlankerBehaviorController() => _instance;
  FlankerBehaviorController._internal();

  static const String _tableName = 'flanker_behavioral_records';
  static const String _cloudTableName = 't_behavioral_records';

  Future<String> _getStoragePath() async {
    final directory = await getApplicationDocumentsDirectory();
    final dir = Directory('${directory.path}/$_tableName');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir.path;
  }

  static List<FlankerConditionSummary> computeSummaryByCondition(List<FlankerTrialData> trials) {
    final formal = trials.where((t) => !t.isPractice && !t.isMiss).toList();
    return ['congruent', 'incongruent'].map((cond) {
      final allCond = formal.where((t) => t.condition == cond).toList();
      final withRt = allCond.where((t) => t.rt != null).toList();
      final acc = allCond.isEmpty ? 0.0 : allCond.where((t) => t.isCorrect).length / allCond.length;
      final rts = withRt.map((t) => t.rt!).toList();
      return FlankerConditionSummary(
        condition: cond,
        trialCount: allCond.length,
        accuracyMean: acc,
        rtMean: rts.isEmpty ? null : rts.reduce((a, b) => a + b) / rts.length,
      );
    }).toList();
  }

  static double? computeInterferenceRt(List<FlankerTrialData> trials) {
    final summary = computeSummaryByCondition(trials);
    final cong = summary.where((s) => s.condition == 'congruent').toList();
    final incong = summary.where((s) => s.condition == 'incongruent').toList();
    if (cong.isEmpty || incong.isEmpty) return null;
    final cRt = cong.first.rtMean;
    final iRt = incong.first.rtMean;
    if (cRt == null || iRt == null) return null;
    return iRt - cRt;
  }

  Future<String> saveToLocal(FlankerReportData report) async {
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    final dirPath = await _getStoragePath();
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    await File('$dirPath/$id.json').writeAsString(jsonEncode({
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
      'summary_by_condition': report.summaryByCondition.map((s) => s.toJson()).toList(),
      if (report.interferenceRtMs != null) 'interference_rt_ms': report.interferenceRtMs,
      'sync_status': 0,
      'create_time': nowMs,
      'update_time': nowMs,
      'cloud_table': _cloudTableName,
    }));
    return id;
  }

  Future<String?> saveToRecordingFolder(
    FlankerReportData report,
    String recordingFolderPath,
    String patientName, {
    Map<String, dynamic>? eegSessionMeta,
  }) async {
    try {
      final safeName = patientName.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
      final filePath = '$recordingFolderPath/FLANKER_$safeName.json';
      await File(filePath).writeAsString(jsonEncode({
        'paradigm': 'FLANKER',
        'version': '1.0',
        'subject': patientName,
        'meta': {
          ...report.sessionMeta,
          'recordId': report.recordId,
          if (report.interferenceRtMs != null) 'interferenceRtMs': report.interferenceRtMs,
          if (eegSessionMeta != null) ...eegSessionMeta,
        },
        'summaryByCondition': report.summaryByCondition.map((s) => s.toJson()).toList(),
        'trials': report.trials.map((t) => t.toJson()).toList(),
      }));
      return filePath;
    } catch (_) {
      return null;
    }
  }

  Future<bool> uploadToCloud(String localId, {Map<String, dynamic>? eegSessionMeta}) async {
    if (!AppOfflineMode.allowCloudUpload) return true; // online mode only
    try {
      final dirPath = await _getStoragePath();
      final file = File('$dirPath/$localId.json');
      if (!await file.exists()) return false;
      final localData = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      final result = await EPStudioCtl.instance.supabaseCtl.dbInsert(_cloudTableName, {
        'subjectId': localData['guinea_pig_id']?.toString() ?? '',
        'sessionId': localData['session_id']?.toString() ?? '',
        'paradigmName': 'FLANKER',
        'paradigmVersion': '1.0',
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
