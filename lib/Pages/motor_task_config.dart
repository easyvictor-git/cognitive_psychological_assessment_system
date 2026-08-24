import 'dart:math';

/// CANTAB 运动筛查（Motor Screening）：正式试次常用 10–15 次。
const int kMotorScreeningFormalTrialsDefault = 12;
const int kMotorScreeningPracticeTrialsDefault = 3;
const double kMotorScreeningTargetDp = 56;
const double kMotorScreeningMarginNorm = 0.12;

/// 可选进阶：Fitts 大小×距离组合（非标准筛查流程）。
const List<double> kMotorCantabTargetSizesDp = [20, 40, 60, 80];
const List<double> kMotorCantabDistancesDp = [100, 200, 300, 400];
const int kMotorCantabRepsPerCombo = 4;

enum MotorParadigmMode { screening, fitts }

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
    this.difficultyLevel = 0,
    this.homeNormX = 0.5,
    this.homeNormY = 0.82,
    required this.targetNormX,
    required this.targetNormY,
    this.targetDiameterDp = kMotorScreeningTargetDp,
    this.fittsDistanceDp = 0,
    required this.trialSeed,
  });
}

class MotorTaskConfig {
  MotorParadigmMode paradigmMode;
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
  int formalTrialsPerBlock;
  int fixationDurationMs;
  int responseWindowMs;
  int isiDurationMs;
  double targetDiameterDp;
  double baseTargetDiameterDp;
  bool useCantabFittsGrid;
  int repsPerCombo;
  bool practiceShowFeedback;
  bool formalShowFeedback;
  String presetLabel;

  MotorTaskConfig({
    this.paradigmMode = MotorParadigmMode.screening,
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
    this.practiceTrials = kMotorScreeningPracticeTrialsDefault,
    this.formalTrialsPerBlock = kMotorScreeningFormalTrialsDefault,
    this.fixationDurationMs = 400,
    this.responseWindowMs = 5000,
    this.isiDurationMs = 400,
    this.targetDiameterDp = kMotorScreeningTargetDp,
    this.baseTargetDiameterDp = 64,
    this.useCantabFittsGrid = false,
    this.repsPerCombo = kMotorCantabRepsPerCombo,
    this.practiceShowFeedback = true,
    this.formalShowFeedback = false,
    this.presetLabel = '',
  }) : customDifficultyLevels = customDifficultyLevels ?? [1, 2, 3];

  bool get isScreening => paradigmMode == MotorParadigmMode.screening;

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
    if (isScreening) return formalTrialsPerBlock;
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
    if (isScreening) {
      return '运动筛查 · 随机位置十字目标 × $formalTrialsPerBlock 试/Block';
    }
    if (useCantabFittsGrid) {
      return 'Fitts ${kMotorCantabTargetSizesDp.map((e) => e.toInt()).join("/")} px × '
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
      '$difficultyScheduleSummary · 正式 $formalTrialCount 试 · $totalBlocks Block'
      '${enablePractice ? " + 练习 $practiceTrials" : ""}';

  (double x, double y) _randomTargetNorm(Random rng) {
    const m = kMotorScreeningMarginNorm;
    return (
      m + rng.nextDouble() * (1 - 2 * m),
      m + rng.nextDouble() * (1 - 2 * m)
    );
  }

  List<MotorTrialSpec> buildFullSchedule({int? shuffleSeed}) {
    final rng = Random(shuffleSeed ?? DateTime.now().millisecondsSinceEpoch);
    final list = <MotorTrialSpec>[];

    MotorTrialSpec screeningTrial(bool practice, int block) {
      final pos = _randomTargetNorm(rng);
      return MotorTrialSpec(
        isPractice: practice,
        blockIndex: block,
        targetNormX: pos.$1,
        targetNormY: pos.$2,
        targetDiameterDp: targetDiameterDp,
        trialSeed: rng.nextInt(1 << 31),
      );
    }

    MotorTrialSpec fittsTrial(
        bool practice, int block, double size, double dist) {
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
      if (isScreening) {
        for (var i = 0; i < practiceTrials; i++) {
          list.add(screeningTrial(true, 0));
        }
      } else if (useCantabFittsGrid) {
        list.add(fittsTrial(true, 0, 48, 200));
      } else {
        addForLevel(practiceTrials, true, 0, 1);
      }
    }

    final blocks = totalBlocks.clamp(1, 20);
    for (var b = 1; b <= blocks; b++) {
      if (isScreening) {
        for (var i = 0; i < formalTrialsPerBlock; i++) {
          list.add(screeningTrial(false, b));
        }
      } else if (useCantabFittsGrid) {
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
        'paradigmMode': paradigmMode.name,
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
        'formalTrialsPerBlock': formalTrialsPerBlock,
        'fixationDurationMs': fixationDurationMs,
        'responseWindowMs': responseWindowMs,
        'isiDurationMs': isiDurationMs,
        'targetDiameterDp': targetDiameterDp,
        'baseTargetDiameterDp': baseTargetDiameterDp,
        'useCantabFittsGrid': useCantabFittsGrid,
        'repsPerCombo': repsPerCombo,
        'practiceShowFeedback': practiceShowFeedback,
        'formalShowFeedback': formalShowFeedback,
        'presetLabel': presetLabel,
      };

  factory MotorTaskConfig.fromJson(Map<String, dynamic> json) {
    final modeStr = json['paradigmMode'] as String?;
    final paradigmMode = modeStr != null
        ? MotorParadigmMode.values.firstWhere(
            (e) => e.name == modeStr,
            orElse: () => MotorParadigmMode.screening,
          )
        : (json['useCantabFittsGrid'] as bool? ?? false)
            ? MotorParadigmMode.fitts
            : MotorParadigmMode.screening;

    final schedStr = json['difficultyScheduleMode'] as String?;
    final sched = schedStr != null
        ? MotorDifficultyScheduleMode.values.firstWhere(
            (e) => e.name == schedStr,
            orElse: () => MotorDifficultyScheduleMode.single,
          )
        : MotorDifficultyScheduleMode.single;

    return MotorTaskConfig(
      paradigmMode: paradigmMode,
      difficultyScheduleMode: sched,
      minDifficultyLevel: (json['minDifficultyLevel'] as num?)?.toInt() ?? 1,
      maxDifficultyLevel: (json['maxDifficultyLevel'] as num?)?.toInt() ?? 3,
      difficultyStep: (json['difficultyStep'] as num?)?.toInt() ?? 1,
      trialsPerDifficultyLevel:
          (json['trialsPerDifficultyLevel'] as num?)?.toInt() ?? 10,
      singleDifficultyLevel:
          (json['singleDifficultyLevel'] as num?)?.toInt() ?? 2,
      singleTrialsPerBlock:
          (json['singleTrialsPerBlock'] as num?)?.toInt() ?? 30,
      customDifficultyLevels: (json['customDifficultyLevels'] as List?)
              ?.map((e) => (e as num).toInt())
              .toList() ??
          [1, 2, 3],
      totalBlocks: (json['totalBlocks'] as num?)?.toInt() ?? 1,
      enablePractice: json['enablePractice'] as bool? ?? true,
      practiceTrials: (json['practiceTrials'] as num?)?.toInt() ??
          kMotorScreeningPracticeTrialsDefault,
      formalTrialsPerBlock: (json['formalTrialsPerBlock'] as num?)?.toInt() ??
          kMotorScreeningFormalTrialsDefault,
      fixationDurationMs: (json['fixationDurationMs'] as num?)?.toInt() ?? 400,
      responseWindowMs: (json['responseWindowMs'] as num?)?.toInt() ?? 5000,
      isiDurationMs: (json['isiDurationMs'] as num?)?.toInt() ?? 400,
      targetDiameterDp: (json['targetDiameterDp'] as num?)?.toDouble() ??
          kMotorScreeningTargetDp,
      baseTargetDiameterDp:
          (json['baseTargetDiameterDp'] as num?)?.toDouble() ?? 64,
      useCantabFittsGrid: json['useCantabFittsGrid'] as bool? ?? false,
      repsPerCombo:
          (json['repsPerCombo'] as num?)?.toInt() ?? kMotorCantabRepsPerCombo,
      practiceShowFeedback: json['practiceShowFeedback'] as bool? ?? true,
      formalShowFeedback: json['formalShowFeedback'] as bool? ?? false,
      presetLabel: json['presetLabel'] as String? ?? '',
    );
  }

  void applyPreset(MotorTaskConfig preset) {
    final c = MotorTaskConfig.fromJson(preset.toJson());
    paradigmMode = c.paradigmMode;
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
    formalTrialsPerBlock = c.formalTrialsPerBlock;
    fixationDurationMs = c.fixationDurationMs;
    responseWindowMs = c.responseWindowMs;
    isiDurationMs = c.isiDurationMs;
    targetDiameterDp = c.targetDiameterDp;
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

  /// 基础组合中的触控/运动质控项；不计入六个核心认知范式预算。
  static MotorTaskConfig basicBattery() => MotorTaskConfig(
        presetLabel: '基础版（辅助项）',
        paradigmMode: MotorParadigmMode.screening,
        formalTrialsPerBlock: kMotorScreeningFormalTrialsDefault,
        totalBlocks: 1,
        practiceTrials: kMotorScreeningPracticeTrialsDefault,
        fixationDurationMs: 300,
        responseWindowMs: 3000,
        isiDurationMs: 300,
        targetDiameterDp: kMotorScreeningTargetDp,
        useCantabFittsGrid: false,
        formalShowFeedback: false,
      );

  /// CANTAB 运动筛查（默认）：随机位置十字，测 RT + 空间误差。
  static MotorTaskConfig cantabScreening() => MotorTaskConfig(
        presetLabel: 'CANTAB 运动筛查',
        paradigmMode: MotorParadigmMode.screening,
        formalTrialsPerBlock: kMotorScreeningFormalTrialsDefault,
        practiceTrials: kMotorScreeningPracticeTrialsDefault,
        useCantabFittsGrid: false,
      );

  static MotorTaskConfig behavioralStandard() => cantabScreening();

  static MotorTaskConfig fittsGrid() => MotorTaskConfig(
        presetLabel: 'Fitts 进阶（非筛查）',
        paradigmMode: MotorParadigmMode.fitts,
        useCantabFittsGrid: true,
        repsPerCombo: kMotorCantabRepsPerCombo,
        practiceTrials: 1,
      );

  static MotorTaskConfig erpFrontal() => MotorTaskConfig(
        presetLabel: 'ERP前额探索',
        paradigmMode: MotorParadigmMode.screening,
        formalTrialsPerBlock: 12,
        totalBlocks: 2,
        practiceTrials: 3,
        formalShowFeedback: false,
      );

  static MotorTaskConfig quickDebug() => MotorTaskConfig(
        presetLabel: '快速调试',
        paradigmMode: MotorParadigmMode.screening,
        formalTrialsPerBlock: 6,
        practiceTrials: 2,
      );

  static MotorTaskConfig erpFrontal5ch() => erpFrontal();

  static List<MotorTaskConfig> all() => [
        basicBattery(),
        cantabScreening(),
        fittsGrid(),
        erpFrontal(),
        quickDebug(),
      ];
}
