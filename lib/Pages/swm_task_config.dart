import 'dart:math';
import 'dart:ui';

import 'swm_box_layout.dart';

enum SwmDifficultyScheduleMode { gradient, single, customList }

/// 公开研究中常用的 assessed 阶梯：4→6→8；3 箱用于练习。
const List<int> kSwmCantabCLevels = [4, 6, 8];

int swmCantabTrialsPerBoxCount(int boxCount) => 4;

class SwmTrialSpec {
  final bool isPractice;
  final int blockIndex;
  final int problemIndex;
  final int boxCount;
  final List<Offset> boxPositions;
  final List<Color> boxColors;
  final int trialSeed;

  const SwmTrialSpec({
    required this.isPractice,
    required this.blockIndex,
    required this.problemIndex,
    required this.boxCount,
    required this.boxPositions,
    required this.boxColors,
    required this.trialSeed,
  });

  int get tokensRequired => boxCount;
}

class SwmTaskConfig {
  SwmDifficultyScheduleMode difficultyScheduleMode;
  int minDifficultyLevel;
  int maxDifficultyLevel;
  int difficultyStep;
  int trialsPerDifficultyLevel;
  int singleDifficultyLevel;
  int singleTrialsPerBlock;
  List<int> customDifficultyLevels;

  int totalBlocks;
  bool enablePractice;
  int practiceBoxCount;
  int practiceTrials;
  int fixationDurationMs;
  int problemTimeLimitMs;
  int tokenRevealMs;
  int isiDurationMs;
  bool enableStrategyScoring;
  bool practiceShowFeedback;
  bool formalShowFeedback;

  /// true：固定研究布局；false：每题随机散布（公开 CANTAB 方法通常变化位置/颜色）。
  bool useCantabFixedBoxLayout;

  /// 正式试次是否在箱上标出「已出代币」（剑桥标准为 false，靠记忆 + between 错）。
  bool formalMarkFoundBoxes;
  String presetLabel;

  SwmTaskConfig({
    this.difficultyScheduleMode = SwmDifficultyScheduleMode.customList,
    this.minDifficultyLevel = 2,
    this.maxDifficultyLevel = 8,
    this.difficultyStep = 1,
    this.trialsPerDifficultyLevel = 0,
    this.singleDifficultyLevel = 6,
    this.singleTrialsPerBlock = 1,
    List<int>? customDifficultyLevels,
    this.totalBlocks = 1,
    this.enablePractice = true,
    this.practiceBoxCount = 3,
    this.practiceTrials = 2,
    this.fixationDurationMs = 500,
    this.problemTimeLimitMs = 0,
    this.tokenRevealMs = 400,
    this.isiDurationMs = 800,
    this.enableStrategyScoring = true,
    this.practiceShowFeedback = true,
    this.formalShowFeedback = false,
    this.useCantabFixedBoxLayout = false,
    this.formalMarkFoundBoxes = false,
    this.presetLabel = '',
  }) : customDifficultyLevels =
            customDifficultyLevels ?? List<int>.from(kSwmCantabCLevels);

  int _clampBoxes(int n) => n.clamp(2, 12);

  List<int> resolveDifficultyLevels() {
    switch (difficultyScheduleMode) {
      case SwmDifficultyScheduleMode.single:
        return [_clampBoxes(singleDifficultyLevel)];
      case SwmDifficultyScheduleMode.customList:
        if (customDifficultyLevels.isEmpty) return [6];
        return customDifficultyLevels.map(_clampBoxes).toSet().toList()..sort();
      case SwmDifficultyScheduleMode.gradient:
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
          levels.add(_clampBoxes(n));
        }
        return levels.isEmpty ? [6] : levels;
    }
  }

  int trialsForLevel(int boxCount) {
    if (trialsPerDifficultyLevel > 0 &&
        difficultyScheduleMode != SwmDifficultyScheduleMode.single) {
      return trialsPerDifficultyLevel;
    }
    return swmCantabTrialsPerBoxCount(boxCount);
  }

  int get trialsPerBlockLadder {
    switch (difficultyScheduleMode) {
      case SwmDifficultyScheduleMode.single:
        return trialsForLevel(singleDifficultyLevel) * singleTrialsPerBlock;
      case SwmDifficultyScheduleMode.gradient:
      case SwmDifficultyScheduleMode.customList:
        var sum = 0;
        for (final level in resolveDifficultyLevels()) {
          sum += trialsForLevel(level);
        }
        return sum;
    }
  }

  int get formalTrialCount => trialsPerBlockLadder * totalBlocks.clamp(1, 20);

  int get practiceTrialCount => enablePractice ? practiceTrials : 0;

  int get totalTrialCount => practiceTrialCount + formalTrialCount;

  int _estimatedMsPerProblem(int boxCount) {
    final n = _clampBoxes(boxCount);
    final searchMs =
        problemTimeLimitMs > 0 ? problemTimeLimitMs : (n * 10000 + 8000);
    return fixationDurationMs + searchMs + n * tokenRevealMs + isiDurationMs;
  }

  double estimatedDurationMinutes() {
    var ms = 0;
    if (enablePractice) {
      ms += practiceTrials * _estimatedMsPerProblem(practiceBoxCount);
    }
    final blocks = totalBlocks.clamp(1, 20);
    switch (difficultyScheduleMode) {
      case SwmDifficultyScheduleMode.single:
        ms += blocks *
            singleTrialsPerBlock *
            _estimatedMsPerProblem(singleDifficultyLevel);
        break;
      case SwmDifficultyScheduleMode.gradient:
      case SwmDifficultyScheduleMode.customList:
        for (final level in resolveDifficultyLevels()) {
          ms += blocks * trialsForLevel(level) * _estimatedMsPerProblem(level);
        }
        break;
    }
    return ms / 60000.0;
  }

  String get difficultyScheduleSummary {
    switch (difficultyScheduleMode) {
      case SwmDifficultyScheduleMode.single:
        return 'CANTAB 搜索 · $_clampBoxes(singleDifficultyLevel) 箱/题';
      case SwmDifficultyScheduleMode.gradient:
        return '箱数梯度 $_clampBoxes(minDifficultyLevel)→$_clampBoxes(maxDifficultyLevel)';
      case SwmDifficultyScheduleMode.customList:
        return 'CANTAB 箱数 ${resolveDifficultyLevels().join("→")}';
    }
  }

  String get scheduleSummary {
    final perBlock = trialsPerBlockLadder;
    final autoTrials = trialsPerDifficultyLevel <= 0 &&
        difficultyScheduleMode != SwmDifficultyScheduleMode.single;
    final trialNote = autoTrials ? '（每级4题）' : '';
    final layout = useCantabFixedBoxLayout ? '固定研究箱位' : '每题随机散布';
    return '$difficultyScheduleSummary · $layout · 正式 $formalTrialCount 题'
        '（$totalBlocks 段 × 每段 $perBlock 题$trialNote）'
        '${enablePractice ? " + 练习 $practiceTrials（$practiceBoxCount箱）" : ""}';
  }

  List<SwmTrialSpec> buildFullSchedule({int? shuffleSeed}) {
    final rng = Random(shuffleSeed ?? DateTime.now().millisecondsSinceEpoch);
    final list = <SwmTrialSpec>[];
    var problemCounter = 0;

    SwmTrialSpec buildProblem(int boxCount, bool practice, int block) {
      final n = _clampBoxes(boxCount);
      final positions = SwmBoxLayout.positionsForTrial(
        n,
        rng,
        cantabFixed: useCantabFixedBoxLayout,
      );
      final colors = SwmBoxLayout.boxColors(n, rng.nextInt(1000));
      return SwmTrialSpec(
        isPractice: practice,
        blockIndex: block,
        problemIndex: problemCounter++,
        boxCount: n,
        boxPositions: positions,
        boxColors: colors,
        trialSeed: rng.nextInt(1 << 31),
      );
    }

    if (enablePractice) {
      for (var i = 0; i < practiceTrials; i++) {
        list.add(buildProblem(_clampBoxes(practiceBoxCount), true, 0));
      }
    }

    final blocks = totalBlocks.clamp(1, 20);
    final levels = resolveDifficultyLevels();
    for (var b = 1; b <= blocks; b++) {
      for (final level in levels) {
        final n = difficultyScheduleMode == SwmDifficultyScheduleMode.single
            ? singleTrialsPerBlock
            : trialsForLevel(level);
        for (var i = 0; i < n; i++) {
          list.add(buildProblem(level, false, b));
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
        'practiceBoxCount': practiceBoxCount,
        'practiceTrials': practiceTrials,
        'fixationDurationMs': fixationDurationMs,
        'problemTimeLimitMs': problemTimeLimitMs,
        'tokenRevealMs': tokenRevealMs,
        'isiDurationMs': isiDurationMs,
        'enableStrategyScoring': enableStrategyScoring,
        'practiceShowFeedback': practiceShowFeedback,
        'formalShowFeedback': formalShowFeedback,
        'useCantabFixedBoxLayout': useCantabFixedBoxLayout,
        'formalMarkFoundBoxes': formalMarkFoundBoxes,
        'presetLabel': presetLabel,
      };

  factory SwmTaskConfig.fromJson(Map<String, dynamic> json) {
    final modeStr = json['difficultyScheduleMode'] as String?;
    final mode = modeStr != null
        ? SwmDifficultyScheduleMode.values.firstWhere(
            (e) => e.name == modeStr,
            orElse: () => SwmDifficultyScheduleMode.customList,
          )
        : SwmDifficultyScheduleMode.customList;
    return SwmTaskConfig(
      difficultyScheduleMode: mode,
      minDifficultyLevel: (json['minDifficultyLevel'] as num?)?.toInt() ?? 2,
      maxDifficultyLevel: (json['maxDifficultyLevel'] as num?)?.toInt() ?? 8,
      difficultyStep: (json['difficultyStep'] as num?)?.toInt() ?? 1,
      trialsPerDifficultyLevel:
          (json['trialsPerDifficultyLevel'] as num?)?.toInt() ?? 0,
      singleDifficultyLevel:
          (json['singleDifficultyLevel'] as num?)?.toInt() ?? 6,
      singleTrialsPerBlock:
          (json['singleTrialsPerBlock'] as num?)?.toInt() ?? 1,
      customDifficultyLevels: (json['customDifficultyLevels'] as List?)
              ?.map((e) => (e as num).toInt())
              .toList() ??
          List<int>.from(kSwmCantabCLevels),
      totalBlocks: (json['totalBlocks'] as num?)?.toInt() ?? 1,
      enablePractice: json['enablePractice'] as bool? ?? true,
      practiceBoxCount: (json['practiceBoxCount'] as num?)?.toInt() ?? 3,
      practiceTrials: (json['practiceTrials'] as num?)?.toInt() ?? 2,
      fixationDurationMs: (json['fixationDurationMs'] as num?)?.toInt() ?? 500,
      problemTimeLimitMs: (json['problemTimeLimitMs'] as num?)?.toInt() ??
          (json['recallResponseWindowMs'] as num?)?.toInt() ??
          0,
      tokenRevealMs: (json['tokenRevealMs'] as num?)?.toInt() ?? 400,
      isiDurationMs: (json['isiDurationMs'] as num?)?.toInt() ?? 800,
      enableStrategyScoring: json['enableStrategyScoring'] as bool? ?? true,
      practiceShowFeedback: json['practiceShowFeedback'] as bool? ?? true,
      formalShowFeedback: json['formalShowFeedback'] as bool? ?? false,
      useCantabFixedBoxLayout:
          json['useCantabFixedBoxLayout'] as bool? ?? false,
      formalMarkFoundBoxes: json['formalMarkFoundBoxes'] as bool? ?? false,
      presetLabel: json['presetLabel'] as String? ?? '',
    );
  }

  void applyPreset(SwmTaskConfig preset) {
    final c = SwmTaskConfig.fromJson(preset.toJson());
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
    practiceBoxCount = c.practiceBoxCount;
    practiceTrials = c.practiceTrials;
    fixationDurationMs = c.fixationDurationMs;
    problemTimeLimitMs = c.problemTimeLimitMs;
    tokenRevealMs = c.tokenRevealMs;
    isiDurationMs = c.isiDurationMs;
    enableStrategyScoring = c.enableStrategyScoring;
    practiceShowFeedback = c.practiceShowFeedback;
    formalShowFeedback = c.formalShowFeedback;
    useCantabFixedBoxLayout = c.useCantabFixedBoxLayout;
    formalMarkFoundBoxes = c.formalMarkFoundBoxes;
    presetLabel = preset.presetLabel;
  }
}

class SwmPresets {
  SwmPresets._();

  /// 六院固定电池：保留公开研究常见的 4/6/8 箱、每级 4 题结构。
  ///
  /// SWM 的 12 个题目 onset 不足以单独承担稳定 ERP；该预设优先保证
  /// 行为指标可比性，并把连续搜索期留给前额时频分析。
  static SwmTaskConfig sixthHospitalBasic() => SwmTaskConfig(
        presetLabel: '六院基础版',
        customDifficultyLevels: List<int>.from(kSwmCantabCLevels),
        trialsPerDifficultyLevel: 0,
        problemTimeLimitMs: 0,
        enableStrategyScoring: true,
        practiceBoxCount: 3,
        practiceTrials: 4,
        useCantabFixedBoxLayout: false,
      );

  static SwmTaskConfig behavioralStandard() => SwmTaskConfig(
        presetLabel: '行为学标准(C组)',
        customDifficultyLevels: List<int>.from(kSwmCantabCLevels),
        trialsPerDifficultyLevel: 0,
        problemTimeLimitMs: 0,
        enableStrategyScoring: true,
        practiceBoxCount: 3,
        practiceTrials: 4,
        useCantabFixedBoxLayout: false,
      );

  static SwmTaskConfig erpFrontal() => SwmTaskConfig(
        presetLabel: 'ERP前额探索',
        customDifficultyLevels: [3, 5, 7],
        trialsPerDifficultyLevel: 2,
        totalBlocks: 2,
        tokenRevealMs: 500,
        useCantabFixedBoxLayout: true,
      );

  static SwmTaskConfig quickDebug() => SwmTaskConfig(
        presetLabel: '快速调试',
        customDifficultyLevels: [2, 3],
        practiceBoxCount: 2,
        useCantabFixedBoxLayout: false,
      );

  static SwmTaskConfig erpFrontal5ch() => erpFrontal();

  static List<SwmTaskConfig> all() =>
      [sixthHospitalBasic(), behavioralStandard(), erpFrontal(), quickDebug()];
}
