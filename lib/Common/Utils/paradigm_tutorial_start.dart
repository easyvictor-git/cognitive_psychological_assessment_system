import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';

import 'device_session_prefs.dart';
import 'record_manager.dart';

/// 说明页统一的「检查设备 → 开始录制 → 进入游戏」流程。
/// 支持多设备：只要已选设备中至少一台正在采集即可开录（SDK 一次会话写入全部采集设备）。
Future<bool> startParadigmFromTutorial(
  BuildContext context, {
  required Widget gamePage,
}) async {
  if (await DeviceSessionPrefs.validateReadyOrToast() != null) {
    return false;
  }
  if (!await RecordManager.instance.safeStartRecord()) {
    EasyLoading.showToast('录制启动失败，请重试');
    return false;
  }
  if (!context.mounted) return false;
  await Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => gamePage),
  );
  return true;
}
