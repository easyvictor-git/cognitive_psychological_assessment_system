import 'dart:convert';
import 'dart:io';

import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:path_provider/path_provider.dart';
import '../Common/Utils/app_offline_mode.dart';

class RtTrialData {
  final int trialIndex;
  final int blockIndex;
  final bool isPractice;
  final int foreperiodMs;
  final int? fixationOnset;
  final int? stimulusOnset;
  final int? responseOnset;
  final int trialEnd;
  final int? rt;
  final bool isMiss;
  final bool isPremature;
  final int difficultyLevel;
  final int? stimulusSlot;
  final int? responseSlot;
  final int trialSeed;

  RtTrialData({
    required this.trialIndex,
    required this.blockIndex,
    required this.isPractice,
    required this.foreperiodMs,
    this.fixationOnset,
    this.stimulusOnset,
    this.responseOnset,
    required this.trialEnd,
    this.rt,
    required this.isMiss,
    this.isPremature = false,
    this.difficultyLevel = 1,
    this.stimulusSlot,
    this.responseSlot,
    required this.trialSeed,
  });

  Map<String, dynamic> toJson() => {
        'trialIndex': trialIndex,
        'blockIndex': blockIndex,
        'isPractice': isPractice,
        'foreperiodMs': foreperiodMs,
        if (fixationOnset != null) 'fixationOnset': fixationOnset,
        if (stimulusOnset != null) 'stimulusOnset': stimulusOnset,
        if (responseOnset != null) 'responseOnset': responseOnset,
        'trialEnd': trialEnd,
        if (rt != null) 'rt': rt,
        'isMiss': isMiss,
        'isPremature': isPremature,
        'difficultyLevel': difficultyLevel,
        if (stimulusSlot != null) 'stimulusSlot': stimulusSlot,
        if (responseSlot != null) 'responseSlot': responseSlot,
        'paradigmFamily': difficultyLevel >= 2 ? 'CANTAB_CRT' : 'CANTAB_SRT',
        'trialSeed': trialSeed,
      };
}

class RtReportData {
  final String recordId;
  final String? guineaPigId;
  final String? sessionId;
  final int startTime;
  final int endTime;
  final int totalTrials;
  final int formalTrials;
  final Map<String, dynamic> sessionMeta;
  final List<RtTrialData> trials;
  final double? rtMeanMs;

  RtReportData({
    required this.recordId,
    this.guineaPigId,
    this.sessionId,
    required this.startTime,
    required this.endTime,
    required this.totalTrials,
    required this.formalTrials,
    required this.sessionMeta,
    required this.trials,
    this.rtMeanMs,
  });
}

class RtBehaviorController {
  static final RtBehaviorController _instance = RtBehaviorController._internal();
  factory RtBehaviorController() => _instance;
  RtBehaviorController._internal();

  static const _tableName = 'rt_behavioral_records';
  static const _cloudTable = 't_behavioral_records';

  static double? computeRtMean(List<RtTrialData> trials) {
    final rts = trials
        .where((t) => !t.isPractice && !t.isMiss && !t.isPremature && t.rt != null)
        .map((t) => t.rt!)
        .toList();
    if (rts.isEmpty) return null;
    return rts.reduce((a, b) => a + b) / rts.length;
  }

  Future<String> _dir() async {
    final d = Directory('${(await getApplicationDocumentsDirectory()).path}/$_tableName');
    if (!await d.exists()) await d.create(recursive: true);
    return d.path;
  }

  Future<String> saveToLocal(RtReportData report) async {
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
      if (report.rtMeanMs != null) 'rt_mean_ms': report.rtMeanMs,
      'sync_status': 0,
      'create_time': now,
      'update_time': now,
      'cloud_table': _cloudTable,
    };
    await File('${await _dir()}/$id.json').writeAsString(jsonEncode(data));
    return id;
  }

  Future<String?> saveToRecordingFolder(
    RtReportData report,
    String folder,
    String name, {
    Map<String, dynamic>? eegSessionMeta,
  }) async {
    try {
      final safe = name.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
      final path = '$folder/RT_$safe.json';
      await File(path).writeAsString(jsonEncode({
        'paradigm': 'RT',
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
    if (!AppOfflineMode.allowCloudUpload) return true; // online mode only
    try {
      final file = File('${await _dir()}/$localId.json');
      if (!await file.exists()) return false;
      final local = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      final res = await EPStudioCtl.instance.supabaseCtl.dbInsert(_cloudTable, {
        'subjectId': local['guinea_pig_id']?.toString() ?? '',
        'sessionId': local['session_id']?.toString() ?? '',
        'paradigmName': 'RT',
        'paradigmVersion': '1.0',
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
