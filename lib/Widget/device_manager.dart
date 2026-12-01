import 'dart:async';
import 'dart:io';

import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:epstudio_sdk_flutter/epstudio_sdk_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';

import '../Common/Utils/device_session_prefs.dart';
import '../Common/Utils/lead_off_session.dart';
import '../Common/Utils/request_permission.dart';
import '../States/global_state.dart';
import '../main.dart' show AppColors;

final GlobalState globalState = GlobalState.getInstance();
OperationCtl operationCtl = EPStudioCtl.instance.operationCtl;

/// 多设备蓝牙管理：可同时连接多台并分别开关电信号采集 / 陀螺仪。
///
/// 建连用 SDK 的 [connect] + [enableDevice]（与老版六院一致）。
/// 不要用 [autoConnectStart] 做长连保持：它会周期性 BLE 扫描，双设备时极易把其中一台扫掉。
/// 断线恢复改用轻量 watchdog + SDK 自带的 taskAutoConnect。
class DeviceManager extends StatefulWidget {
  const DeviceManager({super.key});

  @override
  State<DeviceManager> createState() => _DeviceManagerState();
}

class _DeviceManagerState extends State<DeviceManager>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  List<String> _savedIds = [];
  List<String> _gyroIds = [];
  bool _connecting = false;
  bool _watchdogBusy = false;
  Timer? _watchdog;

  /// 扫描结果快照：SDK 停止扫描后会清空未连接设备，需本地保留以便勾选。
  final Map<String, DeviceInfo> _scanSnapshot = {};

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat();
    _animation = Tween<double>(begin: 0, end: 1).animate(_controller);
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    // 确保没有残留的 autoConnect 扫描循环
    try {
      await operationCtl.autoConnectStop();
    } catch (_) {}

    final prefs = await DeviceSessionPrefs.load();
    _savedIds = List<String>.from(prefs['deviceIds'] as List);
    _gyroIds = List<String>.from(prefs['gyroDeviceIds'] as List);
    final anyConnecting =
        globalState.devicesList.any((e) => e.isConnecting);
    if (!anyConnecting && _savedIds.isNotEmpty) {
      await connect(_savedIds, gyroIds: _gyroIds, silent: true);
    } else if (_savedIds.isNotEmpty) {
      _startWatchdog();
    }
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _stopWatchdog();
    unawaited(operationCtl.autoConnectStop());
    _controller.dispose();
    super.dispose();
  }

  void _startWatchdog() {
    _watchdog?.cancel();
    if (_savedIds.isEmpty) return;
    // 间隔稍长，避免频繁扫描；只在确认掉线时才触发重连
    _watchdog = Timer.periodic(const Duration(seconds: 8), (_) {
      unawaited(_watchdogTick());
    });
  }

  void _stopWatchdog() {
    _watchdog?.cancel();
    _watchdog = null;
  }

  Future<void> _watchdogTick() async {
    if (!mounted || _connecting || _watchdogBusy || _savedIds.isEmpty) {
      return;
    }
    // 阻抗检测会临时停采；此时绝不能当成掉线重连
    if (LeadOffSession.isActive) return;
    if (globalState.devicesList.any((d) => d.isLeadOffDetecting)) return;

    final dropped = _savedIds.where((id) => !_isDeviceLive(id)).toList();
    if (dropped.isEmpty) return;

    _watchdogBusy = true;
    try {
      await _stopScanQuietly();
      for (final id in dropped) {
        if (_savedIds.every((s) => !_eq(s, id))) continue;
        if (_isDeviceLive(id)) continue;
        // 检测窗口内再次确认，避免竞态
        if (LeadOffSession.isActive) return;
        if (_isLeadOffBusy(id)) continue;
        debugPrint('watchdog: $id 已掉线，尝试重连（不启 autoConnect 扫描循环）');
        try {
          await _connectOne(id, attempt: 1);
          if (_gyroIds.any((g) => _eq(g, id))) {
            try {
              await EPStudioSdkFlutter.instance.enableDevice(id, 'gyro', true);
            } catch (_) {}
          }
        } catch (e) {
          debugPrint('watchdog reconnect $id failed: $e');
        }
        await Future.delayed(const Duration(milliseconds: 600));
      }
    } finally {
      _watchdogBusy = false;
      if (mounted) setState(() {});
    }
  }

  bool _isLeadOffBusy(String id) {
    return globalState.devicesList.any(
      (d) => _eq(d.address, id) && d.isLeadOffDetecting,
    );
  }

  void _mergeSnapshot(List<DeviceInfo> live) {
    for (final d in live) {
      if (d.address.isEmpty) continue;
      _scanSnapshot[d.address] = d;
    }
  }

  @override
  Widget build(BuildContext context) {
    final deviceList =
        context.select((GlobalState g) => g.devicesList);
    _mergeSnapshot(deviceList);
    final globalInfo =
        context.select((GlobalState g) => g.globalInfo);
    final connected =
        deviceList.where((d) => d.isConnecting).toList();
    final collecting =
        connected.where((d) => d.isCollecting).toList();

    final isScanning = GlobalStates.instance.isScanning;
    if (_controller.isAnimating && !isScanning) {
      _controller.stop();
    } else if (!_controller.isAnimating && isScanning) {
      _controller.repeat();
    }

    final title = connected.isEmpty
        ? '未连接设备'
        : connected.length == 1
            ? connected.first.name
            : '${connected.length} 台已连接';
    final sub = connected.isEmpty
        ? '点击配置多设备采集（脑电 / 心电 / 陀螺仪等）'
        : '采集中 ${collecting.length}/${connected.length}'
            '${_gyroIds.isNotEmpty ? ' · 陀螺仪 ${_gyroIds.length}' : ''}';

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: openMultiDeviceDialog,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFF2D3748),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF2D3748).withOpacity(0.3),
              blurRadius: 10,
              offset: const Offset(0, 5),
            )
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    connected.isNotEmpty
                        ? Icons.bluetooth_connected
                        : Icons.bluetooth_disabled,
                    color: connected.isNotEmpty
                        ? Colors.lightBlueAccent
                        : Colors.grey,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        sub,
                        style: const TextStyle(
                          color: Colors.greenAccent,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                if (connected.isEmpty)
                  GestureDetector(
                    onTap: () async {
                      if (!globalInfo.isScanning) {
                        await scan();
                        if (mounted) openMultiDeviceDialog();
                      }
                    },
                    child: RotationTransition(
                      turns: _animation,
                      child: const Icon(Icons.refresh,
                          color: Colors.lightBlueAccent),
                    ),
                  ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () async {
                    if (connected.isNotEmpty) {
                      await disconnectAll();
                    } else {
                      await openMultiDeviceDialog();
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.white24),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      connected.isNotEmpty ? '全部断开' : '配置设备',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            if (connected.isNotEmpty) ...[
              const SizedBox(height: 14),
              ...connected.map((d) => _deviceRow(d)),
            ],
          ],
        ),
      ),
    );
  }

  Widget _deviceRow(DeviceInfo d) {
    final gyroOn = d.gyroIng || _gyroIds.any((id) => _eq(id, d.address));
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.06),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    d.name,
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w600),
                  ),
                  Text(
                    '${d.address}  ·  ${d.batteryLevel ?? '-'}%'
                    '${d.rssi != null ? '  ·  ${d.rssi}dBm' : ''}',
                    style: const TextStyle(
                        color: Colors.white54, fontSize: 11),
                  ),
                ],
              ),
            ),
            _miniToggle(
              label: '采集',
              value: d.isCollecting,
              onChanged: (v) => _toggleCollect(d.address, v),
            ),
            const SizedBox(width: 8),
            _miniToggle(
              label: '陀螺仪',
              value: gyroOn,
              enabled: d.supportGyro,
              onChanged: d.supportGyro
                  ? (v) => _toggleGyro(d.address, v)
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  Widget _miniToggle({
    required String label,
    required bool value,
    bool enabled = true,
    ValueChanged<bool>? onChanged,
  }) {
    return Column(
      children: [
        Text(label,
            style: TextStyle(
                color: enabled ? Colors.white70 : Colors.white30,
                fontSize: 10)),
        SizedBox(
          height: 28,
          child: Switch(
            value: value,
            onChanged: enabled ? onChanged : null,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
        ),
      ],
    );
  }

  bool _eq(String a, String b) =>
      a.toUpperCase().replaceAll('-', ':') ==
      b.toUpperCase().replaceAll('-', ':');

  Future<void> _toggleCollect(String address, bool enable) async {
    try {
      await EPStudioSdkFlutter.instance
          .enableDevice(address, 'collect', enable);
    } catch (e) {
      EasyLoading.showToast('切换采集失败: $e');
    }
  }

  Future<void> _toggleGyro(String address, bool enable) async {
    try {
      await EPStudioSdkFlutter.instance
          .enableDevice(address, 'gyro', enable);
      if (enable) {
        if (!_gyroIds.any((id) => _eq(id, address))) {
          _gyroIds = [..._gyroIds, address];
        }
      } else {
        _gyroIds = _gyroIds.where((id) => !_eq(id, address)).toList();
      }
      await DeviceSessionPrefs.save(
          deviceIds: _savedIds, gyroDeviceIds: _gyroIds);
      if (mounted) setState(() {});
    } catch (e) {
      EasyLoading.showToast('切换陀螺仪失败: $e');
    }
  }

  Future<void> openMultiDeviceDialog() async {
    if (!GlobalStates.instance.isScanning && _scanSnapshot.isEmpty) {
      await scan();
    }
    if (!mounted) return;

    final selected = {..._savedIds};
    final gyroSelected = {..._gyroIds};

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModal) {
            final live =
                context.watch<GlobalState>().devicesList;
            _mergeSnapshot(live);
            final devices = _scanSnapshot.values.toList()
              ..sort((a, b) {
                if (a.isConnecting != b.isConnecting) {
                  return a.isConnecting ? -1 : 1;
                }
                return a.name.compareTo(b.name);
              });
            final scanning = GlobalStates.instance.isScanning;
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            '多设备采集',
                            style: TextStyle(
                                fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                        ),
                        if (scanning)
                          const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        else
                          IconButton(
                            tooltip: '重新扫描',
                            onPressed: () async {
                              _scanSnapshot.removeWhere(
                                  (_, d) => !d.isConnecting);
                              await scan();
                              setModal(() {});
                            },
                            icon: const Icon(Icons.refresh),
                          ),
                      ],
                    ),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        '勾选设备后点「连接」。扫描结束后列表会保留，不会马上消失。',
                        style: TextStyle(color: Colors.black54, height: 1.4),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 320,
                      child: devices.isEmpty
                          ? Center(
                              child: Text(scanning
                                  ? '正在扫描…'
                                  : '未发现设备，请靠近后刷新'),
                            )
                          : ListView.builder(
                              itemCount: devices.length,
                              itemBuilder: (_, i) {
                                final d = devices[i];
                                final checked = selected
                                    .any((id) => _eq(id, d.address));
                                final gyro = gyroSelected
                                    .any((id) => _eq(id, d.address));
                                return CheckboxListTile(
                                  value: checked,
                                  onChanged: (v) {
                                    setModal(() {
                                      if (v == true) {
                                        selected.add(d.address);
                                      } else {
                                        selected.removeWhere(
                                            (id) => _eq(id, d.address));
                                        gyroSelected.removeWhere(
                                            (id) => _eq(id, d.address));
                                      }
                                    });
                                  },
                                  title: Text(d.name),
                                  subtitle: Text(
                                    '${d.address}'
                                    '${d.supportGyro ? ' · 支持陀螺仪' : ''}'
                                    '${d.isConnecting ? ' · 已连接' : ''}',
                                  ),
                                  secondary: d.supportGyro && checked
                                      ? FilterChip(
                                          label: const Text('陀螺仪'),
                                          selected: gyro,
                                          onSelected: (v) {
                                            setModal(() {
                                              if (v) {
                                                gyroSelected.add(d.address);
                                              } else {
                                                gyroSelected.removeWhere(
                                                    (id) =>
                                                        _eq(id, d.address));
                                              }
                                            });
                                          },
                                        )
                                      : null,
                                );
                              },
                            ),
                    ),
                    if (selected.length >= 2)
                      const Padding(
                        padding: EdgeInsets.only(bottom: 8),
                        child: Text(
                          '提示：同时多台蓝牙采集时链路可能不够稳定，请尽量靠近设备。',
                          style: TextStyle(
                              color: Colors.orange, fontSize: 12),
                        ),
                      ),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: const Text('取消'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.primaryBlue,
                            ),
                            onPressed: () async {
                              Navigator.pop(ctx);
                              await connect(
                                selected.toList(),
                                gyroIds: gyroSelected.toList(),
                              );
                            },
                            child: Text(
                              selected.isEmpty
                                  ? '清空目标'
                                  : '连接 ${selected.length} 台',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future scan() async {
    if (Platform.isAndroid) {
      final locationStatus = await RequestPermission(context, {
        'name': '定位',
        'commonPermission': Permission.location,
      }).request();
      final bluetoothStatus = await RequestPermission(context, {
        'name': '蓝牙',
        'iosPermission': Permission.bluetooth,
        'androidPermissionGroup': [
          Permission.bluetoothScan,
          Permission.bluetoothConnect,
          Permission.bluetoothAdvertise
        ],
      }).request();
      if (!bluetoothStatus || !locationStatus) return;
      if (!await EPStudioSdkFlutter.instance.blueIsOpen()) {
        EasyLoading.showError('请开启蓝牙');
        return;
      }
      await globalState.startScanDevices();
    } else if (Platform.isIOS) {
      final bluetoothStatus = await RequestPermission(context, {
        'name': '蓝牙',
        'iosPermission': Permission.bluetooth,
        'androidPermissionGroup': [
          Permission.bluetoothScan,
          Permission.bluetoothConnect,
          Permission.bluetoothAdvertise
        ],
      }).request();
      if (!bluetoothStatus) return;
      if (!await EPStudioSdkFlutter.instance.blueIsOpen()) {
        EasyLoading.showError('请开启蓝牙');
        return;
      }
      await globalState.startScanDevices();
    }
  }

  bool _isDeviceConnected(String id) {
    return globalState.devicesList
        .any((d) => _eq(d.address, id) && d.isConnecting);
  }

  /// 真正可用：BLE 已连且采集已开（示波器 / 连接卡片都依赖这个组合）。
  bool _isDeviceLive(String id) {
    return globalState.devicesList.any(
      (d) => _eq(d.address, id) && d.isConnecting && d.isCollecting,
    );
  }

  Future<bool> _waitUntil(
    bool Function() pred, {
    Duration timeout = const Duration(seconds: 10),
  }) async {
    final deadline = DateTime.now().add(timeout);
    while (DateTime.now().isBefore(deadline)) {
      if (pred()) return true;
      await Future.delayed(const Duration(milliseconds: 250));
    }
    return pred();
  }

  Future<void> _forceDisconnect(String id) async {
    try {
      await EPStudioSdkFlutter.instance.disconnect([id]);
    } catch (_) {}
    // 等 DEVICE 消息把 isConnecting 假状态清掉
    await Future.delayed(const Duration(milliseconds: 600));
  }

  Future<void> _stopScanQuietly() async {
    try {
      if (GlobalStates.instance.isScanning) {
        await EPStudioSdkFlutter.instance.stopScan();
      }
    } catch (_) {}
  }

  Future<bool> _connectOne(String id, {required int attempt}) async {
    // 已真正在采：跳过
    if (_isDeviceLive(id)) return true;

    // 阻抗检测中：SDK 会临时 stopCollect，绝不能当假连接强拆
    if (_isLeadOffBusy(id) || LeadOffSession.isActive) {
      debugPrint('跳过重连：$id 正在阻抗检测');
      return true;
    }

    // 半死/假连接：UI 显示已连但未采集（长断连后常见），必须先清掉再重连
    if (_isDeviceConnected(id)) {
      debugPrint('检测到假连接/半连接 $id，先强制断开再重连');
      await _forceDisconnect(id);
    }

    final results = await EPStudioSdkFlutter.instance.connect([id]);
    final ok = results.isNotEmpty && results.first == true;
    if (!ok) {
      throw Exception('SDK 返回连接失败 (attempt $attempt)');
    }

    final linked = await _waitUntil(() => _isDeviceConnected(id),
        timeout: const Duration(seconds: 8));
    if (!linked) {
      await _forceDisconnect(id);
      throw Exception('连接后状态未就绪 (attempt $attempt)');
    }

    await EPStudioSdkFlutter.instance.enableDevice(id, 'collect', true);

    final live = await _waitUntil(() => _isDeviceLive(id),
        timeout: const Duration(seconds: 8));
    if (!live) {
      // enableDevice 在缓存为空时会静默 return，造成“连上了但示波没有”
      await _forceDisconnect(id);
      throw Exception('采集未开启，判定为假连接 (attempt $attempt)');
    }
    return true;
  }

  Future connect(
    List<String> deviceIds, {
    List<String> gyroIds = const [],
    bool silent = false,
  }) async {
    if (_connecting) {
      if (!silent) EasyLoading.showToast('正在连接中，请稍候');
      return;
    }
    _connecting = true;

    if (!silent) EasyLoading.show(status: '连接设备…');
    try {
      if (deviceIds.isEmpty) {
        _stopWatchdog();
        await operationCtl.autoConnectStop();
        _savedIds = [];
        _gyroIds = [];
        await DeviceSessionPrefs.save(deviceIds: [], gyroDeviceIds: []);
        if (!silent) EasyLoading.showToast('已清空连接目标');
        return;
      }

      // 手动建连前：停扫描 + 停 autoConnect，避免和 BLE 建连抢资源。
      await _stopScanQuietly();
      try {
        await operationCtl.autoConnectStop();
      } catch (_) {}
      await Future.delayed(const Duration(milliseconds: 300));

      final connectedOk = <String>[];
      final errors = <String>[];

      for (var i = 0; i < deviceIds.length; i++) {
        final id = deviceIds[i];
        if (!silent) {
          EasyLoading.show(
              status: '连接设备 ${i + 1}/${deviceIds.length}…');
        }

        var success = false;
        Object? lastError;
        for (var attempt = 1; attempt <= 2; attempt++) {
          try {
            await _connectOne(id, attempt: attempt);
            success = true;
            break;
          } catch (e) {
            lastError = e;
            debugPrint('connect $id attempt $attempt failed: $e');
            await Future.delayed(Duration(milliseconds: 500 * attempt));
          }
        }

        if (success) {
          connectedOk.add(id);
        } else {
          errors.add(
              '${id.length > 8 ? '${id.substring(0, 8)}…' : id}: $lastError');
        }

        if (i < deviceIds.length - 1) {
          await Future.delayed(const Duration(milliseconds: 700));
        }
      }

      for (final id in gyroIds) {
        if (!connectedOk.any((c) => _eq(c, id))) continue;
        try {
          await EPStudioSdkFlutter.instance.enableDevice(id, 'gyro', true);
        } catch (_) {}
      }

      // 最终复核：toast 前再确认仍是「已连 + 采集中」，避免假成功
      await Future.delayed(const Duration(milliseconds: 400));
      connectedOk.removeWhere((id) => !_isDeviceLive(id));

      _savedIds = List<String>.from(connectedOk);
      _gyroIds = gyroIds
          .where((g) => connectedOk.any((c) => _eq(c, g)))
          .toList();
      await DeviceSessionPrefs.save(
          deviceIds: _savedIds, gyroDeviceIds: _gyroIds);

      // 不用 autoConnectStart（会周期性扫描导致双设备掉线）
      // 改用 watchdog：仅在确认掉线时重连
      if (_savedIds.isNotEmpty) {
        _startWatchdog();
      } else {
        _stopWatchdog();
      }

      if (!silent) {
        if (connectedOk.isEmpty) {
          EasyLoading.showToast('未连上设备，请靠近后重试');
        } else if (errors.isNotEmpty ||
            connectedOk.length < deviceIds.length) {
          EasyLoading.showToast(
              '已连接 ${connectedOk.length}/${deviceIds.length} 台，部分失败请重试');
        } else {
          EasyLoading.showToast('已连接 ${connectedOk.length} 台设备');
        }
      }
    } catch (e) {
      EasyLoading.showToast('连接失败: $e');
    } finally {
      _connecting = false;
      if (EasyLoading.isShow) EasyLoading.dismiss();
      if (mounted) setState(() {});
    }
  }

  Future disconnectAll() async {
    _stopWatchdog();
    try {
      await operationCtl.autoConnectStop();
    } catch (_) {}

    final ids = <String>{
      ..._savedIds,
      ...globalState.devicesList
          .where((d) => d.isConnecting)
          .map((d) => d.address),
    };
    for (final id in ids) {
      try {
        await EPStudioSdkFlutter.instance.disconnect([id]);
      } catch (_) {}
    }
    _savedIds = [];
    _gyroIds = [];
    await DeviceSessionPrefs.save(deviceIds: [], gyroDeviceIds: []);
    if (mounted) setState(() {});
  }
}
