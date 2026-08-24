import 'dart:math';

/// WCST 卡片分类 · Block × 规则复杂度阶梯

enum WcstDifficultyScheduleMode { gradient, single, customList }

enum WcstAttributeColor { red, green, yellow, blue }

enum WcstAttributeShape { triangle, star, cross, circle }

enum WcstRule { color, shape, number }

class WcstCardSpec {
  final WcstAttributeColor color;
  final WcstAttributeShape shape;
  final int number;

  const WcstCardSpec(
      {required this.color, required this.shape, required this.number});

  bool matches(WcstCardSpec other, WcstRule rule) {
    switch (rule) {
      case WcstRule.color:
        return color == other.color;
      case WcstRule.shape:
        return shape == other.shape;
      case WcstRule.number:
        return number == other.number;
    }
  }

  Map<String, dynamic> toJson() => {
        'color': color.name,
        'shape': shape.name,
        'number': number,
      };
}

class WcstTrialSpec {
  final bool isPractice;
  final int blockIndex;
  final int cardIndex;
  final WcstCardSpec responseCard;
  final int deckSeed;

  const WcstTrialSpec({
    required this.isPractice,
    required this.blockIndex,
    required this.cardIndex,
    required this.responseCard,
    required this.deckSeed,
  });
}

class WcstTaskConfig {
  WcstDifficultyScheduleMode difficultyScheduleMode;
  int trialsPerDifficultyLevel;
  int singleMaxCards;
  List<int> customCardCounts;
  int totalBlocks;

  int ruleSwitchAfterCorrect;
  int feedbackDurationMs;
  int maxCategories;

  bool enablePractice;
  int practiceCards;
  bool practiceShowFeedback;
  bool formalShowFeedback;

  String presetLabel;

  WcstTaskConfig({
    this.difficultyScheduleMode = WcstDifficultyScheduleMode.single,
    this.trialsPerDifficultyLevel = 64,
    this.singleMaxCards = 64,
    List<int>? customCardCounts,
    this.totalBlocks = 1,
    this.ruleSwitchAfterCorrect = 10,
    this.feedbackDurationMs = 1000,
    this.maxCategories = 6,
    this.enablePractice = true,
    this.practiceCards = 8,
    this.practiceShowFeedback = true,
    this.formalShowFeedback = true,
    this.presetLabel = '',
  }) : customCardCounts = customCardCounts ?? [64];

  static const keyCards = [
    WcstCardSpec(
        color: WcstAttributeColor.red,
        shape: WcstAttributeShape.triangle,
        number: 1),
    WcstCardSpec(
        color: WcstAttributeColor.green,
        shape: WcstAttributeShape.star,
        number: 2),
    WcstCardSpec(
        color: WcstAttributeColor.yellow,
        shape: WcstAttributeShape.cross,
        number: 3),
    WcstCardSpec(
        color: WcstAttributeColor.blue,
        shape: WcstAttributeShape.circle,
        number: 4),
  ];

  List<int> resolveDifficultyLevels() {
    switch (difficultyScheduleMode) {
      case WcstDifficultyScheduleMode.single:
        return [singleMaxCards];
      case WcstDifficultyScheduleMode.customList:
        if (customCardCounts.isEmpty) return [64];
        return customCardCounts.toSet().toList()..sort();
      case WcstDifficultyScheduleMode.gradient:
        return [48, 64, 80];
    }
  }

  int get trialsPerBlockLadder {
    switch (difficultyScheduleMode) {
      case WcstDifficultyScheduleMode.single:
        return singleMaxCards;
      case WcstDifficultyScheduleMode.gradient:
      case WcstDifficultyScheduleMode.customList:
        return resolveDifficultyLevels().length * trialsPerDifficultyLevel;
    }
  }

  int get formalTrialCount => trialsPerBlockLadder * totalBlocks.clamp(1, 20);
  int get practiceTrialCount => enablePractice ? practiceCards : 0;

  String get scheduleSummary =>
      '规则切换 $ruleSwitchAfterCorrect 连对 · 反馈 ${feedbackDurationMs}ms · '
      '正式 $formalTrialCount 张（$totalBlocks Block）'
      '${enablePractice ? " + 练习 $practiceCards" : ""}';

  List<WcstTrialSpec> buildFullSchedule({int? shuffleSeed}) {
    final seed = shuffleSeed ?? DateTime.now().millisecondsSinceEpoch;
    final rng = Random(seed);
    final list = <WcstTrialSpec>[];

    if (enablePractice) {
      list.addAll(_generateDeck(
          count: practiceCards, isPractice: true, blockIndex: 0, rng: rng));
    }

    final blocks = totalBlocks.clamp(1, 20);
    final levels = resolveDifficultyLevels();
    for (var b = 1; b <= blocks; b++) {
      for (final cardCount in levels) {
        final count =
            difficultyScheduleMode == WcstDifficultyScheduleMode.single
                ? singleMaxCards
                : trialsPerDifficultyLevel.clamp(1, cardCount);
        list.addAll(_generateDeck(
            count: count, isPractice: false, blockIndex: b, rng: rng));
      }
    }
    return list;
  }

  List<WcstTrialSpec> _generateDeck({
    required int count,
    required bool isPractice,
    required int blockIndex,
    required Random rng,
  }) {
    return List.generate(count, (i) {
      return WcstTrialSpec(
        isPractice: isPractice,
        blockIndex: blockIndex,
        cardIndex: i,
        responseCard: WcstCardSpec(
          color: WcstAttributeColor.values[rng.nextInt(4)],
          shape: WcstAttributeShape.values[rng.nextInt(4)],
          number: rng.nextInt(4) + 1,
        ),
        deckSeed: rng.nextInt(1 << 31),
      );
    });
  }

  Map<String, dynamic> toJson() => {
        'difficultyScheduleMode': difficultyScheduleMode.name,
        'trialsPerDifficultyLevel': trialsPerDifficultyLevel,
        'singleMaxCards': singleMaxCards,
        'customCardCounts': customCardCounts,
        'totalBlocks': totalBlocks,
        'ruleSwitchAfterCorrect': ruleSwitchAfterCorrect,
        'feedbackDurationMs': feedbackDurationMs,
        'maxCategories': maxCategories,
        'enablePractice': enablePractice,
        'practiceCards': practiceCards,
        'practiceShowFeedback': practiceShowFeedback,
        'formalShowFeedback': formalShowFeedback,
        'presetLabel': presetLabel,
      };

  factory WcstTaskConfig.fromJson(Map<String, dynamic> json) {
    final mode = WcstDifficultyScheduleMode.values.firstWhere(
      (e) => e.name == json['difficultyScheduleMode'],
      orElse: () => WcstDifficultyScheduleMode.single,
    );
    return WcstTaskConfig(
      difficultyScheduleMode: mode,
      trialsPerDifficultyLevel:
          (json['trialsPerDifficultyLevel'] as num?)?.toInt() ?? 64,
      singleMaxCards: (json['singleMaxCards'] as num?)?.toInt() ?? 64,
      customCardCounts: (json['customCardCounts'] as List?)
              ?.map((e) => (e as num).toInt())
              .toList() ??
          [64],
      totalBlocks: (json['totalBlocks'] as num?)?.toInt() ?? 1,
      ruleSwitchAfterCorrect:
          (json['ruleSwitchAfterCorrect'] as num?)?.toInt() ?? 10,
      feedbackDurationMs: (json['feedbackDurationMs'] as num?)?.toInt() ?? 1000,
      maxCategories: (json['maxCategories'] as num?)?.toInt() ?? 6,
      enablePractice: json['enablePractice'] as bool? ?? true,
      practiceCards: (json['practiceCards'] as num?)?.toInt() ?? 8,
      practiceShowFeedback: json['practiceShowFeedback'] as bool? ?? true,
      formalShowFeedback: json['formalShowFeedback'] as bool? ?? true,
      presetLabel: json['presetLabel'] as String? ?? '',
    );
  }

  void applyPreset(WcstTaskConfig preset) {
    final c = WcstTaskConfig.fromJson(preset.toJson());
    difficultyScheduleMode = c.difficultyScheduleMode;
    trialsPerDifficultyLevel = c.trialsPerDifficultyLevel;
    singleMaxCards = c.singleMaxCards;
    customCardCounts = List<int>.from(c.customCardCounts);
    totalBlocks = c.totalBlocks;
    ruleSwitchAfterCorrect = c.ruleSwitchAfterCorrect;
    feedbackDurationMs = c.feedbackDurationMs;
    maxCategories = c.maxCategories;
    enablePractice = c.enablePractice;
    practiceCards = c.practiceCards;
    practiceShowFeedback = c.practiceShowFeedback;
    formalShowFeedback = c.formalShowFeedback;
    presetLabel = preset.presetLabel;
  }
}

class WcstPresets {
  WcstPresets._();

  /// 基础认知功能组合：在 64 卡短版逻辑上扩至 96 卡，以增加错误反馈事件。
  /// 600 ms 反馈保留反馈锁定分析；正式 ERP 仍按有效错误反馈数质控。
  static WcstTaskConfig basicBattery() => WcstTaskConfig(
        presetLabel: '基础版（约24分钟组合）',
        difficultyScheduleMode: WcstDifficultyScheduleMode.single,
        singleMaxCards: 96,
        totalBlocks: 1,
        ruleSwitchAfterCorrect: 10,
        feedbackDurationMs: 600,
        maxCategories: 6,
        practiceCards: 4,
        formalShowFeedback: true,
      );

  static WcstTaskConfig behavioralStandard() => WcstTaskConfig(
        presetLabel: '行为学标准(C组)',
        singleMaxCards: 64,
        ruleSwitchAfterCorrect: 10,
        feedbackDurationMs: 1000,
        practiceCards: 8,
      );

  static WcstTaskConfig erpExploration() => WcstTaskConfig(
        presetLabel: 'ERP探索',
        difficultyScheduleMode: WcstDifficultyScheduleMode.gradient,
        trialsPerDifficultyLevel: 48,
        totalBlocks: 2,
        feedbackDurationMs: 1000,
      );

  static WcstTaskConfig quickDebug() => WcstTaskConfig(
        presetLabel: '快速调试',
        singleMaxCards: 16,
        practiceCards: 4,
        ruleSwitchAfterCorrect: 3,
      );

  static List<WcstTaskConfig> all() => [
        basicBattery(),
        behavioralStandard(),
        erpExploration(),
        quickDebug(),
      ];
}
