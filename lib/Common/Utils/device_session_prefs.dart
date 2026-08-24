import 'package:flutter_easyloading/flutter_easyloading.dart';

import '../../States/global_state.dart';

/// 多蓝牙设备会话偏好（不改 SDK 依赖）。
///
/// 存储键仍为 `common_params_deviceId`，兼容旧字段：
/// - `deviceId`：主设备（向后兼容，取列表第一项）
/// - `deviceIds`：已选设备 MAC 列表
/// - `gyroDeviceIds`：已开启陀螺仪的设备
class DeviceSessionPrefs {
  DeviceSessionPrefs._();

  static const prefsKey = 'common_params_deviceId';

  static Map<String, dynamic> _defaults() => {
        'deviceId': '',
        'deviceIds': <String>[],
        'gyroDeviceIds': <String>[],
      };

  static Future<Map<String, dynamic>> load() async {
    final raw =
        await GlobalState.getInstance().loadGameParams(prefsKey, _defaults());
    final ids = <String>[];
    final fromList = raw['deviceIds'];
    if (fromList is List) {
      for (final e in fromList) {
        final s = e?.toString() ?? '';
        if (s.isNotEmpty && !ids.contains(s)) ids.add(s);
      }
    }
    final single = raw['deviceId']?.toString() ?? '';
    if (single.isNotEmpty && !ids.contains(single)) {
      ids.insert(0, single);
    }
    final gyros = <String>[];
    final gRaw = raw['gyroDeviceIds'];
    if (gRaw is List) {
      for (final e in gRaw) {
        final s = e?.toString() ?? '';
        if (s.isNotEmpty && !gyros.contains(s)) gyros.add(s);
      }
    }
    return {
      'deviceId': ids.isEmpty ? '' : ids.first,
      'deviceIds': ids,
      'gyroDeviceIds': gyros,
    };
  }

  static Future<void> save({
    required List<String> deviceIds,
    List<String> gyroDeviceIds = const [],
  }) async {
    final unique = <String>[];
    for (final id in deviceIds) {
      if (id.isNotEmpty && !unique.contains(id)) unique.add(id);
    }
    final gyros = <String>[];
    for (final id in gyroDeviceIds) {
      if (id.isNotEmpty && unique.contains(id) && !gyros.contains(id)) {
        gyros.add(id);
      }
    }
    await GlobalState.getInstance().saveGameParams(prefsKey, {
      'deviceId': unique.isEmpty ? '' : unique.first,
      'deviceIds': unique,
      'gyroDeviceIds': gyros,
    });
  }

  /// 是否至少有一台「已连接且在采集」的设备（或 mock）。
  static Future<bool> hasReadyCollectingDevice() async {
    final gs = GlobalState.getInstance();
    if (gs.isMockMode) return true;
    final prefs = await load();
    final ids = (prefs['deviceIds'] as List).cast<String>();
    if (ids.isEmpty) return false;
    return ids.any(gs.isDeviceConnected);
  }

  /// 范式开录前检查：有已选设备且至少一台正在采集。
  static Future<String?> validateReadyOrToast() async {
    final prefs = await load();
    final ids = (prefs['deviceIds'] as List).cast<String>();
    if (ids.isEmpty) {
      EasyLoading.showToast('请先在蓝牙监测中添加采集设备');
      return 'no_device';
    }
    if (!await hasReadyCollectingDevice()) {
      EasyLoading.showToast('请先连接并开启至少一台设备的信号采集');
      return 'not_collecting';
    }
    return null;
  }
}
