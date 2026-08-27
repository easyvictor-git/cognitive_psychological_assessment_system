import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 联网工作模式（nocloud 主干可运行时切换）。
enum AppNetworkMode {
  /// 保密本地：被试与范式均不上云，启动不依赖登录。
  confidential,

  /// 无 WiFi 本地：本地建档；有网时被试可同步上云；范式数据不自动上云。
  localDeferred,

  /// 联网：云端登录 + 被试走云端 + 范式允许上云。
  online,
}

extension AppNetworkModeX on AppNetworkMode {
  String get storageKey {
    switch (this) {
      case AppNetworkMode.confidential:
        return 'confidential';
      case AppNetworkMode.localDeferred:
        return 'local_deferred';
      case AppNetworkMode.online:
        return 'online';
    }
  }

  String get title {
    switch (this) {
      case AppNetworkMode.confidential:
        return '保密本地';
      case AppNetworkMode.localDeferred:
        return '无 WiFi 本地';
      case AppNetworkMode.online:
        return '联网';
    }
  }

  String get subtitle {
    switch (this) {
      case AppNetworkMode.confidential:
        return '联网也不上云；被试与范式均保留本地';
      case AppNetworkMode.localDeferred:
        return '本地建档；有网后被试可同步，范式不上云';
      case AppNetworkMode.online:
        return '云端登录；被试与范式均可上云';
    }
  }

  static AppNetworkMode fromStorage(String? raw) {
    switch (raw) {
      case 'local_deferred':
        return AppNetworkMode.localDeferred;
      case 'confidential':
        return AppNetworkMode.confidential;
      case 'online':
      default:
        return AppNetworkMode.online;
    }
  }
}

/// nocloud 联网策略入口（兼容旧名 AppOfflineMode）。
///
/// 默认 [AppNetworkMode.online]。通过设置页切换并持久化。
class AppOfflineMode extends ChangeNotifier {
  AppOfflineMode._();
  static final AppOfflineMode instance = AppOfflineMode._();

  static const _prefsKey = 'app_network_mode';

  AppNetworkMode _mode = AppNetworkMode.online;
  bool _loaded = false;

  AppNetworkMode get mode => _mode;
  bool get isLoaded => _loaded;

  /// 启动时必须先 await，再决定是否云端登录。
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _mode = AppNetworkModeX.fromStorage(prefs.getString(_prefsKey));
    _loaded = true;
    notifyListeners();
    debugPrint('🌐 [NetworkMode] loaded: ${_mode.title}');
  }

  Future<void> setMode(AppNetworkMode mode) async {
    if (_mode == mode) return;
    _mode = mode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKey, mode.storageKey);
    notifyListeners();
    debugPrint('🌐 [NetworkMode] switched: ${mode.title}');
  }

  // ---------- 语义开关（业务代码请优先用这些） ----------

  /// 使用本地被试库（保密 / 无 WiFi）
  bool get useLocalSubjects =>
      _mode == AppNetworkMode.confidential ||
      _mode == AppNetworkMode.localDeferred;

  /// 启动时跳过强制云端登录（保密 / 无 WiFi）
  bool get skipCloudLoginAtStartup => useLocalSubjects;

  /// 允许范式行为学 / 会话元数据走 uploadToCloud（仅联网）
  bool get allowParadigmCloudUpload => _mode == AppNetworkMode.online;

  /// 允许被试在有网时同步上云（无 WiFi 本地；联网模式本身走云端建档）
  bool get allowSubjectCloudSync =>
      _mode == AppNetworkMode.localDeferred;

  /// 顶栏 / 设置展示
  String get bannerLabel {
    switch (_mode) {
      case AppNetworkMode.confidential:
        return '保密本地';
      case AppNetworkMode.localDeferred:
        return '无 WiFi 本地';
      case AppNetworkMode.online:
        return '联网模式';
    }
  }

  // ---------- 旧 API 兼容（逐步替换） ----------

  /// 旧语义：是否走「本地被试 / 非完整联网」路径
  static bool get enabled => instance.useLocalSubjects;

  static bool get allowCloudUpload => instance.allowParadigmCloudUpload;
}
