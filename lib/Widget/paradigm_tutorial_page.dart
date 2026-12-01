import 'package:flutter/material.dart';

import '../Colors/app_style.dart';
import '../Common/Utils/interleaved_lead_off_flow.dart';
import '../Common/Utils/lead_off_measurement_service.dart';
import '../States/combo_assessment_manager.dart';
import 'lead_off_checkpoint_card.dart';

/// 间隙 LeadOff 的稳定 checkpointId（说明页与教学视频共用，才能续跑同一趟）。
String interleavedLeadOffCheckpointId() {
  final combo = ComboAssessmentManager();
  return 'interleaved_${combo.currentItemCode ?? 'task'}_${combo.currentItemPosition ?? 0}';
}

String interleavedLeadOffCheckpointLabel() {
  final combo = ComboAssessmentManager();
  return combo.currentItemTitle == null
      ? '任务说明→教学视频期间'
      : '${combo.currentItemTitle}前（说明→教学视频）';
}

/// 面向零基础被试的任务说明页（无代码术语、分步可读）。
/// 间隙 LeadOff：说明页即启动检测，可贯穿后续教学视频。
/// 除首次校准外，说明/视频页不展示 LeadOff UI；进入范式前若未完成或未通过则跳转专用检测页。
class ParadigmTutorialPage extends StatefulWidget {
  final String title;
  final String? subtitle;
  final List<String> steps;
  final Widget? extra;
  final String? tip;
  final bool automaticallyImplyLeading;
  final String startButtonLabel;
  final bool startEnabled;
  final String? disabledHint;
  final Future<void> Function(BuildContext context) onStart;

  /// 为 null 时：组合模式且开启 interleaved LeadOff 则自动启用。
  final bool? enableBackgroundLeadOff;

  /// 是否在说明页展示 LeadOff 卡片。间隙检测默认隐藏（仅首次校准等显式挂载）。
  final bool? showLeadOffUi;

  /// true：说明页只启动/展示 LeadOff，不挡「开始」（留给教学视频结束再卡关）。
  /// 无教学视频时应为 false，在说明页就必须等检测完成。
  final bool deferLeadOffGateToVideo;

  const ParadigmTutorialPage({
    super.key,
    required this.title,
    this.subtitle,
    required this.steps,
    this.extra,
    this.tip,
    this.automaticallyImplyLeading = true,
    this.startButtonLabel = '开始测评',
    this.startEnabled = true,
    this.disabledHint,
    this.enableBackgroundLeadOff,
    this.showLeadOffUi,
    this.deferLeadOffGateToVideo = false,
    required this.onStart,
  });

  @override
  State<ParadigmTutorialPage> createState() => _ParadigmTutorialPageState();
}

class _ParadigmTutorialPageState extends State<ParadigmTutorialPage> {
  LeadOffMeasurementResult? _leadOffResult;
  bool _starting = false;

  bool get _runLeadOff {
    if (widget.enableBackgroundLeadOff != null) {
      return widget.enableBackgroundLeadOff!;
    }
    final combo = ComboAssessmentManager();
    return combo.isInComboMode && combo.enableInterleavedLeadOff;
  }

  /// 间隙 LeadOff 默认不在说明页展示 UI（首次校准在 extra 中单独挂载）。
  bool get _showLeadOffUi => widget.showLeadOffUi ?? false;

  bool get _silentLeadOff => _runLeadOff && !_showLeadOffUi;

  bool get _gateOnThisPage =>
      _runLeadOff && !widget.deferLeadOffGateToVideo && _showLeadOffUi;

  @override
  void initState() {
    super.initState();
    if (_silentLeadOff) {
      kickoffInterleavedLeadOffIfNeeded(
          overlapContext: widget.deferLeadOffGateToVideo
              ? 'tutorial_then_teaching_video'
              : 'paradigm_tutorial');
    }
  }

  bool get _canStart {
    if (!widget.startEnabled) return false;
    if (!_gateOnThisPage) return true;
    return _leadOffResult?.canContinue == true;
  }

  String? get _gateHint {
    if (!widget.startEnabled) return widget.disabledHint;
    if (_silentLeadOff) return null;
    if (!_runLeadOff) return null;
    if (widget.deferLeadOffGateToVideo) {
      if (_leadOffResult == null) {
        return '阻抗检测已启动，将贯穿教学视频；可先进入视频，不必在此干等。';
      }
      if (_leadOffResult!.canContinue != true) {
        return '当前阻抗未通过，建议先点「重新检测」；也可进入视频后继续等待/重测。';
      }
      return null;
    }
    if (_leadOffResult == null) return '请等待阻抗检测完成';
    if (_leadOffResult!.canContinue != true) {
      return '阻抗过高或检测失败，请处理电极后点「重新检测」';
    }
    return null;
  }

  Future<void> _handleStart() async {
    if (_starting || !_canStart) return;
    setState(() => _starting = true);
    try {
      await widget.onStart(context);
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final combo = ComboAssessmentManager();

    return Scaffold(
      appBar: AppBar(
        title: const Text('怎么玩'),
        automaticallyImplyLeading: widget.automaticallyImplyLeading,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.title,
                        style: const TextStyle(
                            fontSize: 22, fontWeight: FontWeight.bold)),
                    if (widget.subtitle != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        widget.subtitle!,
                        style: const TextStyle(
                            fontSize: 15,
                            color: AppStyle.textSub,
                            height: 1.45),
                      ),
                    ],
                    const SizedBox(height: 20),
                    ...List.generate(widget.steps.length,
                        (i) => _StepLine(index: i + 1, text: widget.steps[i])),
                    if (widget.extra != null) ...[
                      const SizedBox(height: 20),
                      widget.extra!,
                    ],
                    if (_runLeadOff && _showLeadOffUi) ...[
                      const SizedBox(height: 20),
                      LeadOffCheckpointCard(
                        checkpointId: interleavedLeadOffCheckpointId(),
                        checkpointLabel: interleavedLeadOffCheckpointLabel(),
                        overlapContext: widget.deferLeadOffGateToVideo
                            ? 'tutorial_then_teaching_video'
                            : 'paradigm_tutorial',
                        beforeItemIndex: combo.currentItemPosition,
                        beforeParadigmCode: combo.currentItemCode,
                        onChanged: (result) {
                          if (!mounted) return;
                          setState(() => _leadOffResult = result);
                        },
                      ),
                    ],
                    if (widget.tip != null) ...[
                      const SizedBox(height: 20),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          widget.tip!,
                          style: const TextStyle(
                              fontSize: 14,
                              color: Color(0xFF475569),
                              height: 1.5),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: Column(
                children: [
                  if (_gateHint != null) ...[
                    Text(
                      _gateHint!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: _canStart
                            ? const Color(0xFF64748B)
                            : const Color(0xFFB91C1C),
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: _canStart && !_starting ? _handleStart : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppStyle.primaryBlue,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      child: _starting
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: Colors.white,
                              ),
                            )
                          : Text(widget.startButtonLabel,
                              style: const TextStyle(fontSize: 18)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StepLine extends StatelessWidget {
  final int index;
  final String text;

  const _StepLine({required this.index, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppStyle.primaryBlue.withOpacity(0.12),
              shape: BoxShape.circle,
            ),
            child: Text(
              '$index',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: AppStyle.primaryBlue,
                fontSize: 14,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child:
                Text(text, style: const TextStyle(fontSize: 16, height: 1.55)),
          ),
        ],
      ),
    );
  }
}
