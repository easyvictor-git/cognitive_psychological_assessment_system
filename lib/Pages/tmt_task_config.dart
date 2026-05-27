import 'dart:math';

/// TMT 连线 · Block × Part A/B 难度阶梯

enum TmtDifficultyScheduleMode { gradient, single, customList }

enum TmtPart { partA, partB }

class TmtTrialSpec {
  final bool isPractice;
  final int blockIndex;
  final TmtPart part;
  final int nodeCount;
  final int layoutSeed;

  const TmtTrialSpec({
    required this.isPractice,
    required this.blockIndex,
    required this.part,
    required this.nodeCount,
    required this.layoutSeed,
  });

  String get partLabel => part == TmtPart.partA ? 'A' : 'B';
}

class TmtTaskConfig {
  TmtDifficultyScheduleMode difficultyScheduleMode;
  int trialsPerDifficultyLevel;
  int singleNodeCount;
  List<String> customParts;
  int totalBlocks;

  bool enablePractice;
  int practiceNodeCount;
  bool practiceShowFeedback;

  double nodeRadius;
  double minNodeSeparation;

  String presetLabel;

  TmtTaskConfig({
    this.difficultyScheduleMode = TmtDifficultyScheduleMode.customList,
    this.trialsPerDifficultyLevel = 1,
    this.singleNodeCount = 25,
    List<String>? customParts,
    this.totalBlocks = 1,
    this.enablePractice = false,
    this.practiceNodeCount = 10,
    this.practiceShowFeedback = true,
    this.nodeRadius = 22,
    this.minNodeSeparation = 2.4,
    this.presetLabel = '',
  }) : customParts = customParts ?? ['A', 'B'];

  List<TmtPart> resolveDifficultyLevels() {
    switch (difficultyScheduleMode) {
      case TmtDifficultyScheduleMode.single:
        return [TmtPart.partA];
      case TmtDifficultyScheduleMode.customList:
        if (customParts.isEmpty) return [TmtPart.partA, TmtPart.partB];
        return customParts.map((p) {
          final u = p.toUpperCase();
          return u == 'B' ? TmtPart.partB : TmtPart.partA;
        }).toList();
      case TmtDifficultyScheduleMode.gradient:
        return [TmtPart.partA, TmtPart.partB];
    }
  }

  int get trialsPerBlockLadder {
    switch (difficultyScheduleMode) {
      case TmtDifficultyScheduleMode.single:
        return 1;
      case TmtDifficultyScheduleMode.gradient:
      case TmtDifficultyScheduleMode.customList:
        return resolveDifficultyLevels().length * trialsPerDifficultyLevel;
    }
  }

  int get formalTrialCount => trialsPerBlockLadder * totalBlocks.clamp(1, 20);
  int get practiceTrialCount => enablePractice ? 1 : 0;
  int get totalTrialCount => practiceTrialCount + formalTrialCount;

  int nodeCountForPart(TmtPart part) => singleNodeCount.clamp(5, 25);

  String get difficultyScheduleSummary {
    switch (difficultyScheduleMode) {
      case TmtDifficultyScheduleMode.single:
        return '固定 Part A · $singleNodeCount 节点';
      case TmtDifficultyScheduleMode.gradient:
      case TmtDifficultyScheduleMode.customList:
        return 'Part ${resolveDifficultyLevels().map((p) => p == TmtPart.partA ? "A" : "B").join("→")} · 每级 $trialsPerDifficultyLevel 次 · $singleNodeCount 节点';
    }
  }

  String get scheduleSummary =>
      '$difficultyScheduleSummary · 正式 $formalTrialCount 次（$totalBlocks Block × $trialsPerBlockLadder）'
      '${enablePractice ? " + 练习" : ""}';

  List<TmtTrialSpec> buildFullSchedule({int? shuffleSeed}) {
    final rng = Random(shuffleSeed ?? DateTime.now().millisecondsSinceEpoch);
    final list = <TmtTrialSpec>[];

    if (enablePractice) {
      list.add(TmtTrialSpec(
        isPractice: true,
        blockIndex: 0,
        part: TmtPart.partA,
        nodeCount: practiceNodeCount.clamp(5, 15),
        layoutSeed: rng.nextInt(1 << 31),
      ));
    }

    final blocks = totalBlocks.clamp(1, 20);
    final levels = resolveDifficultyLevels();
    for (var b = 1; b <= blocks; b++) {
      for (final part in levels) {
        for (var t = 0; t < trialsPerDifficultyLevel; t++) {
          list.add(TmtTrialSpec(
            isPractice: false,
            blockIndex: b,
            part: part,
            nodeCount: nodeCountForPart(part),
            layoutSeed: rng.nextInt(1 << 31),
          ));
        }
      }
    }
    return list;
  }

  Map<String, dynamic> toJson() => {
        'difficultyScheduleMode': difficultyScheduleMode.name,
        'trialsPerDifficultyLevel': trialsPerDifficultyLevel,
        'singleNodeCount': singleNodeCount,
        'customParts': customParts,
        'totalBlocks': totalBlocks,
        'enablePractice': enablePractice,
        'practiceNodeCount': practiceNodeCount,
        'practiceShowFeedback': practiceShowFeedback,
        'nodeRadius': nodeRadius,
        'minNodeSeparation': minNodeSeparation,
        'presetLabel': presetLabel,
      };

  factory TmtTaskConfig.fromJson(Map<String, dynamic> json) {
    final modeStr = json['difficultyScheduleMode'] as String?;
    final mode = TmtDifficultyScheduleMode.values.firstWhere(
      (e) => e.name == modeStr,
      orElse: () => TmtDifficultyScheduleMode.customList,
    );
    return TmtTaskConfig(
      difficultyScheduleMode: mode,
      trialsPerDifficultyLevel: (json['trialsPerDifficultyLevel'] as num?)?.toInt() ?? 1,
      singleNodeCount: (json['singleNodeCount'] as num?)?.toInt() ?? 25,
      customParts: (json['customParts'] as List?)?.map((e) => e.toString()).toList() ?? ['A', 'B'],
      totalBlocks: (json['totalBlocks'] as num?)?.toInt() ?? 1,
      enablePractice: json['enablePractice'] as bool? ?? false,
      practiceNodeCount: (json['practiceNodeCount'] as num?)?.toInt() ?? 10,
      practiceShowFeedback: json['practiceShowFeedback'] as bool? ?? true,
      nodeRadius: (json['nodeRadius'] as num?)?.toDouble() ?? 22,
      minNodeSeparation: (json['minNodeSeparation'] as num?)?.toDouble() ?? 2.4,
      presetLabel: json['presetLabel'] as String? ?? '',
    );
  }

  void applyPreset(TmtTaskConfig preset) {
    final c = TmtTaskConfig.fromJson(preset.toJson());
    difficultyScheduleMode = c.difficultyScheduleMode;
    trialsPerDifficultyLevel = c.trialsPerDifficultyLevel;
    singleNodeCount = c.singleNodeCount;
    customParts = List<String>.from(c.customParts);
    totalBlocks = c.totalBlocks;
    enablePractice = c.enablePractice;
    practiceNodeCount = c.practiceNodeCount;
    practiceShowFeedback = c.practiceShowFeedback;
    nodeRadius = c.nodeRadius;
    minNodeSeparation = c.minNodeSeparation;
    presetLabel = preset.presetLabel;
  }
}

class TmtPresets {
  TmtPresets._();

  static TmtTaskConfig behavioralStandard() => TmtTaskConfig(
        presetLabel: '行为学标准(C组)',
        difficultyScheduleMode: TmtDifficultyScheduleMode.customList,
        customParts: ['A', 'B'],
        trialsPerDifficultyLevel: 1,
        singleNodeCount: 25,
        totalBlocks: 1,
      );

  static TmtTaskConfig erpExploration() => TmtTaskConfig(
        presetLabel: 'ERP探索',
        difficultyScheduleMode: TmtDifficultyScheduleMode.customList,
        customParts: ['A', 'B'],
        trialsPerDifficultyLevel: 2,
        totalBlocks: 2,
        singleNodeCount: 25,
      );

  static TmtTaskConfig quickDebug() => TmtTaskConfig(
        presetLabel: '快速调试',
        customParts: ['A'],
        singleNodeCount: 10,
        enablePractice: true,
        practiceNodeCount: 6,
      );

  static List<TmtTaskConfig> all() => [behavioralStandard(), erpExploration(), quickDebug()];
}

/// 单节点标签生成
String tmtLabelForSequence(int sequenceId, TmtPart part) {
  if (part == TmtPart.partA) return '$sequenceId';
  if (sequenceId.isOdd) return '${(sequenceId + 1) ~/ 2}';
  return String.fromCharCode(64 + sequenceId ~/ 2);
}
