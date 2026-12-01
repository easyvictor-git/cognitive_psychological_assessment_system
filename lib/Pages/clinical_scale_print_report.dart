import 'package:flutter/material.dart';

import 'print_report_pages.dart';

/// 自评量表专用打印页：保留逐题回答，不套用认知范式雷达/ERP 图。
class ClinicalScalePrintReport extends StatelessWidget {
  const ClinicalScalePrintReport({super.key, required this.session});

  final PrintableSession session;

  @override
  Widget build(BuildContext context) {
    final raw = session.record.raw;
    final report = raw['report'] as Map? ?? const {};
    final rows = (raw['trial_data'] ?? raw['trials']) as List? ?? const [];
    return PrintA4Frame(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(session.model.title,
                style:
                    const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Text('被试：${session.subjectName}'),
            Text('完成时间：${printFormatDateTime(session.record.endTime)}'),
            Text('组合会话：${session.record.comboSessionId}',
                style: const TextStyle(fontSize: 8)),
            const Divider(height: 24),
            Text(
                '总分：${report['totalScore'] ?? '—'} / ${report['maxScore'] ?? '—'}',
                style:
                    const TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text('症状分级：${report['severityLevel'] ?? '—'}'),
            const SizedBox(height: 8),
            Text('${report['desc'] ?? ''}',
                style: const TextStyle(height: 1.5)),
            const SizedBox(height: 20),
            const Text('逐题回答',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Table(
              border: TableBorder.all(color: const Color(0xFFCBD5E0)),
              columnWidths: const {
                0: FixedColumnWidth(34),
                1: FlexColumnWidth(),
                2: FixedColumnWidth(112),
                3: FixedColumnWidth(30),
              },
              children: [
                _row(['题号', '题目', '回答', '分数'], header: true),
                for (final row in rows.whereType<Map>())
                  _row([
                    '${row['questionIndex'] ?? ''}',
                    (row['question']?.toString().isNotEmpty ?? false)
                        ? row['question'].toString()
                        : '旧总清单未保存题干',
                    '${row['answerLabel'] ?? ''}',
                    '${row['score'] ?? ''}',
                  ]),
              ],
            ),
            const Spacer(),
            const Text('本结果用于症状筛查与科研记录，不单独构成临床诊断。',
                style: TextStyle(color: Color(0xFF718096), fontSize: 9)),
          ],
        ),
      ),
    );
  }

  TableRow _row(List<String> values, {bool header = false}) => TableRow(
        decoration:
            header ? const BoxDecoration(color: Color(0xFFF1F5F9)) : null,
        children: [
          for (final value in values)
            Padding(
              padding: const EdgeInsets.all(7),
              child: Text(value,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: header ? FontWeight.bold : FontWeight.normal,
                  )),
            ),
        ],
      );
}
