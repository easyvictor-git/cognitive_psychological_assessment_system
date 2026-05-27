import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';

import '../../States/global_state.dart';
import 'record_manager.dart';

/// 说明页统一的「检查设备 → 开始录制 → 进入游戏」流程。
Future<bool> startParadigmFromTutorial(
  BuildContext context, {
  required Widget gamePage,
}) async {
  final p = await GlobalState.getInstance().loadGameParams('common_params_deviceId', {'deviceId': ''});
  final deviceId = p['deviceId'] as String? ?? '';
  if (deviceId.isEmpty) {
    EasyLoading.showToast('请先在设置中添加脑电设备');
    return false;
  }
  if (!GlobalState.getInstance().isDeviceConnected(deviceId)) {
    EasyLoading.showToast('请先连接脑电设备');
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
