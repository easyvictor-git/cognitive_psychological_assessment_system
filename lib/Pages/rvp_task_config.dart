import 'dart:math';

/// RVP（快速视觉信息加工 / 数字哨兵）
/// Block × SOA 阶梯 · SOA = digitDisplayMs + isiDurationMs

/// CANTAB / Wesnes：约每 30 个数字嵌入 1 次完整三连序（≈3.3%，低频率警觉）
const int kRvpCantabDigitsPerTarget = 30;

/// ERP 叠加：约每 10 个数字 1 次（≈10%；高于行为学标准，便于 ≥20 次正确 epoch）
const int kRvpErpDigitsPerTarget = 10;

/// 公开 CANTAB 方法：100 个数字/分钟，7 min ≈ 700 个数字（SOA 600 ms）。
const int kRvpCantabFormalDigits7min = 700;

/// 公开 CANTAB 方法允许 1 或 3 条；成人标准预设使用 3 条并行监控。
const List<List<int>> kRvpDefaultTargetSequences = [
  [2, 4, 6],
  [3, 5, 7],
  [4, 6, 8],
];

enum RvpSoaScheduleMode {
  gradient,
  single,
  customList,
}

class RvpDigitEvent {
  final int globalIndex;
  final bool isPractice;
  final int blockIndex;
  final int segmentIndex;
  final int soaMs;
  final int digitDisplayMs;
  final int isiDurationMs;
  final int digit;
  final int positionInSegment;
  final String? sequenceWindowKey;

  /// 0=非目标链；1/2/3=某目标序列的第几拍（3=可反应锚点）
  final int targetSequenceHit;
  final String? targetSequenceKey;
  final int streamSeed;

  const RvpDigitEvent({
    required this.globalIndex,
    required this.isPractice,
    required this.blockIndex,
    required this.segmentIndex,
    required this.soaMs,
    required this.digitDisplayMs,
    required this.isiDurationMs,
    required this.digit,
    required this.positionInSegment,
    this.sequenceWindowKey,
    required this.targetSequenceHit,
    this.targetSequenceKey,
    required this.streamSeed,
  });

  bool get isResponseAnchor => targetSequenceHit == 3;
  bool get isScorableSequence => positionInSegment >= 2;
}

class RvpTaskConfig {
  RvpSoaScheduleMode soaScheduleMode;
  int minSoaMs;
  int maxSoaMs;
  int soaStep;
  List<int> customSoaLevels;
  int singleSoaMs;

  /// 固定 SOA 时，每个正式 Block 呈现的数字总数（主配置项）
  int formalDigitsPerBlock;

  /// 梯度/自定义 SOA 时，每个 SOA 等级内的数字个数
  int digitsPerSoaLevel;

  int totalBlocks;

  /// 数字可见时长（C 组约 100 ms）
  int digitDisplayMs;

  /// ISI = SOA − digitDisplayMs
  int isiDurationMs;
  int responseWindowMs;

  /// 同时监控的目标序列条数（公开任务难度可设 1 或 3；成人标准预设用 3）
  int targetSequenceCount;
  List<List<int>> targetSequences;

  /// 正式：约每 N 个数字 1 次目标（CANTAB C 组 ≈30）
  int digitsPerTarget;

  /// 练习数字总数
  int practiceDigitCount;

  /// 练习：目标更密，便于熟悉（约每 10–15 个数字 1 次）
  int practiceDigitsPerTarget;

  bool enablePractice;
  bool practiceShowFeedback;
  bool formalShowFeedback;

  String presetLabel;

  RvpTaskConfig({
    this.soaScheduleMode = RvpSoaScheduleMode.single,
    this.minSoaMs = 1200,
    this.maxSoaMs = 1000,
    this.soaStep = 200,
    List<int>? customSoaLevels,
    this.singleSoaMs = 600,
    this.formalDigitsPerBlock = kRvpCantabFormalDigits7min,
    this.digitsPerSoaLevel = 210,
    this.totalBlocks = 1,
    this.digitDisplayMs = 100,
    this.isiDurationMs = 500,
    this.responseWindowMs = 1800,
    this.targetSequenceCount = 3,
    List<List<int>>? targetSequences,
    this.digitsPerTarget = kRvpCantabDigitsPerTarget,
    this.practiceDigitCount = 60,
    this.practiceDigitsPerTarget = 12,
    this.enablePractice = true,
    this.practiceShowFeedback = true,
    this.formalShowFeedback = false,
    this.presetLabel = '',
  })  : customSoaLevels = customSoaLevels ?? [1200, 1000],
        targetSequences = targetSequences ?? kRvpDefaultTargetSequences;

  List<List<int>> activeTargetSequences() {
    final n = targetSequenceCount.clamp(1, targetSequences.length);
    return targetSequences.take(n).toList();
  }

  int isiForSoa(int soaMs) {
    final isi = soaMs - digitDisplayMs;
    return isi.clamp(50, soaMs - 50);
  }

  /// 由数字个数与 SOA 推算时长（秒，向上取整）
  static int secondsFromDigitCount(int digitCount, int soaMs) {
    if (digitCount <= 0 || soaMs <= 0) return 0;
    return ((digitCount * soaMs) / 1000).ceil();
  }

  static String formatDurationZh(int totalSec) {
    if (totalSec < 60) return '$totalSec 秒';
    final m = totalSec ~/ 60;
    final s = totalSec % 60;
    if (s == 0) return '$m 分钟';
    return '$m 分 $s 秒';
  }

  int get effectiveSoaMs =>
      singleSoaMs > 0 ? singleSoaMs : (digitDisplayMs + isiDurationMs);

  List<int> resolveSoaLevels() {
    switch (soaScheduleMode) {
      case RvpSoaScheduleMode.single:
        return [singleSoaMs];
      case RvpSoaScheduleMode.customList:
        if (customSoaLevels.isEmpty) return [1000];
        return customSoaLevels.toSet().toList()..sort();
      case RvpSoaScheduleMode.gradient:
        var minS = minSoaMs;
        var maxS = maxSoaMs;
        if (minS < maxS) {
          final t = minS;
          minS = maxS;
          maxS = t;
        }
        final step = soaStep < 1 ? 1 : soaStep;
        final levels = <int>[];
        for (var s = minS; s >= maxS; s -= step) {
          levels.add(s);
        }
        return levels.isEmpty ? [1000] : levels;
    }
  }

  int get digitsPerBlockLadder {
    switch (soaScheduleMode) {
      case RvpSoaScheduleMode.single:
        return formalDigitsPerBlock;
      case RvpSoaScheduleMode.gradient:
      case RvpSoaScheduleMode.customList:
        return resolveSoaLevels().length * digitsPerSoaLevel;
    }
  }

  int get formalDigitCountTotal =>
      digitsPerBlockLadder * totalBlocks.clamp(1, 20);

  int get formalDurationSec {
    final blocks = totalBlocks.clamp(1, 20);
    var perBlockSec = 0;
    for (final soa in resolveSoaLevels()) {
      final digits = soaScheduleMode == RvpSoaScheduleMode.single
          ? formalDigitsPerBlock
          : digitsPerSoaLevel;
      perBlockSec += secondsFromDigitCount(digits, soa);
    }
    return perBlockSec * blocks;
  }

  int get practiceDurationSec =>
      secondsFromDigitCount(practiceDigitCount, effectiveSoaMs);

  /// 正式阶段预期目标次数（每 digitsPerTarget 个数字 1 次三连序）
  int get estimatedFormalTargetCount {
    final n = formalDigitCountTotal;
    if (digitsPerTarget < 1) return 0;
    return (n / digitsPerTarget).floor();
  }

  int get estimatedPracticeTargetCount {
    if (practiceDigitsPerTarget < 1) return 0;
    return (practiceDigitCount / practiceDigitsPerTarget).floor();
  }

  String get soaScheduleSummary {
    switch (soaScheduleMode) {
      case RvpSoaScheduleMode.single:
        final sec = secondsFromDigitCount(formalDigitsPerBlock, effectiveSoaMs);
        return 'SOA ${effectiveSoaMs}ms · 每 Block $formalDigitsPerBlock 个数字（≈${formatDurationZh(sec)}）';
      case RvpSoaScheduleMode.gradient:
        return 'SOA ${resolveSoaLevels().join("→")}ms · 每级 $digitsPerSoaLevel 个数字';
      case RvpSoaScheduleMode.customList:
        return 'SOA ${resolveSoaLevels().join("→")}ms · 每级 $digitsPerSoaLevel 个数字';
    }
  }

  String get scheduleSummary {
    final seqs = activeTargetSequences().map((s) => s.join('-')).join(' · ');
    return '$soaScheduleSummary · 目标×$targetSequenceCount：$seqs · '
        '正式约每 $digitsPerTarget 数字 1 次目标（≈$estimatedFormalTargetCount 次） · '
        '$totalBlocks Block · 正式 ${formatDurationZh(formalDurationSec)}'
        '${enablePractice ? " + 练习 $practiceDigitCount 数字（≈${formatDurationZh(practiceDurationSec)}，≈$estimatedPracticeTargetCount 次目标）" : ""}';
  }

  List<RvpDigitEvent> buildFullDigitStream({int? shuffleSeed}) {
    final seed = shuffleSeed ?? DateTime.now().millisecondsSinceEpoch;
    final events = <RvpDigitEvent>[];
    var global = 0;
    final targets = activeTargetSequences();

    if (enablePractice) {
      events.addAll(_generateSegment(
        globalStart: global,
        isPractice: true,
        blockIndex: 0,
        segmentIndex: 0,
        soaMs: effectiveSoaMs,
        durationDigits: practiceDigitCount.clamp(20, 500),
        targetEvery: practiceDigitsPerTarget.clamp(6, practiceDigitCount ~/ 2),
        targets: targets,
        streamSeed: seed + 101,
      ));
      global = events.isEmpty ? 0 : events.last.globalIndex + 1;
    }

    final blocks = totalBlocks.clamp(1, 20);
    final levels = resolveSoaLevels();
    for (var b = 1; b <= blocks; b++) {
      for (var si = 0; si < levels.length; si++) {
        final soa = levels[si];
        final n = soaScheduleMode == RvpSoaScheduleMode.single
            ? formalDigitsPerBlock
            : digitsPerSoaLevel;
        events.addAll(_generateSegment(
          globalStart: global,
          isPractice: false,
          blockIndex: b,
          segmentIndex: si + 1,
          soaMs: soa,
          durationDigits: n.clamp(20, 10000),
          targetEvery: digitsPerTarget,
          targets: targets,
          streamSeed: seed + b * 10000 + si,
        ));
        global = events.last.globalIndex + 1;
      }
    }
    return events;
  }

  /// 生成一段数字流：随机填充时禁止「孤立前两拍」；嵌入完整三连序时禁止前置已出现该前两拍
  List<RvpDigitEvent> _generateSegment({
    required int globalStart,
    required bool isPractice,
    required int blockIndex,
    required int segmentIndex,
    required int soaMs,
    required int durationDigits,
    required int targetEvery,
    required List<List<int>> targets,
    required int streamSeed,
  }) {
    final rng = Random(streamSeed);
    final n = durationDigits.clamp(10, 10000);
    final digits = List<int>.filled(n, 2);
    final hits = List<int>.filled(n, 0);
    final keys = List<String?>.filled(n, null);

    for (var i = 0; i < n; i++) {
      digits[i] = _randomDigitBreakingFalsePrefix(rng, digits, i, targets);
    }

    var seqIdx = 0;
    var nextAt = targetEvery.clamp(4, n);

    for (var tryPos = 3; tryPos < n - 2; tryPos++) {
      if (tryPos < nextAt) continue;
      final t = targets[seqIdx % targets.length];
      final key = t.join('-');
      if (_wouldCompleteAnyTarget(digits, tryPos, t[0], targets)) continue;
      final originalStart = digits[tryPos];
      digits[tryPos] = t[0];
      final completesAtSecond = _wouldCompleteAnyTarget(
        digits,
        tryPos + 1,
        t[1],
        targets,
      );
      digits[tryPos] = originalStart;
      if (completesAtSecond) continue;

      for (var k = 0; k < 3; k++) {
        digits[tryPos + k] = t[k];
        hits[tryPos + k] = k + 1;
        keys[tryPos + k] = key;
      }
      if (tryPos + 3 < n) {
        digits[tryPos + 3] = _randomDigitBreakingFalsePrefix(
          rng,
          digits,
          tryPos + 3,
          targets,
          forbidDigit: t[0],
        );
      }

      seqIdx++;
      nextAt = tryPos + targetEvery + rng.nextInt(4);
      tryPos += 2;
    }

    _scrubOrphanPrefixes(digits, hits, keys, targets, rng);

    final isi = isiForSoa(soaMs);
    return List.generate(n, (i) {
      final windowKey =
          i < 2 ? null : '${digits[i - 2]}-${digits[i - 1]}-${digits[i]}';
      return RvpDigitEvent(
        globalIndex: globalStart + i,
        isPractice: isPractice,
        blockIndex: blockIndex,
        segmentIndex: segmentIndex,
        soaMs: soaMs,
        digitDisplayMs: digitDisplayMs,
        isiDurationMs: isi,
        digit: digits[i],
        positionInSegment: i,
        sequenceWindowKey: windowKey,
        targetSequenceHit: hits[i],
        targetSequenceKey: keys[i],
        streamSeed: streamSeed,
      );
    });
  }

  static int _randomDigitBreakingFalsePrefix(
    Random rng,
    List<int> digits,
    int i,
    List<List<int>> targets, {
    int? forbidDigit,
  }) {
    candidateLoop:
    for (var attempt = 0; attempt < 40; attempt++) {
      final d = 2 + rng.nextInt(8);
      if (forbidDigit != null && d == forbidDigit && attempt < 25) continue;
      if (i >= 2) {
        for (final t in targets) {
          if (digits[i - 2] == t[0] && digits[i - 1] == t[1] && d == t[2]) {
            continue candidateLoop;
          }
        }
      }
      if (i >= 1) {
        var badPair = false;
        for (final t in targets) {
          if (digits[i - 1] == t[0] && d == t[1]) {
            badPair = true;
            break;
          }
        }
        if (badPair && rng.nextDouble() < 0.85) continue;
      }
      return d;
    }
    for (var d = 2; d <= 9; d++) {
      if (forbidDigit != null && d == forbidDigit) continue;
      if (!_wouldCompleteAnyTarget(digits, i, d, targets)) return d;
    }
    return 2;
  }

  static bool _wouldCompleteAnyTarget(
    List<int> digits,
    int position,
    int candidate,
    List<List<int>> targets,
  ) {
    if (position < 2) return false;
    return targets.any((t) =>
        digits[position - 2] == t[0] &&
        digits[position - 1] == t[1] &&
        candidate == t[2]);
  }

  static void _scrubOrphanPrefixes(
    List<int> digits,
    List<int> hits,
    List<String?> keys,
    List<List<int>> targets,
    Random rng,
  ) {
    for (var i = 2; i < digits.length; i++) {
      if (hits[i] > 0) continue;
      for (final t in targets) {
        if (digits[i - 2] == t[0] && digits[i - 1] == t[1]) {
          if (hits[i - 1] == 0 && hits[i - 2] == 0) {
            digits[i] =
                _randomDigitBreakingFalsePrefix(rng, digits, i, targets);
          }
        }
      }
    }
  }

  Map<String, dynamic> toJson() => {
        'soaScheduleMode': soaScheduleMode.name,
        'minSoaMs': minSoaMs,
        'maxSoaMs': maxSoaMs,
        'soaStep': soaStep,
        'customSoaLevels': customSoaLevels,
        'singleSoaMs': singleSoaMs,
        'formalDigitsPerBlock': formalDigitsPerBlock,
        'digitsPerSoaLevel': digitsPerSoaLevel,
        'totalBlocks': totalBlocks,
        'digitDisplayMs': digitDisplayMs,
        'isiDurationMs': isiDurationMs,
        'responseWindowMs': responseWindowMs,
        'targetSequenceCount': targetSequenceCount,
        'targetSequences': targetSequences.map((s) => s).toList(),
        'digitsPerTarget': digitsPerTarget,
        'practiceDigitCount': practiceDigitCount,
        'practiceDigitsPerTarget': practiceDigitsPerTarget,
        'enablePractice': enablePractice,
        'practiceShowFeedback': practiceShowFeedback,
        'formalShowFeedback': formalShowFeedback,
        'presetLabel': presetLabel,
      };

  factory RvpTaskConfig.fromJson(Map<String, dynamic> json) {
    final modeStr = json['soaScheduleMode'] as String?;
    final mode = modeStr != null
        ? RvpSoaScheduleMode.values.firstWhere(
            (e) => e.name == modeStr,
            orElse: () => RvpSoaScheduleMode.single,
          )
        : RvpSoaScheduleMode.single;

    List<List<int>>? seqs;
    if (json['targetSequences'] is List) {
      seqs = (json['targetSequences'] as List)
          .map((e) => (e as List).map((x) => (x as num).toInt()).toList())
          .toList();
    } else if (json['targetSequence'] is List) {
      seqs = [
        (json['targetSequence'] as List).map((e) => (e as num).toInt()).toList()
      ];
    }

    final display = (json['digitDisplayMs'] as num?)?.toInt() ?? 100;
    final isi = (json['isiDurationMs'] as num?)?.toInt() ?? 500;
    final singleSoa = (json['singleSoaMs'] as num?)?.toInt() ?? (display + isi);

    var formalDigits = (json['formalDigitsPerBlock'] as num?)?.toInt();
    if (formalDigits == null) {
      final legacySec =
          (json['singleSegmentDurationSec'] as num?)?.toInt() ?? 420;
      formalDigits = ((legacySec * 1000) / singleSoa).floor();
    }
    var digitsPerLevel = (json['digitsPerSoaLevel'] as num?)?.toInt();
    if (digitsPerLevel == null) {
      final legacySeg = (json['segmentDurationSec'] as num?)?.toInt() ?? 140;
      digitsPerLevel = ((legacySeg * 1000) / singleSoa).floor();
    }
    var practiceDigits = (json['practiceDigitCount'] as num?)?.toInt();
    if (practiceDigits == null) {
      final legacyP = (json['practiceDurationSec'] as num?)?.toInt() ?? 60;
      practiceDigits = ((legacyP * 1000) / singleSoa).floor();
    }

    return RvpTaskConfig(
      soaScheduleMode: mode,
      minSoaMs: (json['minSoaMs'] as num?)?.toInt() ?? 1200,
      maxSoaMs: (json['maxSoaMs'] as num?)?.toInt() ?? 1000,
      soaStep: (json['soaStep'] as num?)?.toInt() ?? 200,
      customSoaLevels: (json['customSoaLevels'] as List?)
          ?.map((e) => (e as num).toInt())
          .toList(),
      singleSoaMs: singleSoa,
      formalDigitsPerBlock: formalDigits,
      digitsPerSoaLevel: digitsPerLevel,
      totalBlocks: (json['totalBlocks'] as num?)?.toInt() ?? 1,
      digitDisplayMs: display,
      isiDurationMs: isi,
      responseWindowMs: (json['responseWindowMs'] as num?)?.toInt() ?? 1800,
      targetSequenceCount: (json['targetSequenceCount'] as num?)?.toInt() ?? 3,
      targetSequences: seqs,
      digitsPerTarget: (json['digitsPerTarget'] as num?)?.toInt() ??
          kRvpCantabDigitsPerTarget,
      practiceDigitCount: practiceDigits,
      practiceDigitsPerTarget:
          (json['practiceDigitsPerTarget'] as num?)?.toInt() ?? 12,
      enablePractice: json['enablePractice'] as bool? ?? true,
      practiceShowFeedback: json['practiceShowFeedback'] as bool? ?? true,
      formalShowFeedback: json['formalShowFeedback'] as bool? ?? false,
      presetLabel: json['presetLabel'] as String? ?? '',
    );
  }

  void applyPreset(RvpTaskConfig preset) {
    final c = RvpTaskConfig.fromJson(preset.toJson());
    soaScheduleMode = c.soaScheduleMode;
    minSoaMs = c.minSoaMs;
    maxSoaMs = c.maxSoaMs;
    soaStep = c.soaStep;
    customSoaLevels = List<int>.from(c.customSoaLevels);
    singleSoaMs = c.singleSoaMs;
    formalDigitsPerBlock = c.formalDigitsPerBlock;
    digitsPerSoaLevel = c.digitsPerSoaLevel;
    totalBlocks = c.totalBlocks;
    digitDisplayMs = c.digitDisplayMs;
    isiDurationMs = c.isiDurationMs;
    responseWindowMs = c.responseWindowMs;
    targetSequenceCount = c.targetSequenceCount;
    targetSequences = c.targetSequences.map(List<int>.from).toList();
    digitsPerTarget = c.digitsPerTarget;
    practiceDigitCount = c.practiceDigitCount;
    practiceDigitsPerTarget = c.practiceDigitsPerTarget;
    enablePractice = c.enablePractice;
    practiceShowFeedback = c.practiceShowFeedback;
    formalShowFeedback = c.formalShowFeedback;
    presetLabel = preset.presetLabel;
  }
}

class RvpPresets {
  RvpPresets._();

  /// 六院固定电池：完整保留公开 RVP 的 100 digits/min、三目标和 7 分钟正式流。
  /// 目标密度不为 ERP 人为提高，避免改变低基率持续注意任务的行为口径。
  static RvpTaskConfig sixthHospitalBasic() => RvpTaskConfig(
        presetLabel: '六院基础版',
        soaScheduleMode: RvpSoaScheduleMode.single,
        singleSoaMs: 600,
        digitDisplayMs: 100,
        isiDurationMs: 500,
        formalDigitsPerBlock: kRvpCantabFormalDigits7min,
        totalBlocks: 1,
        targetSequenceCount: 3,
        targetSequences: kRvpDefaultTargetSequences,
        digitsPerTarget: kRvpCantabDigitsPerTarget,
        practiceDigitCount: 60,
        practiceDigitsPerTarget: 12,
        responseWindowMs: 1800,
      );

  static RvpTaskConfig behavioralStandard() => RvpTaskConfig(
        presetLabel: '行为学标准(C组)',
        soaScheduleMode: RvpSoaScheduleMode.single,
        singleSoaMs: 600,
        digitDisplayMs: 100,
        isiDurationMs: 500,
        formalDigitsPerBlock: kRvpCantabFormalDigits7min,
        totalBlocks: 1,
        targetSequenceCount: 3,
        targetSequences: kRvpDefaultTargetSequences,
        digitsPerTarget: kRvpCantabDigitsPerTarget,
        practiceDigitCount: 60,
        practiceDigitsPerTarget: 12,
        responseWindowMs: 1800,
      );

  static RvpTaskConfig erpFrontal5ch() => RvpTaskConfig(
        presetLabel: 'ERP前额探索',
        soaScheduleMode: RvpSoaScheduleMode.gradient,
        minSoaMs: 1200,
        maxSoaMs: 1000,
        soaStep: 200,
        digitsPerSoaLevel: 210,
        totalBlocks: 2,
        targetSequenceCount: 1,
        targetSequences: [kRvpDefaultTargetSequences[1]],
        digitsPerTarget: kRvpErpDigitsPerTarget,
        formalDigitsPerBlock: 420,
        digitDisplayMs: 100,
        practiceDigitsPerTarget: 8,
      );

  /// 较慢节奏的三序列研究变体（不套标准 CANTAB 时间口径）。
  static RvpTaskConfig cantabThreeTargets() => RvpTaskConfig(
        presetLabel: '三序列慢速变体',
        soaScheduleMode: RvpSoaScheduleMode.single,
        singleSoaMs: 1000,
        formalDigitsPerBlock: kRvpCantabFormalDigits7min,
        targetSequenceCount: 3,
        totalBlocks: 1,
      );

  static RvpTaskConfig quickDebug() => RvpTaskConfig(
        presetLabel: '快速调试',
        soaScheduleMode: RvpSoaScheduleMode.single,
        singleSoaMs: 1000,
        formalDigitsPerBlock: 90,
        totalBlocks: 1,
        practiceDigitCount: 30,
        digitsPerTarget: 15,
        practiceDigitsPerTarget: 8,
      );

  static List<RvpTaskConfig> all() => [
        sixthHospitalBasic(),
        behavioralStandard(),
        erpFrontal5ch(),
        cantabThreeTargets(),
        quickDebug(),
      ];
}
