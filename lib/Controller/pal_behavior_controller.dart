import 'dart:convert';
import 'dart:io';

import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:path_provider/path_provider.dart';
import '../Common/Utils/app_offline_mode.dart';

class PalPhaseMarker {
  final String phase;
  final int onsetMs;
  final Map<String, dynamic>? meta;

  const PalPhaseMarker({
    required this.phase,
    required this.onsetMs,
    this.meta,
  });

  Map<String, dynamic> toJson() => {
        'phase': phase,
        'onsetMs': onsetMs,
        if (meta != null && meta!.isNotEmpty) 'meta': meta,
      };

  factory PalPhaseMarker.fromJson(Map<String, dynamic> json) => PalPhaseMarker(
        phase: json['phase']?.toString() ?? '',
        onsetMs: (json['onsetMs'] as num?)?.toInt() ?? 0,
        meta: json['meta'] is Map
            ? Map<String, dynamic>.from(json['meta'] as Map)
            : null,
      );
}

class PalEncodingEvent {
  final int sequenceIndex;
  final int boxIndex;
  final int? patternId;
  final int? patternSeed;
  final int onsetMs;
  final int offsetMs;
  final bool renderConfirmed;
  final Map<String, dynamic>? patternVisualSpecification;

  const PalEncodingEvent({
    required this.sequenceIndex,
    required this.boxIndex,
    this.patternId,
    this.patternSeed,
    required this.onsetMs,
    required this.offsetMs,
    this.renderConfirmed = false,
    this.patternVisualSpecification,
  });

  bool get isPattern => patternId != null;

  Map<String, dynamic> toJson() => {
        'sequenceIndex': sequenceIndex,
        'boxIndex': boxIndex,
        'containsPattern': isPattern,
        if (patternId != null) 'patternId': patternId,
        if (patternSeed != null) 'patternSeed': patternSeed,
        'onsetMs': onsetMs,
        'offsetMs': offsetMs,
        'renderConfirmed': renderConfirmed,
        if (patternVisualSpecification != null)
          'patternVisualSpecification': patternVisualSpecification,
      };

  factory PalEncodingEvent.fromJson(Map<String, dynamic> json) =>
      PalEncodingEvent(
        sequenceIndex: (json['sequenceIndex'] as num?)?.toInt() ?? 0,
        boxIndex: (json['boxIndex'] as num?)?.toInt() ?? 0,
        patternId: (json['patternId'] as num?)?.toInt(),
        patternSeed: (json['patternSeed'] as num?)?.toInt(),
        onsetMs: (json['onsetMs'] as num?)?.toInt() ?? 0,
        offsetMs: (json['offsetMs'] as num?)?.toInt() ?? 0,
        renderConfirmed: json['renderConfirmed'] as bool? ?? false,
        patternVisualSpecification: json['patternVisualSpecification'] is Map
            ? Map<String, dynamic>.from(
                json['patternVisualSpecification'] as Map,
              )
            : null,
      );
}

class PalStageAttemptData {
  final String stageAttemptId;
  final String stageId;
  final int blockIndex;
  final bool isPractice;
  final int stageIndexInBlock;
  final int patternCount;
  final int boxCount;
  final int attemptIndex;
  final int maxAttempts;
  final int stageSeed;
  final List<int?> boxPatternIds;
  final List<int> recallPatternIds;
  final int? fixationOnset;
  final int? encodingOnset;
  final int? encodingEndOnset;
  final int? retentionOnset;
  final int stageAttemptEnd;
  final int errorCount;
  final bool completed;
  final bool willRetry;
  final bool taskDiscontinued;
  final List<int> recallTrialIndexes;
  final List<PalEncodingEvent> encodingEvents;
  final List<PalPhaseMarker> phaseMarkers;
  final Map<String, dynamic> stimulusSpecification;

  const PalStageAttemptData({
    required this.stageAttemptId,
    required this.stageId,
    required this.blockIndex,
    required this.isPractice,
    required this.stageIndexInBlock,
    required this.patternCount,
    required this.boxCount,
    required this.attemptIndex,
    required this.maxAttempts,
    required this.stageSeed,
    required this.boxPatternIds,
    required this.recallPatternIds,
    this.fixationOnset,
    this.encodingOnset,
    this.encodingEndOnset,
    this.retentionOnset,
    required this.stageAttemptEnd,
    required this.errorCount,
    required this.completed,
    required this.willRetry,
    required this.taskDiscontinued,
    required this.recallTrialIndexes,
    required this.encodingEvents,
    required this.phaseMarkers,
    this.stimulusSpecification = const {},
  });

  Map<String, dynamic> toJson() => {
        'stageAttemptId': stageAttemptId,
        'stageId': stageId,
        'blockIndex': blockIndex,
        'isPractice': isPractice,
        'stageIndexInBlock': stageIndexInBlock,
        'patternCount': patternCount,
        'boxCount': boxCount,
        'attemptIndex': attemptIndex,
        'maxAttempts': maxAttempts,
        'stageSeed': stageSeed,
        'boxPatternIds': boxPatternIds,
        'recallPatternIds': recallPatternIds,
        if (fixationOnset != null) 'fixationOnset': fixationOnset,
        if (encodingOnset != null) 'encodingOnset': encodingOnset,
        if (encodingEndOnset != null) 'encodingEndOnset': encodingEndOnset,
        if (retentionOnset != null) 'retentionOnset': retentionOnset,
        'stageAttemptEnd': stageAttemptEnd,
        'errorCount': errorCount,
        'completed': completed,
        'willRetry': willRetry,
        'taskDiscontinued': taskDiscontinued,
        'recallTrialIndexes': recallTrialIndexes,
        'encodingEvents': encodingEvents.map((e) => e.toJson()).toList(),
        'phaseMarkers': phaseMarkers.map((m) => m.toJson()).toList(),
        'stimulusSpecification': stimulusSpecification,
        'stageOutcome': completed
            ? 'completed'
            : willRetry
                ? 'retry'
                : taskDiscontinued
                    ? 'discontinued'
                    : 'failed_continue',
      };

  factory PalStageAttemptData.fromJson(Map<String, dynamic> json) {
    int? nullableInt(dynamic value) =>
        value == null ? null : (value as num).toInt();
    return PalStageAttemptData(
      stageAttemptId: json['stageAttemptId']?.toString() ?? '',
      stageId: json['stageId']?.toString() ?? '',
      blockIndex: (json['blockIndex'] as num?)?.toInt() ?? 1,
      isPractice: json['isPractice'] as bool? ?? false,
      stageIndexInBlock: (json['stageIndexInBlock'] as num?)?.toInt() ?? 0,
      patternCount: (json['patternCount'] as num?)?.toInt() ?? 0,
      boxCount: (json['boxCount'] as num?)?.toInt() ?? 0,
      attemptIndex: (json['attemptIndex'] as num?)?.toInt() ?? 1,
      maxAttempts: (json['maxAttempts'] as num?)?.toInt() ?? 1,
      stageSeed: (json['stageSeed'] as num?)?.toInt() ?? 0,
      boxPatternIds: (json['boxPatternIds'] as List?)
              ?.map((e) => e == null ? null : (e as num).toInt())
              .toList() ??
          const [],
      recallPatternIds: (json['recallPatternIds'] as List?)
              ?.map((e) => (e as num).toInt())
              .toList() ??
          const [],
      fixationOnset: nullableInt(json['fixationOnset']),
      encodingOnset: nullableInt(json['encodingOnset']),
      encodingEndOnset: nullableInt(json['encodingEndOnset']),
      retentionOnset: nullableInt(json['retentionOnset']),
      stageAttemptEnd: (json['stageAttemptEnd'] as num?)?.toInt() ?? 0,
      errorCount: (json['errorCount'] as num?)?.toInt() ?? 0,
      completed: json['completed'] as bool? ?? false,
      willRetry: json['willRetry'] as bool? ?? false,
      taskDiscontinued: json['taskDiscontinued'] as bool? ?? false,
      recallTrialIndexes: (json['recallTrialIndexes'] as List?)
              ?.map((e) => (e as num).toInt())
              .toList() ??
          const [],
      encodingEvents: (json['encodingEvents'] as List?)
              ?.whereType<Map>()
              .map((e) => PalEncodingEvent.fromJson(
                    Map<String, dynamic>.from(e),
                  ))
              .toList() ??
          const [],
      phaseMarkers: (json['phaseMarkers'] as List?)
              ?.whereType<Map>()
              .map((e) => PalPhaseMarker.fromJson(
                    Map<String, dynamic>.from(e),
                  ))
              .toList() ??
          const [],
      stimulusSpecification: json['stimulusSpecification'] is Map
          ? Map<String, dynamic>.from(json['stimulusSpecification'] as Map)
          : const {},
    );
  }
}

class PalTrialData {
  final int trialIndex;
  final int blockIndex;
  final bool isPractice;
  final String stageId;
  final String stageAttemptId;
  final int stageIndexInBlock;
  final int patternCount;
  final int boxCount;
  final int attemptIndex;
  final int recallOrderIndex;
  final int patternId;
  final int patternSeed;
  final int correctBoxIndex;
  final int? selectedBoxIndex;
  final bool isCorrect;
  final bool isMiss;
  final int? fixationOnset;
  final int? encodingOnset;
  final int? encodingEndOnset;
  final int? retentionOnset;
  final int? recallOnset;
  final int? responseEnabledOnset;
  final int? responseOnset;
  final int? feedbackOnset;
  final int trialEnd;
  final int? rt;
  final int? decisionRt;
  final int stageSeed;
  final List<PalPhaseMarker> phaseMarkers;
  final Map<String, dynamic> patternVisualSpecification;

  const PalTrialData({
    required this.trialIndex,
    required this.blockIndex,
    required this.isPractice,
    required this.stageId,
    this.stageAttemptId = '',
    this.stageIndexInBlock = 0,
    required this.patternCount,
    this.boxCount = 6,
    this.attemptIndex = 1,
    this.recallOrderIndex = 0,
    this.patternId = 0,
    this.patternSeed = 0,
    required this.correctBoxIndex,
    this.selectedBoxIndex,
    required this.isCorrect,
    required this.isMiss,
    this.fixationOnset,
    this.encodingOnset,
    this.encodingEndOnset,
    this.retentionOnset,
    this.recallOnset,
    this.responseEnabledOnset,
    this.responseOnset,
    this.feedbackOnset,
    required this.trialEnd,
    this.rt,
    this.decisionRt,
    this.stageSeed = 0,
    this.phaseMarkers = const [],
    this.patternVisualSpecification = const {},
  });

  bool get isFirstAttempt => attemptIndex == 1;

  /// Schema 1.x compatibility for report code and archived data.
  int get pairCount => patternCount;
  int get recallIndexInStage => recallOrderIndex;
  int get trialSeed => stageSeed;

  Map<String, dynamic> toJson() => {
        'trialIndex': trialIndex,
        'blockIndex': blockIndex,
        'isPractice': isPractice,
        'stageId': stageId,
        'stageAttemptId': stageAttemptId,
        'stageIndexInBlock': stageIndexInBlock,
        'patternCount': patternCount,
        'boxCount': boxCount,
        'attemptIndex': attemptIndex,
        'isFirstAttempt': isFirstAttempt,
        'recallOrderIndex': recallOrderIndex,
        'patternId': patternId,
        'patternSeed': patternSeed,
        'correctBoxIndex': correctBoxIndex,
        if (selectedBoxIndex != null) 'selectedBoxIndex': selectedBoxIndex,
        'isCorrect': isCorrect,
        'isMiss': isMiss,
        if (fixationOnset != null) 'fixationOnset': fixationOnset,
        if (encodingOnset != null) 'encodingOnset': encodingOnset,
        if (encodingEndOnset != null) 'encodingEndOnset': encodingEndOnset,
        if (retentionOnset != null) 'retentionOnset': retentionOnset,
        if (recallOnset != null) 'recallOnset': recallOnset,
        if (responseEnabledOnset != null)
          'responseEnabledOnset': responseEnabledOnset,
        if (responseOnset != null) 'responseOnset': responseOnset,
        if (feedbackOnset != null) 'feedbackOnset': feedbackOnset,
        'trialEnd': trialEnd,
        if (rt != null) 'rt': rt,
        if (decisionRt != null) 'decisionRt': decisionRt,
        'stageSeed': stageSeed,
        'phaseMarkers': phaseMarkers.map((m) => m.toJson()).toList(),
        'patternVisualSpecification': patternVisualSpecification,
      };
}

Map<String, dynamic> computePalSummary(
  List<PalTrialData> trials,
  List<PalStageAttemptData> stageAttempts,
) {
  final formal = trials.where((t) => !t.isPractice).toList();
  final firstAttempt = formal.where((t) => t.isFirstAttempt).toList();
  final correct = formal.where((t) => t.isCorrect && !t.isMiss).length;
  final firstCorrect =
      firstAttempt.where((t) => t.isCorrect && !t.isMiss).length;
  final totalErrors = formal.length - correct;

  final formalAttempts = stageAttempts.where((a) => !a.isPractice).toList();
  final attemptedStageIds = formalAttempts.isNotEmpty
      ? formalAttempts.map((a) => a.stageId).toSet()
      : formal.map((t) => t.stageId).toSet();
  final completedByStage = <String, PalStageAttemptData>{};
  for (final attempt in formalAttempts.where((a) => a.completed)) {
    final existing = completedByStage[attempt.stageId];
    if (existing == null || attempt.attemptIndex < existing.attemptIndex) {
      completedByStage[attempt.stageId] = attempt;
    }
  }
  final legacyWithoutStageAttempts = formalAttempts.isEmpty;
  final maxCompletedLoad = completedByStage.values.isEmpty
      ? legacyWithoutStageAttempts && formal.isNotEmpty
          ? formal.map((t) => t.patternCount).reduce((a, b) => a > b ? a : b)
          : 0
      : completedByStage.values
          .map((a) => a.patternCount)
          .reduce((a, b) => a > b ? a : b);
  final meanAttempts = completedByStage.values.isEmpty
      ? legacyWithoutStageAttempts && formal.isNotEmpty
          ? 1.0
          : 0.0
      : completedByStage.values
              .map((a) => a.attemptIndex)
              .reduce((a, b) => a + b) /
          completedByStage.length;
  final completedStageCount =
      completedByStage.isEmpty && legacyWithoutStageAttempts
          ? attemptedStageIds.length
          : completedByStage.length;
  final stagesCompletedOnFirstAttempt = legacyWithoutStageAttempts
      ? completedStageCount
      : completedByStage.values.where((a) => a.attemptIndex == 1).length;
  final totalStagePresentations = legacyWithoutStageAttempts
      ? attemptedStageIds.length
      : formalAttempts.length;

  final loads = formal.map((t) => t.patternCount).toSet().toList()..sort();
  final firstAccuracyByLoad = <String, double>{};
  final errorsByLoad = <String, int>{};
  for (final load in loads) {
    final first = firstAttempt.where((t) => t.patternCount == load).toList();
    firstAccuracyByLoad['$load'] = first.isEmpty
        ? 0
        : first.where((t) => t.isCorrect && !t.isMiss).length / first.length;
    errorsByLoad['$load'] = formal
        .where((t) => t.patternCount == load && (!t.isCorrect || t.isMiss))
        .length;
  }

  return {
    'overallAccuracy': formal.isEmpty ? null : correct / formal.length,
    'totalErrors': totalErrors,
    'firstAttemptMemoryScore': firstCorrect,
    'firstAttemptOpportunities': firstAttempt.length,
    'firstAttemptAccuracy':
        firstAttempt.isEmpty ? null : firstCorrect / firstAttempt.length,
    'stagesAttempted': attemptedStageIds.length,
    'stagesCompleted': completedStageCount,
    'stagesCompletedOnFirstAttempt': stagesCompletedOnFirstAttempt,
    'totalStagePresentations': totalStagePresentations,
    'maxPatternCountCompleted': maxCompletedLoad,
    'meanAttemptsToSuccess': meanAttempts,
    'firstAttemptAccuracyByLoad': firstAccuracyByLoad,
    'errorsByLoad': errorsByLoad,
    'taskDiscontinued': formalAttempts.any((a) => a.taskDiscontinued),
    'normativeComparisonEligible': false,
    'normativeComparisonReason':
        'Independent implementation; licensed scoring equivalence and local validation not established.',
    'totalErrorsAdjusted': null,
  };
}

class PalReportData {
  final String recordId;
  final String? guineaPigId;
  final String? sessionId;
  final int startTime;
  final int endTime;
  final int totalTrials;
  final int formalTrials;
  final Map<String, dynamic> sessionMeta;
  final List<PalTrialData> trials;
  final List<PalStageAttemptData> stageAttempts;
  final Map<String, dynamic> summary;
  final double? accuracy;

  PalReportData({
    required this.recordId,
    this.guineaPigId,
    this.sessionId,
    required this.startTime,
    required this.endTime,
    required this.totalTrials,
    required this.formalTrials,
    required this.sessionMeta,
    required this.trials,
    this.stageAttempts = const [],
    Map<String, dynamic>? summary,
    double? accuracy,
  })  : summary = summary ?? computePalSummary(trials, stageAttempts),
        accuracy = accuracy ?? PalBehaviorController.computeAccuracy(trials);
}

class PalBehaviorController {
  static final PalBehaviorController _instance =
      PalBehaviorController._internal();
  factory PalBehaviorController() => _instance;
  PalBehaviorController._internal();

  static const _tableName = 'pal_behavioral_records';
  static const _cloudTable = 't_behavioral_records';
  static const paradigmVersion = '2.1';
  static const schemaVersion = 3;

  static double? computeAccuracy(List<PalTrialData> trials) {
    final formal = trials.where((t) => !t.isPractice).toList();
    if (formal.isEmpty) return null;
    return formal.where((t) => t.isCorrect && !t.isMiss).length / formal.length;
  }

  static double? computeFirstAttemptAccuracy(List<PalTrialData> trials) {
    final formal =
        trials.where((t) => !t.isPractice && t.isFirstAttempt).toList();
    if (formal.isEmpty) return null;
    return formal.where((t) => t.isCorrect && !t.isMiss).length / formal.length;
  }

  Future<String> _dir() async {
    final d = Directory(
      '${(await getApplicationDocumentsDirectory()).path}/$_tableName',
    );
    if (!await d.exists()) await d.create(recursive: true);
    return d.path;
  }

  Future<String> saveToLocal(PalReportData report) async {
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    final now = DateTime.now().millisecondsSinceEpoch;
    final data = {
      'id': id,
      'record_id': report.recordId,
      'guinea_pig_id': report.guineaPigId,
      'session_id': report.sessionId,
      'paradigm_version': paradigmVersion,
      'schema_version': schemaVersion,
      'start_time': report.startTime,
      'end_time': report.endTime,
      'total_trials': report.totalTrials,
      'formal_trials': report.formalTrials,
      'session_meta': report.sessionMeta,
      'summary': report.summary,
      'stage_attempt_data':
          report.stageAttempts.map((s) => s.toJson()).toList(),
      'trial_data': report.trials.map((t) => t.toJson()).toList(),
      if (report.accuracy != null) 'accuracy': report.accuracy,
      'sync_status': 0,
      'create_time': now,
      'update_time': now,
      'cloud_table': _cloudTable,
    };
    await File('${await _dir()}/$id.json').writeAsString(jsonEncode(data));
    return id;
  }

  Future<String?> saveToRecordingFolder(
    PalReportData report,
    String folder,
    String name, {
    Map<String, dynamic>? eegSessionMeta,
  }) async {
    try {
      final safe = name.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
      final path = '$folder/PAL_$safe.json';
      await File(path).writeAsString(jsonEncode({
        'paradigm': 'PAL',
        'version': paradigmVersion,
        'schemaVersion': schemaVersion,
        'paradigmFamily': 'VISUOSPATIAL_PAIRED_ASSOCIATES_LEARNING',
        'subject': name,
        'meta': {
          ...report.sessionMeta,
          if (eegSessionMeta != null) ...eegSessionMeta,
        },
        'summary': report.summary,
        'stageAttempts': report.stageAttempts.map((s) => s.toJson()).toList(),
        'trials': report.trials.map((t) => t.toJson()).toList(),
        if (report.accuracy != null) 'accuracy': report.accuracy,
      }));
      return path;
    } catch (_) {
      return null;
    }
  }

  Future<bool> uploadToCloud(
    String localId, {
    Map<String, dynamic>? eegSessionMeta,
  }) async {
    if (!AppOfflineMode.allowCloudUpload) return true; // online mode only
    try {
      final file = File('${await _dir()}/$localId.json');
      if (!await file.exists()) return false;
      final local =
          jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      final rawMeta = local['session_meta'];
      final sessionMeta = rawMeta is Map
          ? Map<String, dynamic>.from(rawMeta)
          : <String, dynamic>{};
      final res = await EPStudioCtl.instance.supabaseCtl.dbInsert(
        _cloudTable,
        {
          'subjectId': local['guinea_pig_id']?.toString() ?? '',
          'sessionId': local['session_id']?.toString() ?? '',
          'paradigmName': 'PAL',
          'paradigmVersion': paradigmVersion,
          'trialsData': {
            'meta': {
              ...sessionMeta,
              'schemaVersion': schemaVersion,
              'totalTrials': local['total_trials'],
              'recordId': local['record_id'],
              if (eegSessionMeta != null) ...eegSessionMeta,
            },
            'summary': local['summary'],
            'stageAttempts': local['stage_attempt_data'],
            'trials': local['trial_data'],
          },
        },
      );
      if (res.result) {
        local['sync_status'] = 1;
        local['update_time'] = DateTime.now().millisecondsSinceEpoch;
        await file.writeAsString(jsonEncode(local));
      }
      return res.result;
    } catch (_) {
      return false;
    }
  }
}
