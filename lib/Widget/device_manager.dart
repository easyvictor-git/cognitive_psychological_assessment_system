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

OperationCtl operationCtl = EPStudioCtl.instance.operationCtl;
SceneName sceneName = SceneName.GENERAL;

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

    bool isCollected = globalState.devicesList.any((element) => element.isCollecting);
    if (!isCollected) {
      operationCtl.autoConnectStart([], sceneName);

      initCommonParams();
    }

    _controller = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat();

    _animation = Tween<double>(begin: 0, end: 1).animate(_controller);
  }

  @override
  void dispose() {
    operationCtl.autoConnectStop();
    _controller.dispose();
    _connectionTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {

    List <DeviceInfo> deviceList = context.select((GlobalState globalState) => globalState.devicesList);
    GlobalInfo globalInfo = context.select((GlobalState globalState) => globalState.globalInfo);

    DeviceInfo? deviceInfo;
    if (deviceList.isNotEmpty) {
      deviceInfo = deviceList.where((element) => element.isConnecting).firstOrNull;
    }

    bool isScanning = GlobalStates.instance.isScanning;
    if (_controller.isAnimating && !isScanning) {
      _controller.stop();
    } else if (!_controller.isAnimating && isScanning) {
      _controller.repeat();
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
              child: Icon((deviceInfo != null && deviceInfo.isConnecting) ? Icons.bluetooth_connected : Icons.bluetooth_disabled, color: (deviceInfo != null && deviceInfo.isConnecting) ? Colors.lightBlueAccent : Colors.grey),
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
                  disconnect();
                } else {
                  // Map params = await initCommonParamsDeviceId();
                  // if (params["deviceId"] != '') {
                  //   connect([params["deviceId"]]);
                  // }
                  initDialog(deviceInfo?.address);
                }
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(border: Border.all(color: Colors.white24), borderRadius: BorderRadius.circular(20)),
                child: Text(deviceInfo != null && deviceInfo.isConnecting ? "DISCONNECTED" : "CONNECTED", style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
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
      // devices: globalState.devicesList,
      address: address,
      onPressed: (String addressId) async {
        connect([addressId]);
        // if (globalState.globalInfo.isScanning) {
        //   await globalState.stopScan();
        // }
        //
        // if (addressId.isNotEmpty) {
        //   if ((globalState.devicesList.any((element) => element.address == addressId))) {
        //     if (address == addressId) { //选择相同设备，未连接，则连接
        //       DeviceInfo deviceInfo = globalState.devicesList.where((element) => element.address == addressId).first;
        //       if (!deviceInfo.isConnecting) {
        //         List<String> connectDevices = [deviceInfo.address];
        //         connect(connectDevices);
        //       }
        //     } else {
        //       //选择不同设备，断开之前的设备，在连接
        //       if (address != null) {
        //         DeviceInfo deviceInfoBefore = globalState.devicesList.where((element) => element.address == address).first;
        //         if (deviceInfoBefore.isConnecting) {
        //           await disconnect([deviceInfoBefore.address]);
        //         }
        //       }
        //
        //       DeviceInfo deviceInfoNext = globalState.devicesList.where((element) => element.address == addressId).first;
        //       saveDeviceId(deviceInfoNext.address);
        //       if (!deviceInfoNext.isConnecting) {
        //         connect([deviceInfoNext.address]);
        //       }
        //     }
        //   }
        // }
      },
    );
  }

  Future<void> showDeviceSelectionDialog({
    required BuildContext context,
    // required List<DeviceInfo> devices,
    String? address,
    ShowDeviceSelectionDialogCallback? onPressed,
    VoidCallback? onCancel,
  }) {
    List<DeviceInfo> devices = [];
    Timer? lateUpdateDevicesTimer;

    return showCupertinoModalPopup(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          List<DeviceInfo> devicesList = context.select((GlobalState globalState) => globalState.devicesList);

          if (!GlobalStates.instance.isScanning || (devices.isEmpty && devicesList.isNotEmpty)) {
            devices = devicesList;
          }

          lateUpdateDevicesTimer?.cancel();
          lateUpdateDevicesTimer = Timer(const Duration(milliseconds: 500), () {
            if (!GlobalStates.instance.isScanning) {
              devices = devicesList;
            }
          });

          return CupertinoActionSheet(
            title: const Text('选择设备', style: TextStyle(fontSize: 16)),
            message: SizedBox(
              height: devices.length > 6 ? 300 : devices.length * 50,
              child: ListView.builder(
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
                        Expanded(
                          child: Center(child: Text(device.name)),
                        ),
                        Container(
                          width: 25,
                          height: 25,
                          decoration: BoxDecoration(
                            color: (address != null && address == device.address)
                                ? AppColors.primaryBlue
                                : Colors.white,
                            borderRadius: BorderRadius.circular(12.5),
                            border: Border.all(color: AppColors.primaryBlue, width: 2),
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
          );
        },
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

  Future connect(List<String> deviceIds) async {
    List<AutoConnectDevice> devices = deviceIds.map((item) {
      return AutoConnectDevice(deviceId: item);
    }).toList();
    await operationCtl.autoConnectStart(devices, sceneName);

    saveDeviceId(deviceIds.isNotEmpty ? deviceIds.first : '');
  }

  Future disconnect() async {
    await operationCtl.autoConnectStart([], sceneName);
    saveDeviceId('');
  }

  //初始化存储设备ID
  Future<void> initCommonParams() async {
    final defaultParams = {
      'deviceId': "",
    };
    final params = await globalState.loadGameParams('common_params_deviceId', defaultParams);
    if (params['deviceId'] != '') {//存储设备
      connect([params['deviceId']]);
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
