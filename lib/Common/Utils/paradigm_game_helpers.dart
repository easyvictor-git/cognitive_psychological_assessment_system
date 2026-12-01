import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';

import 'paradigm_eeg_session_tracker.dart';
import 'record_manager.dart';

/// Shared EEG block boundary + epoch helpers for paradigm GameEngines.
class ParadigmGameHelpers {
  ParadigmGameHelpers._();

  static double detectFrameCompensationMs() {
    try {
      final displays = WidgetsBinding.instance.platformDispatcher.displays;
      if (displays.isNotEmpty && displays.first.refreshRate > 0) {
        return 1000.0 / displays.first.refreshRate;
      }
    } catch (_) {}
    return 16.67;
  }

  static int compensatedEpoch(DateTime? t, double frameMs) {
    if (t == null) return DateTime.now().millisecondsSinceEpoch;
    return t.millisecondsSinceEpoch + frameMs.round();
  }

  static void stampOnset(void Function(DateTime) setter) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      setter(DateTime.now());
    });
  }

  static Future<void> onFormalBlockBoundary({
    required BuildContext context,
    required int completedBlockIndex,
    required bool Function() isActive,
  }) async {
    await ParadigmEegSessionTracker.instance.recordBlockEndAndWriteManifest(
      blockIndex: completedBlockIndex,
    );
    await RecordManager.instance.safeStopRecord();
    if (!context.mounted || !isActive()) return;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('休息片刻'),
        content: Text('第 $completedBlockIndex 段已完成，准备好后进入第 ${completedBlockIndex + 1} 段。'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('继续')),
        ],
      ),
    );

    if (!context.mounted || !isActive()) return;
    final ok = await RecordManager.instance.safeStartRecord();
    if (!ok) EasyLoading.showToast('录制启动失败');
  }

  /// 停止录制后的本地保存 / EEG 报告处理等待提示，避免被试以为卡死。
  static void showReportGenerating() {
    EasyLoading.show(status: '报告生成中...');
  }

  static void dismissReportGenerating() {
    if (EasyLoading.isShow) EasyLoading.dismiss();
  }

  static Future<T> runReportGenerating<T>(Future<T> Function() work) async {
    showReportGenerating();
    try {
      return await work();
    } finally {
      dismissReportGenerating();
    }
  }

  /// 练习反馈：靠上、短时，避免挡住中央刺激、拖到下一题/正式段。
  /// [interStimulusGapMs] 取 ISI / SOA / 试次间隔；显示约一半，夹在 350–750ms。
  static void showPracticeFeedback(
    String message, {
    int? interStimulusGapMs,
    int minMs = 350,
    int maxMs = 750,
  }) {
    final gap = interStimulusGapMs ?? 800;
    final ms = ((gap * 0.55).round()).clamp(minMs, maxMs);
    EasyLoading.showToast(
      message,
      duration: Duration(milliseconds: ms),
      toastPosition: EasyLoadingToastPosition.top,
    );
  }

  static void dismissPracticeFeedback() {
    if (EasyLoading.isShow) EasyLoading.dismiss();
  }
}
