import 'dart:convert';
import 'dart:io';
import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:path_provider/path_provider.dart';

import '../Common/Utils/app_offline_mode.dart';

// =============================================================================
// 单试次数据（JSON-ready，时间戳已补偿）
// =============================================================================

class FearImageTrialData {
  final int trialIndex;
  final String jointMode;         // 'ankle' | 'knee'
  final String category;          // 'jointFear' | 'generalFear' | 'neutral'
  final String imagePath;
  final int stimulusDurationMs;
  final int interStimulusMs;
  final int fixationOnset;        // epochMs（已 +frameCompensation）
  final int stimulusOnset;        // epochMs（已 +frameCompensation）

  FearImageTrialData({
    required this.trialIndex,
    required this.jointMode,
    required this.category,
    required this.imagePath,
    required this.stimulusDurationMs,
    required this.interStimulusMs,
    required this.fixationOnset,
    required this.stimulusOnset,
  });

  Map<String, dynamic> toJson() => {
    'trialIndex':         trialIndex,
    'jointMode':          jointMode,
    'category':           category,
    'imagePath':          imagePath,
    'stimulusDurationMs': stimulusDurationMs,
    'interStimulusMs':    interStimulusMs,
    'fixationOnset':      fixationOnset,
    'stimulusOnset':      stimulusOnset,
  };
}

// =============================================================================
// 会话报告数据
// =============================================================================

class FearImageReportData {
  final String recordId;
  final String? guineaPigId;
  final String? sessionId;
  final String jointMode;
  final int startTime;
  final int endTime;
  final int totalTrials;
  final int countJointFear;
  final int countGeneralFear;
  final int countNeutral;
  final int stimulusDurationMs;
  final int interStimulusMs;
  final List<FearImageTrialData> trials;

  FearImageReportData({
    required this.recordId,
    this.guineaPigId,
    this.sessionId,
    required this.jointMode,
    required this.startTime,
    required this.endTime,
    required this.totalTrials,
    required this.countJointFear,
    required this.countGeneralFear,
    required this.countNeutral,
    required this.stimulusDurationMs,
    required this.interStimulusMs,
    required this.trials,
  });

  Map<String, dynamic> toJson() => {
    'recordId':           recordId,
    'guineaPigId':        guineaPigId,
    'sessionId':          sessionId,
    'jointMode':          jointMode,
    'startTime':          startTime,
    'endTime':            endTime,
    'totalTrials':        totalTrials,
    'countJointFear':     countJointFear,
    'countGeneralFear':   countGeneralFear,
    'countNeutral':       countNeutral,
    'stimulusDurationMs': stimulusDurationMs,
    'interStimulusMs':    interStimulusMs,
    'trials':             trials.map((t) => t.toJson()).toList(),
  };
}

// =============================================================================
// 数据控制器：本地存储 + 录制目录写入 + 云端同步
// =============================================================================

class FearImageController {
  static final FearImageController _instance = FearImageController._internal();
  factory FearImageController() => _instance;
  FearImageController._internal();

  static const String _tableName      = 'fear_image_records';
  static const String _cloudTableName = 't_behavioral_records';

  Future<String> _getStoragePath() async {
    final directory = await getApplicationDocumentsDirectory();
    final dir = Directory('${directory.path}/$_tableName');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir.path;
  }

  /// 保存到本地，返回记录ID
  Future<String> saveToLocal(FearImageReportData reportData) async {
    final id      = DateTime.now().millisecondsSinceEpoch.toString();
    final dirPath = await _getStoragePath();
    final nowMs   = DateTime.now().millisecondsSinceEpoch;

    final data = {
      'id':                   id,
      'record_id':            reportData.recordId,
      'guinea_pig_id':        reportData.guineaPigId,
      'session_id':           reportData.sessionId,
      'joint_mode':           reportData.jointMode,
      'start_time':           reportData.startTime,
      'end_time':             reportData.endTime,
      'total_trials':         reportData.totalTrials,
      'count_joint_fear':     reportData.countJointFear,
      'count_general_fear':   reportData.countGeneralFear,
      'count_neutral':        reportData.countNeutral,
      'stimulus_duration_ms': reportData.stimulusDurationMs,
      'inter_stimulus_ms':    reportData.interStimulusMs,
      'trial_data':           reportData.trials.map((t) => t.toJson()).toList(),
      'sync_status':          0,
      'create_time':          nowMs,
      'update_time':          nowMs,
      'cloud_table':          _cloudTableName,
    };

    await File('$dirPath/$id.json').writeAsString(jsonEncode(data));
    print('✅ [FearImage] 行为学数据已保存到本地: $dirPath/$id.json');
    return id;
  }

  /// 将 JSON 写入脑电录制文件夹（与 info.txt 同目录）
  Future<String?> saveToRecordingFolder(
    FearImageReportData reportData,
    String recordingFolderPath,
    String patientName,
  ) async {
    try {
      final safeName = patientName.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
      final filePath = '$recordingFolderPath/FearImage_${reportData.jointMode}_$safeName.json';

      final data = {
        'paradigm': 'FearImage',
        'version':  '1.0',
        'subject':  patientName,
        'meta': {
          'jointMode':          reportData.jointMode,
          'totalTrials':        reportData.totalTrials,
          'stimulusDurationMs': reportData.stimulusDurationMs,
          'interStimulusMs':    reportData.interStimulusMs,
          'startTime':          reportData.startTime,
          'endTime':            reportData.endTime,
          'recordId':           reportData.recordId,
          'guineaPigId':        reportData.guineaPigId,
        },
        'trials': reportData.trials.map((t) => t.toJson()).toList(),
      };

      await File(filePath).writeAsString(jsonEncode(data));
      print('✅ [FearImage] 已写入录制文件夹: $filePath');
      return filePath;
    } catch (e) {
      print('❌ [FearImage] 写入录制文件夹失败: $e');
      return null;
    }
  }

  /// 上传到云端 t_behavioral_records 表
  Future<bool> uploadToCloud(String localId) async {
    if (!AppOfflineMode.allowCloudUpload) return true; // online mode only
    try {
      final dirPath = await _getStoragePath();
      final file    = File('$dirPath/$localId.json');
      if (!await file.exists()) {
        print('❌ [FearImage] 本地记录不存在: $dirPath/$localId.json');
        return false;
      }

      final localData = jsonDecode(await file.readAsString()) as Map<String, dynamic>;

      final result = await EPStudioCtl.instance.supabaseCtl.dbInsert(
        _cloudTableName,
        {
          'subjectId':       localData['guinea_pig_id']?.toString() ?? '',
          'sessionId':       localData['session_id']?.toString() ?? '',
          'paradigmName':    'FearImage',
          'paradigmVersion': '1.0',
          'trialsData': {
            'meta': {
              'jointMode':          localData['joint_mode'],
              'totalTrials':        localData['total_trials'],
              'stimulusDurationMs': localData['stimulus_duration_ms'],
              'interStimulusMs':    localData['inter_stimulus_ms'],
              'startTime':          localData['start_time'],
              'endTime':            localData['end_time'],
            },
            'trials': localData['trial_data'],
          },
        },
      );

      if (result.result) {
        final updated = Map<String, dynamic>.from(localData);
        updated['sync_status'] = 1;
        updated['update_time'] = DateTime.now().millisecondsSinceEpoch;
        await file.writeAsString(jsonEncode(updated));
        print('✅ [FearImage] 数据已上传到云端');
        return true;
      }
      print('❌ [FearImage] 云端上传失败');
      return false;
    } catch (e) {
      print('❌ [FearImage] 上传处理失败: $e');
      return false;
    }
  }
}
