import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:path_provider/path_provider.dart';
import '../Common/Utils/app_offline_mode.dart';

/// SST 行为学单试次数据结构（v1.1 规范字段）
class SSTTrialData {
  final int trialIndex; // 试次序号（从1开始）
  final int blockIndex; // Block序号（从1开始）
  final String condition; // 'Go' | 'Stop'
  final int ssd; // Stop Signal Delay (ms)
  final int startTime; // 刺激出现时间戳 (millisecondsSinceEpoch)
  final int triggerTime; // 触发时间戳（Stop信号或Go刺激触发时刻）
  final int? rt; // 反应时 (ms)
  final String? userChoice; // left | right | null
  final bool isCorrect; // 是否正确
  final String outcome; // goCorrect | goOmission | wrongResponse | stopSuccess | stopFailure

  SSTTrialData({
    required this.trialIndex,
    required this.blockIndex,
    required this.condition,
    required this.ssd,
    required this.startTime,
    required this.triggerTime,
    this.rt,
    this.userChoice,
    required this.isCorrect,
    required this.outcome,
  });

  Map<String, dynamic> toJson() {
    return {
      'trialIndex': trialIndex,
      'blockIndex': blockIndex,
      'condition': condition,
      'ssd': ssd,
      'startTime': startTime,
      'triggerTime': triggerTime,
      'rt': rt,
      'userChoice': userChoice,
      'isCorrect': isCorrect,
      'outcome': outcome,
    };
  }
}

/// SST 汇总报告数据
class SSTReportData {
  final String recordId; // 记录ID
  final String? guineaPigId; // 被试者ID
  final String? sessionId; // 会话ID
  final int startTime; // 开始时间戳 (millisecondsSinceEpoch)
  final int endTime; // 结束时间戳 (millisecondsSinceEpoch)
  final int totalTrials; // 总试次数
  final int totalBlocks; // 总Block数
  final int initialSsd; // 初始SSD
  final List<SSTTrialData> trials; // 所有试次数据

  // 行为学指标
  final double goAccuracy; // Go试次正确率
  final double stopSuccessRate; // Stop成功率
  final double meanGoRt; // Go平均RT
  final double goRtSd; // Go RT标准差
  final double ssdFinal; // 最终SSD
  final double ssrtEstimated; // 估计SSRT
  final bool hasOutlierRt; // 是否存在离群RT（> mean + 2*SD）
  final bool isDriftWarning; // Block2相较Block1是否存在>15%漂移

  SSTReportData({
    required this.recordId,
    this.guineaPigId,
    this.sessionId,
    required this.startTime,
    required this.endTime,
    required this.totalTrials,
    required this.totalBlocks,
    required this.initialSsd,
    required this.trials,
    required this.goAccuracy,
    required this.stopSuccessRate,
    required this.meanGoRt,
    required this.goRtSd,
    required this.ssdFinal,
    required this.ssrtEstimated,
    required this.hasOutlierRt,
    required this.isDriftWarning,
  });

  Map<String, dynamic> toJson() {
    return {
      'recordId': recordId,
      'guineaPigId': guineaPigId,
      'session_id': sessionId,
      'startTime': startTime,
      'endTime': endTime,
      'totalTrials': totalTrials,
      'totalBlocks': totalBlocks,
      'initialSsd': initialSsd,
      'trials': trials.map((t) => t.toJson()).toList(),
      'goAccuracy': goAccuracy,
      'stopSuccessRate': stopSuccessRate,
      'meanGoRt': meanGoRt,
      'goRtSd': goRtSd,
      'ssdFinal': ssdFinal,
      'ssrtEstimated': ssrtEstimated,
      'hasOutlierRt': hasOutlierRt,
      'isDriftWarning': isDriftWarning,
    };
  }
}

/// SST 行为学数据控制器
/// 负责本地存储和云端同步
class SSTBehaviorController {
  static final SSTBehaviorController _instance = SSTBehaviorController._internal();
  factory SSTBehaviorController() => _instance;
  SSTBehaviorController._internal();

  // 本地记录目录标识
  static const String _tableName = 'sst_behavioral_records';

  // 云端Supabase表名（按需求保持）
  static const String _cloudTableName = 't_behavioral_records';

  /// 获取存储目录
  Future<String> _getStoragePath() async {
    final directory = await getApplicationDocumentsDirectory();
    final sstDir = Directory('${directory.path}/$_tableName');
    if (!await sstDir.exists()) {
      await sstDir.create(recursive: true);
    }
    return sstDir.path;
  }

  /// 保存 SST 行为学数据到本地
  /// [reportData] - 完整的SST报告数据
  /// 返回保存的记录ID
  Future<String> saveToLocal(SSTReportData reportData) async {
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    final storagePath = await _getStoragePath();
    final filePath = '$storagePath/$id.json';
    final nowMs = DateTime.now().millisecondsSinceEpoch;

    final data = {
      'id': id,
      'record_id': reportData.recordId,
      'guinea_pig_id': reportData.guineaPigId,
      'session_id': reportData.sessionId,
      'start_time': reportData.startTime,
      'end_time': reportData.endTime,
      'total_trials': reportData.totalTrials,
      'total_blocks': reportData.totalBlocks,
      'initial_ssd': reportData.initialSsd,
      'trial_data': reportData.trials.map((t) => t.toJson()).toList(),
      'summary_data': {
        'goAccuracy': reportData.goAccuracy,
        'stopSuccessRate': reportData.stopSuccessRate,
        'meanGoRt': reportData.meanGoRt,
        'goRtSd': reportData.goRtSd,
        'ssdFinal': reportData.ssdFinal,
        'ssrtEstimated': reportData.ssrtEstimated,
        'hasOutlierRt': reportData.hasOutlierRt,
        'isDriftWarning': reportData.isDriftWarning,
      },
      'sync_status': 0, // 0=未同步, 1=已同步
      'create_time': nowMs,
      'update_time': nowMs,
      'cloud_table': _cloudTableName,
    };

    final file = File(filePath);
    await file.writeAsString(jsonEncode(data));

    print('✅ [SSTBehaviorController] 行为学数据已保存到本地: $filePath');
    return id;
  }

  /// 保存行为学数据到脑电录制文件夹（与 info.txt 同目录）
  ///
  /// [reportData]          - SST 报告数据
  /// [recordingFolderPath] - 脑电录制的绝对路径（来自 GlobalStates.instance.currentRecord?.storagePath）
  /// [patientName]         - 被试者姓名（用于文件命名）
  ///
  /// 返回保存的文件绝对路径，失败返回 null
  Future<String?> saveToRecordingFolder(
    SSTReportData reportData,
    String recordingFolderPath,
    String patientName, {
    Map<String, dynamic>? eegSessionMeta,
  }) async {
    try {
      final safeName = patientName.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
      final fileName = 'SST_$safeName.json';
      final filePath = '$recordingFolderPath/$fileName';

      final data = {
        'paradigm': 'SST',
        'version': '1.1',
        'subject': patientName,
        'summary': {
          'goAccuracy': reportData.goAccuracy,
          'stopSuccessRate': reportData.stopSuccessRate,
          'meanGoRt': reportData.meanGoRt,
          'goRtSd': reportData.goRtSd,
          'ssdFinal': reportData.ssdFinal,
          'ssrtEstimated': reportData.ssrtEstimated,
          'hasOutlierRt': reportData.hasOutlierRt,
          'isDriftWarning': reportData.isDriftWarning,
        },
        'trials': reportData.trials.map((t) => t.toJson()).toList(),
        'meta': {
          'totalTrials': reportData.totalTrials,
          'totalBlocks': reportData.totalBlocks,
          'initialSsd': reportData.initialSsd,
          'startTime': reportData.startTime,
          'endTime': reportData.endTime,
          'recordId': reportData.recordId,
          'guineaPigId': reportData.guineaPigId,
          if (eegSessionMeta != null) ...eegSessionMeta,
        },
      };

      final file = File(filePath);
      await file.writeAsString(jsonEncode(data));

      print('✅ [SSTBehaviorController] 行为学JSON已写入录制文件夹: $filePath');
      return filePath;
    } catch (e) {
      print('❌ [SSTBehaviorController] 写入录制文件夹失败: $e');
      return null;
    }
  }

  /// 上传到 Supabase 云端 (t_behavioral_records 表)
  /// [localId] - 本地记录ID
  /// [dataRecordId] - 脑电数据记录ID（用于关联）
  Future<bool> uploadToCloud(
    String localId, {
    String? dataRecordId,
    Map<String, dynamic>? eegSessionMeta,
  }) async {
    if (!AppOfflineMode.allowCloudUpload) return true; // online mode only
    try {
      final storagePath = await _getStoragePath();
      final filePath = '$storagePath/$localId.json';
      final file = File(filePath);

      if (!await file.exists()) {
        print('❌ [SSTBehaviorController] 本地记录不存在: $filePath');
        return false;
      }

      final content = await file.readAsString();
      final localData = jsonDecode(content) as Map<String, dynamic>;

      // 构建 t_behavioral_records 表的插入数据
      // SDK 的 dbInsert 会自动将 camelCase key 转换为 snake_case
      final trialsData = {
        'summary': localData['summary_data'],
        'trials': localData['trial_data'],
        'meta': {
          'totalTrials': localData['total_trials'],
          'totalBlocks': localData['total_blocks'],
          'initialSsd': localData['initial_ssd'],
          'startTime': localData['start_time'],
          'endTime': localData['end_time'],
          'recordId': localData['record_id'],
          if (dataRecordId != null) 'eegRecordId': dataRecordId,
          if (eegSessionMeta != null) ...eegSessionMeta,
        },
      };

      final result = await EPStudioCtl.instance.supabaseCtl.dbInsert(
        _cloudTableName,
        {
          'subjectId': localData['guinea_pig_id']?.toString() ?? '',
          'sessionId': localData['session_id']?.toString() ?? '',
          'paradigmName': 'SST',
          'paradigmVersion': '1.1',
          'trialsData': trialsData,
        },
      );

      if (result.result) {
        // 更新本地 sync_status 为已同步
        final updatedData = Map<String, dynamic>.from(localData);
        updatedData['sync_status'] = 1;
        updatedData['update_time'] = DateTime.now().millisecondsSinceEpoch;
        await file.writeAsString(jsonEncode(updatedData));

        print('✅ [SSTBehaviorController] 行为学数据已上传到云端: $localId');
        return true;
      } else {
        print('❌ [SSTBehaviorController] 云端上传失败: ');
        return false;
      }
    } catch (e) {
      print('❌ [SSTBehaviorController] 上传处理失败: $e');
      return false;
    }
  }

  /// 同步所有未同步的数据
  Future<void> syncPendingData() async {
    final storagePath = await _getStoragePath();
    final dir = Directory(storagePath);

    if (!await dir.exists()) return;

    final files = await dir.list().where((f) => f.path.endsWith('.json')).toList();
    int pendingCount = 0;

    for (final file in files) {
      try {
        final content = await File(file.path).readAsString();
        final data = jsonDecode(content) as Map<String, dynamic>;

        if (data['sync_status'] == 0) {
          pendingCount++;
          final localId = data['id'] as String;
          await uploadToCloud(localId);
        }
      } catch (e) {
        print('⚠️ [SSTBehaviorController] 读取文件失败: ${file.path}, 错误: $e');
      }
    }

    print('🔄 [SSTBehaviorController] 发现 $pendingCount 条待同步记录');
  }

  /// 查询本地记录
  Future<List<Map<String, dynamic>>> queryLocalRecords({
    String? guineaPigId,
    DateTime? startDate,
    DateTime? endDate,
    int limit = 50,
    int offset = 0,
  }) async {
    final storagePath = await _getStoragePath();
    final dir = Directory(storagePath);

    if (!await dir.exists()) return [];

    final files = await dir.list().where((f) => f.path.endsWith('.json')).toList();
    final List<Map<String, dynamic>> records = [];

    for (final file in files) {
      try {
        final content = await File(file.path).readAsString();
        final data = jsonDecode(content) as Map<String, dynamic>;

        if (guineaPigId != null && data['guinea_pig_id'] != guineaPigId) continue;

        final recordStart = _parseToDateTime(data['start_time']);
        final recordEnd = _parseToDateTime(data['end_time']);

        if (startDate != null && recordStart != null && recordStart.isBefore(startDate)) {
          continue;
        }

        if (endDate != null && recordEnd != null && recordEnd.isAfter(endDate)) {
          continue;
        }

        records.add(data);
      } catch (e) {
        print('⚠️ [SSTBehaviorController] 读取文件失败: ${file.path}, 错误: $e');
      }
    }

    records.sort((a, b) {
      final int aTime = _parseToEpochMs(a['create_time']) ?? 0;
      final int bTime = _parseToEpochMs(b['create_time']) ?? 0;
      return bTime.compareTo(aTime);
    });

    final start = offset.clamp(0, records.length);
    final end = (offset + limit).clamp(0, records.length);
    return records.sublist(start, end);
  }

  /// 删除本地记录
  Future<void> deleteLocalRecord(String id) async {
    final storagePath = await _getStoragePath();
    final filePath = '$storagePath/$id.json';
    final file = File(filePath);

    if (await file.exists()) {
      await file.delete();
      print('🗑️ [SSTBehaviorController] 已删除本地记录: $id');
    }
  }

  /// 计算行为学指标
  /// [trials] - 所有试次数据
  /// [initialSsd] - 初始SSD值
  /// 返回汇总报告数据（不含存储层ID）
  SSTReportData calculateMetrics({
    required List<SSTTrialData> trials,
    required int totalBlocks,
    required int initialSsd,
    String? recordId,
    String? guineaPigId,
    String? sessionId,
  }) {
    final goTrials = trials.where((t) => t.condition == 'Go').toList();
    final stopTrials = trials.where((t) => t.condition == 'Stop').toList();

    final goCorrect = goTrials.where((t) => t.isCorrect).length;
    final goAccuracy = goTrials.isEmpty ? 0.0 : goCorrect / goTrials.length;

    final goRts = goTrials.where((t) => t.rt != null).map((t) => t.rt!.toDouble()).toList();
    final meanGoRt = _mean(goRts);
    final goRtSd = _stdDev(goRts, meanGoRt);

    final outlierThreshold = meanGoRt + 2 * goRtSd;
    final hasOutlierRt = goRts.isNotEmpty && goRtSd > 0 && goRts.any((rt) => rt > outlierThreshold);

    final stopSuccess = stopTrials.where((t) => t.outcome == 'stopSuccess').length;
    final stopSuccessRate = stopTrials.isEmpty ? 0.0 : stopSuccess / stopTrials.length;

    final successfulStopSsds = stopTrials
        .where((t) => t.outcome == 'stopSuccess')
        .map((t) => t.ssd.toDouble())
        .toList();

    final meanSuccessfulSsd = _mean(successfulStopSsds);
    final ssrtEstimated = (goRts.isEmpty || successfulStopSsds.isEmpty)
        ? 0.0
        : meanGoRt - meanSuccessfulSsd;

    final ssdFinal = stopTrials.isEmpty ? initialSsd.toDouble() : stopTrials.last.ssd.toDouble();

    final block1GoRt = _mean(goTrials
        .where((t) => t.blockIndex == 1 && t.rt != null)
        .map((t) => t.rt!.toDouble())
        .toList());
    final block2GoRt = _mean(goTrials
        .where((t) => t.blockIndex == 2 && t.rt != null)
        .map((t) => t.rt!.toDouble())
        .toList());

    final isDriftWarning = block1GoRt > 0 && block2GoRt > block1GoRt * 1.15;

    final startTime = trials.isEmpty
        ? DateTime.now().millisecondsSinceEpoch
        : trials.map((t) => t.startTime).reduce(math.min);

    final endTime = trials.isEmpty
        ? DateTime.now().millisecondsSinceEpoch
        : trials
            .map((t) => t.rt == null ? t.triggerTime : (t.triggerTime + t.rt!))
            .reduce(math.max);

    return SSTReportData(
      recordId: recordId ?? DateTime.now().millisecondsSinceEpoch.toString(),
      guineaPigId: guineaPigId,
      sessionId: sessionId,
      startTime: startTime,
      endTime: endTime,
      totalTrials: trials.length,
      totalBlocks: totalBlocks,
      initialSsd: initialSsd,
      trials: trials,
      goAccuracy: goAccuracy,
      stopSuccessRate: stopSuccessRate,
      meanGoRt: meanGoRt,
      goRtSd: goRtSd,
      ssdFinal: ssdFinal,
      ssrtEstimated: ssrtEstimated,
      hasOutlierRt: hasOutlierRt,
      isDriftWarning: isDriftWarning,
    );
  }

  double _mean(List<double> values) {
    if (values.isEmpty) return 0.0;
    return values.reduce((a, b) => a + b) / values.length;
  }

  double _stdDev(List<double> values, double mean) {
    if (values.length < 2) return 0.0;
    final variance = values
            .map((v) => math.pow(v - mean, 2).toDouble())
            .reduce((a, b) => a + b) /
        values.length;
    return math.sqrt(variance);
  }

  DateTime? _parseToDateTime(dynamic value) {
    final ms = _parseToEpochMs(value);
    if (ms != null) {
      return DateTime.fromMillisecondsSinceEpoch(ms);
    }

    if (value is String) {
      try {
        return DateTime.parse(value);
      } catch (_) {
        return null;
      }
    }
    return null;
  }

  int? _parseToEpochMs(dynamic value) {
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) {
      final parsedInt = int.tryParse(value);
      if (parsedInt != null) return parsedInt;
      final parsedDate = DateTime.tryParse(value);
      return parsedDate?.millisecondsSinceEpoch;
    }
    return null;
  }
}

