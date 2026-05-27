// ignore_for_file: avoid_print
/// 认知范式脚手架：生成 task_config、Pages、Controller、TRIAL README 模板。
///
/// 用法（项目根目录）：
///   dart run tool/new_paradigm.dart --id nback --title "N-back 工作记忆"
///
/// 可选：
///   --params-key nback_params
///   --blocks 2          Block 数（默认 1；1 = 单次录制，仍写 block manifest）
///   --trials 40         正式试次总数占位
import 'dart:io';

void main(List<String> args) {
  final opts = _parseArgs(args);
  if (opts == null) {
    _printUsage();
    exit(1);
  }

  final id = opts['id']!;
  final title = opts['title']!;
  final pascal = _pascalCase(id);
  final upper = id.toUpperCase();
  final paramsKey = opts['paramsKey'] ?? '${id}_params';
  final totalBlocks = int.parse(opts['blocks'] ?? '1');
  final totalTrials = int.parse(opts['trials'] ?? '40');
  final routeConfig = '/${id}_configuration_view';
  final routeTutorial = '/${id}_tutorial_view';
  final routeSettings = '/$id';

  final root = Directory.current;
  final configPath = '${root.path}/lib/Pages/${id}_task_config.dart';
  final pagesPath = '${root.path}/lib/Pages/${id}_game.dart';
  final ctrlPath = '${root.path}/lib/Controller/${id}_behavior_controller.dart';
  final readmePath = '${root.path}/docs/${upper}_TRIAL_README.md';

  File(configPath).writeAsStringSync(_taskConfigTemplate(
    id: id,
    pascal: pascal,
    totalBlocks: totalBlocks,
    totalTrials: totalTrials,
  ));
  File(pagesPath).writeAsStringSync(_pageTemplate(
    id: id,
    pascal: pascal,
    title: title,
    paramsKey: paramsKey,
    totalBlocks: totalBlocks,
    totalTrials: totalTrials,
  ));
  File(ctrlPath).writeAsStringSync(_controllerTemplate(
    id: id,
    pascal: pascal,
  ));
  File(readmePath).writeAsStringSync(_trialReadmeTemplate(
    id: id,
    pascal: pascal,
    title: title,
    upper: upper,
    totalBlocks: totalBlocks,
    totalTrials: totalTrials,
  ));

  print('');
  print('✅ 已生成:');
  print('   $configPath');
  print('   $pagesPath');
  print('   $ctrlPath');
  print('   $readmePath');
  print('');
  print('📋 下一步：docs/PARADIGM_BUILD_GUIDE.md + PARADIGM_COPY_CHECKLIST.md');
  print('');
  _printRouterSnippet(id, pascal, routeSettings, routeConfig, routeTutorial);
  _printMainSnippet(title, routeConfig);
  _printImportSnippet(id);
}

Map<String, String>? _parseArgs(List<String> args) {
  String? id, title, paramsKey, blocks, trials;
  for (var i = 0; i < args.length; i++) {
    switch (args[i]) {
      case '--id':
        id = args[++i];
      case '--title':
        title = args[++i];
      case '--params-key':
        paramsKey = args[++i];
      case '--blocks':
        blocks = args[++i];
      case '--trials':
        trials = args[++i];
    }
  }
  if (id == null || title == null) return null;
  if (!RegExp(r'^[a-z][a-z0-9_]*$').hasMatch(id)) {
    print('错误: --id 须为小写 snake_case，如 nback');
    exit(1);
  }
  return {
    'id': id,
    'title': title,
    if (paramsKey != null) 'paramsKey': paramsKey,
    if (blocks != null) 'blocks': blocks,
    if (trials != null) 'trials': trials,
  };
}

void _printUsage() {
  print('用法: dart run tool/new_paradigm.dart --id <snake_id> --title "<中文名>"');
  print('  --params-key nback_params   SharedPreferences（默认 <id>_params）');
  print('  --blocks 1                  Block 数（默认 1）');
  print('  --trials 40                 试次总数占位（默认 40）');
}

String _pascalCase(String snake) {
  return snake.split('_').map((s) {
    if (s.isEmpty) return '';
    return s[0].toUpperCase() + s.substring(1);
  }).join();
}

void _printImportSnippet(String id) {
  print('--- lib/Routers/router.dart import ---');
  print("import 'package:cognitive_psychological_assessment_system/Pages/${id}_game.dart';");
  print('');
}

void _printRouterSnippet(
  String id,
  String pascal,
  String routeSettings,
  String routeConfig,
  String routeTutorial,
) {
  print('--- lib/Routers/router.dart 路由 ---');
  print('''
    GoRoute(
      path: '$routeSettings',
      builder: (context, state) => const ${pascal}Page(),
    ),
    GoRoute(
      path: '$routeConfig',
      builder: (context, state) => const ${pascal}Page(),
    ),
    GoRoute(
      path: '$routeTutorial',
      builder: (context, state) {
        final config = state.extra as ${pascal}TaskConfig?;
        return ${pascal}TutorialView(config: config ?? ${pascal}TaskConfig());
      },
    ),
''');
}

void _printMainSnippet(String title, String routeConfig) {
  print('--- lib/main.dart taskItems ---');
  print('''
  {'title': '$title', 'route': '$routeConfig', 'sub': '…', 'time': 10, 'icon': Icons.psychology, 'color': Colors.blue},
''');
}

String _taskConfigTemplate({
  required String id,
  required String pascal,
  required int totalBlocks,
  required int totalTrials,
}) {
  final perLevel = (totalTrials / totalBlocks).ceil().clamp(1, 100000);
  return '''
/// $pascal 任务配置 — Block × 难度阶梯（见 docs/PARADIGM_BUILD_GUIDE.md §1.2）
/// 由 tool/new_paradigm.dart 生成；请把「难度」映射为本范式负荷（色数/SOA/N-back 等）。

enum ${pascal}DifficultyScheduleMode {
  gradient,
  single,
  customList,
}

class ${pascal}TrialSpec {
  final bool isPractice;
  final int blockIndex;
  final int difficultyLevel;
  final int trialIndexInBlock;
  final int trialSeed;

  const ${pascal}TrialSpec({
    required this.isPractice,
    required this.blockIndex,
    required this.difficultyLevel,
    required this.trialIndexInBlock,
    required this.trialSeed,
  });
}

class ${pascal}TaskConfig {
  ${pascal}DifficultyScheduleMode difficultyScheduleMode;
  int minDifficultyLevel;
  int maxDifficultyLevel;
  int difficultyStep;
  int trialsPerDifficultyLevel;
  int singleDifficultyLevel;
  int singleTrialsPerBlock;
  List<int> customDifficultyLevels;

  int totalBlocks;
  bool enablePractice;
  int practiceDifficultyLevel;
  int practiceTrials;
  String presetLabel;

  ${pascal}TaskConfig({
    this.difficultyScheduleMode = ${pascal}DifficultyScheduleMode.single,
    this.minDifficultyLevel = 1,
    this.maxDifficultyLevel = 3,
    this.difficultyStep = 1,
    this.trialsPerDifficultyLevel = $perLevel,
    this.singleDifficultyLevel = 2,
    this.singleTrialsPerBlock = $totalTrials,
    List<int>? customDifficultyLevels,
    this.totalBlocks = $totalBlocks,
    this.enablePractice = true,
    this.practiceDifficultyLevel = 1,
    this.practiceTrials = 5,
    this.presetLabel = '',
  }) : customDifficultyLevels = customDifficultyLevels ?? [1, 2, 3];

  List<int> resolveDifficultyLevels() {
    switch (difficultyScheduleMode) {
      case ${pascal}DifficultyScheduleMode.single:
        return [singleDifficultyLevel];
      case ${pascal}DifficultyScheduleMode.customList:
        if (customDifficultyLevels.isEmpty) return [singleDifficultyLevel];
        final sorted = customDifficultyLevels.toSet().toList()..sort();
        return sorted;
      case ${pascal}DifficultyScheduleMode.gradient:
        var minL = minDifficultyLevel;
        var maxL = maxDifficultyLevel;
        if (minL > maxL) {
          final t = minL;
          minL = maxL;
          maxL = t;
        }
        final step = difficultyStep < 1 ? 1 : difficultyStep;
        final levels = <int>[];
        for (var n = minL; n <= maxL; n += step) {
          levels.add(n);
        }
        return levels.isEmpty ? [singleDifficultyLevel] : levels;
    }
  }

  int get trialsPerBlockLadder {
    switch (difficultyScheduleMode) {
      case ${pascal}DifficultyScheduleMode.single:
        return singleTrialsPerBlock;
      case ${pascal}DifficultyScheduleMode.gradient:
      case ${pascal}DifficultyScheduleMode.customList:
        return resolveDifficultyLevels().length * trialsPerDifficultyLevel;
    }
  }

  int get formalTrialCount => trialsPerBlockLadder * totalBlocks.clamp(1, 20);

  String get difficultyScheduleSummary {
    switch (difficultyScheduleMode) {
      case ${pascal}DifficultyScheduleMode.single:
        return '固定难度 \$singleDifficultyLevel × \$singleTrialsPerBlock 试/Block';
      case ${pascal}DifficultyScheduleMode.gradient:
        return '梯度 \$minDifficultyLevel→\$maxDifficultyLevel 步长\$difficultyStep，每级 \$trialsPerDifficultyLevel 试';
      case ${pascal}DifficultyScheduleMode.customList:
        return '自定义 \${resolveDifficultyLevels().join("→")}，每级 \$trialsPerDifficultyLevel 试';
    }
  }

  /// 练习 → 每个 Block 重复完整难度阶梯
  List<${pascal}TrialSpec> buildFullSchedule({int? shuffleSeed}) {
    // TODO: final rng = Random(shuffleSeed ?? DateTime.now().millisecondsSinceEpoch);
    final list = <${pascal}TrialSpec>[];
    if (enablePractice) {
      for (var i = 0; i < practiceTrials; i++) {
        list.add(${pascal}TrialSpec(
          isPractice: true,
          blockIndex: 0,
          difficultyLevel: practiceDifficultyLevel,
          trialIndexInBlock: i,
          trialSeed: i,
        ));
      }
    }
    final blocks = totalBlocks.clamp(1, 20);
    final levels = resolveDifficultyLevels();
    for (var b = 1; b <= blocks; b++) {
      var idx = 0;
      for (final level in levels) {
        final n = difficultyScheduleMode == ${pascal}DifficultyScheduleMode.single
            ? singleTrialsPerBlock
            : trialsPerDifficultyLevel;
        for (var i = 0; i < n; i++) {
          list.add(${pascal}TrialSpec(
            isPractice: false,
            blockIndex: b,
            difficultyLevel: level,
            trialIndexInBlock: idx++,
            trialSeed: b * 10000 + level * 100 + i,
          ));
        }
      }
    }
    return list;
  }

  Map<String, dynamic> toJson() => {
        'difficultyScheduleMode': difficultyScheduleMode.name,
        'minDifficultyLevel': minDifficultyLevel,
        'maxDifficultyLevel': maxDifficultyLevel,
        'difficultyStep': difficultyStep,
        'trialsPerDifficultyLevel': trialsPerDifficultyLevel,
        'singleDifficultyLevel': singleDifficultyLevel,
        'singleTrialsPerBlock': singleTrialsPerBlock,
        'customDifficultyLevels': customDifficultyLevels,
        'totalBlocks': totalBlocks,
        'enablePractice': enablePractice,
        'practiceDifficultyLevel': practiceDifficultyLevel,
        'practiceTrials': practiceTrials,
        'presetLabel': presetLabel,
      };

  factory ${pascal}TaskConfig.fromJson(Map<String, dynamic> json) {
    final modeStr = json['difficultyScheduleMode'] as String?;
    final mode = modeStr != null
        ? ${pascal}DifficultyScheduleMode.values.firstWhere(
            (e) => e.name == modeStr,
            orElse: () => ${pascal}DifficultyScheduleMode.single,
          )
        : ${pascal}DifficultyScheduleMode.single;
    return ${pascal}TaskConfig(
      difficultyScheduleMode: mode,
      minDifficultyLevel: (json['minDifficultyLevel'] as num?)?.toInt() ?? 1,
      maxDifficultyLevel: (json['maxDifficultyLevel'] as num?)?.toInt() ?? 3,
      difficultyStep: (json['difficultyStep'] as num?)?.toInt() ?? 1,
      trialsPerDifficultyLevel: (json['trialsPerDifficultyLevel'] as num?)?.toInt() ?? $perLevel,
      singleDifficultyLevel: (json['singleDifficultyLevel'] as num?)?.toInt() ?? 2,
      singleTrialsPerBlock: (json['singleTrialsPerBlock'] as num?)?.toInt() ??
          (json['totalTrials'] as num?)?.toInt() ??
          $totalTrials,
      customDifficultyLevels: (json['customDifficultyLevels'] as List?)
              ?.map((e) => (e as num).toInt())
              .toList() ??
          [1, 2, 3],
      totalBlocks: (json['totalBlocks'] as num?)?.toInt() ?? $totalBlocks,
      enablePractice: json['enablePractice'] as bool? ?? true,
      practiceDifficultyLevel: (json['practiceDifficultyLevel'] as num?)?.toInt() ?? 1,
      practiceTrials: (json['practiceTrials'] as num?)?.toInt() ?? 5,
      presetLabel: json['presetLabel'] as String? ?? '',
    );
  }

  void applyPreset(${pascal}TaskConfig preset) {
    final c = ${pascal}TaskConfig.fromJson(preset.toJson());
    difficultyScheduleMode = c.difficultyScheduleMode;
    minDifficultyLevel = c.minDifficultyLevel;
    maxDifficultyLevel = c.maxDifficultyLevel;
    difficultyStep = c.difficultyStep;
    trialsPerDifficultyLevel = c.trialsPerDifficultyLevel;
    singleDifficultyLevel = c.singleDifficultyLevel;
    singleTrialsPerBlock = c.singleTrialsPerBlock;
    customDifficultyLevels = List<int>.from(c.customDifficultyLevels);
    totalBlocks = c.totalBlocks;
    enablePractice = c.enablePractice;
    practiceDifficultyLevel = c.practiceDifficultyLevel;
    practiceTrials = c.practiceTrials;
    presetLabel = preset.presetLabel;
  }
}
''';
}

String _pageTemplate({
  required String id,
  required String pascal,
  required String title,
  required String paramsKey,
  required int totalBlocks,
  required int totalTrials,
}) {
  final paradigmConst = pascal.toUpperCase();
  return '''
// GENERATED SKELETON — tool/new_paradigm.dart
// 范式: $title ($id) · 见 docs/PARADIGM_BUILD_GUIDE.md

import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:go_router/go_router.dart';

import '../Common/Utils/paradigm_eeg_session_tracker.dart';
import '../Common/Utils/record_manager.dart';
import '../Controller/${id}_behavior_controller.dart';
import '../States/global_state.dart';
import '${id}_task_config.dart';

export '${id}_task_config.dart' show ${pascal}TaskConfig;

// =============================================================================
// 入口 / 配置
// =============================================================================

class ${pascal}Page extends StatelessWidget {
  const ${pascal}Page({super.key});

  @override
  Widget build(BuildContext context) => const ${pascal}ConfigView();
}

class ${pascal}ConfigView extends StatefulWidget {
  const ${pascal}ConfigView({super.key});

  @override
  State<${pascal}ConfigView> createState() => _${pascal}ConfigViewState();
}

class _${pascal}ConfigViewState extends State<${pascal}ConfigView> {
  static const _paramsKey = '$paramsKey';
  final ${pascal}TaskConfig _config = ${pascal}TaskConfig();

  @override
  void initState() {
    super.initState();
    _loadParams();
  }

  Future<void> _loadParams() async {
    final m = await GlobalState.getInstance().loadGameParams(_paramsKey, _config.toJson());
    if (!mounted) return;
    setState(() => _config.applyPreset(${pascal}TaskConfig.fromJson(m)));
  }

  @override
  Widget build(BuildContext context) {
    final fromSetting = context.watch<GlobalState>().fromSetting;
    return Scaffold(
      appBar: AppBar(title: Text('$title 配置')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_config.difficultyScheduleSummary),
            Text('Block \${_config.totalBlocks} · 正式 \${_config.formalTrialCount} 试',
                style: const TextStyle(fontSize: 12)),
            const SizedBox(height: 8),
            const Text('TODO: 预设 Chip + 难度阶梯/Block（参考 stroop_game.dart / mot_game.dart）'),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: () async {
                  await GlobalState.getInstance().saveGameParams(_paramsKey, _config.toJson());
                  if (!context.mounted) return;
                  if (fromSetting) {
                    context.pop();
                  } else {
                    context.push('/${id}_tutorial_view', extra: _config);
                  }
                },
                child: Text(fromSetting ? '保存配置' : '下一步：说明'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// 说明
// =============================================================================

class ${pascal}TutorialView extends StatelessWidget {
  final ${pascal}TaskConfig config;
  const ${pascal}TutorialView({super.key, required this.config});

  Future<String> _deviceId() async {
    final p = await GlobalState.getInstance().loadGameParams('common_params_deviceId', {'deviceId': ''});
    return p['deviceId'] as String? ?? '';
  }

  Future<void> _start(BuildContext context) async {
    final deviceId = await _deviceId();
    if (deviceId.isEmpty) {
      EasyLoading.showToast('请添加设备');
      return;
    }
    if (!GlobalState.getInstance().isDeviceConnected(deviceId)) {
      EasyLoading.showToast('请连接设备');
      return;
    }
    if (!await RecordManager.instance.safeStartRecord()) {
      EasyLoading.showToast('录制启动失败');
      return;
    }
    if (context.mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => ${pascal}GameEngine(config: config)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('任务说明')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Text('TODO: 指导语'),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: () => _start(context),
                child: const Text('开始测评（Block 1 录制）'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// 游戏引擎（Block 外壳 + 试次 TODO）
// =============================================================================

class ${pascal}GameEngine extends StatefulWidget {
  final ${pascal}TaskConfig config;
  const ${pascal}GameEngine({super.key, required this.config});

  @override
  State<${pascal}GameEngine> createState() => _${pascal}GameEngineState();
}

class _${pascal}GameEngineState extends State<${pascal}GameEngine> {
  final _controller = ${pascal}BehaviorController();
  DateTime? _sessionStart;
  double _frameCompensationMs = 16.67;
  int _currentBlock = 1;
  int _trialInBlock = 0;
  bool _active = true;
  final List<${pascal}TrialData> _trials = [];

  @override
  void initState() {
    super.initState();
    _sessionStart = DateTime.now();
    _detectRefreshRate();
    ParadigmEegSessionTracker.instance.startSession(
      paradigmName: '$paradigmConst',
      sessionId: _sessionStart!.millisecondsSinceEpoch.toString(),
      totalBlocks: widget.config.totalBlocks,
      guineaPigId: GuineaPigCtl.instance.getCurrentGuineaPig().data?.id,
    );
    _runNextTrial();
  }

  void _detectRefreshRate() {
    final displays = WidgetsBinding.instance.platformDispatcher.displays;
    if (displays.isNotEmpty && displays.first.refreshRate > 0) {
      _frameCompensationMs = 1000.0 / displays.first.refreshRate;
    }
  }

  int _compensatedEpoch(DateTime t) => t.millisecondsSinceEpoch + _frameCompensationMs.round();

  Future<void> _runNextTrial() async {
    if (!_active || !mounted) return;
    final perBlock = widget.config.trialsPerBlock;
    if (_trialInBlock >= perBlock) {
      await _endBlock();
      return;
    }
    _trialInBlock++;

    // TODO: 试次状态机 + postFrameCallback 记 onset，构建 ${pascal}TrialData
    DateTime? stimulusOnset;
    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) {
      stimulusOnset = DateTime.now();
    });
    await Future.delayed(const Duration(milliseconds: 800));
    if (!_active || !mounted) return;

    _trials.add(${pascal}TrialData(
      trialIndex: _trials.length,
      blockIndex: _currentBlock,
      startTime: stimulusOnset != null ? _compensatedEpoch(stimulusOnset!) : DateTime.now().millisecondsSinceEpoch,
    ));
  }

  Future<void> _endBlock() async {
    await ParadigmEegSessionTracker.instance.recordBlockEndAndWriteManifest(
      blockIndex: _currentBlock,
    );
    await RecordManager.instance.safeStopRecord();

    if (_currentBlock >= widget.config.totalBlocks) {
      await _finishGame();
      return;
    }

    if (!mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('休息片刻'),
        content: Text('Block \$_currentBlock 已完成，准备 Block \${_currentBlock + 1}。'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('继续')),
        ],
      ),
    );

    _currentBlock++;
    _trialInBlock = 0;
    if (!mounted || !_active) return;
    final ok = await RecordManager.instance.safeStartRecord();
    if (!ok) EasyLoading.showToast('录制启动失败');
    await _runNextTrial();
  }

  Future<void> _finishGame() async {
    _active = false;
    final recordingPath = GlobalStates.instance.currentRecord?.storagePath;
    final report = _controller.buildReport(
      sessionId: _sessionStart!.millisecondsSinceEpoch.toString(),
      totalBlocks: widget.config.totalBlocks,
      trials: _trials,
    );
    ParadigmEegSessionTracker.instance.setBehavioralRecordId(report.recordId);
    final localId = await _controller.saveToLocal(report);
    final name = GuineaPigCtl.instance.getCurrentGuineaPig().data?.name;
    if (recordingPath != null && name != null) {
      await ParadigmEegSessionTracker.instance.writeSessionManifestTo(recordingPath);
      await _controller.saveToRecordingFolder(
        report,
        recordingPath,
        name,
        eegSessionMeta: ParadigmEegSessionTracker.instance.buildTrialsDataMetaExtension(),
      );
    }
    await _controller.uploadToCloud(
      localId,
      eegSessionMeta: ParadigmEegSessionTracker.instance.buildTrialsDataMetaExtension(),
    );
    ParadigmEegSessionTracker.instance.clear();
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('$title · Block \$_currentBlock')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('试次 \$_trialInBlock / \${widget.config.trialsPerBlock}'),
            const Text('TODO: 刺激呈现'),
            ElevatedButton(onPressed: _runNextTrial, child: const Text('下一试次（占位）')),
            TextButton(onPressed: _finishGame, child: const Text('提前结束')),
          ],
        ),
      ),
    );
  }
}
''';
}

String _controllerTemplate({required String id, required String pascal}) {
  final table = '${id}_behavioral_records';
  return '''
// GENERATED SKELETON — tool/new_paradigm.dart

import 'dart:convert';
import 'dart:io';

import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:path_provider/path_provider.dart';

class ${pascal}TrialData {
  final int trialIndex;
  final int blockIndex;
  final int startTime;

  ${pascal}TrialData({
    required this.trialIndex,
    required this.blockIndex,
    required this.startTime,
  });

  Map<String, dynamic> toJson() => {
        'trialIndex': trialIndex,
        'blockIndex': blockIndex,
        'startTime': startTime,
      };
}

class ${pascal}ReportData {
  final String recordId;
  final String? guineaPigId;
  final String? sessionId;
  final int startTime;
  final int endTime;
  final int totalTrials;
  final int totalBlocks;
  final List<${pascal}TrialData> trials;

  ${pascal}ReportData({
    required this.recordId,
    this.guineaPigId,
    this.sessionId,
    required this.startTime,
    required this.endTime,
    required this.totalTrials,
    required this.totalBlocks,
    required this.trials,
  });
}

class ${pascal}BehaviorController {
  static const _cloudTable = 't_behavioral_records';
  static const _localDir = '$table';

  ${pascal}ReportData buildReport({
    required String sessionId,
    required int totalBlocks,
    required List<${pascal}TrialData> trials,
  }) {
    final now = DateTime.now().millisecondsSinceEpoch;
    return ${pascal}ReportData(
      recordId: now.toString(),
      guineaPigId: GuineaPigCtl.instance.getCurrentGuineaPig().data?.id,
      sessionId: sessionId,
      startTime: trials.isNotEmpty ? trials.first.startTime : now,
      endTime: now,
      totalTrials: trials.length,
      totalBlocks: totalBlocks,
      trials: trials,
    );
  }

  Future<String> _dir() async {
    final d = Directory('\${(await getApplicationDocumentsDirectory()).path}/\$_localDir');
    if (!await d.exists()) await d.create(recursive: true);
    return d.path;
  }

  Future<String> saveToLocal(${pascal}ReportData report) async {
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    final path = '\${await _dir()}/\$id.json';
    final data = {
      'id': id,
      'record_id': report.recordId,
      'guinea_pig_id': report.guineaPigId,
      'session_id': report.sessionId,
      'start_time': report.startTime,
      'end_time': report.endTime,
      'total_trials': report.totalTrials,
      'total_blocks': report.totalBlocks,
      'trial_data': report.trials.map((t) => t.toJson()).toList(),
      'sync_status': 0,
      'cloud_table': _cloudTable,
    };
    await File(path).writeAsString(jsonEncode(data));
    return id;
  }

  Future<String?> saveToRecordingFolder(
    ${pascal}ReportData report,
    String recordingFolderPath,
    String patientName, {
    Map<String, dynamic>? eegSessionMeta,
  }) async {
    final safe = patientName.replaceAll(RegExp(r'[\\\\/:*?"<>|]'), '_');
    final path = '\$recordingFolderPath/${pascal}_\$safe.json';
    await File(path).writeAsString(jsonEncode({
      'paradigm': '${pascal.toUpperCase()}',
      'version': '1.0',
      'subject': patientName,
      'trials': report.trials.map((t) => t.toJson()).toList(),
      'meta': {
        'recordId': report.recordId,
        'sessionId': report.sessionId,
        if (eegSessionMeta != null) ...eegSessionMeta,
      },
    }));
    return path;
  }

  Future<bool> uploadToCloud(String localId, {Map<String, dynamic>? eegSessionMeta}) async {
    final file = File('\${await _dir()}/\$localId.json');
    if (!await file.exists()) return false;
    final local = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
    final trialsData = {
      'trials': local['trial_data'],
      'meta': {
        'totalTrials': local['total_trials'],
        'totalBlocks': local['total_blocks'],
        'recordId': local['record_id'],
        if (eegSessionMeta != null) ...eegSessionMeta,
      },
    };
    final res = await EPStudioCtl.instance.supabaseCtl.dbInsert(_cloudTable, {
      'subjectId': local['guinea_pig_id']?.toString() ?? '',
      'sessionId': local['session_id']?.toString() ?? '',
      'paradigmName': '${pascal.toUpperCase()}',
      'paradigmVersion': '1.0',
      'trialsData': trialsData,
    });
    if (res.result) {
      local['sync_status'] = 1;
      await file.writeAsString(jsonEncode(local));
    }
    return res.result;
  }
}
''';
}

String _trialReadmeTemplate({
  required String id,
  required String pascal,
  required String title,
  required String upper,
  required int totalBlocks,
  required int totalTrials,
}) {
  return '''
# $title ($upper) Trial 技术文档

> **状态**：脚手架生成模板，请补全后作为实现契约。  
> **流程**：docs/PARADIGM_BUILD_GUIDE.md

**代码**：`lib/Pages/${id}_game.dart`、`lib/Pages/${id}_task_config.dart`、`lib/Controller/${id}_behavior_controller.dart`

---

## 1. 任务定义

- TODO：刺激、反应规则、练习/正式
- **基础模板**：`buildFullSchedule()` = 练习 + 每 Block **重复**难度阶梯（BUILD_GUIDE §1.2）
- 占位：`totalBlocks=$totalBlocks`，`formalTrialCount` 由阶梯 × Block 推导

## 2. 试次状态机

```
TODO: 例如
[FIXATION] → [STIMULUS] → [ISI] → 下一试
```

## 3. 时间戳字段表（必填）

| 阶段 | JSON 字段 | 说明 |
|------|-----------|------|
| TODO | `startTime` / `stimulusOnset` | postFrameCallback + 帧补偿 |
| | | |

## 4. Block 与录制

- `ParadigmEegSessionTracker` + 每 Block `safeStop` / `safeStart`
- 见 PARADIGM_BUILD_GUIDE §3

## 5. 存储路径

- 本地：`Documents/${id}_behavioral_records/`
- 录制目录：`${pascal}_<姓名>.json`
- 对齐：JSON epoch ms + CSV `timestamp_ms`（见 EEG_TRIAL_ALIGNMENT_README.md）

''';
}
