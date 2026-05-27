import 'dart:math';

import 'dms_stimulus.dart';

/// DMS 延迟匹配样本 — Block × 延迟阶梯；图案为单图 / 四宫格 / 九宫格组合。

enum DmsDifficultyScheduleMode { gradient, single, customList }

enum DmsShape { circle, square, triangle }

enum DmsFillPattern { solid, stripes, dots, cross }

/// 呈现布局：每格一种基础图形。
enum DmsGridMode { single, grid4, grid9 }

/// 非匹配试次：改变 1 或 2 个宫格内的图形（位置会打乱）。
enum DmsNonMatchDifficulty { oneCell, twoCells }

class DmsTrialSpec {
  final bool isPractice;
  final int blockIndex;
  final int delaySec;
  final DmsGridMode gridMode;
  final DmsNonMatchDifficulty nonMatchDifficulty;
  final List<DmsCellSpec> sampleCells;
  final List<DmsCellSpec> testCells;
  final bool isMatch;
  final int trialSeed;

  const DmsTrialSpec({
    required this.isPractice,
    required this.blockIndex,
    required this.delaySec,
    required this.gridMode,
    required this.nonMatchDifficulty,
    required this.sampleCells,
    required this.testCells,
    required this.isMatch,
    required this.trialSeed,
  });

  String get condition => isMatch ? 'match' : 'non_match';

  /// 兼容旧字段：首格形状名。
  String get sampleShape => sampleCells.first.shape.name;
  int get sampleColor => sampleCells.first.color;
  String get testShape => testCells.first.shape.name;
  int get testColor => testCells.first.color;
}

const List<int> kDmsColorPalette = [
  0xFFE53935,
  0xFF1E88E5,
  0xFF43A047,
  0xFFF9A825,
  0xFF8E24AA,
];

class DmsTaskConfig {
  DmsDifficultyScheduleMode difficultyScheduleMode;
  int minDelaySec;
  int maxDelaySec;
  int delayStepSec;
  int trialsPerDifficultyLevel;
  int singleDelaySec;
  int singleTrialCountPerBlock;
  List<int> customDelayLevels;

  DmsGridMode gridMode;
  DmsNonMatchDifficulty nonMatchDifficulty;

  int totalBlocks;
  double matchRatio;

  bool enablePractice;
  int practiceTrials;
  int practiceDelaySec;
  bool practiceShowFeedback;
  bool formalShowFeedback;

  int fixationDurationMs;
  int sampleDisplayMs;
  int isiDurationMs;
  int responseWindowMs;

  String presetLabel;

  DmsTaskConfig({
    this.difficultyScheduleMode = DmsDifficultyScheduleMode.single,
    this.minDelaySec = 0,
    this.maxDelaySec = 8,
    this.delayStepSec = 4,
    this.trialsPerDifficultyLevel = 16,
    this.singleDelaySec = 4,
    this.singleTrialCountPerBlock = 48,
    List<int>? customDelayLevels,
    this.gridMode = DmsGridMode.grid4,
    this.nonMatchDifficulty = DmsNonMatchDifficulty.oneCell,
    this.totalBlocks = 1,
    this.matchRatio = 0.5,
    this.enablePractice = true,
    this.practiceTrials = 6,
    this.practiceDelaySec = 0,
    this.practiceShowFeedback = true,
    this.formalShowFeedback = false,
    this.fixationDurationMs = 500,
    this.sampleDisplayMs = 600,
    this.isiDurationMs = 500,
    this.responseWindowMs = 3000,
    this.presetLabel = '',
  }) : customDelayLevels = customDelayLevels ?? [0, 4, 8];

  List<int> resolveDifficultyLevels() {
    switch (difficultyScheduleMode) {
      case DmsDifficultyScheduleMode.single:
        return [singleDelaySec];
      case DmsDifficultyScheduleMode.customList:
        if (customDelayLevels.isEmpty) return [4];
        return customDelayLevels.toSet().toList()..sort();
      case DmsDifficultyScheduleMode.gradient:
        var minD = minDelaySec;
        var maxD = maxDelaySec;
        if (minD > maxD) {
          final t = minD;
          minD = maxD;
          maxD = t;
        }
        final step = delayStepSec < 1 ? 1 : delayStepSec;
        final levels = <int>[];
        for (var d = minD; d <= maxD; d += step) {
          levels.add(d);
        }
        return levels.isEmpty ? [4] : levels;
    }
  }

  int get trialsPerBlockLadder {
    switch (difficultyScheduleMode) {
      case DmsDifficultyScheduleMode.single:
        return singleTrialCountPerBlock;
      case DmsDifficultyScheduleMode.gradient:
      case DmsDifficultyScheduleMode.customList:
        return resolveDifficultyLevels().length * trialsPerDifficultyLevel;
    }
  }

  int get formalTrialCount => trialsPerBlockLadder * totalBlocks.clamp(1, 20);
  int get practiceTrialCount => enablePractice ? practiceTrials : 0;
  int get totalTrialCount => practiceTrialCount + formalTrialCount;

  double estimatedDurationMinutes() {
    final levels = resolveDifficultyLevels();
    final avgDelayMs = levels.isEmpty
        ? singleDelaySec * 1000
        : levels.reduce((a, b) => a + b) / levels.length * 1000;
    final perTrial =
        fixationDurationMs + sampleDisplayMs + avgDelayMs.round() + responseWindowMs + isiDurationMs;
    return (perTrial * totalTrialCount) / 60000.0;
  }

  String get gridModeSummary => gridMode.label;

  String get nonMatchSummary => nonMatchDifficulty == DmsNonMatchDifficulty.twoCells ? '改 2 格' : '改 1 格';

  String get difficultyScheduleSummary {
    switch (difficultyScheduleMode) {
      case DmsDifficultyScheduleMode.single:
        return '延迟 ${singleDelaySec}s × $singleTrialCountPerBlock 试/Block';
      case DmsDifficultyScheduleMode.gradient:
        return '延迟 ${minDelaySec}→${maxDelaySec}s 步长${delayStepSec}s，每级 $trialsPerDifficultyLevel 试';
      case DmsDifficultyScheduleMode.customList:
        return '延迟 ${resolveDifficultyLevels().join("→")}s，每级 $trialsPerDifficultyLevel 试';
    }
  }

  String get scheduleSummary =>
      '$difficultyScheduleSummary · $gridModeSummary · 非匹配$nonMatchSummary · '
      '匹配 ${(matchRatio * 100).round()}% · 样本 ${sampleDisplayMs}ms · 正式 $formalTrialCount 试'
      '${enablePractice ? " + 练习 $practiceTrials" : ""}';

  List<DmsTrialSpec> buildFullSchedule({int? shuffleSeed}) {
    final rng = Random(shuffleSeed ?? DateTime.now().millisecondsSinceEpoch);
    final list = <DmsTrialSpec>[];

    if (enablePractice) {
      list.addAll(_generateTrials(
        count: practiceTrials,
        isPractice: true,
        blockIndex: 0,
        delaySec: practiceDelaySec,
        rng: rng,
      ));
    }

    final blocks = totalBlocks.clamp(1, 20);
    final levels = resolveDifficultyLevels();
    for (var b = 1; b <= blocks; b++) {
      for (final delay in levels) {
        list.addAll(_generateTrials(
          count: difficultyScheduleMode == DmsDifficultyScheduleMode.single
              ? singleTrialCountPerBlock
              : trialsPerDifficultyLevel,
          isPractice: false,
          blockIndex: b,
          delaySec: delay,
          rng: rng,
        ));
      }
    }
    return list;
  }

  List<DmsTrialSpec> _generateTrials({
    required int count,
    required bool isPractice,
    required int blockIndex,
    required int delaySec,
    required Random rng,
  }) {
    if (count <= 0) return [];
    final nMatch = (count * matchRatio).round().clamp(0, count);
    final nNonMatch = count - nMatch;
    final specs = <DmsTrialSpec>[];
    for (var i = 0; i < nMatch; i++) {
      specs.add(_randomTrial(true, isPractice, blockIndex, delaySec, rng));
    }
    for (var i = 0; i < nNonMatch; i++) {
      specs.add(_randomTrial(false, isPractice, blockIndex, delaySec, rng));
    }
    specs.shuffle(rng);
    return specs;
  }

  DmsTrialSpec _randomTrial(
    bool isMatch,
    bool isPractice,
    int blockIndex,
    int delaySec,
    Random rng,
  ) {
    final n = gridMode.cellCount;
    final sample = _randomCells(n, rng);
    final test = _buildTestCells(sample, isMatch, nonMatchDifficulty, rng);
    return DmsTrialSpec(
      isPractice: isPractice,
      blockIndex: blockIndex,
      delaySec: delaySec,
      gridMode: gridMode,
      nonMatchDifficulty: nonMatchDifficulty,
      sampleCells: sample,
      testCells: test,
      isMatch: isMatch,
      trialSeed: rng.nextInt(1 << 31),
    );
  }

  List<DmsCellSpec> _randomCells(int n, Random rng) {
    return List.generate(n, (_) => _randomCell(rng));
  }

  DmsCellSpec _randomCell(Random rng) {
    return DmsCellSpec(
      shape: DmsShape.values[rng.nextInt(DmsShape.values.length)],
      color: kDmsColorPalette[rng.nextInt(kDmsColorPalette.length)],
      pattern: DmsFillPattern.values[rng.nextInt(DmsFillPattern.values.length)],
    );
  }

  DmsCellSpec _randomCellDistinct(Random rng, {required Set<String> avoidSignatures}) {
    for (var attempt = 0; attempt < 32; attempt++) {
      final c = _randomCell(rng);
      if (!avoidSignatures.contains(c.signature)) return c;
    }
    return _randomCell(rng);
  }

  /// 匹配：相同 multiset，仅打乱宫格位置。非匹配：替换 1～2 格后打乱。
  List<DmsCellSpec> _buildTestCells(
    List<DmsCellSpec> sample,
    bool isMatch,
    DmsNonMatchDifficulty difficulty,
    Random rng,
  ) {
    final test = List<DmsCellSpec>.from(sample);
    if (isMatch) {
      test.shuffle(rng);
      return test;
    }
    final changeCount = difficulty == DmsNonMatchDifficulty.twoCells
        ? (sample.length >= 2 ? 2 : 1)
        : 1;
    final indices = List.generate(test.length, (i) => i)..shuffle(rng);
    final used = test.map((c) => c.signature).toSet();
    for (var i = 0; i < changeCount && i < indices.length; i++) {
      final idx = indices[i];
      used.remove(test[idx].signature);
      test[idx] = _randomCellDistinct(rng, avoidSignatures: used);
      used.add(test[idx].signature);
    }
    test.shuffle(rng);
    if (dmsCellsMultisetEqual(sample, test)) {
      final idx = rng.nextInt(test.length);
      final used2 = test.map((c) => c.signature).toSet()..remove(test[idx].signature);
      test[idx] = _randomCellDistinct(rng, avoidSignatures: used2);
    }
    return test;
  }

  Map<String, dynamic> toJson() => {
        'difficultyScheduleMode': difficultyScheduleMode.name,
        'minDelaySec': minDelaySec,
        'maxDelaySec': maxDelaySec,
        'delayStepSec': delayStepSec,
        'trialsPerDifficultyLevel': trialsPerDifficultyLevel,
        'singleDelaySec': singleDelaySec,
        'singleTrialCountPerBlock': singleTrialCountPerBlock,
        'customDelayLevels': customDelayLevels,
        'gridMode': gridMode.name,
        'nonMatchDifficulty': nonMatchDifficulty.name,
        'totalBlocks': totalBlocks,
        'matchRatio': matchRatio,
        'enablePractice': enablePractice,
        'practiceTrials': practiceTrials,
        'practiceDelaySec': practiceDelaySec,
        'practiceShowFeedback': practiceShowFeedback,
        'formalShowFeedback': formalShowFeedback,
        'fixationDurationMs': fixationDurationMs,
        'sampleDisplayMs': sampleDisplayMs,
        'isiDurationMs': isiDurationMs,
        'responseWindowMs': responseWindowMs,
        'presetLabel': presetLabel,
      };

  factory DmsTaskConfig.fromJson(Map<String, dynamic> json) {
    final modeStr = json['difficultyScheduleMode'] as String?;
    final mode = modeStr != null
        ? DmsDifficultyScheduleMode.values.firstWhere(
            (e) => e.name == modeStr,
            orElse: () => DmsDifficultyScheduleMode.single,
          )
        : DmsDifficultyScheduleMode.single;
    final gridStr = json['gridMode'] as String?;
    final grid = gridStr != null
        ? DmsGridMode.values.firstWhere((e) => e.name == gridStr, orElse: () => DmsGridMode.grid4)
        : DmsGridMode.grid4;
    final nmStr = json['nonMatchDifficulty'] as String?;
    final nm = nmStr != null
        ? DmsNonMatchDifficulty.values.firstWhere(
            (e) => e.name == nmStr,
            orElse: () => DmsNonMatchDifficulty.oneCell,
          )
        : DmsNonMatchDifficulty.oneCell;
    return DmsTaskConfig(
      difficultyScheduleMode: mode,
      minDelaySec: (json['minDelaySec'] as num?)?.toInt() ?? 0,
      maxDelaySec: (json['maxDelaySec'] as num?)?.toInt() ?? 8,
      delayStepSec: (json['delayStepSec'] as num?)?.toInt() ?? 4,
      trialsPerDifficultyLevel: (json['trialsPerDifficultyLevel'] as num?)?.toInt() ?? 16,
      singleDelaySec: (json['singleDelaySec'] as num?)?.toInt() ?? 4,
      singleTrialCountPerBlock: (json['singleTrialCountPerBlock'] as num?)?.toInt() ?? 48,
      customDelayLevels: (json['customDelayLevels'] as List?)?.map((e) => (e as num).toInt()).toList() ?? [0, 4, 8],
      gridMode: grid,
      nonMatchDifficulty: nm,
      totalBlocks: (json['totalBlocks'] as num?)?.toInt() ?? 1,
      matchRatio: (json['matchRatio'] as num?)?.toDouble() ?? 0.5,
      enablePractice: json['enablePractice'] as bool? ?? true,
      practiceTrials: (json['practiceTrials'] as num?)?.toInt() ?? 6,
      practiceDelaySec: (json['practiceDelaySec'] as num?)?.toInt() ?? 0,
      practiceShowFeedback: json['practiceShowFeedback'] as bool? ?? true,
      formalShowFeedback: json['formalShowFeedback'] as bool? ?? false,
      fixationDurationMs: (json['fixationDurationMs'] as num?)?.toInt() ?? 500,
      sampleDisplayMs: (json['sampleDisplayMs'] as num?)?.toInt() ?? 600,
      isiDurationMs: (json['isiDurationMs'] as num?)?.toInt() ?? 500,
      responseWindowMs: (json['responseWindowMs'] as num?)?.toInt() ?? 3000,
      presetLabel: json['presetLabel'] as String? ?? '',
    );
  }

  void applyPreset(DmsTaskConfig preset) {
    final c = DmsTaskConfig.fromJson(preset.toJson());
    difficultyScheduleMode = c.difficultyScheduleMode;
    minDelaySec = c.minDelaySec;
    maxDelaySec = c.maxDelaySec;
    delayStepSec = c.delayStepSec;
    trialsPerDifficultyLevel = c.trialsPerDifficultyLevel;
    singleDelaySec = c.singleDelaySec;
    singleTrialCountPerBlock = c.singleTrialCountPerBlock;
    customDelayLevels = List<int>.from(c.customDelayLevels);
    gridMode = c.gridMode;
    nonMatchDifficulty = c.nonMatchDifficulty;
    totalBlocks = c.totalBlocks;
    matchRatio = c.matchRatio;
    enablePractice = c.enablePractice;
    practiceTrials = c.practiceTrials;
    practiceDelaySec = c.practiceDelaySec;
    practiceShowFeedback = c.practiceShowFeedback;
    formalShowFeedback = c.formalShowFeedback;
    fixationDurationMs = c.fixationDurationMs;
    sampleDisplayMs = c.sampleDisplayMs;
    isiDurationMs = c.isiDurationMs;
    responseWindowMs = c.responseWindowMs;
    presetLabel = preset.presetLabel;
  }
}

class DmsPresets {
  DmsPresets._();

  static DmsTaskConfig behavioralStandard() => DmsTaskConfig(
        presetLabel: '行为学标准(C组)',
        difficultyScheduleMode: DmsDifficultyScheduleMode.gradient,
        minDelaySec: 0,
        maxDelaySec: 8,
        delayStepSec: 4,
        trialsPerDifficultyLevel: 16,
        totalBlocks: 1,
        matchRatio: 0.5,
        gridMode: DmsGridMode.grid4,
        nonMatchDifficulty: DmsNonMatchDifficulty.oneCell,
        practiceTrials: 6,
        practiceDelaySec: 0,
        sampleDisplayMs: 700,
      );

  static DmsTaskConfig erpFrontal5ch() => DmsTaskConfig(
        presetLabel: 'ERP前额探索',
        difficultyScheduleMode: DmsDifficultyScheduleMode.gradient,
        minDelaySec: 0,
        maxDelaySec: 8,
        delayStepSec: 4,
        trialsPerDifficultyLevel: 24,
        totalBlocks: 2,
        matchRatio: 0.5,
        gridMode: DmsGridMode.grid4,
        nonMatchDifficulty: DmsNonMatchDifficulty.oneCell,
        practiceTrials: 8,
        sampleDisplayMs: 700,
        isiDurationMs: 300,
      );

  static DmsTaskConfig quickDebug() => DmsTaskConfig(
        presetLabel: '快速调试',
        difficultyScheduleMode: DmsDifficultyScheduleMode.single,
        singleDelaySec: 0,
        singleTrialCountPerBlock: 12,
        gridMode: DmsGridMode.grid4,
        practiceTrials: 3,
        sampleDisplayMs: 800,
      );

  static List<DmsTaskConfig> all() => [
        behavioralStandard(),
        erpFrontal5ch(),
        quickDebug(),
      ];
}
