import 'dart:math';

import 'soc_ball_stacks.dart';

enum SocDifficultyScheduleMode { gradient, single, customList }

class SocProblemSpec {
  final int problemIndex;
  final int minMoves;
  /// 每柱球色堆叠（底→顶）：1=红 2=绿 3=蓝。
  final List<List<int>> startStacks;
  final List<List<int>> targetStacks;

  const SocProblemSpec({
    required this.problemIndex,
    required this.minMoves,
    required this.startStacks,
    required this.targetStacks,
  });

  List<List<int>> buildStartStacks() => socCloneStacks(startStacks);

  List<List<int>> buildTargetStacks() => socCloneStacks(targetStacks);

  int get totalBalls => startStacks.fold<int>(0, (a, peg) => a + peg.length);
}

class SocTrialSpec {
  final bool isPractice;
  final int blockIndex;
  final SocProblemSpec problem;
  final int trialSeed;

  const SocTrialSpec({
    required this.isPractice,
    required this.blockIndex,
    required this.problem,
    required this.trialSeed,
  });
}

/// CANTAB C 组：最少步数 2–5，每题 6 次，无时限。
const int kSocCantabMinMovesMin = 2;
const int kSocCantabMinMovesMax = 5;
const int kSocCantabRepsPerProblem = 6;

List<SocProblemSpec> socCantabCProblems() => kSocProblems
    .where((p) => p.minMoves >= kSocCantabMinMovesMin && p.minMoves <= kSocCantabMinMovesMax)
    .toList();

/// 伦敦塔式 3 球题（柱容量 1-2-3），红绿蓝；最少步数经 BFS 校验（见 tool/soc_generate_problems.dart）。
/// CANTAB 分布：2 题×2 步、2 题×3 步、4 题×4 步、4 题×5 步。
const List<SocProblemSpec> kSocProblems = [
  SocProblemSpec(problemIndex: 1, minMoves: 2, startStacks: [[], [1], [3, 2]], targetStacks: kSocStandardTarget),
  SocProblemSpec(problemIndex: 2, minMoves: 3, startStacks: [[], [1, 2], [3]], targetStacks: kSocStandardTarget),
  SocProblemSpec(problemIndex: 3, minMoves: 3, startStacks: [[3], [2], [1]], targetStacks: kSocStandardTarget),
  SocProblemSpec(problemIndex: 4, minMoves: 2, startStacks: [[], [], [3, 2, 1]], targetStacks: kSocStandardTarget),
  SocProblemSpec(problemIndex: 5, minMoves: 5, startStacks: [[3], [1], [2]], targetStacks: kSocStandardTarget),
  SocProblemSpec(problemIndex: 6, minMoves: 5, startStacks: [[], [3], [1, 2]], targetStacks: kSocStandardTarget),
  SocProblemSpec(problemIndex: 7, minMoves: 4, startStacks: [[2], [], [1, 3]], targetStacks: kSocStandardTarget),
  SocProblemSpec(problemIndex: 8, minMoves: 4, startStacks: [[3], [], [1, 2]], targetStacks: kSocStandardTarget),
  SocProblemSpec(problemIndex: 9, minMoves: 4, startStacks: [[], [], [1, 3, 2]], targetStacks: kSocStandardTarget),
  SocProblemSpec(problemIndex: 10, minMoves: 4, startStacks: [[2], [1, 3], []], targetStacks: kSocStandardTarget),
  SocProblemSpec(problemIndex: 11, minMoves: 5, startStacks: [[], [], [1, 2, 3]], targetStacks: kSocStandardTarget),
  SocProblemSpec(problemIndex: 12, minMoves: 5, startStacks: [[2], [3], [1]], targetStacks: kSocStandardTarget),
];

/// 启动时（debug）校验题表最少步数。
void socValidateProblemBank() {
  for (final p in kSocProblems) {
    socAssertProblemMinMoves(p.startStacks, p.targetStacks, p.minMoves);
  }
}

class SocTaskConfig {
  SocDifficultyScheduleMode difficultyScheduleMode;
  int singleTrialsPerBlock;
  bool useCantabSchedule;
  int repsPerProblem;
  int totalBlocks;
  bool enablePractice;
  int practiceTrials;
  int responseWindowMs;
  int fixationDurationMs;
  int isiDurationMs;
  bool practiceShowFeedback;
  bool formalShowFeedback;
  bool enforceHanoiRules;
  String presetLabel;

  SocTaskConfig({
    this.difficultyScheduleMode = SocDifficultyScheduleMode.single,
    this.singleTrialsPerBlock = 12,
    this.useCantabSchedule = false,
    this.repsPerProblem = kSocCantabRepsPerProblem,
    this.totalBlocks = 1,
    this.enablePractice = true,
    this.practiceTrials = 1,
    this.responseWindowMs = 120000,
    this.fixationDurationMs = 500,
    this.isiDurationMs = 1000,
    this.practiceShowFeedback = true,
    this.formalShowFeedback = false,
    this.enforceHanoiRules = false,
    this.presetLabel = '',
  });

  int get estimatedDurationMinutes {
    final trials = buildFullSchedule().length;
    final perTrial = responseWindowMs <= 0 ? 45 : (responseWindowMs ~/ 1000).clamp(15, 120);
    return ((trials * perTrial) / 60).ceil().clamp(1, 180);
  }

  List<int> resolveDifficultyLevels() => [1];
  int get trialsPerBlockLadder => useCantabSchedule
      ? socCantabCProblems().length * repsPerProblem
      : singleTrialsPerBlock;
  int get formalTrialCount => trialsPerBlockLadder * totalBlocks.clamp(1, 20);

  String get difficultyScheduleSummary => useCantabSchedule
      ? 'CANTAB 步数 $kSocCantabMinMovesMin–$kSocCantabMinMovesMax · ${socCantabCProblems().length} 题 × $repsPerProblem 次'
      : '12 题规划 · 最少步数';
  String get scheduleSummary => '$difficultyScheduleSummary · $totalBlocks Block';

  List<SocTrialSpec> buildFullSchedule({int? shuffleSeed}) {
    final rng = Random(shuffleSeed ?? DateTime.now().millisecondsSinceEpoch);
    final list = <SocTrialSpec>[];

    if (enablePractice) {
      final n = practiceTrials.clamp(1, 6);
      for (var i = 0; i < n; i++) {
        list.add(SocTrialSpec(
          isPractice: true,
          blockIndex: 0,
          problem: kSocProblems.first,
          trialSeed: rng.nextInt(1 << 31),
        ));
      }
    }

    final blocks = totalBlocks.clamp(1, 20);
    final formalProblems = useCantabSchedule ? socCantabCProblems() : kSocProblems;
    for (var b = 1; b <= blocks; b++) {
      if (useCantabSchedule) {
        for (final problem in formalProblems) {
          for (var r = 0; r < repsPerProblem; r++) {
            list.add(SocTrialSpec(
              isPractice: false,
              blockIndex: b,
              problem: problem,
              trialSeed: rng.nextInt(1 << 31),
            ));
          }
        }
      } else {
        for (var i = 0; i < singleTrialsPerBlock && i < kSocProblems.length; i++) {
          list.add(SocTrialSpec(
            isPractice: false,
            blockIndex: b,
            problem: kSocProblems[i],
            trialSeed: rng.nextInt(1 << 31),
          ));
        }
      }
    }
    return list;
  }

  Map<String, dynamic> toJson() => {
        'difficultyScheduleMode': difficultyScheduleMode.name,
        'singleTrialsPerBlock': singleTrialsPerBlock,
        'useCantabSchedule': useCantabSchedule,
        'repsPerProblem': repsPerProblem,
        'totalBlocks': totalBlocks,
        'enablePractice': enablePractice,
        'practiceTrials': practiceTrials,
        'responseWindowMs': responseWindowMs,
        'fixationDurationMs': fixationDurationMs,
        'isiDurationMs': isiDurationMs,
        'practiceShowFeedback': practiceShowFeedback,
        'formalShowFeedback': formalShowFeedback,
        'enforceHanoiRules': enforceHanoiRules,
        'presetLabel': presetLabel,
      };

  factory SocTaskConfig.fromJson(Map<String, dynamic> json) {
    return SocTaskConfig(
      singleTrialsPerBlock: (json['singleTrialsPerBlock'] as num?)?.toInt() ?? 12,
      useCantabSchedule: json['useCantabSchedule'] as bool? ?? false,
      repsPerProblem: (json['repsPerProblem'] as num?)?.toInt() ?? kSocCantabRepsPerProblem,
      totalBlocks: (json['totalBlocks'] as num?)?.toInt() ?? 1,
      enablePractice: json['enablePractice'] as bool? ?? true,
      practiceTrials: (json['practiceTrials'] as num?)?.toInt() ?? 1,
      responseWindowMs: (json['responseWindowMs'] as num?)?.toInt() ?? 120000,
      fixationDurationMs: (json['fixationDurationMs'] as num?)?.toInt() ?? 500,
      isiDurationMs: (json['isiDurationMs'] as num?)?.toInt() ?? 1000,
      practiceShowFeedback: json['practiceShowFeedback'] as bool? ?? true,
      formalShowFeedback: json['formalShowFeedback'] as bool? ?? false,
      enforceHanoiRules: json['enforceHanoiRules'] as bool? ?? true,
      presetLabel: json['presetLabel'] as String? ?? '',
    );
  }

  void applyPreset(SocTaskConfig preset) {
    final c = SocTaskConfig.fromJson(preset.toJson());
    singleTrialsPerBlock = c.singleTrialsPerBlock;
    useCantabSchedule = c.useCantabSchedule;
    repsPerProblem = c.repsPerProblem;
    totalBlocks = c.totalBlocks;
    enablePractice = c.enablePractice;
    practiceTrials = c.practiceTrials;
    responseWindowMs = c.responseWindowMs;
    fixationDurationMs = c.fixationDurationMs;
    isiDurationMs = c.isiDurationMs;
    practiceShowFeedback = c.practiceShowFeedback;
    formalShowFeedback = c.formalShowFeedback;
    enforceHanoiRules = c.enforceHanoiRules;
    presetLabel = preset.presetLabel;
  }
}

class SocPresets {
  SocPresets._();

  static SocTaskConfig behavioralStandard() => SocTaskConfig(
        presetLabel: '行为学标准(C组)',
        useCantabSchedule: true,
        repsPerProblem: kSocCantabRepsPerProblem,
        responseWindowMs: 0,
        enforceHanoiRules: true,
        enablePractice: true,
        practiceTrials: 1,
      );

  static SocTaskConfig erpFrontal() => SocTaskConfig(
        presetLabel: 'ERP前额探索',
        singleTrialsPerBlock: 12,
        totalBlocks: 2,
        formalShowFeedback: false,
      );

  static SocTaskConfig quickDebug() => SocTaskConfig(
        presetLabel: '快速调试',
        singleTrialsPerBlock: 3,
      );

  static SocTaskConfig erpFrontal5ch() => erpFrontal();

  static List<SocTaskConfig> all() => [behavioralStandard(), erpFrontal(), quickDebug()];
}
