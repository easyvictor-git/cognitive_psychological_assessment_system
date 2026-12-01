import 'dart:async';

import 'package:epstudio_sdk_flutter/epstudio_sdk_flutter.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../Common/Utils/lead_off_session.dart';
import '../States/global_state.dart';
import '../main.dart' show AppColors;

/// 蓝牙页「试测阻抗」。
/// 启动逻辑对齐六院版：`六院版本代码/epstudio_front/lib/Pages/LeadOff/lead_off.dart`
class LeadOffProbeCard extends StatefulWidget {
  const LeadOffProbeCard({super.key});

  @override
  State<LeadOffProbeCard> createState() => _LeadOffProbeCardState();
}

class _LeadOffProbeCardState extends State<LeadOffProbeCard> {
  bool _enabled = false;
  bool _running = false;
  Timer? _poll;
  Timer? _timeout;
  List<String> _activeIds = [];
  bool _sawDetecting = false;

  double _minK = 2;
  double _maxK = 2000;
  int _delaySec = 0;
  static const _timeoutSec = 120;

  bool _eqId(String a, String b) {
    return a.toUpperCase().replaceAll('-', ':') ==
        b.toUpperCase().replaceAll('-', ':');
  }

  bool _activeContains(String address) {
    return _activeIds.any((id) => _eqId(id, address));
  }

  @override
  void initState() {
    super.initState();
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _minK = prefs.getDouble('leadOffMin') ?? 2;
      _maxK = prefs.getDouble('leadOffMax') ?? 2000;
      _delaySec = prefs.getInt('LeadOffDelayTime') ?? 0;
    });
  }

  @override
  void dispose() {
    _poll?.cancel();
    _timeout?.cancel();
    if (_running) LeadOffSession.end();
    super.dispose();
  }

  /// 已连接且非刺激模式（展示用）
  List<DeviceInfo> _connectedCollectDevices(List<DeviceInfo> devices) {
    return devices
        .where((d) => d.isConnecting && !d.enableStimulate)
        .toList();
  }

  /// 六院「全部检测」：仅 supportLeadOff 的固件才真正能测
  List<String> _detectIds(List<DeviceInfo> devices) {
    return _connectedCollectDevices(devices)
        .where((d) => d.supportLeadOff)
        .map((d) => d.address)
        .toList();
  }

  void _stopRunning({String? toast, bool success = false}) {
    _poll?.cancel();
    _timeout?.cancel();
    if (_running) LeadOffSession.end();
    if (!mounted) return;
    setState(() {
      _running = false;
      _activeIds = [];
      _sawDetecting = false;
    });
    if (toast != null) {
      if (success) {
        EasyLoading.showSuccess(toast);
      } else {
        EasyLoading.showError(toast);
      }
    }
  }

  void _startLeadOffDetect(List<String> deviceIds) {
    if (deviceIds.isEmpty) return;

    EPStudioSdkFlutter.instance.startLeadOffDetect(
      StartLeadOffDetectRequest(
        deviceIds,
        threshold: _maxK,
        thresholdLow: _minK,
        delayTime: _delaySec,
      ),
    );
    _listenLeadOffStatus();
  }

  void _beginDetect(List<String> deviceIds) {
    if (deviceIds.isEmpty) {
      final all = context.read<GlobalState>().devicesList;
      final connecting = all.where((d) => d.isConnecting).toList();
      if (connecting.isEmpty) {
        EasyLoading.showToast('请先连接蓝牙设备');
      } else if (connecting.every((d) => d.enableStimulate)) {
        EasyLoading.showToast('当前连接设备处于刺激模式，无法测阻抗');
      } else if (connecting.every((d) => !d.supportLeadOff)) {
        EasyLoading.showToast('当前固件不支持阻抗检测（需烧录支持 LeadOff 的固件）');
      } else {
        EasyLoading.showToast('无支持阻抗检测的已连接设备');
      }
      return;
    }
    if (GlobalStates.instance.isRecording) {
      EasyLoading.showToast('正式记录中无法测阻抗，请先停止记录');
      return;
    }

    LeadOffSession.begin();
    setState(() {
      _running = true;
      _activeIds = List<String>.from(deviceIds);
      _sawDetecting = false;
    });

    try {
      _startLeadOffDetect(deviceIds);
    } catch (e) {
      _stopRunning(toast: '无法启动阻抗检测：$e');
      return;
    }

    _timeout?.cancel();
    _timeout = Timer(const Duration(seconds: _timeoutSec), () {
      if (_running) {
        _stopRunning(toast: '阻抗检测超时（${_timeoutSec}s），请重试');
      }
    });
  }

  void _start() {
    final ids = _detectIds(context.read<GlobalState>().devicesList);
    _beginDetect(ids);
  }

  void _listenLeadOffStatus() {
    _poll?.cancel();
    _poll = Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (!mounted || !_running) return;
      setState(() {});

      final devices = context.read<GlobalState>().devicesList;
      final targets = devices
          .where((d) => _activeContains(d.address) && d.isConnecting)
          .toList();

      // 目标设备全部掉线（常见于被 watchdog 强拆）
      if (targets.isEmpty) {
        if (_sawDetecting) {
          _stopRunning(toast: '检测中断：设备已断开，请重试');
        }
        return;
      }

      if (targets.any((d) => d.isLeadOffDetecting)) {
        _sawDetecting = true;
      }

      // 六院版成功条件：全部通道 status==2 且 REF==2
      final allSuccess = targets.every((device) {
        final channels = device.channels;
        if (channels == null || channels.isEmpty) return false;
        final channelsSuccess =
            channels.every((channel) => channel.leadOffStatus == 2);
        final refSuccess = device.leadOffStatusNegative == 2;
        return channelsSuccess && refSuccess;
      });

      if (allSuccess) {
        _stopRunning(toast: '阻抗检测通过', success: true);
        return;
      }

      final allFinished = targets.every((d) => !d.isLeadOffDetecting);
      // 尚未看到过 detecting，继续等 SDK 真正开始
      if (!allFinished) return;
      if (!_sawDetecting) return;

      final allCompleted = targets.every((device) {
        final channels = device.channels;
        if (channels == null || channels.isEmpty) return false;
        final channelsCompleted = channels.every(
          (channel) =>
              channel.leadOffStatus != null && channel.leadOffStatus! > 1,
        );
        final refCompleted = device.leadOffStatusNegative != null &&
            device.leadOffStatusNegative! > 1;
        return channelsCompleted && refCompleted;
      });

      if (allCompleted) {
        _stopRunning(toast: '阻抗未通过');
      } else {
        // SDK 已结束但通道仍卡在 0/1：多为中途被重连打断
        _stopRunning(toast: '阻抗检测异常结束，请重试');
      }
    });
  }

  String _leadOffText({required int status, required String value}) {
    switch (status) {
      case -1:
      case 0:
        return '待检测';
      case 1:
        return '检测中…';
      case 2:
      case 3:
      case 4:
        return value.isEmpty ? _statusLabel(status) : value;
      case 5:
        return '饱和';
      default:
        return '—';
    }
  }

  String _statusLabel(int? s) {
    if (s == null) return '—';
    if (s == 0) return '待检测';
    if (s == 1) return '检测中…';
    if (s == 2) return '通过';
    if (s == 4) return '偏低';
    if (s == 5) return '饱和';
    return '未通过';
  }

  Color _statusColor(int? s) {
    if (s == 2) return const Color(0xFF1B7F4E);
    if (s == 4) return const Color(0xFFB8860B);
    if (s != null && s > 1) return const Color(0xFFB35A00);
    return AppColors.textSub;
  }

  String _formatOhm(dynamic v) {
    if (v == null) return '';
    if (v is num) return '${v.toStringAsFixed(1)}kΩ';
    final text = v.toString();
    return text.endsWith('kΩ') ? text : '${text}kΩ';
  }

  String _deviceHint(DeviceInfo d) {
    if (d.enableStimulate) return '刺激模式中，无法测阻抗';
    if (!d.supportLeadOff) {
      return '当前固件不支持阻抗检测（同硬件需烧录支持 LeadOff 的固件）';
    }
    return '支持阻抗检测';
  }

  @override
  Widget build(BuildContext context) {
    final all = context.watch<GlobalState>().devicesList;
    final connected = all.where((d) => d.isConnecting).toList();
    final display = _connectedCollectDevices(all);
    final canDetect = display.any((d) => d.supportLeadOff);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.withOpacity(0.12)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(CupertinoIcons.waveform_path_ecg, size: 18),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  '阻抗试测 (LeadOff)',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                ),
              ),
              Switch(
                value: _enabled,
                onChanged: _running
                    ? null
                    : (v) => setState(() => _enabled = v),
              ),
            ],
          ),
          if (_enabled) ...[
            const SizedBox(height: 8),
            Text(
              '阈值 ${_minK.toStringAsFixed(0)}–${_maxK.toStringAsFixed(0)} kΩ，延迟 ${_delaySec}s。'
              '仅固件声明支持 LeadOff 的设备可测；检测期间会临时停采，请勿手动断连。',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSub,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 12),
            if (connected.isEmpty)
              const Text(
                '暂无已连接设备',
                style: TextStyle(color: AppColors.textSub),
              )
            else if (display.isEmpty)
              Text(
                '已连接 ${connected.length} 台，但均处于刺激模式，无法测阻抗',
                style: const TextStyle(color: AppColors.textSub),
              )
            else
              ...display.map((device) {
                final channels = device.channels ?? [];
                final supported = device.supportLeadOff;
                final hint = _deviceHint(device);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  device.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                Text(
                                  hint,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: supported
                                        ? const Color(0xFF1B7F4E)
                                        : AppColors.textSub,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: (_running || !supported)
                                ? null
                                : () => _beginDetect([device.address]),
                            child: Text(supported ? '单台检测' : '不支持'),
                          ),
                        ],
                      ),
                      if (supported && channels.isNotEmpty)
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          children: channels.map((ch) {
                            final st = ch.leadOffStatus ?? 0;
                            final valStr = _formatOhm(ch.leadOffValue);
                            final label = _leadOffText(
                              status: st,
                              value: valStr,
                            );
                            final chName = ch.name != ch.id
                                ? '${ch.id}-${ch.name}'
                                : '通道${ch.name}';
                            return Chip(
                              label: Text(
                                '$chName: $label',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: _statusColor(st),
                                ),
                              ),
                              visualDensity: VisualDensity.compact,
                              materialTapTargetSize:
                                  MaterialTapTargetSize.shrinkWrap,
                            );
                          }).toList(),
                        ),
                      if (supported && device.leadOffStatusNegative != null)
                        Text(
                          'REF: ${_leadOffText(status: device.leadOffStatusNegative!, value: _formatOhm(device.leadOffValueNegative))}',
                          style: TextStyle(
                            fontSize: 12,
                            color: _statusColor(device.leadOffStatusNegative),
                          ),
                        ),
                    ],
                  ),
                );
              }),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _running || !canDetect ? null : _start,
                icon: _running
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(CupertinoIcons.play, size: 16),
                label: Text(_running ? '检测中…' : '全部检测'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
