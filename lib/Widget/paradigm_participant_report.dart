import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../Colors/app_style.dart';

/// 范式结束页：面向被试的呈现（指标数值不变，文案与版式优化）。
class ParadigmReportMetric {
  final String label;
  final String value;
  final String? hint;
  final IconData? icon;
  final Color? accent;

  const ParadigmReportMetric({
    required this.label,
    required this.value,
    this.hint,
    this.icon,
    this.accent,
  });
}

class ParadigmReportSection {
  final String title;
  final String? subtitle;
  final List<ParadigmReportMetric> metrics;

  const ParadigmReportSection({
    required this.title,
    this.subtitle,
    required this.metrics,
  });
}

class ParadigmParticipantReportPage extends StatelessWidget {
  final String taskTitle;
  final String domainLine;
  final String endReason;
  final String? heroLabel;
  final String? heroValue;
  final String? heroHint;
  final List<ParadigmReportMetric> summaryMetrics;
  final List<ParadigmReportSection> sections;
  final List<String> insightLines;
  final List<Widget>? extraChildren;
  final Color accentStart;
  final Color accentEnd;
  final VoidCallback? onDone;

  const ParadigmParticipantReportPage({
    super.key,
    required this.taskTitle,
    required this.domainLine,
    required this.endReason,
    this.heroLabel,
    this.heroValue,
    this.heroHint,
    this.summaryMetrics = const [],
    this.sections = const [],
    this.insightLines = const [],
    this.extraChildren,
    this.accentStart = const Color(0xFF2563EB),
    this.accentEnd = const Color(0xFF1D4ED8),
    this.onDone,
  });

  static String friendlyCondition(String raw) {
    const map = {
      'target': '目标试次',
      'non_target': '非目标试次',
      'nontarget': '非目标试次',
      'congruent': '一致条件',
      'incongruent': '不一致条件',
      'neutral': '中性条件',
      'match': '匹配试次',
      'non_match': '非匹配试次',
      'go': 'Go 试次',
      'nogo': 'No-Go 试次',
      'left': '左侧探测',
      'right': '右侧探测',
      'threat': '威胁刺激',
      'neutral_face': '中性面孔',
    };
    return map[raw.toLowerCase()] ?? raw;
  }

  static String accuracyEncouragement(double pct) {
    if (pct >= 90) return '表现稳定，判断准确度高';
    if (pct >= 75) return '整体表现良好，符合研究常模区间';
    if (pct >= 60) return '已完成有效反应，数据可用于分析';
    return '任务难度较高，您的坚持对研究很有价值';
  }

  static String rtEncouragement(double ms) {
    if (ms < 350) return '反应敏捷，注意力集中';
    if (ms < 550) return '反应速度适中，节奏良好';
    return '在复杂任务下仍保持持续参与，值得肯定';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppStyle.bg,
      appBar: AppBar(
        title: Text('$taskTitle · 测评小结'),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: AppStyle.textMain,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _HeroBanner(
              taskTitle: taskTitle,
              domainLine: domainLine,
              endReason: endReason,
              heroLabel: heroLabel,
              heroValue: heroValue,
              heroHint: heroHint,
              start: accentStart,
              end: accentEnd,
            ),
            if (summaryMetrics.isNotEmpty) ...[
              const SizedBox(height: 20),
              _SummaryGrid(metrics: summaryMetrics),
            ],
            ...sections.map((s) => Padding(
                  padding: const EdgeInsets.only(top: 20),
                  child: _SectionCard(section: s),
                )),
            if (extraChildren != null) ...[
              const SizedBox(height: 16),
              ...extraChildren!,
            ],
            if (insightLines.isNotEmpty) ...[
              const SizedBox(height: 20),
              _InsightCard(lines: insightLines),
            ],
            const SizedBox(height: 20),
            _ValueFooter(taskTitle: taskTitle),
            const SizedBox(height: 16),
            SizedBox(
              height: 52,
              child: ElevatedButton(
                onPressed: onDone ?? () {
                  try {
                    GoRouter.of(context).go('/');
                  } catch (_) {
                    if (context.mounted) {
                      Navigator.of(context).popUntil((r) => r.isFirst);
                    }
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: accentStart,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  elevation: 0,
                ),
                child: const Text('完成，返回任务列表', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroBanner extends StatelessWidget {
  final String taskTitle;
  final String domainLine;
  final String endReason;
  final String? heroLabel;
  final String? heroValue;
  final String? heroHint;
  final Color start;
  final Color end;

  const _HeroBanner({
    required this.taskTitle,
    required this.domainLine,
    required this.endReason,
    this.heroLabel,
    this.heroValue,
    this.heroHint,
    required this.start,
    required this.end,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [start, end], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: start.withOpacity(0.35), blurRadius: 16, offset: const Offset(0, 8)),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), shape: BoxShape.circle),
            child: const Icon(Icons.verified_outlined, color: Colors.white, size: 36),
          ),
          const SizedBox(height: 12),
          const Text('本次测评已顺利完成', style: TextStyle(color: Colors.white70, fontSize: 13, letterSpacing: 0.5)),
          const SizedBox(height: 4),
          Text(taskTitle, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text(domainLine, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.4)),
          if (heroValue != null) ...[
            const SizedBox(height: 20),
            if (heroLabel != null)
              Text(heroLabel!, style: const TextStyle(color: Colors.white70, fontSize: 13)),
            Text(
              heroValue!,
              style: const TextStyle(color: Colors.white, fontSize: 40, fontWeight: FontWeight.bold, height: 1.1),
            ),
            if (heroHint != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(heroHint!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white60, fontSize: 12)),
              ),
          ],
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.18),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(endReason, style: const TextStyle(color: Colors.white, fontSize: 12)),
          ),
        ],
      ),
    );
  }
}

class _SummaryGrid extends StatelessWidget {
  final List<ParadigmReportMetric> metrics;

  const _SummaryGrid({required this.metrics});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: metrics.map((m) {
        final w = (MediaQuery.sizeOf(context).width - 52) / 2;
        return SizedBox(
          width: w,
          child: _MetricTile(metric: m, compact: true),
        );
      }).toList(),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final ParadigmReportSection section;

  const _SectionCard({required this.section});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: AppStyle.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(section.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppStyle.textMain)),
          if (section.subtitle != null) ...[
            const SizedBox(height: 4),
            Text(section.subtitle!, style: const TextStyle(fontSize: 12, color: AppStyle.textSub, height: 1.35)),
          ],
          const SizedBox(height: 14),
          ...section.metrics.map((m) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _MetricTile(metric: m),
              )),
        ],
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  final ParadigmReportMetric metric;
  final bool compact;

  const _MetricTile({required this.metric, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final accent = metric.accent ?? AppStyle.primaryBlue;
    if (compact) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: AppStyle.cardDecoration,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (metric.icon != null) Icon(metric.icon, size: 18, color: accent),
                if (metric.icon != null) const SizedBox(width: 6),
                Expanded(
                  child: Text(metric.label, style: const TextStyle(fontSize: 12, color: AppStyle.textSub)),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(metric.value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: accent)),
            if (metric.hint != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(metric.hint!, style: const TextStyle(fontSize: 11, color: AppStyle.textSub, height: 1.3)),
              ),
          ],
        ),
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (metric.icon != null)
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(color: accent.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
            child: Icon(metric.icon, size: 20, color: accent),
          ),
        if (metric.icon != null) const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(metric.label, style: const TextStyle(fontSize: 13, color: AppStyle.textSub)),
              const SizedBox(height: 2),
              Text(metric.value, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: AppStyle.textMain)),
              if (metric.hint != null)
                Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Text(metric.hint!, style: const TextStyle(fontSize: 11, color: AppStyle.textSub, height: 1.35)),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _InsightCard extends StatelessWidget {
  final List<String> lines;

  const _InsightCard({required this.lines});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFBFDBFE)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.psychology_outlined, size: 20, color: Colors.indigo.shade700),
              const SizedBox(width: 8),
              Text('您的表现概览', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.indigo.shade900)),
            ],
          ),
          const SizedBox(height: 12),
          ...lines.map((line) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('• ', style: TextStyle(color: Colors.indigo.shade400, fontWeight: FontWeight.bold)),
                    Expanded(child: Text(line, style: TextStyle(fontSize: 13, height: 1.45, color: Colors.indigo.shade900.withOpacity(0.85)))),
                  ],
                ),
              )),
        ],
      ),
    );
  }
}

class _ValueFooter extends StatelessWidget {
  final String taskTitle;

  const _ValueFooter({required this.taskTitle});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.science_outlined, size: 22, color: Colors.teal.shade600),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              '您完成的 $taskTitle 数据已安全记录，将用于认知与脑电相关研究。'
              '同类范式在国际心理测评与神经科学文献中被广泛采用，您的认真参与对研究质量非常重要，感谢配合。',
              style: TextStyle(fontSize: 12, height: 1.5, color: Colors.grey.shade700),
            ),
          ),
        ],
      ),
    );
  }
}
