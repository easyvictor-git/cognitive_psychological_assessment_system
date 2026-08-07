import 'package:cognitive_psychological_assessment_system/Pages/paradigm_display_report.dart';

import '../Algorithms/paradigm_display_eeg.dart';

/// 相对普通人的方向
enum NormSide { higher, lower, near }

/// 智能解读：三段同构、句式错开；用「普通人/偏弱/略弱」等口语，不用「常模中心」。
class ParadigmInsightCopy {
  ParadigmInsightCopy._();

  static String levelFromScore(double meanScore) {
    if (meanScore >= 85) return '表现良好';
    if (meanScore >= 75) return '表现稳定';
    return '建议关注';
  }

  static NormSide sideFromRadarScore(double score) {
    if (score >= 86) return NormSide.higher;
    if (score <= 74) return NormSide.lower;
    return NormSide.near;
  }

  static NormSide sideFromRaw(
    double raw, {
    required double mean,
    required double sd,
  }) {
    if (!raw.isFinite || sd <= 0) return NormSide.near;
    final z = (raw - mean) / sd;
    if (z >= 0.5) return NormSide.higher;
    if (z <= -0.5) return NormSide.lower;
    return NormSide.near;
  }

  static NormSide sideFromTopoIntensity(double? intensity) {
    if (intensity == null || !intensity.isFinite) return NormSide.near;
    if (intensity >= 0.66) return NormSide.higher;
    if (intensity <= 0.34) return NormSide.lower;
    return NormSide.near;
  }

  /// [slot] 0=雷达 1=行为 2=脑电，强制三段用不同措辞
  static String _comparePhrase(NormSide side, int slot) {
    switch (side) {
      case NormSide.higher:
        return switch (slot) {
          0 => '相比普通人更高一些',
          1 => '比普通人略高',
          _ => '相对普通人偏强',
        };
      case NormSide.lower:
        return switch (slot) {
          0 => '相比普通人更弱一些',
          1 => '比普通人略弱',
          _ => '相对普通人偏弱',
        };
      case NormSide.near:
        return switch (slot) {
          0 => '和普通人差不多',
          1 => '大致落在普通水平',
          _ => '未见明显偏离普通人',
        };
    }
  }

  /// 能力推断；[slot] 错开句式
  static String _abilityPhrase({
    required NormSide side,
    required bool higherIsBetter,
    required String ability,
    required int slot,
  }) {
    if (side == NormSide.near) {
      return switch (slot) {
        0 => '说明$ability还算正常',
        1 => '反映$ability基本达标',
        _ => '$ability暂时看不出明显异常',
      };
    }
    final favorable = higherIsBetter
        ? side == NormSide.higher
        : side == NormSide.lower;
    if (favorable) {
      return switch (slot) {
        0 => '更支持$ability比较强',
        1 => '对应$ability更好一些',
        _ => '与$ability较好相一致',
      };
    }
    return switch (slot) {
      0 => '提示$ability可能偏弱',
      1 => '反映$ability有所不足',
      _ => '与$ability不足的表现相吻合',
    };
  }

  static DisplayRadarAxis pickRadarAxis(
    List<DisplayRadarAxis> axes, {
    Set<String> avoidLabels = const {},
  }) {
    final pool = axes.where((a) => !avoidLabels.contains(a.label)).toList();
    final list = pool.isNotEmpty ? pool : axes;
    if (list.isEmpty) {
      return const DisplayRadarAxis(label: '综合表现', score: 80);
    }
    return list.reduce((a, b) {
      final da = (a.score - 80).abs();
      final db = (b.score - 80).abs();
      return da >= db ? a : b;
    });
  }

  static String _radarSentence({
    required String label,
    required NormSide side,
    required String ability,
  }) {
    return '雷达维「$label」${_comparePhrase(side, 0)}，'
        '${_abilityPhrase(side: side, higherIsBetter: true, ability: ability, slot: 0)}。';
  }

  static String _behaviorSentence({
    required String name,
    required NormSide side,
    required bool higherIsBetter,
    required String ability,
  }) {
    return '行为上，$name${_comparePhrase(side, 1)}，'
        '${_abilityPhrase(side: side, higherIsBetter: higherIsBetter, ability: ability, slot: 1)}。';
  }

  static String _eegSentence({
    required String markerName,
    required NormSide side,
    required bool higherIsBetter,
    required String ability,
  }) {
    return '脑电侧，$markerName${_comparePhrase(side, 2)}，'
        '${_abilityPhrase(side: side, higherIsBetter: higherIsBetter, ability: ability, slot: 2)}。';
  }

  /// 主文：雷达 + 行为（句式不同）
  static String primary({
    required List<DisplayRadarAxis> axes,
    required Map<String, String> radarAbility,
    required String behaviorName,
    required double behaviorRaw,
    required double behaviorMean,
    required double behaviorSd,
    required bool behaviorHigherIsBetter,
    required String behaviorAbility,
    Set<String> avoidRadarLabels = const {},
    String? radarAbilityFallback,
  }) {
    final axis = pickRadarAxis(axes, avoidLabels: avoidRadarLabels);
    final ability = radarAbility[axis.label] ??
        radarAbilityFallback ??
        axis.label;
    final radar = _radarSentence(
      label: axis.label,
      side: sideFromRadarScore(axis.score),
      ability: ability,
    );
    final behavior = _behaviorSentence(
      name: behaviorName,
      side: sideFromRaw(
        behaviorRaw,
        mean: behaviorMean,
        sd: behaviorSd,
      ),
      higherIsBetter: behaviorHigherIsBetter,
      ability: behaviorAbility,
    );
    return '$radar$behavior';
  }

  /// 脑电第三句（再换一套说法）；无数据时短句
  static String eeg({
    required bool hasEeg,
    required String markerName,
    required NormSide side,
    required bool higherIsBetter,
    required String ability,
  }) {
    if (!hasEeg) {
      return '脑电侧本次没有可用记录，神经层面只好先空着，前面主要看行为和雷达。';
    }
    return _eegSentence(
      markerName: markerName,
      side: side,
      higherIsBetter: higherIsBetter,
      ability: ability,
    );
  }

  static NormSide eegSideFromResult(ParadigmDisplayEegResult? result) {
    if (result == null) return NormSide.near;
    final late = result.topoLate['Fz'];
    final early = result.topoEarly['Fz'];
    return sideFromTopoIntensity(late ?? early);
  }
}
