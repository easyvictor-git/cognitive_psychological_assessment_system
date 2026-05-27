import 'dart:math';

/// Flanker 箭头冲突 — Block × SOA（注视点）阶梯

enum FlankerDifficultyScheduleMode { gradient, single, customList }

enum FlankerDirection { left, right }

class FlankerTrialSpec {
  final bool isPractice;
  final int blockIndex;
  final int soaMs;
  final FlankerDirection centerDirection;
  final bool isCongruent;
  final String arrowPattern;
  final int trialSeed;

  const FlankerTrialSpec({
    required this.isPractice,
    required this.blockIndex,
    required this.soaMs,
    required this.centerDirection,
    required this.isCongruent,
    required this.arrowPattern,
    required this.trialSeed,
  });

  String get condition => isCongruent ? 'congruent' : 'incongruent';
}

class FlankerTaskConfig {
  FlankerDifficultyScheduleMode difficultyScheduleMode;
  int minSoaMs;
  int maxSoaMs;
  int soaStep;
  int trialsPerDifficultyLevel;
  int singleSoaMs;
  int singleTrialCountPerBlock;
  List<int> customSoaLevels;

  int totalBlocks;
  double incongruentRatio;
  bool enablePractice;
  int practiceTrials;
  int practiceSoaMs;
  bool practiceShowFeedback;
  bool formalShowFeedback;

  int isiDurationMs;
  int responseWindowMs;

  String presetLabel;

  FlankerTaskConfig({
    this.difficultyScheduleMode = FlankerDifficultyScheduleMode.single,
    this.minSoaMs = 400,
    this.maxSoaMs = 200,
    this.soaStep = 100,
    this.trialsPerDifficultyLevel = 24,
    this.singleSoaMs = 200,
    this.singleTrialCountPerBlock = 72,
    List<int>? customSoaLevels,
    this.totalBlocks = 1,
    this.incongruentRatio = 0.5,
    this.enablePractice = true,
    this.practiceTrials = 8,
    this.practiceSoaMs = 200,
    this.practiceShowFeedback = true,
    this.formalShowFeedback = false,
    this.isiDurationMs = 500,
    this.responseWindowMs = 1500,
    this.presetLabel = '',
  }) : customSoaLevels = customSoaLevels ?? [400, 300, 200];

  List<int> resolveDifficultyLevels() {
    switch (difficultyScheduleMode) {
      case FlankerDifficultyScheduleMode.single:
        return [singleSoaMs];
      case FlankerDifficultyScheduleMode.customList:
        if (customSoaLevels.isEmpty) return [200];
        return customSoaLevels.toSet().toList()..sort();
      case FlankerDifficultyScheduleMode.gradient:
        var minS = minSoaMs;
        var maxS = maxSoaMs;
        if (minS < maxS) {
          final t = minS;
          minS = maxS;
          maxS = t;
        }
        final step = soaStep < 1 ? 1 : soaStep;
        final levels = <int>[];
        for (var s = minS; s >= maxS; s -= step) {
          levels.add(s);
        }
        return levels.isEmpty ? [200] : levels;
    }
  }

  int get trialsPerBlockLadder {
    switch (difficultyScheduleMode) {
      case FlankerDifficultyScheduleMode.single:
        return singleTrialCountPerBlock;
      case FlankerDifficultyScheduleMode.gradient:
      case FlankerDifficultyScheduleMode.customList:
        return resolveDifficultyLevels().length * trialsPerDifficultyLevel;
    }
  }

  int get formalTrialCount => trialsPerBlockLadder * totalBlocks.clamp(1, 20);
  int get practiceTrialCount => enablePractice ? practiceTrials : 0;
  int get totalTrialCount => practiceTrialCount + formalTrialCount;

  String get difficultyScheduleSummary {
    switch (difficultyScheduleMode) {
      case FlankerDifficultyScheduleMode.single:
        return 'SOA(注视) ${singleSoaMs}ms × $singleTrialCountPerBlock 试/Block';
      case FlankerDifficultyScheduleMode.gradient:
        return 'SOA ${minSoaMs}→${maxSoaMs}ms 步长$soaStep，每级 $trialsPerDifficultyLevel 试';
      case FlankerDifficultyScheduleMode.customList:
        return 'SOA ${resolveDifficultyLevels().join("→")}ms，每级 $trialsPerDifficultyLevel 试';
    }
  }

  String get scheduleSummary =>
      '$difficultyScheduleSummary · 不一致 ${(incongruentRatio * 100).round()}% · '
      '反应窗 ${responseWindowMs}ms · 正式 $formalTrialCount 试'
      '${enablePractice ? " + 练习 $practiceTrials" : ""}';

  List<FlankerTrialSpec> buildFullSchedule({int? shuffleSeed}) {
    final rng = Random(shuffleSeed ?? DateTime.now().millisecondsSinceEpoch);
    final list = <FlankerTrialSpec>[];

    if (enablePractice) {
      list.addAll(_generateTrials(
        count: practiceTrials,
        isPractice: true,
        blockIndex: 0,
        soaMs: practiceSoaMs,
        rng: rng,
      ));
    }

    final blocks = totalBlocks.clamp(1, 20);
    final levels = resolveDifficultyLevels();
    for (var b = 1; b <= blocks; b++) {
      for (final soa in levels) {
        list.addAll(_generateTrials(
          count: difficultyScheduleMode == FlankerDifficultyScheduleMode.single
              ? singleTrialCountPerBlock
              : trialsPerDifficultyLevel,
          isPractice: false,
          blockIndex: b,
          soaMs: soa,
          rng: rng,
        ));
      }
    }
    return list;
  }

  List<FlankerTrialSpec> _generateTrials({
    required int count,
    required bool isPractice,
    required int blockIndex,
    required int soaMs,
    required Random rng,
  }) {
    if (count <= 0) return [];
    final nIncong = (count * incongruentRatio).round().clamp(0, count);
    final nCong = count - nIncong;
    final specs = <FlankerTrialSpec>[];
    for (var i = 0; i < nCong; i++) {
      specs.add(_randomTrial(true, isPractice, blockIndex, soaMs, rng));
    }
    for (var i = 0; i < nIncong; i++) {
      specs.add(_randomTrial(false, isPractice, blockIndex, soaMs, rng));
    }
    specs.shuffle(rng);
    return specs;
  }

  FlankerTrialSpec _randomTrial(
    bool congruent,
    bool isPractice,
    int blockIndex,
    int soaMs,
    Random rng,
  ) {
    final center = rng.nextBool() ? FlankerDirection.left : FlankerDirection.right;
    final centerChar = center == FlankerDirection.left ? '<' : '>';
    final flankChar = congruent ? centerChar : (center == FlankerDirection.left ? '>' : '<');
    final pattern = '$flankChar$flankChar$centerChar$flankChar$flankChar';
    return FlankerTrialSpec(
      isPractice: isPractice,
      blockIndex: blockIndex,
      soaMs: soaMs,
      centerDirection: center,
      isCongruent: congruent,
      arrowPattern: pattern,
      trialSeed: rng.nextInt(1 << 31),
    );
  }

  Map<String, dynamic> toJson() => {
        'difficultyScheduleMode': difficultyScheduleMode.name,
        'minSoaMs': minSoaMs,
        'maxSoaMs': maxSoaMs,
        'soaStep': soaStep,
        'trialsPerDifficultyLevel': trialsPerDifficultyLevel,
        'singleSoaMs': singleSoaMs,
        'singleTrialCountPerBlock': singleTrialCountPerBlock,
        'customSoaLevels': customSoaLevels,
        'totalBlocks': totalBlocks,
        'incongruentRatio': incongruentRatio,
        'enablePractice': enablePractice,
        'practiceTrials': practiceTrials,
        'practiceSoaMs': practiceSoaMs,
        'practiceShowFeedback': practiceShowFeedback,
        'formalShowFeedback': formalShowFeedback,
        'isiDurationMs': isiDurationMs,
        'responseWindowMs': responseWindowMs,
        'presetLabel': presetLabel,
      };

  factory FlankerTaskConfig.fromJson(Map<String, dynamic> json) {
    final modeStr = json['difficultyScheduleMode'] as String?;
    final mode = modeStr != null
        ? FlankerDifficultyScheduleMode.values.firstWhere(
            (e) => e.name == modeStr,
            orElse: () => FlankerDifficultyScheduleMode.single,
          )
        : FlankerDifficultyScheduleMode.single;
    return FlankerTaskConfig(
      difficultyScheduleMode: mode,
      minSoaMs: (json['minSoaMs'] as num?)?.toInt() ?? 400,
      maxSoaMs: (json['maxSoaMs'] as num?)?.toInt() ?? 200,
      soaStep: (json['soaStep'] as num?)?.toInt() ?? 100,
      trialsPerDifficultyLevel: (json['trialsPerDifficultyLevel'] as num?)?.toInt() ?? 24,
      singleSoaMs: (json['singleSoaMs'] as num?)?.toInt() ?? 200,
      singleTrialCountPerBlock: (json['singleTrialCountPerBlock'] as num?)?.toInt() ?? 72,
      customSoaLevels: (json['customSoaLevels'] as List?)?.map((e) => (e as num).toInt()).toList() ?? [400, 300, 200],
      totalBlocks: (json['totalBlocks'] as num?)?.toInt() ?? 1,
      incongruentRatio: (json['incongruentRatio'] as num?)?.toDouble() ?? 0.5,
      enablePractice: json['enablePractice'] as bool? ?? true,
      practiceTrials: (json['practiceTrials'] as num?)?.toInt() ?? 8,
      practiceSoaMs: (json['practiceSoaMs'] as num?)?.toInt() ?? 200,
      practiceShowFeedback: json['practiceShowFeedback'] as bool? ?? true,
      formalShowFeedback: json['formalShowFeedback'] as bool? ?? false,
      isiDurationMs: (json['isiDurationMs'] as num?)?.toInt() ?? 500,
      responseWindowMs: (json['responseWindowMs'] as num?)?.toInt() ?? 1500,
      presetLabel: json['presetLabel'] as String? ?? '',
    );
  }

  void applyPreset(FlankerTaskConfig preset) {
    final c = FlankerTaskConfig.fromJson(preset.toJson());
    difficultyScheduleMode = c.difficultyScheduleMode;
    minSoaMs = c.minSoaMs;
    maxSoaMs = c.maxSoaMs;
    soaStep = c.soaStep;
    trialsPerDifficultyLevel = c.trialsPerDifficultyLevel;
    singleSoaMs = c.singleSoaMs;
    singleTrialCountPerBlock = c.singleTrialCountPerBlock;
    customSoaLevels = List<int>.from(c.customSoaLevels);
    totalBlocks = c.totalBlocks;
    incongruentRatio = c.incongruentRatio;
    enablePractice = c.enablePractice;
    practiceTrials = c.practiceTrials;
    practiceSoaMs = c.practiceSoaMs;
    practiceShowFeedback = c.practiceShowFeedback;
    formalShowFeedback = c.formalShowFeedback;
    isiDurationMs = c.isiDurationMs;
    responseWindowMs = c.responseWindowMs;
    presetLabel = preset.presetLabel;
  }
}

class FlankerPresets {
  FlankerPresets._();

  static FlankerTaskConfig behavioralStandard() => FlankerTaskConfig(
        presetLabel: '行为学标准(C组)',
        difficultyScheduleMode: FlankerDifficultyScheduleMode.single,
        singleSoaMs: 200,
        singleTrialCountPerBlock: 72,
        totalBlocks: 1,
        incongruentRatio: 0.5,
        practiceTrials: 8,
        responseWindowMs: 1500,
      );

  static FlankerTaskConfig erpFrontal5ch() => FlankerTaskConfig(
        presetLabel: 'ERP前额探索',
        difficultyScheduleMode: FlankerDifficultyScheduleMode.gradient,
        minSoaMs: 400,
        maxSoaMs: 200,
        soaStep: 100,
        trialsPerDifficultyLevel: 32,
        totalBlocks: 2,
        incongruentRatio: 0.5,
        practiceTrials: 12,
      );

  static FlankerTaskConfig quickDebug() => FlankerTaskConfig(
        presetLabel: '快速调试',
        difficultyScheduleMode: FlankerDifficultyScheduleMode.single,
        singleTrialCountPerBlock: 24,
        practiceTrials: 4,
      );

  static List<FlankerTaskConfig> all() => [
        behavioralStandard(),
        erpFrontal5ch(),
        quickDebug(),
      ];
}
