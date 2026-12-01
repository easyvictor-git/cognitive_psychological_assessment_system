import 'dart:convert';
import 'dart:io';

import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:path_provider/path_provider.dart';
import '../Common/Utils/app_offline_mode.dart';

class MOTTrialClickData {
  final int time;
  final int ballId;
  final bool selected;

  MOTTrialClickData({
    required this.time,
    required this.ballId,
    required this.selected,
  });

  Map<String, dynamic> toJson() => {
        'time': time,
        'ballId': ballId,
        'selected': selected,
      };
}

class MOTBallStateData {
  final int ballId;
  final double xNorm;
  final double yNorm;
  final double vxNormPerSec;
  final double vyNormPerSec;

  const MOTBallStateData({
    required this.ballId,
    required this.xNorm,
    required this.yNorm,
    required this.vxNormPerSec,
    required this.vyNormPerSec,
  });

  Map<String, dynamic> toJson() => {
        'ballId': ballId,
        'xNorm': xNorm,
        'yNorm': yNorm,
        'vxNormPerSec': vxNormPerSec,
        'vyNormPerSec': vyNormPerSec,
      };
}

class MOTTrajectoryFrameData {
  final int epochMs;
  final int timeFromMotionOnsetMs;
  final List<MOTBallStateData> balls;

  const MOTTrajectoryFrameData({
    required this.epochMs,
    required this.timeFromMotionOnsetMs,
    required this.balls,
  });

  Map<String, dynamic> toJson() => {
        'epochMs': epochMs,
        'timeFromMotionOnsetMs': timeFromMotionOnsetMs,
        'balls': balls.map((b) => b.toJson()).toList(),
      };
}

class MOTTrialData {
  final int trialIndex;
  final int targetLoad;
  final bool isPractice;
  final List<int> targetBallIds;
  final List<int> selectedBallIds;
  final int correctCount;
  final double accuracy;
  final int? fixationOnset;
  final int? fixationOffset;
  final int cueOnset;
  final int cueOffset;
  final int motionOnset;
  final int motionOffset;
  final int? firstClickOnset;
  final int? confirmOnset;
  final int trialEnd;
  final int? rt;
  final int trialSeed;
  final List<MOTTrialClickData> clicks;
  final int trajectorySampleIntervalMs;
  final String physicsVersion;
  final Map<String, dynamic> playArea;
  final List<MOTTrajectoryFrameData> trajectory;

  MOTTrialData({
    required this.trialIndex,
    required this.targetLoad,
    required this.isPractice,
    required this.targetBallIds,
    required this.selectedBallIds,
    required this.correctCount,
    required this.accuracy,
    this.fixationOnset,
    this.fixationOffset,
    required this.cueOnset,
    required this.cueOffset,
    required this.motionOnset,
    required this.motionOffset,
    this.firstClickOnset,
    this.confirmOnset,
    required this.trialEnd,
    this.rt,
    required this.trialSeed,
    required this.clicks,
    this.trajectorySampleIntervalMs = 50,
    this.physicsVersion = 'legacy_unknown',
    this.playArea = const {},
    this.trajectory = const [],
  });

  Map<String, dynamic> toJson() => {
        'trialIndex': trialIndex,
        'targetLoad': targetLoad,
        'isPractice': isPractice,
        'targetBallIds': targetBallIds,
        'selectedBallIds': selectedBallIds,
        'correctCount': correctCount,
        'accuracy': accuracy,
        if (fixationOnset != null) 'fixationOnset': fixationOnset,
        if (fixationOffset != null) 'fixationOffset': fixationOffset,
        'cueOnset': cueOnset,
        'cueOffset': cueOffset,
        'motionOnset': motionOnset,
        'motionOffset': motionOffset,
        if (firstClickOnset != null) 'firstClickOnset': firstClickOnset,
        if (confirmOnset != null) 'confirmOnset': confirmOnset,
        'trialEnd': trialEnd,
        if (rt != null) 'rt': rt,
        'trialSeed': trialSeed,
        'clicks': clicks.map((c) => c.toJson()).toList(),
        'trajectorySampleIntervalMs': trajectorySampleIntervalMs,
        'physicsVersion': physicsVersion,
        'playArea': playArea,
        'trajectory': trajectory.map((f) => f.toJson()).toList(),
      };
}

class MOTLoadSummary {
  final int targetLoad;
  final int trialCount;
  final double accuracyMean;
  final double? rtMean;

  MOTLoadSummary({
    required this.targetLoad,
    required this.trialCount,
    required this.accuracyMean,
    this.rtMean,
  });

  Map<String, dynamic> toJson() => {
        'targetLoad': targetLoad,
        'trialCount': trialCount,
        'accuracyMean': accuracyMean,
        if (rtMean != null) 'rtMean': rtMean,
      };
}

class MOTReportData {
  final String recordId;
  final String? guineaPigId;
  final String? sessionId;
  final int startTime;
  final int endTime;
  final int totalTrials;
  final int formalTrials;
  final int practiceTrials;
  final Map<String, dynamic> sessionMeta;
  final List<MOTTrialData> trials;
  final List<MOTLoadSummary> summaryByLoad;

  MOTReportData({
    required this.recordId,
    this.guineaPigId,
    this.sessionId,
    required this.startTime,
    required this.endTime,
    required this.totalTrials,
    required this.formalTrials,
    required this.practiceTrials,
    required this.sessionMeta,
    required this.trials,
    required this.summaryByLoad,
  });
}

class MOTBehaviorController {
  static final MOTBehaviorController _instance =
      MOTBehaviorController._internal();
  factory MOTBehaviorController() => _instance;
  MOTBehaviorController._internal();

  static const String _tableName = 'mot_behavioral_records';
  static const String _cloudTableName = 't_behavioral_records';
  static const String paradigmVersion = '2.0';
  static const int schemaVersion = 2;

  Future<String> _getStoragePath() async {
    final directory = await getApplicationDocumentsDirectory();
    final dir = Directory('${directory.path}/$_tableName');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir.path;
  }

  static List<MOTLoadSummary> computeSummaryByLoad(List<MOTTrialData> trials) {
    final formal = trials.where((t) => !t.isPractice).toList();
    final loads = formal.map((t) => t.targetLoad).toSet().toList()..sort();
    return loads.map((load) {
      final group = formal.where((t) => t.targetLoad == load).toList();
      final accMean = group.isEmpty
          ? 0.0
          : group.map((t) => t.accuracy).reduce((a, b) => a + b) / group.length;
      final rts = group.where((t) => t.rt != null).map((t) => t.rt!).toList();
      return MOTLoadSummary(
        targetLoad: load,
        trialCount: group.length,
        accuracyMean: accMean,
        rtMean: rts.isEmpty ? null : rts.reduce((a, b) => a + b) / rts.length,
      );
    }).toList();
  }

  Future<String> saveToLocal(MOTReportData reportData) async {
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    final dirPath = await _getStoragePath();
    final nowMs = DateTime.now().millisecondsSinceEpoch;

    final data = {
      'schema_version': schemaVersion,
      'paradigm_version': paradigmVersion,
      'id': id,
      'record_id': reportData.recordId,
      'guinea_pig_id': reportData.guineaPigId,
      'session_id': reportData.sessionId,
      'start_time': reportData.startTime,
      'end_time': reportData.endTime,
      'total_trials': reportData.totalTrials,
      'formal_trials': reportData.formalTrials,
      'practice_trials': reportData.practiceTrials,
      'session_meta': reportData.sessionMeta,
      'trial_data': reportData.trials.map((t) => t.toJson()).toList(),
      'summary_by_load':
          reportData.summaryByLoad.map((s) => s.toJson()).toList(),
      'sync_status': 0,
      'create_time': nowMs,
      'update_time': nowMs,
      'cloud_table': _cloudTableName,
    };

    await File('$dirPath/$id.json').writeAsString(jsonEncode(data));
    print('✅ [MOT] 行为学数据已保存到本地: $dirPath/$id.json');
    return id;
  }

  Future<String?> saveToRecordingFolder(
    MOTReportData reportData,
    String recordingFolderPath,
    String patientName, {
    Map<String, dynamic>? eegSessionMeta,
  }) async {
    try {
      final safeName = patientName.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
      final filePath = '$recordingFolderPath/MOT_$safeName.json';

      final data = {
        'paradigm': 'MOT',
        'version': paradigmVersion,
        'schemaVersion': schemaVersion,
        'subject': patientName,
        'meta': {
          ...reportData.sessionMeta,
          'totalTrials': reportData.totalTrials,
          'formalTrials': reportData.formalTrials,
          'startTime': reportData.startTime,
          'endTime': reportData.endTime,
          'recordId': reportData.recordId,
          'guineaPigId': reportData.guineaPigId,
          'sessionId': reportData.sessionId,
          if (eegSessionMeta != null) ...eegSessionMeta,
        },
        'summaryByLoad':
            reportData.summaryByLoad.map((s) => s.toJson()).toList(),
        'trials': reportData.trials.map((t) => t.toJson()).toList(),
      };

      await File(filePath).writeAsString(jsonEncode(data));
      print('✅ [MOT] 已写入录制文件夹: $filePath');
      return filePath;
    } catch (e) {
      print('❌ [MOT] 写入录制文件夹失败: $e');
      return null;
    }
  }

  Future<bool> uploadToCloud(
    String localId, {
    Map<String, dynamic>? eegSessionMeta,
  }) async {
    if (!AppOfflineMode.allowCloudUpload) return true; // online mode only
    try {
      final dirPath = await _getStoragePath();
      final file = File('$dirPath/$localId.json');
      if (!await file.exists()) {
        print('❌ [MOT] 本地记录不存在: $dirPath/$localId.json');
        return false;
      }

      final localData =
          jsonDecode(await file.readAsString()) as Map<String, dynamic>;

      final result = await EPStudioCtl.instance.supabaseCtl.dbInsert(
        _cloudTableName,
        {
          'subjectId': localData['guinea_pig_id']?.toString() ?? '',
          'sessionId': localData['session_id']?.toString() ?? '',
          'paradigmName': 'MOT',
          'paradigmVersion': paradigmVersion,
          'trialsData': {
            'meta': {
              ...?localData['session_meta'] as Map<String, dynamic>?,
              'totalTrials': localData['total_trials'],
              'formalTrials': localData['formal_trials'],
              'startTime': localData['start_time'],
              'endTime': localData['end_time'],
              'recordId': localData['record_id'],
              'schemaVersion': schemaVersion,
              if (eegSessionMeta != null) ...eegSessionMeta,
            },
            'summaryByLoad': localData['summary_by_load'],
            'trials': localData['trial_data'],
          },
        },
      );

      if (result.result) {
        final updated = Map<String, dynamic>.from(localData);
        updated['sync_status'] = 1;
        updated['update_time'] = DateTime.now().millisecondsSinceEpoch;
        await file.writeAsString(jsonEncode(updated));
        print('✅ [MOT] 数据已上传到云端');
        return true;
      }
      print('❌ [MOT] 云端上传失败');
      return false;
    } catch (e) {
      print('❌ [MOT] 上传处理失败: $e');
      return false;
    }
  }
}
