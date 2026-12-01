import 'dart:math';

/// IGT 决策 · Block × 惩罚清晰度阶梯

enum IgtDifficultyScheduleMode { gradient, single, customList }

class IgtChoiceSpec {
  final bool isPractice;
  final int blockIndex;
  final int choiceIndex;
  final double penaltyClarity;
  final int trialSeed;

  const IgtChoiceSpec({
    required this.isPractice,
    required this.blockIndex,
    required this.choiceIndex,
    required this.penaltyClarity,
    required this.trialSeed,
  });
}

class IgtPayoff {
  final int reward;
  final int penalty;
  const IgtPayoff(this.reward, this.penalty);

  int get net => reward - penalty;
}

/// 公开文献中最常用的 10 张牌收益表。每副牌按自己的抽取次数推进并循环，
/// 保留 A/C 高频小惩罚、B/D 低频大惩罚及 A/B 长期亏损、C/D 长期获利。
const Map<String, List<int>> kIgtClassicPenaltySchedule = {
  'A': [0, 0, 150, 0, 300, 0, 200, 0, 250, 350],
  'B': [0, 0, 0, 0, 0, 0, 0, 0, 1250, 0],
  'C': [0, 0, 50, 0, 50, 0, 50, 0, 50, 50],
  'D': [0, 0, 0, 0, 0, 0, 0, 0, 0, 250],
};

class IgtTaskConfig {
  IgtDifficultyScheduleMode difficultyScheduleMode;
  double minPenaltyClarity;
  double maxPenaltyClarity;
  double clarityStep;
  int choicesPerClarityLevel;
  int singleChoiceCount;
  double singlePenaltyClarity;
  List<double> customClarityLevels;
  int totalBlocks;

  int startingMoney;
  int baseWinBad;
  int baseWinGood;
  double punishProbability;

  bool enablePractice;
  int practiceChoices;
  double practicePenaltyClarity;

  bool useClassicPayoffSchedule;
  int feedbackDurationMs;
  bool hideFormalProgress;
  int maxDrawsPerDeck;

  String presetLabel;

  IgtTaskConfig({
    this.difficultyScheduleMode = IgtDifficultyScheduleMode.single,
    this.minPenaltyClarity = 3.0,
    this.maxPenaltyClarity = 2.0,
    this.clarityStep = 0.5,
    this.choicesPerClarityLevel = 100,
    this.singleChoiceCount = 100,
    this.singlePenaltyClarity = 2.0,
    List<double>? customClarityLevels,
    this.totalBlocks = 1,
    this.startingMoney = 2000,
    this.baseWinBad = 100,
    this.baseWinGood = 50,
    this.punishProbability = 0.5,
    this.enablePractice = true,
    this.practiceChoices = 10,
    this.practicePenaltyClarity = 3.0,
    this.useClassicPayoffSchedule = false,
    this.feedbackDurationMs = 900,
    this.hideFormalProgress = false,
    this.maxDrawsPerDeck = 40,
    this.presetLabel = '',
  }) : customClarityLevels = customClarityLevels ?? [2.0];

  List<double> resolveDifficultyLevels() {
    switch (difficultyScheduleMode) {
      case IgtDifficultyScheduleMode.single:
        return [singlePenaltyClarity];
      case IgtDifficultyScheduleMode.customList:
        if (customClarityLevels.isEmpty) return [2.0];
        return customClarityLevels.toSet().toList()..sort();
      case IgtDifficultyScheduleMode.gradient:
        var minC = minPenaltyClarity;
        var maxC = maxPenaltyClarity;
        if (minC < maxC) {
          final t = minC;
          minC = maxC;
          maxC = t;
        }
        final step = clarityStep <= 0 ? 0.5 : clarityStep;
        final levels = <double>[];
        for (var c = minC; c >= maxC - 0.01; c -= step) {
          levels.add(double.parse(c.toStringAsFixed(2)));
        }
        return levels.isEmpty ? [2.0] : levels;
    }
  }

  int get choicesPerBlockLadder {
    switch (difficultyScheduleMode) {
      case IgtDifficultyScheduleMode.single:
        return singleChoiceCount;
      case IgtDifficultyScheduleMode.gradient:
      case IgtDifficultyScheduleMode.customList:
        return resolveDifficultyLevels().length * choicesPerClarityLevel;
    }
  }

  int get formalChoiceCount => choicesPerBlockLadder * totalBlocks.clamp(1, 20);
  int get practiceChoiceCount => enablePractice ? practiceChoices : 0;
  int get totalChoiceCount => practiceChoiceCount + formalChoiceCount;

  IgtPayoff payoffForDeck(String deckId, int zeroBasedDeckDrawIndex) {
    if (useClassicPayoffSchedule) {
      final penaltySchedule = kIgtClassicPenaltySchedule[deckId] ?? const [0];
      final reward = deckId == 'A' || deckId == 'B' ? 100 : 50;
      final penalty =
          penaltySchedule[zeroBasedDeckDrawIndex % penaltySchedule.length];
      return IgtPayoff(reward, penalty);
    }
    return const IgtPayoff(0, 0);
  }

  String get scheduleSummary => useClassicPayoffSchedule
      ? '经典四牌堆固定收益表 · 正式 $formalChoiceCount 选 · 不提前公开牌堆规则'
      : '惩罚清晰度 ${resolveDifficultyLevels().join("→")} · 正式 $formalChoiceCount 选（$totalBlocks Block）'
          '${enablePractice ? " + 练习 $practiceChoices" : ""}';

  List<IgtChoiceSpec> buildFullSchedule({int? shuffleSeed}) {
    final rng = Random(shuffleSeed ?? DateTime.now().millisecondsSinceEpoch);
    final list = <IgtChoiceSpec>[];

    if (enablePractice) {
      for (var i = 0; i < practiceChoices; i++) {
        list.add(IgtChoiceSpec(
          isPractice: true,
          blockIndex: 0,
          choiceIndex: i,
          penaltyClarity: practicePenaltyClarity,
          trialSeed: rng.nextInt(1 << 31),
        ));
      }
    }

    final blocks = totalBlocks.clamp(1, 20);
    final levels = resolveDifficultyLevels();
    for (var b = 1; b <= blocks; b++) {
      for (final clarity in levels) {
        final count = difficultyScheduleMode == IgtDifficultyScheduleMode.single
            ? singleChoiceCount
            : choicesPerClarityLevel;
        for (var i = 0; i < count; i++) {
          list.add(IgtChoiceSpec(
            isPractice: false,
            blockIndex: b,
            choiceIndex: i,
            penaltyClarity: clarity,
            trialSeed: rng.nextInt(1 << 31),
          ));
        }
      }
    }
    return list;
  }

  Map<String, dynamic> toJson() => {
        'difficultyScheduleMode': difficultyScheduleMode.name,
        'minPenaltyClarity': minPenaltyClarity,
        'maxPenaltyClarity': maxPenaltyClarity,
        'clarityStep': clarityStep,
        'choicesPerClarityLevel': choicesPerClarityLevel,
        'singleChoiceCount': singleChoiceCount,
        'singlePenaltyClarity': singlePenaltyClarity,
        'customClarityLevels': customClarityLevels,
        'totalBlocks': totalBlocks,
        'startingMoney': startingMoney,
        'baseWinBad': baseWinBad,
        'baseWinGood': baseWinGood,
        'punishProbability': punishProbability,
        'enablePractice': enablePractice,
        'practiceChoices': practiceChoices,
        'practicePenaltyClarity': practicePenaltyClarity,
        'useClassicPayoffSchedule': useClassicPayoffSchedule,
        'feedbackDurationMs': feedbackDurationMs,
        'hideFormalProgress': hideFormalProgress,
        'maxDrawsPerDeck': maxDrawsPerDeck,
        'presetLabel': presetLabel,
      };

  factory IgtTaskConfig.fromJson(Map<String, dynamic> json) {
    final mode = IgtDifficultyScheduleMode.values.firstWhere(
      (e) => e.name == json['difficultyScheduleMode'],
      orElse: () => IgtDifficultyScheduleMode.single,
    );
    return IgtTaskConfig(
      difficultyScheduleMode: mode,
      minPenaltyClarity: (json['minPenaltyClarity'] as num?)?.toDouble() ?? 3.0,
      maxPenaltyClarity: (json['maxPenaltyClarity'] as num?)?.toDouble() ?? 2.0,
      clarityStep: (json['clarityStep'] as num?)?.toDouble() ?? 0.5,
      choicesPerClarityLevel:
          (json['choicesPerClarityLevel'] as num?)?.toInt() ?? 100,
      singleChoiceCount: (json['singleChoiceCount'] as num?)?.toInt() ?? 100,
      singlePenaltyClarity:
          (json['singlePenaltyClarity'] as num?)?.toDouble() ?? 2.0,
      customClarityLevels: (json['customClarityLevels'] as List?)
              ?.map((e) => (e as num).toDouble())
              .toList() ??
          [2.0],
      totalBlocks: (json['totalBlocks'] as num?)?.toInt() ?? 1,
      startingMoney: (json['startingMoney'] as num?)?.toInt() ?? 2000,
      baseWinBad: (json['baseWinBad'] as num?)?.toInt() ?? 100,
      baseWinGood: (json['baseWinGood'] as num?)?.toInt() ?? 50,
      punishProbability: (json['punishProbability'] as num?)?.toDouble() ?? 0.5,
      enablePractice: json['enablePractice'] as bool? ?? true,
      practiceChoices: (json['practiceChoices'] as num?)?.toInt() ?? 10,
      practicePenaltyClarity:
          (json['practicePenaltyClarity'] as num?)?.toDouble() ?? 3.0,
      useClassicPayoffSchedule:
          json['useClassicPayoffSchedule'] as bool? ?? false,
      feedbackDurationMs: (json['feedbackDurationMs'] as num?)?.toInt() ?? 900,
      hideFormalProgress: json['hideFormalProgress'] as bool? ?? false,
      maxDrawsPerDeck: (json['maxDrawsPerDeck'] as num?)?.toInt() ?? 40,
      presetLabel: json['presetLabel'] as String? ?? '',
    );
  }

  void applyPreset(IgtTaskConfig preset) {
    final c = IgtTaskConfig.fromJson(preset.toJson());
    difficultyScheduleMode = c.difficultyScheduleMode;
    minPenaltyClarity = c.minPenaltyClarity;
    maxPenaltyClarity = c.maxPenaltyClarity;
    clarityStep = c.clarityStep;
    choicesPerClarityLevel = c.choicesPerClarityLevel;
    singleChoiceCount = c.singleChoiceCount;
    singlePenaltyClarity = c.singlePenaltyClarity;
    customClarityLevels = List<double>.from(c.customClarityLevels);
    totalBlocks = c.totalBlocks;
    startingMoney = c.startingMoney;
    baseWinBad = c.baseWinBad;
    baseWinGood = c.baseWinGood;
    punishProbability = c.punishProbability;
    enablePractice = c.enablePractice;
    practiceChoices = c.practiceChoices;
    practicePenaltyClarity = c.practicePenaltyClarity;
    useClassicPayoffSchedule = c.useClassicPayoffSchedule;
    feedbackDurationMs = c.feedbackDurationMs;
    hideFormalProgress = c.hideFormalProgress;
    maxDrawsPerDeck = c.maxDrawsPerDeck;
    presetLabel = preset.presetLabel;
  }
}

class IgtPresets {
  IgtPresets._();

  static IgtTaskConfig behavioralStandard() => IgtTaskConfig(
        presetLabel: '经典IGT研究版',
        singlePenaltyClarity: 2.0,
        singleChoiceCount: 100,
        totalBlocks: 1,
        enablePractice: false,
        practiceChoices: 0,
        useClassicPayoffSchedule: true,
        feedbackDurationMs: 900,
        hideFormalProgress: true,
        maxDrawsPerDeck: 40,
      );

  static IgtTaskConfig classicResearch() => behavioralStandard();

  static IgtTaskConfig erpExploration() => IgtTaskConfig(
        presetLabel: 'ERP探索',
        difficultyScheduleMode: IgtDifficultyScheduleMode.gradient,
        minPenaltyClarity: 3.0,
        maxPenaltyClarity: 2.0,
        clarityStep: 0.5,
        choicesPerClarityLevel: 120,
        totalBlocks: 2,
      );

  static IgtTaskConfig quickDebug() => IgtTaskConfig(
        presetLabel: '快速调试',
        singleChoiceCount: 20,
        enablePractice: false,
        practiceChoices: 0,
        useClassicPayoffSchedule: true,
      );

  static List<IgtTaskConfig> all() =>
      [behavioralStandard(), erpExploration(), quickDebug()];
}
