import 'dart:convert';
import 'dart:io';

import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:path_provider/path_provider.dart';
import '../Common/Utils/app_offline_mode.dart';

class WcstPhaseMarker {
  final String phase;
  final int onsetMs;
  final Map<String, dynamic>? meta;

  const WcstPhaseMarker(
      {required this.phase, required this.onsetMs, this.meta});

  Map<String, dynamic> toJson() => {
        'phase': phase,
        'onsetMs': onsetMs,
        if (meta != null && meta!.isNotEmpty) 'meta': meta,
      };
}

class WcstTrialData {
  final int trialIndex;
  final int blockIndex;
  final bool isPractice;
  final int cardIndex;
  final String rule;
  final int keyIndex;
  final bool isCorrect;
  final bool isPerseverative;
  final int? cardOnset;
  final int? responseOnset;
  final int? feedbackOnset;
  final int? feedbackOffset;
  final int? feedbackEnd;
  final int? trialEnd;
  final int? rt;
  final String? previousRule;
  final String nextRule;
  final bool ruleSwitched;
  final int categoryIndexBefore;
  final int categoriesCompletedAfter;
  final int consecutiveCorrectBefore;
  final int consecutiveCorrectAfter;
  final Map<String, dynamic> responseCard;
  final Map<String, dynamic> selectedKeyCard;
  final List<String> matchingDimensions;
  final int deckSeed;
  final bool feedbackShown;
  final List<WcstPhaseMarker> phaseMarkers;

  WcstTrialData({
    required this.trialIndex,
    required this.blockIndex,
    required this.isPractice,
    required this.cardIndex,
    required this.rule,
    required this.keyIndex,
    required this.isCorrect,
    required this.isPerseverative,
    this.cardOnset,
    this.responseOnset,
    this.feedbackOnset,
    this.feedbackOffset,
    this.feedbackEnd,
    this.trialEnd,
    this.rt,
    this.previousRule,
    this.nextRule = '',
    this.ruleSwitched = false,
    this.categoryIndexBefore = 1,
    this.categoriesCompletedAfter = 0,
    this.consecutiveCorrectBefore = 0,
    this.consecutiveCorrectAfter = 0,
    this.responseCard = const {},
    this.selectedKeyCard = const {},
    this.matchingDimensions = const [],
    this.deckSeed = 0,
    this.feedbackShown = true,
    this.phaseMarkers = const [],
  });

  Map<String, dynamic> toJson() => {
        'trialIndex': trialIndex,
        'blockIndex': blockIndex,
        'isPractice': isPractice,
        'cardIndex': cardIndex,
        'rule': rule,
        'keyIndex': keyIndex,
        'isCorrect': isCorrect,
        'isPerseverative': isPerseverative,
        if (cardOnset != null) 'cardOnset': cardOnset,
        if (responseOnset != null) 'responseOnset': responseOnset,
        if (feedbackOnset != null) 'feedbackOnset': feedbackOnset,
        if (feedbackOffset != null) 'feedbackOffset': feedbackOffset,
        if (feedbackEnd != null) 'feedbackEnd': feedbackEnd,
        if (trialEnd != null) 'trialEnd': trialEnd,
        if (rt != null) 'rt': rt,
        if (previousRule != null) 'previousRule': previousRule,
        'nextRule': nextRule.isEmpty ? rule : nextRule,
        'ruleSwitched': ruleSwitched,
        'categoryIndexBefore': categoryIndexBefore,
        'categoriesCompletedAfter': categoriesCompletedAfter,
        'consecutiveCorrectBefore': consecutiveCorrectBefore,
        'consecutiveCorrectAfter': consecutiveCorrectAfter,
        'responseCard': responseCard,
        'selectedKeyCard': selectedKeyCard,
        'matchingDimensions': matchingDimensions,
        'deckSeed': deckSeed,
        'feedbackShown': feedbackShown,
        'phaseMarkers': phaseMarkers.map((m) => m.toJson()).toList(),
        'paradigmFamily': 'WCST',
      };
}

class WcstReportData {
  final String recordId;
  final String? guineaPigId;
  final String? sessionId;
  final int startTime;
  final int endTime;
  final int totalTrials;
  final int categoriesCompleted;
  final int perseverativeErrors;
  final double accuracy;
  final Map<String, dynamic> sessionMeta;
  final List<WcstTrialData> trials;

  WcstReportData({
    required this.recordId,
    this.guineaPigId,
    this.sessionId,
    required this.startTime,
    required this.endTime,
    required this.totalTrials,
    required this.categoriesCompleted,
    required this.perseverativeErrors,
    required this.accuracy,
    required this.sessionMeta,
    required this.trials,
  });
}

class WcstBehaviorController {
  static final WcstBehaviorController _instance =
      WcstBehaviorController._internal();
  factory WcstBehaviorController() => _instance;
  WcstBehaviorController._internal();

  static const _tableName = 'wcst_behavioral_records';
  static const _cloudTableName = 't_behavioral_records';
  static const paradigmVersion = '2.0';
  static const schemaVersion = 2;

  Future<String> _dir() async {
    final d = Directory(
        '${(await getApplicationDocumentsDirectory()).path}/$_tableName');
    if (!await d.exists()) await d.create(recursive: true);
    return d.path;
  }

  Future<String> saveToLocal(WcstReportData report) async {
    final id = DateTime.now().millisecondsSinceEpoch.toString();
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
      'categories_completed': report.categoriesCompleted,
      'perseverative_errors': report.perseverativeErrors,
      'accuracy': report.accuracy,
      'session_meta': report.sessionMeta,
      'trial_data': report.trials.map((t) => t.toJson()).toList(),
      'sync_status': 0,
      'cloud_table': _cloudTableName,
    };
    await File('${await _dir()}/$id.json').writeAsString(jsonEncode(data));
    return id;
  }

  Future<String?> saveToRecordingFolder(
    WcstReportData report,
    String recordingFolderPath,
    String patientName, {
    Map<String, dynamic>? eegSessionMeta,
  }) async {
    try {
      final safeName = patientName.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
      final path = '$recordingFolderPath/WCST_$safeName.json';
      await File(path).writeAsString(jsonEncode({
        'paradigm': 'WCST',
        'version': paradigmVersion,
        'schemaVersion': schemaVersion,
        'subject': patientName,
        'meta': {
          ...report.sessionMeta,
          if (eegSessionMeta != null) ...eegSessionMeta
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
      final localData =
          jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      final result = await EPStudioCtl.instance.supabaseCtl.dbInsert(
        _cloudTableName,
        {
          'subjectId': localData['guinea_pig_id']?.toString() ?? '',
          'sessionId': localData['session_id']?.toString() ?? '',
          'paradigmName': 'WCST',
          'paradigmVersion': paradigmVersion,
          'trialsData': {
            'meta': {
              ...?localData['session_meta'] as Map<String, dynamic>?,
              'recordId': localData['record_id'],
              'schemaVersion': schemaVersion,
              if (eegSessionMeta != null) ...eegSessionMeta,
            },
            'trials': localData['trial_data'],
          },
        },
      );
      if (result.result) {
        final updated = Map<String, dynamic>.from(localData)
          ..['sync_status'] = 1;
        await file.writeAsString(jsonEncode(updated));
        return true;
      }
      return false;
    } catch (_) {
      return false;
    }
  }
}
