import 'dart:async';
import 'package:flutter/material.dart';

import '../nback_game.dart';
import '../sst_game.dart';
import '../stroop_game.dart';
import '../../States/combo_assessment_manager.dart';
import 'combo_demo_report.dart';

/// 组合演示页：选择 2 个范式连续执行
class ComboDemoPage extends StatefulWidget {
  const ComboDemoPage({super.key});

  @override
  State<ComboDemoPage> createState() => _ComboDemoPageState();
}

class _ComboDemoPageState extends State<ComboDemoPage> {
  // 可选的范式列表
  static const List<Map<String, String>> _availableParadigms = [
    {'id': 'stroop', 'name': 'Stroop 色词干扰'},
    {'id': 'nback', 'name': 'N-Back 工作记忆'},
    {'id': 'sst', 'name': 'SST 停止信号'},
  ];

  final List<String> _selected = [];
  final List<ComboResult> _results = [];
  bool _isRunning = false;

  Future<void> _startCombo() async {
    if (_selected.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请选择 2 个范式')),
      );
      return;
    }

    setState(() {
      _isRunning = true;
      _results.clear();
    });

    // 依次执行每个范式
    for (int i = 0; i < _selected.length; i++) {
      final paradigmId = _selected[i];
      final result = await _runParadigm(paradigmId);
      if (result == null) {
        // 用户中途退出
        if (mounted) {
          setState(() => _isRunning = false);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('组合已取消')),
          );
        }
        return;
      }
      _results.add(result);
    }

    // 全部完成，显示组合报告
    if (mounted) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ComboDemoReportPage(results: List.from(_results)),
        ),
      ).then((_) {
        setState(() => _isRunning = false);
      });
    }
  }

  /// 执行单个范式，返回 ComboResult
  Future<ComboResult?> _runParadigm(String paradigmId) async {
    final completer = Completer<ComboResult?>();

    Widget gamePage;
    switch (paradigmId) {
      case 'stroop':
        gamePage = StroopGameEngine(
          config: StroopTaskConfig(),
          isInComboMode: true,
          onCompleted: (data) {
            completer.complete(ComboResult(
              type: 'game',
              name: 'Stroop 色词干扰',
              data: data,
            ));
          },
        );
        break;
      case 'nback':
        gamePage = NbackGameEngine(
          config: NbackTaskConfig(),
          isInComboMode: true,
          onCompleted: (data) {
            completer.complete(ComboResult(
              type: 'game',
              name: 'N-Back 工作记忆',
              data: data,
            ));
          },
        );
        break;
      case 'sst':
        gamePage = SSTGameEngine(
          config: SSTTaskConfig(),
          isInComboMode: true,
          onCompleted: (data) {
            completer.complete(ComboResult(
              type: 'game',
              name: 'SST 停止信号',
              data: data,
            ));
          },
        );
        break;
      default:
        completer.complete(null);
        return completer.future;
    }

    if (!mounted) return completer.future;

    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => gamePage),
    ).then((_) {
      if (!completer.isCompleted) {
        completer.complete(null);
      }
    });

    return completer.future;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('组合演示')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '选择要连续执行的范式（至少 2 个）：',
              style: TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 16),
            ..._availableParadigms.map((p) {
              final isSelected = _selected.contains(p['id']);
              return CheckboxListTile(
                title: Text(p['name']!),
                value: isSelected,
                onChanged: _isRunning
                    ? null
                    : (v) {
                        setState(() {
                          if (v == true) {
                            _selected.add(p['id']!);
                          } else {
                            _selected.remove(p['id']!);
                          }
                        });
                      },
              );
            }),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: _isRunning ? null : _startCombo,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.teal,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  _isRunning ? '执行中...' : '开始组合（${_selected.length}/2）',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
