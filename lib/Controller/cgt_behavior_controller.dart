import 'dart:convert';
import 'dart:io';

import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:path_provider/path_provider.dart';

class CgtTrialData {
  final int trialIndex;
  final int blockIndex;
  final bool isPractice;
  final int redCount;
  final int blueCount;
  final String winningColor;
  final int? betAmount;
  final String? chosenColor;
  final bool? won;
  final int pointsAfter;
  final bool isMiss;
  final int? fixationOnset;
  final int? decisionOnset;
  final int? responseOnset;
  final int? outcomeOnset;
  final int trialEnd;
  final int? rt;
  final int trialSeed;

  CgtTrialData({
    required this.trialIndex,
    required this.blockIndex,
    required this.isPractice,
    required this.redCount,
    required this.blueCount,
    required this.winningColor,
    this.betAmount,
    this.chosenColor,
    this.won,
    required this.pointsAfter,
    required this.isMiss,
    this.fixationOnset,
    this.decisionOnset,
    this.responseOnset,
    this.outcomeOnset,
    required this.trialEnd,
    this.rt,
    required this.trialSeed,
  });

  Map<String, dynamic> toJson() => {
        'trialIndex': trialIndex,
        'blockIndex': blockIndex,
        'isPractice': isPractice,
        'redCount': redCount,
        'blueCount': blueCount,
        'winningColor': winningColor,
        if (betAmount != null) 'betAmount': betAmount,
        if (chosenColor != null) 'chosenColor': chosenColor,
        if (won != null) 'won': won,
        'pointsAfter': pointsAfter,
        'isMiss': isMiss,
        if (fixationOnset != null) 'fixationOnset': fixationOnset,
        if (decisionOnset != null) 'decisionOnset': decisionOnset,
        if (responseOnset != null) 'responseOnset': responseOnset,
        if (outcomeOnset != null) 'outcomeOnset': outcomeOnset,
        'trialEnd': trialEnd,
        if (rt != null) 'rt': rt,
        'trialSeed': trialSeed,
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
  });
}

class CgtBehaviorController {
  static final CgtBehaviorController _instance = CgtBehaviorController._internal();
  factory CgtBehaviorController() => _instance;
  CgtBehaviorController._internal();

  static const _tableName = 'cgt_behavioral_records';
  static const _cloudTable = 't_behavioral_records';

  Future<String> _dir() async {
    final d = Directory('${(await getApplicationDocumentsDirectory()).path}/$_tableName');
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
        'version': '1.0',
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
    try {
      final file = File('${await _dir()}/$localId.json');
      if (!await file.exists()) return false;
      final local = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      final res = await EPStudioCtl.instance.supabaseCtl.dbInsert(_cloudTable, {
        'subjectId': local['guinea_pig_id']?.toString() ?? '',
        'sessionId': local['session_id']?.toString() ?? '',
        'paradigmName': 'CGT',
        'paradigmVersion': '1.0',
        'trialsData': {
          'meta': {
            ...?local['session_meta'] as Map<String, dynamic>?,
            'totalTrials': local['total_trials'],
            'recordId': local['record_id'],
            'finalPoints': local['final_points'],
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
