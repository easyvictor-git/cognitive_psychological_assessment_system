import 'dart:math';

/// Go/No-Go 抑制控制 — Block × NoGo 比例阶梯

enum GonogoDifficultyScheduleMode { gradient, single, customList }

class GonogoTrialSpec {
  final bool isPractice;
  final int blockIndex;
  final int noGoPercent;
  final bool isGo;
  final int trialSeed;

  const GonogoTrialSpec({
    required this.isPractice,
    required this.blockIndex,
    required this.noGoPercent,
    required this.isGo,
    required this.trialSeed,
  });

  String get condition => isGo ? 'go' : 'nogo';
}

class GonogoTaskConfig {
  GonogoDifficultyScheduleMode difficultyScheduleMode;
  int minNoGoPercent;
  int maxNoGoPercent;
  int noGoPercentStep;
  int trialsPerDifficultyLevel;
  int singleNoGoPercent;
  int singleTrialCountPerBlock;
  List<int> customNoGoPercents;

  int totalBlocks;
  bool enablePractice;
  int practiceTrials;
  int practiceNoGoPercent;
  bool practiceShowFeedback;
  bool formalShowFeedback;

  int fixationDurationMs;
  int isiDurationMs;
  int stimulusDisplayMs;
  int responseWindowMs;

  /// 防止偶然形成过长 No-Go 连串，维持 Go 反应的优势倾向。
  int maxConsecutiveNoGo;

  String presetLabel;

  GonogoTaskConfig({
    this.difficultyScheduleMode = GonogoDifficultyScheduleMode.single,
    this.minNoGoPercent = 20,
    this.maxNoGoPercent = 30,
    this.noGoPercentStep = 5,
    this.trialsPerDifficultyLevel = 27,
    this.singleNoGoPercent = 25,
    this.singleTrialCountPerBlock = 80,
    List<int>? customNoGoPercents,
    this.totalBlocks = 1,
    this.enablePractice = true,
    this.practiceTrials = 10,
    this.practiceNoGoPercent = 25,
    this.practiceShowFeedback = true,
    this.formalShowFeedback = false,
    this.fixationDurationMs = 500,
    this.isiDurationMs = 700,
    this.stimulusDisplayMs = 300,
    this.responseWindowMs = 500,
    this.maxConsecutiveNoGo = 2,
    this.presetLabel = '',
  }) : customNoGoPercents = customNoGoPercents ?? [20, 25, 30];

  List<int> resolveDifficultyLevels() {
    switch (difficultyScheduleMode) {
      case GonogoDifficultyScheduleMode.single:
        return [singleNoGoPercent.clamp(10, 50)];
      case GonogoDifficultyScheduleMode.customList:
        if (customNoGoPercents.isEmpty) return [25];
        return customNoGoPercents.map((e) => e.clamp(10, 50)).toSet().toList()
          ..sort();
      case GonogoDifficultyScheduleMode.gradient:
        var minP = minNoGoPercent;
        var maxP = maxNoGoPercent;
        if (minP > maxP) {
          final t = minP;
          minP = maxP;
          maxP = t;
        }
        final step = noGoPercentStep < 1 ? 1 : noGoPercentStep;
        final levels = <int>[];
        for (var p = minP; p <= maxP; p += step) {
          levels.add(p.clamp(10, 50));
        }
        return levels.isEmpty ? [25] : levels;
    }
  }

  int get trialsPerBlockLadder {
    switch (difficultyScheduleMode) {
      case GonogoDifficultyScheduleMode.single:
        return singleTrialCountPerBlock;
      case GonogoDifficultyScheduleMode.gradient:
      case GonogoDifficultyScheduleMode.customList:
        return resolveDifficultyLevels().length * trialsPerDifficultyLevel;
    }
  }

  int get formalTrialCount => trialsPerBlockLadder * totalBlocks.clamp(1, 20);
  int get practiceTrialCount => enablePractice ? practiceTrials : 0;
  int get totalTrialCount => practiceTrialCount + formalTrialCount;

  String get difficultyScheduleSummary {
    switch (difficultyScheduleMode) {
      case GonogoDifficultyScheduleMode.single:
        return '固定 NoGo $singleNoGoPercent% × $singleTrialCountPerBlock 试/Block';
      case GonogoDifficultyScheduleMode.gradient:
        return 'NoGo $minNoGoPercent→$maxNoGoPercent% 步长$noGoPercentStep，每级 $trialsPerDifficultyLevel 试';
      case GonogoDifficultyScheduleMode.customList:
        return 'NoGo ${resolveDifficultyLevels().join("→")}%，每级 $trialsPerDifficultyLevel 试';
    }
  }

  String get scheduleSummary =>
      '$difficultyScheduleSummary · 刺激 ${stimulusDisplayMs}ms · ISI ${isiDurationMs}ms · '
      '反应窗 ${responseWindowMs}ms · 正式 $formalTrialCount 试'
      '${enablePractice ? " + 练习 $practiceTrials" : ""}';

  List<GonogoTrialSpec> buildFullSchedule({int? shuffleSeed}) {
    final rng = Random(shuffleSeed ?? DateTime.now().millisecondsSinceEpoch);
    final list = <GonogoTrialSpec>[];

    if (enablePractice) {
      list.addAll(_generateTrials(
        count: practiceTrials,
        isPractice: true,
        blockIndex: 0,
        noGoPercent: practiceNoGoPercent,
        rng: rng,
      ));
    }

    final blocks = totalBlocks.clamp(1, 20);
    final levels = resolveDifficultyLevels();
    for (var b = 1; b <= blocks; b++) {
      for (final level in levels) {
        list.addAll(_generateTrials(
          count: difficultyScheduleMode == GonogoDifficultyScheduleMode.single
              ? singleTrialCountPerBlock
              : trialsPerDifficultyLevel,
          isPractice: false,
          blockIndex: b,
          noGoPercent: level,
          rng: rng,
        ));
      }
    }
    return list;
  }

  List<GonogoTrialSpec> _generateTrials({
    required int count,
    required bool isPractice,
    required int blockIndex,
    required int noGoPercent,
    required Random rng,
  }) {
    if (count <= 0) return [];
    final nNoGo = (count * noGoPercent / 100).round().clamp(0, count);
    final nGo = count - nNoGo;
    final specs = <GonogoTrialSpec>[];
    for (var i = 0; i < nGo; i++) {
      specs.add(GonogoTrialSpec(
        isPractice: isPractice,
        blockIndex: blockIndex,
        noGoPercent: noGoPercent,
        isGo: true,
        trialSeed: rng.nextInt(1 << 31),
      ));
    }
    for (var i = 0; i < nNoGo; i++) {
      specs.add(GonogoTrialSpec(
        isPractice: isPractice,
        blockIndex: blockIndex,
        noGoPercent: noGoPercent,
        isGo: false,
        trialSeed: rng.nextInt(1 << 31),
      ));
    }
    final cap = maxConsecutiveNoGo.clamp(1, 5);
    for (var attempt = 0; attempt < 300; attempt++) {
      specs.shuffle(rng);
      if (specs.first.isGo && _maxNoGoRun(specs) <= cap) return specs;
    }
    final gos = specs.where((s) => s.isGo).toList()..shuffle(rng);
    final nogos = specs.where((s) => !s.isGo).toList()..shuffle(rng);
    specs.clear();
    while (gos.isNotEmpty || nogos.isNotEmpty) {
      if (gos.isNotEmpty) specs.add(gos.removeLast());
      if (nogos.isNotEmpty) specs.add(nogos.removeLast());
    }
    return specs;
  }

  static int _maxNoGoRun(List<GonogoTrialSpec> specs) {
    var run = 0;
    var maxRun = 0;
    for (final spec in specs) {
      if (spec.isGo) {
        run = 0;
      } else {
        run++;
        maxRun = max(maxRun, run);
      }
    }
    return maxRun;
  }

  Map<String, dynamic> toJson() => {
        'difficultyScheduleMode': difficultyScheduleMode.name,
        'minNoGoPercent': minNoGoPercent,
        'maxNoGoPercent': maxNoGoPercent,
        'noGoPercentStep': noGoPercentStep,
        'trialsPerDifficultyLevel': trialsPerDifficultyLevel,
        'singleNoGoPercent': singleNoGoPercent,
        'singleTrialCountPerBlock': singleTrialCountPerBlock,
        'customNoGoPercents': customNoGoPercents,
        'totalBlocks': totalBlocks,
        'enablePractice': enablePractice,
        'practiceTrials': practiceTrials,
        'practiceNoGoPercent': practiceNoGoPercent,
        'practiceShowFeedback': practiceShowFeedback,
        'formalShowFeedback': formalShowFeedback,
        'fixationDurationMs': fixationDurationMs,
        'isiDurationMs': isiDurationMs,
        'stimulusDisplayMs': stimulusDisplayMs,
        'responseWindowMs': responseWindowMs,
        'maxConsecutiveNoGo': maxConsecutiveNoGo,
        'presetLabel': presetLabel,
      };

  factory GonogoTaskConfig.fromJson(Map<String, dynamic> json) {
    final modeStr = json['difficultyScheduleMode'] as String?;
    final mode = modeStr != null
        ? GonogoDifficultyScheduleMode.values.firstWhere(
            (e) => e.name == modeStr,
            orElse: () => GonogoDifficultyScheduleMode.single,
          )
        : GonogoDifficultyScheduleMode.single;
    return GonogoTaskConfig(
      difficultyScheduleMode: mode,
      minNoGoPercent: (json['minNoGoPercent'] as num?)?.toInt() ?? 20,
      maxNoGoPercent: (json['maxNoGoPercent'] as num?)?.toInt() ?? 30,
      noGoPercentStep: (json['noGoPercentStep'] as num?)?.toInt() ?? 5,
      trialsPerDifficultyLevel:
          (json['trialsPerDifficultyLevel'] as num?)?.toInt() ?? 27,
      singleNoGoPercent: (json['singleNoGoPercent'] as num?)?.toInt() ?? 25,
      singleTrialCountPerBlock:
          (json['singleTrialCountPerBlock'] as num?)?.toInt() ?? 80,
      customNoGoPercents: (json['customNoGoPercents'] as List?)
              ?.map((e) => (e as num).toInt())
              .toList() ??
          [20, 25, 30],
      totalBlocks: (json['totalBlocks'] as num?)?.toInt() ?? 1,
      enablePractice: json['enablePractice'] as bool? ?? true,
      practiceTrials: (json['practiceTrials'] as num?)?.toInt() ?? 10,
      practiceNoGoPercent: (json['practiceNoGoPercent'] as num?)?.toInt() ?? 25,
      practiceShowFeedback: json['practiceShowFeedback'] as bool? ?? true,
      formalShowFeedback: json['formalShowFeedback'] as bool? ?? false,
      fixationDurationMs: (json['fixationDurationMs'] as num?)?.toInt() ?? 500,
      isiDurationMs: (json['isiDurationMs'] as num?)?.toInt() ?? 700,
      stimulusDisplayMs: (json['stimulusDisplayMs'] as num?)?.toInt() ?? 300,
      responseWindowMs: (json['responseWindowMs'] as num?)?.toInt() ?? 500,
      maxConsecutiveNoGo: (json['maxConsecutiveNoGo'] as num?)?.toInt() ?? 2,
      presetLabel: json['presetLabel'] as String? ?? '',
    );
  }

  void applyPreset(GonogoTaskConfig preset) {
    final c = GonogoTaskConfig.fromJson(preset.toJson());
    difficultyScheduleMode = c.difficultyScheduleMode;
    minNoGoPercent = c.minNoGoPercent;
    maxNoGoPercent = c.maxNoGoPercent;
    noGoPercentStep = c.noGoPercentStep;
    trialsPerDifficultyLevel = c.trialsPerDifficultyLevel;
    singleNoGoPercent = c.singleNoGoPercent;
    singleTrialCountPerBlock = c.singleTrialCountPerBlock;
    customNoGoPercents = List<int>.from(c.customNoGoPercents);
    totalBlocks = c.totalBlocks;
    enablePractice = c.enablePractice;
    practiceTrials = c.practiceTrials;
    practiceNoGoPercent = c.practiceNoGoPercent;
    practiceShowFeedback = c.practiceShowFeedback;
    formalShowFeedback = c.formalShowFeedback;
    fixationDurationMs = c.fixationDurationMs;
    isiDurationMs = c.isiDurationMs;
    stimulusDisplayMs = c.stimulusDisplayMs;
    responseWindowMs = c.responseWindowMs;
    maxConsecutiveNoGo = c.maxConsecutiveNoGo;
    presetLabel = preset.presetLabel;
  }
}

class GonogoPresets {
  GonogoPresets._();

  /// 六院固定电池：在行为学预设的时序和 75/25 比例上扩至 160 题。
  /// 这样仍只有约 2.8 分钟，同时提供 40 个原始 No-Go epoch，供前额
  /// No-Go N2/P3 叠加；正式阶段不显示逐题反馈且按键不提前结束试次。
  static GonogoTaskConfig sixthHospitalBasic() => GonogoTaskConfig(
        presetLabel: '六院基础版',
        difficultyScheduleMode: GonogoDifficultyScheduleMode.single,
        singleNoGoPercent: 25,
        singleTrialCountPerBlock: 160,
        totalBlocks: 1,
        practiceTrials: 10,
        fixationDurationMs: 0,
        stimulusDisplayMs: 300,
        isiDurationMs: 700,
        responseWindowMs: 500,
        maxConsecutiveNoGo: 2,
      );

  static GonogoTaskConfig behavioralStandard() => GonogoTaskConfig(
        presetLabel: '行为学标准(C组)',
        difficultyScheduleMode: GonogoDifficultyScheduleMode.single,
        singleNoGoPercent: 25,
        singleTrialCountPerBlock: 80,
        totalBlocks: 1,
        practiceTrials: 10,
        fixationDurationMs: 0,
        stimulusDisplayMs: 300,
        isiDurationMs: 700,
        responseWindowMs: 500,
        maxConsecutiveNoGo: 2,
      );

  static GonogoTaskConfig erpFrontal5ch() => GonogoTaskConfig(
        presetLabel: 'ERP前额探索',
        difficultyScheduleMode: GonogoDifficultyScheduleMode.gradient,
        minNoGoPercent: 20,
        maxNoGoPercent: 30,
        noGoPercentStep: 5,
        trialsPerDifficultyLevel: 40,
        totalBlocks: 2,
        practiceTrials: 12,
        fixationDurationMs: 0,
        stimulusDisplayMs: 300,
        isiDurationMs: 500,
        responseWindowMs: 500,
        maxConsecutiveNoGo: 2,
      );

  static GonogoTaskConfig quickDebug() => GonogoTaskConfig(
        presetLabel: '快速调试',
        difficultyScheduleMode: GonogoDifficultyScheduleMode.single,
        singleTrialCountPerBlock: 20,
        practiceTrials: 4,
        enablePractice: true,
      );

  static List<GonogoTaskConfig> all() => [
        sixthHospitalBasic(),
        behavioralStandard(),
        erpFrontal5ch(),
        quickDebug(),
      ];
}
