import 'dart:math';

/// Pearson 公开资料可核对的经典 SPM 外部结构：5 组（A–E），每组 12 题。
/// 本项目不包含 Pearson 题图、答案键或常模；固定版使用原创、可复现题目。
const int kRavenSpmStructuralItemCount = 60;
const int kRavenFixedPackSeed = 19381205;
const int kRavenBasicBatterySeed = 20260819;
const String kRavenGeneratorVersion = 'rpm_research_generator_2.0.1';
const String kRavenFixedPackId = 'spm_structure_original_60_v1';

enum RavenProtocolMode { spmStructuralResearch60, generated }

enum RavenForm { standard, advanced }

enum RavenRelation {
  constant,
  progression,
  distributionThree,
  xor,
  or,
  and,
  consistentUnion
}

enum RavenAttribute { shape, fill, size, rotation, position, number, line }

class RavenRuleSpec {
  final RavenRelation relation;
  final RavenAttribute attribute;
  final int step;

  const RavenRuleSpec(
      {required this.relation, required this.attribute, this.step = 1});

  String get label => '${relation.name}(${attribute.name})';
  Map<String, dynamic> toJson() => {
        'relation': relation.name,
        'attribute': attribute.name,
        'step': step,
      };
}

/// 单个矩阵格的原创图形参数。多个同类符号按 [number]/[position] 排布，
/// [lineMask] 表示中心向上、右、下、左伸出的线段（低四位）。
class RavenPanelSpec {
  final int shape;
  final int fill;
  final int size;
  final int rotation;
  final int number;
  final int position;
  final int lineMask;

  const RavenPanelSpec({
    required this.shape,
    required this.fill,
    required this.size,
    required this.rotation,
    required this.number,
    required this.position,
    required this.lineMask,
  });

  RavenPanelSpec copyWith({
    int? shape,
    int? fill,
    int? size,
    int? rotation,
    int? number,
    int? position,
    int? lineMask,
  }) =>
      RavenPanelSpec(
        shape: shape ?? this.shape,
        fill: fill ?? this.fill,
        size: size ?? this.size,
        rotation: rotation ?? this.rotation,
        number: number ?? this.number,
        position: position ?? this.position,
        lineMask: lineMask ?? this.lineMask,
      );

  String get signature =>
      '$shape.$fill.$size.$rotation.$number.$position.$lineMask';
  String get visualSignature {
    final visibleRotation = switch (shape) {
      0 => 0,
      2 || 3 => rotation % 2,
      _ => rotation,
    };
    return '$shape.$fill.$size.$visibleRotation.$number.$position.$lineMask';
  }

  Map<String, dynamic> toJson() => {
        'shape': shape,
        'fill': fill,
        'size': size,
        'rotation': rotation,
        'number': number,
        'position': position,
        'lineMask': lineMask,
      };
}

class RavenItemSpecFixed {
  final String itemId;
  final String setLabel;
  final int withinSetIndex;
  final int itemIndex;
  final int intendedDifficultyRank;
  final int matrixDimension;
  final List<RavenPanelSpec> matrixCells;
  final int correctChoice;
  final List<RavenPanelSpec> choices;
  final List<RavenRuleSpec> rules;
  final String configuration;
  final int itemSeed;
  final String stimulusSignature;

  const RavenItemSpecFixed({
    required this.itemId,
    required this.setLabel,
    required this.withinSetIndex,
    required this.itemIndex,
    required this.intendedDifficultyRank,
    required this.matrixDimension,
    required this.matrixCells,
    required this.correctChoice,
    required this.choices,
    required this.rules,
    required this.configuration,
    required this.itemSeed,
    required this.stimulusSignature,
  });

  int get difficulty => intendedDifficultyRank;
  List<String> get logicRules =>
      rules.map((r) => r.label).toList(growable: false);
  List<String> get activeAttributes =>
      rules.map((r) => r.attribute.name).toSet().toList(growable: false);

  Map<String, dynamic> toJson() => {
        'itemId': itemId,
        'setLabel': setLabel,
        'withinSetIndex': withinSetIndex,
        'itemIndex': itemIndex,
        'intendedDifficultyRank': intendedDifficultyRank,
        'matrixDimension': matrixDimension,
        'matrixCells': matrixCells.map((p) => p.toJson()).toList(),
        'correctChoice': correctChoice,
        'choices': choices.map((p) => p.toJson()).toList(),
        'rules': rules.map((r) => r.toJson()).toList(),
        'configuration': configuration,
        'itemSeed': itemSeed,
        'stimulusSignature': stimulusSignature,
      };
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
  RavenProtocolMode protocolMode;
  RavenForm ravenForm;
  int singleTrialsPerBlock;
  int totalBlocks;
  bool enablePractice;
  int practiceTrials;
  int responseWindowMs;
  int fixationDurationMs;
  int isiDurationMs;
  bool practiceShowFeedback;
  bool formalShowFeedback;
  int generatedSeed;
  String presetLabel;

  RavenTaskConfig({
    this.protocolMode = RavenProtocolMode.generated,
    this.ravenForm = RavenForm.standard,
    this.singleTrialsPerBlock = 24,
    this.totalBlocks = 1,
    this.enablePractice = true,
    this.practiceTrials = 2,
    this.responseWindowMs = 60000,
    this.fixationDurationMs = 500,
    this.isiDurationMs = 800,
    this.practiceShowFeedback = true,
    this.formalShowFeedback = false,
    this.generatedSeed = 20260818,
    this.presetLabel = '',
  });

  String get protocolId =>
      protocolMode == RavenProtocolMode.spmStructuralResearch60
          ? kRavenFixedPackId
          : 'pgm_style_generated_v2';
  bool get isFixedStructure =>
      protocolMode == RavenProtocolMode.spmStructuralResearch60;
  int get trialsPerBlockLadder =>
      isFixedStructure ? kRavenSpmStructuralItemCount : singleTrialsPerBlock;
  int get effectiveBlocks => isFixedStructure ? 1 : totalBlocks.clamp(1, 3);
  int get formalTrialCount => trialsPerBlockLadder * effectiveBlocks;
  int get effectiveSeed =>
      isFixedStructure ? kRavenFixedPackSeed : generatedSeed;

  /// 只表示公开的管理结构是否匹配，不表示题目或常模为官方 Raven。
  bool get spmAdministrationStructureConformant =>
      isFixedStructure &&
      effectiveBlocks == 1 &&
      responseWindowMs <= 0 &&
      !formalShowFeedback;

  String get formSummary => ravenForm == RavenForm.advanced ? '多规则' : '标准规则';
  String get scheduleSummary {
    if (isFixedStructure) {
      return 'SPM 结构科研固定版 · A–E 各12题 · A/B六选一、C–E八选一 · '
          '${responseWindowMs <= 0 ? "不限时" : "限时"}';
    }
    return '科研生成版 · $formSummary · $singleTrialsPerBlock题/Block · '
        '$totalBlocks Block · 种子 $generatedSeed';
  }

  /// 按 A–E 结构难度微调作答窗：A/B/练习保持基准，C/D/E 略延长。
  /// 基础版 15 题（约每组 3 题）合计约 +42 s，控制在一分钟内。
  int responseWindowMsForItem(RavenItemSpecFixed item) {
    final base = responseWindowMs;
    if (base <= 0) return 0;
    final bonusMs = switch (item.setLabel) {
      'C' => 3000,
      'D' => 5000,
      'E' => 6000,
      _ => 0,
    };
    return base + bonusMs;
  }

  List<RavenTrialSpec> buildFullSchedule({int? shuffleSeed}) {
    final seed = shuffleSeed ?? effectiveSeed;
    final formalItems = isFixedStructure
        ? RavenItemGenerator.buildFixedSpmStructuralPack()
        : RavenItemGenerator.buildGeneratedPack(
            count: singleTrialsPerBlock,
            seed: seed,
            form: ravenForm,
          );
    final list = <RavenTrialSpec>[];
    if (enablePractice) {
      final practices = RavenItemGenerator.buildPracticePack(
        count: practiceTrials,
        seed: seed ^ 0x5A17,
      );
      for (final item in practices) {
        list.add(RavenTrialSpec(
          isPractice: true,
          blockIndex: 0,
          item: item,
          trialSeed: item.itemSeed,
        ));
      }
    }
    for (var block = 1; block <= effectiveBlocks; block++) {
      for (final item in formalItems) {
        list.add(RavenTrialSpec(
          isPractice: false,
          blockIndex: block,
          item: item,
          trialSeed: item.itemSeed,
        ));
      }
    }
    return list;
  }

  Map<String, dynamic> toJson() => {
        'protocolMode': protocolMode.name,
        'ravenForm': ravenForm.name,
        'singleTrialsPerBlock': singleTrialsPerBlock,
        'totalBlocks': totalBlocks,
        'enablePractice': enablePractice,
        'practiceTrials': practiceTrials,
        'responseWindowMs': responseWindowMs,
        'fixationDurationMs': fixationDurationMs,
        'isiDurationMs': isiDurationMs,
        'practiceShowFeedback': practiceShowFeedback,
        'formalShowFeedback': formalShowFeedback,
        'generatedSeed': generatedSeed,
        'presetLabel': presetLabel,
      };

  factory RavenTaskConfig.fromJson(Map<String, dynamic> json) {
    T enumValue<T extends Enum>(List<T> values, Object? raw, T fallback) {
      if (raw is! String) return fallback;
      return values.firstWhere((e) => e.name == raw, orElse: () => fallback);
    }

    final legacyFixed = json['protocolMode'] == null &&
        (json['singleTrialsPerBlock'] as num?)?.toInt() ==
            kRavenSpmStructuralItemCount &&
        (json['presetLabel']?.toString().contains('行为学标准') ?? false);
    return RavenTaskConfig(
      protocolMode: legacyFixed
          ? RavenProtocolMode.spmStructuralResearch60
          : enumValue(
              RavenProtocolMode.values,
              json['protocolMode'],
              RavenProtocolMode.generated,
            ),
      ravenForm:
          enumValue(RavenForm.values, json['ravenForm'], RavenForm.standard),
      singleTrialsPerBlock:
          (json['singleTrialsPerBlock'] as num?)?.toInt() ?? 24,
      totalBlocks: (json['totalBlocks'] as num?)?.toInt() ?? 1,
      enablePractice: json['enablePractice'] as bool? ?? true,
      practiceTrials: (json['practiceTrials'] as num?)?.toInt() ?? 2,
      responseWindowMs: (json['responseWindowMs'] as num?)?.toInt() ?? 60000,
      fixationDurationMs: (json['fixationDurationMs'] as num?)?.toInt() ?? 500,
      isiDurationMs: (json['isiDurationMs'] as num?)?.toInt() ?? 800,
      practiceShowFeedback: json['practiceShowFeedback'] as bool? ?? true,
      formalShowFeedback: json['formalShowFeedback'] as bool? ?? false,
      generatedSeed: (json['generatedSeed'] as num?)?.toInt() ?? 20260818,
      presetLabel: json['presetLabel'] as String? ?? '',
    );
  }

  void applyPreset(RavenTaskConfig preset) {
    final c = RavenTaskConfig.fromJson(preset.toJson());
    protocolMode = c.protocolMode;
    ravenForm = c.ravenForm;
    singleTrialsPerBlock = c.singleTrialsPerBlock;
    totalBlocks = c.totalBlocks;
    enablePractice = c.enablePractice;
    practiceTrials = c.practiceTrials;
    responseWindowMs = c.responseWindowMs;
    fixationDurationMs = c.fixationDurationMs;
    isiDurationMs = c.isiDurationMs;
    practiceShowFeedback = c.practiceShowFeedback;
    formalShowFeedback = c.formalShowFeedback;
    generatedSeed = c.generatedSeed;
    presetLabel = c.presetLabel;
  }
}

class RavenPresets {
  RavenPresets._();

  /// 基础认知功能组合：15 题按生成器的 60 级难度轴等距取样，覆盖 A–E
  /// 结构层级并固定种子。它适合本项目内纵向/组间比较，不等同于官方短版。
  static RavenTaskConfig basicBattery() => RavenTaskConfig(
        presetLabel: '基础版（约24分钟组合）',
        protocolMode: RavenProtocolMode.generated,
        ravenForm: RavenForm.standard,
        singleTrialsPerBlock: 15,
        totalBlocks: 1,
        practiceTrials: 2,
        responseWindowMs: 15000,
        fixationDurationMs: 500,
        isiDurationMs: 500,
        formalShowFeedback: false,
        generatedSeed: kRavenBasicBatterySeed,
      );

  static RavenTaskConfig spmStructuralResearch60() => RavenTaskConfig(
        presetLabel: 'SPM结构科研固定版',
        protocolMode: RavenProtocolMode.spmStructuralResearch60,
        ravenForm: RavenForm.standard,
        singleTrialsPerBlock: kRavenSpmStructuralItemCount,
        totalBlocks: 1,
        responseWindowMs: 0,
        practiceTrials: 2,
        formalShowFeedback: false,
      );
  static RavenTaskConfig generatedStandard() => RavenTaskConfig(
        presetLabel: '科研生成标准版',
        protocolMode: RavenProtocolMode.generated,
        ravenForm: RavenForm.standard,
        singleTrialsPerBlock: 24,
      );
  static RavenTaskConfig erpFrontal() => RavenTaskConfig(
        presetLabel: 'ERP前额探索',
        protocolMode: RavenProtocolMode.generated,
        ravenForm: RavenForm.standard,
        singleTrialsPerBlock: 24,
        totalBlocks: 2,
        isiDurationMs: 1200,
        formalShowFeedback: false,
      );
  static RavenTaskConfig quickDebug() => RavenTaskConfig(
        presetLabel: '快速调试',
        protocolMode: RavenProtocolMode.generated,
        ravenForm: RavenForm.standard,
        singleTrialsPerBlock: 6,
        practiceTrials: 1,
        responseWindowMs: 10000,
        generatedSeed: 17,
      );
  static RavenTaskConfig behavioralStandard() => spmStructuralResearch60();
  static RavenTaskConfig erpFrontal5ch() => erpFrontal();
  static List<RavenTaskConfig> all() => [
        basicBattery(),
        spmStructuralResearch60(),
        generatedStandard(),
        erpFrontal(),
        quickDebug(),
      ];
}

class RavenItemGenerator {
  RavenItemGenerator._();

  static List<RavenItemSpecFixed> buildFixedSpmStructuralPack() {
    final items = <RavenItemSpecFixed>[];
    for (var setIndex = 0; setIndex < 5; setIndex++) {
      for (var within = 1; within <= 12; within++) {
        final itemIndex = setIndex * 12 + within;
        items.add(_buildItem(
          itemIndex: itemIndex,
          setIndex: setIndex,
          withinSetIndex: within,
          itemSeed: _mixSeed(kRavenFixedPackSeed, itemIndex),
          form: RavenForm.standard,
          fixedStructure: true,
        ));
      }
    }
    return items;
  }

  static List<RavenItemSpecFixed> buildGeneratedPack({
    required int count,
    required int seed,
    required RavenForm form,
  }) {
    final n = count.clamp(1, 60);
    return List.generate(n, (i) {
      final normalized = n == 1 ? 0 : ((i * 59) / (n - 1)).round();
      final setIndex = (normalized ~/ 12).clamp(0, 4);
      return _buildItem(
        itemIndex: i + 1,
        setIndex: setIndex,
        withinSetIndex: normalized % 12 + 1,
        itemSeed: _mixSeed(seed, i + 1),
        form: form,
        fixedStructure: false,
      );
    });
  }

  static List<RavenItemSpecFixed> buildPracticePack(
      {required int count, required int seed}) {
    return List.generate(count.clamp(0, 6), (i) {
      final base = _buildItem(
        itemIndex: i + 1,
        setIndex: 0,
        withinSetIndex: i % 4 + 1,
        itemSeed: _mixSeed(seed, i + 1),
        form: RavenForm.standard,
        fixedStructure: false,
      );
      return RavenItemSpecFixed(
        itemId: 'P${i + 1}',
        setLabel: 'P',
        withinSetIndex: i + 1,
        itemIndex: i + 1,
        intendedDifficultyRank: i + 1,
        matrixDimension: base.matrixDimension,
        matrixCells: base.matrixCells,
        correctChoice: base.correctChoice,
        choices: base.choices,
        rules: base.rules,
        configuration: base.configuration,
        itemSeed: base.itemSeed,
        stimulusSignature: base.stimulusSignature,
      );
    });
  }

  static RavenItemSpecFixed _buildItem({
    required int itemIndex,
    required int setIndex,
    required int withinSetIndex,
    required int itemSeed,
    required RavenForm form,
    required bool fixedStructure,
  }) {
    final rng = _StableRandom(itemSeed);
    final dimension = setIndex < 2 ? 2 : 3;
    final choiceCount = setIndex < 2 ? 6 : 8;
    final rules = _rulesFor(setIndex, withinSetIndex, form);
    final baseline = _randomPanel(rng);
    final cells = List<RavenPanelSpec>.filled(dimension * dimension, baseline);
    for (final rule in rules) {
      _applyRule(cells, dimension, rule, rng);
    }
    if (rules.any((r) => r.attribute == RavenAttribute.rotation) &&
        !rules.any((r) => r.attribute == RavenAttribute.shape)) {
      for (var i = 0; i < cells.length; i++) {
        cells[i] = cells[i].copyWith(shape: 5);
      }
    }

    final answer = cells.last;
    final context = cells.sublist(0, cells.length - 1);
    final distractors = _buildDistractors(
      answer: answer,
      rules: rules,
      count: choiceCount - 1,
      rng: rng,
    );
    final correctChoice = rng.nextInt(choiceCount);
    final choices = <RavenPanelSpec>[];
    var wrongIndex = 0;
    for (var i = 0; i < choiceCount; i++) {
      choices.add(i == correctChoice ? answer : distractors[wrongIndex++]);
    }

    final setLabel = String.fromCharCode(65 + setIndex);
    final configuration = rules.any((r) => r.attribute == RavenAttribute.line)
        ? 'shape_with_line_overlay'
        : rules.length > 1
            ? 'multi_attribute_grid'
            : 'single_attribute_grid';
    final signature = [
      ...context.map((p) => p.signature),
      '?',
      ...choices.map((p) => p.signature),
      correctChoice,
    ].join('|');
    return RavenItemSpecFixed(
      itemId: fixedStructure ? '$setLabel$withinSetIndex' : 'G$itemIndex',
      setLabel: setLabel,
      withinSetIndex: withinSetIndex,
      itemIndex: itemIndex,
      intendedDifficultyRank:
          fixedStructure ? setIndex * 12 + withinSetIndex : itemIndex,
      matrixDimension: dimension,
      matrixCells: context,
      correctChoice: correctChoice,
      choices: choices,
      rules: rules,
      configuration: configuration,
      itemSeed: itemSeed,
      stimulusSignature: signature,
    );
  }

  static List<RavenRuleSpec> _rulesFor(
      int setIndex, int within, RavenForm form) {
    const simple = [
      RavenAttribute.size,
      RavenAttribute.fill,
      RavenAttribute.number,
      RavenAttribute.position,
      RavenAttribute.rotation,
      RavenAttribute.shape,
    ];
    final addRule = form == RavenForm.advanced;
    if (setIndex == 0) {
      return [
        RavenRuleSpec(
          relation: RavenRelation.progression,
          attribute: simple[(within - 1) % simple.length],
          step: within > 6 ? 2 : 1,
        )
      ];
    }
    if (setIndex == 1) {
      final out = <RavenRuleSpec>[
        RavenRuleSpec(
          relation: RavenRelation.progression,
          attribute: simple[(within + 1) % simple.length],
          step: within.isEven ? 2 : 1,
        ),
      ];
      if (within > 6 || addRule) {
        final attr = simple[(within + 3) % simple.length];
        if (!out.any((r) => r.attribute == attr)) {
          out.add(RavenRuleSpec(
              relation: RavenRelation.progression, attribute: attr));
        }
      }
      return out;
    }
    if (setIndex == 2) {
      final out = <RavenRuleSpec>[
        RavenRuleSpec(
          relation: within.isEven
              ? RavenRelation.distributionThree
              : RavenRelation.progression,
          attribute: simple[(within + 2) % simple.length],
          step: within > 8 ? 2 : 1,
        ),
      ];
      if (within > 5 || addRule) {
        final attr = simple[(within + 4) % simple.length];
        if (!out.any((r) => r.attribute == attr)) {
          out.add(RavenRuleSpec(
              relation: RavenRelation.distributionThree, attribute: attr));
        }
      }
      return out;
    }

    const logical = [
      RavenRelation.xor,
      RavenRelation.or,
      RavenRelation.and,
      RavenRelation.consistentUnion
    ];
    final out = <RavenRuleSpec>[
      RavenRuleSpec(
          relation: logical[(within - 1) % logical.length],
          attribute: RavenAttribute.line),
      RavenRuleSpec(
        relation: within.isEven
            ? RavenRelation.distributionThree
            : RavenRelation.progression,
        attribute: simple[(within + setIndex) % simple.length],
        step: within > 6 ? 2 : 1,
      ),
    ];
    if (setIndex == 4 && (within > 5 || addRule)) {
      final candidates = [
        RavenAttribute.fill,
        RavenAttribute.size,
        RavenAttribute.number,
        RavenAttribute.position,
        RavenAttribute.shape,
      ];
      final attr = candidates[(within + 1) % candidates.length];
      if (!out.any((r) => r.attribute == attr)) {
        out.add(RavenRuleSpec(
            relation: RavenRelation.distributionThree, attribute: attr));
      }
    }
    return out;
  }

  static RavenPanelSpec _randomPanel(Random rng) => RavenPanelSpec(
        shape: rng.nextInt(6),
        fill: rng.nextInt(3),
        size: rng.nextInt(3),
        rotation: rng.nextInt(8),
        number: 1 + rng.nextInt(3),
        position: rng.nextInt(9),
        lineMask: rng.nextBool() ? 0 : 1 << rng.nextInt(4),
      );

  static int _rangeOf(RavenAttribute a) => switch (a) {
        RavenAttribute.shape => 6,
        RavenAttribute.fill => 3,
        RavenAttribute.size => 3,
        RavenAttribute.rotation => 8,
        RavenAttribute.position => 9,
        RavenAttribute.number => 4,
        RavenAttribute.line => 16,
      };
  static int _valueOf(RavenPanelSpec p, RavenAttribute a) => switch (a) {
        RavenAttribute.shape => p.shape,
        RavenAttribute.fill => p.fill,
        RavenAttribute.size => p.size,
        RavenAttribute.rotation => p.rotation,
        RavenAttribute.position => p.position,
        RavenAttribute.number => p.number - 1,
        RavenAttribute.line => p.lineMask,
      };
  static RavenPanelSpec _withValue(RavenPanelSpec p, RavenAttribute a, int v) =>
      switch (a) {
        RavenAttribute.shape => p.copyWith(shape: v % 6),
        RavenAttribute.fill => p.copyWith(fill: v % 3),
        RavenAttribute.size => p.copyWith(size: v % 3),
        RavenAttribute.rotation => p.copyWith(rotation: v % 8),
        RavenAttribute.position => p.copyWith(position: v % 9),
        RavenAttribute.number => p.copyWith(number: v % 4 + 1),
        RavenAttribute.line => p.copyWith(lineMask: v & 15),
      };

  static void _applyRule(
    List<RavenPanelSpec> cells,
    int dimension,
    RavenRuleSpec rule,
    Random rng,
  ) {
    final range = _rangeOf(rule.attribute);
    if (dimension == 2) {
      final step = rule.step < 1 ? 1 : rule.step;
      final delta = step % range == 0 ? 1 : step % range;
      // size/fill 等短量程属性：同行只做单调递增，禁止 2→0 这种绕回。
      final preferNoWrap = rule.attribute == RavenAttribute.size ||
          rule.attribute == RavenAttribute.fill ||
          rule.attribute == RavenAttribute.number;
      int start() {
        final maxStart = range - delta;
        if (preferNoWrap && maxStart > 0) return rng.nextInt(maxStart);
        return rng.nextInt(range);
      }

      final startA = start();
      final startB = start();
      final values = preferNoWrap && startA + delta < range && startB + delta < range
          ? [startA, startA + delta, startB, startB + delta]
          : [
              startA,
              (startA + delta) % range,
              startB,
              (startB + delta) % range,
            ];
      for (var i = 0; i < 4; i++) {
        cells[i] = _withValue(cells[i], rule.attribute, values[i]);
      }
      return;
    }

    if (rule.attribute == RavenAttribute.line &&
        {
          RavenRelation.xor,
          RavenRelation.or,
          RavenRelation.and,
          RavenRelation.consistentUnion
        }.contains(rule.relation)) {
      for (var row = 0; row < 3; row++) {
        final shift = row % 4;
        int rotateMask(int value) =>
            ((value << shift) | (value >> (4 - shift))) & 15;
        late final List<int> values;
        switch (rule.relation) {
          case RavenRelation.xor:
            values = [rotateMask(3), rotateMask(6), rotateMask(3 ^ 6)];
          case RavenRelation.or:
            values = [rotateMask(1), rotateMask(6), rotateMask(1 | 6)];
          case RavenRelation.and:
            values = [rotateMask(3), rotateMask(6), rotateMask(3 & 6)];
          case RavenRelation.consistentUnion:
            final a = rotateMask(3);
            final b = rotateMask(6);
            final c = rotateMask(5);
            values = row == 0
                ? [a, b, c]
                : row == 1
                    ? [b, c, a]
                    : [c, a, b];
          default:
            values = const [1, 2, 3];
        }
        for (var col = 0; col < 3; col++) {
          final idx = row * 3 + col;
          cells[idx] = _withValue(cells[idx], rule.attribute, values[col]);
        }
      }
      return;
    }

    final base = rng.nextInt(range);
    for (var row = 0; row < 3; row++) {
      late final List<int> values;
      if (rule.relation == RavenRelation.distributionThree) {
        final trio = [base, (base + 1) % range, (base + 2) % range];
        values = List.generate(3, (col) => trio[(col + row) % 3]);
      } else if (rule.relation == RavenRelation.constant) {
        values = List.filled(3, (base + row) % range);
      } else {
        final step = rule.step < 1 ? 1 : rule.step;
        final preferNoWrap = rule.attribute == RavenAttribute.size ||
            rule.attribute == RavenAttribute.fill ||
            rule.attribute == RavenAttribute.number;
        // 三格单调递增：例如 size 固定为 小→中→大，避免行内绕回。
        if (preferNoWrap && step * 2 < range) {
          final maxRowBase = range - 1 - 2 * step;
          final rowBase =
              maxRowBase <= 0 ? 0 : (base + row) % (maxRowBase + 1);
          values = List.generate(3, (col) => rowBase + col * step);
        } else if (preferNoWrap && step < range && range >= 3) {
          values = List.generate(3, (col) => (col * step).clamp(0, range - 1));
        } else {
          final rowBase = (base + row) % range;
          values = List.generate(3, (col) => (rowBase + col * step) % range);
        }
      }
      for (var col = 0; col < 3; col++) {
        final idx = row * 3 + col;
        cells[idx] = _withValue(cells[idx], rule.attribute, values[col]);
      }
    }
  }

  static List<RavenPanelSpec> _buildDistractors({
    required RavenPanelSpec answer,
    required List<RavenRuleSpec> rules,
    required int count,
    required Random rng,
  }) {
    final lockAsymmetricShape = rules.any((r) => r.attribute == RavenAttribute.rotation) &&
        !rules.any((r) => r.attribute == RavenAttribute.shape);
    final attributes = <RavenAttribute>{
      ...rules.map((r) => r.attribute),
      RavenAttribute.shape,
      RavenAttribute.fill,
      RavenAttribute.size,
      RavenAttribute.rotation,
      RavenAttribute.number,
      RavenAttribute.position,
      RavenAttribute.line,
    }.toList();
    final seen = <String>{answer.visualSignature};
    final out = <RavenPanelSpec>[];
    var attempt = 0;
    while (out.length < count && attempt < 200) {
      final attr = attributes[attempt % attributes.length];
      final range = _rangeOf(attr);
      final deltaRange = range > 1 ? range - 1 : 1;
      final delta = 1 + (attempt ~/ attributes.length) % deltaRange;
      var candidate =
          _withValue(answer, attr, (_valueOf(answer, attr) + delta) % range);
      if (attempt > attributes.length && rules.length > 1 && attempt.isOdd) {
        final attr2 = rules[(attempt ~/ 2) % rules.length].attribute;
        candidate = _withValue(
          candidate,
          attr2,
          (_valueOf(candidate, attr2) + 1) % _rangeOf(attr2),
        );
      }
      if (seen.add(candidate.visualSignature)) out.add(candidate);
      attempt++;
    }
    while (out.length < count) {
      final candidate = answer.copyWith(
        shape: lockAsymmetricShape ? answer.shape : rng.nextInt(6),
        fill: rng.nextInt(3),
        size: rng.nextInt(3),
        position: rng.nextInt(9),
      );
      if (seen.add(candidate.visualSignature)) out.add(candidate);
    }
    out.shuffle(rng);
    return out;
  }

  static int _mixSeed(int seed, int index) {
    var x = (seed ^ (index * 0x45d9f3b)) & 0x7fffffff;
    x = ((x ^ (x >> 16)) * 0x45d9f3b) & 0x7fffffff;
    x = ((x ^ (x >> 16)) * 0x45d9f3b) & 0x7fffffff;
    return (x ^ (x >> 16)) & 0x7fffffff;
  }
}

/// 固定 xorshift32 随机数实现，避免 Dart SDK 更换内部 Random 算法后题面漂移。
class _StableRandom implements Random {
  int _state;

  _StableRandom(int seed)
      : _state = (seed & 0xffffffff) == 0 ? 0x6d2b79f5 : seed & 0xffffffff;

  int _nextUint32() {
    var x = _state;
    x ^= (x << 13) & 0xffffffff;
    x ^= x >> 17;
    x ^= (x << 5) & 0xffffffff;
    _state = x & 0xffffffff;
    return _state;
  }

  @override
  bool nextBool() => (_nextUint32() & 1) == 1;

  @override
  double nextDouble() => _nextUint32() / 0x100000000;

  @override
  int nextInt(int max) {
    if (max <= 0) throw ArgumentError.value(max, 'max', 'must be positive');
    return _nextUint32() % max;
  }
}
