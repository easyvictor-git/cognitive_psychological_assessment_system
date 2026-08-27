import 'dart:convert';
import 'dart:io';

import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:path_provider/path_provider.dart';
import '../Common/Utils/app_offline_mode.dart';

class DmsTrialData {
  final int trialIndex;
  final int blockIndex;
  final bool isPractice;
  final int delaySec;
  final String condition;
  final String gridMode;
  final String nonMatchDifficulty;
  final List<Map<String, dynamic>> sampleCells;
  final List<Map<String, dynamic>> testCells;
  final String sampleShape;
  final int sampleColor;
  final String testShape;
  final int testColor;
  final bool isMatch;
  final bool? userSaidMatch;
  final bool isCorrect;
  final bool isMiss;
  final int? fixationOnset;
  final int? sampleOnset;
  final int? sampleOffset;
  final int? testOnset;
  final int? responseOnset;
  final int trialEnd;
  final int? rt;
  final int trialSeed;

  DmsTrialData({
    required this.trialIndex,
    required this.blockIndex,
    required this.isPractice,
    required this.delaySec,
    required this.condition,
    required this.gridMode,
    required this.nonMatchDifficulty,
    required this.sampleCells,
    required this.testCells,
    required this.sampleShape,
    required this.sampleColor,
    required this.testShape,
    required this.testColor,
    required this.isMatch,
    this.userSaidMatch,
    required this.isCorrect,
    required this.isMiss,
    this.fixationOnset,
    this.sampleOnset,
    this.sampleOffset,
    this.testOnset,
    this.responseOnset,
    required this.trialEnd,
    this.rt,
    required this.trialSeed,
  });

  Map<String, dynamic> toJson() => {
        'trialIndex': trialIndex,
        'blockIndex': blockIndex,
        'isPractice': isPractice,
        'delaySec': delaySec,
        'condition': condition,
        'gridMode': gridMode,
        'nonMatchDifficulty': nonMatchDifficulty,
        'sampleCells': sampleCells,
        'testCells': testCells,
        'sampleShape': sampleShape,
        'sampleColor': sampleColor,
        'testShape': testShape,
        'testColor': testColor,
        'isMatch': isMatch,
        'paradigmFamily': 'CANTAB_DMS_GRID',
        if (userSaidMatch != null) 'userSaidMatch': userSaidMatch,
        'isCorrect': isCorrect,
        'isMiss': isMiss,
        if (fixationOnset != null) 'fixationOnset': fixationOnset,
        if (sampleOnset != null) 'sampleOnset': sampleOnset,
        if (sampleOffset != null) 'sampleOffset': sampleOffset,
        if (testOnset != null) 'testOnset': testOnset,
        if (responseOnset != null) 'responseOnset': responseOnset,
        'trialEnd': trialEnd,
        if (rt != null) 'rt': rt,
        'trialSeed': trialSeed,
      };
}

class DmsConditionSummary {
  final String condition;
  final int trialCount;
  final double accuracyMean;
  final double? rtMean;

  DmsConditionSummary({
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

class DmsReportData {
  final String recordId;
  final String? guineaPigId;
  final String? sessionId;
  final int startTime;
  final int endTime;
  final int totalTrials;
  final int formalTrials;
  final int practiceTrials;
  final Map<String, dynamic> sessionMeta;
  final List<DmsTrialData> trials;
  final List<DmsConditionSummary> summaryByCondition;

  DmsReportData({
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

class DmsBehaviorController {
  static final DmsBehaviorController _instance = DmsBehaviorController._internal();
  factory DmsBehaviorController() => _instance;
  DmsBehaviorController._internal();

  static const String _tableName = 'dms_behavioral_records';
  static const String _cloudTableName = 't_behavioral_records';

  Future<String> _getStoragePath() async {
    final directory = await getApplicationDocumentsDirectory();
    final dir = Directory('${directory.path}/$_tableName');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir.path;
  }

  static List<DmsConditionSummary> computeSummaryByCondition(List<DmsTrialData> trials) {
    final formal = trials.where((t) => !t.isPractice && !t.isMiss).toList();
    return ['match', 'non_match'].map((cond) {
      final group = formal.where((t) => t.condition == cond).toList();
      final acc = group.isEmpty ? 0.0 : group.where((t) => t.isCorrect).length / group.length;
      final rts = group.where((t) => t.rt != null).map((t) => t.rt!).toList();
      return DmsConditionSummary(
        condition: cond,
        trialCount: group.length,
        accuracyMean: acc,
        rtMean: rts.isEmpty ? null : rts.reduce((a, b) => a + b) / rts.length,
      );
    }).toList();
  }

  Future<String> saveToLocal(DmsReportData report) async {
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
      'sync_status': 0,
      'create_time': nowMs,
      'update_time': nowMs,
      'cloud_table': _cloudTableName,
    }));
    return id;
  }

  Future<String?> saveToRecordingFolder(
    DmsReportData report,
    String recordingFolderPath,
    String patientName, {
    Map<String, dynamic>? eegSessionMeta,
  }) async {
    try {
      final safeName = patientName.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
      final filePath = '$recordingFolderPath/DMS_$safeName.json';
      await File(filePath).writeAsString(jsonEncode({
        'paradigm': 'DMS',
        'version': '1.0',
        'subject': patientName,
        'meta': {
          ...report.sessionMeta,
          'recordId': report.recordId,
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
        'paradigmName': 'DMS',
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
