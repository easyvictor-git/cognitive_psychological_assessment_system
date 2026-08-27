import 'package:flutter/material.dart';

import '../Colors/app_style.dart';

/// 面向零基础被试的任务说明页（无代码术语、分步可读）。
class ParadigmTutorialPage extends StatelessWidget {
  final String title;
  final String? subtitle;
  final List<String> steps;
  final Widget? extra;
  final String? tip;
  final bool automaticallyImplyLeading;
  final String startButtonLabel;
  final Future<void> Function(BuildContext context) onStart;

  const ParadigmTutorialPage({
    super.key,
    required this.title,
    this.subtitle,
    required this.steps,
    this.extra,
    this.tip,
    this.automaticallyImplyLeading = true,
    this.startButtonLabel = '开始测评',
    required this.onStart,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('怎么玩'),
        automaticallyImplyLeading: automaticallyImplyLeading,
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
                    Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                    if (subtitle != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        subtitle!,
                        style: const TextStyle(fontSize: 15, color: AppStyle.textSub, height: 1.45),
                      ),
                    ],
                    const SizedBox(height: 20),
                    ...List.generate(steps.length, (i) => _StepLine(index: i + 1, text: steps[i])),
                    if (extra != null) ...[
                      const SizedBox(height: 20),
                      extra!,
                    ],
                    if (tip != null) ...[
                      const SizedBox(height: 20),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          tip!,
                          style: const TextStyle(fontSize: 14, color: Color(0xFF475569), height: 1.5),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: () => onStart(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppStyle.primaryBlue,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(startButtonLabel, style: const TextStyle(fontSize: 18)),
                ),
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
            child: Text(text, style: const TextStyle(fontSize: 16, height: 1.55)),
          ),
        ],
      ),
    );
  }
}
