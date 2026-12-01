/// 被试向说明文案辅助：把毫秒、Block、scheduleSummary 等转成可读中文。
class ParadigmTutorialCopy {
  ParadigmTutorialCopy._();

  static String durationMs(int ms) {
    if (ms <= 0) return '不限时';
    if (ms >= 1000) {
      final sec = ms / 1000;
      if (sec == sec.roundToDouble()) {
        return '${sec.toInt()} 秒';
      }
      return '${sec.toStringAsFixed(1)} 秒';
    }
    return '$ms 毫秒';
  }

  static String durationRangeMs(int minMs, int maxMs) {
    if (minMs == maxMs) return durationMs(minMs);
    return '${durationMs(minMs)}～${durationMs(maxMs)}';
  }

  /// 有教学视频时，说明页 2～3 条要点即可（细节在视频与练习中）。
  static const videoBriefFooter = '详细操作请观看接下来的教学视频。';

  static List<String> stepsWithTeachingVideo(List<String> brief) =>
      [...brief, videoBriefFooter];

  static String practiceThenFormal({
    required bool enablePractice,
    required int practiceCount,
    required int formalCount,
    String unit = '次',
  }) {
    if (!enablePractice || practiceCount <= 0) {
      return '正式测试约 $formalCount $unit。';
    }
    return '先做练习（约 $practiceCount $unit），再做正式测试（约 $formalCount $unit）。';
  }

  static String sessionSegments(int totalBlocks) {
    if (totalBlocks <= 1) {
      return '全程连续进行；中间可能会提示短暂休息。';
    }
    return '正式部分约分 $totalBlocks 段；每段结束后可休息，按提示继续即可。';
  }

  static String respondWithin(int windowMs) {
    if (windowMs <= 0) return '没有时间限制，想清楚再操作即可。';
    return '请在${durationMs(windowMs)}内完成按键。';
  }

  static List<String> nbackMatchRules({
    required List<int> levels,
    required String zeroBackTargetLetter,
    int? practiceNLevel,
  }) {
    final rules = <String>[];
    if (levels.contains(0)) {
      rules.add('若当前字母是「$zeroBackTargetLetter」→ 按【匹配】（与上一个字母无关）。');
    }
    if (levels.contains(1)) {
      rules.add('若当前字母与「上一个」字母相同 → 按【匹配】。');
    }
    if (levels.contains(2)) {
      rules.add('若当前字母与「上上个」字母相同 → 按【匹配】。');
    }
    if (levels.any((n) => n >= 3)) {
      for (final n in levels.where((x) => x >= 3)) {
        rules.add('若当前字母与「往前数第 $n 个」字母相同 → 按【匹配】。');
      }
    }
    rules.add('其它情况 → 不要按【匹配】。');
    if (practiceNLevel != null) {
      final practiceLabel = switch (practiceNLevel) {
        0 => '字母「$zeroBackTargetLetter」',
        1 => '「上一个」字母相同',
        2 => '「上上个」字母相同',
        _ => '往前数第 $practiceNLevel 个字母相同',
      };
      rules.add('练习阶段按：$practiceLabel 时按【匹配】（与正式规则一致）。');
    }
    return rules;
  }
}
