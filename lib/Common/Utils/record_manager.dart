import 'dart:async';

import 'package:epstudio_sdk_flutter/epstudio_sdk_flutter.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:permission_handler/permission_handler.dart';

import 'app_offline_mode.dart';
import 'csv_eeg_recorder.dart';
import 'local_video_keep.dart';
import 'video_record_prefs.dart';
import '../../States/combo_assessment_manager.dart';

/// 录制管理器
/// 封装安全的录制控制方法，处理底层状态机异常；可选同步前置摄像头视频。
/// 视频仅落在本地 `Video/`，不进入 SDK 云端文件上传清单。
class RecordManager {
  static final RecordManager _instance = RecordManager._();
  RecordManager._();
  static RecordManager get instance => _instance;

  /// 本轮 startRecord 是否实际打开了视频轨（失败会降级为 false）。
  bool _videoActiveThisSession = false;

  bool get videoActiveThisSession => _videoActiveThisSession;

  Map<String, dynamic>? _comboPairingExtra() {
    final combo = ComboAssessmentManager();
    if (!combo.isInComboMode) return null;
    return {
      'comboProtocolId': combo.currentProtocolId,
      'comboProtocolName': combo.currentProtocolName,
      'comboSessionId': combo.currentSessionId,
    };
  }

  Future<bool> _ensureCameraPermission() async {
    try {
      var status = await Permission.camera.status;
      if (status.isGranted) return true;
      status = await Permission.camera.request();
      return status.isGranted;
    } catch (e) {
      print('⚠️ [RecordManager] camera permission: $e');
      return false;
    }
  }

  /// 初始化前置摄像头；失败返回 false（不阻断 EEG 录制）。
  Future<bool> _tryInitFrontCamera() async {
    final okPerm = await _ensureCameraPermission();
    if (!okPerm) {
      print('⚠️ [RecordManager] 无相机权限，跳过视频录制');
      return false;
    }
    try {
      await EPStudioSdkFlutter.instance.initCamera(
        location: CameraLocation.front,
        resolution: Resolution.high,
        forceInit: true,
      );
      print('✅ [RecordManager] 前置摄像头已初始化');
      return true;
    } catch (e) {
      print('⚠️ [RecordManager] 摄像头初始化失败，继续仅录 EEG/行为: $e');
      return false;
    }
  }

  Future<void> _startSdkRecord({required bool isVideo}) async {
    await EPStudioSdkFlutter.instance.startRecord(isVideo: isVideo);
  }

  /// 安全开始录制
  ///
  /// [withVideo] 为 null 时跟随 [VideoRecordPrefs.effectiveEnabled]
  ///（组合运行设置可明确覆盖系统总开关）。
  Future<bool> safeStartRecord({bool? withVideo}) async {
    final wantVideo = withVideo ?? VideoRecordPrefs.instance.effectiveEnabled;
    _videoActiveThisSession = false;

    Future<void> attemptStart() async {
      var useVideo = wantVideo;
      if (useVideo) {
        useVideo = await _tryInitFrontCamera();
      }
      await _startSdkRecord(isVideo: useVideo);
      _videoActiveThisSession = useVideo;
      if (useVideo) {
        print('🎥 [RecordManager] 本轮含视频录制（仅本地，不上云）');
      }
    }

    try {
      await attemptStart();
      _startCsvRecorder();
      return true;
    } catch (e) {
      final errorStr = e.toString();

      if (errorStr.contains('bs_record_data_logging') ||
          errorStr.contains('数据记录中')) {
        print('检测到录制状态被占用，正在重置...');
        EasyLoading.show(status: '重置录制状态...');

        try {
          await EPStudioSdkFlutter.instance.stopRecord();
          try {
            await EPStudioSdkFlutter.instance.disposeCamera();
          } catch (_) {}
          print('已强制停止残留录制');

          await Future.delayed(const Duration(milliseconds: 500));

          await attemptStart();
          print('成功开始新录制');
          _startCsvRecorder();

          if (EasyLoading.isShow) EasyLoading.dismiss();
          return true;
        } catch (stopError) {
          print('重置录制状态失败: $stopError');
          if (EasyLoading.isShow) EasyLoading.dismiss();
          EasyLoading.showToast('录制状态重置失败');
          return false;
        }
      } else {
        print('开始录制失败: $e');
        if (wantVideo) {
          try {
            print('⚠️ [RecordManager] 视频开录失败，降级为无视频录制');
            try {
              await EPStudioSdkFlutter.instance.disposeCamera();
            } catch (_) {}
            await _startSdkRecord(isVideo: false);
            _videoActiveThisSession = false;
            _startCsvRecorder();
            return true;
          } catch (e2) {
            print('降级无视频录制仍失败: $e2');
            rethrow;
          }
        }
        rethrow;
      }
    }
  }

  void _startCsvRecorder() {
    final path = GlobalStates.instance.currentRecord?.storagePath;
    if (path != null && path.isNotEmpty) {
      CsvEegRecorder.instance.start(path);
    } else {
      print('⚠️ [RecordManager] storagePath 为空，跳过 CSV 录制');
    }
  }

  /// 安全停止录制
  Future<bool> safeStopRecord() async {
    final hadVideo = _videoActiveThisSession;
    final rec = GlobalStates.instance.currentRecord;
    final storagePath = rec?.storagePath;
    final storageFolder = rec?.folder;
    final recordId = rec?.id;
    final recordName = rec?.name;

    try {
      print('🎬 [RecordManager] ===== 开始停止录制 =====');
      EasyLoading.show(status: '数据停止记录');

      print('📄 [RecordManager] 写入 CSV 文件...');
      final csvPaths = await CsvEegRecorder.instance.stop();
      if (csvPaths.isNotEmpty) {
        print(
            '✅ [RecordManager] CSV 文件已写入 (${csvPaths.length} 个)，SDK 上传扫描时会自动包含');
      }

      print(
          '🎬 [RecordManager] 调用 EPStudioSdkFlutter.instance.stopRecord()...');
      await EPStudioSdkFlutter.instance.stopRecord();
      print('✅ [RecordManager] 成功停止录制');

      if (hadVideo) {
        try {
          print('🎥 [RecordManager] 销毁摄像头...');
          await EPStudioSdkFlutter.instance.disposeCamera();
        } catch (e) {
          print('⚠️ [RecordManager] disposeCamera: $e');
        }
        if (storagePath != null && storagePath.isNotEmpty) {
          await LocalVideoKeep.writePairingForStoragePath(
            storagePath,
            storageFolder: storageFolder,
            recordId: recordId,
            recordName: recordName,
            extra: _comboPairingExtra(),
          );
        }
        _videoActiveThisSession = false;
      }

      print('🎬 [RecordManager] 录制已停止');
      if (!AppOfflineMode.allowCloudUpload) {
        print('📴 [RecordManager] 非联网模式：跳过云端上传，数据保留在本地录制目录');
      } else {
        print('🎬 [RecordManager] 等待 SDK 自动上传（不含 Video/）...');
        print('⚠️ [RecordManager] 注意：上传逻辑完全由 SDK (epstudio_ctl_flutter) 内部控制');
      }
      if (EasyLoading.isShow) EasyLoading.dismiss();
      return true;
    } catch (e) {
      print('❌ [RecordManager] 停止录制失败: $e');

      if (EasyLoading.isShow) EasyLoading.dismiss();

      if (e.toString().contains('bs_record_not_logging') ||
          e.toString().contains('未在记录')) {
        print('⚠️ [RecordManager] 录制已经是停止状态');
        if (hadVideo) {
          try {
            await EPStudioSdkFlutter.instance.disposeCamera();
          } catch (_) {}
          if (storagePath != null && storagePath.isNotEmpty) {
            await LocalVideoKeep.writePairingForStoragePath(
              storagePath,
              storageFolder: storageFolder,
              recordId: recordId,
              recordName: recordName,
              extra: _comboPairingExtra(),
            );
          }
          _videoActiveThisSession = false;
        }
        return true;
      }

      return false;
    }
  }

  Future<bool> isRecording() async {
    try {
      await EPStudioSdkFlutter.instance.startRecord();
      await EPStudioSdkFlutter.instance.stopRecord();
      return false;
    } catch (e) {
      if (e.toString().contains('bs_record_data_logging') ||
          e.toString().contains('数据记录中')) {
        return true;
      }
      return false;
    }
  }
}
