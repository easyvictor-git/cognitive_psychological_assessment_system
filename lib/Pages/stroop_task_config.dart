import 'dart:math';

/// Stroop 色词任务配置（Excel C 组 + ERP 预设）

class StroopColorOption {
  final String id;
  final String word;
  final int colorValue;

  const StroopColorOption({
    required this.id,
    required this.word,
    required this.colorValue,
  });
}

/// 固定词表顺序：2 色取前 2 个，4 色取前 4 个，以此类推
const List<StroopColorOption> kStroopColorPalette = [
  StroopColorOption(id: 'red', word: '红', colorValue: 0xFFE53935),
  StroopColorOption(id: 'blue', word: '蓝', colorValue: 0xFF1E88E5),
  StroopColorOption(id: 'green', word: '绿', colorValue: 0xFF43A047),
  StroopColorOption(id: 'yellow', word: '黄', colorValue: 0xFFF9A825),
  StroopColorOption(id: 'purple', word: '紫', colorValue: 0xFF8E24AA),
  StroopColorOption(id: 'orange', word: '橙', colorValue: 0xFFFB8C00),
];

/// 难度阶梯：选项数（颜色数）从少到多 / 固定 / 自定义列表
enum StroopDifficultyScheduleMode {
  gradient,
  single,
  customList,
}

class StroopTrialSpec {
  final bool isPractice;
  final int blockIndex;

  /// 本试次可用选项数（palette 前 N 色）
  final int colorCount;
  final String word;
  final String wordColorId;
  final String inkColorId;
  final bool isCongruent;
  final int trialSeed;

  const StroopTrialSpec({
    required this.isPractice,
    required this.blockIndex,
    required this.colorCount,
    required this.word,
    required this.wordColorId,
    required this.inkColorId,
    required this.isCongruent,
    required this.trialSeed,
  });

  String get condition => isCongruent ? 'congruent' : 'incongruent';
}

class StroopTaskConfig {
  StroopDifficultyScheduleMode difficultyScheduleMode;
  int minColorCount;
  int maxColorCount;
  int colorCountStep;
  int trialsPerDifficultyLevel;
  int singleColorCount;
  int singleTrialCountPerBlock;
  List<int> customColorCounts;

  int totalBlocks;
  double incongruentRatio;
  int maxConsecutiveIncongruent;

  bool enablePractice;
  int practiceColorCount;
  int practiceTrials;
  bool practiceShowFeedback;
  bool formalShowFeedback;

  int fixationDurationMs;
  int isiDurationMs;

  /// 中央色词呈现时长（ms）；之后隐藏，按钮仍可反应至 responseWindowMs
  int stimulusDisplayMs;

  /// 自 stimulusOnset 起允许反应的总时长（ms）
  int responseWindowMs;
  double fontSizePt;

  /// 中性灰背景（部分 ERP 实验室用于稳定亮度）；默认关闭，使用白底
  bool useGrayBackground;

  String presetLabel;

  StroopTaskConfig({
    this.difficultyScheduleMode = StroopDifficultyScheduleMode.single,
    this.minColorCount = 2,
    this.maxColorCount = 4,
    this.colorCountStep = 1,
    this.trialsPerDifficultyLevel = 18,
    this.singleColorCount = 4,
    this.singleTrialCountPerBlock = 72,
    List<int>? customColorCounts,
    this.totalBlocks = 1,
    this.incongruentRatio = 0.5,
    this.maxConsecutiveIncongruent = 3,
    this.enablePractice = true,
    this.practiceColorCount = 4,
    this.practiceTrials = 16,
    this.practiceShowFeedback = true,
    this.formalShowFeedback = false,
    this.fixationDurationMs = 500,
    this.isiDurationMs = 500,
    this.stimulusDisplayMs = 450,
    this.responseWindowMs = 1500,
    this.fontSizePt = 80,
    this.useGrayBackground = false,
    this.presetLabel = '',
  }) : customColorCounts = customColorCounts ?? [2, 3, 4];

  List<StroopColorOption> colorsForCount(int n) {
    final c = n.clamp(2, kStroopColorPalette.length);
    return kStroopColorPalette.sublist(0, c);
  }

  List<StroopColorOption> activeColors() => colorsForCount(singleColorCount);

  List<int> resolveDifficultyLevels() {
    switch (difficultyScheduleMode) {
      case StroopDifficultyScheduleMode.single:
        return [_clampColorCount(singleColorCount)];
      case StroopDifficultyScheduleMode.customList:
        if (customColorCounts.isEmpty) return [4];
        final sorted = customColorCounts.map(_clampColorCount).toSet().toList()
          ..sort();
        return sorted;
      case StroopDifficultyScheduleMode.gradient:
        var minC = minColorCount;
        var maxC = maxColorCount;
        if (minC > maxC) {
          final t = minC;
          minC = maxC;
          maxC = t;
        }
        final step = colorCountStep < 1 ? 1 : colorCountStep;
        final levels = <int>[];
        for (var n = minC; n <= maxC; n += step) {
          levels.add(_clampColorCount(n));
        }
        return levels.isEmpty ? [4] : levels;
    }
  }

  int _clampColorCount(int n) => n.clamp(2, kStroopColorPalette.length);

  /// 有效色词呈现时长（须小于反应窗）
  int get effectiveStimulusDisplayMs {
    final maxDisplay = responseWindowMs - 100;
    return stimulusDisplayMs.clamp(150, maxDisplay > 150 ? maxDisplay : 150);
  }

  /// 单个 Block 内走完一整条难度阶梯的试次数
  int get trialsPerBlockLadder {
    switch (difficultyScheduleMode) {
      case StroopDifficultyScheduleMode.single:
        return singleTrialCountPerBlock;
      case StroopDifficultyScheduleMode.gradient:
      case StroopDifficultyScheduleMode.customList:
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
      case StroopDifficultyScheduleMode.single:
        return '固定 $_clampColorCount(singleColorCount) 选项 × $singleTrialCountPerBlock 试/Block';
      case StroopDifficultyScheduleMode.gradient:
        return '梯度 $_clampColorCount(minColorCount)→$_clampColorCount(maxColorCount) 步长$colorCountStep，每级 $trialsPerDifficultyLevel 试';
      case StroopDifficultyScheduleMode.customList:
        return '自定义 ${resolveDifficultyLevels().join("→")}，每级 $trialsPerDifficultyLevel 试';
    }
  }

  String get scheduleSummary {
    return '$difficultyScheduleSummary · 不一致 ${(incongruentRatio * 100).round()}%'
        ' · 正式 $formalTrialCount 试（$totalBlocks Block × $trialsPerBlockLadder）'
        '${enablePractice ? " + 练习 $practiceTrials（$practiceColorCount色）" : ""}';
  }

  /// 练习 → 每个 Block 内重复完整难度阶梯（或固定难度）
  List<StroopTrialSpec> buildFullSchedule({int? shuffleSeed}) {
    final rng = Random(shuffleSeed ?? DateTime.now().millisecondsSinceEpoch);
    final list = <StroopTrialSpec>[];

    if (enablePractice) {
      list.addAll(_generateTrials(
        count: practiceTrials,
        isPractice: true,
        blockIndex: 0,
        colorCount: _clampColorCount(practiceColorCount),
        rng: rng,
      ));
    }

    final blocks = totalBlocks.clamp(1, 20);
    final levels = resolveDifficultyLevels();
    for (var b = 1; b <= blocks; b++) {
      for (final level in levels) {
        list.addAll(_generateTrials(
          count: difficultyScheduleMode == StroopDifficultyScheduleMode.single
              ? singleTrialCountPerBlock
              : trialsPerDifficultyLevel,
          isPractice: false,
          blockIndex: b,
          colorCount: level,
          rng: rng,
        ));
      }
    }

    return list;
  }

  List<StroopTrialSpec> _generateTrials({
    required int count,
    required bool isPractice,
    required int blockIndex,
    required int colorCount,
    required Random rng,
  }) {
    if (count <= 0) return [];
    final colors = colorsForCount(colorCount);
    var nIncongruent = (count * incongruentRatio).round().clamp(0, count);
    var nCongruent = count - nIncongruent;

    final specs = <StroopTrialSpec>[];
    for (var i = 0; i < nCongruent; i++) {
      specs.add(
          _randomTrial(colors, colorCount, true, isPractice, blockIndex, rng));
    }
    for (var i = 0; i < nIncongruent; i++) {
      specs.add(
          _randomTrial(colors, colorCount, false, isPractice, blockIndex, rng));
    }

    return _shuffleWithIncongruentCap(specs, rng);
  }

  StroopTrialSpec _randomTrial(
    List<StroopColorOption> colors,
    int colorCount,
    bool congruent,
    bool isPractice,
    int blockIndex,
    Random rng,
  ) {
    final wordColor = colors[rng.nextInt(colors.length)];
    StroopColorOption inkColor;
    if (congruent) {
      inkColor = wordColor;
    } else {
      final others = colors.where((c) => c.id != wordColor.id).toList();
      inkColor = others[rng.nextInt(others.length)];
    }
    return StroopTrialSpec(
      isPractice: isPractice,
      blockIndex: blockIndex,
      colorCount: colorCount,
      word: wordColor.word,
      wordColorId: wordColor.id,
      inkColorId: inkColor.id,
      isCongruent: congruent,
      trialSeed: rng.nextInt(1 << 31),
    );
  }

  List<StroopTrialSpec> _shuffleWithIncongruentCap(
      List<StroopTrialSpec> specs, Random rng) {
    if (specs.length <= 1) return specs;
    final maxCap = maxConsecutiveIncongruent.clamp(1, 10);
    for (var attempt = 0; attempt < 400; attempt++) {
      specs.shuffle(rng);
      if (_maxConsecutiveIncongruent(specs) <= maxCap) return specs;
    }
    return specs;
  }

  int _maxConsecutiveIncongruent(List<StroopTrialSpec> specs) {
    var maxRun = 0;
    var run = 0;
    for (final s in specs) {
      if (!s.isCongruent) {
        run++;
        if (run > maxRun) maxRun = run;
      } else {
        run = 0;
      }
    }
    return maxRun;
  }

  Map<String, dynamic> toJson() => {
        'difficultyScheduleMode': difficultyScheduleMode.name,
        'minColorCount': minColorCount,
        'maxColorCount': maxColorCount,
        'colorCountStep': colorCountStep,
        'trialsPerDifficultyLevel': trialsPerDifficultyLevel,
        'singleColorCount': singleColorCount,
        'singleTrialCountPerBlock': singleTrialCountPerBlock,
        'customColorCounts': customColorCounts,
        'totalBlocks': totalBlocks,
        'incongruentRatio': incongruentRatio,
        'maxConsecutiveIncongruent': maxConsecutiveIncongruent,
        'enablePractice': enablePractice,
        'practiceColorCount': practiceColorCount,
        'practiceTrials': practiceTrials,
        'practiceShowFeedback': practiceShowFeedback,
        'formalShowFeedback': formalShowFeedback,
        'fixationDurationMs': fixationDurationMs,
        'isiDurationMs': isiDurationMs,
        'stimulusDisplayMs': stimulusDisplayMs,
        'responseWindowMs': responseWindowMs,
        'fontSizePt': fontSizePt,
        'useGrayBackground': useGrayBackground,
        'presetLabel': presetLabel,
        // 兼容旧版读取
        'colorCount': singleColorCount,
        'formalTrialCount': formalTrialCount,
      };

  factory StroopTaskConfig.fromJson(Map<String, dynamic> json) {
    final modeStr = json['difficultyScheduleMode'] as String?;
    StroopDifficultyScheduleMode mode;
    if (modeStr != null) {
      mode = StroopDifficultyScheduleMode.values.firstWhere(
        (e) => e.name == modeStr,
        orElse: () => StroopDifficultyScheduleMode.single,
      );
    } else {
      mode = StroopDifficultyScheduleMode.single;
    }

    final legacyColor = (json['colorCount'] as num?)?.toInt() ?? 4;
    final legacyFormal = (json['formalTrialCount'] as num?)?.toInt();
    final legacyBlocks = (json['totalBlocks'] as num?)?.toInt() ?? 1;

    var singleCount =
        (json['singleColorCount'] as num?)?.toInt() ?? legacyColor;
    var singlePerBlock =
        (json['singleTrialCountPerBlock'] as num?)?.toInt() ?? 72;
    if (legacyFormal != null && modeStr == null) {
      singlePerBlock = (legacyFormal / legacyBlocks).ceil().clamp(1, 100000);
    }

    return StroopTaskConfig(
      difficultyScheduleMode: mode,
      minColorCount: (json['minColorCount'] as num?)?.toInt() ?? 2,
      maxColorCount: (json['maxColorCount'] as num?)?.toInt() ?? 4,
      colorCountStep: (json['colorCountStep'] as num?)?.toInt() ?? 1,
      trialsPerDifficultyLevel:
          (json['trialsPerDifficultyLevel'] as num?)?.toInt() ?? 18,
      singleColorCount: singleCount,
      singleTrialCountPerBlock: singlePerBlock,
      customColorCounts: (json['customColorCounts'] as List?)
              ?.map((e) => (e as num).toInt())
              .toList() ??
          [2, 3, 4],
      totalBlocks: legacyBlocks,
      incongruentRatio: (json['incongruentRatio'] as num?)?.toDouble() ?? 0.5,
      maxConsecutiveIncongruent:
          (json['maxConsecutiveIncongruent'] as num?)?.toInt() ?? 3,
      enablePractice: json['enablePractice'] as bool? ?? true,
      practiceColorCount:
          (json['practiceColorCount'] as num?)?.toInt() ?? legacyColor,
      practiceTrials: (json['practiceTrials'] as num?)?.toInt() ?? 16,
      practiceShowFeedback: json['practiceShowFeedback'] as bool? ?? true,
      formalShowFeedback: json['formalShowFeedback'] as bool? ?? false,
      fixationDurationMs: (json['fixationDurationMs'] as num?)?.toInt() ?? 500,
      isiDurationMs: (json['isiDurationMs'] as num?)?.toInt() ?? 500,
      stimulusDisplayMs: (json['stimulusDisplayMs'] as num?)?.toInt() ?? 450,
      responseWindowMs: (json['responseWindowMs'] as num?)?.toInt() ?? 1500,
      fontSizePt: (json['fontSizePt'] as num?)?.toDouble() ?? 80,
      useGrayBackground: json['useGrayBackground'] as bool? ?? false,
      presetLabel: json['presetLabel'] as String? ?? '',
    );
  }

  void applyPreset(StroopTaskConfig preset) {
    final c = StroopTaskConfig.fromJson(preset.toJson());
    difficultyScheduleMode = c.difficultyScheduleMode;
    minColorCount = c.minColorCount;
    maxColorCount = c.maxColorCount;
    colorCountStep = c.colorCountStep;
    trialsPerDifficultyLevel = c.trialsPerDifficultyLevel;
    singleColorCount = c.singleColorCount;
    singleTrialCountPerBlock = c.singleTrialCountPerBlock;
    customColorCounts = List<int>.from(c.customColorCounts);
    totalBlocks = c.totalBlocks;
    incongruentRatio = c.incongruentRatio;
    maxConsecutiveIncongruent = c.maxConsecutiveIncongruent;
    enablePractice = c.enablePractice;
    practiceColorCount = c.practiceColorCount;
    practiceTrials = c.practiceTrials;
    practiceShowFeedback = c.practiceShowFeedback;
    formalShowFeedback = c.formalShowFeedback;
    fixationDurationMs = c.fixationDurationMs;
    isiDurationMs = c.isiDurationMs;
    stimulusDisplayMs = c.stimulusDisplayMs;
    responseWindowMs = c.responseWindowMs;
    fontSizePt = c.fontSizePt;
    useGrayBackground = c.useGrayBackground;
    presetLabel = preset.presetLabel;
  }
}

class StroopPresets {
  StroopPresets._();

  /// 基础认知功能组合：保留常见的 4 色、50% 一致性操纵和 96 个正式试次，
  /// 每个一致性条件 48 试，为冲突 ERP 留出清理后的稳定叠加数。
  static StroopTaskConfig basicBattery() => StroopTaskConfig(
        presetLabel: '基础版（约24分钟组合）',
        difficultyScheduleMode: StroopDifficultyScheduleMode.single,
        singleColorCount: 4,
        singleTrialCountPerBlock: 96,
        totalBlocks: 1,
        incongruentRatio: 0.5,
        maxConsecutiveIncongruent: 3,
        practiceTrials: 8,
        practiceColorCount: 4,
        fixationDurationMs: 400,
        isiDurationMs: 400,
        stimulusDisplayMs: 450,
        responseWindowMs: 1500,
        formalShowFeedback: false,
      );

  /// 行为学对照版：固定 4 色，72 正式试
  static StroopTaskConfig behavioralStandard() => StroopTaskConfig(
        presetLabel: '行为学标准(C组)',
        difficultyScheduleMode: StroopDifficultyScheduleMode.single,
        singleColorCount: 4,
        singleTrialCountPerBlock: 72,
        totalBlocks: 1,
        incongruentRatio: 0.5,
        practiceTrials: 16,
        practiceColorCount: 4,
        isiDurationMs: 500,
        stimulusDisplayMs: 450,
        responseWindowMs: 1500,
      );

  /// 每 Block 重复 2→4 色阶梯；2 Block × 3 级 × 16 试 = 96
  static StroopTaskConfig erpFrontal5ch() => StroopTaskConfig(
        presetLabel: 'ERP前额探索',
        difficultyScheduleMode: StroopDifficultyScheduleMode.gradient,
        minColorCount: 2,
        maxColorCount: 4,
        colorCountStep: 1,
        trialsPerDifficultyLevel: 16,
        totalBlocks: 2,
        incongruentRatio: 0.5,
        practiceTrials: 12,
        practiceColorCount: 4,
        isiDurationMs: 1200,
        stimulusDisplayMs: 400,
        responseWindowMs: 1500,
        formalShowFeedback: false,
      );

  static StroopTaskConfig quickDebug() => StroopTaskConfig(
        presetLabel: '快速调试',
        difficultyScheduleMode: StroopDifficultyScheduleMode.single,
        singleColorCount: 4,
        singleTrialCountPerBlock: 40,
        totalBlocks: 1,
        practiceTrials: 8,
        enablePractice: true,
      );

  static List<StroopTaskConfig> all() => [
        basicBattery(),
        behavioralStandard(),
        erpFrontal5ch(),
        quickDebug(),
      ];
}
