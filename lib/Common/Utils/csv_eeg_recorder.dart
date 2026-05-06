import 'dart:async';
import 'dart:io';

import 'package:epstudio_sdk_flutter/epstudio_sdk_flutter.dart';

/// 在 SDK 默认 EDF 录制的同时，并行写入带绝对时间戳的 CSV 脑电文件。
///
/// CSV 格式与旧版 SDK 一致，每行三列：
///   timestamp_ms , sample_index_in_packet , value_μV
///
/// 文件写入 <storagePath>/EP/ 目录，命名规则：
///   <deviceId_colons_to_underscore>-<channelId>.csv
///
/// 该目录已包含在 SDK 的 `_storageDataTypes` 集合中，且上传正则
/// `.*[.](edf|csv)$` 匹配 .csv，因此 SDK 的 updateRecordDetail 在录制
/// 结束后扫描目录时会自动将 CSV 文件加入上传队列，与 EDF 文件分开独立上传。
class CsvEegRecorder {
  static final CsvEegRecorder _instance = CsvEegRecorder._();
  CsvEegRecorder._();
  static CsvEegRecorder get instance => _instance;

  StreamSubscription? _subscription;
  String? _storagePath;

  // key: "deviceId-channelId"  →  rows of [timestamp_ms, sample_index, value]
  final Map<String, List<List<String>>> _buffer = {};

  bool get isActive => _subscription != null;

  // ──────────────────────────────────────────────
  // 公共 API
  // ──────────────────────────────────────────────

  /// 开始并行 CSV 录制。
  /// [storagePath] 来自 GlobalStates.instance.currentRecord?.storagePath
  void start(String storagePath) {
    if (_subscription != null) {
      print('⚠️ [CsvEegRecorder] 已在录制，先停止旧实例');
      _subscription!.cancel();
      _subscription = null;
    }

    _storagePath = storagePath;
    _buffer.clear();

    _subscription = EPStudioSdkFlutter.instance.dataStream.listen((event) {
      if (event.dataType == DataType.EP) {
        _onEpData(event.data as List<EPData>);
      }
    });

    print('📡 [CsvEegRecorder] 开始缓冲 CSV 数据，目录: $storagePath');
  }

  /// 停止录制并将缓冲全量写入磁盘。
  /// 必须在 EPStudioSdkFlutter.instance.stopRecord() 之前调用，
  /// 确保 CSV 文件在 SDK 扫描 storagePath 目录前已落盘。
  /// 返回已写入文件的绝对路径列表（空列表表示无数据或未启动）。
  Future<List<String>> stop() async {
    await _subscription?.cancel();
    _subscription = null;

    final storagePath = _storagePath;
    _storagePath = null;

    if (storagePath == null || _buffer.isEmpty) {
      print('⚠️ [CsvEegRecorder] 无数据，跳过写盘');
      _buffer.clear();
      return [];
    }

    final List<String> written = [];

    try {
      final epDir = Directory('$storagePath/EP');
      if (!await epDir.exists()) await epDir.create(recursive: true);

      for (final entry in _buffer.entries) {
        final rows = entry.value;
        if (rows.isEmpty) continue;

        // 文件名：把设备 MAC 地址中的 ":" 替换为 "_"，避免非法路径字符
        final safeName = entry.key.replaceAll(':', '_');
        final filePath = '${epDir.path}/$safeName.csv';

        final sb = StringBuffer();
        for (final row in rows) {
          sb.writeln(row.join(','));
        }

        await File(filePath).writeAsString(sb.toString());
        written.add(filePath);
        print('✅ [CsvEegRecorder] 写入 $filePath  (${rows.length} 行)');
      }
    } catch (e) {
      print('❌ [CsvEegRecorder] 写盘失败: $e');
    } finally {
      _buffer.clear();
    }

    return written;
  }

  // ──────────────────────────────────────────────
  // 内部数据处理
  // ──────────────────────────────────────────────

  void _onEpData(List<EPData> packets) {
    for (final epData in packets) {
      final deviceId = epData.deviceId;

      epData.data.forEach((channelId, values) {
        if (values.isEmpty) return;

        final key = '$deviceId-$channelId';
        final rows = _buffer.putIfAbsent(key, () => []);

        // 使用包时间戳作为绝对时刻（毫秒级 Unix 时间）
        // 与旧版 SDK CsvDataParser._parseEP 中 intervalTimes == null 时的行为一致：
        //   lis.add([t.toString(), i.toString(), MathUtil.round(values[i], 2).toString()])
        final ts = epData.timestamp.toString();
        for (int i = 0; i < values.length; i++) {
          rows.add([ts, i.toString(), values[i].toStringAsFixed(2)]);
        }
      });
    }
  }
}
