import 'dart:convert';
import 'dart:io';

import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:path_provider/path_provider.dart';
import '../Common/Utils/app_offline_mode.dart';

class RavenPhaseMarker {
  final String phase;
  final int onsetMs;
  final Map<String, dynamic>? meta;

  const RavenPhaseMarker(
      {required this.phase, required this.onsetMs, this.meta});

  Map<String, dynamic> toJson() => {
        'phase': phase,
        'onsetMs': onsetMs,
        if (meta != null && meta!.isNotEmpty) 'meta': meta,
      };
}

class RavenTrialData {
  final int trialIndex;
  final int blockIndex;
  final bool isPractice;
  final int itemIndex;
  final int difficulty;
  final int correctChoice;
  final int? selectedChoice;
  final bool isCorrect;
  final bool isMiss;
  final int? fixationOnset;
  final int? stimulusOnset;
  final int? responseOnset;
  final int trialEnd;
  final int? rt;
  final int trialSeed;
  final String protocolId;
  final String generatorVersion;
  final String itemId;
  final String setLabel;
  final int withinSetIndex;
  final int matrixDimension;
  final int choiceCount;
  final List<String> logicRules;
  final List<String> activeAttributes;
  final String configuration;
  final int itemSeed;
  final String stimulusSignature;
  final Map<String, dynamic> itemSpecification;
  final List<RavenPhaseMarker> phaseMarkers;

  RavenTrialData({
    required this.trialIndex,
    required this.blockIndex,
    required this.isPractice,
    required this.itemIndex,
    required this.difficulty,
    required this.correctChoice,
    this.selectedChoice,
    required this.isCorrect,
    required this.isMiss,
    this.fixationOnset,
    this.stimulusOnset,
    this.responseOnset,
    required this.trialEnd,
    this.rt,
    required this.trialSeed,
    this.protocolId = 'legacy_unknown',
    this.generatorVersion = 'legacy_unknown',
    this.itemId = '',
    this.setLabel = '',
    this.withinSetIndex = 0,
    this.matrixDimension = 3,
    this.choiceCount = 6,
    this.logicRules = const [],
    this.activeAttributes = const [],
    this.configuration = 'legacy_unknown',
    this.itemSeed = 0,
    this.stimulusSignature = '',
    this.itemSpecification = const {},
    this.phaseMarkers = const [],
  });

  Map<String, dynamic> toJson() => {
        'trialIndex': trialIndex,
        'blockIndex': blockIndex,
        'isPractice': isPractice,
        'itemIndex': itemIndex,
        'difficulty': difficulty,
        'correctChoice': correctChoice,
        if (selectedChoice != null) 'selectedChoice': selectedChoice,
        'isCorrect': isCorrect,
        'isMiss': isMiss,
        if (fixationOnset != null) 'fixationOnset': fixationOnset,
        if (stimulusOnset != null) 'stimulusOnset': stimulusOnset,
        if (responseOnset != null) 'responseOnset': responseOnset,
        'trialEnd': trialEnd,
        if (rt != null) 'rt': rt,
        'trialSeed': trialSeed,
        'protocolId': protocolId,
        'generatorVersion': generatorVersion,
        'itemId': itemId,
        'setLabel': setLabel,
        'withinSetIndex': withinSetIndex,
        'matrixDimension': matrixDimension,
        'choiceCount': choiceCount,
        'logicRules': logicRules,
        'activeAttributes': activeAttributes,
        'configuration': configuration,
        'itemSeed': itemSeed,
        'stimulusSignature': stimulusSignature,
        'itemSpecification': itemSpecification,
        'phaseMarkers': phaseMarkers.map((m) => m.toJson()).toList(),
        'paradigmFamily': 'PROGRESSIVE_MATRICES',
        'officialRavenItemContent': false,
        'normativeComparisonEligible': false,
      };
}

class RavenReportData {
  final String recordId;
  final String? guineaPigId;
  final String? sessionId;
  final int startTime;
  final int endTime;
  final int totalTrials;
  final int formalTrials;
  final Map<String, dynamic> sessionMeta;
  final List<RavenTrialData> trials;
  final double? accuracy;

  RavenReportData({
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

class RavenBehaviorController {
  static final RavenBehaviorController _instance =
      RavenBehaviorController._internal();
  factory RavenBehaviorController() => _instance;
  RavenBehaviorController._internal();

  static const _tableName = 'raven_behavioral_records';
  static const _cloudTable = 't_behavioral_records';
  static const String paradigmVersion = '2.1.0';
  static const int schemaVersion = 3;

  static double? computeAccuracy(List<RavenTrialData> trials) {
    final formal = trials.where((t) => !t.isPractice).toList();
    if (formal.isEmpty) return null;
    return formal.where((t) => t.isCorrect).length / formal.length;
  }

  Future<String> _dir() async {
    final d = Directory(
        '${(await getApplicationDocumentsDirectory()).path}/$_tableName');
    if (!await d.exists()) await d.create(recursive: true);
    return d.path;
  }

  Future<String> saveToLocal(RavenReportData report) async {
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    final now = DateTime.now().millisecondsSinceEpoch;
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
      'formal_trials': report.formalTrials,
      'session_meta': report.sessionMeta,
      'trial_data': report.trials.map((t) => t.toJson()).toList(),
      if (report.accuracy != null) 'accuracy': report.accuracy,
      'raw_score':
          report.trials.where((t) => !t.isPractice && t.isCorrect).length,
      'normative_comparison_eligible': false,
      'official_raven_item_content': false,
      'sync_status': 0,
      'create_time': now,
      'update_time': now,
      'cloud_table': _cloudTable,
    };
    await File('${await _dir()}/$id.json').writeAsString(jsonEncode(data));
    return id;
  }

  Future<String?> saveToRecordingFolder(
    RavenReportData report,
    String folder,
    String name, {
    Map<String, dynamic>? eegSessionMeta,
  }) async {
    try {
      final safe = name.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
      final path = '$folder/RAVEN_$safe.json';
      await File(path).writeAsString(jsonEncode({
        'paradigm': 'RAVEN',
        'version': paradigmVersion,
        'schemaVersion': schemaVersion,
        'subject': name,
        'meta': {
          ...report.sessionMeta,
          'normativeComparisonEligible': false,
          'officialRavenItemContent': false,
          if (eegSessionMeta != null) ...eegSessionMeta,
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
        'paradigmName': 'RAVEN',
        'paradigmVersion': paradigmVersion,
        'trialsData': {
          'meta': {
            ...?local['session_meta'] as Map<String, dynamic>?,
            'totalTrials': local['total_trials'],
            'recordId': local['record_id'],
            'schemaVersion': schemaVersion,
            'normativeComparisonEligible': false,
            'officialRavenItemContent': false,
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
