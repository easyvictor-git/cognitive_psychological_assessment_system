// ignore_for_file: avoid_print
/// 认知范式脚手架：生成 Pages + Controller 骨架，并打印 router/main 待改片段。
///
/// 用法（项目根目录）：
///   dart run tool/new_paradigm.dart --id mot --title "多目标追踪 (MOT)"
///
/// 可选：
///   --params-key mot_params
///   --recording multi|single   （multi = 多 Block + ParadigmEegSessionTracker）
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
  final paramsKey = opts['paramsKey'] ?? '${id}_params';
  final multiBlock = opts['recording'] == 'multi';
  final routeConfig = '/${id}_configuration_view';
  final routeTutorial = '/${id}_tutorial_view';
  final routeSettings = '/$id';

  final root = Directory.current;
  final pagesPath = '${root.path}/lib/Pages/${id}_game.dart';
  final ctrlPath = '${root.path}/lib/Controller/${id}_behavior_controller.dart';

  File(pagesPath).writeAsStringSync(_pageTemplate(
    id: id,
    pascal: pascal,
    title: title,
    paramsKey: paramsKey,
    multiBlock: multiBlock,
  ));
  File(ctrlPath).writeAsStringSync(_controllerTemplate(
    id: id,
    pascal: pascal,
    paramsKey: paramsKey,
  ));

  print('');
  print('✅ 已生成:');
  print('   $pagesPath');
  print('   $ctrlPath');
  print('');
  print('📋 请手动完成（见 docs/PARADIGM_COPY_CHECKLIST.md）：');
  print('');
  _printRouterSnippet(id, pascal, routeSettings, routeConfig, routeTutorial);
  _printMainSnippet(title, routeConfig);
  _printImportSnippet(id, pascal);
  print('');
  print('📖 文档：复制 docs/SST_TRIAL_README.md → docs/${id.toUpperCase()}_TRIAL_README.md 并修改');
}

Map<String, String>? _parseArgs(List<String> args) {
  String? id, title, paramsKey, recording;
  for (var i = 0; i < args.length; i++) {
    switch (args[i]) {
      case '--id':
        id = args[++i];
      case '--title':
        title = args[++i];
      case '--params-key':
        paramsKey = args[++i];
      case '--recording':
        recording = args[++i];
    }
  }
  if (id == null || title == null) return null;
  if (!RegExp(r'^[a-z][a-z0-9_]*$').hasMatch(id)) {
    print('错误: --id 须为小写 snake_case，如 mot');
    exit(1);
  }
  return {
    'id': id,
    'title': title,
    if (paramsKey != null) 'paramsKey': paramsKey,
    'recording': recording ?? 'single',
  };
}

void _printUsage() {
  print('用法: dart run tool/new_paradigm.dart --id <snake_id> --title "<中文名>"');
  print('  --params-key mot_params   SharedPreferences key（默认 <id>_params）');
  print('  --recording single|multi  默认 single（单次录制）；multi 含 Block 清单占位');
}

String _pascalCase(String snake) {
  return snake.split('_').map((s) {
    if (s.isEmpty) return '';
    return s[0].toUpperCase() + s.substring(1);
  }).join();
}

void _printImportSnippet(String id, String pascal) {
  print('--- lib/Routers/router.dart 顶部 import ---');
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
  print('--- lib/main.dart taskItems 增加 ---');
  print('''
  {'title': '$title', 'route': '$routeConfig', 'sub': '…', 'time': 5, 'icon': Icons.psychology, 'color': Colors.blue},
''');
}

String _pageTemplate({
  required String id,
  required String pascal,
  required String title,
  required String paramsKey,
  required bool multiBlock,
}) {
  final paradigmConst = pascal.toUpperCase();
  return '''
// GENERATED SKELETON — 由 tool/new_paradigm.dart 生成，请按 SST/FearImage 补全游戏逻辑。
// 范式: $title ($id)

import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../Common/Utils/paradigm_eeg_session_tracker.dart';
import '../Common/Utils/record_manager.dart';
import '../Controller/${id}_behavior_controller.dart';
import '../States/global_state.dart';

class ${pascal}TaskConfig {
  int maxTrials;
  int totalBlocks;
  ${pascal}TaskConfig({this.maxTrials = 40, this.totalBlocks = 1});
  Map<String, dynamic> toJson() => {'maxTrials': maxTrials, 'totalBlocks': totalBlocks};
  factory ${pascal}TaskConfig.fromJson(Map<String, dynamic> j) => ${pascal}TaskConfig(
    maxTrials: j['maxTrials'] as int? ?? 40,
    totalBlocks: j['totalBlocks'] as int? ?? 1,
  );
}

class ${pascal}Page extends StatefulWidget {
  const ${pascal}Page({super.key});
  @override
  State<${pascal}Page> createState() => _${pascal}PageState();
}

class _${pascal}PageState extends State<${pascal}Page> {
  late ${pascal}TaskConfig _config;
  @override
  void initState() {
    super.initState();
    _config = ${pascal}TaskConfig();
    _loadParams();
  }
  Future<void> _loadParams() async {
    final gs = GlobalState.getInstance();
    final m = await gs.loadGameParams('$paramsKey', _config.toJson());
    if (mounted) setState(() => _config = ${pascal}TaskConfig.fromJson(m));
  }
  @override
  Widget build(BuildContext context) {
    final fromSetting = GlobalState.getInstance().fromSetting;
    return Scaffold(
      appBar: AppBar(title: Text('$title 配置')),
      body: Center(
        child: ElevatedButton(
          onPressed: () async {
            await GlobalState.getInstance().saveGameParams('$paramsKey', _config.toJson());
            if (!context.mounted) return;
            if (fromSetting) {
              context.pop();
            } else {
              context.push('/${id}_tutorial_view', extra: _config);
            }
          },
          child: Text(fromSetting ? '保存' : '下一步'),
        ),
      ),
    );
  }
}

class ${pascal}TutorialView extends StatelessWidget {
  final ${pascal}TaskConfig config;
  const ${pascal}TutorialView({super.key, required this.config});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('说明')),
      body: Center(
        child: ElevatedButton(
          onPressed: () {
            Navigator.push(context, MaterialPageRoute(
              builder: (_) => ${pascal}GameEngine(config: config),
            ));
          },
          child: const Text('开始'),
        ),
      ),
    );
  }
}

class ${pascal}GameEngine extends StatefulWidget {
  final ${pascal}TaskConfig config;
  const ${pascal}GameEngine({super.key, required this.config});
  @override
  State<${pascal}GameEngine> createState() => _${pascal}GameEngineState();
}

class _${pascal}GameEngineState extends State<${pascal}GameEngine> {
  final _controller = ${pascal}BehaviorController();
  DateTime? _gameStart;
  double _frameCompensationMs = 16.67;
  int _currentBlock = 1;

  @override
  void initState() {
    super.initState();
    _gameStart = DateTime.now();
    _detectRefreshRate();
    ParadigmEegSessionTracker.instance.startSession(
      paradigmName: '$paradigmConst',
      sessionId: _gameStart!.millisecondsSinceEpoch.toString(),
      totalBlocks: widget.config.totalBlocks,
      guineaPigId: GuineaPigCtl.instance.getCurrentGuineaPig().data?.id,
    );
    _startRecording();
  }

  void _detectRefreshRate() {
    final displays = WidgetsBinding.instance.platformDispatcher.displays;
    if (displays.isNotEmpty && displays.first.refreshRate > 0) {
      _frameCompensationMs = 1000.0 / displays.first.refreshRate;
    }
  }

  Future<void> _startRecording() async {
    final ok = await RecordManager.instance.safeStartRecord();
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('录制启动失败')),
      );
    }
  }

  ${multiBlock ? '''
  Future<void> _endBlockAndRest() async {
    await ParadigmEegSessionTracker.instance.recordBlockEndAndWriteManifest(
      blockIndex: _currentBlock,
    );
    await RecordManager.instance.safeStopRecord();
    if (!mounted) return;
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Block 完成'),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('继续'))],
      ),
    );
    _currentBlock++;
    await _startRecording();
  }
  ''' : ''}

  Future<void> _finishGame() async {
    ${multiBlock ? '''
    await ParadigmEegSessionTracker.instance.recordBlockEndAndWriteManifest(
      blockIndex: widget.config.totalBlocks,
    );
    ''' : ''}
    final recordingPath = GlobalStates.instance.currentRecord?.storagePath;
    await RecordManager.instance.safeStopRecord();

    // TODO: 构建 trials + ReportData，调用 _controller.saveToLocal / uploadToCloud
    final report = _controller.buildPlaceholderReport(
      sessionId: _gameStart!.millisecondsSinceEpoch.toString(),
      totalBlocks: widget.config.totalBlocks,
    );
    ParadigmEegSessionTracker.instance.setBehavioralRecordId(report.recordId);
    final localId = await _controller.saveToLocal(report);
    final name = GuineaPigCtl.instance.getCurrentGuineaPig().data?.name;
    if (recordingPath != null && name != null) {
      await ParadigmEegSessionTracker.instance.writeSessionManifestTo(recordingPath);
      await _controller.saveToRecordingFolder(
        report, recordingPath, name,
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
      appBar: AppBar(title: Text('$title')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('TODO: 实现试次循环与 postFrameCallback 时间戳'),
            ElevatedButton(onPressed: _finishGame, child: const Text('结束（占位）')),
          ],
        ),
      ),
    );
  }
}
''';
}

String _controllerTemplate({
  required String id,
  required String pascal,
  required String paramsKey,
}) {
  final table = '${id}_behavioral_records';
  return '''
// GENERATED SKELETON — 由 tool/new_paradigm.dart 生成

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

  ${pascal}ReportData buildPlaceholderReport({
    required String sessionId,
    required int totalBlocks,
  }) {
    final now = DateTime.now().millisecondsSinceEpoch;
    return ${pascal}ReportData(
      recordId: now.toString(),
      sessionId: sessionId,
      startTime: now,
      endTime: now,
      totalTrials: 0,
      totalBlocks: totalBlocks,
      trials: const [],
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
