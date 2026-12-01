import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 采集时是否同步录制前置摄像头视频（对齐老版 OperationCtl isVideo）。
///
/// - 默认关闭；系统设置可开。
/// - 综合评估可通过 [beginSessionOverride] 在本次组合中明确开启或关闭；
///   组合级关闭优先于系统总开关，防止医院场景误录。
/// - 视频文件在 SDK 录制目录的 `Video/` 下，不进入云端文件上传清单，仅本地保留。
class VideoRecordPrefs extends ChangeNotifier {
  VideoRecordPrefs._();
  static final VideoRecordPrefs instance = VideoRecordPrefs._();

  static const _prefsKey = 'enable_paradigm_video_record';
  static const sixthHospitalComboId = 'combo_sixth_hospital_battery';

  bool _enabled = false;
  bool _loaded = false;
  bool? _sessionOverrideEnabled;
  String? _sessionForceReason;

  bool get enabled => _enabled;
  bool get isLoaded => _loaded;
  bool get sessionForceEnabled => _sessionOverrideEnabled == true;
  bool get sessionOverrideActive => _sessionOverrideEnabled != null;
  bool? get sessionOverrideEnabled => _sessionOverrideEnabled;
  String? get sessionForceReason => _sessionForceReason;

  /// 实际是否录视频：组合明确设置优先；非组合场景才跟随系统总开关。
  bool get effectiveEnabled => _sessionOverrideEnabled ?? _enabled;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _enabled = prefs.getBool(_prefsKey) ?? false;
    _loaded = true;
    notifyListeners();
    debugPrint(
      '🎥 [VideoRecord] loaded: enabled=$_enabled override=$_sessionOverrideEnabled',
    );
  }

  Future<void> setEnabled(bool value) async {
    if (_enabled == value) return;
    _enabled = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefsKey, value);
    notifyListeners();
    debugPrint('🎥 [VideoRecord] switched: enabled=$value');
  }

  /// 进入需强制录像的组合（如六院认知测试）。
  void beginForcedSession(String reason) {
    beginSessionOverride(reason, enabled: true);
  }

  /// 进入有明确视频策略的组合。即使系统总开关为开，enabled=false 也会禁止录像。
  void beginSessionOverride(String reason, {required bool enabled}) {
    _sessionOverrideEnabled = enabled;
    _sessionForceReason = reason;
    notifyListeners();
    debugPrint('🎥 [VideoRecord] session override=$enabled ($reason)');
  }

  void endForcedSession() {
    if (_sessionOverrideEnabled == null) return;
    debugPrint(
        '🎥 [VideoRecord] session override cleared (was $_sessionForceReason)');
    _sessionOverrideEnabled = null;
    _sessionForceReason = null;
    notifyListeners();
  }

  void endSessionOverride() => endForcedSession();

  static bool isSixthHospitalCombo(String? protocolId) =>
      protocolId == sixthHospitalComboId;
}
