import 'dart:math';

/// Dot-Probe 注意偏向 · Block × 刺激时长阶梯

enum DotProbeDifficultyScheduleMode { gradient, single, customList }

enum DotProbeSide { left, right }

enum DotProbePairType {
  breastCancerNegative,
  breastCancerPositive,
  generalNegative,
  generalPositive,
  neutralNeutral,
}

extension DotProbePairTypeCode on DotProbePairType {
  String get code => switch (this) {
        DotProbePairType.breastCancerNegative => 'breast_cancer_negative',
        DotProbePairType.breastCancerPositive => 'breast_cancer_positive',
        DotProbePairType.generalNegative => 'general_negative',
        DotProbePairType.generalPositive => 'general_positive',
        DotProbePairType.neutralNeutral => 'neutral_neutral',
      };
}

class DotProbeWordPair {
  final String id;
  final DotProbePairType type;
  final String targetWord;
  final String comparisonWord;

  const DotProbeWordPair({
    required this.id,
    required this.type,
    required this.targetWord,
    required this.comparisonWord,
  });
}

const String kBreastCancerStimulusSetV1 = 'breast_cancer_words_v1_20261030';

/// 乳腺专项 V1 固定刺激集。癌症负/正词与癌症情境中性词配对；一般负/正
/// 共用一组一般中性词；中性-中性使用其余 16 个词组成 8 对。
const List<DotProbeWordPair> kBreastCancerWordPairsV1 = [
  DotProbeWordPair(
      id: 'BCN01',
      type: DotProbePairType.breastCancerNegative,
      targetWord: '癌症',
      comparisonWord: '营养'),
  DotProbeWordPair(
      id: 'BCN02',
      type: DotProbePairType.breastCancerNegative,
      targetWord: '肿瘤',
      comparisonWord: '门诊'),
  DotProbeWordPair(
      id: 'BCN03',
      type: DotProbePairType.breastCancerNegative,
      targetWord: '化疗',
      comparisonWord: '病房'),
  DotProbeWordPair(
      id: 'BCN04',
      type: DotProbePairType.breastCancerNegative,
      targetWord: '放疗',
      comparisonWord: '检查'),
  DotProbeWordPair(
      id: 'BCN05',
      type: DotProbePairType.breastCancerNegative,
      targetWord: '复发',
      comparisonWord: '报告'),
  DotProbeWordPair(
      id: 'BCN06',
      type: DotProbePairType.breastCancerNegative,
      targetWord: '转移',
      comparisonWord: '输液'),
  DotProbeWordPair(
      id: 'BCN07',
      type: DotProbePairType.breastCancerNegative,
      targetWord: '恶性',
      comparisonWord: '药物'),
  DotProbeWordPair(
      id: 'BCN08',
      type: DotProbePairType.breastCancerNegative,
      targetWord: '晚期',
      comparisonWord: '随访'),
  DotProbeWordPair(
      id: 'BCP01',
      type: DotProbePairType.breastCancerPositive,
      targetWord: '康复',
      comparisonWord: '营养'),
  DotProbeWordPair(
      id: 'BCP02',
      type: DotProbePairType.breastCancerPositive,
      targetWord: '缓解',
      comparisonWord: '门诊'),
  DotProbeWordPair(
      id: 'BCP03',
      type: DotProbePairType.breastCancerPositive,
      targetWord: '治愈',
      comparisonWord: '病房'),
  DotProbeWordPair(
      id: 'BCP04',
      type: DotProbePairType.breastCancerPositive,
      targetWord: '好转',
      comparisonWord: '检查'),
  DotProbeWordPair(
      id: 'BCP05',
      type: DotProbePairType.breastCancerPositive,
      targetWord: '痊愈',
      comparisonWord: '报告'),
  DotProbeWordPair(
      id: 'BCP06',
      type: DotProbePairType.breastCancerPositive,
      targetWord: '恢复',
      comparisonWord: '输液'),
  DotProbeWordPair(
      id: 'BCP07',
      type: DotProbePairType.breastCancerPositive,
      targetWord: '出院',
      comparisonWord: '药物'),
  DotProbeWordPair(
      id: 'BCP08',
      type: DotProbePairType.breastCancerPositive,
      targetWord: '生存',
      comparisonWord: '随访'),
  DotProbeWordPair(
      id: 'GN01',
      type: DotProbePairType.generalNegative,
      targetWord: '车祸',
      comparisonWord: '地面'),
  DotProbeWordPair(
      id: 'GN02',
      type: DotProbePairType.generalNegative,
      targetWord: '火灾',
      comparisonWord: '桌子'),
  DotProbeWordPair(
      id: 'GN03',
      type: DotProbePairType.generalNegative,
      targetWord: '地震',
      comparisonWord: '窗户'),
  DotProbeWordPair(
      id: 'GN04',
      type: DotProbePairType.generalNegative,
      targetWord: '事故',
      comparisonWord: '铅笔'),
  DotProbeWordPair(
      id: 'GN05',
      type: DotProbePairType.generalNegative,
      targetWord: '暴力',
      comparisonWord: '电视'),
  DotProbeWordPair(
      id: 'GN06',
      type: DotProbePairType.generalNegative,
      targetWord: '抢劫',
      comparisonWord: '冰箱'),
  DotProbeWordPair(
      id: 'GN07',
      type: DotProbePairType.generalNegative,
      targetWord: '溺水',
      comparisonWord: '毛巾'),
  DotProbeWordPair(
      id: 'GN08',
      type: DotProbePairType.generalNegative,
      targetWord: '中毒',
      comparisonWord: '钥匙'),
  DotProbeWordPair(
      id: 'GP01',
      type: DotProbePairType.generalPositive,
      targetWord: '奖金',
      comparisonWord: '地面'),
  DotProbeWordPair(
      id: 'GP02',
      type: DotProbePairType.generalPositive,
      targetWord: '礼物',
      comparisonWord: '桌子'),
  DotProbeWordPair(
      id: 'GP03',
      type: DotProbePairType.generalPositive,
      targetWord: '鲜花',
      comparisonWord: '窗户'),
  DotProbeWordPair(
      id: 'GP04',
      type: DotProbePairType.generalPositive,
      targetWord: '假期',
      comparisonWord: '铅笔'),
  DotProbeWordPair(
      id: 'GP05',
      type: DotProbePairType.generalPositive,
      targetWord: '旅行',
      comparisonWord: '电视'),
  DotProbeWordPair(
      id: 'GP06',
      type: DotProbePairType.generalPositive,
      targetWord: '聚会',
      comparisonWord: '冰箱'),
  DotProbeWordPair(
      id: 'GP07',
      type: DotProbePairType.generalPositive,
      targetWord: '表扬',
      comparisonWord: '毛巾'),
  DotProbeWordPair(
      id: 'GP08',
      type: DotProbePairType.generalPositive,
      targetWord: '晋升',
      comparisonWord: '钥匙'),
  DotProbeWordPair(
      id: 'NN01',
      type: DotProbePairType.neutralNeutral,
      targetWord: '雨伞',
      comparisonWord: '茶杯'),
  DotProbeWordPair(
      id: 'NN02',
      type: DotProbePairType.neutralNeutral,
      targetWord: '楼梯',
      comparisonWord: '钟表'),
  DotProbeWordPair(
      id: 'NN03',
      type: DotProbePairType.neutralNeutral,
      targetWord: '信封',
      comparisonWord: '台灯'),
  DotProbeWordPair(
      id: 'NN04',
      type: DotProbePairType.neutralNeutral,
      targetWord: '衣架',
      comparisonWord: '扫帚'),
  DotProbeWordPair(
      id: 'NN05',
      type: DotProbePairType.neutralNeutral,
      targetWord: '水杯',
      comparisonWord: '纽扣'),
  DotProbeWordPair(
      id: 'NN06',
      type: DotProbePairType.neutralNeutral,
      targetWord: '眼镜',
      comparisonWord: '拖鞋'),
  DotProbeWordPair(
      id: 'NN07',
      type: DotProbePairType.neutralNeutral,
      targetWord: '衣柜',
      comparisonWord: '书架'),
  DotProbeWordPair(
      id: 'NN08',
      type: DotProbePairType.neutralNeutral,
      targetWord: '门铃',
      comparisonWord: '插座'),
];

const List<String> kDotProbeEmotionalWords = [
  '痛苦',
  '失败',
  '死亡',
  '孤独',
  '窒息',
  '绝望',
  '焦虑',
];

const List<String> kDotProbeNeutralWords = [
  '桌子',
  '窗帘',
  '走路',
  '纸张',
  '金属',
  '日历',
  '电梯',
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
  final String pairId;
  final String pairType;
  final String stimulusSetId;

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
    this.pairId = 'generic',
    this.pairType = 'generic_emotional',
    this.stimulusSetId = 'generic_v1',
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
  bool useBreastCancerStimulusSet;
  String stimulusSetId;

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
    this.useBreastCancerStimulusSet = false,
    this.stimulusSetId = 'generic_v1',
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

    if (useBreastCancerStimulusSet) {
      list.addAll(_buildBreastCancerFormalSchedule(rng));
      return list;
    }

    final blocks = totalBlocks.clamp(1, 20);
    final levels = resolveDifficultyLevels();
    for (var b = 1; b <= blocks; b++) {
      for (final stimMs in levels) {
        final count =
            difficultyScheduleMode == DotProbeDifficultyScheduleMode.single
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

  List<DotProbeTrialSpec> _buildBreastCancerFormalSchedule(Random rng) {
    final specs = <DotProbeTrialSpec>[];
    for (var typeIndex = 0;
        typeIndex < DotProbePairType.values.length;
        typeIndex++) {
      final type = DotProbePairType.values[typeIndex];
      final pairs =
          kBreastCancerWordPairsV1.where((p) => p.type == type).toList();
      for (var pairIndex = 0; pairIndex < pairs.length; pairIndex++) {
        final pair = pairs[pairIndex];
        // 每对出现两次。四组互补安排在类别内保证：一致/不一致、目标词左右、
        // 探针左右均为 8/8；中性-中性的 targetWord 只作平衡锚点。
        final pattern = pairIndex % 4;
        final arrangements = switch (pattern) {
          0 => const [(DotProbeSide.left, true), (DotProbeSide.right, false)],
          1 => const [(DotProbeSide.left, false), (DotProbeSide.right, true)],
          2 => const [(DotProbeSide.right, true), (DotProbeSide.left, false)],
          _ => const [(DotProbeSide.right, false), (DotProbeSide.left, true)],
        };
        for (final arrangement in arrangements) {
          final targetSide = arrangement.$1;
          final congruent = arrangement.$2;
          final probeSide = congruent
              ? targetSide
              : (targetSide == DotProbeSide.left
                  ? DotProbeSide.right
                  : DotProbeSide.left);
          specs.add(DotProbeTrialSpec(
            isPractice: false,
            blockIndex: 1,
            stimDurationMs: singleStimDurationMs,
            responseWindowMs: responseWindowMs,
            emotionalWord: pair.targetWord,
            neutralWord: pair.comparisonWord,
            emotionalSide: targetSide,
            probeSide: probeSide,
            isCongruent: congruent,
            trialSeed: rng.nextInt(1 << 31),
            pairId: pair.id,
            pairType: pair.type.code,
            stimulusSetId: stimulusSetId,
          ));
        }
      }
    }
    specs.shuffle(rng);
    return specs;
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
        : (emoSide == DotProbeSide.left
            ? DotProbeSide.right
            : DotProbeSide.left);
    return DotProbeTrialSpec(
      isPractice: isPractice,
      blockIndex: blockIndex,
      stimDurationMs: stimMs,
      responseWindowMs: responseWindowMs,
      emotionalWord:
          kDotProbeEmotionalWords[rng.nextInt(kDotProbeEmotionalWords.length)],
      neutralWord:
          kDotProbeNeutralWords[rng.nextInt(kDotProbeNeutralWords.length)],
      emotionalSide: emoSide,
      probeSide: probeSide,
      isCongruent: congruent,
      trialSeed: rng.nextInt(1 << 31),
      stimulusSetId: stimulusSetId,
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
        'useBreastCancerStimulusSet': useBreastCancerStimulusSet,
        'stimulusSetId': stimulusSetId,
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
      trialsPerDifficultyLevel:
          (json['trialsPerDifficultyLevel'] as num?)?.toInt() ?? 40,
      singleStimDurationMs:
          (json['singleStimDurationMs'] as num?)?.toInt() ?? 500,
      singleTrialCountPerBlock:
          (json['singleTrialCountPerBlock'] as num?)?.toInt() ?? 80,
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
      practiceStimDurationMs:
          (json['practiceStimDurationMs'] as num?)?.toInt() ?? 750,
      practiceShowFeedback: json['practiceShowFeedback'] as bool? ?? true,
      formalShowFeedback: json['formalShowFeedback'] as bool? ?? false,
      presetLabel: json['presetLabel'] as String? ?? '',
      useBreastCancerStimulusSet:
          json['useBreastCancerStimulusSet'] as bool? ?? false,
      stimulusSetId: json['stimulusSetId'] as String? ?? 'generic_v1',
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
    useBreastCancerStimulusSet = c.useBreastCancerStimulusSet;
    stimulusSetId = c.stimulusSetId;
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

  static DotProbeTaskConfig breastCancerStudy() => DotProbeTaskConfig(
        presetLabel: 'RXWK乳腺专项',
        difficultyScheduleMode: DotProbeDifficultyScheduleMode.single,
        singleStimDurationMs: 500,
        singleTrialCountPerBlock: 80,
        totalBlocks: 1,
        responseWindowMs: 1500,
        fixationDurationMs: 500,
        isiDurationMs: 500,
        congruentRatio: 0.5,
        probeOpacity: 1.0,
        enablePractice: true,
        practiceTrials: 8,
        practiceStimDurationMs: 750,
        practiceShowFeedback: true,
        formalShowFeedback: false,
        useBreastCancerStimulusSet: true,
        stimulusSetId: kBreastCancerStimulusSetV1,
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
