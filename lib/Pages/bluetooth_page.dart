import 'dart:async';
import 'dart:math';

import 'package:epstudio_sdk_flutter/epstudio_sdk_flutter.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../States/global_state.dart';
import '../Widget/device_manager.dart';
import '../Widget/lead_off_probe.dart';
import '../main.dart' show AppColors;

/// 设备 MAC 在 EPData / DeviceInfo 间可能出现大小写或分隔符差异
bool _deviceIdsEqual(String a, String b) {
  return a.toUpperCase().replaceAll('-', ':') ==
      b.toUpperCase().replaceAll('-', ':');
}

// ================= 蓝牙监测页面 =================
// 布局：整页可上下滚动；示波器高度在首次进入（未连接）时锁定，之后不变；
// 连接设备 / 阻抗等新 UI 只增加内容总高度，通过上下滑动查看。

class BluetoothPage extends StatefulWidget {
  const BluetoothPage({super.key});

  @override
  State<BluetoothPage> createState() => _BluetoothPageState();
}

class _BluetoothPageState extends State<BluetoothPage> {
  bool _pause = false;

  /// 标题 + DeviceManager。首次布局时冻结顶部高度（未连接时），
  /// 之后连接导致 DeviceManager 变高也不再改示波器高度。
  final GlobalKey _baselineTopKey = GlobalKey();
  double? _frozenTopHeight;
  double? _oscilloscopeHeight;

  void _syncOscilloscopeHeight(double viewportH) {
    if (!mounted || viewportH <= 0) return;

    // 只采一次「未连接前」的顶部高度并永久冻结
    if (_frozenTopHeight == null) {
      final box =
          _baselineTopKey.currentContext?.findRenderObject() as RenderBox?;
      if (box == null || box.size.height <= 0) return;
      _frozenTopHeight = box.size.height;
    }

    // 原布局：Column[baselineTop, gap12, Expanded(示波器)]
    const gapBeforeOsc = 12.0;
    final next =
        (viewportH - _frozenTopHeight! - gapBeforeOsc).clamp(240.0, viewportH);
    if (_oscilloscopeHeight == null ||
        (_oscilloscopeHeight! - next).abs() > 1.0) {
      setState(() => _oscilloscopeHeight = next);
    }
  }

  /// 任意设备已蓝牙连接（不等同于已有波形数据）
  bool _hasConnectingDevice(List<DeviceInfo> devicesList) {
    return devicesList.any((d) => d.isConnecting);
  }

  /// 从 dataList（已到波形包） + devicesList（已连接设备的通道元数据）合并构建选项。
  /// 仅依赖 dataList 时，连接后首包未到会一直无选项——因此必须并入 DeviceInfo.channels。
  Map<String, String> _buildChannelOptions(
      List<EPData> dataList, List<DeviceInfo> devicesList) {
    final Map<String, String> options = {};

    void putOption(String key, String label) {
      if (!options.containsKey(key)) options[key] = label;
    }

    // 1) 波形缓冲里已经出现过的通道
    for (var epData in dataList) {
      DeviceInfo? deviceInfo;
      for (final d in devicesList) {
        if (_deviceIdsEqual(d.address, epData.deviceId)) {
          deviceInfo = d;
          break;
        }
      }

      final shortId = epData.deviceId.length > 5
          ? epData.deviceId.substring(epData.deviceId.length - 5)
          : epData.deviceId;
      final deviceName = deviceInfo?.name ?? shortId;

      final keys = epData.data.keys.toList()..sort();
      for (var channelId in keys) {
        String channelName;
        if (deviceInfo?.channels != null) {
          try {
            final ch = deviceInfo!.channels!
                .firstWhere((c) => c.id == '$channelId');
            channelName = ch.name;
          } catch (_) {
            channelName = 'Ch$channelId';
          }
        } else {
          channelName = 'Ch$channelId';
        }
        putOption('${epData.deviceId}--$channelId',
            '$deviceName / $channelName');
      }
    }

    // 2) 已连接设备：用 SDK 下发的通道列表生成选项（无需等待首包 EP）
    // 不按 isChecked 过滤，因为连接时已通过 setChannelStatus 开启全部通道
    for (final d in devicesList) {
      if (!d.isConnecting) continue;
      final chs = d.channels;
      if (chs == null || chs.isEmpty) continue;

      for (final ch in chs) {
        final cid = int.tryParse(ch.id);
        if (cid == null) continue;
        putOption(
          '${d.address}--$cid',
          '${d.name} / ${ch.name}',
        );
      }
    }

    return options;
  }

  /// 当前应展示的通道 key：用户已选优先；否则取第一个可用（避免仅依赖 postFrame 导致首帧仍显示「请先连接」）
  String? _resolveSelectedKey(String? channel, Map<String, String> options) {
    if (options.isEmpty) return null;
    if (channel != null && options.containsKey(channel)) {
      return channel;
    }
    return options.keys.first;
  }

  // 根据 selectedKey 构建传给示波器的 data map
  Map<String, dynamic> _buildChartData(
      String key, List<EPData> dataList, List<DeviceInfo> devicesList) {
    final parts = key.split('--');
    final deviceId = parts[0];
    final channelId = int.tryParse(parts[1]) ?? 0;

    DeviceInfo? deviceInfo;
    for (final d in devicesList) {
      if (_deviceIdsEqual(d.address, deviceId)) {
        deviceInfo = d;
        break;
      }
    }

    final shortId = deviceId.length > 5
        ? deviceId.substring(deviceId.length - 5)
        : deviceId;

    String channelName = 'Ch$channelId';
    if (deviceInfo?.channels != null) {
      try {
        channelName = deviceInfo!.channels!
            .firstWhere((c) => c.id == '$channelId')
            .name;
      } catch (_) {}
    }

    final gs = GlobalState.getInstance();
    final samplingRate =
        deviceInfo?.samplingRate ?? 250;
    final dataLength = samplingRate * gs.samplingRateScale;

    return {
      'deviceId': deviceId,
      'deviceName': deviceInfo?.name ?? shortId,
      'channelId': channelId,
      'channelName': channelName,
      'dataLength': dataLength,
      'timeYValue': gs.timeYValue,
    };
  }

  String _timeConversion(double sec) {
    if (sec % 60 == 0) return '${(sec / 60).toInt()}m';
    return '${sec.toInt()}s';
  }

  @override
  Widget build(BuildContext context) {
    final gs = context.watch<GlobalState>();
    final dataList = gs.dataList;
    final devicesList = gs.devicesList;

    final options = _buildChannelOptions(dataList, devicesList);
    final hasConnecting = _hasConnectingDevice(devicesList);
    final hasCollecting = gs.collectingDevices.isNotEmpty;
    final effectiveKey = _resolveSelectedKey(gs.visibleChannel, options);

    // 整页可滚动：示波器高度 =「无阻抗区时」视口剩余高度（固定），阻抗等新 UI 只增高内容。
    return Container(
      color: AppColors.bg,
      padding: const EdgeInsets.fromLTRB(40, 20, 40, 16),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final viewportH = constraints.maxHeight;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _syncOscilloscopeHeight(viewportH);
          });
          final oscH = _oscilloscopeHeight ?? (viewportH * 0.62);

          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  key: _baselineTopKey,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Row(
                      children: [
                        Icon(CupertinoIcons.bluetooth,
                            size: 16, color: AppColors.textSub),
                        SizedBox(width: 6),
                        Text(
                          'DEVICE CONNECTION',
                          style: TextStyle(
                            color: AppColors.textSub,
                            fontWeight: FontWeight.bold,
                            fontSize: 11,
                            letterSpacing: 1.5,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 12),
                    DeviceManager(),
                  ],
                ),
                const SizedBox(height: 12),
                const LeadOffProbeCard(),
                const SizedBox(height: 12),
                SizedBox(
                  height: oscH,
                  width: double.infinity,
                  child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFF1A1A2E),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF2D3748).withOpacity(0.3),
                          blurRadius: 10,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    clipBehavior: Clip.hardEdge,
                    child: Column(
                      children: [
                        _buildOscilloscopeToolbar(options, effectiveKey),
                        Expanded(
                          child: effectiveKey != null
                              ? _OscilloscopeChart(
                                  key: ValueKey(effectiveKey),
                                  data: _buildChartData(
                                      effectiveKey, dataList, devicesList),
                                  pause: _pause,
                                )
                              : (hasConnecting
                                  ? _buildWaitingOrNoChannelState(
                                      devicesList,
                                      collectingReady: hasCollecting,
                                    )
                                  : _buildEmptyState()),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildOscilloscopeToolbar(Map<String, String> options, String? effectiveKey) {
    GlobalState globalState = context.watch<GlobalState>();

    const dropdownStyle = TextStyle(color: Colors.white70, fontSize: 13);
    const labelStyle = TextStyle(
        color: Colors.white38, fontSize: 10, letterSpacing: 1.2);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      decoration: const BoxDecoration(
        color: Color(0xFF16213E),
        border: Border(bottom: BorderSide(color: Color(0xFF0F3460), width: 1)),
      ),
      child: Row(
        children: [
          // 通道选择
          _buildDropdownGroup(
            label: 'CHANNEL',
            labelStyle: labelStyle,
            child: DropdownButton<String>(
              value: effectiveKey,
              hint: const Text('选择通道', style: dropdownStyle),
              dropdownColor: const Color(0xFF16213E),
              underline: const SizedBox(),
              iconEnabledColor: Colors.white38,
              style: dropdownStyle,
              onChanged: (val) {
                if (val == null) return;
                setState(() {
                  globalState.updateVisibleChannel(val);
                  _pause = false;
                });
              },
              items: options.keys.map((k) {
                return DropdownMenuItem(
                  value: k,
                  child: Text(options[k]!, style: dropdownStyle),
                );
              }).toList(),
            ),
          ),

          const SizedBox(width: 24),

          // 时间窗口
          _buildDropdownGroup(
            label: 'TIME WINDOW',
            labelStyle: labelStyle,
            child: DropdownButton<double>(
              value: globalState.samplingRateScale,
              dropdownColor: const Color(0xFF16213E),
              underline: const SizedBox(),
              iconEnabledColor: Colors.white38,
              style: dropdownStyle,
              onChanged: (val) {
                if (val == null) return;
                globalState.updateSamplingRateScale(val);
                setState(() => _pause = false);
              },
              items: globalState.viewVoltRage.map((v) {
                return DropdownMenuItem(
                  value: v,
                  child: Text(_timeConversion(v), style: dropdownStyle),
                );
              }).toList(),
            ),
          ),

          const SizedBox(width: 24),

          // 幅值范围
          _buildDropdownGroup(
            label: 'AMPLITUDE',
            labelStyle: labelStyle,
            child: DropdownButton<int>(
              value: globalState.timeYValue,
              dropdownColor: const Color(0xFF16213E),
              underline: const SizedBox(),
              iconEnabledColor: Colors.white38,
              style: dropdownStyle,
              onChanged: (val) {
                if (val == null) return;
                setState(() => globalState.updateTimeYValue(val));
              },
              items: globalState.timeYList.keys.map((k) {
                return DropdownMenuItem(
                  value: k,
                  child: Text(globalState.timeYList[k]!, style: dropdownStyle),
                );
              }).toList(),
            ),
          ),

          const Spacer(),

          // 暂停/恢复按钮
          GestureDetector(
            onTap: () => setState(() => _pause = !_pause),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                border: Border.all(
                    color: _pause ? Colors.orangeAccent : Colors.white24),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  Icon(
                    _pause ? CupertinoIcons.play_fill : CupertinoIcons.pause_fill,
                    size: 12,
                    color: _pause ? Colors.orangeAccent : Colors.white70,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    _pause ? 'RESUME' : 'PAUSE',
                    style: TextStyle(
                      color: _pause ? Colors.orangeAccent : Colors.white70,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDropdownGroup({
    required String label,
    required TextStyle labelStyle,
    required Widget child,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: labelStyle),
        const SizedBox(height: 2),
        child,
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(CupertinoIcons.waveform_path_ecg,
              size: 48, color: Colors.white12),
          const SizedBox(height: 16),
          const Text(
            '请先连接设备',
            style: TextStyle(color: Colors.white24, fontSize: 14),
          ),
          const SizedBox(height: 6),
          const Text(
            '连接成功后波形将自动显示',
            style: TextStyle(color: Colors.white12, fontSize: 12),
          ),
        ],
      ),
    );
  }

  /// 已连 BLE 但尚无示波通道：区分「未开采集」与「已采集中等数据」
  Widget _buildWaitingOrNoChannelState(
    List<DeviceInfo> devicesList, {
    required bool collectingReady,
  }) {
    if (!collectingReady) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(CupertinoIcons.bluetooth, size: 48, color: Colors.white24),
            const SizedBox(height: 16),
            const Text(
              '蓝牙已连接，正在开启脑电采集…',
              style: TextStyle(color: Colors.white38, fontSize: 14),
            ),
            const SizedBox(height: 8),
            const Text(
              '与评估范式一致需 isConnecting 且 isCollecting；若超过约 15 秒无波形请断开重连',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white12, fontSize: 12),
            ),
          ],
        ),
      );
    }

    final connected =
        devicesList.where((d) => d.isConnecting).toList();
    final hasChannelMeta = connected
        .any((d) => d.channels != null && d.channels!.isNotEmpty);

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            hasChannelMeta
                ? CupertinoIcons.waveform_path_ecg
                : CupertinoIcons.bluetooth,
            size: 48,
            color: Colors.white24,
          ),
          const SizedBox(height: 16),
          Text(
            hasChannelMeta ? '正在接收波形数据…' : '已连接，正在同步通道信息…',
            style: const TextStyle(color: Colors.white38, fontSize: 14),
          ),
          const SizedBox(height: 8),
          Text(
            hasChannelMeta
                ? '若长时间无波形，请确认头皮佩戴与信号质量'
                : '请稍候或尝试重新扫描连接',
            style: const TextStyle(color: Colors.white12, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

// ================= 示波器波形图组件 =================

class _OscilloscopeChart extends StatefulWidget {
  const _OscilloscopeChart({
    super.key,
    required this.data,
    this.pause = false,
  });

  final Map<String, dynamic> data;
  final bool pause;

  @override
  State<_OscilloscopeChart> createState() => _OscilloscopeChartState();
}

class _OscilloscopeChartState extends State<_OscilloscopeChart> {
  final _gs = GlobalState.getInstance();

  final ValueNotifier<String> _valueNotifier = ValueNotifier('');
  List<double> _liveValues = [];
  List<double> _frozenValues = [];
  late Timer _pollTimer;

  @override
  void initState() {
    super.initState();
    // 以16ms（≈60fps）轮询，驱动波形刷新
    _pollTimer = Timer.periodic(const Duration(milliseconds: 16), (_) {
      if (widget.pause) {
        return;
      }

      final deviceId = widget.data['deviceId'] as String;
      final channelId = widget.data['channelId'] as int;

      final dataList = _gs.dataList;
      EPData? epData;
      for (final e in dataList) {
        if (_deviceIdsEqual(e.deviceId, deviceId)) {
          epData = e;
          break;
        }
      }

      final values = epData?.data[channelId] ?? [];
      final sig = values.join(',');
      if (_valueNotifier.value != sig) {
        _valueNotifier.value = sig;
        _liveValues = values;
      }
    });
  }

  @override
  void didUpdateWidget(covariant _OscilloscopeChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.pause && !oldWidget.pause) {
      final deviceId = widget.data['deviceId'] as String;
      final channelId = widget.data['channelId'] as int;
      EPData? epData;
      for (final e in _gs.dataList) {
        if (_deviceIdsEqual(e.deviceId, deviceId)) {
          epData = e;
          break;
        }
      }
      final snap = epData?.data[channelId];
      setState(() {
        _frozenValues = snap != null && snap.isNotEmpty
            ? List<double>.from(snap)
            : [..._liveValues];
      });
    }
    if (!widget.pause && oldWidget.pause) {
      setState(() => _frozenValues = []);
    }
  }

  @override
  void dispose() {
    _pollTimer.cancel();
    super.dispose();
  }

  List<FlSpot> _toSpots(List<double> data) {
    return [for (int i = 0; i < data.length; i++) FlSpot(i.toDouble(), data[i])];
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: _valueNotifier,
      builder: (ctx, _, __) {
        final List<double> renderValues;
        if (widget.pause) {
          renderValues =
              _frozenValues.isNotEmpty ? _frozenValues : _liveValues;
        } else {
          renderValues = _liveValues;
        }
        if (renderValues.isEmpty) return _buildEmptyChart();

        final int timeYValue = widget.data['timeYValue'] as int? ?? 1000;
        final double dataLength =
            (widget.data['dataLength'] as num).toDouble();

        // RMS 计算
        final sumSq = renderValues.fold(0.0, (s, v) => s + v * v);
        final rms = renderValues.isEmpty
            ? 0.0
            : double.parse(sqrt(sumSq / renderValues.length).toStringAsFixed(1));

        final spots = _toSpots(renderValues);

        return Stack(
          children: [
            // 网格背景
            Positioned.fill(
              child: CustomPaint(painter: _GridPainter()),
            ),
            // 波形图
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
              child: LineChart(
                LineChartData(
                  minX: 0,
                  maxX: dataLength - 1,
                  minY: -timeYValue.toDouble(),
                  maxY: timeYValue.toDouble(),
                  titlesData: const FlTitlesData(show: false),
                  gridData: const FlGridData(show: false),
                  borderData: FlBorderData(show: false),
                  clipData: const FlClipData.all(),
                  lineBarsData: [
                    LineChartBarData(
                      spots: spots,
                      isCurved: false,
                      color: const Color(0xFF00E5FF),
                      barWidth: 1.2,
                      dotData: const FlDotData(show: false),
                    ),
                  ],
                ),
                duration: Duration.zero,
              ),
            ),
            // 左上角通道标签
            Positioned(
              left: 12,
              top: 8,
              child: Text(
                widget.data['channelName'] as String? ?? '',
                style: const TextStyle(
                    color: Colors.white38,
                    fontSize: 11,
                    letterSpacing: 0.5),
              ),
            ),
            // 左下角 RMS
            Positioned(
              left: 12,
              bottom: 8,
              child: Text(
                'RMS: $rms μV',
                style: const TextStyle(color: Colors.white38, fontSize: 11),
              ),
            ),
            // 右下角 Y轴范围
            Positioned(
              right: 12,
              bottom: 8,
              child: Text(
                '±${_formatYLabel(timeYValue)}',
                style: const TextStyle(color: Colors.white24, fontSize: 10),
              ),
            ),
            // 暂停标记
            if (widget.pause)
              Positioned(
                right: 12,
                top: 8,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.orange.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: Colors.orangeAccent, width: 0.5),
                  ),
                  child: const Text(
                    'PAUSED',
                    style: TextStyle(
                        color: Colors.orangeAccent,
                        fontSize: 9,
                        letterSpacing: 1),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  String _formatYLabel(int uv) {
    if (uv >= 1000) return '${uv ~/ 1000} mV';
    return '$uv μV';
  }

  Widget _buildEmptyChart() {
    return const Center(
      child: Text(
        '等待数据...',
        style: TextStyle(color: Colors.white12, fontSize: 13),
      ),
    );
  }
}

// ================= 示波器背景网格 =================

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF0F3460).withOpacity(0.6)
      ..strokeWidth = 0.5;

    // 竖线（5条，等间距）
    for (int i = 1; i < 5; i++) {
      final x = size.width * i / 5;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }

    // 横线（3条：±50% 和中线）
    for (int i = 1; i < 4; i++) {
      final y = size.height * i / 4;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }

    // 中线加亮
    final centerPaint = Paint()
      ..color = const Color(0xFF0F3460)
      ..strokeWidth = 1;
    canvas.drawLine(
        Offset(0, size.height / 2),
        Offset(size.width, size.height / 2),
        centerPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
