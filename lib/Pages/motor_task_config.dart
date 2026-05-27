import 'dart:math';

/// CANTAB C 组 Fitts：目标宽 20–80 px，振幅 100–400 px，每组合 4 次。
const List<double> kMotorCantabTargetSizesDp = [20, 40, 60, 80];
const List<double> kMotorCantabDistancesDp = [100, 200, 300, 400];
const int kMotorCantabRepsPerCombo = 4;

enum MotorDifficultyScheduleMode { gradient, single, customList }

class MotorTrialSpec {
  final bool isPractice;
  final int blockIndex;
  final int difficultyLevel;
  final double homeNormX;
  final double homeNormY;
  final double targetNormX;
  final double targetNormY;
  final double targetDiameterDp;
  final double fittsDistanceDp;
  final int trialSeed;

  const MotorTrialSpec({
    required this.isPractice,
    required this.blockIndex,
    required this.difficultyLevel,
    this.homeNormX = 0.5,
    this.homeNormY = 0.82,
    required this.targetNormX,
    required this.targetNormY,
    required this.targetDiameterDp,
    this.fittsDistanceDp = 0,
    required this.trialSeed,
  });
}

class MotorTaskConfig {
  MotorDifficultyScheduleMode difficultyScheduleMode;
  int minDifficultyLevel;
  int maxDifficultyLevel;
  int difficultyStep;
  int trialsPerDifficultyLevel;
  int singleDifficultyLevel;
  int singleTrialsPerBlock;
  List<int> customDifficultyLevels;

  int totalBlocks;
  bool enablePractice;
  int practiceTrials;
  int fixationDurationMs;
  int responseWindowMs;
  int isiDurationMs;
  double baseTargetDiameterDp;
  bool useCantabFittsGrid;
  int repsPerCombo;
  bool practiceShowFeedback;
  bool formalShowFeedback;
  String presetLabel;

  MotorTaskConfig({
    this.difficultyScheduleMode = MotorDifficultyScheduleMode.single,
    this.minDifficultyLevel = 1,
    this.maxDifficultyLevel = 3,
    this.difficultyStep = 1,
    this.trialsPerDifficultyLevel = 10,
    this.singleDifficultyLevel = 2,
    this.singleTrialsPerBlock = 30,
    List<int>? customDifficultyLevels,
    this.totalBlocks = 1,
    this.enablePractice = true,
    this.practiceTrials = 5,
    this.fixationDurationMs = 500,
    this.responseWindowMs = 3000,
    this.isiDurationMs = 800,
    this.baseTargetDiameterDp = 64,
    this.useCantabFittsGrid = false,
    this.repsPerCombo = kMotorCantabRepsPerCombo,
    this.practiceShowFeedback = true,
    this.formalShowFeedback = false,
    this.presetLabel = '',
  }) : customDifficultyLevels = customDifficultyLevels ?? [1, 2, 3];

  double diameterForLevel(int level) {
    final shrink = (level - 1) * 8.0;
    return (baseTargetDiameterDp - shrink).clamp(32.0, 96.0);
  }

  List<int> resolveDifficultyLevels() {
    switch (difficultyScheduleMode) {
      case MotorDifficultyScheduleMode.single:
        return [singleDifficultyLevel];
      case MotorDifficultyScheduleMode.customList:
        if (customDifficultyLevels.isEmpty) return [2];
        return customDifficultyLevels.toSet().toList()..sort();
      case MotorDifficultyScheduleMode.gradient:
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
        return levels.isEmpty ? [2] : levels;
    }
  }

  int get trialsPerBlockLadder {
    if (useCantabFittsGrid) {
      return kMotorCantabTargetSizesDp.length *
          kMotorCantabDistancesDp.length *
          repsPerCombo;
    }
    switch (difficultyScheduleMode) {
      case MotorDifficultyScheduleMode.single:
        return singleTrialsPerBlock;
      case MotorDifficultyScheduleMode.gradient:
      case MotorDifficultyScheduleMode.customList:
        return resolveDifficultyLevels().length * trialsPerDifficultyLevel;
    }
  }

  int get formalTrialCount => trialsPerBlockLadder * totalBlocks.clamp(1, 20);

  String get difficultyScheduleSummary {
    if (useCantabFittsGrid) {
      return 'CANTAB Fitts ${kMotorCantabTargetSizesDp.join("/")} px × '
          '${kMotorCantabDistancesDp.map((d) => d.toInt()).join("/")} px × $repsPerCombo 次';
    }
    switch (difficultyScheduleMode) {
      case MotorDifficultyScheduleMode.single:
        return '固定难度 $singleDifficultyLevel × $singleTrialsPerBlock 试';
      case MotorDifficultyScheduleMode.gradient:
        return '目标缩小梯度 $minDifficultyLevel→$maxDifficultyLevel';
      case MotorDifficultyScheduleMode.customList:
        return '自定义 ${resolveDifficultyLevels().join("→")}';
    }
  }

  String get scheduleSummary =>
      '$difficultyScheduleSummary · 正式 $formalTrialCount 试 · $totalBlocks Block';

  List<MotorTrialSpec> buildFullSchedule({int? shuffleSeed}) {
    final rng = Random(shuffleSeed ?? DateTime.now().millisecondsSinceEpoch);
    final list = <MotorTrialSpec>[];

    MotorTrialSpec fittsTrial(bool practice, int block, double size, double dist) {
      const homeX = 0.5;
      const homeY = 0.82;
      final angle = rng.nextDouble() * 2 * pi;
      final dx = cos(angle) * (dist / 400.0) * 0.45;
      final dy = sin(angle) * (dist / 400.0) * 0.35;
      return MotorTrialSpec(
        isPractice: practice,
        blockIndex: block,
        difficultyLevel: 0,
        homeNormX: homeX,
        homeNormY: homeY,
        targetNormX: (homeX + dx).clamp(0.1, 0.9),
        targetNormY: (homeY + dy).clamp(0.12, 0.72),
        targetDiameterDp: size,
        fittsDistanceDp: dist,
        trialSeed: rng.nextInt(1 << 31),
      );
    }

    void addForLevel(int count, bool practice, int block, int level) {
      for (var i = 0; i < count; i++) {
        list.add(MotorTrialSpec(
          isPractice: practice,
          blockIndex: block,
          difficultyLevel: level,
          targetNormX: 0.15 + rng.nextDouble() * 0.7,
          targetNormY: 0.2 + rng.nextDouble() * 0.55,
          targetDiameterDp: diameterForLevel(level),
          trialSeed: rng.nextInt(1 << 31),
        ));
      }
    }

    if (enablePractice) {
      if (useCantabFittsGrid) {
        list.add(fittsTrial(true, 0, 48, 200));
      } else {
        addForLevel(practiceTrials, true, 0, 1);
      }
    }

    final blocks = totalBlocks.clamp(1, 20);
    for (var b = 1; b <= blocks; b++) {
      if (useCantabFittsGrid) {
        for (final size in kMotorCantabTargetSizesDp) {
          for (final dist in kMotorCantabDistancesDp) {
            for (var r = 0; r < repsPerCombo; r++) {
              list.add(fittsTrial(false, b, size, dist));
            }
          }
        }
      } else {
        final levels = resolveDifficultyLevels();
        for (final level in levels) {
          final n = difficultyScheduleMode == MotorDifficultyScheduleMode.single
              ? singleTrialsPerBlock
              : trialsPerDifficultyLevel;
          addForLevel(n, false, b, level);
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
        'totalBlocks': totalBlocks,
        'enablePractice': enablePractice,
        'practiceTrials': practiceTrials,
        'fixationDurationMs': fixationDurationMs,
        'responseWindowMs': responseWindowMs,
        'isiDurationMs': isiDurationMs,
        'baseTargetDiameterDp': baseTargetDiameterDp,
        'useCantabFittsGrid': useCantabFittsGrid,
        'repsPerCombo': repsPerCombo,
        'practiceShowFeedback': practiceShowFeedback,
        'formalShowFeedback': formalShowFeedback,
        'presetLabel': presetLabel,
      };

  factory MotorTaskConfig.fromJson(Map<String, dynamic> json) {
    final modeStr = json['difficultyScheduleMode'] as String?;
    final mode = modeStr != null
        ? MotorDifficultyScheduleMode.values.firstWhere(
            (e) => e.name == modeStr,
            orElse: () => MotorDifficultyScheduleMode.single,
          )
        : MotorDifficultyScheduleMode.single;
    return MotorTaskConfig(
      difficultyScheduleMode: mode,
      minDifficultyLevel: (json['minDifficultyLevel'] as num?)?.toInt() ?? 1,
      maxDifficultyLevel: (json['maxDifficultyLevel'] as num?)?.toInt() ?? 3,
      difficultyStep: (json['difficultyStep'] as num?)?.toInt() ?? 1,
      trialsPerDifficultyLevel: (json['trialsPerDifficultyLevel'] as num?)?.toInt() ?? 10,
      singleDifficultyLevel: (json['singleDifficultyLevel'] as num?)?.toInt() ?? 2,
      singleTrialsPerBlock: (json['singleTrialsPerBlock'] as num?)?.toInt() ?? 30,
      customDifficultyLevels: (json['customDifficultyLevels'] as List?)
              ?.map((e) => (e as num).toInt())
              .toList() ??
          [1, 2, 3],
      totalBlocks: (json['totalBlocks'] as num?)?.toInt() ?? 1,
      enablePractice: json['enablePractice'] as bool? ?? true,
      practiceTrials: (json['practiceTrials'] as num?)?.toInt() ?? 5,
      fixationDurationMs: (json['fixationDurationMs'] as num?)?.toInt() ?? 500,
      responseWindowMs: (json['responseWindowMs'] as num?)?.toInt() ?? 3000,
      isiDurationMs: (json['isiDurationMs'] as num?)?.toInt() ?? 800,
      baseTargetDiameterDp: (json['baseTargetDiameterDp'] as num?)?.toDouble() ?? 64,
      useCantabFittsGrid: json['useCantabFittsGrid'] as bool? ?? false,
      repsPerCombo: (json['repsPerCombo'] as num?)?.toInt() ?? kMotorCantabRepsPerCombo,
      practiceShowFeedback: json['practiceShowFeedback'] as bool? ?? true,
      formalShowFeedback: json['formalShowFeedback'] as bool? ?? false,
      presetLabel: json['presetLabel'] as String? ?? '',
    );
  }

  void applyPreset(MotorTaskConfig preset) {
    final c = MotorTaskConfig.fromJson(preset.toJson());
    difficultyScheduleMode = c.difficultyScheduleMode;
    minDifficultyLevel = c.minDifficultyLevel;
    maxDifficultyLevel = c.maxDifficultyLevel;
    difficultyStep = c.difficultyStep;
    trialsPerDifficultyLevel = c.trialsPerDifficultyLevel;
    singleDifficultyLevel = c.singleDifficultyLevel;
    singleTrialsPerBlock = c.singleTrialsPerBlock;
    customDifficultyLevels = List<int>.from(c.customDifficultyLevels);
    totalBlocks = c.totalBlocks;
    enablePractice = c.enablePractice;
    practiceTrials = c.practiceTrials;
    fixationDurationMs = c.fixationDurationMs;
    responseWindowMs = c.responseWindowMs;
    isiDurationMs = c.isiDurationMs;
    baseTargetDiameterDp = c.baseTargetDiameterDp;
    useCantabFittsGrid = c.useCantabFittsGrid;
    repsPerCombo = c.repsPerCombo;
    practiceShowFeedback = c.practiceShowFeedback;
    formalShowFeedback = c.formalShowFeedback;
    presetLabel = preset.presetLabel;
  }
}

class MotorPresets {
  MotorPresets._();

  static MotorTaskConfig behavioralStandard() => MotorTaskConfig(
        presetLabel: '行为学标准(C组)',
        useCantabFittsGrid: true,
        repsPerCombo: kMotorCantabRepsPerCombo,
        practiceTrials: 1,
      );

  static MotorTaskConfig erpFrontal() => MotorTaskConfig(
        presetLabel: 'ERP前额探索',
        difficultyScheduleMode: MotorDifficultyScheduleMode.gradient,
        minDifficultyLevel: 1,
        maxDifficultyLevel: 3,
        trialsPerDifficultyLevel: 10,
        totalBlocks: 2,
        practiceTrials: 6,
        formalShowFeedback: false,
      );

  static MotorTaskConfig quickDebug() => MotorTaskConfig(
        presetLabel: '快速调试',
        singleTrialsPerBlock: 8,
        practiceTrials: 2,
      );

  static MotorTaskConfig erpFrontal5ch() => erpFrontal();

  static List<MotorTaskConfig> all() => [behavioralStandard(), erpFrontal(), quickDebug()];
}
