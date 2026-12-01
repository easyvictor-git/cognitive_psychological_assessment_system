import 'dart:async';

import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:epstudio_sdk_flutter/epstudio_sdk_flutter.dart';

import '../../Controller/lead_off_behavior_controller.dart';
import '../../Pages/config.dart' show globalState;
import '../../States/combo_assessment_manager.dart';
import 'lead_off_session.dart';

enum LeadOffQuality { good, warning, critical, unavailable, error }

extension LeadOffQualityX on LeadOffQuality {
  String get code => name;
  bool get canContinue =>
      this == LeadOffQuality.good || this == LeadOffQuality.warning;
}

class LeadOffMeasurementResult {
  LeadOffMeasurementResult({
    required this.quality,
    required this.payload,
    required this.localRecordId,
    this.errorMessage,
  });

  final LeadOffQuality quality;
  final Map<String, dynamic> payload;
  final String localRecordId;
  final String? errorMessage;

  bool get canContinue => quality.canContinue;
}

/// 可在说明页启动、贯穿教学视频的 LeadOff 检测与结构化存储服务。
///
/// 同一 checkpoint 上：
/// - 进行中再次 [run] → 复用同一 Future（跨页不断开）
/// - 已完成再次 [run]（非 force）→ 返回缓存结果，避免视频页重测
class LeadOffMeasurementService {
  LeadOffMeasurementService._();
  static final instance = LeadOffMeasurementService._();

  static const goodMaxKOhm = 100.0;
  static const warningMaxKOhm = 200.0;
  static const sdkMeasureMaxKOhm = 2000.0;
  static const sdkMeasureMinKOhm = 2.0;
  static const timeout = Duration(seconds: 120);

  final _controller = LeadOffBehaviorController();
  Future<LeadOffMeasurementResult>? _active;
  LeadOffMeasurementResult? _lastResult;
  String? _lastCheckpointId;

  bool get isRunning => _active != null;
  LeadOffMeasurementResult? get lastResult => _lastResult;
  String? get lastCheckpointId => _lastCheckpointId;

  Future<LeadOffMeasurementResult> run({
    required String checkpointId,
    required String checkpointLabel,
    required String overlapContext,
    int? beforeItemIndex,
    String? beforeParadigmCode,
    bool forceRestart = false,
  }) {
    if (!forceRestart) {
      final running = _active;
      if (running != null) return running;
      final cached = _lastResult;
      if (cached != null && _lastCheckpointId == checkpointId) {
        return Future.value(cached);
      }
    }

    final future = _runInternal(
      checkpointId: checkpointId,
      checkpointLabel: checkpointLabel,
      overlapContext: overlapContext,
      beforeItemIndex: beforeItemIndex,
      beforeParadigmCode: beforeParadigmCode,
    );
    _active = future;
    return future.whenComplete(() {
      if (identical(_active, future)) _active = null;
    });
  }

  /// 进入正式开录前：等待当前间隙 LeadOff 结束（说明页已启动则只等，不重开）。
  Future<LeadOffMeasurementResult?> awaitIfRunningOrCached({
    required String checkpointId,
    required String checkpointLabel,
    required String overlapContext,
    int? beforeItemIndex,
    String? beforeParadigmCode,
  }) {
    return run(
      checkpointId: checkpointId,
      checkpointLabel: checkpointLabel,
      overlapContext: overlapContext,
      beforeItemIndex: beforeItemIndex,
      beforeParadigmCode: beforeParadigmCode,
      forceRestart: false,
    );
  }

  Future<LeadOffMeasurementResult> _runInternal({
    required String checkpointId,
    required String checkpointLabel,
    required String overlapContext,
    int? beforeItemIndex,
    String? beforeParadigmCode,
  }) async {
    final started = DateTime.now().millisecondsSinceEpoch;
    final combo = ComboAssessmentManager();
    final subjectId = GuineaPigCtl.instance.getCurrentGuineaPig().data?.id;
    final sequence = combo.nextLeadOffSequence();
    final measurementId = '${started}_lead_off_$sequence';
    final targetIds = globalState.devicesList
        .where((d) => d.isConnecting && !d.enableStimulate && d.supportLeadOff)
        .map((d) => d.address)
        .toList();

    LeadOffQuality quality = LeadOffQuality.error;
    String? error;
    var sawDetecting = false;

    if (GlobalStates.instance.isRecording) {
      quality = LeadOffQuality.error;
      error = '正式 EEG 记录中禁止运行 LeadOff';
    } else if (targetIds.isEmpty) {
      quality = LeadOffQuality.unavailable;
      error = '没有已连接且支持 LeadOff 的设备';
    } else {
      LeadOffSession.begin();
      try {
        EPStudioSdkFlutter.instance.startLeadOffDetect(
          StartLeadOffDetectRequest(
            targetIds,
            threshold: sdkMeasureMaxKOhm,
            thresholdLow: sdkMeasureMinKOhm,
            delayTime: 0,
          ),
        );
        final deadline = DateTime.now().add(timeout);
        while (DateTime.now().isBefore(deadline)) {
          await Future.delayed(const Duration(milliseconds: 100));
          final targets = globalState.devicesList
              .where((d) => targetIds.any((id) => _sameId(id, d.address)))
              .toList();
          if (targets.length != targetIds.length) {
            error = '检测中设备断开';
            quality = LeadOffQuality.error;
            break;
          }
          if (targets.any((d) => d.isLeadOffDetecting)) sawDetecting = true;
          if (!sawDetecting || targets.any((d) => d.isLeadOffDetecting)) {
            continue;
          }
          quality = classifyDevices(targets);
          break;
        }
        if (!sawDetecting) {
          quality = LeadOffQuality.error;
          error ??= 'LeadOff 未能启动';
        } else if (DateTime.now().isAfter(deadline) &&
            quality == LeadOffQuality.error &&
            error == null) {
          error = 'LeadOff 检测超时';
        }
      } catch (e) {
        quality = LeadOffQuality.error;
        error = e.toString();
      } finally {
        LeadOffSession.end();
      }
    }

    final ended = DateTime.now().millisecondsSinceEpoch;
    final devices = _captureDevices(targetIds);
    final payload = <String, dynamic>{
      'measurementId': measurementId,
      'subjectId': subjectId,
      'sequenceIndex': sequence,
      'startedAtMs': started,
      'endedAtMs': ended,
      'durationMs': ended - started,
      'checkpointId': checkpointId,
      'checkpointLabel': checkpointLabel,
      'beforeItemIndex': beforeItemIndex,
      'beforeParadigmCode': beforeParadigmCode,
      'overlapContext': overlapContext,
      'comboProtocolId': combo.currentProtocolId,
      'comboProtocolName': combo.currentProtocolName,
      'comboSessionId': combo.currentSessionId,
      'thresholdsKOhm': {
        'goodMaxInclusive': goodMaxKOhm,
        'warningMaxInclusive': warningMaxKOhm,
        'criticalAbove': warningMaxKOhm,
        'sdkMeasurementMin': sdkMeasureMinKOhm,
        'sdkMeasurementMax': sdkMeasureMaxKOhm,
      },
      'quality': quality.code,
      'canContinue': quality.canContinue,
      'error': error,
      'devices': devices,
    };
    final localId = await _controller.saveToLocal(payload);
    unawaited(_controller.uploadToCloud(localId));
    combo.registerLeadOffMeasurement({...payload, 'localRecordId': localId});
    final result = LeadOffMeasurementResult(
      quality: quality,
      payload: payload,
      localRecordId: localId,
      errorMessage: error,
    );
    _lastResult = result;
    _lastCheckpointId = checkpointId;
    return result;
  }

  static LeadOffQuality classifyValues(Iterable<double?> values) {
    final list = values.toList();
    if (list.isEmpty || list.any((v) => v?.isFinite != true)) {
      return LeadOffQuality.critical;
    }
    final maxValue = list.cast<double>().reduce((a, b) => a > b ? a : b);
    if (maxValue <= goodMaxKOhm) return LeadOffQuality.good;
    if (maxValue <= warningMaxKOhm) return LeadOffQuality.warning;
    return LeadOffQuality.critical;
  }

  static LeadOffQuality classifyDevices(List<DeviceInfo> devices) {
    final values = <double?>[];
    for (final device in devices) {
      for (final channel in device.channels ?? const []) {
        values.add(_parseKOhm(channel.leadOffValue));
      }
      values.add(_parseKOhm(device.leadOffValueNegative));
    }
    return classifyValues(values);
  }

  List<Map<String, dynamic>> _captureDevices(List<String> targetIds) {
    return globalState.devicesList
        .where((d) => targetIds.any((id) => _sameId(id, d.address)))
        .map((device) => <String, dynamic>{
              'deviceId': device.address,
              'deviceName': device.name,
              'channels': [
                ...(device.channels ?? const []).map((channel) => {
                      'channelId': channel.id,
                      'channelName': channel.name,
                      'status': channel.leadOffStatus,
                      'impedanceKOhm': _parseKOhm(channel.leadOffValue),
                      'rawValue': channel.leadOffValue,
                    }),
                {
                  'channelId': 'REF',
                  'channelName': 'REF',
                  'status': device.leadOffStatusNegative,
                  'impedanceKOhm': _parseKOhm(device.leadOffValueNegative),
                  'rawValue': device.leadOffValueNegative,
                },
              ],
            })
        .toList();
  }

  static double? _parseKOhm(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(
        value.toString().replaceAll(RegExp(r'[^0-9.eE+-]'), ''));
  }

  static bool _sameId(String a, String b) =>
      a.toUpperCase().replaceAll('-', ':') ==
      b.toUpperCase().replaceAll('-', ':');
}
