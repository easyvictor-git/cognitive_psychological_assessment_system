import 'dart:convert';
import 'dart:io';

import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:path_provider/path_provider.dart';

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
}

class PalTrialData {
  final int trialIndex;
  final int blockIndex;
  final bool isPractice;
  final String stageId;
  final int pairCount;
  final int recallIndexInStage;
  final int cueBoxIndex;
  final int correctBoxIndex;
  final int? selectedBoxIndex;
  final bool isCorrect;
  final bool isMiss;
  final int? fixationOnset;
  final int? encodingOnset;
  final int? encodingEndOnset;
  final int? recallOnset;
  final int? responseOnset;
  final int trialEnd;
  final int? rt;
  final int trialSeed;
  final List<PalPhaseMarker> phaseMarkers;

  PalTrialData({
    required this.trialIndex,
    required this.blockIndex,
    required this.isPractice,
    required this.stageId,
    required this.pairCount,
    this.recallIndexInStage = 0,
    required this.cueBoxIndex,
    required this.correctBoxIndex,
    this.selectedBoxIndex,
    required this.isCorrect,
    required this.isMiss,
    this.fixationOnset,
    this.encodingOnset,
    this.encodingEndOnset,
    this.recallOnset,
    this.responseOnset,
    required this.trialEnd,
    this.rt,
    required this.trialSeed,
    this.phaseMarkers = const [],
  });

  Map<String, dynamic> toJson() => {
        'trialIndex': trialIndex,
        'blockIndex': blockIndex,
        'isPractice': isPractice,
        'stageId': stageId,
        'pairCount': pairCount,
        'recallIndexInStage': recallIndexInStage,
        'cueBoxIndex': cueBoxIndex,
        'correctBoxIndex': correctBoxIndex,
        if (selectedBoxIndex != null) 'selectedBoxIndex': selectedBoxIndex,
        'isCorrect': isCorrect,
        'isMiss': isMiss,
        if (fixationOnset != null) 'fixationOnset': fixationOnset,
        if (encodingOnset != null) 'encodingOnset': encodingOnset,
        if (encodingEndOnset != null) 'encodingEndOnset': encodingEndOnset,
        if (recallOnset != null) 'recallOnset': recallOnset,
        if (responseOnset != null) 'responseOnset': responseOnset,
        'trialEnd': trialEnd,
        if (rt != null) 'rt': rt,
        'trialSeed': trialSeed,
        'phaseMarkers': phaseMarkers.map((m) => m.toJson()).toList(),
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
    this.accuracy,
  });
}

class PalBehaviorController {
  static final PalBehaviorController _instance = PalBehaviorController._internal();
  factory PalBehaviorController() => _instance;
  PalBehaviorController._internal();

  static const _tableName = 'pal_behavioral_records';
  static const _cloudTable = 't_behavioral_records';

  static double? computeAccuracy(List<PalTrialData> trials) {
    final formal = trials.where((t) => !t.isPractice && !t.isMiss).toList();
    if (formal.isEmpty) return null;
    return formal.where((t) => t.isCorrect).length / formal.length;
  }

  Future<String> _dir() async {
    final d = Directory('${(await getApplicationDocumentsDirectory()).path}/$_tableName');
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
      'start_time': report.startTime,
      'end_time': report.endTime,
      'total_trials': report.totalTrials,
      'formal_trials': report.formalTrials,
      'session_meta': report.sessionMeta,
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
        'version': '1.1',
        'paradigmFamily': 'CANTAB_PAL',
        'subject': name,
        'meta': {...report.sessionMeta, if (eegSessionMeta != null) ...eegSessionMeta},
        'trials': report.trials.map((t) => t.toJson()).toList(),
        if (report.accuracy != null) 'accuracy': report.accuracy,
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
        'paradigmName': 'PAL',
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
