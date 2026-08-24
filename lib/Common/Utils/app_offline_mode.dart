/// nocloud 分支：本地采集/存储，不依赖云端登录与上传。
///
/// 本分支恒为 true；云端联调请切回 beh-test 等分支。
class AppOfflineMode {
  AppOfflineMode._();

  /// 离线本地模式（nocloud）
  static const bool enabled = true;

  /// 是否允许行为学 / 脑电走云端上传
  static bool get allowCloudUpload => !enabled;

  static String get bannerLabel => enabled ? '本地离线模式' : '';
}
