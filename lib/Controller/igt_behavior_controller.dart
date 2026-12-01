import 'dart:convert';
import 'dart:io';

import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:path_provider/path_provider.dart';
import '../Common/Utils/app_offline_mode.dart';

class IgtPhaseMarker {
  final String phase;
  final int onsetMs;
  final Map<String, dynamic>? meta;

  const IgtPhaseMarker({required this.phase, required this.onsetMs, this.meta});

  Map<String, dynamic> toJson() => {
        'phase': phase,
        'onsetMs': onsetMs,
        if (meta != null && meta!.isNotEmpty) 'meta': meta,
      };
}

class IgtTrialData {
  final int trialIndex;
  final int blockIndex;
  final bool isPractice;
  final String deckId;
  final bool isBadDeck;
  final int netChange;
  final int balanceAfter;
  final double penaltyClarity;
  final int rewardAmount;
  final int penaltyAmount;
  final int deckDrawIndex;
  final int? choiceOnset;
  final int? feedbackOnset;
  final int? feedbackEnd;
  final List<IgtPhaseMarker> phaseMarkers;

  IgtTrialData({
    required this.trialIndex,
    required this.blockIndex,
    required this.isPractice,
    required this.deckId,
    required this.isBadDeck,
    required this.netChange,
    required this.balanceAfter,
    required this.penaltyClarity,
    this.rewardAmount = 0,
    this.penaltyAmount = 0,
    this.deckDrawIndex = 0,
    this.choiceOnset,
    this.feedbackOnset,
    this.feedbackEnd,
    this.phaseMarkers = const [],
  });

  Map<String, dynamic> toJson() => {
        'trialIndex': trialIndex,
        'blockIndex': blockIndex,
        'isPractice': isPractice,
        'deckId': deckId,
        'isBadDeck': isBadDeck,
        'netChange': netChange,
        'balanceAfter': balanceAfter,
        'penaltyClarity': penaltyClarity,
        'rewardAmount': rewardAmount,
        'penaltyAmount': penaltyAmount,
        'deckDrawIndex': deckDrawIndex,
        if (choiceOnset != null) 'choiceOnset': choiceOnset,
        if (feedbackOnset != null) 'feedbackOnset': feedbackOnset,
        if (feedbackEnd != null) 'feedbackEnd': feedbackEnd,
        'phaseMarkers': phaseMarkers.map((m) => m.toJson()).toList(),
        'paradigmFamily': 'IGT',
      };
}

class IgtReportData {
  final String recordId;
  final String? guineaPigId;
  final String? sessionId;
  final int startTime;
  final int endTime;
  final int totalChoices;
  final int finalBalance;
  final int badDeckChoices;
  final int goodDeckChoices;
  final Map<String, dynamic> sessionMeta;
  final List<IgtTrialData> trials;

  IgtReportData({
    required this.recordId,
    this.guineaPigId,
    this.sessionId,
    required this.startTime,
    required this.endTime,
    required this.totalChoices,
    required this.finalBalance,
    required this.badDeckChoices,
    required this.goodDeckChoices,
    required this.sessionMeta,
    required this.trials,
  });
}

class IgtBehaviorController {
  static final IgtBehaviorController _instance =
      IgtBehaviorController._internal();
  factory IgtBehaviorController() => _instance;
  IgtBehaviorController._internal();

  static const _tableName = 'igt_behavioral_records';
  static const _cloudTableName = 't_behavioral_records';

  Future<String> _dir() async {
    final d = Directory(
        '${(await getApplicationDocumentsDirectory()).path}/$_tableName');
    if (!await d.exists()) await d.create(recursive: true);
    return d.path;
  }

  Future<String> saveToLocal(IgtReportData report) async {
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    final data = {
      'id': id,
      'record_id': report.recordId,
      'guinea_pig_id': report.guineaPigId,
      'session_id': report.sessionId,
      'start_time': report.startTime,
      'end_time': report.endTime,
      'total_choices': report.totalChoices,
      'final_balance': report.finalBalance,
      'bad_deck_choices': report.badDeckChoices,
      'good_deck_choices': report.goodDeckChoices,
      'session_meta': report.sessionMeta,
      'trial_data': report.trials.map((t) => t.toJson()).toList(),
      'sync_status': 0,
      'cloud_table': _cloudTableName,
    };
    await File('${await _dir()}/$id.json').writeAsString(jsonEncode(data));
    return id;
  }

  Future<String?> saveToRecordingFolder(
    IgtReportData report,
    String recordingFolderPath,
    String patientName, {
    Map<String, dynamic>? eegSessionMeta,
  }) async {
    try {
      final safeName = patientName.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
      final path = '$recordingFolderPath/IGT_$safeName.json';
      await File(path).writeAsString(jsonEncode({
        'paradigm': 'IGT',
        'version': '2.0',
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
          'paradigmName': 'IGT',
          'paradigmVersion': '2.0',
          'trialsData': {
            'meta': {
              ...?localData['session_meta'] as Map<String, dynamic>?,
              'recordId': localData['record_id'],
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
