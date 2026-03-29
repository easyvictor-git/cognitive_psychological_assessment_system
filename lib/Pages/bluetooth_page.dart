import 'dart:async';
import 'dart:math';

import 'package:epstudio_sdk_flutter/epstudio_sdk_flutter.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../States/global_state.dart';
import '../Widget/device_manager.dart';
import '../main.dart' show AppColors;

// ================= 蓝牙监测页面 =================
// 布局：顶部蓝牙设备管理卡片 + 底部示波器（占2/3以上高度）

class BluetoothPage extends StatefulWidget {
  const BluetoothPage({super.key});

  @override
  State<BluetoothPage> createState() => _BluetoothPageState();
}

class _BluetoothPageState extends State<BluetoothPage> {
  int _timeYValue = 1000;      // Y轴幅值范围(μV)，默认±1mV
  bool _pause = false;
  String? _selectedKey;        // "deviceId--channelId" 格式

  // 从 dataList + devicesList 构建通道选项
  Map<String, String> _buildChannelOptions(
      List<EPData> dataList, List<DeviceInfo> devicesList) {
    final Map<String, String> options = {};
    for (var epData in dataList) {
      DeviceInfo? deviceInfo;
      try {
        deviceInfo = devicesList.firstWhere((d) => d.address == epData.deviceId);
      } catch (_) {}

      // 截取 MAC 后5位作为简短设备名备用
      final shortId = epData.deviceId.length > 5
          ? epData.deviceId.substring(epData.deviceId.length - 5)
          : epData.deviceId;
      final deviceName = deviceInfo?.name ?? shortId;

      for (var channelId in epData.data.keys.toList()..sort()) {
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
        options['${epData.deviceId}--$channelId'] =
            '$deviceName / $channelName';
      }
    }
    return options;
  }

  // 自动选中第一个可用通道
  void _autoSelectIfNeeded(Map<String, String> options) {
    if (_selectedKey == null || !options.containsKey(_selectedKey)) {
      if (options.isNotEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) setState(() => _selectedKey = options.keys.first);
        });
      }
    }
  }

  // 根据 selectedKey 构建传给示波器的 data map
  Map<String, dynamic> _buildChartData(
      String key, List<EPData> dataList, List<DeviceInfo> devicesList) {
    final parts = key.split('--');
    final deviceId = parts[0];
    final channelId = int.tryParse(parts[1]) ?? 0;

    DeviceInfo? deviceInfo;
    try {
      deviceInfo = devicesList.firstWhere((d) => d.address == deviceId);
    } catch (_) {}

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
      'timeYValue': _timeYValue,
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
    _autoSelectIfNeeded(options);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ── 顶部：蓝牙设备管理区 ──────────────────────────────
        Container(
          color: AppColors.bg,
          padding: const EdgeInsets.fromLTRB(40, 20, 40, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(CupertinoIcons.bluetooth, size: 16, color: AppColors.textSub),
                  const SizedBox(width: 6),
                  const Text(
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
              const SizedBox(height: 12),
              const DeviceManager(),
            ],
          ),
        ),

        const Divider(height: 1, thickness: 1, color: Color(0xFFE2E8F0)),

        // ── 底部：示波器区（占满剩余高度，即页面2/3以上）──────
        Expanded(
          child: Container(
            color: const Color(0xFF1A1A2E),
            child: Column(
              children: [
                // 控制栏
                _buildOscilloscopeToolbar(gs, options),
                // 波形图
                Expanded(
                  child: _selectedKey != null && options.containsKey(_selectedKey)
                      ? _OscilloscopeChart(
                          key: ValueKey('$_selectedKey-$_pause'),
                          data: _buildChartData(
                              _selectedKey!, dataList, devicesList),
                          pause: _pause,
                        )
                      : _buildEmptyState(),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOscilloscopeToolbar(
      GlobalState gs, Map<String, String> options) {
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
              value: _selectedKey,
              hint: const Text('选择通道', style: dropdownStyle),
              dropdownColor: const Color(0xFF16213E),
              underline: const SizedBox(),
              iconEnabledColor: Colors.white38,
              style: dropdownStyle,
              onChanged: (val) {
                if (val == null) return;
                setState(() {
                  _selectedKey = val;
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
              value: gs.samplingRateScale,
              dropdownColor: const Color(0xFF16213E),
              underline: const SizedBox(),
              iconEnabledColor: Colors.white38,
              style: dropdownStyle,
              onChanged: (val) {
                if (val == null) return;
                gs.updateSamplingRateScale(val);
                setState(() => _pause = false);
              },
              items: gs.viewVoltRage.map((v) {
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
              value: _timeYValue,
              dropdownColor: const Color(0xFF16213E),
              underline: const SizedBox(),
              iconEnabledColor: Colors.white38,
              style: dropdownStyle,
              onChanged: (val) {
                if (val == null) return;
                setState(() => _timeYValue = val);
              },
              items: gs.timeYList.keys.map((k) {
                return DropdownMenuItem(
                  value: k,
                  child: Text(gs.timeYList[k]!, style: dropdownStyle),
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

  ValueNotifier<String> _valueNotifier = ValueNotifier('');
  List<double> _liveValues = [];
  List<double> _frozenValues = [];
  late Timer _pollTimer;

  @override
  void initState() {
    super.initState();
    // 以16ms（≈60fps）轮询，驱动波形刷新
    _pollTimer = Timer.periodic(const Duration(milliseconds: 16), (_) {
      final deviceId = widget.data['deviceId'] as String;
      final channelId = widget.data['channelId'] as int;

      final dataList = _gs.dataList;
      EPData? epData;
      try {
        epData = dataList.firstWhere((e) => e.deviceId == deviceId);
      } catch (_) {}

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
    // 切入暂停：保存当前帧快照
    if (widget.pause && !oldWidget.pause) {
      setState(() => _frozenValues = [..._liveValues]);
    }
    // 恢复：清除快照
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
        final renderValues = _frozenValues.isNotEmpty ? _frozenValues : _liveValues;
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
