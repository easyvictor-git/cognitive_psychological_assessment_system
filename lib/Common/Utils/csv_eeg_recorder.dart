import 'dart:io';

import 'package:cognitive_psychological_assessment_system/States/global_state.dart';
import 'package:epstudio_sdk_flutter/epstudio_sdk_flutter.dart';

/// 在 SDK 默认 EDF 录制的同时，并行写入带绝对时间戳的 CSV 脑电文件。
///
/// ## 文件命名规则（与 SDK csv_storage_impl.dart 保持一致）
///
///   ${deviceName}_eeg_EP_${channelId}-ch${channelId}.csv
///
/// SDK 在 updateRecordDetail 扫描时对每个文件做：
///   basename.replaceAll("_", ":").split("-")[0]  作为分组 key。
///
/// SDK 自身 CSV 文件（例如 `MyDevice_eeg_EP_1-Fp1.csv`）对应 key = `"MyDevice:eeg:EP:1"`，
/// 每个通道 key 不同 → 每个文件各自上传。
///
/// 若我们命名为 `${deviceId_underscored}-${channelId}.csv`，则五个通道文件的 key 全为
/// `"AA:BB:CC:DD:EE:FF"` → 只有第一个被注册为上传文件。
/// 因此必须匹配 SDK 格式：通道号放在第一个 `-` 之前，使 split("-")[0] 对每通道唯一。
///
/// ## 数据来源
/// 使用 `fetchEPData(isRaw: true)` 订阅 `epBuffer`（与 EDF 同源），经 `mergeData`
/// 合并后每次回调包含全部通道数据，从根本上解决 `dataStream` 只有单通道的问题。
class CsvEegRecorder {
  static final CsvEegRecorder _instance = CsvEegRecorder._();
  CsvEegRecorder._();
  static CsvEegRecorder get instance => _instance;

  /// 与 SDK EPStorage 批处理周期一致（operation_service.dart 中 1000ms）
  static const int _fetchPeriodMs = 1000;
  static const String _fetchListenName = 'CsvEegRecorder_raw';

  String? _storagePath;
  bool _accepting = false;
  bool _mockIngestMode = false;

  // deviceId → deviceName（供文件命名时使用）
  final Map<String, String> _deviceNames = {};

  // key: "${deviceName}_eeg_EP_${channelId}-ch${channelId}"
  // value: rows of ["timestamp_ms", "sample_index", "value"]
  final Map<String, List<List<String>>> _buffer = {};

  bool get isActive => _accepting;

  /// 开始并行 CSV 录制。
  void start(String storagePath) {
    _storagePath = storagePath;
    _buffer.clear();
    _deviceNames.clear();
    _accepting = true;
    _mockIngestMode = GlobalState.getInstance().isMockMode;

    if (_mockIngestMode) {
      print('📡 [CsvEegRecorder] Mock 模式：由 ingestEpPackets 投喂');
      return;
    }

    // 提前缓存当前已连接设备名称（fetchEPData 回调中 deviceId = MAC 地址）
    for (final d in GlobalState.getInstance().devicesList) {
      if (d.address.isNotEmpty) {
        _deviceNames[d.address] = d.name.isNotEmpty ? d.name : d.deviceName;
      }
    }

    EPStudioSdkFlutter.instance.fetchEPData(
      true,
      _fetchListenName,
      _fetchPeriodMs,
      _onFetchMerged,
    );
    print(
      '📡 [CsvEegRecorder] 真实设备：fetchEPData(raw epBuffer, period=${_fetchPeriodMs}ms)',
    );
  }

  /// 仅 Mock 模式：由 main.dart 的 mock 流回调调用。
  void ingestEpPackets(List<EPData> packets) {
    if (!_accepting || !_mockIngestMode) return;
    _appendPacketsFlatTimestamp(packets);
  }

  /// 停止录制并将缓冲全量写入磁盘。
  /// 必须在 EPStudioSdkFlutter.instance.stopRecord() 之前调用，
  /// 确保 CSV 文件在 SDK 扫描 storagePath 目录前已落盘。
  Future<List<String>> stop() async {
    final bool stopRawFetch = _accepting && !_mockIngestMode;
    _accepting = false;

    if (stopRawFetch) {
      try {
        EPStudioSdkFlutter.instance.fetchStop(true, _fetchListenName);
      } catch (e) {
        print('⚠️ [CsvEegRecorder] fetchStop: $e');
      }
    }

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

        // entry.key 已是 SDK 兼容的文件名前缀（无冒号）
        final filePath = '${epDir.path}/${entry.key}.csv';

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
      _deviceNames.clear();
    }

    return written;
  }

  // ────────────────────────────────────────────────────────────────────────────

  void _onFetchMerged(
    Map<String, EPData> datas,
    Map<String, List<int>> timesMap,
  ) {
    if (!_accepting || _mockIngestMode) return;

    datas.forEach((deviceId, ep) {
      final times = timesMap[deviceId];
      if (times == null || times.isEmpty) return;
      if (ep.data.isEmpty) return;

      // 缓存设备名称（回调时可能比 start() 更晚获知）
      if (!_deviceNames.containsKey(deviceId)) {
        final found = GlobalState.getInstance()
            .devicesList
            .where((d) => d.address == deviceId)
            .firstOrNull;
        _deviceNames[deviceId] =
            (found?.name.isNotEmpty == true) ? found!.name : found?.deviceName ?? deviceId.replaceAll(':', '_');
      }
      final deviceName = _deviceNames[deviceId]!;

      // 对齐所有通道的样本数（取最短）
      var len = times.length;
      for (final v in ep.data.values) {
        if (v.length < len) len = v.length;
      }
      if (len <= 0) return;

      ep.data.forEach((channelId, values) {
        if (values.isEmpty) return;
        final take = len < values.length ? len : values.length;

        // 命名格式匹配 SDK csv_storage_impl：
        //   ${deviceName}_eeg_EP_${channelId}-ch${channelId}
        // split("-")[0] = "${deviceName}:eeg:EP:${channelId}"（唯一 key）
        final key = '${deviceName}_eeg_EP_${channelId}-ch${channelId}';
        final rows = _buffer.putIfAbsent(key, () => []);

        for (int i = 0; i < take; i++) {
          rows.add([
            times[i].toString(),
            i.toString(),
            values[i].toStringAsFixed(2),
          ]);
        }
      });
    });
  }

  void _appendPacketsFlatTimestamp(List<EPData> packets) {
    for (final epData in packets) {
      final deviceName = epData.deviceId.replaceAll(':', '_');
      final ts = epData.timestamp.toString();

      epData.data.forEach((channelId, values) {
        if (values.isEmpty) return;
        final key = '${deviceName}_eeg_EP_${channelId}-ch${channelId}';
        final rows = _buffer.putIfAbsent(key, () => []);
        for (int i = 0; i < values.length; i++) {
          rows.add([ts, i.toString(), values[i].toStringAsFixed(2)]);
        }
      });
    }
  }
}
