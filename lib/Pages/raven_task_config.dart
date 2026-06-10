import 'dart:math';

/// CANTAB C 组 SPM：60 题，作答无时限。
const int kRavenCantabItemCount = 60;

/// 版本选择：不包含 Raven 原题（版权），只区分“单规则/多规则叠加”的难度风格。
enum RavenForm { standard, advanced }

enum RavenDifficultyScheduleMode { gradient, single, customList }

class RavenItemSpecFixed {
  final int itemIndex;
  final int difficulty;
  /// 3×3 矩阵（右下缺失），按行展开的 8 个格子；每格是 2×2 的黑白图案（0/1）。
  final List<List<int>> matrixCells;
  final int correctChoice;
  final List<List<int>> choices;
  /// 本题生成规则标签（用于科研分析/质量控制）。
  final List<String> logicRules;

  const RavenItemSpecFixed({
    required this.itemIndex,
    required this.difficulty,
    required this.matrixCells,
    required this.correctChoice,
    required this.choices,
    this.logicRules = const [],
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
  RavenForm ravenForm;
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
    this.ravenForm = RavenForm.standard,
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

  String get formSummary => ravenForm == RavenForm.advanced ? 'APM 风格' : 'SPM 风格';

  String get difficultyScheduleSummary => singleTrialsPerBlock >= kRavenCantabItemCount
      ? '$formSummary · $singleTrialsPerBlock 题 · 6 选 1 · CANTAB C 组'
      : '$formSummary · 渐进 $singleTrialsPerBlock 题 · 6 选 1';
  String get scheduleSummary => '$difficultyScheduleSummary · $totalBlocks Block';

  static List<RavenItemSpecFixed> _generateItems(int count, Random rng, RavenForm form) {
    final items = <RavenItemSpecFixed>[];

    List<int> randBits() => List.generate(4, (_) => rng.nextBool() ? 1 : 0);

    List<int> xorBits(List<int> a, List<int> b) =>
        List.generate(4, (i) => (a[i] ^ b[i]) & 1);

    List<int> orBits(List<int> a, List<int> b) =>
        List.generate(4, (i) => ((a[i] | b[i]) & 1));

    List<int> rotateRight(List<int> p, int steps) {
      final s = steps % 4;
      if (s == 0) return List<int>.from(p);
      // 2×2 index: [0 1; 2 3] -> rotate right 90: [2 0; 3 1]
      List<int> r90(List<int> x) => [x[2], x[0], x[3], x[1]];
      var out = List<int>.from(p);
      for (var i = 0; i < s; i++) {
        out = r90(out);
      }
      return out;
    }

    String sig(List<int> p) => p.join();

    for (var i = 0; i < count; i++) {
      final diff = i + 1;

      List<int> denseBits() {
        for (var attempt = 0; attempt < 20; attempt++) {
          final p = randBits();
          final ones = p.where((x) => x == 1).length;
          final minOnes = diff <= 10 ? 1 : 2;
          final maxOnes = diff <= 20 ? 3 : 4;
          if (ones >= minOnes && ones <= maxOnes) return p;
        }
        return randBits();
      }

      // 规则库（不使用 Raven 原题，避免版权风险）：
      // - 恒定性/同一性：A=B=C（或行列内保持不变）
      // - 渐进：旋转/位移
      // - 叠加：XOR / OR（可视为“图形叠加”）
      // - 值分布：每行/列包含固定特征集合（此处用密度/旋转代替）
      final rule1 = rng.nextInt(4); // 0 identity, 1 progression, 2 superposition_xor, 3 superposition_or
      final rule2 = form == RavenForm.advanced ? rng.nextInt(4) : -1;

      List<int> applyRule(int rule, List<int> x, List<int> y, int step) {
        switch (rule) {
          case 0:
            return List<int>.from(x); // identity
          case 1:
            return rotateRight(x, step); // progression: rotation
          case 2:
            return xorBits(x, y); // superposition XOR
          case 3:
            return orBits(x, y); // superposition OR
          default:
            return xorBits(x, y);
        }
      }

      final rules = <String>[];
      rules.add(
        switch (rule1) {
          0 => 'Identity',
          1 => 'QuantitativeProgression(Rotation)',
          2 => 'FigureSuperposition(XOR)',
          _ => 'FigureSuperposition(OR)',
        },
      );
      if (rule2 >= 0) {
        rules.add(
          switch (rule2) {
            0 => 'Identity',
            1 => 'QuantitativeProgression(Rotation)',
            2 => 'FigureSuperposition(XOR)',
            _ => 'FigureSuperposition(OR)',
          },
        );
        // APM 风格：至少两条规则不完全相同
        if (rules.length == 2 && rules[0] == rules[1]) {
          rules[1] = 'DistributionOfValues';
        }
      }

      // 构造矩阵：先生成基础格子，再用规则组合得到第三格/缺失格。
      // 行内：c = rule1(a,b)；列内再叠加 rule2（APM）使缺失需要多步推演。
      final a = denseBits();
      final b = denseBits();
      var c = applyRule(rule1, a, b, 1);

      final d = denseBits();
      final e = denseBits();
      var f = applyRule(rule1, d, e, 2);

      final g = denseBits();
      final h = denseBits();
      var missing = applyRule(rule1, g, h, 3);

      if (form == RavenForm.advanced) {
        // 第二条规则作用在“第三列”上：missing = rule2(c,f) 或在旋转上递增一步。
        if (rule2 == 1) {
          // progression: extra rotation step
          missing = rotateRight(missing, 1);
        } else if (rule2 == 0) {
          // identity: keep missing as is
        } else if (rule2 == 2) {
          missing = xorBits(c, f);
        } else if (rule2 == 3) {
          missing = orBits(c, f);
        } else {
          missing = xorBits(c, f);
        }
      }

      final matrix = <List<int>>[a, b, c, d, e, f, g, h];

      // 选项：包含正确答案，其余为不同图案。
      final correct = rng.nextInt(6);
      final used = <String>{sig(missing), ...matrix.map(sig)};
      final choices = List<List<int>>.generate(6, (idx) {
        if (idx == correct) return List<int>.from(missing);
        for (var attempt = 0; attempt < 60; attempt++) {
          final p = denseBits();
          final s = sig(p);
          if (!used.contains(s)) {
            used.add(s);
            return p;
          }
        }
        // 兜底：允许重复，但尽量不影响正确项。
        return denseBits();
      });

      items.add(RavenItemSpecFixed(
        itemIndex: i + 1,
        difficulty: diff,
        matrixCells: matrix,
        correctChoice: correct,
        choices: choices,
        logicRules: rules,
      ));
    }
    return items;
  }

  List<RavenTrialSpec> buildFullSchedule({int? shuffleSeed}) {
    final rng = Random(shuffleSeed ?? DateTime.now().millisecondsSinceEpoch);
    final items = _generateItems(singleTrialsPerBlock, rng, ravenForm);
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
        'ravenForm': ravenForm.name,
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
    final formStr = json['ravenForm'] as String?;
    final form = formStr != null
        ? RavenForm.values.firstWhere(
            (e) => e.name == formStr,
            orElse: () => RavenForm.standard,
          )
        : RavenForm.standard;
    return RavenTaskConfig(
      ravenForm: form,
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
    presetLabel = preset.presetLabel;
  }
}

class RavenPresets {
  RavenPresets._();

  static RavenTaskConfig behavioralStandard() => RavenTaskConfig(
        presetLabel: '行为学标准(C组)',
        ravenForm: RavenForm.standard,
        singleTrialsPerBlock: kRavenCantabItemCount,
        responseWindowMs: 0,
        practiceTrials: 2,
      );

  static RavenTaskConfig erpFrontal() => RavenTaskConfig(
        presetLabel: 'ERP前额探索',
        ravenForm: RavenForm.standard,
        singleTrialsPerBlock: 24,
        totalBlocks: 2,
        isiDurationMs: 1200,
        formalShowFeedback: false,
      );

  static RavenTaskConfig quickDebug() => RavenTaskConfig(
        presetLabel: '快速调试',
        ravenForm: RavenForm.standard,
        singleTrialsPerBlock: 6,
        practiceTrials: 1,
      );

  static RavenTaskConfig erpFrontal5ch() => erpFrontal();

  static List<RavenTaskConfig> all() => [behavioralStandard(), erpFrontal(), quickDebug()];
}
