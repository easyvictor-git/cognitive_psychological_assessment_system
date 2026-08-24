import 'dart:math';

/// MOT 任务配置、负荷梯度与临床预设（与 mot_game.dart 共用）。

enum MOTLoadScheduleMode {
  /// 从 min 到 max，按 step 递增，每级 trialsPerLoad 试
  gradient,

  /// 固定单一目标数，共 singleTrialCount 试
  single,

  /// 自定义负荷列表 customTargetLoads，每级 trialsPerLoad 试
  customList,
}

enum MOTLoadOrder {
  ascending,
  descending,

  /// 各负荷 block 顺序随机（block 内试次仍按种子随机轨迹）
  shuffledBlocks,
}

class MOTTaskConfig {
  int totalBalls;

  MOTLoadScheduleMode loadScheduleMode;
  int minTargetLoad;
  int maxTargetLoad;
  int loadStep;
  int trialsPerLoad;
  int singleTargetLoad;
  int singleTrialCount;
  List<int> customTargetLoads;
  MOTLoadOrder loadOrder;

  bool enablePractice;
  int practiceTargetLoad;
  int practiceTrials;
  bool practiceShowFeedback;
  bool formalShowFeedback;

  int cueDurationMs;
  int trackingDurationMs;
  int fixationDurationMs;
  int itiDurationMs;

  double ballSpeedDegPerSec;
  double ballDiameterDeg;
  double minSeparationDiameter;

  /// 临床/研究预设名称（写入 session meta，空=自定义）
  String presetLabel;

  MOTTaskConfig({
    this.totalBalls = 8,
    this.loadScheduleMode = MOTLoadScheduleMode.gradient,
    this.minTargetLoad = 2,
    this.maxTargetLoad = 5,
    this.loadStep = 1,
    this.trialsPerLoad = 10,
    this.singleTargetLoad = 4,
    this.singleTrialCount = 40,
    List<int>? customTargetLoads,
    this.loadOrder = MOTLoadOrder.ascending,
    this.enablePractice = true,
    this.practiceTargetLoad = 2,
    this.practiceTrials = 5,
    this.practiceShowFeedback = true,
    this.formalShowFeedback = false,
    this.cueDurationMs = 2000,
    this.trackingDurationMs = 8000,
    this.fixationDurationMs = 800,
    this.itiDurationMs = 1500,
    this.ballSpeedDegPerSec = 8.0,
    this.ballDiameterDeg = 1.5,
    this.minSeparationDiameter = 2.0,
    this.presetLabel = '',
  }) : customTargetLoads = customTargetLoads ?? [2, 3, 4, 5];

  List<int> resolveLoadLevels() {
    switch (loadScheduleMode) {
      case MOTLoadScheduleMode.single:
        return [_clampLoad(singleTargetLoad)];
      case MOTLoadScheduleMode.customList:
        if (customTargetLoads.isEmpty) return [2];
        final sorted = customTargetLoads.map(_clampLoad).toSet().toList()
          ..sort();
        return sorted;
      case MOTLoadScheduleMode.gradient:
        var minL = minTargetLoad;
        var maxL = maxTargetLoad;
        if (minL > maxL) {
          final t = minL;
          minL = maxL;
          maxL = t;
        }
        final step = loadStep < 1 ? 1 : loadStep;
        final levels = <int>[];
        for (var n = minL; n <= maxL; n += step) {
          levels.add(_clampLoad(n));
        }
        return levels.isEmpty ? [2] : levels;
    }
  }

  int _clampLoad(int n) => n.clamp(1, totalBalls - 1);

  List<int> buildFormalLoadSequence({int? shuffleSeed}) {
    if (loadScheduleMode == MOTLoadScheduleMode.single) {
      return List.filled(singleTrialCount, _clampLoad(singleTargetLoad));
    }

    var levels = resolveLoadLevels();
    switch (loadOrder) {
      case MOTLoadOrder.descending:
        levels = levels.reversed.toList();
      case MOTLoadOrder.shuffledBlocks:
        final rng =
            Random(shuffleSeed ?? DateTime.now().millisecondsSinceEpoch);
        levels = List<int>.from(levels)..shuffle(rng);
      case MOTLoadOrder.ascending:
        break;
    }

    final seq = <int>[];
    for (final load in levels) {
      for (var i = 0; i < trialsPerLoad; i++) {
        seq.add(load);
      }
    }
    return seq;
  }

  int get formalTrialCount {
    if (loadScheduleMode == MOTLoadScheduleMode.single) return singleTrialCount;
    return resolveLoadLevels().length * trialsPerLoad;
  }

  int get practiceTrialCount => enablePractice ? practiceTrials : 0;

  int get totalTrialCount => practiceTrialCount + formalTrialCount;

  double estimatedDurationMinutes() {
    const responseGuessMs = 2500;
    final perTrial = fixationDurationMs +
        cueDurationMs +
        trackingDurationMs +
        responseGuessMs +
        itiDurationMs;
    return (perTrial * totalTrialCount) / 60000.0;
  }

  String get loadScheduleSummary {
    switch (loadScheduleMode) {
      case MOTLoadScheduleMode.single:
        return '固定 $_clampLoad(singleTargetLoad) 目标 × $singleTrialCount 试';
      case MOTLoadScheduleMode.gradient:
        return '梯度 $_clampLoad(minTargetLoad)→$_clampLoad(maxTargetLoad) 步长$loadStep，每级 $trialsPerLoad 试';
      case MOTLoadScheduleMode.customList:
        return '自定义 ${resolveLoadLevels().join("→")}，每级 $trialsPerLoad 试';
    }
  }

  Map<String, dynamic> toJson() => {
        'totalBalls': totalBalls,
        'loadScheduleMode': loadScheduleMode.name,
        'minTargetLoad': minTargetLoad,
        'maxTargetLoad': maxTargetLoad,
        'loadStep': loadStep,
        'trialsPerLoad': trialsPerLoad,
        'singleTargetLoad': singleTargetLoad,
        'singleTrialCount': singleTrialCount,
        'customTargetLoads': customTargetLoads,
        'loadOrder': loadOrder.name,
        'enablePractice': enablePractice,
        'practiceTargetLoad': practiceTargetLoad,
        'practiceTrials': practiceTrials,
        'practiceShowFeedback': practiceShowFeedback,
        'formalShowFeedback': formalShowFeedback,
        'cueDurationMs': cueDurationMs,
        'trackingDurationMs': trackingDurationMs,
        'fixationDurationMs': fixationDurationMs,
        'itiDurationMs': itiDurationMs,
        'ballSpeedDegPerSec': ballSpeedDegPerSec,
        'ballDiameterDeg': ballDiameterDeg,
        'minSeparationDiameter': minSeparationDiameter,
        'presetLabel': presetLabel,
        'targetLoads': resolveLoadLevels(),
      };

  factory MOTTaskConfig.fromJson(Map<String, dynamic> json) {
    final modeStr = json['loadScheduleMode'] as String?;
    MOTLoadScheduleMode mode;
    if (modeStr != null) {
      mode = MOTLoadScheduleMode.values.firstWhere(
        (e) => e.name == modeStr,
        orElse: () => MOTLoadScheduleMode.gradient,
      );
    } else if (json['targetLoads'] != null) {
      mode = MOTLoadScheduleMode.customList;
    } else {
      mode = MOTLoadScheduleMode.gradient;
    }

    final orderStr = json['loadOrder'] as String? ?? 'ascending';
    final order = MOTLoadOrder.values.firstWhere(
      (e) => e.name == orderStr,
      orElse: () => MOTLoadOrder.ascending,
    );

    final legacyLoads =
        (json['targetLoads'] as List?)?.map((e) => (e as num).toInt()).toList();

    return MOTTaskConfig(
      totalBalls: (json['totalBalls'] as num?)?.toInt() ?? 8,
      loadScheduleMode: mode,
      minTargetLoad:
          (json['minTargetLoad'] as num?)?.toInt() ?? (legacyLoads?.first ?? 2),
      maxTargetLoad:
          (json['maxTargetLoad'] as num?)?.toInt() ?? (legacyLoads?.last ?? 5),
      loadStep: (json['loadStep'] as num?)?.toInt() ?? 1,
      trialsPerLoad: (json['trialsPerLoad'] as num?)?.toInt() ?? 10,
      singleTargetLoad: (json['singleTargetLoad'] as num?)?.toInt() ?? 4,
      singleTrialCount: (json['singleTrialCount'] as num?)?.toInt() ?? 40,
      customTargetLoads: (json['customTargetLoads'] as List?)
              ?.map((e) => (e as num).toInt())
              .toList() ??
          legacyLoads ??
          [2, 3, 4, 5],
      loadOrder: order,
      enablePractice: json['enablePractice'] as bool? ?? true,
      practiceTargetLoad: (json['practiceTargetLoad'] as num?)?.toInt() ?? 2,
      practiceTrials: (json['practiceTrials'] as num?)?.toInt() ?? 5,
      practiceShowFeedback: json['practiceShowFeedback'] as bool? ?? true,
      formalShowFeedback: json['formalShowFeedback'] as bool? ?? false,
      cueDurationMs: (json['cueDurationMs'] as num?)?.toInt() ?? 2000,
      trackingDurationMs: (json['trackingDurationMs'] as num?)?.toInt() ?? 8000,
      fixationDurationMs: (json['fixationDurationMs'] as num?)?.toInt() ?? 800,
      itiDurationMs: (json['itiDurationMs'] as num?)?.toInt() ?? 1500,
      ballSpeedDegPerSec:
          (json['ballSpeedDegPerSec'] as num?)?.toDouble() ?? 8.0,
      ballDiameterDeg: (json['ballDiameterDeg'] as num?)?.toDouble() ?? 1.5,
      minSeparationDiameter:
          (json['minSeparationDiameter'] as num?)?.toDouble() ?? 2.0,
      presetLabel: json['presetLabel'] as String? ?? '',
    );
  }

  void applyPreset(MOTTaskConfig preset) {
    final c = MOTTaskConfig.fromJson(preset.toJson());
    totalBalls = c.totalBalls;
    loadScheduleMode = c.loadScheduleMode;
    minTargetLoad = c.minTargetLoad;
    maxTargetLoad = c.maxTargetLoad;
    loadStep = c.loadStep;
    trialsPerLoad = c.trialsPerLoad;
    singleTargetLoad = c.singleTargetLoad;
    singleTrialCount = c.singleTrialCount;
    customTargetLoads = List<int>.from(c.customTargetLoads);
    loadOrder = c.loadOrder;
    enablePractice = c.enablePractice;
    practiceTargetLoad = c.practiceTargetLoad;
    practiceTrials = c.practiceTrials;
    practiceShowFeedback = c.practiceShowFeedback;
    formalShowFeedback = c.formalShowFeedback;
    cueDurationMs = c.cueDurationMs;
    trackingDurationMs = c.trackingDurationMs;
    fixationDurationMs = c.fixationDurationMs;
    itiDurationMs = c.itiDurationMs;
    ballSpeedDegPerSec = c.ballSpeedDegPerSec;
    ballDiameterDeg = c.ballDiameterDeg;
    minSeparationDiameter = c.minSeparationDiameter;
    presetLabel = preset.presetLabel;
  }
}

class MOTPresets {
  MOTPresets._();

  /// 基础认知功能组合：经典 8 物体、2/3/4 目标与 8 秒追踪。
  /// 每负荷 4 试主要用于负荷曲线和追踪期时频分析，ERP 仅作探索。
  static MOTTaskConfig basicBattery() => MOTTaskConfig(
        presetLabel: '基础版（约24分钟组合）',
        totalBalls: 8,
        loadScheduleMode: MOTLoadScheduleMode.gradient,
        minTargetLoad: 2,
        maxTargetLoad: 4,
        loadStep: 1,
        trialsPerLoad: 4,
        loadOrder: MOTLoadOrder.ascending,
        practiceTargetLoad: 2,
        practiceTrials: 2,
        cueDurationMs: 1500,
        trackingDurationMs: 8000,
        fixationDurationMs: 500,
        itiDurationMs: 500,
        ballSpeedDegPerSec: 8.0,
        ballDiameterDeg: 1.5,
        minSeparationDiameter: 2.0,
        formalShowFeedback: false,
      );

  static MOTTaskConfig behavioralStandard() => MOTTaskConfig(
        presetLabel: '行为学标准(C组)',
        loadScheduleMode: MOTLoadScheduleMode.gradient,
        minTargetLoad: 2,
        maxTargetLoad: 5,
        loadStep: 1,
        trialsPerLoad: 10,
        loadOrder: MOTLoadOrder.ascending,
      );

  static MOTTaskConfig erpExploration() => MOTTaskConfig(
        presetLabel: 'ERP探索(前额5导)',
        loadScheduleMode: MOTLoadScheduleMode.gradient,
        minTargetLoad: 2,
        maxTargetLoad: 4,
        loadStep: 1,
        trialsPerLoad: 15,
        itiDurationMs: 2000,
      );

  static MOTTaskConfig quickScreening() => MOTTaskConfig(
        presetLabel: '快速筛查',
        loadScheduleMode: MOTLoadScheduleMode.single,
        singleTargetLoad: 4,
        singleTrialCount: 20,
        practiceTrials: 3,
        trackingDurationMs: 6000,
      );

  static MOTTaskConfig highLoadFixed() => MOTTaskConfig(
        presetLabel: '高负荷固定',
        loadScheduleMode: MOTLoadScheduleMode.single,
        singleTargetLoad: 5,
        singleTrialCount: 30,
        ballSpeedDegPerSec: 7.0,
      );

  static List<MOTTaskConfig> all() => [
        basicBattery(),
        behavioralStandard(),
        erpExploration(),
        quickScreening(),
        highLoadFixed(),
      ];
}
