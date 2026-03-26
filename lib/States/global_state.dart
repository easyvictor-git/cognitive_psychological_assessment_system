import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:epstudio_sdk_flutter/epstudio_sdk_flutter.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';

import '../main.dart';

class GlobalState with ChangeNotifier {
  static final GlobalState _instance = GlobalState._();
  GlobalState._();
  static GlobalState getInstance() => _instance;

  //设备信息
  List<DeviceInfo> _devicesList = [];
  List<DeviceInfo> get devicesList => _devicesList;
  //更新设备列表数据
  void updateDevicesList(List<DeviceInfo> data) async {
    _devicesList = data;
    notifyListeners();
  }

  //扫描时间
  int scanTime = 3000;
  bool _isScanning = false;
  bool get isScanning => _isScanning;

  //开始扫描
  Future startScanDevices() async {
    if (_isScanning) return;
    await EPStudioSdkFlutter.instance.startScan(timeout: 3);
    _isScanning = true;
    Future.delayed(Duration(milliseconds: scanTime), () {
      stopScan();
    });
    notifyListeners();
  }

  //结束扫描
  Future<void> stopScan() async {
    await EPStudioSdkFlutter.instance.stopScan();
    _isScanning = false;
    notifyListeners();
  }

  //连接
  Future connect(List<String> deviceIds, GlobalState globalState) async {
    var result = await EPStudioSdkFlutter.instance.connect(deviceIds);//连接设备
    if (result != null) {
      print("connect : ${result}");
      Future.delayed(const Duration(milliseconds: 50), () async {
        if (globalState.devicesList.isNotEmpty) {
          for(var deviceInfo in globalState.devicesList) {
            if (deviceInfo.address == deviceIds.first && deviceInfo.supportCollect && deviceInfo.isConnecting) {
              await EPStudioSdkFlutter.instance.startCollect(deviceIds);
              print("开启采集成功");
            }

            if (deviceInfo.address == deviceIds.first && deviceInfo.supportGyro && deviceInfo.isConnecting) {
              await EPStudioSdkFlutter.instance.startGyroscope(deviceIds.first);
              print("开启陀螺仪");
            }
          }
        }
      });
    }
  }

  Future disconnect(List<String> deviceIds) async {
    var result = await EPStudioSdkFlutter.instance.disconnect(deviceIds);
    if (result != null ) {
      print("disconnect : ${result}");
    }
  }

  //系统设置进入或评估中心进入
  bool _fromSetting = true;
  bool get fromSetting => _fromSetting;
  updateFromSetting(bool value) {
    _fromSetting = value;
    notifyListeners();
  }

  //全局信息
  GlobalInfo _globalInfo = GlobalInfo(false, false, ApplicationScene.WORKSTATION);
  GlobalInfo get globalInfo => _globalInfo;
  set updateGlobalInfo(GlobalInfo globalInfo) {
    _globalInfo = globalInfo;
    print("_globalInfo : ${_globalInfo.toJSON()}");
    notifyListeners();
  }

  // ================= 通用的游戏参数存储方法 =================

  /// 保存游戏参数到 SharedPreferences
  /// [gameName] 游戏名称（作为 key，如 'stroop', 'dotprobe'）
  /// [params] 参数字典，key 为参数名，value 为参数值
  Future<void> saveGameParams(String gameName, Map<String, dynamic> params) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = jsonEncode(params);
      await prefs.setString(gameName, jsonString);
      debugPrint('保存游戏参数成功: $gameName = $jsonString');
      // 通知监听器参数已变化
      notifyListeners();
    } catch (e) {
      debugPrint('保存游戏参数失败: $e');
    }
  }

  /// 从 SharedPreferences 加载游戏参数
  /// [gameName] 游戏名称（作为 key）
  /// [defaultParams] 默认参数字典，如果本地没有数据则使用此默认值
  /// 返回参数字典
  Future<Map<String, dynamic>> loadGameParams(String gameName, Map<String, dynamic> defaultParams) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = prefs.getString(gameName);
      if (jsonString != null && jsonString.isNotEmpty) {
        final params = jsonDecode(jsonString) as Map<String, dynamic>;
        debugPrint('加载游戏参数成功: $gameName = $jsonString');
        return params;
      } else {
        return defaultParams;
      }
    } catch (e) {
      debugPrint('加载游戏参数失败，使用默认值: $e');
      return defaultParams;
    }
  }

  /// 获取全局通用配置参数
  Future<Map<String, dynamic>> getGlobalParams() async {
    final defaultParams = {
      'exportReport': true,
      'maxGameTimeSec': 100,
      'maxGameTrials': 37,
      'enableAutoProgression': true,
      'showInstructions': true,
    };
    return await loadGameParams('common_params', defaultParams);
  }

  Future<bool> initParams() async {
    final defaultParams = {
      'exportReport': true,
      'maxGameTimeSec': 100,
      'maxGameTrials': 37,
      'enableAutoProgression': true,
      'showInstructions': true,
    };

    final params = await loadGameParams('common_params', defaultParams);
    bool exportReport = params['exportReport'] as bool? ?? true;
    return exportReport;
  }
}