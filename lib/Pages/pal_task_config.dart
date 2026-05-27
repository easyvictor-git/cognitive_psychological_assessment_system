import 'dart:math';

enum PalDifficultyScheduleMode { gradient, single, customList }

const List<String> kPalSymbols = ['★', '●', '■', '▲', '◆', '♥', '♣', '♠'];

/// CANTAB C 组：配对数阶梯 1→2→3→6→8；每框编码 3000 ms；错误重学 ≤5 次
const List<int> kPalCantabCLevels = [1, 2, 3, 6, 8];
const int kPalCantabEncodingMsPerBox = 3000;
const int kPalCantabMaxRetriesPerStage = 5;

class PalTrialSpec {
  final bool isPractice;
  final int blockIndex;
  final int pairCount;
  final List<int> boxSymbols;
  final int cueBoxIndex;
  final int correctBoxIndex;
  final String stageId;
  final int recallIndexInStage;
  final bool isLastRecallInStage;
  final int trialSeed;

  const PalTrialSpec({
    required this.isPractice,
    required this.blockIndex,
    required this.pairCount,
    required this.boxSymbols,
    required this.cueBoxIndex,
    required this.correctBoxIndex,
    required this.stageId,
    required this.recallIndexInStage,
    required this.isLastRecallInStage,
    required this.trialSeed,
  });
}

class PalTaskConfig {
  PalDifficultyScheduleMode difficultyScheduleMode;
  int minDifficultyLevel;
  int maxDifficultyLevel;
  int difficultyStep;
  int trialsPerDifficultyLevel;
  int singleDifficultyLevel;
  int singleTrialsPerBlock;
  List<int> customDifficultyLevels;

  int totalBlocks;
  bool enablePractice;
  int practicePairCount;
  int practiceTrials;
  /// 全网格同时呈现时长（备用）；CANTAB 标准用 [encodingMsPerBox] 逐框呈现
  int encodingDurationMs;
  int encodingMsPerBox;
  int maxRetriesPerStage;
  /// 0 = 回忆无时限（CANTAB 标准）
  int recallResponseWindowMs;
  int fixationDurationMs;
  int isiDurationMs;
  int gridColumns;
  bool practiceShowFeedback;
  bool formalShowFeedback;
  String presetLabel;

  PalTaskConfig({
    this.difficultyScheduleMode = PalDifficultyScheduleMode.customList,
    this.minDifficultyLevel = 1,
    this.maxDifficultyLevel = 8,
    this.difficultyStep = 1,
    this.trialsPerDifficultyLevel = 1,
    this.singleDifficultyLevel = 6,
    this.singleTrialsPerBlock = 1,
    List<int>? customDifficultyLevels,
    this.totalBlocks = 1,
    this.enablePractice = true,
    this.practicePairCount = 2,
    this.practiceTrials = 1,
    this.encodingDurationMs = 5000,
    this.encodingMsPerBox = kPalCantabEncodingMsPerBox,
    this.maxRetriesPerStage = kPalCantabMaxRetriesPerStage,
    this.recallResponseWindowMs = 0,
    this.fixationDurationMs = 500,
    this.isiDurationMs = 1000,
    this.gridColumns = 4,
    this.practiceShowFeedback = true,
    this.formalShowFeedback = false,
    this.presetLabel = '',
  }) : customDifficultyLevels = customDifficultyLevels ?? [1, 2, 3, 6, 8];

  int _clampPairs(int n) => n.clamp(1, 8);

  List<int> resolveDifficultyLevels() {
    switch (difficultyScheduleMode) {
      case PalDifficultyScheduleMode.single:
        return [_clampPairs(singleDifficultyLevel)];
      case PalDifficultyScheduleMode.customList:
        if (customDifficultyLevels.isEmpty) return [6];
        return customDifficultyLevels.map(_clampPairs).toSet().toList()..sort();
      case PalDifficultyScheduleMode.gradient:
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
          levels.add(_clampPairs(n));
        }
        return levels.isEmpty ? [6] : levels;
    }
  }

  int get trialsPerBlockLadder {
    switch (difficultyScheduleMode) {
      case PalDifficultyScheduleMode.single:
        return singleTrialsPerBlock;
      case PalDifficultyScheduleMode.gradient:
      case PalDifficultyScheduleMode.customList:
        return resolveDifficultyLevels().length * trialsPerDifficultyLevel;
    }
  }

  String get difficultyScheduleSummary {
    switch (difficultyScheduleMode) {
      case PalDifficultyScheduleMode.single:
        return '固定 $_clampPairs(singleDifficultyLevel) 对';
      case PalDifficultyScheduleMode.gradient:
        return '配对数梯度 $_clampPairs(minDifficultyLevel)→$_clampPairs(maxDifficultyLevel)';
      case PalDifficultyScheduleMode.customList:
        return '配对数 ${resolveDifficultyLevels().join("→")}';
    }
  }

  int get recallsPerBlockLadder {
    var sum = 0;
    for (final level in resolveDifficultyLevels()) {
      sum += level;
    }
    if (difficultyScheduleMode == PalDifficultyScheduleMode.single) {
      return singleTrialsPerBlock * _clampPairs(singleDifficultyLevel);
    }
    return sum * (trialsPerDifficultyLevel > 0 ? trialsPerDifficultyLevel : 1);
  }

  int get formalTrialCount => recallsPerBlockLadder * totalBlocks.clamp(1, 20);

  int get practiceRecallCount =>
      enablePractice ? practiceTrials * _clampPairs(practicePairCount) : 0;

  int get totalRecallCount => practiceRecallCount + formalTrialCount;

  int _msPerRecallTrial(int pairCount) {
    final nBoxes = pairCount * 2;
    final enc = nBoxes * encodingMsPerBox;
    final recall = recallResponseWindowMs > 0 ? recallResponseWindowMs : 8000;
    return fixationDurationMs + enc + recall + isiDurationMs;
  }

  double estimatedDurationMinutes() {
    var ms = 0;
    if (enablePractice) {
      ms += practiceRecallCount * _msPerRecallTrial(_clampPairs(practicePairCount));
    }
    final blocks = totalBlocks.clamp(1, 20);
    if (difficultyScheduleMode == PalDifficultyScheduleMode.single) {
      final n = _clampPairs(singleDifficultyLevel);
      ms += blocks * singleTrialsPerBlock * n * _msPerRecallTrial(n);
    } else {
      for (var b = 0; b < blocks; b++) {
        for (final level in resolveDifficultyLevels()) {
          final reps = trialsPerDifficultyLevel > 0 ? trialsPerDifficultyLevel : 1;
          for (var r = 0; r < reps; r++) {
            ms += level * _msPerRecallTrial(level);
          }
        }
      }
    }
    return ms / 60000.0;
  }

  String get scheduleSummary =>
      '$difficultyScheduleSummary · 正式 $formalTrialCount 次回忆'
      '（$totalBlocks 段 × 每段 $recallsPerBlockLadder）'
      '${enablePractice ? " + 练习 $practiceRecallCount" : ""}'
      ' · 重学≤$maxRetriesPerStage · 编码 ${encodingMsPerBox}ms/框';

  List<PalTrialSpec> buildFullSchedule({int? shuffleSeed}) {
    final rng = Random(shuffleSeed ?? DateTime.now().millisecondsSinceEpoch);
    final list = <PalTrialSpec>[];

    List<PalTrialSpec> buildStage(int pairCount, bool practice, int block) {
      final n = _clampPairs(pairCount);
      final nBoxes = n * 2;
      final placements = <int>[];
      for (var s = 0; s < n; s++) {
        placements.add(s);
        placements.add(s);
      }
      placements.shuffle(rng);
      final stageId = 'b${block}_p${n}_${rng.nextInt(1 << 20)}';
      final specs = <PalTrialSpec>[];
      for (var p = 0; p < n; p++) {
        final boxesForPair = <int>[];
        for (var i = 0; i < nBoxes; i++) {
          if (placements[i] == p) boxesForPair.add(i);
        }
        final cueBox = boxesForPair[rng.nextInt(boxesForPair.length)];
        final correctBox = boxesForPair.firstWhere((b) => b != cueBox);
        specs.add(PalTrialSpec(
          isPractice: practice,
          blockIndex: block,
          pairCount: n,
          boxSymbols: List<int>.from(placements),
          cueBoxIndex: cueBox,
          correctBoxIndex: correctBox,
          stageId: stageId,
          recallIndexInStage: p,
          isLastRecallInStage: p == n - 1,
          trialSeed: rng.nextInt(1 << 31),
        ));
      }
      return specs;
    }

    if (enablePractice) {
      final pPairs = _clampPairs(practicePairCount);
      for (var t = 0; t < practiceTrials; t++) {
        list.addAll(buildStage(pPairs, true, 0));
      }
    }

    final blocks = totalBlocks.clamp(1, 20);
    final levels = resolveDifficultyLevels();
    for (var b = 1; b <= blocks; b++) {
      for (final level in levels) {
        final reps = difficultyScheduleMode == PalDifficultyScheduleMode.single
            ? singleTrialsPerBlock
            : (trialsPerDifficultyLevel > 0 ? trialsPerDifficultyLevel : 1);
        for (var r = 0; r < reps; r++) {
          list.addAll(buildStage(level, false, b));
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
        'practicePairCount': practicePairCount,
        'practiceTrials': practiceTrials,
        'encodingDurationMs': encodingDurationMs,
        'encodingMsPerBox': encodingMsPerBox,
        'maxRetriesPerStage': maxRetriesPerStage,
        'recallResponseWindowMs': recallResponseWindowMs,
        'fixationDurationMs': fixationDurationMs,
        'isiDurationMs': isiDurationMs,
        'gridColumns': gridColumns,
        'practiceShowFeedback': practiceShowFeedback,
        'formalShowFeedback': formalShowFeedback,
        'presetLabel': presetLabel,
      };

  factory PalTaskConfig.fromJson(Map<String, dynamic> json) {
    final modeStr = json['difficultyScheduleMode'] as String?;
    final mode = modeStr != null
        ? PalDifficultyScheduleMode.values.firstWhere(
            (e) => e.name == modeStr,
            orElse: () => PalDifficultyScheduleMode.customList,
          )
        : PalDifficultyScheduleMode.customList;
    return PalTaskConfig(
      difficultyScheduleMode: mode,
      minDifficultyLevel: (json['minDifficultyLevel'] as num?)?.toInt() ?? 1,
      maxDifficultyLevel: (json['maxDifficultyLevel'] as num?)?.toInt() ?? 8,
      difficultyStep: (json['difficultyStep'] as num?)?.toInt() ?? 1,
      trialsPerDifficultyLevel: (json['trialsPerDifficultyLevel'] as num?)?.toInt() ?? 1,
      singleDifficultyLevel: (json['singleDifficultyLevel'] as num?)?.toInt() ?? 6,
      singleTrialsPerBlock: (json['singleTrialsPerBlock'] as num?)?.toInt() ?? 1,
      customDifficultyLevels: (json['customDifficultyLevels'] as List?)
              ?.map((e) => (e as num).toInt())
              .toList() ??
          [1, 2, 3, 6, 8],
      totalBlocks: (json['totalBlocks'] as num?)?.toInt() ?? 1,
      enablePractice: json['enablePractice'] as bool? ?? true,
      practicePairCount: (json['practicePairCount'] as num?)?.toInt() ?? 2,
      practiceTrials: (json['practiceTrials'] as num?)?.toInt() ?? 1,
      encodingDurationMs: (json['encodingDurationMs'] as num?)?.toInt() ?? 5000,
      encodingMsPerBox: (json['encodingMsPerBox'] as num?)?.toInt() ?? kPalCantabEncodingMsPerBox,
      maxRetriesPerStage: (json['maxRetriesPerStage'] as num?)?.toInt() ?? kPalCantabMaxRetriesPerStage,
      recallResponseWindowMs: (json['recallResponseWindowMs'] as num?)?.toInt() ?? 0,
      fixationDurationMs: (json['fixationDurationMs'] as num?)?.toInt() ?? 500,
      isiDurationMs: (json['isiDurationMs'] as num?)?.toInt() ?? 1000,
      gridColumns: (json['gridColumns'] as num?)?.toInt() ?? 4,
      practiceShowFeedback: json['practiceShowFeedback'] as bool? ?? true,
      formalShowFeedback: json['formalShowFeedback'] as bool? ?? false,
      presetLabel: json['presetLabel'] as String? ?? '',
    );
  }

  void applyPreset(PalTaskConfig preset) {
    final c = PalTaskConfig.fromJson(preset.toJson());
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
    practicePairCount = c.practicePairCount;
    practiceTrials = c.practiceTrials;
    encodingDurationMs = c.encodingDurationMs;
    encodingMsPerBox = c.encodingMsPerBox;
    maxRetriesPerStage = c.maxRetriesPerStage;
    recallResponseWindowMs = c.recallResponseWindowMs;
    fixationDurationMs = c.fixationDurationMs;
    isiDurationMs = c.isiDurationMs;
    gridColumns = c.gridColumns;
    practiceShowFeedback = c.practiceShowFeedback;
    formalShowFeedback = c.formalShowFeedback;
    presetLabel = preset.presetLabel;
  }
}

class PalPresets {
  PalPresets._();

  static PalTaskConfig behavioralStandard() => PalTaskConfig(
        presetLabel: '行为学标准(C组)',
        difficultyScheduleMode: PalDifficultyScheduleMode.customList,
        customDifficultyLevels: List<int>.from(kPalCantabCLevels),
        encodingMsPerBox: kPalCantabEncodingMsPerBox,
        maxRetriesPerStage: kPalCantabMaxRetriesPerStage,
        recallResponseWindowMs: 0,
        practicePairCount: 2,
        totalBlocks: 1,
      );

  static PalTaskConfig erpFrontal() => PalTaskConfig(
        presetLabel: 'ERP前额探索',
        difficultyScheduleMode: PalDifficultyScheduleMode.customList,
        customDifficultyLevels: [2, 4, 6],
        trialsPerDifficultyLevel: 2,
        totalBlocks: 2,
        encodingDurationMs: 4000,
        practicePairCount: 2,
      );

  static PalTaskConfig quickDebug() => PalTaskConfig(
        presetLabel: '快速调试',
        customDifficultyLevels: [1, 2],
        practicePairCount: 1,
      );

  static PalTaskConfig erpFrontal5ch() => erpFrontal();

  static List<PalTaskConfig> all() => [behavioralStandard(), erpFrontal(), quickDebug()];
}
