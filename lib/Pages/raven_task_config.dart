import 'dart:math';

/// CANTAB C 组 SPM：60 题，作答无时限。
const int kRavenCantabItemCount = 60;

enum RavenDifficultyScheduleMode { gradient, single, customList }

class RavenItemSpecFixed {
  final int itemIndex;
  final int difficulty;
  final List<int> matrixCells;
  final int correctChoice;
  final List<List<int>> choices;

  const RavenItemSpecFixed({
    required this.itemIndex,
    required this.difficulty,
    required this.matrixCells,
    required this.correctChoice,
    required this.choices,
  });
}

class RavenTrialSpec {
  final bool isPractice;
  final int blockIndex;
  final RavenItemSpecFixed item;
  final int trialSeed;

  const RavenTrialSpec({
    required this.isPractice,
    required this.blockIndex,
    required this.item,
    required this.trialSeed,
  });
}

class RavenTaskConfig {
  RavenDifficultyScheduleMode difficultyScheduleMode;
  int singleTrialsPerBlock;
  int totalBlocks;
  bool enablePractice;
  int practiceTrials;
  int responseWindowMs;
  int fixationDurationMs;
  int isiDurationMs;
  bool practiceShowFeedback;
  bool formalShowFeedback;
  String presetLabel;

  RavenTaskConfig({
    this.difficultyScheduleMode = RavenDifficultyScheduleMode.gradient,
    this.singleTrialsPerBlock = 24,
    this.totalBlocks = 1,
    this.enablePractice = true,
    this.practiceTrials = 2,
    this.responseWindowMs = 60000,
    this.fixationDurationMs = 500,
    this.isiDurationMs = 800,
    this.practiceShowFeedback = true,
    this.formalShowFeedback = false,
    this.presetLabel = '',
  });

  List<int> resolveDifficultyLevels() =>
      List.generate(singleTrialsPerBlock, (i) => i + 1);

  int get trialsPerBlockLadder => singleTrialsPerBlock;
  int get formalTrialCount => singleTrialsPerBlock * totalBlocks.clamp(1, 20);

  String get difficultyScheduleSummary => singleTrialsPerBlock >= kRavenCantabItemCount
      ? 'SPM $singleTrialsPerBlock 题 · 6 选 1 · CANTAB C 组'
      : '渐进 $singleTrialsPerBlock 题 · 6 选 1';
  String get scheduleSummary => '$difficultyScheduleSummary · $totalBlocks Block';

  static List<RavenItemSpecFixed> _generateItems(int count, Random rng) {
    final items = <RavenItemSpecFixed>[];
    for (var i = 0; i < count; i++) {
      final diff = i + 1;
      final base = diff % 4;
      final matrix = List.generate(8, (j) => (base + j + diff) % 6);
      final correct = rng.nextInt(6);
      final choices = List.generate(6, (c) {
        if (c == correct) return List.generate(4, (k) => (base + k + diff + 1) % 6);
        return List.generate(4, (k) => (base + k + diff + c + 2) % 6);
      });
      items.add(RavenItemSpecFixed(
        itemIndex: i + 1,
        difficulty: diff,
        matrixCells: matrix,
        correctChoice: correct,
        choices: choices,
      ));
    }
    return items;
  }

  List<RavenTrialSpec> buildFullSchedule({int? shuffleSeed}) {
    final rng = Random(shuffleSeed ?? DateTime.now().millisecondsSinceEpoch);
    final items = _generateItems(singleTrialsPerBlock, rng);
    final list = <RavenTrialSpec>[];

    if (enablePractice) {
      for (var i = 0; i < practiceTrials && i < items.length; i++) {
        list.add(RavenTrialSpec(
          isPractice: true,
          blockIndex: 0,
          item: items[i],
          trialSeed: rng.nextInt(1 << 31),
        ));
      }
    }

    final blocks = totalBlocks.clamp(1, 20);
    for (var b = 1; b <= blocks; b++) {
      for (final item in items) {
        list.add(RavenTrialSpec(
          isPractice: false,
          blockIndex: b,
          item: item,
          trialSeed: rng.nextInt(1 << 31),
        ));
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
        'responseWindowMs': responseWindowMs,
        'fixationDurationMs': fixationDurationMs,
        'isiDurationMs': isiDurationMs,
        'practiceShowFeedback': practiceShowFeedback,
        'formalShowFeedback': formalShowFeedback,
        'presetLabel': presetLabel,
      };

  factory RavenTaskConfig.fromJson(Map<String, dynamic> json) {
    return RavenTaskConfig(
      singleTrialsPerBlock: (json['singleTrialsPerBlock'] as num?)?.toInt() ?? 24,
      totalBlocks: (json['totalBlocks'] as num?)?.toInt() ?? 1,
      enablePractice: json['enablePractice'] as bool? ?? true,
      practiceTrials: (json['practiceTrials'] as num?)?.toInt() ?? 2,
      responseWindowMs: (json['responseWindowMs'] as num?)?.toInt() ?? 60000,
      fixationDurationMs: (json['fixationDurationMs'] as num?)?.toInt() ?? 500,
      isiDurationMs: (json['isiDurationMs'] as num?)?.toInt() ?? 800,
      practiceShowFeedback: json['practiceShowFeedback'] as bool? ?? true,
      formalShowFeedback: json['formalShowFeedback'] as bool? ?? false,
      presetLabel: json['presetLabel'] as String? ?? '',
    );
  }

  void applyPreset(RavenTaskConfig preset) {
    final c = RavenTaskConfig.fromJson(preset.toJson());
    singleTrialsPerBlock = c.singleTrialsPerBlock;
    totalBlocks = c.totalBlocks;
    enablePractice = c.enablePractice;
    practiceTrials = c.practiceTrials;
    responseWindowMs = c.responseWindowMs;
    fixationDurationMs = c.fixationDurationMs;
    isiDurationMs = c.isiDurationMs;
    practiceShowFeedback = c.practiceShowFeedback;
    formalShowFeedback = c.formalShowFeedback;
    presetLabel = preset.presetLabel;
  }
}

class RavenPresets {
  RavenPresets._();

  static RavenTaskConfig behavioralStandard() => RavenTaskConfig(
        presetLabel: '行为学标准(C组)',
        singleTrialsPerBlock: kRavenCantabItemCount,
        responseWindowMs: 0,
        practiceTrials: 2,
      );

  static RavenTaskConfig erpFrontal() => RavenTaskConfig(
        presetLabel: 'ERP前额探索',
        singleTrialsPerBlock: 24,
        totalBlocks: 2,
        isiDurationMs: 1200,
        formalShowFeedback: false,
      );

  static RavenTaskConfig quickDebug() => RavenTaskConfig(
        presetLabel: '快速调试',
        singleTrialsPerBlock: 6,
        practiceTrials: 1,
      );

  static RavenTaskConfig erpFrontal5ch() => erpFrontal();

  static List<RavenTaskConfig> all() => [behavioralStandard(), erpFrontal(), quickDebug()];
}
