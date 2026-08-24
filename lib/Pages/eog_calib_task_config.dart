import 'dart:math';

/// 眼电 / 反应校准（约 1 分钟）协议参数。
/// 流程：闭眼静息 → 睁眼中央注视 → 主动眨眼 ×3 → 四角数字（可重试）→ 数字核对。
const String kEogCalibParadigmName = 'EOG_CALIB';
const String kEogCalibParadigmVersion = '1.0.0';
const String kEogCalibProtocolId = 'eog_calib_rest_blink_corner_v1';

class EogCalibTaskConfig {
  /// 闭眼建议时长（被试默数）；允许窗口见 [eyesClosedMinMs]/[eyesClosedMaxMs]。
  int eyesClosedTargetMs;
  int eyesClosedMinMs;
  int eyesClosedMaxMs;
  int eyesOpenFixationMs;
  int blinkPhaseTargetMs;
  int blinkPhaseMaxMs;
  int requiredBlinkTaps;
  int cornerDigitCount;
  bool requireCenterHold;

  EogCalibTaskConfig({
    this.eyesClosedTargetMs = 8000,
    this.eyesClosedMinMs = 6000,
    this.eyesClosedMaxMs = 14000,
    this.eyesOpenFixationMs = 8000,
    this.blinkPhaseTargetMs = 8000,
    this.blinkPhaseMaxMs = 12000,
    this.requiredBlinkTaps = 3,
    this.cornerDigitCount = 5,
    this.requireCenterHold = true,
  });

  Map<String, dynamic> toJson() => {
        'protocolId': kEogCalibProtocolId,
        'paradigmVersion': kEogCalibParadigmVersion,
        'eyesClosedTargetMs': eyesClosedTargetMs,
        'eyesClosedMinMs': eyesClosedMinMs,
        'eyesClosedMaxMs': eyesClosedMaxMs,
        'eyesOpenFixationMs': eyesOpenFixationMs,
        'blinkPhaseTargetMs': blinkPhaseTargetMs,
        'blinkPhaseMaxMs': blinkPhaseMaxMs,
        'requiredBlinkTaps': requiredBlinkTaps,
        'cornerDigitCount': cornerDigitCount,
        'requireCenterHold': requireCenterHold,
      };
}

/// 四角顺时针一圈共 5 点：TL→TR→BR→BL→TL。
enum EogCalibCornerSlot { tl, tr, br, bl, tlReturn }

extension EogCalibCornerSlotMeta on EogCalibCornerSlot {
  String get code => switch (this) {
        EogCalibCornerSlot.tl => 'TL',
        EogCalibCornerSlot.tr => 'TR',
        EogCalibCornerSlot.br => 'BR',
        EogCalibCornerSlot.bl => 'BL',
        EogCalibCornerSlot.tlReturn => 'TL',
      };

  /// 归一化位置（相对可用区域，0–1），略内缩避免贴边。
  OffsetNorm get norm => switch (this) {
        EogCalibCornerSlot.tl || EogCalibCornerSlot.tlReturn =>
          const OffsetNorm(0.12, 0.12),
        EogCalibCornerSlot.tr => const OffsetNorm(0.88, 0.12),
        EogCalibCornerSlot.br => const OffsetNorm(0.88, 0.88),
        EogCalibCornerSlot.bl => const OffsetNorm(0.12, 0.88),
      };
}

class OffsetNorm {
  final double x;
  final double y;
  const OffsetNorm(this.x, this.y);
}

class EogCalibDigitStep {
  final int index;
  final int digit;
  final EogCalibCornerSlot slot;

  const EogCalibDigitStep({
    required this.index,
    required this.digit,
    required this.slot,
  });

  Map<String, dynamic> toJson() => {
        'index': index,
        'digit': digit,
        'slot': slot.code,
        'slotId': slot.name,
      };
}

class EogCalibSequence {
  final int seed;
  final List<EogCalibDigitStep> steps;

  const EogCalibSequence({required this.seed, required this.steps});

  List<int> get digits => steps.map((s) => s.digit).toList(growable: false);

  Map<String, dynamic> toJson() => {
        'seed': seed,
        'digits': digits,
        'steps': steps.map((s) => s.toJson()).toList(),
      };

  static const _slotsClockwiseFive = [
    EogCalibCornerSlot.tl,
    EogCalibCornerSlot.tr,
    EogCalibCornerSlot.br,
    EogCalibCornerSlot.bl,
    EogCalibCornerSlot.tlReturn,
  ];

  /// 生成 5 个 0–9 数字；允许重复，但相邻尽量不同。
  static EogCalibSequence generate({required int seed, int count = 5}) {
    final rng = Random(seed);
    final steps = <EogCalibDigitStep>[];
    var prev = -1;
    for (var i = 0; i < count; i++) {
      var d = rng.nextInt(10);
      var guard = 0;
      while (d == prev && guard < 8) {
        d = rng.nextInt(10);
        guard++;
      }
      prev = d;
      steps.add(EogCalibDigitStep(
        index: i,
        digit: d,
        slot: _slotsClockwiseFive[i % _slotsClockwiseFive.length],
      ));
    }
    return EogCalibSequence(seed: seed, steps: steps);
  }
}
