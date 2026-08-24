import 'dart:async';
import 'dart:io';

import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:epstudio_sdk_flutter/epstudio_sdk_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';

import '../Common/Utils/device_session_prefs.dart';
import '../Common/Utils/request_permission.dart';
import '../States/global_state.dart';
import '../main.dart' show AppColors;

final GlobalState globalState = GlobalState.getInstance();
OperationCtl operationCtl = EPStudioCtl.instance.operationCtl;
SceneName sceneName = SceneName.GENERAL;

/// 多设备蓝牙管理：可同时连接多台并分别开关电信号采集 / 陀螺仪。
///
/// 连接必须走 [autoConnectStart] 的「替换目标列表」语义：
/// 不要先传入空列表，否则 SDK 会把已连接设备当成未授权并立即断开。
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
    final prefs = await DeviceSessionPrefs.load();
    _savedIds = List<String>.from(prefs['deviceIds'] as List);
    _gyroIds = List<String>.from(prefs['gyroDeviceIds'] as List);
    final anyConnecting =
        globalState.devicesList.any((e) => e.isConnecting);
    if (!anyConnecting && _savedIds.isNotEmpty) {
      await connect(_savedIds, gyroIds: _gyroIds, silent: true);
    }
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    operationCtl.autoConnectStop();
    _controller.dispose();
    super.dispose();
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

  Future connect(
    List<String> deviceIds, {
    List<String> gyroIds = const [],
    bool silent = false,
  }) async {
    if (!silent) EasyLoading.show(status: '连接设备…');
    try {
      if (deviceIds.isEmpty) {
        _savedIds = [];
        _gyroIds = [];
        await DeviceSessionPrefs.save(deviceIds: [], gyroDeviceIds: []);
        if (!silent) EasyLoading.showToast('已清空连接目标');
        return;
      }

      final errors = <String>[];
      for (final id in deviceIds) {
        try {
          await EPStudioSdkFlutter.instance.connect([id]);
          await EPStudioSdkFlutter.instance.enableDevice(id, 'collect', true);
        } catch (e) {
          errors.add('$id: $e');
        }
      }

      for (final id in gyroIds) {
        try {
          await EPStudioSdkFlutter.instance.enableDevice(id, 'gyro', true);
        } catch (_) {}
      }

      // 把刚连上的设备注册为 autoConnect 的保持目标（防止被 autoConnectDisconnect 踢出）
      try {
        final targets =
            deviceIds.map((id) => AutoConnectDevice(deviceId: id)).toList();
        await operationCtl.autoConnectStart(targets, sceneName);
      } catch (_) {}

      _savedIds = List<String>.from(deviceIds);
      _gyroIds = List<String>.from(gyroIds);
      await DeviceSessionPrefs.save(
          deviceIds: _savedIds, gyroDeviceIds: _gyroIds);

      if (!silent) {
        if (errors.isNotEmpty) {
          EasyLoading.showToast(
              '${errors.length} 台连接失败，请靠近后重试');
        } else {
          EasyLoading.showToast(
              '已连接 ${deviceIds.length} 台设备');
        }
      }
    } catch (e) {
      EasyLoading.showToast('连接失败: $e');
    } finally {
      if (EasyLoading.isShow) EasyLoading.dismiss();
      if (mounted) setState(() {});
    }
  }

  Future disconnectAll() async {
    final ids = List<String>.from(_savedIds);
    for (final id in ids) {
      try {
        await EPStudioSdkFlutter.instance.disconnect([id]);
      } catch (_) {}
    }
    try {
      await operationCtl.autoConnectStart([], sceneName);
    } catch (_) {}
    _savedIds = [];
    _gyroIds = [];
    await DeviceSessionPrefs.save(deviceIds: [], gyroDeviceIds: []);
    if (mounted) setState(() {});
  }
}
