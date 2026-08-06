import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:epstudio_sdk_flutter/epstudio_sdk_flutter.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';

import '../main.dart' show MockDataEvent, MockMsgEvent, Patient;

bool _eqDeviceId(String a, String b) {
  return a.toUpperCase().replaceAll('-', ':') ==
      b.toUpperCase().replaceAll('-', ':');
}

class GlobalState with ChangeNotifier {
  static final GlobalState _instance = GlobalState._();
  GlobalState._();
  static GlobalState getInstance() => _instance;

  //当前选中的患者
  Patient? _currentPatient;
  Patient? get currentPatient => _currentPatient;
  set currentPatient(Patient? patient) {
    _currentPatient = patient;
    notifyListeners();
  }

  // ================= Mock Mode 状态管理 =================
  bool _isMockMode = false;
  bool get isMockMode => _isMockMode;

  /// Mock 模式下检查设备是否已连接
  bool isMockDeviceConnected(String deviceId) {
    return _isMockMode && deviceId == _mockDeviceId;
  }

  /// 范式/任务是否允许用脑电：需 **已连接且采集已开**（与 epstudio_front `collectingDevices` 语义一致）
  bool isDeviceConnected(String deviceId) {
    if (_isMockMode && deviceId == _mockDeviceId) {
      return true;
    }
    for (final d in _devicesList) {
      if (_eqDeviceId(d.address, deviceId) &&
          d.isConnecting &&
          d.isCollecting) {
        return true;
      }
    }
    return false;
  }

  // Mock 数据流控制器
  StreamController<dynamic>? _mockDataStreamController;
  StreamController<dynamic>? _mockMsgStreamController;
  Timer? _mockDataTimer;
  int _mockPackageNumber = 0;
  static const String _mockDeviceId = "00:11:22:33:44:55";
  static const String _mockDeviceName = "Mock_EEG_Band";

  /// 初始化 Mock Mode 状态（从本地存储加载）
  Future<void> initMockMode() async {
    // final prefs = await SharedPreferences.getInstance();
    // _isMockMode = prefs.getBool('is_mock_mode') ?? false;
    // notifyListeners();
  }

  /// 切换 Mock Mode 状态
  Future<void> toggleMockMode(bool value) async {
    // if (_isMockMode == value) return;
    //
    // _isMockMode = value;
    // final prefs = await SharedPreferences.getInstance();
    // await prefs.setBool('is_mock_mode', value);
    //
    // if (value) {
    //   // 开启 Mock Mode：启动虚拟设备
    //   await _startMockDevice();
    // } else {
    //   // 关闭 Mock Mode：停止虚拟设备
    //   await _stopMockDevice();
    // }
    //
    // notifyListeners();
  }

  /// 启动 Mock 虚拟设备
  Future<void> _startMockDevice() async {
    // 停止之前的 Mock 流
    await _stopMockDevice();

    // 创建 Mock 控制器
    _mockDataStreamController = StreamController<dynamic>.broadcast();
    _mockMsgStreamController = StreamController<dynamic>.broadcast();

    // 发送全局信息更新
    _globalInfo = GlobalInfo(true, false, ApplicationScene.WORKSTATION);

    // 自动保存 Mock 设备 ID（这样认知任务页面可以正常检查设备）
    await saveGameParams('common_params_deviceId', {'deviceId': _mockDeviceId});

    // 启动数据生成定时器（250Hz 采样率 = 每 4ms 一个样本，但按包发送）
    // 每 40ms 发送一个包含 10 个点的包（模拟 250Hz）
    _mockPackageNumber = 0;
    _mockDataTimer = Timer.periodic(const Duration(milliseconds: 40), (timer) {
      _generateMockData();
    });

    notifyListeners();
  }

  /// 停止 Mock 虚拟设备
  Future<void> _stopMockDevice() async {
    _mockDataTimer?.cancel();
    _mockDataTimer = null;

    await _mockDataStreamController?.close();
    _mockDataStreamController = null;

    await _mockMsgStreamController?.close();
    _mockMsgStreamController = null;

    _mockPackageNumber = 0;

    // 清空设备列表
    _devicesList = [];
    _globalInfo = GlobalInfo(false, false, ApplicationScene.WORKSTATION);

    notifyListeners();
  }

  /// 生成 Mock 脑电数据
  void _generateMockData() {
    if (_mockDataStreamController?.isClosed ?? true) return;

    final now = DateTime.now();
    final timestamp = now.millisecondsSinceEpoch;
    final timestampMicro = now.microsecondsSinceEpoch;

    // 生成模拟数据：5 个通道，每包 10 个点
    final Map<int, List<double>> data = {};
    const channelCount = 5;
    const pointsPerPackage = 10;

    for (int ch = 0; ch < channelCount; ch++) {
      data[ch] = [];
      for (int i = 0; i < pointsPerPackage; i++) {
        // 生成正弦波 + 随机噪声（模拟真实脑电信号）
        final time = (_mockPackageNumber * pointsPerPackage + i) / 250.0; // 时间（秒）
        final freq = 10.0 + ch * 2; // 不同通道不同频率
        final amplitude = 100.0; // 幅值（微伏）
        final noise = (Random().nextDouble() - 0.5) * 20; // 随机噪声
        final value = amplitude * sin(2 * pi * freq * time) + noise;
        data[ch]!.add(value);
      }
    }

    // 生成时间点列表
    final times = List<int>.generate(pointsPerPackage, (i) {
      return timestamp + (i * 4); // 每 4ms 一个点
    });

    final epData = EPData(
      _mockDeviceId,
      timestamp,
      data,
      timestampMicro,
      timestampFirst: times.first,
      packageNumber: _mockPackageNumber,
      packageNumbers: [_mockPackageNumber],
      times: times,
      samplingRate: 250.0,
      timesDetail: times,
    );

    _mockPackageNumber++;

    // 发送数据事件
    _mockDataStreamController?.add(MockDataEvent(
      dataType: DataType.EP,
      data: [epData],
    ));
  }

  /// 获取 Mock 数据流（如果启用了 Mock Mode）
  Stream<dynamic>? get mockDataStream => _mockDataStreamController?.stream;

  /// 获取 Mock 消息流（如果启用了 Mock Mode）
  Stream<dynamic>? get mockMsgStream => _mockMsgStreamController?.stream;

  //设备信息
  List<DeviceInfo> _devicesList = [];
  List<DeviceInfo> get devicesList => _devicesList;

  /// 已连接且采集中的设备 MAC（与 epstudio_front 一致，供范式与波形缓冲裁剪）
  List<String> _collectingDevices = [];
  List<String> get collectingDevices => List.unmodifiable(_collectingDevices);

  //更新设备列表数据
  void updateDevicesList(List<DeviceInfo> data) async {
    final List<String> ids = [];
    for (final item in data) {
      if (item.isConnecting && item.isCollecting) {
        ids.add(item.address);
      }
    }
    _devicesList = data;
    _collectingDevices = ids;
    _dataList = _dataList
        .where(
          (ep) => ids.any((id) => _eqDeviceId(id, ep.deviceId)),
        )
        .toList();
    notifyListeners();
  }

  // ================= 波形数据缓冲 =================

  List<EPData> _dataList = [];
  List<EPData> get dataList => _dataList;

  // 波形通道
  String? _visibleChannel;
  String? get visibleChannel => _visibleChannel;

  // 波形窗口宽度（秒）：缓冲点数 = samplingRate × samplingRateScale
  double _samplingRateScale = 2.0;
  double get samplingRateScale => _samplingRateScale;

  final List<double> viewVoltRage = [2.0, 5.0, 10.0, 30.0, 60.0];

  final Map<int, String> timeYList = {
    10: '±10 μV',
    50: '±50 μV',
    100: '±100 μV',
    500: '±500 μV',
    1000: '±1 mV',
    2000: '±2 mV',
    5000: '±5 mV',
    10000: '±10 mV',
  };

  // Y轴幅值范围(μV)
  int _timeYValue = 10000;
  int get timeYValue => _timeYValue;

  void updateVisibleChannel(String value) {
    _visibleChannel = value;
    _dataList.clear();
    notifyListeners();
  }

  void updateSamplingRateScale(double value) {
    _samplingRateScale = value;
    _dataList.clear();
    notifyListeners();
  }

  void updateTimeYValue(int value) {
    _timeYValue = value;
    _dataList.clear();
    notifyListeners();
  }

  void updateDataList(List<EPData> data) {
    _dataList = _mergeDataList(_dataList, data);
    notifyListeners();
  }

  List<EPData> _mergeDataList(List<EPData> prev, List<EPData> next) {
    List<EPData> result = [...prev];
    for (EPData item in next) {
      DeviceInfo? deviceInfo;
      for (final d in _devicesList) {
        if (_eqDeviceId(d.address, item.deviceId)) {
          deviceInfo = d;
          break;
        }
      }

      int samplingRate = deviceInfo?.samplingRate ??
          (item.samplingRate?.toInt() ?? 250);
      int maxLength = (samplingRate * _samplingRateScale).toInt();

      int idx = result.indexWhere((e) => _eqDeviceId(e.deviceId, item.deviceId));
      if (idx == -1) {
        result.add(item);
        continue;
      }

      EPData itemPrev = result[idx];
      Set<int> allChannels = {...itemPrev.data.keys, ...item.data.keys};
      Map<int, List<double>> merged = {};
      for (int ch in allChannels) {
        List<double> channelData = [
          ...(itemPrev.data[ch] ?? []),
          ...(item.data[ch] ?? []),
        ];
        if (channelData.length > maxLength) {
          channelData = channelData.sublist(channelData.length - maxLength);
        }
        merged[ch] = channelData;
      }
      result[idx].data = merged;
    }
    return result;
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
        // debugPrint('加载游戏参数成功: $gameName = $jsonString');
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

  // ================= Mock 数据上云标签方法 =================

  /// 获取数据上云时的 Mock 标签
  /// 当 Mock Mode 启用时，返回 "[Mock_Debug]" 标签，否则返回空字符串
  String getMockTagForCloudUpload() {
    return _isMockMode ? "[Mock_Debug]" : "";
  }

  /// 为数据上云的记录添加 Mock 标签（如果启用了 Mock Mode）
  /// [originalData] 原始数据对象（需要包含 remark 或 metaData 字段）
  /// 返回添加了 Mock 标签的数据对象
  Map<String, dynamic> addMockTagToRecord(Map<String, dynamic> originalData) {
    if (!_isMockMode) return originalData;

    final mockTag = "[Mock_Debug]";
    final updatedData = Map<String, dynamic>.from(originalData);

    // 优先添加到 remark 字段
    if (updatedData.containsKey('remark')) {
      final existingRemark = updatedData['remark']?.toString() ?? '';
      updatedData['remark'] = existingRemark.isEmpty
          ? mockTag
          : '$existingRemark $mockTag';
    } else {
      updatedData['remark'] = mockTag;
    }

    return updatedData;
  }

  //记录当前录制ID
  String? _recordId;
  String? get recordId => _recordId;
  void setRecordId(String? id) {
    _recordId = id;
    notifyListeners();
  }
}
