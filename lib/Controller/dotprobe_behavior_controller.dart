import 'dart:convert';
import 'dart:io';

import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:path_provider/path_provider.dart';
import '../Common/Utils/app_offline_mode.dart';

class DotProbeTrialData {
  final int trialIndex;
  final int blockIndex;
  final bool isPractice;
  final int stimDurationMs;
  final String condition;
  final String emotionalWord;
  final String neutralWord;
  final String emotionalSide;
  final String probeSide;
  final String? responseSide;
  final bool isCorrect;
  final bool isMiss;
  final int? fixationOnset;
  final int? stimulusOnset;
  final int? stimulusOffset;
  final int? probeOnset;
  final int? probeOffset;
  final int? responseOnset;
  final int trialEnd;
  final int? rt;
  final int trialSeed;
  final String pairId;
  final String pairType;
  final String stimulusSetId;

  DotProbeTrialData({
    required this.trialIndex,
    required this.blockIndex,
    required this.isPractice,
    required this.stimDurationMs,
    required this.condition,
    required this.emotionalWord,
    required this.neutralWord,
    required this.emotionalSide,
    required this.probeSide,
    this.responseSide,
    required this.isCorrect,
    required this.isMiss,
    this.fixationOnset,
    this.stimulusOnset,
    this.stimulusOffset,
    this.probeOnset,
    this.probeOffset,
    this.responseOnset,
    required this.trialEnd,
    this.rt,
    required this.trialSeed,
    this.pairId = 'generic',
    this.pairType = 'generic_emotional',
    this.stimulusSetId = 'generic_v1',
  });

  Map<String, dynamic> toJson() => {
        'trialIndex': trialIndex,
        'blockIndex': blockIndex,
        'isPractice': isPractice,
        'stimDurationMs': stimDurationMs,
        'condition': condition,
        'emotionalWord': emotionalWord,
        'neutralWord': neutralWord,
        'emotionalSide': emotionalSide,
        'probeSide': probeSide,
        if (responseSide != null) 'responseSide': responseSide,
        'isCorrect': isCorrect,
        'isMiss': isMiss,
        if (fixationOnset != null) 'fixationOnset': fixationOnset,
        if (stimulusOnset != null) 'stimulusOnset': stimulusOnset,
        if (stimulusOffset != null) 'stimulusOffset': stimulusOffset,
        if (probeOnset != null) 'probeOnset': probeOnset,
        if (probeOffset != null) 'probeOffset': probeOffset,
        if (responseOnset != null) 'responseOnset': responseOnset,
        'trialEnd': trialEnd,
        if (rt != null) 'rt': rt,
        'trialSeed': trialSeed,
        'pairId': pairId,
        'pairType': pairType,
        'stimulusSetId': stimulusSetId,
      };
}

class DotProbeConditionSummary {
  final String condition;
  final int trialCount;
  final double accuracyMean;
  final double? rtMean;

  DotProbeConditionSummary({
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

class DotProbeReportData {
  final String recordId;
  final String? guineaPigId;
  final String? sessionId;
  final int startTime;
  final int endTime;
  final int totalTrials;
  final int formalTrials;
  final int practiceTrials;
  final Map<String, dynamic> sessionMeta;
  final List<DotProbeTrialData> trials;
  final List<DotProbeConditionSummary> summaryByCondition;
  final double? attentionBiasRtMs;
  final Map<String, double?> attentionBiasByPairType;

  DotProbeReportData({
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
    this.attentionBiasRtMs,
    this.attentionBiasByPairType = const {},
  });
}

class DotProbeBehaviorController {
  static final DotProbeBehaviorController _instance =
      DotProbeBehaviorController._internal();
  factory DotProbeBehaviorController() => _instance;
  DotProbeBehaviorController._internal();

  static const _tableName = 'dotprobe_behavioral_records';
  static const _cloudTableName = 't_behavioral_records';

  static List<DotProbeConditionSummary> computeSummaryByCondition(
      List<DotProbeTrialData> trials) {
    final formal = trials.where((t) => !t.isPractice).toList();
    return ['congruent', 'incongruent'].map((cond) {
      final allCond = formal.where((t) => t.condition == cond).toList();
      final withRt = allCond.where((t) => t.rt != null && !t.isMiss).toList();
      final acc = allCond.isEmpty
          ? 0.0
          : allCond.where((t) => t.isCorrect).length / allCond.length;
      final rts = withRt.map((t) => t.rt!).toList();
      return DotProbeConditionSummary(
        condition: cond,
        trialCount: allCond.length,
        accuracyMean: acc,
        rtMean: rts.isEmpty ? null : rts.reduce((a, b) => a + b) / rts.length,
      );
    }).toList();
  }

  static double? computeAttentionBiasRt(List<DotProbeTrialData> trials) {
    final summary = computeSummaryByCondition(trials);
    final cong = summary.where((s) => s.condition == 'congruent').firstOrNull;
    final incong =
        summary.where((s) => s.condition == 'incongruent').firstOrNull;
    if (cong?.rtMean == null || incong?.rtMean == null) return null;
    return incong!.rtMean! - cong!.rtMean!;
  }

  static Map<String, double?> computeAttentionBiasByPairType(
      List<DotProbeTrialData> trials) {
    final result = <String, double?>{};
    final types = trials
        .where((t) => !t.isPractice && t.pairType != 'neutral_neutral')
        .map((t) => t.pairType)
        .toSet();
    for (final type in types) {
      result[type] = computeAttentionBiasRt(
        trials.where((t) => !t.isPractice && t.pairType == type).toList(),
      );
    }
    return result;
  }

  Future<String> _getStoragePath() async {
    final directory = await getApplicationDocumentsDirectory();
    final dir = Directory('${directory.path}/$_tableName');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir.path;
  }

  Future<String> saveToLocal(DotProbeReportData report) async {
    final id = DateTime.now().millisecondsSinceEpoch.toString();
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
      if (report.attentionBiasRtMs != null)
        'attention_bias_rt_ms': report.attentionBiasRtMs,
      'attention_bias_by_pair_type': report.attentionBiasByPairType,
      'sync_status': 0,
      'create_time': nowMs,
      'update_time': nowMs,
      'cloud_table': _cloudTableName,
    };
    await File('${await _getStoragePath()}/$id.json')
        .writeAsString(jsonEncode(data));
    return id;
  }

  Future<String?> saveToRecordingFolder(
    DotProbeReportData report,
    String recordingFolderPath,
    String patientName, {
    Map<String, dynamic>? eegSessionMeta,
  }) async {
    try {
      final safeName = patientName.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
      final filePath = '$recordingFolderPath/DOTPROBE_$safeName.json';
      final data = {
        'paradigm': 'DOTPROBE',
        'version': '2.0',
        'subject': patientName,
        'meta': {
          ...report.sessionMeta,
          'totalTrials': report.totalTrials,
          'formalTrials': report.formalTrials,
          'recordId': report.recordId,
          if (report.attentionBiasRtMs != null)
            'attentionBiasRtMs': report.attentionBiasRtMs,
          'attentionBiasByPairType': report.attentionBiasByPairType,
          if (eegSessionMeta != null) ...eegSessionMeta,
        },
        'summaryByCondition':
            report.summaryByCondition.map((s) => s.toJson()).toList(),
        'trials': report.trials.map((t) => t.toJson()).toList(),
      };
      await File(filePath).writeAsString(jsonEncode(data));
      return filePath;
    } catch (_) {
      return null;
    }
  }

  Future<bool> uploadToCloud(String localId,
      {Map<String, dynamic>? eegSessionMeta}) async {
    if (!AppOfflineMode.allowCloudUpload) return true; // online mode only
    try {
      final file = File('${await _getStoragePath()}/$localId.json');
      if (!await file.exists()) return false;
      final localData =
          jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      final result = await EPStudioCtl.instance.supabaseCtl.dbInsert(
        _cloudTableName,
        {
          'subjectId': localData['guinea_pig_id']?.toString() ?? '',
          'sessionId': localData['session_id']?.toString() ?? '',
          'paradigmName': 'DOTPROBE',
          'paradigmVersion': '2.0',
          'trialsData': {
            'meta': {
              ...?localData['session_meta'] as Map<String, dynamic>?,
              'recordId': localData['record_id'],
              if (eegSessionMeta != null) ...eegSessionMeta,
            },
            'summaryByCondition': localData['summary_by_condition'],
            'attentionBiasByPairType': localData['attention_bias_by_pair_type'],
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

extension _FirstOrNull<E> on Iterable<E> {
  E? get firstOrNull => isEmpty ? null : first;
}
