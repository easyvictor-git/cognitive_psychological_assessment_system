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

  List<DeviceInfo> _devicesList = [];
  List<DeviceInfo> get devicesList => _devicesList;
  //更新设备列表数据
  void updateDevicesList(List<DeviceInfo> data) async {
    _devicesList = data;
    // if (_devicesList.isNotEmpty) {
    //   for (var element in _devicesList) {
    //     DeviceInfo deviceInfo = element;
    //     print("deviceInfo : ${deviceInfo.toJSON()}");
    //   }
    // }
    // print("_devicesList : ${_devicesList}");
    notifyListeners();
  }

  int scanTime = 3000;
  bool _isScanning = false;
  bool get isScanning => _isScanning;

  //开始扫描
  void startScanDevices() async {
    if (_isScanning) return;

    await EPStudioSdkFlutter.instance.startScan(timeout: 3);
    _isScanning = true;
    // EasyLoading.show(
    //   status: '扫描中...',
    //   maskType: EasyLoadingMaskType.black,
    // );
    Future.delayed(Duration(milliseconds: scanTime), () {
      stopScan();
      // EasyLoading.dismiss();
    });

    notifyListeners();
  }

  //结束扫描
  Future<void> stopScan() async {
    await EPStudioSdkFlutter.instance.stopScan();
    _isScanning = false;
    notifyListeners();
  }

  //系统设置进入或评估中心进入
  bool _fromSetting = true;
  bool get fromSetting => _fromSetting;
  updateFromSetting(bool value) {
    _fromSetting = value;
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
      // EasyLoading.showToast("保存游戏参数成功");
      debugPrint('保存游戏参数成功: $gameName = $jsonString');
    } catch (e) {
      // EasyLoading.showToast("保存游戏参数失败");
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
        // debugPrint('未找到游戏参数，使用默认值: $gameName');
        // // 如果没有找到，保存默认值
        // await saveGameParams(gameName, defaultParams);
        return defaultParams;
      }
    } catch (e) {
      debugPrint('加载游戏参数失败，使用默认值: $e');
      return defaultParams;
    }
  }

  Patient? currentPatient;

  Future<bool> initParams() async {
    final defaultParams = {
      'exportReport': true,
      'maxGameTimeSec': 100,
      'maxGameTrials': 20,
      'enableAutoProgression': true,
      'showInstructions': true,
    };

    final params = await loadGameParams('common_params', defaultParams);
    bool exportReport = params['exportReport'] as bool? ?? true;
    return exportReport;
  }
}