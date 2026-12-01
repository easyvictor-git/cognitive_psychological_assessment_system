import 'dart:async';

import 'package:flutter/material.dart';

import '../Common/Utils/lead_off_measurement_service.dart';

/// 非任务时段的紧凑 LeadOff 检查卡；每次重测都会另存一条记录。
class LeadOffCheckpointCard extends StatefulWidget {
  const LeadOffCheckpointCard({
    super.key,
    required this.checkpointId,
    required this.checkpointLabel,
    required this.overlapContext,
    this.beforeItemIndex,
    this.beforeParadigmCode,
    this.autoStart = true,
    this.dark = false,
    this.onChanged,
  });

  final String checkpointId;
  final String checkpointLabel;
  final String overlapContext;
  final int? beforeItemIndex;
  final String? beforeParadigmCode;
  final bool autoStart;
  final bool dark;
  final ValueChanged<LeadOffMeasurementResult?>? onChanged;

  @override
  State<LeadOffCheckpointCard> createState() => _LeadOffCheckpointCardState();
}

/// 进入范式前的全屏阻抗检测页（进行中或未通过时跳转）。
class LeadOffCheckpointGatePage extends StatelessWidget {
  const LeadOffCheckpointGatePage({
    super.key,
    required this.checkpointId,
    required this.checkpointLabel,
    this.beforeItemIndex,
    this.beforeParadigmCode,
  });

  final String checkpointId;
  final String checkpointLabel;
  final int? beforeItemIndex;
  final String? beforeParadigmCode;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('阻抗检测')),
      body: LeadOffCheckpointGate(
        checkpointId: checkpointId,
        checkpointLabel: checkpointLabel,
        beforeItemIndex: beforeItemIndex,
        beforeParadigmCode: beforeParadigmCode,
        onContinue: () => Navigator.of(context).pop(true),
      ),
    );
  }
}

/// 没有可重叠说明/视频时使用的独立门槛页。
class LeadOffCheckpointGate extends StatefulWidget {
  const LeadOffCheckpointGate({
    super.key,
    required this.checkpointId,
    required this.checkpointLabel,
    required this.beforeItemIndex,
    required this.beforeParadigmCode,
    required this.onContinue,
  });

  final String checkpointId;
  final String checkpointLabel;
  final int? beforeItemIndex;
  final String? beforeParadigmCode;
  final VoidCallback onContinue;

  @override
  State<LeadOffCheckpointGate> createState() => _LeadOffCheckpointGateState();
}

class _LeadOffCheckpointGateState extends State<LeadOffCheckpointGate> {
  LeadOffMeasurementResult? _result;
  Timer? _poll;

  @override
  void initState() {
    super.initState();
    _poll = Timer.periodic(const Duration(milliseconds: 400), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final running = LeadOffMeasurementService.instance.isRunning &&
        LeadOffMeasurementService.instance.lastCheckpointId ==
            widget.checkpointId;
    final passed = _result?.canContinue == true;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                running && !passed
                    ? '阻抗检测中…'
                    : passed
                        ? '阻抗检测已通过'
                        : widget.checkpointLabel,
                style:
                    const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              if (running && !passed) ...[
                const SizedBox(height: 10),
                const Text(
                  '请稍候，检测完成后可继续进入范式。',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Color(0xFF64748B), height: 1.4),
                ),
              ],
              const SizedBox(height: 18),
              LeadOffCheckpointCard(
                checkpointId: widget.checkpointId,
                checkpointLabel: widget.checkpointLabel,
                overlapContext: 'standalone',
                beforeItemIndex: widget.beforeItemIndex,
                beforeParadigmCode: widget.beforeParadigmCode,
                onChanged: (value) {
                  if (mounted) setState(() => _result = value);
                },
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _result?.canContinue == true
                      ? widget.onContinue
                      : null,
                  child: const Text('继续'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LeadOffCheckpointCardState extends State<LeadOffCheckpointCard> {
  bool _running = false;
  LeadOffMeasurementResult? _result;

  Future<void> _run({bool forceRestart = false}) async {
    if (_running && !forceRestart) return;
    setState(() {
      _running = true;
      if (forceRestart) _result = null;
    });
    if (forceRestart) widget.onChanged?.call(null);
    final result = await LeadOffMeasurementService.instance.run(
      checkpointId: widget.checkpointId,
      checkpointLabel: widget.checkpointLabel,
      overlapContext: widget.overlapContext,
      beforeItemIndex: widget.beforeItemIndex,
      beforeParadigmCode: widget.beforeParadigmCode,
      forceRestart: forceRestart,
    );
    if (!mounted) return;
    setState(() {
      _running = false;
      _result = result;
    });
    widget.onChanged?.call(result);
  }

  @override
  void initState() {
    super.initState();
    // 若同 checkpoint 已在跑/已完成，接上同一趟，不强制重开
    final svc = LeadOffMeasurementService.instance;
    final cached = svc.lastResult;
    if (cached != null && svc.lastCheckpointId == widget.checkpointId) {
      _result = cached;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        widget.onChanged?.call(cached);
      });
    }
    if (widget.autoStart) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _run());
    }
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    final color = _qualityColor(result?.quality);
    final foreground = widget.dark ? Colors.white : const Color(0xFF1E293B);
    final sub = widget.dark ? Colors.white70 : const Color(0xFF64748B);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: widget.dark ? Colors.white10 : const Color(0xFFF8FAFC),
        border: Border.all(color: color.withOpacity(0.55)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          if (_running)
            const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            )
          else
            Icon(_qualityIcon(result?.quality), color: color, size: 25),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _running ? '正在后台检测电极阻抗…' : _title(result),
                  style: TextStyle(
                    color: foreground,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  _running
                      ? '可从说明页读到教学视频结束；尽量别干等。'
                      : _message(result),
                  style: TextStyle(color: sub, fontSize: 13, height: 1.35),
                ),
              ],
            ),
          ),
          if (!_running)
            TextButton(
              onPressed: () => _run(forceRestart: true),
              child: Text(result == null ? '开始检测' : '重新检测'),
            ),
        ],
      ),
    );
  }

  String _title(LeadOffMeasurementResult? result) {
    switch (result?.quality) {
      case LeadOffQuality.good:
        return '电极粘贴良好，可以开始';
      case LeadOffQuality.warning:
        return '阻抗偏高，请加固电极';
      case LeadOffQuality.critical:
        return '阻抗过高，必须重戴并重测';
      case LeadOffQuality.unavailable:
        return '无法进行阻抗检测';
      case LeadOffQuality.error:
        return '阻抗检测失败';
      case null:
        return '尚未检测阻抗';
    }
  }

  String _message(LeadOffMeasurementResult? result) {
    switch (result?.quality) {
      case LeadOffQuality.good:
        return '所有通道及REF均≤100 kΩ；本次结果已记录。';
      case LeadOffQuality.warning:
        return '最大阻抗在100–200 kΩ；请按紧电极，允许继续，也建议重新检测。';
      case LeadOffQuality.critical:
        return '存在>200 kΩ、饱和或无有效数值的通道；检查接触、重戴后再测。';
      case LeadOffQuality.unavailable:
      case LeadOffQuality.error:
        return '${result?.errorMessage ?? '未知错误'}；修复后重新检测。';
      case null:
        return '≤100 kΩ通过；100–200 kΩ提醒加固；>200 kΩ必须重戴重测。';
    }
  }

  Color _qualityColor(LeadOffQuality? quality) {
    switch (quality) {
      case LeadOffQuality.good:
        return const Color(0xFF16A34A);
      case LeadOffQuality.warning:
        return const Color(0xFFD97706);
      case LeadOffQuality.critical:
      case LeadOffQuality.error:
      case LeadOffQuality.unavailable:
        return const Color(0xFFDC2626);
      case null:
        return const Color(0xFF2563EB);
    }
  }

  IconData _qualityIcon(LeadOffQuality? quality) {
    switch (quality) {
      case LeadOffQuality.good:
        return Icons.check_circle;
      case LeadOffQuality.warning:
        return Icons.warning_amber_rounded;
      case LeadOffQuality.critical:
      case LeadOffQuality.error:
      case LeadOffQuality.unavailable:
        return Icons.error;
      case null:
        return Icons.sensors;
    }
  }
}
