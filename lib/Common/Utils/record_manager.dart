import 'dart:async';
import 'package:epstudio_sdk_flutter/epstudio_sdk_flutter.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'app_offline_mode.dart';
import 'csv_eeg_recorder.dart';

/// 录制管理器
/// 封装安全的录制控制方法，处理底层状态机异常
class RecordManager {
  static final RecordManager _instance = RecordManager._();
  RecordManager._();
  static RecordManager get instance => _instance;

  /// 安全开始录制
  /// 
  /// 逻辑：
  /// 1. 尝试调用 startRecord()
  /// 2. 如果捕获到 bs_record_data_logging 异常，说明底层已被占用
  /// 3. 强制调用 stopRecord() 关闭残留录制进程
  /// 4. 延迟 500ms 后再次尝试 startRecord()
  /// 
  /// 返回：true 表示成功开始录制，false 表示失败
  Future<bool> safeStartRecord() async {
    try {
      // 第一次尝试开始录制
      await EPStudioSdkFlutter.instance.startRecord();
      _startCsvRecorder();
      return true;
    } catch (e) {
      final errorStr = e.toString();
      
      // 检查是否是"数据记录中"异常（bs_record_data_logging）
      if (errorStr.contains('bs_record_data_logging') || 
          errorStr.contains('数据记录中')) {
        print('检测到录制状态被占用，正在重置...');
        EasyLoading.show(status: "重置录制状态...");
        
        try {
          // 强制停止上一个残留的录制进程
          await EPStudioSdkFlutter.instance.stopRecord();
          print('已强制停止残留录制');
          
          // 稍作延迟，确保底层资源释放
          await Future.delayed(const Duration(milliseconds: 500));
          
          // 再次尝试开始录制
          await EPStudioSdkFlutter.instance.startRecord();
          print('成功开始新录制');
          _startCsvRecorder();
          
          if (EasyLoading.isShow) {
            EasyLoading.dismiss();
          }
          return true;
        } catch (stopError) {
          print('重置录制状态失败: $stopError');
          if (EasyLoading.isShow) {
            EasyLoading.dismiss();
          }
          EasyLoading.showToast("录制状态重置失败");
          return false;
        }
      } else {
        // 其他异常，直接抛出
        print('开始录制失败: $e');
        rethrow;
      }
    }
  }

  /// startRecord 成功后启动并行 CSV 录制器
  void _startCsvRecorder() {
    final path = GlobalStates.instance.currentRecord?.storagePath;
    if (path != null && path.isNotEmpty) {
      CsvEegRecorder.instance.start(path);
    } else {
      print('⚠️ [RecordManager] storagePath 为空，跳过 CSV 录制');
    }
  }

  /// 安全停止录制
  /// 
  /// 确保 stopRecord 被稳定执行，不会因为页面 pop 而中断
  /// 使用 try-catch 包裹，确保即使出错也不会影响后续流程
  Future<bool> safeStopRecord() async {
    try {
      print('🎬 [RecordManager] ===== 开始停止录制 =====');
      EasyLoading.show(status: "数据停止记录");

      // 先停止 CSV 录制器并写盘，确保 CSV 文件在 SDK 扫描目录前已落地
      print('📄 [RecordManager] 写入 CSV 文件...');
      final csvPaths = await CsvEegRecorder.instance.stop();
      if (csvPaths.isNotEmpty) {
        print('✅ [RecordManager] CSV 文件已写入 (${csvPaths.length} 个)，SDK 上传扫描时会自动包含');
      }

      print('🎬 [RecordManager] 调用 EPStudioSdkFlutter.instance.stopRecord()...');
      await EPStudioSdkFlutter.instance.stopRecord();
      print('✅ [RecordManager] 成功停止录制');
      
      // TODO: 检查是否需要手动设置记录状态为 SUCCESS
      // 注意：DataRecordCacheStatus.SUCCESS 的状态设置可能在 SDK 内部自动完成
      // 如果需要手动设置，请在此处调用相应的方法
      print('🎬 [RecordManager] 录制已停止');
      if (!AppOfflineMode.allowCloudUpload) {
        print('📴 [RecordManager] 非联网模式：跳过云端上传，数据保留在本地录制目录');
      } else {
        print('🎬 [RecordManager] 等待 SDK 自动上传...');
        print('⚠️ [RecordManager] 注意：上传逻辑完全由 SDK (epstudio_ctl_flutter) 内部控制');
      }
      if (EasyLoading.isShow) {
        EasyLoading.dismiss();
      }
      return true;
    } catch (e) {
      print('❌ [RecordManager] 停止录制失败: $e');
      
      if (EasyLoading.isShow) {
        EasyLoading.dismiss();
      }
      
      // 检查是否是"未在录制"异常，如果是则忽略（已经是停止状态）
      if (e.toString().contains('bs_record_not_logging') ||
          e.toString().contains('未在记录')) {
        print('⚠️ [RecordManager] 录制已经是停止状态');
        return true;
      }
      
      return false;
    }
  }

  /// 检查是否正在录制
  /// 
  /// 注意：这需要 SDK 提供相应的方法，如果 SDK 没有提供，
  /// 可以通过 try-catch startRecord 的方式间接判断
  Future<bool> isRecording() async {
    try {
      // 尝试开始录制，如果失败且原因是"数据记录中"，则说明正在录制
      await EPStudioSdkFlutter.instance.startRecord();
      // 如果成功开始，立即停止（因为我们只是检测状态）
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
