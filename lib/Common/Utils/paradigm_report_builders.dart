import 'package:flutter/material.dart';

import '../../Widget/paradigm_participant_report.dart';

/// 从「按条件汇总」行构建被试向报告区块（准确率 / RT 文案不变，仅展示优化）。
ParadigmReportSection buildConditionSummarySection({
  required String title,
  String? subtitle,
  required Iterable<({String condition, int trialCount, double accuracyMean, double? rtMean})> rows,
}) {
  final metrics = <ParadigmReportMetric>[];
  for (final s in rows) {
    final pct = s.accuracyMean * 100;
    final label = ParadigmParticipantReportPage.friendlyCondition(s.condition);
    metrics.add(ParadigmReportMetric(
      label: '$label（${s.trialCount} 试）',
      value: '正确率 ${pct.toStringAsFixed(1)}%',
      hint: ParadigmParticipantReportPage.accuracyEncouragement(pct),
      icon: Icons.fact_check_outlined,
      accent: pct >= 80 ? const Color(0xFF059669) : const Color(0xFF2563EB),
    ));
    if (s.rtMean != null) {
      metrics.add(ParadigmReportMetric(
        label: '$label · 反应时',
        value: '${s.rtMean!.toStringAsFixed(0)} ms',
        hint: ParadigmParticipantReportPage.rtEncouragement(s.rtMean!),
        icon: Icons.speed_outlined,
      ));
    }
  }
  return ParadigmReportSection(title: title, subtitle: subtitle, metrics: metrics);
}
