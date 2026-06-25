import 'dart:async';

import 'package:flutter/material.dart';

import 'soc_ball_stacks.dart';

/// 汉诺塔式圆盘（逻辑仍为 ballId 1/2/3；大球更宽，便于理解叠放规则）。
class SocHanoiDisk extends StatelessWidget {
  final int ballId;
  final bool ghost;
  final double scale;

  const SocHanoiDisk({
    super.key,
    required this.ballId,
    this.ghost = false,
    this.scale = 1.0,
  });

  double get _width => (22.0 + ballId * 12.0) * scale;
  double get _height => 16.0 * scale;

  @override
  Widget build(BuildContext context) {
    final color = socBallColor(ballId);
    return Container(
      width: _width,
      height: _height,
      decoration: BoxDecoration(
        color: color.withOpacity(ghost ? 0.35 : 0.92),
        borderRadius: BorderRadius.circular(_height / 2),
        border: Border.all(color: ghost ? Colors.grey : Colors.black26, width: ghost ? 1.2 : 1),
        boxShadow: ghost
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withOpacity(0.18),
                  blurRadius: 2,
                  offset: const Offset(0, 1.5),
                ),
              ],
      ),
      alignment: Alignment.center,
      child: Text(
        '$ballId',
        style: TextStyle(
          fontSize: 10 * scale,
          fontWeight: FontWeight.bold,
          color: ghost ? Colors.grey.shade600 : Colors.white,
        ),
      ),
    );
  }
}

/// 单根汉诺塔柱（高度 = 容量；与 SOC 袜袋容量规则一致）。
class SocHanoiPegColumn extends StatelessWidget {
  final int pegIndex;
  final List<int> balls;
  final bool selected;
  final bool ghost;
  final bool interactive;
  final double scale;
  final VoidCallback? onTap;

  const SocHanoiPegColumn({
    super.key,
    required this.pegIndex,
    required this.balls,
    this.selected = false,
    this.ghost = false,
    this.interactive = false,
    this.scale = 1.0,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cap = kSocPegCapacities[pegIndex];
    final slotH = 22.0 * scale;
    final rodH = cap * slotH + 6 * scale;
    final baseH = 10.0 * scale;

    Widget column = Container(
      margin: EdgeInsets.symmetric(horizontal: 6 * scale),
      padding: EdgeInsets.symmetric(horizontal: 4 * scale, vertical: 6 * scale),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12 * scale),
        border: selected
            ? Border.all(color: Colors.orange, width: 2.5)
            : Border.all(color: Colors.transparent, width: 2.5),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          SizedBox(
            height: rodH + baseH,
            width: double.infinity,
            child: Stack(
              alignment: Alignment.bottomCenter,
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  bottom: baseH - 2,
                  child: Container(
                    width: 5 * scale,
                    height: rodH,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade400,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
                for (var slot = 0; slot < balls.length; slot++)
                  Positioned(
                    bottom: baseH + slot * slotH,
                    child: SocHanoiDisk(ballId: balls[slot], ghost: ghost, scale: scale),
                  ),
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: Container(
                    height: baseH,
                    decoration: BoxDecoration(
                      color: Colors.brown.shade600,
                      borderRadius: BorderRadius.circular(4 * scale),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.12),
                          blurRadius: 3,
                          offset: Offset(0, 1.5 * scale),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 4 * scale),
          Text(
            '最多 $cap 层',
            style: TextStyle(fontSize: 11 * scale, color: Colors.grey.shade600),
          ),
        ],
      ),
    );

    if (interactive && onTap != null) {
      column = GestureDetector(onTap: onTap, behavior: HitTestBehavior.opaque, child: column);
    }
    return Expanded(child: column);
  }
}

/// 说明页示意：上下目标 + 操作区，循环演示一次合法移动。
class SocHanoiTutorialDemo extends StatefulWidget {
  final bool enforceHanoiRules;

  const SocHanoiTutorialDemo({super.key, this.enforceHanoiRules = true});

  @override
  State<SocHanoiTutorialDemo> createState() => _SocHanoiTutorialDemoState();
}

class _SocHanoiTutorialDemoState extends State<SocHanoiTutorialDemo> {
  static const _target = [
    [1],
    [2],
    [3],
  ];

  List<List<int>> _workspace = [
    [3, 2],
    [1],
    <int>[],
  ];
  int? _selected;
  int _animStep = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 1400), (_) {
      if (!mounted) return;
      setState(() {
        switch (_animStep) {
          case 0:
            _resetDemo();
            _selected = 0;
            _animStep = 1;
          case 1:
            _selected = 0;
            _animStep = 2;
          case 2:
            final ball = _workspace[0].removeLast();
            _workspace[2].add(ball);
            _selected = null;
            _animStep = 3;
          case 3:
            _animStep = 0;
        }
      });
    });
  }

  void _resetDemo() {
    _workspace = [
      [3, 2],
      [1],
      <int>[],
    ];
    _selected = null;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Widget _row({
    required String label,
    required List<List<int>> stacks,
    required bool ghost,
    int? selectedPeg,
  }) {
    return Column(
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
        const SizedBox(height: 8),
        SizedBox(
          height: 118,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: List.generate(
              3,
              (i) => SocHanoiPegColumn(
                pegIndex: i,
                balls: stacks[i],
                ghost: ghost,
                selected: !ghost && selectedPeg == i,
                scale: 0.85,
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          _row(label: '目标（照此摆放）', stacks: _target, ghost: true),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Icon(Icons.arrow_downward, color: Colors.grey, size: 22),
          ),
          _row(
            label: '您的柱子（点选移动）',
            stacks: _workspace,
            ghost: false,
            selectedPeg: _selected,
          ),
          const SizedBox(height: 10),
          Text(
            widget.enforceHanoiRules
                ? '演示：选中左柱顶球 → 放到右柱（大球不能压小球）'
                : '演示：选中左柱顶球 → 放到右柱（注意每柱层数上限）',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: Colors.grey.shade700, height: 1.4),
          ),
        ],
      ),
    );
  }
}
