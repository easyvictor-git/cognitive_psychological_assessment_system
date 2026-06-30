import 'package:flutter/material.dart';

/// 刺激居中于「AppBar 下沿～底部选项条上沿」之间，不把底部选项区算进中心。
class ParadigmCenteredStimulusStage extends StatelessWidget {
  /// 默认底部区（Go/NoGo、Flanker、N-back 等单行按钮）。
  static const double defaultBottomReservedHeight = 108;

  /// Stroop 等双行色键。
  static const double stroopBottomReservedHeight = 170;

  final Widget stimulus;
  final Widget? bottomChrome;
  final double bottomReservedHeight;

  const ParadigmCenteredStimulusStage({
    super.key,
    required this.stimulus,
    this.bottomChrome,
    this.bottomReservedHeight = defaultBottomReservedHeight,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: Center(child: stimulus),
        ),
        SizedBox(
          height: bottomReservedHeight,
          width: double.infinity,
          child: bottomChrome ?? const SizedBox.shrink(),
        ),
      ],
    );
  }
}

/// 点探测：左右半屏点击，无需额外小按钮。
class ParadigmHalfScreenTapZones extends StatelessWidget {
  final VoidCallback onLeft;
  final VoidCallback onRight;
  final Widget child;

  const ParadigmHalfScreenTapZones({
    super.key,
    required this.onLeft,
    required this.onRight,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        child,
        Row(
          children: [
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onLeft,
                child: const SizedBox.expand(),
              ),
            ),
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onRight,
                child: const SizedBox.expand(),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
