import 'dart:convert';
import 'dart:io';

import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:path_provider/path_provider.dart';
import '../Common/Utils/app_offline_mode.dart';

class SwmTouchRecord {
  final int boxIndex;
  final int timestampMs;
  final String outcome;
  final int? searchIndex;
  final int? tokenIndex;
  final bool isSearchStart;

  const SwmTouchRecord({
    required this.boxIndex,
    required this.timestampMs,
    required this.outcome,
    this.searchIndex,
    this.tokenIndex,
    this.isSearchStart = false,
  });

  Map<String, dynamic> toJson() => {
        'boxIndex': boxIndex,
        'timestampMs': timestampMs,
        'outcome': outcome,
        if (searchIndex != null) 'searchIndex': searchIndex,
        if (tokenIndex != null) 'tokenIndex': tokenIndex,
        'isSearchStart': isSearchStart,
      };
}

int swmStrategyDistinctStartCount(Iterable<int> searchStartBoxes) =>
    searchStartBoxes.toSet().length;

int swmTotalErrors({
  required int withinErrors,
  required int betweenErrors,
  required int doubleErrors,
}) =>
    withinErrors + betweenErrors - doubleErrors;

/// 单题内阶段打标（与 EEG CSV `timestamp_ms` 对齐，用于离线锁时）。
class SwmPhaseMarker {
  final String phase;
  final int onsetMs;
  final Map<String, dynamic>? meta;

  const SwmPhaseMarker({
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

/// CANTAB SWM 单题（problem）行为记录。
class SwmTrialData {
  final int trialIndex;
  final int blockIndex;
  final int problemIndex;
  final bool isPractice;
  final int boxCount;
  final int tokensRequired;
  final int tokensFound;
  final int withinErrors;
  final int betweenErrors;
  final int doubleErrors;
  final int totalErrors;
  final int strategyScore;
  final bool completed;
  final bool timedOut;
  final int? fixationOnset;

  /// 搜索界面呈现（箱阵可见），等同刺激 onset。
  final int? searchDisplayOnset;

  /// 首次开箱点击（运动/决策起始，可与 searchDisplay 分分析）。
  final int? firstTouchOnset;
  final int trialEnd;
  final int? durationMs;
  final int trialSeed;
  final List<SwmTouchRecord> touches;
  final List<SwmPhaseMarker> phaseMarkers;
  final List<List<double>> boxPositions;
  final List<int> boxColorsArgb;
  final List<int> tokenBoxSequence;
  final List<int> searchStartBoxes;

  SwmTrialData({
    required this.trialIndex,
    required this.blockIndex,
    required this.problemIndex,
    required this.isPractice,
    required this.boxCount,
    required this.tokensRequired,
    required this.tokensFound,
    required this.withinErrors,
    required this.betweenErrors,
    this.doubleErrors = 0,
    int? totalErrors,
    required this.strategyScore,
    required this.completed,
    this.timedOut = false,
    this.fixationOnset,
    this.searchDisplayOnset,
    this.firstTouchOnset,
    required this.trialEnd,
    this.durationMs,
    required this.trialSeed,
    this.touches = const [],
    this.phaseMarkers = const [],
    this.boxPositions = const [],
    this.boxColorsArgb = const [],
    this.tokenBoxSequence = const [],
    this.searchStartBoxes = const [],
  }) : totalErrors = totalErrors ??
            swmTotalErrors(
              withinErrors: withinErrors,
              betweenErrors: betweenErrors,
              doubleErrors: doubleErrors,
            );

  /// 兼容旧字段名 / 导出脚本。
  int? get searchOnset => searchDisplayOnset;

  Map<String, dynamic> toJson() => {
        'trialIndex': trialIndex,
        'blockIndex': blockIndex,
        'problemIndex': problemIndex,
        'isPractice': isPractice,
        'boxCount': boxCount,
        'tokensRequired': tokensRequired,
        'tokensFound': tokensFound,
        'withinErrors': withinErrors,
        'betweenErrors': betweenErrors,
        'doubleErrors': doubleErrors,
        'totalErrors': totalErrors,
        'strategyScore': strategyScore,
        'strategyDefinition': 'distinct_search_start_boxes',
        'completed': completed,
        'timedOut': timedOut,
        if (fixationOnset != null) 'fixationOnset': fixationOnset,
        if (searchDisplayOnset != null)
          'searchDisplayOnset': searchDisplayOnset,
        if (searchDisplayOnset != null) 'searchOnset': searchDisplayOnset,
        if (firstTouchOnset != null) 'firstTouchOnset': firstTouchOnset,
        'trialEnd': trialEnd,
        if (durationMs != null) 'durationMs': durationMs,
        'trialSeed': trialSeed,
        'touches': touches.map((t) => t.toJson()).toList(),
        'phaseMarkers': phaseMarkers.map((m) => m.toJson()).toList(),
        'boxPositions': boxPositions,
        'boxColorsArgb': boxColorsArgb,
        'tokenBoxSequence': tokenBoxSequence,
        'searchStartBoxes': searchStartBoxes,
      };
}

class SwmReportData {
  final String recordId;
  final String? guineaPigId;
  final String? sessionId;
  final int startTime;
  final int endTime;
  final int totalTrials;
  final int formalTrials;
  final Map<String, dynamic> sessionMeta;
  final List<SwmTrialData> trials;
  final double? completionRate;
  final double? meanWithinErrors;
  final double? meanBetweenErrors;
  final double? meanStrategy;

  SwmReportData({
    required this.recordId,
    this.guineaPigId,
    this.sessionId,
    required this.startTime,
    required this.endTime,
    required this.totalTrials,
    required this.formalTrials,
    required this.sessionMeta,
    required this.trials,
    this.completionRate,
    this.meanWithinErrors,
    this.meanBetweenErrors,
    this.meanStrategy,
  });
}

class SwmBehaviorController {
  static final SwmBehaviorController _instance =
      SwmBehaviorController._internal();
  factory SwmBehaviorController() => _instance;
  SwmBehaviorController._internal();

  static const _tableName = 'swm_behavioral_records';
  static const _cloudTable = 't_behavioral_records';

  static SwmReportData buildReport({
    required String recordId,
    required String? guineaPigId,
    required String sessionId,
    required int startTime,
    required int endTime,
    required Map<String, dynamic> sessionMeta,
    required List<SwmTrialData> trials,
  }) {
    final formal = trials.where((t) => !t.isPractice).toList();
    double? completionRate;
    double? meanWithin;
    double? meanBetween;
    double? meanStrategy;
    if (formal.isNotEmpty) {
      completionRate = formal.where((t) => t.completed).length / formal.length;
      meanWithin = formal.map((t) => t.withinErrors).reduce((a, b) => a + b) /
          formal.length;
      meanBetween = formal.map((t) => t.betweenErrors).reduce((a, b) => a + b) /
          formal.length;
      final strategyEligible = formal.where((t) => t.boxCount >= 6).toList();
      if (strategyEligible.isNotEmpty) {
        meanStrategy = strategyEligible
                .map((t) => t.strategyScore)
                .reduce((a, b) => a + b) /
            strategyEligible.length;
      }
    }
    return SwmReportData(
      recordId: recordId,
      guineaPigId: guineaPigId,
      sessionId: sessionId,
      startTime: startTime,
      endTime: endTime,
      totalTrials: trials.length,
      formalTrials: formal.length,
      sessionMeta: sessionMeta,
      trials: trials,
      completionRate: completionRate,
      meanWithinErrors: meanWithin,
      meanBetweenErrors: meanBetween,
      meanStrategy: meanStrategy,
    );
  }

  Future<String> _dir() async {
    final d = Directory(
        '${(await getApplicationDocumentsDirectory()).path}/$_tableName');
    if (!await d.exists()) await d.create(recursive: true);
    return d.path;
  }

  Future<String> saveToLocal(SwmReportData report) async {
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    final now = DateTime.now().millisecondsSinceEpoch;
    final data = {
      'id': id,
      'record_id': report.recordId,
      'guinea_pig_id': report.guineaPigId,
      'session_id': report.sessionId,
      'start_time': report.startTime,
      'end_time': report.endTime,
      'total_trials': report.totalTrials,
      'formal_trials': report.formalTrials,
      'session_meta': report.sessionMeta,
      'trial_data': report.trials.map((t) => t.toJson()).toList(),
      if (report.completionRate != null)
        'completion_rate': report.completionRate,
      if (report.meanWithinErrors != null)
        'mean_within_errors': report.meanWithinErrors,
      if (report.meanBetweenErrors != null)
        'mean_between_errors': report.meanBetweenErrors,
      if (report.meanStrategy != null) 'mean_strategy': report.meanStrategy,
      'sync_status': 0,
      'create_time': now,
      'update_time': now,
      'cloud_table': _cloudTable,
    };
    await File('${await _dir()}/$id.json').writeAsString(jsonEncode(data));
    return id;
  }

  Future<String?> saveToRecordingFolder(
    SwmReportData report,
    String folder,
    String name, {
    Map<String, dynamic>? eegSessionMeta,
  }) async {
    try {
      final safe = name.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
      final path = '$folder/SWM_$safe.json';
      await File(path).writeAsString(jsonEncode({
        'paradigm': 'SWM',
        'version': '2.2',
        'schemaVersion': 2,
        'paradigmFamily': 'CANTAB_SWM',
        'subject': name,
        'meta': {
          ...report.sessionMeta,
          if (eegSessionMeta != null) ...eegSessionMeta
        },
        'summary': {
          if (report.completionRate != null)
            'completionRate': report.completionRate,
          if (report.meanWithinErrors != null)
            'meanWithinErrors': report.meanWithinErrors,
          if (report.meanBetweenErrors != null)
            'meanBetweenErrors': report.meanBetweenErrors,
          if (report.meanStrategy != null) 'meanStrategy': report.meanStrategy,
        },
        'trials': report.trials.map((t) => t.toJson()).toList(),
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
      final local =
          jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      final res = await EPStudioCtl.instance.supabaseCtl.dbInsert(_cloudTable, {
        'subjectId': local['guinea_pig_id']?.toString() ?? '',
        'sessionId': local['session_id']?.toString() ?? '',
        'paradigmName': 'SWM',
        'paradigmVersion': '2.2',
        'trialsData': {
          'meta': {
            ...?local['session_meta'] as Map<String, dynamic>?,
            'totalTrials': local['total_trials'],
            'recordId': local['record_id'],
            if (eegSessionMeta != null) ...eegSessionMeta,
          },
          'summary': {
            if (local['completion_rate'] != null)
              'completionRate': local['completion_rate'],
            if (local['mean_within_errors'] != null)
              'meanWithinErrors': local['mean_within_errors'],
            if (local['mean_between_errors'] != null)
              'meanBetweenErrors': local['mean_between_errors'],
            if (local['mean_strategy'] != null)
              'meanStrategy': local['mean_strategy'],
          },
          'trials': local['trial_data'],
        },
      });
      if (res.result) {
        local['sync_status'] = 1;
        await file.writeAsString(jsonEncode(local));
      }
      return res.result;
    } catch (_) {
      return false;
    }
  }
}
