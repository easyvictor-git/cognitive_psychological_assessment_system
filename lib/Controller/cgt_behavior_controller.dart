import 'dart:convert';
import 'dart:io';

import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:path_provider/path_provider.dart';
import '../Common/Utils/app_offline_mode.dart';

class CgtPhaseMarker {
  final String phase;
  final int onsetMs;
  final Map<String, dynamic>? meta;

  const CgtPhaseMarker({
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

class CgtTrialData {
  final int trialIndex;
  final int blockIndex;
  final int assessmentBlockIndex;
  final bool isPractice;
  final int redCount;
  final int blueCount;
  final int tokenBoxIndex;
  final String winningColor;
  final int? betAmount;
  final int? betPercent;
  final int? betOptionIndex;
  final bool betAscending;
  final bool autoSelectedBet;
  final List<int> availableBetPercents;
  final String? chosenColor;
  final bool? won;
  final int pointsAfter;
  final int pointsBefore;
  final bool isMiss;
  final int? fixationOnset;
  final int? decisionOnset;
  final int? colorResponseOnset;
  final int? bettingOnset;
  final int? responseOnset;
  final int? outcomeOnset;
  final int? outcomeOffset;
  final int trialEnd;
  final int? rt;
  final int? colorDecisionRt;
  final int? betDecisionRt;
  final int trialSeed;
  final String? majorityColor;
  final bool? choseMajority;
  final double? chosenProbability;
  final List<CgtPhaseMarker> phaseMarkers;

  CgtTrialData({
    required this.trialIndex,
    required this.blockIndex,
    this.assessmentBlockIndex = 0,
    required this.isPractice,
    required this.redCount,
    required this.blueCount,
    this.tokenBoxIndex = -1,
    required this.winningColor,
    this.betAmount,
    this.betPercent,
    this.betOptionIndex,
    this.betAscending = true,
    this.autoSelectedBet = false,
    this.availableBetPercents = const [],
    this.chosenColor,
    this.won,
    required this.pointsAfter,
    this.pointsBefore = 0,
    required this.isMiss,
    this.fixationOnset,
    this.decisionOnset,
    this.colorResponseOnset,
    this.bettingOnset,
    this.responseOnset,
    this.outcomeOnset,
    this.outcomeOffset,
    required this.trialEnd,
    this.rt,
    this.colorDecisionRt,
    this.betDecisionRt,
    required this.trialSeed,
    this.majorityColor,
    this.choseMajority,
    this.chosenProbability,
    this.phaseMarkers = const [],
  });

  Map<String, dynamic> toJson() => {
        'trialIndex': trialIndex,
        'blockIndex': blockIndex,
        'assessmentBlockIndex': assessmentBlockIndex,
        'isPractice': isPractice,
        'redCount': redCount,
        'blueCount': blueCount,
        if (tokenBoxIndex >= 0) 'tokenBoxIndex': tokenBoxIndex,
        'winningColor': winningColor,
        if (betAmount != null) 'betAmount': betAmount,
        if (betPercent != null) 'betPercent': betPercent,
        if (betOptionIndex != null) 'betOptionIndex': betOptionIndex,
        'betAscending': betAscending,
        'autoSelectedBet': autoSelectedBet,
        'availableBetPercents': availableBetPercents,
        if (chosenColor != null) 'chosenColor': chosenColor,
        if (won != null) 'won': won,
        'pointsAfter': pointsAfter,
        'pointsBefore': pointsBefore,
        'isMiss': isMiss,
        if (fixationOnset != null) 'fixationOnset': fixationOnset,
        if (decisionOnset != null) 'decisionOnset': decisionOnset,
        if (colorResponseOnset != null)
          'colorResponseOnset': colorResponseOnset,
        if (bettingOnset != null) 'bettingOnset': bettingOnset,
        if (responseOnset != null) 'responseOnset': responseOnset,
        if (outcomeOnset != null) 'outcomeOnset': outcomeOnset,
        if (outcomeOffset != null) 'outcomeOffset': outcomeOffset,
        'trialEnd': trialEnd,
        if (rt != null) 'rt': rt,
        if (colorDecisionRt != null) 'colorDecisionRt': colorDecisionRt,
        if (betDecisionRt != null) 'betDecisionRt': betDecisionRt,
        'trialSeed': trialSeed,
        if (majorityColor != null) 'majorityColor': majorityColor,
        if (choseMajority != null) 'choseMajority': choseMajority,
        if (chosenProbability != null) 'chosenProbability': chosenProbability,
        'phaseMarkers': phaseMarkers.map((m) => m.toJson()).toList(),
      };
}

class CgtReportData {
  final String recordId;
  final String? guineaPigId;
  final String? sessionId;
  final int startTime;
  final int endTime;
  final int totalTrials;
  final int formalTrials;
  final Map<String, dynamic> sessionMeta;
  final List<CgtTrialData> trials;
  final int finalPoints;
  final Map<int, int> assessmentBlockFinalPoints;

  CgtReportData({
    required this.recordId,
    this.guineaPigId,
    this.sessionId,
    required this.startTime,
    required this.endTime,
    required this.totalTrials,
    required this.formalTrials,
    required this.sessionMeta,
    required this.trials,
    required this.finalPoints,
    this.assessmentBlockFinalPoints = const {},
  });
}

class CgtBehaviorController {
  static final CgtBehaviorController _instance =
      CgtBehaviorController._internal();
  factory CgtBehaviorController() => _instance;
  CgtBehaviorController._internal();

  static const _tableName = 'cgt_behavioral_records';
  static const _cloudTable = 't_behavioral_records';

  Future<String> _dir() async {
    final d = Directory(
        '${(await getApplicationDocumentsDirectory()).path}/$_tableName');
    if (!await d.exists()) await d.create(recursive: true);
    return d.path;
  }

  Future<String> saveToLocal(CgtReportData report) async {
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
      'final_points': report.finalPoints,
      'assessment_block_final_points': report.assessmentBlockFinalPoints
          .map((key, value) => MapEntry(key.toString(), value)),
      'sync_status': 0,
      'create_time': now,
      'update_time': now,
      'cloud_table': _cloudTable,
    };
    await File('${await _dir()}/$id.json').writeAsString(jsonEncode(data));
    return id;
  }

  Future<String?> saveToRecordingFolder(
    CgtReportData report,
    String folder,
    String name, {
    Map<String, dynamic>? eegSessionMeta,
  }) async {
    try {
      final safe = name.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
      final path = '$folder/CGT_$safe.json';
      await File(path).writeAsString(jsonEncode({
        'paradigm': 'CGT',
        'version': '2.1',
        'schemaVersion': 3,
        'subject': name,
        'meta': {
          ...report.sessionMeta,
          if (eegSessionMeta != null) ...eegSessionMeta
        },
        'summary': {
          'finalPoints': report.finalPoints,
          'assessmentBlockFinalPoints': report.assessmentBlockFinalPoints
              .map((key, value) => MapEntry(key.toString(), value)),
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
        'paradigmName': 'CGT',
        'paradigmVersion': '2.1',
        'trialsData': {
          'meta': {
            ...?local['session_meta'] as Map<String, dynamic>?,
            'totalTrials': local['total_trials'],
            'recordId': local['record_id'],
            'finalPoints': local['final_points'],
            'assessmentBlockFinalPoints':
                local['assessment_block_final_points'],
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
