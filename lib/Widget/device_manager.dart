import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:epstudio_sdk_flutter/epstudio_sdk_flutter.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';

import '../Common/Utils/request_permission.dart';
import '../States/global_state.dart';
import 'dart:io';
import 'dart:async';

import '../main.dart';

final GlobalState globalState = GlobalState.getInstance();

/// 与 GlobalState / SDK 中 MAC 格式一致（大小写、分隔符）
bool _eqAddr(String a, String b) {
  return a.toUpperCase().replaceAll('-', ':') ==
      b.toUpperCase().replaceAll('-', ':');
}

bool _addrInList(String address, List<String> ids) {
  return ids.any((id) => _eqAddr(id, address));
}

class DeviceManager extends StatefulWidget {
  const DeviceManager({super.key});

  @override
  State<DeviceManager> createState() => _DeviceManagerState();
}

class _DeviceManagerState extends State<DeviceManager> with SingleTickerProviderStateMixin {

  late AnimationController _controller;
  late Animation<double>  _animation;
  Timer? _connectionTimer;

  @override
  void initState() {
    // TODO: implement initState
    super.initState();

    initCommonParams();

    _controller = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat();

    _animation = Tween<double>(begin: 0, end: 1).animate(_controller);

    // 启动定时器，每五分钟检查一次设备连接状态
    startConnectionTimer();
  }

  @override
  void dispose() {
    _controller.dispose();
    _connectionTimer?.cancel();
    super.dispose();
  }

  void startConnectionTimer() {
    // 每5秒执行一次检查
    _connectionTimer = Timer.periodic(const Duration(seconds: 5), (timer) {
      checkAndConnectDevice();
    });
  }

  Future<void> checkAndConnectDevice() async {
    final deviceList = globalState.devicesList;
    final hasConnected =
        deviceList.any((e) => e.isConnecting && e.isCollecting);

    if (!hasConnected) {
      final Map params = await initCommonParamsDeviceId();
      final String saved = '${params['deviceId'] ?? ''}';
      if (saved.isNotEmpty) {
        connect([saved], globalState);
      }
    }
  }

  @override
  Widget build(BuildContext context) {

    List <DeviceInfo> deviceList = context.select((GlobalState globalState) => globalState.devicesList);
    GlobalInfo globalInfo = context.select((GlobalState globalState) => globalState.globalInfo);

    DeviceInfo? deviceInfo;
    if (deviceList.isNotEmpty) {
      deviceInfo = deviceList
          .where((e) => e.isConnecting && e.isCollecting)
          .firstOrNull;
      deviceInfo ??=
          deviceList.where((e) => e.isConnecting).firstOrNull;
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
            color: const Color(0xFF2D3748), // Dark gunmetal
            borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(color: const Color(0xFF2D3748).withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 5))]
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: Colors.white.withOpacity(0.1), shape: BoxShape.circle),
              child: Icon(
                  (deviceInfo != null &&
                          deviceInfo.isConnecting &&
                          deviceInfo.isCollecting)
                      ? Icons.bluetooth_connected
                      : Icons.bluetooth_disabled,
                  color: (deviceInfo != null &&
                          deviceInfo.isConnecting &&
                          deviceInfo.isCollecting)
                      ? Colors.lightBlueAccent
                      : Colors.grey),
            ),
            const SizedBox(width: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Muse EEG Headband (${(deviceInfo != null && deviceInfo.rssi != null) ? deviceInfo.name : ""})", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white)),
                const SizedBox(height: 4),
                Text("Signal: ${(deviceInfo != null && deviceInfo.rssi != null) ? deviceInfo.rssi : ""}${(deviceInfo != null && deviceInfo.rssi != null) ? "dBm" : ""} • Battery: ${(deviceInfo != null && deviceInfo.batteryLevel != null) ? deviceInfo.batteryLevel : ""}%", style: const TextStyle(color: Colors.greenAccent, fontSize: 12)),
              ],
            ),
            const Spacer(),
            (deviceInfo != null) ? Container() : GestureDetector(
              onTap: () {
                if (!globalInfo.isScanning) {
                  initCommonParams();
                }
              },
              child: RotationTransition(
                turns: _animation,
                child: const Icon(Icons.refresh, color: Colors.lightBlueAccent),
              ),
            ),
            const SizedBox(width: 4,),
            GestureDetector(
              onTap: () async {
                if (deviceInfo != null && deviceInfo.isConnecting) {
                  disconnect([deviceInfo.address]);
                } else {
                  Map params = await initCommonParamsDeviceId();
                  if (params["deviceId"] != '') {
                    connect([params["deviceId"]], globalState);
                  }
                }
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(border: Border.all(color: Colors.white24), borderRadius: BorderRadius.circular(20)),
                child: Text(
                    deviceInfo != null &&
                            deviceInfo.isConnecting &&
                            deviceInfo.isCollecting
                        ? "DISCONNECTED"
                        : "CONNECTED",
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold)),
              ),
            )
          ],
        ),
      ),
      onTap: () async {
        initDialog(deviceInfo?.address);
      },
    );
  }

  initDialog(String? address) async {
    await showDeviceSelectionDialog(
      context: context,
      devices: globalState.devicesList,
      address: address,
      onPressed: (String addressId) async {
        if (globalState.globalInfo.isScanning) {
          await globalState.stopScan();
        }

        if (addressId.isNotEmpty) {
          if (globalState.devicesList
              .any((element) => _eqAddr(element.address, addressId))) {
            if (address != null) {
              if (_eqAddr(address, addressId)) {
                final deviceInfo = globalState.devicesList
                    .firstWhere((e) => _eqAddr(e.address, addressId));
                if (!deviceInfo.isConnecting) {
                  connect([deviceInfo.address], globalState);
                }
              } else {
                final deviceInfoBefore = globalState.devicesList
                    .firstWhere((e) => _eqAddr(e.address, address));
                if (deviceInfoBefore.isConnecting) {
                  await disconnect([deviceInfoBefore.address]);
                }

                final deviceInfoNext = globalState.devicesList
                    .firstWhere((e) => _eqAddr(e.address, addressId));
                saveDeviceId(deviceInfoNext.address);
                if (!deviceInfoNext.isConnecting) {
                  connect([deviceInfoNext.address], globalState);
                }
              }
            } else {
              final deviceInfo = globalState.devicesList
                  .firstWhere((e) => _eqAddr(e.address, addressId));
              saveDeviceId(deviceInfo.address);
              connect([deviceInfo.address], globalState);
            }
          }
        }
      },
    );
  }

  Future<void> showDeviceSelectionDialog({
    required BuildContext context,
    required List<DeviceInfo> devices,
    String? address,
    ShowDeviceSelectionDialogCallback? onPressed,
    VoidCallback? onCancel,
  }) {
    return showCupertinoModalPopup(
      context: context,
      builder: (context) => CupertinoActionSheet(
        title: const Text('选择设备', style: TextStyle(fontSize: 16)),
        message: SizedBox(
          height: devices.length > 6 ? 300 : devices.length * 50, // 最大高度300，超出可滚动
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: devices.length,
            itemBuilder: (context, index) {
              final device = devices[index];
              return CupertinoActionSheetAction(
                onPressed: () {
                  Navigator.pop(context);
                  if (onPressed != null) onPressed(device.address);
                },
                child: Row(
                  children: [
                    Expanded(child: Center(
                      child: Text(device.name),
                    )),
                    Container(
                      width: 25,
                      height: 25,
                      decoration: BoxDecoration(
                          color: (address != null &&
                                  _eqAddr(address, device.address))
                              ? AppColors.primaryBlue
                              : Colors.white,
                          borderRadius: BorderRadius.circular(12.5), // 圆角
                          border: Border.all(color: AppColors.primaryBlue, width: 2)
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        cancelButton: CupertinoActionSheetAction(
          onPressed: () {
            Navigator.pop(context);
            if (onCancel != null) onCancel();
          },
          child: const Text('取消'),
        ),
      ),
    );
  }

  Future scan() async {
    if (Platform.isAndroid) {
      bool locationStatus = await RequestPermission(context, {
        'name': '定位',
        'commonPermission': Permission.location,
      }).request();
      bool bluetoothStatus = await RequestPermission(context, {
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
      globalState.startScanDevices();
    } else if (Platform.isIOS) {
      // globalState.updateScreenWidth(MediaQuery.of(context).size.width);
      bool bluetoothStatus = await RequestPermission(context, {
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
    } else {
      //不做操作
    }
  }

  /// 与 epstudio_front 一致：`connect` 后必须 `enableDevice(..., collect, true)`。
  /// `connectWithScene` 与 `msgStream` 存在时序，故对采集/陀螺仪做多次尝试；MAC 用规范化比较。
  Future connect(List<String> deviceIds, GlobalState globalState) async {
    await EPStudioCtl.instance.deviceCtl
        .setSceneDeviceListBinding(deviceIds, SceneName.EEG.name);
    final result =
        await EPStudioSdkFlutter.instance.connectWithScene(deviceIds);
    debugPrint('connectWithScene: $result');

    for (var attempt = 0; attempt < 15; attempt++) {
      await Future.delayed(Duration(milliseconds: 60 + attempt * 35));
      final list = globalState.devicesList;
      for (final deviceInfo in list) {
        if (!_addrInList(deviceInfo.address, deviceIds)) continue;
        if (!deviceInfo.isConnecting) continue;

        if (deviceInfo.supportCollect && !deviceInfo.isCollecting) {
          try {
            // 把所有通道全部激活，覆盖场景默认的部分通道配置。
            // setChannelStatus 已完成：① 更新内存缓存 ② 发 BLE 指令 ③ 更新 scene 配置，
            // 不需要再调 setDeviceConfigWithScene——后者内部会重新读 scene（EEG 场景=2通道）
            // 并再次调 setChannelStatus([1,2])，把五通道配置覆盖回两通道。
            final chs = deviceInfo.channels;
            if (chs != null && chs.isNotEmpty) {
              final allIds = chs
                  .map((c) => int.tryParse(c.id))
                  .whereType<int>()
                  .toList();
              if (allIds.isNotEmpty) {
                await EPStudioSdkFlutter.instance
                    .setChannelStatus(deviceInfo.address, allIds);
                debugPrint('setChannelStatus: $allIds');
                // 给设备足够时间处理新配置，再开启采集
                await Future.delayed(const Duration(milliseconds: 150));
              }
            }
            await EPStudioSdkFlutter.instance
                .enableDevice(deviceInfo.address, 'collect', true);
            debugPrint('enable collect: ${deviceInfo.address}');
          } catch (e, s) {
            debugPrint('enable collect error: $e $s');
          }
        }
        if (deviceInfo.supportGyro &&
            deviceInfo.enableGyro &&
            !deviceInfo.gyroIng) {
          try {
            await EPStudioSdkFlutter.instance
                .enableDevice(deviceInfo.address, 'gyro', true);
          } catch (e, s) {
            debugPrint('enable gyro error: $e $s');
          }
        }
      }

      final allOk = deviceIds.every(
        (id) => list.any(
          (d) =>
              _eqAddr(d.address, id) &&
              d.isConnecting &&
              d.isCollecting,
        ),
      );
      if (allOk) break;
    }
  }

  Future disconnect(List<String> deviceIds) async {
    var result = await EPStudioSdkFlutter.instance.disconnect(deviceIds);
    if (result != null ) {
      print("disconnect : ${result}");
    }
  }

  //初始化存储设备ID
  Future<void> initCommonParams() async {
    final defaultParams = {
      'deviceId': "",
    };
    final params = await globalState.loadGameParams('common_params_deviceId', defaultParams);
    if (params['deviceId'] != '') {//存储设备
      connect([params['deviceId']], globalState);
    } else {
      Future.wait([scan()]).then((result) {
        Future.delayed(Duration(milliseconds: globalState.scanTime + 50), () {
          initDialog(null);
        });
      });
    }
  }

  saveDeviceId(String address) {
    final defaultParams = {
      'deviceId': address,
    };
    globalState.saveGameParams('common_params_deviceId', defaultParams);
  }

  Future<Map> initCommonParamsDeviceId() async {
    final defaultParams = {
      'deviceId': "",
    };
    final params = await globalState.loadGameParams('common_params_deviceId', defaultParams);
    return params;
  }
}
