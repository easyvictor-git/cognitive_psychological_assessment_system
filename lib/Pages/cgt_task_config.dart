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
const int kCgtCantabRatioCycles = 7;

enum CgtDifficultyScheduleMode { gradient, single, customList }

class CgtTrialSpec {
  final bool isPractice;
  final int blockIndex;
  final int redCount;
  final int blueCount;
  final String winningColor;
  final List<int> betOptions;
  final bool betAscending;
  final int trialSeed;

  const CgtTrialSpec({
    required this.isPractice,
    required this.blockIndex,
    required this.redCount,
    required this.blueCount,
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
    this.useCantabRatioLadder = false,
    this.ratioCycles = kCgtCantabRatioCycles,
    this.outcomeDisplayMs = 1500,
    this.fixationDurationMs = 500,
    this.isiDurationMs = 800,
    this.practiceShowFeedback = true,
    this.formalShowFeedback = false,
    this.presetLabel = '',
  });

  List<int> resolveDifficultyLevels() => [1];

  int get trialsPerBlockLadder =>
      useCantabRatioLadder ? kCgtCantabRatioPairs.length * ratioCycles : singleTrialsPerBlock;
  int get formalTrialCount => trialsPerBlockLadder * totalBlocks.clamp(1, 20);

  String get difficultyScheduleSummary => useCantabRatioLadder
      ? 'CANTAB 9 比例 × $ratioCycles 轮（${trialsPerBlockLadder} 试/Block）'
      : '固定 $singleTrialsPerBlock 试 · 红蓝比例博弈';
  String get scheduleSummary =>
      '$difficultyScheduleSummary · 起始 $startingPoints 分 · $totalBlocks Block';

  List<CgtTrialSpec> buildFullSchedule({int? shuffleSeed}) {
    final rng = Random(shuffleSeed ?? DateTime.now().millisecondsSinceEpoch);
    final list = <CgtTrialSpec>[];
    CgtTrialSpec genRatio(List<int> pair, bool practice, int block) {
      final redFirst = rng.nextBool();
      final red = redFirst ? pair[0] : pair[1];
      final blue = redFirst ? pair[1] : pair[0];
      final winner = rng.nextInt(red + blue) < red ? 'red' : 'blue';
      final asc = rng.nextBool();
      final bets = List<int>.from([5, 10, 25, 50]);
      if (!asc) bets.sort((a, b) => b.compareTo(a));
      return CgtTrialSpec(
        isPractice: practice,
        blockIndex: block,
        redCount: red,
        blueCount: blue,
        winningColor: winner,
        betOptions: bets,
        betAscending: asc,
        trialSeed: rng.nextInt(1 << 31),
      );
    }

    CgtTrialSpec genRandom(bool practice, int block) {
      final pair = kCgtCantabRatioPairs[rng.nextInt(kCgtCantabRatioPairs.length)];
      return genRatio(pair, practice, block);
    }

    if (enablePractice) {
      for (var i = 0; i < practiceTrials; i++) {
        list.add(genRandom(true, 0));
      }
    }

    final blocks = totalBlocks.clamp(1, 20);
    for (var b = 1; b <= blocks; b++) {
      if (useCantabRatioLadder) {
        final ladder = rng.nextBool()
            ? kCgtCantabRatioPairs.reversed.map((e) => List<int>.from(e)).toList()
            : List<List<int>>.from(kCgtCantabRatioPairs);
        for (var c = 0; c < ratioCycles; c++) {
          for (final pair in ladder) {
            list.add(genRatio(pair, false, b));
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
      singleTrialsPerBlock: (json['singleTrialsPerBlock'] as num?)?.toInt() ?? 60,
      totalBlocks: (json['totalBlocks'] as num?)?.toInt() ?? 1,
      enablePractice: json['enablePractice'] as bool? ?? true,
      practiceTrials: (json['practiceTrials'] as num?)?.toInt() ?? 4,
      startingPoints: (json['startingPoints'] as num?)?.toInt() ?? 100,
      decisionWindowMs: (json['decisionWindowMs'] as num?)?.toInt() ?? 8000,
      useCantabRatioLadder: json['useCantabRatioLadder'] as bool? ?? false,
      ratioCycles: (json['ratioCycles'] as num?)?.toInt() ?? kCgtCantabRatioCycles,
      outcomeDisplayMs: (json['outcomeDisplayMs'] as num?)?.toInt() ?? 1500,
      fixationDurationMs: (json['fixationDurationMs'] as num?)?.toInt() ?? 500,
      isiDurationMs: (json['isiDurationMs'] as num?)?.toInt() ?? 800,
      practiceShowFeedback: json['practiceShowFeedback'] as bool? ?? true,
      formalShowFeedback: json['formalShowFeedback'] as bool? ?? false,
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

  static CgtTaskConfig behavioralStandard() => CgtTaskConfig(
        presetLabel: '行为学标准(C组)',
        useCantabRatioLadder: true,
        ratioCycles: kCgtCantabRatioCycles,
        startingPoints: kCgtCantabStartingPoints,
        decisionWindowMs: 0,
        practiceTrials: 4,
      );

  static CgtTaskConfig erpFrontal() => CgtTaskConfig(
        presetLabel: 'ERP前额探索',
        singleTrialsPerBlock: 80,
        totalBlocks: 2,
        isiDurationMs: 1200,
        practiceTrials: 6,
        formalShowFeedback: false,
      );

  static CgtTaskConfig quickDebug() => CgtTaskConfig(
        presetLabel: '快速调试',
        singleTrialsPerBlock: 12,
        practiceTrials: 2,
      );

  static CgtTaskConfig erpFrontal5ch() => erpFrontal();

  static List<CgtTaskConfig> all() => [behavioralStandard(), erpFrontal(), quickDebug()];
}
