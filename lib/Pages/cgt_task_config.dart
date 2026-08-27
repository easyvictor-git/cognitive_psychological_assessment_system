import 'dart:math';

/// CANTAB C 组：9 种红蓝比例 9:1 … 1:9，起始 100 分，决策无时限，赌注升/降序随机。
const List<List<int>> kCgtCantabRatioPairs = [
  [9, 1],
  [8, 2],
  [7, 3],
  [6, 4],
  [5, 5],
  [4, 6],
  [3, 7],
  [2, 8],
  [1, 9],
];
const int kCgtCantabStartingPoints = 100;
const int kCgtCantabRatioCycles = 8;
const List<int> kCgtCantabBetPercents = [5, 25, 50, 75, 95];

enum CgtDifficultyScheduleMode { gradient, single, customList }

class CgtTrialSpec {
  final bool isPractice;
  final int blockIndex;
  final int assessmentBlockIndex;
  final int redCount;
  final int blueCount;
  final int tokenBoxIndex;
  final String winningColor;
  final List<int> betOptions;
  final bool betAscending;
  final int trialSeed;

  const CgtTrialSpec({
    required this.isPractice,
    required this.blockIndex,
    required this.assessmentBlockIndex,
    required this.redCount,
    required this.blueCount,
    required this.tokenBoxIndex,
    required this.winningColor,
    required this.betOptions,
    this.betAscending = true,
    required this.trialSeed,
  });

  int get totalTokens => redCount + blueCount;
  double get redRatio => redCount / totalTokens;
}

class CgtTaskConfig {
  CgtDifficultyScheduleMode difficultyScheduleMode;
  int trialsPerDifficultyLevel;
  int singleTrialsPerBlock;
  int totalBlocks;
  bool enablePractice;
  int practiceTrials;
  int startingPoints;
  int decisionWindowMs;
  int betStepDurationMs;
  bool useCantabRatioLadder;
  int ratioCycles;
  int outcomeDisplayMs;
  int fixationDurationMs;
  int isiDurationMs;
  bool practiceShowFeedback;
  bool formalShowFeedback;
  String presetLabel;

  CgtTaskConfig({
    this.difficultyScheduleMode = CgtDifficultyScheduleMode.single,
    this.trialsPerDifficultyLevel = 60,
    this.singleTrialsPerBlock = 60,
    this.totalBlocks = 1,
    this.enablePractice = true,
    this.practiceTrials = 4,
    this.startingPoints = 100,
    this.decisionWindowMs = 8000,
    this.useCantabRatioLadder = true,
    this.ratioCycles = kCgtCantabRatioCycles,
    this.outcomeDisplayMs = 1500,
    this.fixationDurationMs = 500,
    this.isiDurationMs = 800,
    this.practiceShowFeedback = true,
    this.formalShowFeedback = true,
    this.betStepDurationMs = 5000,
    this.presetLabel = '',
  });

  List<int> resolveDifficultyLevels() => [1];

  int get trialsPerBlockLadder => useCantabRatioLadder
      ? kCgtCantabRatioPairs.length * ratioCycles
      : singleTrialsPerBlock;
  int get formalTrialCount => trialsPerBlockLadder * totalBlocks.clamp(1, 20);

  String get difficultyScheduleSummary => useCantabRatioLadder
      ? '公开CGT结构：9 比例 × $ratioCycles 下注区块（$trialsPerBlockLadder 试/录制Block）'
      : '固定 $singleTrialsPerBlock 试 · 红蓝比例博弈';
  String get scheduleSummary {
    final decision =
        decisionWindowMs <= 0 ? '颜色选择不限时' : '颜色选择 ${decisionWindowMs}ms';
    return '$difficultyScheduleSummary · 起始 $startingPoints 分 · '
        '下注档 ${betStepDurationMs}ms · $decision · $totalBlocks Block';
  }

  List<CgtTrialSpec> buildFullSchedule({int? shuffleSeed}) {
    final rng = Random(shuffleSeed ?? DateTime.now().millisecondsSinceEpoch);
    final list = <CgtTrialSpec>[];
    CgtTrialSpec genRatio(
      List<int> pair,
      bool practice,
      int block,
      int assessmentBlock,
      bool ascending,
    ) {
      final red = pair[0];
      final blue = pair[1];
      final tokenBoxIndex = rng.nextInt(red + blue);
      final winner = tokenBoxIndex < red ? 'red' : 'blue';
      final bets = List<int>.from(kCgtCantabBetPercents);
      if (!ascending) bets.sort((a, b) => b.compareTo(a));
      return CgtTrialSpec(
        isPractice: practice,
        blockIndex: block,
        assessmentBlockIndex: assessmentBlock,
        redCount: red,
        blueCount: blue,
        tokenBoxIndex: tokenBoxIndex,
        winningColor: winner,
        betOptions: bets,
        betAscending: ascending,
        trialSeed: rng.nextInt(1 << 31),
      );
    }

    CgtTrialSpec genRandom(bool practice, int block) {
      final pair =
          kCgtCantabRatioPairs[rng.nextInt(kCgtCantabRatioPairs.length)];
      return genRatio(pair, practice, block, 0, rng.nextBool());
    }

    if (enablePractice) {
      for (var i = 0; i < practiceTrials; i++) {
        list.add(genRandom(true, 0));
      }
    }

    final blocks = totalBlocks.clamp(1, 20);
    for (var b = 1; b <= blocks; b++) {
      if (useCantabRatioLadder) {
        final firstAscending = rng.nextBool();
        for (var c = 0; c < ratioCycles; c++) {
          final ascending = c.isEven ? firstAscending : !firstAscending;
          final ladder = kCgtCantabRatioPairs
              .map((e) => List<int>.from(e))
              .toList()
            ..shuffle(rng);
          for (final pair in ladder) {
            list.add(genRatio(pair, false, b, c + 1, ascending));
          }
        }
      } else {
        for (var i = 0; i < singleTrialsPerBlock; i++) {
          list.add(genRandom(false, b));
        }
      }
    }
    return list;
  }

  Map<String, dynamic> toJson() => {
        'difficultyScheduleMode': difficultyScheduleMode.name,
        'singleTrialsPerBlock': singleTrialsPerBlock,
        'totalBlocks': totalBlocks,
        'enablePractice': enablePractice,
        'practiceTrials': practiceTrials,
        'startingPoints': startingPoints,
        'decisionWindowMs': decisionWindowMs,
        'betStepDurationMs': betStepDurationMs,
        'useCantabRatioLadder': useCantabRatioLadder,
        'ratioCycles': ratioCycles,
        'outcomeDisplayMs': outcomeDisplayMs,
        'fixationDurationMs': fixationDurationMs,
        'isiDurationMs': isiDurationMs,
        'practiceShowFeedback': practiceShowFeedback,
        'formalShowFeedback': formalShowFeedback,
        'presetLabel': presetLabel,
      };

  factory CgtTaskConfig.fromJson(Map<String, dynamic> json) {
    return CgtTaskConfig(
      singleTrialsPerBlock:
          (json['singleTrialsPerBlock'] as num?)?.toInt() ?? 60,
      totalBlocks: (json['totalBlocks'] as num?)?.toInt() ?? 1,
      enablePractice: json['enablePractice'] as bool? ?? true,
      practiceTrials: (json['practiceTrials'] as num?)?.toInt() ?? 4,
      startingPoints: (json['startingPoints'] as num?)?.toInt() ?? 100,
      decisionWindowMs: (json['decisionWindowMs'] as num?)?.toInt() ?? 8000,
      betStepDurationMs: (json['betStepDurationMs'] as num?)?.toInt() ?? 5000,
      useCantabRatioLadder: json['useCantabRatioLadder'] as bool? ?? true,
      ratioCycles:
          (json['ratioCycles'] as num?)?.toInt() ?? kCgtCantabRatioCycles,
      outcomeDisplayMs: (json['outcomeDisplayMs'] as num?)?.toInt() ?? 1500,
      fixationDurationMs: (json['fixationDurationMs'] as num?)?.toInt() ?? 500,
      isiDurationMs: (json['isiDurationMs'] as num?)?.toInt() ?? 800,
      practiceShowFeedback: json['practiceShowFeedback'] as bool? ?? true,
      formalShowFeedback: json['formalShowFeedback'] as bool? ?? true,
      presetLabel: json['presetLabel'] as String? ?? '',
    );
  }

  void applyPreset(CgtTaskConfig preset) {
    final c = CgtTaskConfig.fromJson(preset.toJson());
    singleTrialsPerBlock = c.singleTrialsPerBlock;
    totalBlocks = c.totalBlocks;
    enablePractice = c.enablePractice;
    practiceTrials = c.practiceTrials;
    startingPoints = c.startingPoints;
    decisionWindowMs = c.decisionWindowMs;
    betStepDurationMs = c.betStepDurationMs;
    useCantabRatioLadder = c.useCantabRatioLadder;
    ratioCycles = c.ratioCycles;
    outcomeDisplayMs = c.outcomeDisplayMs;
    fixationDurationMs = c.fixationDurationMs;
    isiDurationMs = c.isiDurationMs;
    practiceShowFeedback = c.practiceShowFeedback;
    formalShowFeedback = c.formalShowFeedback;
    presetLabel = preset.presetLabel;
  }
}

class CgtPresets {
  CgtPresets._();

  /// 六院固定电池：保留完整 8×9 题和升/降序结构，但采用已有发表先例
  /// 的 2 秒下注档，降低长电池中的无聊/疲劳污染。颜色判断限制 4 秒，
  /// 超时显式记录 miss；72 次 outcome 仍可供反馈锁定探索。
  ///
  /// 该版本可比较 QDM、risk taking、risk adjustment 等明确口径的原始
  /// 指标，但 delay aversion 不能与经典 5 秒行为学标准版直接比较。
  static CgtTaskConfig sixthHospitalBasic() => CgtTaskConfig(
        presetLabel: '六院基础版',
        useCantabRatioLadder: true,
        ratioCycles: kCgtCantabRatioCycles,
        startingPoints: kCgtCantabStartingPoints,
        decisionWindowMs: 4000,
        betStepDurationMs: 2000,
        practiceTrials: 4,
      );

  static CgtTaskConfig behavioralStandard() => CgtTaskConfig(
        presetLabel: '行为学标准(C组)',
        useCantabRatioLadder: true,
        ratioCycles: kCgtCantabRatioCycles,
        startingPoints: kCgtCantabStartingPoints,
        decisionWindowMs: 0,
        betStepDurationMs: 5000,
        practiceTrials: 4,
      );

  static CgtTaskConfig erpFrontal() => CgtTaskConfig(
        presetLabel: 'ERP前额探索',
        useCantabRatioLadder: true,
        ratioCycles: 4,
        totalBlocks: 1,
        betStepDurationMs: 1500,
        isiDurationMs: 1200,
        practiceTrials: 6,
        formalShowFeedback: false,
      );

  static CgtTaskConfig quickDebug() => CgtTaskConfig(
        presetLabel: '快速调试',
        useCantabRatioLadder: false,
        singleTrialsPerBlock: 12,
        practiceTrials: 2,
        betStepDurationMs: 500,
      );

  static CgtTaskConfig erpFrontal5ch() => erpFrontal();

  static List<CgtTaskConfig> all() =>
      [sixthHospitalBasic(), behavioralStandard(), erpFrontal(), quickDebug()];
}
