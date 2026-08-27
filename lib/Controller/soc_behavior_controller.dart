import 'dart:convert';
import 'dart:io';

import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:path_provider/path_provider.dart';
import '../Common/Utils/app_offline_mode.dart';

class SocPhaseMarker {
  final String phase;
  final int onsetMs;
  final Map<String, dynamic>? meta;

  const SocPhaseMarker({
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

class SocTrialData {
  final int trialIndex;
  final int blockIndex;
  final bool isPractice;
  final int problemIndex;
  final int minMoves;
  final int moveCount;
  final int illegalMoveAttempts;
  final int excessMoves;
  final bool solved;
  final bool timedOut;
  final int? fixationOnset;
  final int? problemOnset;
  final int? firstMoveOnset;
  final int? solveOnset;
  final int trialEnd;
  final int? solveTimeMs;
  final int trialSeed;
  final List<SocPhaseMarker> phaseMarkers;

  SocTrialData({
    required this.trialIndex,
    required this.blockIndex,
    required this.isPractice,
    required this.problemIndex,
    required this.minMoves,
    required this.moveCount,
    this.illegalMoveAttempts = 0,
    int? excessMoves,
    required this.solved,
    required this.timedOut,
    this.fixationOnset,
    this.problemOnset,
    this.firstMoveOnset,
    this.solveOnset,
    required this.trialEnd,
    this.solveTimeMs,
    required this.trialSeed,
    this.phaseMarkers = const [],
  }) : excessMoves = excessMoves ?? (solved ? moveCount - minMoves : 0);

  Map<String, dynamic> toJson() => {
        'trialIndex': trialIndex,
        'blockIndex': blockIndex,
        'isPractice': isPractice,
        'problemIndex': problemIndex,
        'minMoves': minMoves,
        'moveCount': moveCount,
        'illegalMoveAttempts': illegalMoveAttempts,
        'excessMoves': excessMoves,
        'solved': solved,
        'timedOut': timedOut,
        if (fixationOnset != null) 'fixationOnset': fixationOnset,
        if (problemOnset != null) 'problemOnset': problemOnset,
        if (firstMoveOnset != null) 'firstMoveOnset': firstMoveOnset,
        if (solveOnset != null) 'solveOnset': solveOnset,
        'trialEnd': trialEnd,
        if (solveTimeMs != null) 'solveTimeMs': solveTimeMs,
        'trialSeed': trialSeed,
        'phaseMarkers': phaseMarkers.map((m) => m.toJson()).toList(),
        'paradigmFamily': 'CANTAB_SOC',
      };
}

class SocReportData {
  final String recordId;
  final String? guineaPigId;
  final String? sessionId;
  final int startTime;
  final int endTime;
  final int totalTrials;
  final int formalTrials;
  final Map<String, dynamic> sessionMeta;
  final List<SocTrialData> trials;
  final double? meanExcessMoves;

  SocReportData({
    required this.recordId,
    this.guineaPigId,
    this.sessionId,
    required this.startTime,
    required this.endTime,
    required this.totalTrials,
    required this.formalTrials,
    required this.sessionMeta,
    required this.trials,
    this.meanExcessMoves,
  });
}

class SocBehaviorController {
  static final SocBehaviorController _instance = SocBehaviorController._internal();
  factory SocBehaviorController() => _instance;
  SocBehaviorController._internal();

  static const _tableName = 'soc_behavioral_records';
  static const _cloudTable = 't_behavioral_records';

  static double? computeMeanExcessMoves(List<SocTrialData> trials) {
    final solved = trials.where((t) => !t.isPractice && t.solved).toList();
    if (solved.isEmpty) return null;
    final excess = solved.map((t) => t.moveCount - t.minMoves).toList();
    return excess.reduce((a, b) => a + b) / excess.length;
  }

  Future<String> _dir() async {
    final d = Directory('${(await getApplicationDocumentsDirectory()).path}/$_tableName');
    if (!await d.exists()) await d.create(recursive: true);
    return d.path;
  }

  Future<String> saveToLocal(SocReportData report) async {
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
      if (report.meanExcessMoves != null) 'mean_excess_moves': report.meanExcessMoves,
      'sync_status': 0,
      'create_time': now,
      'update_time': now,
      'cloud_table': _cloudTable,
    };
    await File('${await _dir()}/$id.json').writeAsString(jsonEncode(data));
    return id;
  }

  Future<String?> saveToRecordingFolder(
    SocReportData report,
    String folder,
    String name, {
    Map<String, dynamic>? eegSessionMeta,
  }) async {
    try {
      final safe = name.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
      final path = '$folder/SOC_$safe.json';
      await File(path).writeAsString(jsonEncode({
        'paradigm': 'SOC',
        'version': '1.1',
        'subject': name,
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
      final local = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      final res = await EPStudioCtl.instance.supabaseCtl.dbInsert(_cloudTable, {
        'subjectId': local['guinea_pig_id']?.toString() ?? '',
        'sessionId': local['session_id']?.toString() ?? '',
        'paradigmName': 'SOC',
        'paradigmVersion': '1.1',
        'trialsData': {
          'meta': {
            ...?local['session_meta'] as Map<String, dynamic>?,
            'totalTrials': local['total_trials'],
            'recordId': local['record_id'],
            if (eegSessionMeta != null) ...eegSessionMeta,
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
