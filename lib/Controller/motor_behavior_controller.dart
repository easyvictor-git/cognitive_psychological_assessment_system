import 'dart:convert';
import 'dart:io';
import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:path_provider/path_provider.dart';
import '../Common/Utils/app_offline_mode.dart';

class MotorPhaseMarker {
  final String phase;
  final int onsetMs;
  final Map<String, dynamic>? meta;

  const MotorPhaseMarker({required this.phase, required this.onsetMs, this.meta});

  Map<String, dynamic> toJson() => {
        'phase': phase,
        'onsetMs': onsetMs,
        if (meta != null && meta!.isNotEmpty) 'meta': meta,
      };
}

class MotorTrialData {
  final int trialIndex;
  final int blockIndex;
  final bool isPractice;
  final int difficultyLevel;
  final double targetNormX;
  final double targetNormY;
  final double targetDiameterDp;
  final double? touchNormX;
  final double? touchNormY;
  final double? distancePx;
  final bool isHit;
  final int? fixationOnset;
  final int? stimulusOnset;
  final int? responseOnset;
  final int trialEnd;
  final int? rt;
  final int trialSeed;
  final List<MotorPhaseMarker> phaseMarkers;
  final String paradigmFamily;

  MotorTrialData({
    required this.trialIndex,
    required this.blockIndex,
    required this.isPractice,
    required this.difficultyLevel,
    required this.targetNormX,
    required this.targetNormY,
    required this.targetDiameterDp,
    this.touchNormX,
    this.touchNormY,
    this.distancePx,
    required this.isHit,
    this.fixationOnset,
    this.stimulusOnset,
    this.responseOnset,
    required this.trialEnd,
    this.rt,
    required this.trialSeed,
    this.phaseMarkers = const [],
    this.paradigmFamily = 'CANTAB_MOTOR_SCREENING',
  });

  Map<String, dynamic> toJson() => {
        'trialIndex': trialIndex,
        'blockIndex': blockIndex,
        'isPractice': isPractice,
        'difficultyLevel': difficultyLevel,
        'targetNormX': targetNormX,
        'targetNormY': targetNormY,
        'targetDiameterDp': targetDiameterDp,
        if (touchNormX != null) 'touchNormX': touchNormX,
        if (touchNormY != null) 'touchNormY': touchNormY,
        if (distancePx != null) 'distancePx': distancePx,
        'isHit': isHit,
        if (fixationOnset != null) 'fixationOnset': fixationOnset,
        if (stimulusOnset != null) 'stimulusOnset': stimulusOnset,
        if (responseOnset != null) 'responseOnset': responseOnset,
        'trialEnd': trialEnd,
        if (rt != null) 'rt': rt,
        'trialSeed': trialSeed,
        'phaseMarkers': phaseMarkers.map((m) => m.toJson()).toList(),
        'paradigmFamily': paradigmFamily,
      };
}

class MotorReportData {
  final String recordId;
  final String? guineaPigId;
  final String? sessionId;
  final int startTime;
  final int endTime;
  final int totalTrials;
  final int formalTrials;
  final Map<String, dynamic> sessionMeta;
  final List<MotorTrialData> trials;
  final double? hitRate;
  final double? rtMeanMs;
  final double? meanSpatialErrorPx;

  MotorReportData({
    required this.recordId,
    this.guineaPigId,
    this.sessionId,
    required this.startTime,
    required this.endTime,
    required this.totalTrials,
    required this.formalTrials,
    required this.sessionMeta,
    required this.trials,
    this.hitRate,
    this.rtMeanMs,
    this.meanSpatialErrorPx,
  });
}

class MotorBehaviorController {
  static final MotorBehaviorController _instance = MotorBehaviorController._internal();
  factory MotorBehaviorController() => _instance;
  MotorBehaviorController._internal();

  static const _table = 'motor_behavioral_records';

  static double? hitRate(List<MotorTrialData> trials) {
    final f = trials.where((t) => !t.isPractice).toList();
    if (f.isEmpty) return null;
    return f.where((t) => t.isHit).length / f.length;
  }

  static double? rtMean(List<MotorTrialData> trials) {
    final rts = trials
        .where((t) => !t.isPractice && t.rt != null && t.stimulusOnset != null)
        .map((t) => t.rt!)
        .toList();
    if (rts.isEmpty) return null;
    return rts.reduce((a, b) => a + b) / rts.length;
  }

  static double? meanSpatialErrorPx(List<MotorTrialData> trials) {
    final errs = trials
        .where((t) => !t.isPractice && t.distancePx != null)
        .map((t) => t.distancePx!)
        .toList();
    if (errs.isEmpty) return null;
    return errs.reduce((a, b) => a + b) / errs.length;
  }

  Future<String> _dir() async {
    final d = Directory('${(await getApplicationDocumentsDirectory()).path}/$_table');
    if (!await d.exists()) await d.create(recursive: true);
    return d.path;
  }

  Future<String> saveToLocal(MotorReportData r) async {
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    await File('${await _dir()}/$id.json').writeAsString(jsonEncode({
      'id': id,
      'record_id': r.recordId,
      'guinea_pig_id': r.guineaPigId,
      'session_id': r.sessionId,
      'start_time': r.startTime,
      'end_time': r.endTime,
      'total_trials': r.totalTrials,
      'formal_trials': r.formalTrials,
      'session_meta': r.sessionMeta,
      'trial_data': r.trials.map((t) => t.toJson()).toList(),
      'sync_status': 0,
    }));
    return id;
  }

  Future<String?> saveToRecordingFolder(MotorReportData r, String folder, String name,
      {Map<String, dynamic>? eegSessionMeta}) async {
    try {
      final path = '$folder/MOTOR_${name.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_')}.json';
      await File(path).writeAsString(jsonEncode({
        'paradigm': 'MOTOR',
        'meta': {...r.sessionMeta, if (eegSessionMeta != null) ...eegSessionMeta},
        'trials': r.trials.map((t) => t.toJson()).toList(),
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
      final res = await EPStudioCtl.instance.supabaseCtl.dbInsert('t_behavioral_records', {
        'subjectId': local['guinea_pig_id']?.toString() ?? '',
        'sessionId': local['session_id']?.toString() ?? '',
        'paradigmName': 'MOTOR',
        'paradigmVersion': '1.0',
        'trialsData': {
          'meta': {...?local['session_meta'] as Map<String, dynamic>?, if (eegSessionMeta != null) ...eegSessionMeta},
          'trials': local['trial_data'],
        },
      });
      return res.result;
    } catch (_) {
      return false;
    }
  }
}
