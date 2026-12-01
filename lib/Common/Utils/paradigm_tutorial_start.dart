import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';

import '../../States/combo_assessment_manager.dart';
import '../../Widget/paradigm_teaching_video_page.dart';
import '../../Widget/paradigm_tutorial_page.dart';
import 'device_session_prefs.dart';
import 'interleaved_lead_off_flow.dart';
import 'record_manager.dart';

/// 说明页统一的「检查设备 → 开始录制 → 进入游戏」流程。
/// 支持多设备：只要已选设备中至少一台正在采集即可开录（SDK 一次会话写入全部采集设备）。
///
/// [teachingVideoAsset] 非空时：先播教学视频，确认后再开录进范式。
/// 间隙 LeadOff：说明页已启动；有视频则在视频页续跑同一趟并在结束时卡关；
/// 无视频则在开录前等待说明页那一趟完成。
/// 除首次校准外，说明/视频页不展示 LeadOff 卡片；未完成或未通过时跳转 [LeadOffCheckpointGatePage]。
///
/// [skipLeadOffGate]：说明页已用独立卡关（如校准页 `pre_calibration`）并通过，
/// 勿再按 interleaved checkpoint 重开一趟。
Future<bool> startParadigmFromTutorial(
  BuildContext context, {
  required Widget gamePage,
  String? teachingVideoAsset,
  String teachingVideoTitle = '教学视频',
  bool skipLeadOffGate = false,
  bool previewOnly = false,
  void Function(Map<String, dynamic> data)? onPreviewCompleted,
}) async {
  final combo = ComboAssessmentManager();
  final runLeadOff =
      combo.isInComboMode && combo.enableInterleavedLeadOff && !skipLeadOffGate;
  final hasVideo = teachingVideoAsset != null && teachingVideoAsset.isNotEmpty;

  if (hasVideo) {
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => ParadigmTeachingVideoPage(
          assetPath: teachingVideoAsset,
          title: teachingVideoTitle,
          // 续跑说明页已启动的同一趟 LeadOff（同 checkpointId）
          enableBackgroundLeadOff: runLeadOff,
          leadOffCheckpointLabel: interleavedLeadOffCheckpointLabel(),
          beforeItemIndex: combo.currentItemPosition,
          beforeParadigmCode: combo.currentItemCode,
          leadOffCheckpointId: interleavedLeadOffCheckpointId(),
          leadOffOverlapContext: 'tutorial_then_teaching_video',
          continueButtonLabel: previewOnly ? '完成视频预览，进入下一项' : '进入范式练习和范式',
        ),
      ),
    );
    if (ok != true) return false;
    if (!context.mounted) return false;
  } else if (runLeadOff) {
    kickoffInterleavedLeadOffIfNeeded(overlapContext: 'paradigm_tutorial');
  }

  // 六院速度版仅审阅说明和教学视频：不检查设备、不启动录制，也不进入游戏。
  if (previewOnly) {
    onPreviewCompleted?.call({
      'previewOnly': true,
      'skippedFormalTask': true,
      'paradigmId': combo.currentItemCode?.toLowerCase(),
      'name': combo.currentItemTitle ?? '流程预览',
      'completedAt': DateTime.now().toIso8601String(),
    });
    return true;
  }

  if (runLeadOff && !skipLeadOffGate) {
    if (!await ensureInterleavedLeadOffBeforeParadigm(context)) return false;
    if (!context.mounted) return false;
  }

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
