import 'package:flutter/foundation.dart';
import 'package:epstudio_sdk_flutter/epstudio_sdk_flutter.dart';
import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';

import '../Common/Utils/video_record_prefs.dart';
import '../Common/Utils/local_video_keep.dart';
import '../Common/Utils/paradigm_eeg_session_tracker.dart';
import '../Controller/combo_battery_session_controller.dart';
import '../Pages/config.dart';

class ComboAssessmentManager extends ChangeNotifier {
  // 单例实例
  static final ComboAssessmentManager _instance =
      ComboAssessmentManager._internal();
  factory ComboAssessmentManager() => _instance;
  ComboAssessmentManager._internal();

  // 是否开启视频录制（系统设置 或 六院等强制会话）
  bool get _enableVideoRecord => VideoRecordPrefs.instance.effectiveEnabled;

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

  // 一次组合运行的稳定标识；各范式可写入自己的行为/多模态元数据用于配对。
  String? _currentSessionId;

  /// 允许在教学视频等尚未开录的时段后台复测阻抗。
  bool _enableInterleavedLeadOff = false;
  int _leadOffSequence = 0;
  int? _currentItemPosition;
  String? _currentItemTitle;
  String? _currentItemCode;
  int? _startedAtMs;
  String? _subjectId;
  List<Map<String, dynamic>> _plannedItems = [];
  final List<Map<String, dynamic>> _leadOffMeasurements = [];
  bool _manifestFinalized = false;
  bool _previewOnly = false;
  final ComboBatterySessionController _batterySessionController =
      ComboBatterySessionController();
  Future<void> _manifestWriteChain = Future<void>.value();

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
  String? get currentSessionId => _currentSessionId;
  bool get enableInterleavedLeadOff => _enableInterleavedLeadOff;
  int? get currentItemPosition => _currentItemPosition;
  String? get currentItemTitle => _currentItemTitle;
  String? get currentItemCode => _currentItemCode;
  bool get previewOnly => _previewOnly;

  // 开始组合评估
  Future<void> startComboAssessment({
    required String protocolId,
    required String protocolName,
    required int totalItems,
    bool startRecord = true,
    bool enableInterleavedLeadOff = false,
    bool previewOnly = false,
    List<Map<String, dynamic>> plannedItems = const [],
  }) async {
    _isInComboMode = true;
    _currentProtocolId = protocolId;
    _currentProtocolName = protocolName;
    _currentSessionId =
        '${protocolId}_${DateTime.now().millisecondsSinceEpoch}';
    _startedAtMs = DateTime.now().millisecondsSinceEpoch;
    _subjectId = GuineaPigCtl.instance.getCurrentGuineaPig().data?.id;
    _enableInterleavedLeadOff = enableInterleavedLeadOff;
    _leadOffSequence = 0;
    _leadOffMeasurements.clear();
    _plannedItems =
        plannedItems.map((item) => Map<String, dynamic>.from(item)).toList();
    _manifestFinalized = false;
    _previewOnly = previewOnly;
    if (!previewOnly) {
      ParadigmEegSessionTracker.instance.setRunContext({
        'comboProtocolId': protocolId,
        'comboProtocolName': protocolName,
        'comboSessionId': _currentSessionId,
      });
    }
    _totalItems = totalItems;
    _currentIndex = 0;
    _completedIndices = [];
    _results = [];
    _isRecording = false; // 初始化为未录制状态

    if (startRecord && !previewOnly) {
      await startRecording();
    }

    if (!previewOnly) {
      await _saveBatteryManifest(status: 'in_progress');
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
      var useVideo = _enableVideoRecord;
      if (useVideo) {
        try {
          print("初始化摄像头...");
          await OperationCtl.instance.initCamera(
            location: CameraLocation.front,
            resolution: Resolution.high,
            forceInit: true,
          );
        } catch (e) {
          print("摄像头初始化失败，降级为无视频: $e");
          useVideo = false;
        }
      }
      print("组合评估开始录制...");
      var res = await OperationCtl.instance.startRecord(
        ApplicationScene.WORKSTATION,
        // guineaPig: globalState.currentPatient?.id,
        isVideo: useVideo,
      );

      if (res.result) {
        DataRecordCache? dataRecordCache = res.data;
        globalState.setRecordId(dataRecordCache?.id);
      }

      _isRecording = true;
      print("组合评估录制已开始 (video=$useVideo)");
    } catch (e) {
      print("组合评估开始录制失败: $e");
    }

    notifyListeners();
  }

  // 完成当前项
  bool completeCurrentItem(ComboResult result, {int? expectedIndex}) {
    final targetIndex = expectedIndex ?? _currentIndex;
    if (targetIndex < 0 ||
        targetIndex >= _totalItems ||
        targetIndex != _currentIndex ||
        _completedIndices.contains(targetIndex)) {
      return false;
    }
    _completedIndices.add(targetIndex);
    _results.add(result);
    if (!_previewOnly) {
      _saveBatteryManifest(status: 'in_progress');
    }

    // 如果不是最后一项，自动进入下一项
    if (_currentIndex < _totalItems - 1) {
      _currentIndex++;
    }

    notifyListeners();
    return true;
  }

  // 手动设置当前索引（用于外部导航）
  void setCurrentIndex(int index) {
    if (index >= 0 && index < _totalItems) {
      _currentIndex = index;
      notifyListeners();
    }
  }

  void setCurrentItemContext({
    required int position,
    required String title,
    String? code,
  }) {
    _currentItemPosition = position;
    _currentItemTitle = title;
    _currentItemCode = code;
  }

  int nextLeadOffSequence() => ++_leadOffSequence;

  void registerLeadOffMeasurement(Map<String, dynamic> measurement) {
    _leadOffMeasurements.add(Map<String, dynamic>.from(measurement));
    _saveBatteryManifest(status: 'in_progress');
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
    if (_previewOnly) {
      _isInComboMode = false;
      ParadigmEegSessionTracker.instance.clearRunContext();
      notifyListeners();
      return;
    }
    await _finalizeBatteryManifest();
    // 只有在正在录制时才停止录制
    if (!_isRecording) {
      print("组合评估未开始录制，无需停止");
      _isInComboMode = false;
      ParadigmEegSessionTracker.instance.clearRunContext();
      notifyListeners();
      return;
    }

    // 停止录制
    try {
      print("组合评估停止录制...");
      EasyLoading.show(status: "数据停止记录");
      final rec = GlobalStates.instance.currentRecord;
      final storagePath = rec?.storagePath;
      final storageFolder = rec?.folder;
      final recordId = rec?.id;
      final recordName = rec?.name;
      final wantPairing = _enableVideoRecord;

      var stopResult = await OperationCtl.instance.stopRecordUntilComplete();

      print("stopRecord result: $stopResult");

      print('销毁摄像头...');
      if (wantPairing) {
        await OperationCtl.instance.disposeCamera();
        if (storagePath != null && storagePath.isNotEmpty) {
          await LocalVideoKeep.writePairingForStoragePath(
            storagePath,
            storageFolder: storageFolder,
            recordId: recordId,
            recordName: recordName,
            extra: {
              'comboProtocolId': _currentProtocolId,
              'comboProtocolName': _currentProtocolName,
              'comboSessionId': _currentSessionId,
            },
          );
        }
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
    ParadigmEegSessionTracker.instance.clearRunContext();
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
    _currentSessionId = null;
    _enableInterleavedLeadOff = false;
    _leadOffSequence = 0;
    _currentItemPosition = null;
    _currentItemTitle = null;
    _currentItemCode = null;
    _startedAtMs = null;
    _subjectId = null;
    _plannedItems = [];
    _leadOffMeasurements.clear();
    _manifestFinalized = false;
    _previewOnly = false;
    ParadigmEegSessionTracker.instance.clearRunContext();
    notifyListeners();
  }

  Map<String, dynamic> _batteryManifest({required String status}) {
    return {
      'comboProtocolId': _currentProtocolId,
      'comboProtocolName': _currentProtocolName,
      'comboSessionId': _currentSessionId,
      'subjectId': _subjectId,
      'startedAtMs': _startedAtMs,
      'endedAtMs': status == 'in_progress'
          ? null
          : DateTime.now().millisecondsSinceEpoch,
      'status': status,
      'plannedItems': _plannedItems,
      'completedItems': _results
          .map((r) => {
                'type': r.type,
                'name': r.name,
                'scaleId': r.scaleId,
                'gameId': r.gameId,
                'completedAt': r.completedAt.millisecondsSinceEpoch,
                'data': _jsonSafe(r.data),
              })
          .toList(),
      'leadOffMeasurements':
          List<Map<String, dynamic>>.from(_leadOffMeasurements),
    };
  }

  dynamic _jsonSafe(dynamic value) {
    if (value == null || value is String || value is num || value is bool) {
      return value;
    }
    if (value is DateTime) return value.toIso8601String();
    if (value is Map) {
      return value.map(
        (key, item) => MapEntry(key.toString(), _jsonSafe(item)),
      );
    }
    if (value is Iterable) return value.map(_jsonSafe).toList();
    return value.toString();
  }

  Future<void> _saveBatteryManifest({required String status}) async {
    if (_currentSessionId == null) return;
    final snapshot = _batteryManifest(status: status);
    _manifestWriteChain = _manifestWriteChain
        .catchError((Object error) {
          print('上一笔综合评估总清单写入失败，继续保存最新快照: $error');
        })
        .then((_) => _batterySessionController.saveDraft(snapshot))
        .catchError((Object error) {
          print('综合评估总清单本地写入失败: $error');
        });
    await _manifestWriteChain;
  }

  Future<void> _finalizeBatteryManifest() async {
    if (_currentSessionId == null || _manifestFinalized) return;
    _manifestFinalized = true;
    final complete = _totalItems > 0 && _completedIndices.length == _totalItems;
    final snapshot = _batteryManifest(
      status: complete ? 'completed' : 'aborted',
    );
    await _manifestWriteChain;
    await _batterySessionController.uploadFinal(
      snapshot,
    );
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
  final String type; // 'scale' 或 'game'
  final String name; // 名称
  final String? scaleId; // 量表ID（如果是量表）
  final String? gameId; // 游戏ID（如果是游戏）
  final Map<String, dynamic> data; // 结果数据
  final DateTime completedAt; // 完成时间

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
