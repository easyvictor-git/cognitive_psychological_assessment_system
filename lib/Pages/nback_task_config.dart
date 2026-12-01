import 'dart:math';

/// N-back 工作记忆 — Block × N 阶梯 (0/1/2-back)

const String kNbackLetterPool = 'BCDFGHJKLMNPQRSTVWXYZ';

/// C 组：0-back + 2-back；每级约 30 试；目标率 ≈30%（Owen et al., 2005）
const List<int> kNbackCantabCLevels = [0, 2];
const int kNbackCantabTrialsPerLevel = 30;
const double kNbackCantabTargetRatio = 0.30;

enum NbackDifficultyScheduleMode { gradient, single, customList }

class NbackTrialSpec {
  final bool isPractice;
  final int blockIndex;
  final int nLevel;
  final String letter;
  final bool isTarget;
  final int trialSeed;
  final int segmentIndex;
  final int positionInSegment;
  final String lureType;
  final int? lureDistance;
  final String? comparisonLetter;

  const NbackTrialSpec({
    required this.isPractice,
    required this.blockIndex,
    required this.nLevel,
    required this.letter,
    required this.isTarget,
    required this.trialSeed,
    required this.segmentIndex,
    required this.positionInSegment,
    required this.lureType,
    this.lureDistance,
    this.comparisonLetter,
  });

  String get condition => isTarget ? 'target' : 'non_target';
}

class NbackTaskConfig {
  NbackDifficultyScheduleMode difficultyScheduleMode;
  int minNLevel;
  int maxNLevel;
  int nStep;
  int trialsPerDifficultyLevel;
  int singleNLevel;
  int singleTrialCountPerBlock;
  List<int> customNLevels;

  int totalBlocks;
  double targetRatio;
  String zeroBackTargetLetter;

  bool enablePractice;
  int practiceTrials;
  int practiceNLevel;
  bool practiceShowFeedback;
  bool formalShowFeedback;

  int fixationDurationMs;
  int stimulusDisplayMs;
  int isiDurationMs;
  int responseWindowMs;

  String presetLabel;

  NbackTaskConfig({
    this.difficultyScheduleMode = NbackDifficultyScheduleMode.single,
    this.minNLevel = 0,
    this.maxNLevel = 2,
    this.nStep = 1,
    this.trialsPerDifficultyLevel = 60,
    this.singleNLevel = 2,
    this.singleTrialCountPerBlock = 60,
    List<int>? customNLevels,
    this.totalBlocks = 2,
    this.targetRatio = 0.3,
    this.zeroBackTargetLetter = 'X',
    this.enablePractice = true,
    this.practiceTrials = 10,
    this.practiceNLevel = 1,
    this.practiceShowFeedback = true,
    this.formalShowFeedback = false,
    this.fixationDurationMs = 500,
    this.stimulusDisplayMs = 500,
    this.isiDurationMs = 1500,
    this.responseWindowMs = 2000,
    this.presetLabel = '',
  }) : customNLevels = customNLevels ?? [0, 1, 2];

  List<int> resolveDifficultyLevels() {
    switch (difficultyScheduleMode) {
      case NbackDifficultyScheduleMode.single:
        return [singleNLevel.clamp(0, 4)];
      case NbackDifficultyScheduleMode.customList:
        if (customNLevels.isEmpty) return [2];
        return customNLevels.map((e) => e.clamp(0, 4)).toSet().toList()..sort();
      case NbackDifficultyScheduleMode.gradient:
        var minN = minNLevel;
        var maxN = maxNLevel;
        if (minN > maxN) {
          final t = minN;
          minN = maxN;
          maxN = t;
        }
        final step = nStep < 1 ? 1 : nStep;
        final levels = <int>[];
        for (var n = minN; n <= maxN; n += step) {
          levels.add(n.clamp(0, 4));
        }
        return levels.isEmpty ? [2] : levels;
    }
  }

  int get trialsPerBlockLadder {
    switch (difficultyScheduleMode) {
      case NbackDifficultyScheduleMode.single:
        return singleTrialCountPerBlock;
      case NbackDifficultyScheduleMode.gradient:
      case NbackDifficultyScheduleMode.customList:
        return resolveDifficultyLevels().length * trialsPerDifficultyLevel;
    }
  }

  int get formalTrialCount => trialsPerBlockLadder * totalBlocks.clamp(1, 20);
  int get practiceTrialCount => enablePractice ? practiceTrials : 0;
  int get totalTrialCount => practiceTrialCount + formalTrialCount;

  /// 正式段预期目标试次数（按 targetRatio 近似）
  int get estimatedFormalTargetCount =>
      (formalTrialCount * targetRatio).round();

  int get estimatedPracticeTargetCount =>
      enablePractice ? (practiceTrials * targetRatio).round() : 0;

  /// 当前状态机下，字母 onset 到下一字母 onset 的计划间隔。
  int get trialSoaMs => responseWindowMs + isiDurationMs + fixationDurationMs;

  String get difficultyScheduleSummary {
    switch (difficultyScheduleMode) {
      case NbackDifficultyScheduleMode.single:
        return '固定 $singleNLevel-back × $singleTrialCountPerBlock 试/Block';
      case NbackDifficultyScheduleMode.gradient:
        return 'N $minNLevel→$maxNLevel 步长$nStep，每级 $trialsPerDifficultyLevel 试';
      case NbackDifficultyScheduleMode.customList:
        return 'N ${resolveDifficultyLevels().join("→")}-back，每级 $trialsPerDifficultyLevel 试';
    }
  }

  String get scheduleSummary =>
      '$difficultyScheduleSummary · 目标 ${(targetRatio * 100).round()}% · '
      '刺激 ${stimulusDisplayMs}ms · ISI ${isiDurationMs}ms · 正式 $formalTrialCount 试'
      '${enablePractice ? " + 练习 $practiceTrials" : ""}';

  List<NbackTrialSpec> buildFullSchedule({int? shuffleSeed}) {
    final rng = Random(shuffleSeed ?? DateTime.now().millisecondsSinceEpoch);
    final list = <NbackTrialSpec>[];

    if (enablePractice) {
      list.addAll(_generateBlockTrials(
        count: practiceTrials,
        isPractice: true,
        blockIndex: 0,
        nLevel: practiceNLevel,
        rng: rng,
        segmentIndex: 0,
      ));
    }

    final blocks = totalBlocks.clamp(1, 20);
    final levels = resolveDifficultyLevels();
    for (var b = 1; b <= blocks; b++) {
      if (difficultyScheduleMode == NbackDifficultyScheduleMode.single) {
        list.addAll(_generateBlockTrials(
          count: singleTrialCountPerBlock,
          isPractice: false,
          blockIndex: b,
          nLevel: singleNLevel,
          rng: rng,
          segmentIndex: b,
        ));
      } else {
        for (var levelIndex = 0; levelIndex < levels.length; levelIndex++) {
          final n = levels[levelIndex];
          list.addAll(_generateBlockTrials(
            count: trialsPerDifficultyLevel,
            isPractice: false,
            blockIndex: b,
            nLevel: n,
            rng: rng,
            segmentIndex: (b - 1) * levels.length + levelIndex + 1,
          ));
        }
      }
    }
    return list;
  }

  List<NbackTrialSpec> _generateBlockTrials({
    required int count,
    required bool isPractice,
    required int blockIndex,
    required int nLevel,
    required Random rng,
    required int segmentIndex,
  }) {
    if (count <= 0) return [];
    final stream = <String>[];
    final specs = <NbackTrialSpec>[];

    for (var i = 0; i < count; i++) {
      var isTarget = false;
      String letter;

      if (nLevel == 0) {
        final target = zeroBackTargetLetter.trim().toUpperCase();
        isTarget = rng.nextDouble() < targetRatio;
        letter = isTarget ? target : _randomNonTargetLetter(rng, target);
      } else if (i >= nLevel && rng.nextDouble() < targetRatio) {
        isTarget = true;
        letter = stream[i - nLevel];
      } else {
        letter = _randomLetterAvoidingTarget(stream, i, nLevel, rng);
        if (i >= nLevel && letter == stream[i - nLevel]) {
          letter = _randomLetterAvoidingTarget(stream, i, nLevel, rng);
        }
      }

      stream.add(letter);
      final targetLetter = zeroBackTargetLetter.trim().toUpperCase();
      final comparisonLetter = nLevel > 0 && i >= nLevel
          ? stream[i - nLevel]
          : (nLevel == 0 ? targetLetter : null);
      var lureType = isTarget ? 'target' : 'non_lure';
      int? lureDistance;
      if (!isTarget && nLevel > 0 && i < nLevel) {
        lureType = 'warmup';
      } else if (!isTarget && nLevel > 0) {
        final maxDistance = min(i, max(4, nLevel + 1));
        for (var distance = 1; distance <= maxDistance; distance++) {
          if (distance == nLevel) continue;
          if (letter != stream[i - distance]) continue;
          lureDistance = distance;
          if (distance == nLevel - 1 && nLevel > 1) {
            lureType = 'n_minus_1_lure';
          } else if (distance == nLevel + 1) {
            lureType = 'n_plus_1_lure';
          } else {
            lureType = 'other_recent_repeat';
          }
          break;
        }
      }
      specs.add(NbackTrialSpec(
        isPractice: isPractice,
        blockIndex: blockIndex,
        nLevel: nLevel,
        letter: letter,
        isTarget: nLevel == 0
            ? letter == targetLetter
            : (i >= nLevel && letter == stream[i - nLevel]),
        trialSeed: rng.nextInt(1 << 31),
        segmentIndex: segmentIndex,
        positionInSegment: i + 1,
        lureType: nLevel == 0
            ? (isTarget ? 'zero_back_target' : 'zero_back_non_target')
            : lureType,
        lureDistance: lureDistance,
        comparisonLetter: comparisonLetter,
      ));
    }
    return specs;
  }

  String _randomLetterAvoidingTarget(
      List<String> stream, int index, int nLevel, Random rng) {
    for (var attempt = 0; attempt < 20; attempt++) {
      final letter = kNbackLetterPool[rng.nextInt(kNbackLetterPool.length)];
      if (nLevel == 0) {
        if (letter != zeroBackTargetLetter) return letter;
      } else if (index < nLevel || letter != stream[index - nLevel]) {
        return letter;
      }
    }
    return kNbackLetterPool[rng.nextInt(kNbackLetterPool.length)];
  }

  String _randomNonTargetLetter(Random rng, String exclude) {
    for (var attempt = 0; attempt < 20; attempt++) {
      final letter = kNbackLetterPool[rng.nextInt(kNbackLetterPool.length)];
      if (letter != exclude) return letter;
    }
    return 'B';
  }

  Map<String, dynamic> toJson() => {
        'difficultyScheduleMode': difficultyScheduleMode.name,
        'minNLevel': minNLevel,
        'maxNLevel': maxNLevel,
        'nStep': nStep,
        'trialsPerDifficultyLevel': trialsPerDifficultyLevel,
        'singleNLevel': singleNLevel,
        'singleTrialCountPerBlock': singleTrialCountPerBlock,
        'customNLevels': customNLevels,
        'totalBlocks': totalBlocks,
        'targetRatio': targetRatio,
        'zeroBackTargetLetter': zeroBackTargetLetter,
        'enablePractice': enablePractice,
        'practiceTrials': practiceTrials,
        'practiceNLevel': practiceNLevel,
        'practiceShowFeedback': practiceShowFeedback,
        'formalShowFeedback': formalShowFeedback,
        'fixationDurationMs': fixationDurationMs,
        'stimulusDisplayMs': stimulusDisplayMs,
        'isiDurationMs': isiDurationMs,
        'responseWindowMs': responseWindowMs,
        'presetLabel': presetLabel,
      };

  factory NbackTaskConfig.fromJson(Map<String, dynamic> json) {
    final modeStr = json['difficultyScheduleMode'] as String?;
    final mode = modeStr != null
        ? NbackDifficultyScheduleMode.values.firstWhere(
            (e) => e.name == modeStr,
            orElse: () => NbackDifficultyScheduleMode.single,
          )
        : NbackDifficultyScheduleMode.single;
    return NbackTaskConfig(
      difficultyScheduleMode: mode,
      minNLevel: (json['minNLevel'] as num?)?.toInt() ?? 0,
      maxNLevel: (json['maxNLevel'] as num?)?.toInt() ?? 2,
      nStep: (json['nStep'] as num?)?.toInt() ?? 1,
      trialsPerDifficultyLevel:
          (json['trialsPerDifficultyLevel'] as num?)?.toInt() ?? 60,
      singleNLevel: (json['singleNLevel'] as num?)?.toInt() ?? 2,
      singleTrialCountPerBlock:
          (json['singleTrialCountPerBlock'] as num?)?.toInt() ?? 60,
      customNLevels: (json['customNLevels'] as List?)
              ?.map((e) => (e as num).toInt())
              .toList() ??
          [0, 1, 2],
      totalBlocks: (json['totalBlocks'] as num?)?.toInt() ?? 2,
      targetRatio: (json['targetRatio'] as num?)?.toDouble() ?? 0.3,
      zeroBackTargetLetter: () {
        final raw = ((json['zeroBackTargetLetter'] as String?) ?? 'X')
            .trim()
            .toUpperCase();
        return raw.isEmpty ? 'X' : raw.substring(0, 1);
      }(),
      enablePractice: json['enablePractice'] as bool? ?? true,
      practiceTrials: (json['practiceTrials'] as num?)?.toInt() ?? 10,
      practiceNLevel: (json['practiceNLevel'] as num?)?.toInt() ?? 1,
      practiceShowFeedback: json['practiceShowFeedback'] as bool? ?? true,
      formalShowFeedback: json['formalShowFeedback'] as bool? ?? false,
      fixationDurationMs: (json['fixationDurationMs'] as num?)?.toInt() ?? 500,
      stimulusDisplayMs: (json['stimulusDisplayMs'] as num?)?.toInt() ?? 500,
      isiDurationMs: (json['isiDurationMs'] as num?)?.toInt() ?? 1500,
      responseWindowMs: (json['responseWindowMs'] as num?)?.toInt() ?? 2000,
      presetLabel: json['presetLabel'] as String? ?? '',
    );
  }

  void applyPreset(NbackTaskConfig preset) {
    final c = NbackTaskConfig.fromJson(preset.toJson());
    difficultyScheduleMode = c.difficultyScheduleMode;
    minNLevel = c.minNLevel;
    maxNLevel = c.maxNLevel;
    nStep = c.nStep;
    trialsPerDifficultyLevel = c.trialsPerDifficultyLevel;
    singleNLevel = c.singleNLevel;
    singleTrialCountPerBlock = c.singleTrialCountPerBlock;
    customNLevels = List<int>.from(c.customNLevels);
    totalBlocks = c.totalBlocks;
    targetRatio = c.targetRatio;
    zeroBackTargetLetter = c.zeroBackTargetLetter;
    enablePractice = c.enablePractice;
    practiceTrials = c.practiceTrials;
    practiceNLevel = c.practiceNLevel;
    practiceShowFeedback = c.practiceShowFeedback;
    formalShowFeedback = c.formalShowFeedback;
    fixationDurationMs = c.fixationDurationMs;
    stimulusDisplayMs = c.stimulusDisplayMs;
    isiDurationMs = c.isiDurationMs;
    responseWindowMs = c.responseWindowMs;
    presetLabel = preset.presetLabel;
  }
}

class NbackPresets {
  NbackPresets._();

  /// 基础认知功能组合：文献中最常见、最容易解释的 0/2-back 负荷对比。
  /// 60 试/负荷在 30% 目标率下合计约 36 个目标：负荷 ERP 稳定，
  /// 合并负荷后的 target vs non-target 作为次要、门槛级 ERP 对比。
  static NbackTaskConfig basicBattery() => NbackTaskConfig(
        presetLabel: '基础版（约24分钟组合）',
        difficultyScheduleMode: NbackDifficultyScheduleMode.customList,
        customNLevels: const [0, 2],
        trialsPerDifficultyLevel: 60,
        totalBlocks: 1,
        targetRatio: 0.30,
        zeroBackTargetLetter: 'X',
        practiceTrials: 8,
        // 与正式段主规则（2-back /「上上个」）一致，避免练习判分与「怎么玩」冲突。
        practiceNLevel: 2,
        fixationDurationMs: 300,
        stimulusDisplayMs: 500,
        isiDurationMs: 500,
        responseWindowMs: 1200,
        formalShowFeedback: false,
      );

  static NbackTaskConfig behavioralStandard() => NbackTaskConfig(
        presetLabel: '行为学标准(C组)',
        difficultyScheduleMode: NbackDifficultyScheduleMode.customList,
        customNLevels: List<int>.from(kNbackCantabCLevels),
        trialsPerDifficultyLevel: kNbackCantabTrialsPerLevel,
        totalBlocks: 2,
        targetRatio: kNbackCantabTargetRatio,
        zeroBackTargetLetter: 'X',
        practiceTrials: 10,
        practiceNLevel: 1,
        fixationDurationMs: 500,
        stimulusDisplayMs: 500,
        isiDurationMs: 1500,
        responseWindowMs: 2000,
      );

  /// 乳腺外科 RXWK 课题固定协议（2026-10-30）。
  static NbackTaskConfig rxwkBreastStudy() => NbackTaskConfig(
        presetLabel: 'RXWK乳腺专项',
        difficultyScheduleMode: NbackDifficultyScheduleMode.customList,
        customNLevels: const [0, 2],
        trialsPerDifficultyLevel: 36,
        totalBlocks: 1,
        targetRatio: 0.30,
        zeroBackTargetLetter: 'X',
        enablePractice: true,
        practiceTrials: 12,
        practiceNLevel: 2,
        practiceShowFeedback: true,
        formalShowFeedback: false,
        fixationDurationMs: 500,
        stimulusDisplayMs: 800,
        isiDurationMs: 1500,
        responseWindowMs: 2000,
      );

  static NbackTaskConfig erpFrontal5ch() => NbackTaskConfig(
        presetLabel: 'ERP前额探索',
        difficultyScheduleMode: NbackDifficultyScheduleMode.customList,
        customNLevels: const [0, 1, 2],
        trialsPerDifficultyLevel: 45,
        totalBlocks: 2,
        targetRatio: 0.33,
        practiceTrials: 12,
        practiceNLevel: 1,
        fixationDurationMs: 500,
        stimulusDisplayMs: 500,
        isiDurationMs: 2000,
        responseWindowMs: 2500,
      );

  static NbackTaskConfig quickDebug() => NbackTaskConfig(
        presetLabel: '快速调试',
        difficultyScheduleMode: NbackDifficultyScheduleMode.single,
        singleNLevel: 1,
        singleTrialCountPerBlock: 12,
        totalBlocks: 1,
        practiceTrials: 4,
      );

  static List<NbackTaskConfig> all() => [
        basicBattery(),
        behavioralStandard(),
        erpFrontal5ch(),
        quickDebug(),
      ];
}
