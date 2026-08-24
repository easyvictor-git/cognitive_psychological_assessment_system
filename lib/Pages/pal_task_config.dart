import 'dart:math';

enum PalDifficultyScheduleMode { gradient, single, customList }

/// Distinct load levels used by the published clinical PAL protocol.
///
/// This project implements the published task structure independently. It is not
/// a licensed CANTAB delivery and must not be treated as norm-equivalent without
/// an equivalence study.
const List<int> kPalClassicLevels = [1, 2, 3, 6, 8];

/// Eight scored stages in the published clinical protocol.
///
/// The repeated low-load stages are part of the protocol and contribute to the
/// first-trial memory score (maximum raw score: 26).
const List<int> kPalClassicClinicalStageLoads = [1, 1, 2, 2, 3, 3, 6, 8];

/// Backwards-compatible export name used by older settings screens.
const List<int> kPalCantabCLevels = kPalClassicLevels;

const int kPalClassicEncodingMsPerBox = 3000;
const int kPalClassicMaxAttemptsPerStage = 10;

/// Legacy constants retained for callers compiled against schema 1.x.
const int kPalCantabEncodingMsPerBox = kPalClassicEncodingMsPerBox;
const int kPalCantabMaxRetriesPerStage = kPalClassicMaxAttemptsPerStage - 1;

class PalPatternElementSpec {
  final int shape;
  final int colorIndex;
  final bool filled;
  final double xNorm;
  final double yNorm;
  final double radiusNorm;

  const PalPatternElementSpec({
    required this.shape,
    required this.colorIndex,
    required this.filled,
    required this.xNorm,
    required this.yNorm,
    required this.radiusNorm,
  });

  Map<String, dynamic> toJson() => {
        'shape': shape,
        'colorIndex': colorIndex,
        'filled': filled,
        'xNorm': xNorm,
        'yNorm': yNorm,
        'radiusNorm': radiusNorm,
      };
}

class PalPatternVisualSpec {
  final int seed;
  final int backgroundArgb;
  final List<PalPatternElementSpec> elements;

  const PalPatternVisualSpec({
    required this.seed,
    required this.backgroundArgb,
    required this.elements,
  });

  factory PalPatternVisualSpec.generate(int seed) {
    final random = Random(seed);
    final count = 5 + random.nextInt(3);
    return PalPatternVisualSpec(
      seed: seed,
      backgroundArgb: 0xFFFFFBEB,
      elements: List.generate(count, (_) {
        return PalPatternElementSpec(
          shape: random.nextInt(4),
          colorIndex: random.nextInt(8),
          filled: random.nextBool(),
          xNorm: 0.16 + random.nextDouble() * 0.68,
          yNorm: 0.16 + random.nextDouble() * 0.68,
          radiusNorm: 0.08 + random.nextDouble() * 0.14,
        );
      }),
    );
  }

  Map<String, dynamic> toJson() => {
        'seed': seed,
        'backgroundArgb': backgroundArgb,
        'elements': elements.map((e) => e.toJson()).toList(),
      };
}

class PalStageSpec {
  final bool isPractice;
  final int blockIndex;
  final int patternCount;
  final int boxCount;
  final List<int?> boxPatternIds;
  final List<int> recallPatternIds;
  final String stageId;
  final int stageIndexInBlock;
  final int repetitionIndex;
  final int stageSeed;

  const PalStageSpec({
    required this.isPractice,
    required this.blockIndex,
    required this.patternCount,
    required this.boxCount,
    required this.boxPatternIds,
    required this.recallPatternIds,
    required this.stageId,
    required this.stageIndexInBlock,
    required this.repetitionIndex,
    required this.stageSeed,
  });

  int boxIndexForPattern(int patternId) => boxPatternIds.indexOf(patternId);

  int patternSeed(int patternId) =>
      (stageSeed ^ ((patternId + 1) * 0x45D9F3B)) & 0x7FFFFFFF;

  PalPatternVisualSpec patternVisualSpec(int patternId) =>
      PalPatternVisualSpec.generate(patternSeed(patternId));

  List<Map<String, dynamic>> get normalizedBoxLayout => List.generate(
        boxCount,
        (index) => {
          'boxIndex': index,
          'centerXNorm': 0.5 + 0.42 * cos(-pi / 2 + 2 * pi * index / boxCount),
          'centerYNorm': 0.5 + 0.42 * sin(-pi / 2 + 2 * pi * index / boxCount),
          'patternId': boxPatternIds[index],
          if (boxPatternIds[index] != null)
            'patternSeed': patternSeed(boxPatternIds[index]!),
        },
      );

  Map<String, dynamic> get stimulusSpecification => {
        'layoutType': 'radial_normalized',
        'boxCount': boxCount,
        'boxes': normalizedBoxLayout,
        'patterns': [
          for (var patternId = 0; patternId < patternCount; patternId++)
            {
              'patternId': patternId,
              ...patternVisualSpec(patternId).toJson(),
            },
        ],
        'encodingOrder': List<int>.generate(boxCount, (i) => i),
        'recallPatternIds': recallPatternIds,
      };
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
  int practicePatternCount;
  int practiceStages;
  int encodingMsPerBox;
  int maxAttemptsPerStage;
  int recallCueOnlyMs;
  int recallResponseWindowMs;
  int fixationDurationMs;
  int retentionDurationMs;
  int isiDurationMs;
  bool practiceShowFeedback;
  bool formalShowFeedback;
  bool stopAfterFailedStage;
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
    this.practicePatternCount = 2,
    this.practiceStages = 1,
    this.encodingMsPerBox = kPalClassicEncodingMsPerBox,
    this.maxAttemptsPerStage = kPalClassicMaxAttemptsPerStage,
    this.recallCueOnlyMs = 0,
    this.recallResponseWindowMs = 0,
    this.fixationDurationMs = 500,
    this.retentionDurationMs = 500,
    this.isiDurationMs = 700,
    this.practiceShowFeedback = true,
    this.formalShowFeedback = false,
    this.stopAfterFailedStage = true,
    this.presetLabel = '',
  }) : customDifficultyLevels = customDifficultyLevels ??
            List<int>.from(kPalClassicClinicalStageLoads);

  int _clampPatterns(int n) => n.clamp(1, 8);

  int boxCountForPatternCount(int patternCount) =>
      _clampPatterns(patternCount) > 6 ? 8 : 6;

  List<int> resolveDifficultyLevels() {
    switch (difficultyScheduleMode) {
      case PalDifficultyScheduleMode.single:
        return [_clampPatterns(singleDifficultyLevel)];
      case PalDifficultyScheduleMode.customList:
        if (customDifficultyLevels.isEmpty) return [6];
        return customDifficultyLevels.map(_clampPatterns).toList();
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
          levels.add(_clampPatterns(n));
        }
        return levels.isEmpty ? [6] : levels.toSet().toList()
          ..sort();
    }
  }

  int repetitionsForLevel() =>
      difficultyScheduleMode == PalDifficultyScheduleMode.single
          ? singleTrialsPerBlock.clamp(1, 20)
          : trialsPerDifficultyLevel.clamp(1, 20);

  int get stagesPerBlock =>
      resolveDifficultyLevels().length * repetitionsForLevel();

  int get formalStageCount => stagesPerBlock * totalBlocks.clamp(1, 20);

  int get recallsPerBlockLadder {
    final perLadder = resolveDifficultyLevels().fold<int>(
      0,
      (sum, level) => sum + level,
    );
    return perLadder * repetitionsForLevel();
  }

  /// First-attempt recall opportunities. Retries add rows at runtime.
  int get formalTrialCount => recallsPerBlockLadder * totalBlocks.clamp(1, 20);

  int get practiceRecallCount => enablePractice
      ? practiceStages.clamp(1, 20) * _clampPatterns(practicePatternCount)
      : 0;

  int get totalRecallCount => practiceRecallCount + formalTrialCount;

  String get difficultyScheduleSummary {
    switch (difficultyScheduleMode) {
      case PalDifficultyScheduleMode.single:
        return '固定 ${_clampPatterns(singleDifficultyLevel)} 个图形';
      case PalDifficultyScheduleMode.gradient:
        return '图形数梯度 ${_clampPatterns(minDifficultyLevel)}→${_clampPatterns(maxDifficultyLevel)}';
      case PalDifficultyScheduleMode.customList:
        return '图形数 ${resolveDifficultyLevels().join("→")}';
    }
  }

  bool get followsClassicBehavioralStructure =>
      difficultyScheduleMode == PalDifficultyScheduleMode.customList &&
      _sameLevels(
        resolveDifficultyLevels(),
        kPalClassicClinicalStageLoads,
      ) &&
      trialsPerDifficultyLevel == 1 &&
      totalBlocks == 1 &&
      encodingMsPerBox == kPalClassicEncodingMsPerBox &&
      maxAttemptsPerStage == kPalClassicMaxAttemptsPerStage &&
      recallCueOnlyMs == 0 &&
      recallResponseWindowMs == 0 &&
      !formalShowFeedback &&
      stopAfterFailedStage;

  String get protocolId => followsClassicBehavioralStructure
      ? 'published_clinical_pal_1_1_2_2_3_3_6_8'
      : 'adapted_visuospatial_pal';

  bool _sameLevels(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  double estimatedDurationMinutes() {
    double estimateStage(int patternCount) {
      final boxes = boxCountForPatternCount(patternCount);
      final cueMs = recallCueOnlyMs +
          (recallResponseWindowMs > 0
              ? min(recallResponseWindowMs, 2500)
              : 1800);
      return (fixationDurationMs +
              boxes * encodingMsPerBox +
              retentionDurationMs +
              patternCount * (cueMs + isiDurationMs))
          .toDouble();
    }

    var ms = 0.0;
    if (enablePractice) {
      ms += practiceStages.clamp(1, 20) *
          estimateStage(_clampPatterns(practicePatternCount));
    }
    final repeats = repetitionsForLevel();
    for (var block = 0; block < totalBlocks.clamp(1, 20); block++) {
      for (final level in resolveDifficultyLevels()) {
        ms += repeats * estimateStage(level);
      }
    }
    return ms * 1.15 / 60000.0;
  }

  String get scheduleSummary =>
      '$difficultyScheduleSummary · 正式 $formalStageCount 个阶段/'
      '$formalTrialCount 次首次回忆'
      '${enablePractice ? " + 练习 $practiceRecallCount 次" : ""}'
      ' · 每阶段最多 $maxAttemptsPerStage 次学习'
      ' · 编码 ${encodingMsPerBox}ms/框';

  List<PalStageSpec> buildFullSchedule({int? shuffleSeed}) {
    final rng = Random(shuffleSeed ?? DateTime.now().millisecondsSinceEpoch);
    final stages = <PalStageSpec>[];

    PalStageSpec buildStage({
      required int patternCount,
      required bool practice,
      required int block,
      required int stageIndexInBlock,
      required int repetitionIndex,
    }) {
      final load = _clampPatterns(patternCount);
      final boxCount = boxCountForPatternCount(load);
      final patternIds = List<int>.generate(load, (i) => i)..shuffle(rng);
      final positions = List<int>.generate(boxCount, (i) => i)..shuffle(rng);
      final layout = List<int?>.filled(boxCount, null);
      for (var i = 0; i < patternIds.length; i++) {
        layout[positions[i]] = patternIds[i];
      }
      final recallOrder = List<int>.generate(load, (i) => i)..shuffle(rng);
      final stageSeed = rng.nextInt(1 << 31);
      final stageId = practice
          ? 'practice_${stageIndexInBlock}_$stageSeed'
          : 'b${block}_s${stageIndexInBlock}_l${load}_$stageSeed';
      return PalStageSpec(
        isPractice: practice,
        blockIndex: block,
        patternCount: load,
        boxCount: boxCount,
        boxPatternIds: List<int?>.unmodifiable(layout),
        recallPatternIds: List<int>.unmodifiable(recallOrder),
        stageId: stageId,
        stageIndexInBlock: stageIndexInBlock,
        repetitionIndex: repetitionIndex,
        stageSeed: stageSeed,
      );
    }

    if (enablePractice) {
      for (var i = 0; i < practiceStages.clamp(1, 20); i++) {
        stages.add(buildStage(
          patternCount: practicePatternCount,
          practice: true,
          block: 0,
          stageIndexInBlock: i + 1,
          repetitionIndex: i + 1,
        ));
      }
    }

    final levels = resolveDifficultyLevels();
    final repetitions = repetitionsForLevel();
    for (var block = 1; block <= totalBlocks.clamp(1, 20); block++) {
      var stageIndex = 0;
      for (final level in levels) {
        for (var repetition = 1; repetition <= repetitions; repetition++) {
          stageIndex++;
          stages.add(buildStage(
            patternCount: level,
            practice: false,
            block: block,
            stageIndexInBlock: stageIndex,
            repetitionIndex: repetition,
          ));
        }
      }
    }
    return stages;
  }

  Map<String, dynamic> toJson() => {
        'schemaVersion': 2,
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
        'practicePatternCount': practicePatternCount,
        'practiceStages': practiceStages,
        'encodingMsPerBox': encodingMsPerBox,
        'maxAttemptsPerStage': maxAttemptsPerStage,
        'recallCueOnlyMs': recallCueOnlyMs,
        'recallResponseWindowMs': recallResponseWindowMs,
        'fixationDurationMs': fixationDurationMs,
        'retentionDurationMs': retentionDurationMs,
        'isiDurationMs': isiDurationMs,
        'practiceShowFeedback': practiceShowFeedback,
        'formalShowFeedback': formalShowFeedback,
        'stopAfterFailedStage': stopAfterFailedStage,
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
    final storedSchemaVersion = (json['schemaVersion'] as num?)?.toInt() ?? 1;
    final legacyRetries = (json['maxRetriesPerStage'] as num?)?.toInt();
    final storedLevels = (json['customDifficultyLevels'] as List?)
            ?.map((e) => (e as num).toInt())
            .toList() ??
        List<int>.from(kPalClassicClinicalStageLoads);
    final isLegacyBehavioralPreset = storedSchemaVersion < 2 &&
        json['customDifficultyLevels'] != null &&
        _sameIntSequence(storedLevels, kPalClassicLevels) &&
        ((json['encodingMsPerBox'] as num?)?.toInt() ??
                kPalClassicEncodingMsPerBox) ==
            kPalClassicEncodingMsPerBox &&
        ((json['totalBlocks'] as num?)?.toInt() ?? 1) == 1 &&
        ((json['trialsPerDifficultyLevel'] as num?)?.toInt() ?? 1) == 1;
    return PalTaskConfig(
      difficultyScheduleMode: mode,
      minDifficultyLevel: (json['minDifficultyLevel'] as num?)?.toInt() ?? 1,
      maxDifficultyLevel: (json['maxDifficultyLevel'] as num?)?.toInt() ?? 8,
      difficultyStep: (json['difficultyStep'] as num?)?.toInt() ?? 1,
      trialsPerDifficultyLevel:
          (json['trialsPerDifficultyLevel'] as num?)?.toInt() ?? 1,
      singleDifficultyLevel:
          (json['singleDifficultyLevel'] as num?)?.toInt() ?? 6,
      singleTrialsPerBlock:
          (json['singleTrialsPerBlock'] as num?)?.toInt() ?? 1,
      customDifficultyLevels: isLegacyBehavioralPreset
          ? List<int>.from(kPalClassicClinicalStageLoads)
          : storedLevels,
      totalBlocks: (json['totalBlocks'] as num?)?.toInt() ?? 1,
      enablePractice: json['enablePractice'] as bool? ?? true,
      practicePatternCount: (json['practicePatternCount'] as num?)?.toInt() ??
          (json['practicePairCount'] as num?)?.toInt() ??
          2,
      practiceStages: (json['practiceStages'] as num?)?.toInt() ??
          (json['practiceTrials'] as num?)?.toInt() ??
          1,
      encodingMsPerBox: (json['encodingMsPerBox'] as num?)?.toInt() ??
          kPalClassicEncodingMsPerBox,
      maxAttemptsPerStage: (json['maxAttemptsPerStage'] as num?)?.toInt() ??
          (isLegacyBehavioralPreset
              ? kPalClassicMaxAttemptsPerStage
              : legacyRetries == null
                  ? kPalClassicMaxAttemptsPerStage
                  : legacyRetries + 1),
      recallCueOnlyMs: (json['recallCueOnlyMs'] as num?)?.toInt() ?? 0,
      recallResponseWindowMs:
          (json['recallResponseWindowMs'] as num?)?.toInt() ?? 0,
      fixationDurationMs: (json['fixationDurationMs'] as num?)?.toInt() ?? 500,
      retentionDurationMs:
          (json['retentionDurationMs'] as num?)?.toInt() ?? 500,
      isiDurationMs: (json['isiDurationMs'] as num?)?.toInt() ?? 700,
      practiceShowFeedback: json['practiceShowFeedback'] as bool? ?? true,
      formalShowFeedback: json['formalShowFeedback'] as bool? ?? false,
      stopAfterFailedStage: json['stopAfterFailedStage'] as bool? ?? true,
      presetLabel: isLegacyBehavioralPreset
          ? '经典PAL临床结构（行为）'
          : json['presetLabel'] as String? ?? '',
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
    practicePatternCount = c.practicePatternCount;
    practiceStages = c.practiceStages;
    encodingMsPerBox = c.encodingMsPerBox;
    maxAttemptsPerStage = c.maxAttemptsPerStage;
    recallCueOnlyMs = c.recallCueOnlyMs;
    recallResponseWindowMs = c.recallResponseWindowMs;
    fixationDurationMs = c.fixationDurationMs;
    retentionDurationMs = c.retentionDurationMs;
    isiDurationMs = c.isiDurationMs;
    practiceShowFeedback = c.practiceShowFeedback;
    formalShowFeedback = c.formalShowFeedback;
    stopAfterFailedStage = c.stopAfterFailedStage;
    presetLabel = preset.presetLabel;
  }
}

class PalPresets {
  PalPresets._();

  /// 基础认知功能组合：保留经典 1,1,2,2,3,3,6,8 负荷和 3000 ms/框，
  /// 以便报告 26 分首次记忆原始分；把重学上限压到 2 次并继续后续阶段，
  /// 因此是研究短版，不能套用商业常模或调整后错误分。
  static PalTaskConfig basicBattery() => PalTaskConfig(
        presetLabel: '基础版（约24分钟组合）',
        difficultyScheduleMode: PalDifficultyScheduleMode.customList,
        customDifficultyLevels: List<int>.from(kPalClassicClinicalStageLoads),
        trialsPerDifficultyLevel: 1,
        totalBlocks: 1,
        encodingMsPerBox: kPalClassicEncodingMsPerBox,
        maxAttemptsPerStage: 2,
        recallCueOnlyMs: 500,
        recallResponseWindowMs: 3000,
        fixationDurationMs: 400,
        retentionDurationMs: 500,
        isiDurationMs: 300,
        practicePatternCount: 2,
        practiceStages: 1,
        formalShowFeedback: false,
        stopAfterFailedStage: false,
      );

  static PalTaskConfig behavioralStandard() => PalTaskConfig(
        presetLabel: '经典PAL临床结构（行为）',
        difficultyScheduleMode: PalDifficultyScheduleMode.customList,
        customDifficultyLevels: List<int>.from(kPalClassicClinicalStageLoads),
        encodingMsPerBox: kPalClassicEncodingMsPerBox,
        maxAttemptsPerStage: kPalClassicMaxAttemptsPerStage,
        recallCueOnlyMs: 0,
        recallResponseWindowMs: 0,
        practicePatternCount: 2,
        totalBlocks: 1,
        stopAfterFailedStage: true,
      );

  static PalTaskConfig erpFrontal() => PalTaskConfig(
        presetLabel: 'ERP前额研究（改编）',
        difficultyScheduleMode: PalDifficultyScheduleMode.customList,
        customDifficultyLevels: const [2, 3, 6, 8],
        trialsPerDifficultyLevel: 2,
        totalBlocks: 1,
        encodingMsPerBox: 1800,
        maxAttemptsPerStage: 3,
        recallCueOnlyMs: 650,
        retentionDurationMs: 700,
        practicePatternCount: 2,
        stopAfterFailedStage: false,
      );

  static PalTaskConfig quickDebug() => PalTaskConfig(
        presetLabel: '快速调试',
        customDifficultyLevels: const [1, 2],
        enablePractice: false,
        encodingMsPerBox: 150,
        fixationDurationMs: 100,
        retentionDurationMs: 100,
        recallCueOnlyMs: 100,
        recallResponseWindowMs: 1500,
        isiDurationMs: 100,
        maxAttemptsPerStage: 1,
        stopAfterFailedStage: false,
      );

  static PalTaskConfig erpFrontal5ch() => erpFrontal();

  static List<PalTaskConfig> all() => [
        basicBattery(),
        behavioralStandard(),
        erpFrontal(),
        quickDebug(),
      ];
}

bool _sameIntSequence(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
