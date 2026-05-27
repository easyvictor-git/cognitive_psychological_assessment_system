import 'dart:math';

/// Dot-Probe 注意偏向 · Block × 刺激时长阶梯

enum DotProbeDifficultyScheduleMode { gradient, single, customList }

enum DotProbeSide { left, right }

const List<String> kDotProbeEmotionalWords = [
  '痛苦', '失败', '死亡', '孤独', '窒息', '绝望', '焦虑',
];

const List<String> kDotProbeNeutralWords = [
  '桌子', '窗帘', '走路', '纸张', '金属', '日历', '电梯',
];

class DotProbeTrialSpec {
  final bool isPractice;
  final int blockIndex;
  final int stimDurationMs;
  final int responseWindowMs;
  final String emotionalWord;
  final String neutralWord;
  final DotProbeSide emotionalSide;
  final DotProbeSide probeSide;
  final bool isCongruent;
  final int trialSeed;

  const DotProbeTrialSpec({
    required this.isPractice,
    required this.blockIndex,
    required this.stimDurationMs,
    required this.responseWindowMs,
    required this.emotionalWord,
    required this.neutralWord,
    required this.emotionalSide,
    required this.probeSide,
    required this.isCongruent,
    required this.trialSeed,
  });

  String get condition => isCongruent ? 'congruent' : 'incongruent';
}

class DotProbeTaskConfig {
  DotProbeDifficultyScheduleMode difficultyScheduleMode;
  int minStimDurationMs;
  int maxStimDurationMs;
  int stimDurationStepMs;
  int trialsPerDifficultyLevel;
  int singleStimDurationMs;
  int singleTrialCountPerBlock;
  List<int> customStimDurationsMs;

  int totalBlocks;
  double congruentRatio;
  int responseWindowMs;
  int fixationDurationMs;
  int isiDurationMs;
  double probeOpacity;

  bool enablePractice;
  int practiceTrials;
  int practiceStimDurationMs;
  bool practiceShowFeedback;
  bool formalShowFeedback;

  String presetLabel;

  DotProbeTaskConfig({
    this.difficultyScheduleMode = DotProbeDifficultyScheduleMode.single,
    this.minStimDurationMs = 750,
    this.maxStimDurationMs = 500,
    this.stimDurationStepMs = 125,
    this.trialsPerDifficultyLevel = 40,
    this.singleStimDurationMs = 500,
    this.singleTrialCountPerBlock = 80,
    List<int>? customStimDurationsMs,
    this.totalBlocks = 1,
    this.congruentRatio = 0.5,
    this.responseWindowMs = 1500,
    this.fixationDurationMs = 500,
    this.isiDurationMs = 500,
    this.probeOpacity = 1.0,
    this.enablePractice = true,
    this.practiceTrials = 8,
    this.practiceStimDurationMs = 750,
    this.practiceShowFeedback = true,
    this.formalShowFeedback = false,
    this.presetLabel = '',
  }) : customStimDurationsMs = customStimDurationsMs ?? [750, 500];

  List<int> resolveDifficultyLevels() {
    switch (difficultyScheduleMode) {
      case DotProbeDifficultyScheduleMode.single:
        return [singleStimDurationMs];
      case DotProbeDifficultyScheduleMode.customList:
        if (customStimDurationsMs.isEmpty) return [500];
        return customStimDurationsMs.toSet().toList()..sort();
      case DotProbeDifficultyScheduleMode.gradient:
        var minS = minStimDurationMs;
        var maxS = maxStimDurationMs;
        if (minS < maxS) {
          final t = minS;
          minS = maxS;
          maxS = t;
        }
        final step = stimDurationStepMs < 1 ? 1 : stimDurationStepMs;
        final levels = <int>[];
        for (var s = minS; s >= maxS; s -= step) {
          levels.add(s);
        }
        return levels.isEmpty ? [500] : levels;
    }
  }

  int get trialsPerBlockLadder {
    switch (difficultyScheduleMode) {
      case DotProbeDifficultyScheduleMode.single:
        return singleTrialCountPerBlock;
      case DotProbeDifficultyScheduleMode.gradient:
      case DotProbeDifficultyScheduleMode.customList:
        return resolveDifficultyLevels().length * trialsPerDifficultyLevel;
    }
  }

  int get formalTrialCount => trialsPerBlockLadder * totalBlocks.clamp(1, 20);
  int get practiceTrialCount => enablePractice ? practiceTrials : 0;
  int get totalTrialCount => practiceTrialCount + formalTrialCount;

  double estimatedDurationMinutes() {
    final perTrial = fixationDurationMs + responseWindowMs + isiDurationMs;
    return (perTrial * totalTrialCount) / 60000.0;
  }

  String get difficultyScheduleSummary {
    switch (difficultyScheduleMode) {
      case DotProbeDifficultyScheduleMode.single:
        return '固定 ${singleStimDurationMs}ms 刺激 × $singleTrialCountPerBlock 试/Block';
      case DotProbeDifficultyScheduleMode.gradient:
        return '梯度 ${resolveDifficultyLevels().join("→")}ms，每级 $trialsPerDifficultyLevel 试';
      case DotProbeDifficultyScheduleMode.customList:
        return '自定义 ${resolveDifficultyLevels().join("→")}ms，每级 $trialsPerDifficultyLevel 试';
    }
  }

  String get scheduleSummary =>
      '$difficultyScheduleSummary · 一致 ${(congruentRatio * 100).round()}% · '
      '反应窗 ${responseWindowMs}ms · 正式 $formalTrialCount 试（$totalBlocks Block × $trialsPerBlockLadder）'
      '${enablePractice ? " + 练习 $practiceTrials" : ""}';

  List<DotProbeTrialSpec> buildFullSchedule({int? shuffleSeed}) {
    final rng = Random(shuffleSeed ?? DateTime.now().millisecondsSinceEpoch);
    final list = <DotProbeTrialSpec>[];

    if (enablePractice) {
      list.addAll(_generateTrials(
        count: practiceTrials,
        isPractice: true,
        blockIndex: 0,
        stimMs: practiceStimDurationMs,
        rng: rng,
      ));
    }

    final blocks = totalBlocks.clamp(1, 20);
    final levels = resolveDifficultyLevels();
    for (var b = 1; b <= blocks; b++) {
      for (final stimMs in levels) {
        final count = difficultyScheduleMode == DotProbeDifficultyScheduleMode.single
            ? singleTrialCountPerBlock
            : trialsPerDifficultyLevel;
        list.addAll(_generateTrials(
          count: count,
          isPractice: false,
          blockIndex: b,
          stimMs: stimMs,
          rng: rng,
        ));
      }
    }
    return list;
  }

  List<DotProbeTrialSpec> _generateTrials({
    required int count,
    required bool isPractice,
    required int blockIndex,
    required int stimMs,
    required Random rng,
  }) {
    if (count <= 0) return [];
    var nCong = (count * congruentRatio).round().clamp(0, count);
    var nIncong = count - nCong;
    final specs = <DotProbeTrialSpec>[];
    for (var i = 0; i < nCong; i++) {
      specs.add(_randomTrial(stimMs, true, isPractice, blockIndex, rng));
    }
    for (var i = 0; i < nIncong; i++) {
      specs.add(_randomTrial(stimMs, false, isPractice, blockIndex, rng));
    }
    specs.shuffle(rng);
    return specs;
  }

  DotProbeTrialSpec _randomTrial(
    int stimMs,
    bool congruent,
    bool isPractice,
    int blockIndex,
    Random rng,
  ) {
    final emoSide = rng.nextBool() ? DotProbeSide.left : DotProbeSide.right;
    final probeSide = congruent
        ? emoSide
        : (emoSide == DotProbeSide.left ? DotProbeSide.right : DotProbeSide.left);
    return DotProbeTrialSpec(
      isPractice: isPractice,
      blockIndex: blockIndex,
      stimDurationMs: stimMs,
      responseWindowMs: responseWindowMs,
      emotionalWord: kDotProbeEmotionalWords[rng.nextInt(kDotProbeEmotionalWords.length)],
      neutralWord: kDotProbeNeutralWords[rng.nextInt(kDotProbeNeutralWords.length)],
      emotionalSide: emoSide,
      probeSide: probeSide,
      isCongruent: congruent,
      trialSeed: rng.nextInt(1 << 31),
    );
  }

  Map<String, dynamic> toJson() => {
        'difficultyScheduleMode': difficultyScheduleMode.name,
        'minStimDurationMs': minStimDurationMs,
        'maxStimDurationMs': maxStimDurationMs,
        'stimDurationStepMs': stimDurationStepMs,
        'trialsPerDifficultyLevel': trialsPerDifficultyLevel,
        'singleStimDurationMs': singleStimDurationMs,
        'singleTrialCountPerBlock': singleTrialCountPerBlock,
        'customStimDurationsMs': customStimDurationsMs,
        'totalBlocks': totalBlocks,
        'congruentRatio': congruentRatio,
        'responseWindowMs': responseWindowMs,
        'fixationDurationMs': fixationDurationMs,
        'isiDurationMs': isiDurationMs,
        'probeOpacity': probeOpacity,
        'enablePractice': enablePractice,
        'practiceTrials': practiceTrials,
        'practiceStimDurationMs': practiceStimDurationMs,
        'practiceShowFeedback': practiceShowFeedback,
        'formalShowFeedback': formalShowFeedback,
        'presetLabel': presetLabel,
      };

  factory DotProbeTaskConfig.fromJson(Map<String, dynamic> json) {
    final modeStr = json['difficultyScheduleMode'] as String?;
    final mode = DotProbeDifficultyScheduleMode.values.firstWhere(
      (e) => e.name == modeStr,
      orElse: () => DotProbeDifficultyScheduleMode.single,
    );
    return DotProbeTaskConfig(
      difficultyScheduleMode: mode,
      minStimDurationMs: (json['minStimDurationMs'] as num?)?.toInt() ?? 750,
      maxStimDurationMs: (json['maxStimDurationMs'] as num?)?.toInt() ?? 500,
      stimDurationStepMs: (json['stimDurationStepMs'] as num?)?.toInt() ?? 125,
      trialsPerDifficultyLevel: (json['trialsPerDifficultyLevel'] as num?)?.toInt() ?? 40,
      singleStimDurationMs: (json['singleStimDurationMs'] as num?)?.toInt() ?? 500,
      singleTrialCountPerBlock: (json['singleTrialCountPerBlock'] as num?)?.toInt() ?? 80,
      customStimDurationsMs: (json['customStimDurationsMs'] as List?)
              ?.map((e) => (e as num).toInt())
              .toList() ??
          [750, 500],
      totalBlocks: (json['totalBlocks'] as num?)?.toInt() ?? 1,
      congruentRatio: (json['congruentRatio'] as num?)?.toDouble() ?? 0.5,
      responseWindowMs: (json['responseWindowMs'] as num?)?.toInt() ?? 1500,
      fixationDurationMs: (json['fixationDurationMs'] as num?)?.toInt() ?? 500,
      isiDurationMs: (json['isiDurationMs'] as num?)?.toInt() ?? 500,
      probeOpacity: (json['probeOpacity'] as num?)?.toDouble() ?? 1.0,
      enablePractice: json['enablePractice'] as bool? ?? true,
      practiceTrials: (json['practiceTrials'] as num?)?.toInt() ?? 8,
      practiceStimDurationMs: (json['practiceStimDurationMs'] as num?)?.toInt() ?? 750,
      practiceShowFeedback: json['practiceShowFeedback'] as bool? ?? true,
      formalShowFeedback: json['formalShowFeedback'] as bool? ?? false,
      presetLabel: json['presetLabel'] as String? ?? '',
    );
  }

  void applyPreset(DotProbeTaskConfig preset) {
    final c = DotProbeTaskConfig.fromJson(preset.toJson());
    difficultyScheduleMode = c.difficultyScheduleMode;
    minStimDurationMs = c.minStimDurationMs;
    maxStimDurationMs = c.maxStimDurationMs;
    stimDurationStepMs = c.stimDurationStepMs;
    trialsPerDifficultyLevel = c.trialsPerDifficultyLevel;
    singleStimDurationMs = c.singleStimDurationMs;
    singleTrialCountPerBlock = c.singleTrialCountPerBlock;
    customStimDurationsMs = List<int>.from(c.customStimDurationsMs);
    totalBlocks = c.totalBlocks;
    congruentRatio = c.congruentRatio;
    responseWindowMs = c.responseWindowMs;
    fixationDurationMs = c.fixationDurationMs;
    isiDurationMs = c.isiDurationMs;
    probeOpacity = c.probeOpacity;
    enablePractice = c.enablePractice;
    practiceTrials = c.practiceTrials;
    practiceStimDurationMs = c.practiceStimDurationMs;
    practiceShowFeedback = c.practiceShowFeedback;
    formalShowFeedback = c.formalShowFeedback;
    presetLabel = preset.presetLabel;
  }
}

class DotProbePresets {
  DotProbePresets._();

  static DotProbeTaskConfig behavioralStandard() => DotProbeTaskConfig(
        presetLabel: '行为学标准(C组)',
        difficultyScheduleMode: DotProbeDifficultyScheduleMode.single,
        singleStimDurationMs: 500,
        singleTrialCountPerBlock: 80,
        responseWindowMs: 1500,
        congruentRatio: 0.5,
        probeOpacity: 1.0,
        practiceTrials: 8,
      );

  static DotProbeTaskConfig erpFrontal5ch() => DotProbeTaskConfig(
        presetLabel: 'ERP前额探索',
        difficultyScheduleMode: DotProbeDifficultyScheduleMode.gradient,
        minStimDurationMs: 750,
        maxStimDurationMs: 500,
        stimDurationStepMs: 125,
        trialsPerDifficultyLevel: 60,
        totalBlocks: 2,
        responseWindowMs: 1500,
        isiDurationMs: 1200,
        practiceTrials: 12,
      );

  static DotProbeTaskConfig quickDebug() => DotProbeTaskConfig(
        presetLabel: '快速调试',
        singleTrialCountPerBlock: 16,
        practiceTrials: 4,
      );

  static List<DotProbeTaskConfig> all() => [
        behavioralStandard(),
        erpFrontal5ch(),
        quickDebug(),
      ];
}
