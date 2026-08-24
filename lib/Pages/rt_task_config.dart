import 'dart:math';

/// CANTAB C 组：简单反应 60 试 + 选择反应 80 试，前期间 1000–3000 ms。
const Map<int, int> kRtCantabTrialsPerLevel = {1: 60, 2: 80};
const List<int> kRtCantabLevels = [1, 2];

enum RtDifficultyScheduleMode { gradient, single, customList }

class RtTrialSpec {
  final bool isPractice;
  final int blockIndex;
  /// 1=简单反应 SRT（按住起始键→图案出现→松手并触靶）；2=选择反应 CRT（五圆点其一）。
  final int difficultyLevel;
  final int foreperiodMs;
  /// CRT：图案出现的圆索引 0–4。
  final int? stimulusSlot;
  final int trialSeed;

  const RtTrialSpec({
    required this.isPractice,
    required this.blockIndex,
    required this.difficultyLevel,
    required this.foreperiodMs,
    this.stimulusSlot,
    required this.trialSeed,
  });

  bool get isChoice => difficultyLevel >= 2;
}

class RtTaskConfig {
  RtDifficultyScheduleMode difficultyScheduleMode;
  int minDifficultyLevel;
  int maxDifficultyLevel;
  int difficultyStep;
  int trialsPerDifficultyLevel;
  int singleDifficultyLevel;
  int singleTrialsPerBlock;
  List<int> customDifficultyLevels;
  Map<int, int> trialsPerLevelOverride;

  int totalBlocks;
  bool enablePractice;
  int practiceTrials;
  int foreperiodMinMs;
  int foreperiodMaxMs;
  int responseWindowMs;
  int fixationDurationMs;
  int isiDurationMs;
  double targetDiameterDp;
  bool practiceShowFeedback;
  bool formalShowFeedback;
  String presetLabel;

  RtTaskConfig({
    this.difficultyScheduleMode = RtDifficultyScheduleMode.single,
    this.minDifficultyLevel = 1,
    this.maxDifficultyLevel = 1,
    this.difficultyStep = 1,
    this.trialsPerDifficultyLevel = 40,
    this.singleDifficultyLevel = 1,
    this.singleTrialsPerBlock = 40,
    List<int>? customDifficultyLevels,
    Map<int, int>? trialsPerLevelOverride,
    this.totalBlocks = 1,
    this.enablePractice = true,
    this.practiceTrials = 5,
    this.foreperiodMinMs = 1000,
    this.foreperiodMaxMs = 3000,
    this.responseWindowMs = 2000,
    this.fixationDurationMs = 500,
    this.isiDurationMs = 800,
    this.targetDiameterDp = 80,
    this.practiceShowFeedback = true,
    this.formalShowFeedback = false,
    this.presetLabel = '',
  })  : customDifficultyLevels = customDifficultyLevels ?? [1],
        trialsPerLevelOverride = trialsPerLevelOverride ?? {};

  int trialsForLevel(int level) {
    if (trialsPerLevelOverride.containsKey(level)) {
      return trialsPerLevelOverride[level]!;
    }
    if (trialsPerDifficultyLevel > 0) return trialsPerDifficultyLevel;
    return kRtCantabTrialsPerLevel[level] ?? singleTrialsPerBlock;
  }

  List<int> resolveDifficultyLevels() {
    switch (difficultyScheduleMode) {
      case RtDifficultyScheduleMode.single:
        return [singleDifficultyLevel];
      case RtDifficultyScheduleMode.customList:
        if (customDifficultyLevels.isEmpty) return [1];
        return customDifficultyLevels.toSet().toList()..sort();
      case RtDifficultyScheduleMode.gradient:
        var minL = minDifficultyLevel;
        var maxL = maxDifficultyLevel;
        if (minL > maxL) {
          final t = minL;
          minL = maxL;
          maxL = t;
        }
        final step = difficultyStep < 1 ? 1 : difficultyStep;
        final levels = <int>[];
        for (var n = minL; n <= maxL; n += step) {
          levels.add(n);
        }
        return levels.isEmpty ? [1] : levels;
    }
  }

  int get trialsPerBlockLadder {
    switch (difficultyScheduleMode) {
      case RtDifficultyScheduleMode.single:
        return singleTrialsPerBlock;
      case RtDifficultyScheduleMode.gradient:
      case RtDifficultyScheduleMode.customList:
        var sum = 0;
        for (final l in resolveDifficultyLevels()) {
          sum += trialsForLevel(l);
        }
        return sum;
    }
  }

  int get formalTrialCount => trialsPerBlockLadder * totalBlocks.clamp(1, 20);
  int get practiceTrialCount => enablePractice ? practiceTrials : 0;
  int get totalTrialCount => practiceTrialCount + formalTrialCount;

  String get difficultyScheduleSummary {
    switch (difficultyScheduleMode) {
      case RtDifficultyScheduleMode.single:
        final label = singleDifficultyLevel == 2 ? '选择反应' : '简单反应';
        return '$label · $singleTrialsPerBlock 试/Block · 前期间 $foreperiodMinMs–$foreperiodMaxMs ms';
      case RtDifficultyScheduleMode.gradient:
        return '梯度 $minDifficultyLevel→$maxDifficultyLevel';
      case RtDifficultyScheduleMode.customList:
        final parts = resolveDifficultyLevels().map((l) {
          final n = trialsForLevel(l);
          final name = l == 2 ? '选择' : '简单';
          return '$name×$n';
        });
        return 'CANTAB ${parts.join(" + ")} · 前期间 $foreperiodMinMs–$foreperiodMaxMs ms';
    }
  }

  String get scheduleSummary =>
      '$difficultyScheduleSummary · 正式 $formalTrialCount 试（$totalBlocks Block）'
      '${enablePractice ? " + 练习 $practiceTrials" : ""}';

  List<RtTrialSpec> buildFullSchedule({int? shuffleSeed}) {
    final rng = Random(shuffleSeed ?? DateTime.now().millisecondsSinceEpoch);
    final list = <RtTrialSpec>[];

    RtTrialSpec buildOne(bool practice, int block, int level) {
      final fp = foreperiodMinMs +
          rng.nextInt((foreperiodMaxMs - foreperiodMinMs).clamp(1, 100000) + 1);
      int? slot;
      if (level >= 2) {
        slot = rng.nextInt(5);
      }
      return RtTrialSpec(
        isPractice: practice,
        blockIndex: block,
        difficultyLevel: level,
        foreperiodMs: fp,
        stimulusSlot: slot,
        trialSeed: rng.nextInt(1 << 31),
      );
    }

    if (enablePractice) {
      for (var i = 0; i < practiceTrials; i++) {
        list.add(buildOne(true, 0, 1));
      }
    }

    final blocks = totalBlocks.clamp(1, 20);
    final levels = resolveDifficultyLevels();
    for (var b = 1; b <= blocks; b++) {
      for (final level in levels) {
        final n = difficultyScheduleMode == RtDifficultyScheduleMode.single
            ? singleTrialsPerBlock
            : trialsForLevel(level);
        for (var i = 0; i < n; i++) {
          list.add(buildOne(false, b, level));
        }
      }
    }
    return list;
  }

  Map<String, dynamic> toJson() => {
        'difficultyScheduleMode': difficultyScheduleMode.name,
        'minDifficultyLevel': minDifficultyLevel,
        'maxDifficultyLevel': maxDifficultyLevel,
        'difficultyStep': difficultyStep,
        'trialsPerDifficultyLevel': trialsPerDifficultyLevel,
        'singleDifficultyLevel': singleDifficultyLevel,
        'singleTrialsPerBlock': singleTrialsPerBlock,
        'customDifficultyLevels': customDifficultyLevels,
        'trialsPerLevelOverride': trialsPerLevelOverride.map((k, v) => MapEntry('$k', v)),
        'totalBlocks': totalBlocks,
        'enablePractice': enablePractice,
        'practiceTrials': practiceTrials,
        'foreperiodMinMs': foreperiodMinMs,
        'foreperiodMaxMs': foreperiodMaxMs,
        'responseWindowMs': responseWindowMs,
        'fixationDurationMs': fixationDurationMs,
        'isiDurationMs': isiDurationMs,
        'targetDiameterDp': targetDiameterDp,
        'practiceShowFeedback': practiceShowFeedback,
        'formalShowFeedback': formalShowFeedback,
        'presetLabel': presetLabel,
      };

  factory RtTaskConfig.fromJson(Map<String, dynamic> json) {
    final modeStr = json['difficultyScheduleMode'] as String?;
    final mode = modeStr != null
        ? RtDifficultyScheduleMode.values.firstWhere(
            (e) => e.name == modeStr,
            orElse: () => RtDifficultyScheduleMode.single,
          )
        : RtDifficultyScheduleMode.single;
    final overrideRaw = json['trialsPerLevelOverride'] as Map?;
    final override = <int, int>{};
    if (overrideRaw != null) {
      overrideRaw.forEach((k, v) {
        override[int.parse(k.toString())] = (v as num).toInt();
      });
    }
    return RtTaskConfig(
      difficultyScheduleMode: mode,
      minDifficultyLevel: (json['minDifficultyLevel'] as num?)?.toInt() ?? 1,
      maxDifficultyLevel: (json['maxDifficultyLevel'] as num?)?.toInt() ?? 1,
      difficultyStep: (json['difficultyStep'] as num?)?.toInt() ?? 1,
      trialsPerDifficultyLevel: (json['trialsPerDifficultyLevel'] as num?)?.toInt() ?? 40,
      singleDifficultyLevel: (json['singleDifficultyLevel'] as num?)?.toInt() ?? 1,
      singleTrialsPerBlock: (json['singleTrialsPerBlock'] as num?)?.toInt() ?? 40,
      customDifficultyLevels: (json['customDifficultyLevels'] as List?)
              ?.map((e) => (e as num).toInt())
              .toList() ??
          [1],
      trialsPerLevelOverride: override,
      totalBlocks: (json['totalBlocks'] as num?)?.toInt() ?? 1,
      enablePractice: json['enablePractice'] as bool? ?? true,
      practiceTrials: (json['practiceTrials'] as num?)?.toInt() ?? 5,
      foreperiodMinMs: (json['foreperiodMinMs'] as num?)?.toInt() ?? 1000,
      foreperiodMaxMs: (json['foreperiodMaxMs'] as num?)?.toInt() ?? 3000,
      responseWindowMs: (json['responseWindowMs'] as num?)?.toInt() ?? 2000,
      fixationDurationMs: (json['fixationDurationMs'] as num?)?.toInt() ?? 500,
      isiDurationMs: (json['isiDurationMs'] as num?)?.toInt() ?? 800,
      targetDiameterDp: (json['targetDiameterDp'] as num?)?.toDouble() ?? 80,
      practiceShowFeedback: json['practiceShowFeedback'] as bool? ?? true,
      formalShowFeedback: json['formalShowFeedback'] as bool? ?? false,
      presetLabel: json['presetLabel'] as String? ?? '',
    );
  }

  void applyPreset(RtTaskConfig preset) {
    final c = RtTaskConfig.fromJson(preset.toJson());
    difficultyScheduleMode = c.difficultyScheduleMode;
    minDifficultyLevel = c.minDifficultyLevel;
    maxDifficultyLevel = c.maxDifficultyLevel;
    difficultyStep = c.difficultyStep;
    trialsPerDifficultyLevel = c.trialsPerDifficultyLevel;
    singleDifficultyLevel = c.singleDifficultyLevel;
    singleTrialsPerBlock = c.singleTrialsPerBlock;
    customDifficultyLevels = List<int>.from(c.customDifficultyLevels);
    trialsPerLevelOverride = Map<int, int>.from(c.trialsPerLevelOverride);
    totalBlocks = c.totalBlocks;
    enablePractice = c.enablePractice;
    practiceTrials = c.practiceTrials;
    foreperiodMinMs = c.foreperiodMinMs;
    foreperiodMaxMs = c.foreperiodMaxMs;
    responseWindowMs = c.responseWindowMs;
    fixationDurationMs = c.fixationDurationMs;
    isiDurationMs = c.isiDurationMs;
    targetDiameterDp = c.targetDiameterDp;
    practiceShowFeedback = c.practiceShowFeedback;
    formalShowFeedback = c.formalShowFeedback;
    presetLabel = preset.presetLabel;
  }
}

class RtPresets {
  RtPresets._();

  /// 基础组合中的辅助校准项；不计入六个核心认知范式预算。
  static RtTaskConfig basicBattery() => RtTaskConfig(
        presetLabel: '基础版（辅助项）',
        difficultyScheduleMode: RtDifficultyScheduleMode.gradient,
        minDifficultyLevel: 1,
        maxDifficultyLevel: 2,
        difficultyStep: 1,
        trialsPerDifficultyLevel: 20,
        totalBlocks: 1,
        practiceTrials: 4,
        foreperiodMinMs: 1000,
        foreperiodMaxMs: 2500,
        responseWindowMs: 1500,
        fixationDurationMs: 300,
        isiDurationMs: 500,
        formalShowFeedback: false,
      );

  static RtTaskConfig behavioralStandard() => RtTaskConfig(
        presetLabel: '行为学标准(C组)',
        difficultyScheduleMode: RtDifficultyScheduleMode.customList,
        customDifficultyLevels: List<int>.from(kRtCantabLevels),
        trialsPerDifficultyLevel: 0,
        trialsPerLevelOverride: Map<int, int>.from(kRtCantabTrialsPerLevel),
        foreperiodMinMs: 1000,
        foreperiodMaxMs: 3000,
        practiceTrials: 5,
        totalBlocks: 1,
      );

  static RtTaskConfig erpFrontal() => RtTaskConfig(
        presetLabel: 'ERP前额探索',
        difficultyScheduleMode: RtDifficultyScheduleMode.customList,
        customDifficultyLevels: List<int>.from(kRtCantabLevels),
        trialsPerDifficultyLevel: 0,
        trialsPerLevelOverride: {1: 80, 2: 100},
        foreperiodMinMs: 1200,
        foreperiodMaxMs: 3500,
        isiDurationMs: 1200,
        totalBlocks: 2,
        practiceTrials: 8,
        formalShowFeedback: false,
      );

  static RtTaskConfig quickDebug() => RtTaskConfig(
        presetLabel: '快速调试',
        singleTrialsPerBlock: 10,
        foreperiodMinMs: 500,
        foreperiodMaxMs: 1500,
        practiceTrials: 3,
      );

  static RtTaskConfig erpFrontal5ch() => erpFrontal();

  static List<RtTaskConfig> all() => [
        basicBattery(),
        behavioralStandard(),
        erpFrontal(),
        quickDebug(),
      ];
}
