import 'package:flutter/foundation.dart';
import 'package:epstudio_sdk_flutter/epstudio_sdk_flutter.dart';
import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';

import '../Pages/config.dart';

class ComboAssessmentManager extends ChangeNotifier {
  // 单例实例
  static final ComboAssessmentManager _instance = ComboAssessmentManager._internal();
  factory ComboAssessmentManager() => _instance;
  ComboAssessmentManager._internal();

  // 是否开启视频录制
  final bool _enableVideoRecord = false;

  // 当前是否在组合评估模式中
  bool _isInComboMode = false;

  // 当前是否正在录制
  bool _isRecording = false;

  // 当前进行到哪一项（索引）
  int _currentIndex = 0;

  // 总项数
  int _totalItems = 0;

  // 已完成的项索引列表
  List<int> _completedIndices = [];

  // 收集的结果数据
  List<ComboResult> _results = [];

  // 当前评估方案ID
  String? _currentProtocolId;

  // 当前评估方案名称
  String? _currentProtocolName;

  // Getters
  bool get enableVideoRecord => _enableVideoRecord;
  bool get isInComboMode => _isInComboMode;
  bool get isRecording => _isRecording;
  int get currentIndex => _currentIndex;
  int get totalItems => _totalItems;
  List<int> get completedIndices => _completedIndices;
  List<ComboResult> get results => _results;
  String? get currentProtocolId => _currentProtocolId;
  String? get currentProtocolName => _currentProtocolName;

  // 开始组合评估
    Future<void> startComboAssessment({
    required String protocolId,
    required String protocolName,
    required int totalItems,
    bool startRecord = true,
  }) async {
    _isInComboMode = true;
    _currentProtocolId = protocolId;
    _currentProtocolName = protocolName;
    _totalItems = totalItems;
    _currentIndex = 0;
    _completedIndices = [];
    _results = [];
    _isRecording = false; // 初始化为未录制状态

    if (startRecord) {
      await startRecording();
    }

    notifyListeners();
  }

  // 在静息阶段开始录制
  Future<void> startRecording() async {
    if (_isRecording) {
      print("已经在录制中，无需重复调用");
      return;
    }

    try {
      print("初始化摄像头...");
      if (_enableVideoRecord) {
        await OperationCtl.instance.initCamera(
          location: CameraLocation.front,
          resolution: Resolution.high,
        );
      }
      print("组合评估开始录制...");
      var res = await OperationCtl.instance.startRecord(
        ApplicationScene.WORKSTATION,
        // guineaPig: globalState.currentPatient?.id,
        isVideo: _enableVideoRecord,
      );

      if (res.result) {
        DataRecordCache? dataRecordCache = res.data;
        globalState.setRecordId(dataRecordCache?.id);
      }

      _isRecording = true;
      print("组合评估录制已开始");
    } catch (e) {
      print("组合评估开始录制失败: $e");
    }

    notifyListeners();
  }

  // 完成当前项
  void completeCurrentItem(ComboResult result) {
    if (!_completedIndices.contains(_currentIndex)) {
      _completedIndices.add(_currentIndex);
    }
    _results.add(result);

    // 如果不是最后一项，自动进入下一项
    if (_currentIndex < _totalItems - 1) {
      _currentIndex++;
    }

    notifyListeners();
  }

  // 手动设置当前索引（用于外部导航）
  void setCurrentIndex(int index) {
    if (index >= 0 && index < _totalItems) {
      _currentIndex = index;
      notifyListeners();
    }
  }

  // 检查某一项是否已完成
  bool isItemCompleted(int index) {
    return _completedIndices.contains(index);
  }

  // 检查某一项是否可访问（当前项或已完成项的下一项）
  bool isItemAccessible(int index) {
    if (index == 0) return true; // 第一项始终可访问
    return _completedIndices.contains(index - 1);
  }

  // 结束组合评估
  Future<void> endComboAssessment() async {
    // 只有在正在录制时才停止录制
    if (!_isRecording) {
      print("组合评估未开始录制，无需停止");
      _isInComboMode = false;
      notifyListeners();
      return;
    }

    // 停止录制
    try {
      print("组合评估停止录制...");
      EasyLoading.show(status: "数据停止记录");
      var stopResult = await OperationCtl.instance.stopRecordUntilComplete();

      print("stopRecord result: $stopResult");

      print('销毁摄像头...');
      if (_enableVideoRecord) {
        await OperationCtl.instance.disposeCamera();
      }

      // 强制关闭弹窗
      if (EasyLoading.isShow) {
        EasyLoading.dismiss();
      }

      // 等待dismiss完成
      await Future.delayed(const Duration(milliseconds: 50));

      _isRecording = false;
      print("组合评估录制已停止");
    } catch (e) {
      print("组合评估停止录制失败: $e");
      // 异常情况下也要确保弹窗关闭
      if (EasyLoading.isShow) {
        EasyLoading.dismiss();
      }
    }

    _isInComboMode = false;
    notifyListeners();
  }

  // 重置状态（用于退出组合评估）
  void reset() {
    _isInComboMode = false;
    _isRecording = false;
    _currentIndex = 0;
    _totalItems = 0;
    _completedIndices = [];
    _results = [];
    _currentProtocolId = null;
    _currentProtocolName = null;
    notifyListeners();
  }

  // 获取组合报告数据
  ComboReport generateReport() {
    return ComboReport(
      protocolId: _currentProtocolId ?? '',
      protocolName: _currentProtocolName ?? '',
      results: List.from(_results),
      completedIndices: List.from(_completedIndices),
    );
  }
}

// 单项评估结果
class ComboResult {
  final String type;       // 'scale' 或 'game'
  final String name;       // 名称
  final String? scaleId;   // 量表ID（如果是量表）
  final String? gameId;       // 游戏ID（如果是游戏）
  final Map<String, dynamic> data;  // 结果数据
  final DateTime completedAt;       // 完成时间

  ComboResult({
    required this.type,
    required this.name,
    this.scaleId,
    this.gameId,
    required this.data,
    DateTime? completedAt,
  }) : completedAt = completedAt ?? DateTime.now();
}

// 组合评估报告
class ComboReport {
  final String protocolId;
  final String protocolName;
  final List<ComboResult> results;
  final List<int> completedIndices;
  final DateTime generatedAt;

  ComboReport({
    required this.protocolId,
    required this.protocolName,
    required this.results,
    required this.completedIndices,
    DateTime? generatedAt,
  }) : generatedAt = generatedAt ?? DateTime.now();
}
