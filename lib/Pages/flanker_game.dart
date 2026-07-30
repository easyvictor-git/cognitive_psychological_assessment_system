import 'dart:async';

import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../Colors/app_style.dart';
import '../Common/Utils/paradigm_eeg_session_tracker.dart';
import '../Common/Utils/paradigm_tutorial_copy.dart';
import '../Common/Utils/paradigm_tutorial_start.dart';
import '../Common/Utils/record_manager.dart';
import '../Widget/paradigm_stimulus_stage.dart';
import '../Widget/paradigm_participant_report.dart';
import '../Common/Utils/paradigm_report_builders.dart';
import '../Widget/paradigm_tutorial_page.dart';
import '../Common/Algorithms/paradigm_display_eeg.dart';
import '../Controller/flanker_behavior_controller.dart';
import '../States/global_state.dart';
import 'flanker_combined_rpt.dart';
import 'flanker_task_config.dart';

export 'flanker_task_config.dart'
    show
        FlankerTaskConfig,
        FlankerPresets,
        FlankerDirection,
        FlankerDifficultyScheduleMode;

// =============================================================================
// 入口 / 配置
// =============================================================================

class FlankerPage extends StatelessWidget {
  const FlankerPage({super.key});

  @override
  Widget build(BuildContext context) => const FlankerConfigView();
}

class FlankerConfigView extends StatefulWidget {
  const FlankerConfigView({super.key});

  @override
  State<FlankerConfigView> createState() => _FlankerConfigViewState();
}

class _FlankerConfigViewState extends State<FlankerConfigView> {
  static const _paramsKey = 'flanker_params';
  final FlankerTaskConfig _config = FlankerTaskConfig();
  late TextEditingController _customSoaCtrl;

  @override
  void initState() {
    super.initState();
    _customSoaCtrl = TextEditingController(text: _config.customSoaLevels.join(','));
    _loadParams();
  }

  @override
  void dispose() {
    _customSoaCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadParams() async {
    final m = await GlobalState.getInstance().loadGameParams(_paramsKey, _config.toJson());
    if (!mounted) return;
    setState(() {
      _config.applyPreset(FlankerTaskConfig.fromJson(m));
      _customSoaCtrl.text = _config.customSoaLevels.join(',');
    });
  }

  void _applyPreset(FlankerTaskConfig preset) {
    setState(() {
      _config.applyPreset(preset);
      _customSoaCtrl.text = _config.customSoaLevels.join(',');
    });
  }

  void _parseCustomSoa(String text) {
    final parts = text.split(RegExp(r'[,，\s]+')).where((s) => s.isNotEmpty);
    final list = parts.map((s) => int.tryParse(s.trim())).whereType<int>().toList();
    if (list.isEmpty) return;
    setState(() {
      _config.customSoaLevels = list;
      _config.presetLabel = '';
    });
  }

  double _estimatedMinutes() {
    final levels = _config.resolveDifficultyLevels();
    final avgSoa = levels.isEmpty ? 200.0 : levels.reduce((a, b) => a + b) / levels.length;
    final perTrial = avgSoa + _config.responseWindowMs + _config.isiDurationMs;
    return _config.totalTrialCount * perTrial / 60000.0;
  }

  @override
  Widget build(BuildContext context) {
    final fromSetting = context.watch<GlobalState>().fromSetting;

    return Scaffold(
      appBar: AppBar(title: const Text('Flanker 箭头冲突')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _summaryCard(),
            const SizedBox(height: 16),
            const Text('推荐预设', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: FlankerPresets.all().map((p) {
                return FilterChip(
                  label: Text(p.presetLabel),
                  selected: _config.presetLabel == p.presetLabel,
                  onSelected: (_) => _applyPreset(p),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            ExpansionTile(
              title: const Text('难度阶梯与 Block', style: TextStyle(fontWeight: FontWeight.bold)),
              initiallyExpanded: true,
              children: [
                _dropdown<FlankerDifficultyScheduleMode>(
                  '安排模式',
                  _config.difficultyScheduleMode,
                  FlankerDifficultyScheduleMode.values,
                  (m) => m == FlankerDifficultyScheduleMode.gradient
                      ? '梯度（SOA 递减）'
                      : m == FlankerDifficultyScheduleMode.single
                          ? '固定 SOA'
                          : '自定义列表',
                  (v) => setState(() {
                    _config.difficultyScheduleMode = v;
                    _config.presetLabel = '';
                  }),
                ),
                if (_config.difficultyScheduleMode == FlankerDifficultyScheduleMode.gradient) ...[
                  _intSlider('最长 SOA (ms)', _config.minSoaMs, 200, 800, (v) {
                    setState(() {
                      _config.minSoaMs = (v ~/ 50) * 50;
                      _config.presetLabel = '';
                    });
                  }),
                  _intSlider('最短 SOA (ms)', _config.maxSoaMs, 100, 600, (v) {
                    setState(() {
                      _config.maxSoaMs = (v ~/ 50) * 50;
                      _config.presetLabel = '';
                    });
                  }),
                  _intSlider('SOA 步长 (ms)', _config.soaStep, 50, 200, (v) {
                    setState(() {
                      _config.soaStep = (v ~/ 50) * 50;
                      _config.presetLabel = '';
                    });
                  }),
                  _intSlider('每个 SOA 试次数', _config.trialsPerDifficultyLevel, 8, 48, (v) {
                    setState(() {
                      _config.trialsPerDifficultyLevel = v;
                      _config.presetLabel = '';
                    });
                  }),
                ],
                if (_config.difficultyScheduleMode == FlankerDifficultyScheduleMode.single) ...[
                  _intSlider('固定 SOA (ms)', _config.singleSoaMs, 100, 800, (v) {
                    setState(() {
                      _config.singleSoaMs = (v ~/ 50) * 50;
                      _config.presetLabel = '';
                    });
                  }),
                  _intSlider('每 Block 试次数', _config.singleTrialCountPerBlock, 12, 120, (v) {
                    setState(() {
                      _config.singleTrialCountPerBlock = v;
                      _config.presetLabel = '';
                    });
                  }),
                ],
                if (_config.difficultyScheduleMode == FlankerDifficultyScheduleMode.customList) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    child: TextField(
                      controller: _customSoaCtrl,
                      decoration: const InputDecoration(
                        labelText: '自定义 SOA 列表（逗号分隔，如 400,300,200）',
                        border: OutlineInputBorder(),
                      ),
                      onSubmitted: _parseCustomSoa,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(left: 16, right: 16, bottom: 8),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: () => _parseCustomSoa(_customSoaCtrl.text),
                        child: const Text('应用自定义列表'),
                      ),
                    ),
                  ),
                  _intSlider('每个 SOA 试次数', _config.trialsPerDifficultyLevel, 8, 48, (v) {
                    setState(() {
                      _config.trialsPerDifficultyLevel = v;
                      _config.presetLabel = '';
                    });
                  }),
                ],
                _intSlider('正式 Block 数', _config.totalBlocks, 1, 4, (v) {
                  setState(() {
                    _config.totalBlocks = v;
                    _config.presetLabel = '';
                  });
                }),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Text(
                    '每个 Block 重复一整条 SOA 阶梯 · 单 Block ${_config.trialsPerBlockLadder} 试'
                    ' · 正式合计 ${_config.formalTrialCount} 试',
                    style: const TextStyle(fontSize: 12, color: AppStyle.textSub),
                  ),
                ),
              ],
            ),
            ExpansionTile(
              title: const Text('练习与反馈', style: TextStyle(fontWeight: FontWeight.bold)),
              children: [
                SwitchListTile(
                  title: const Text('启用练习'),
                  value: _config.enablePractice,
                  onChanged: (v) => setState(() {
                    _config.enablePractice = v;
                    _config.presetLabel = '';
                  }),
                ),
                if (_config.enablePractice) ...[
                  _intSlider('练习 SOA (ms)', _config.practiceSoaMs, 100, 600, (v) {
                    setState(() {
                      _config.practiceSoaMs = (v ~/ 50) * 50;
                      _config.presetLabel = '';
                    });
                  }),
                  _intSlider('练习试次数', _config.practiceTrials, 4, 24, (v) {
                    setState(() {
                      _config.practiceTrials = v;
                      _config.presetLabel = '';
                    });
                  }),
                ],
                SwitchListTile(
                  title: const Text('练习显示反馈'),
                  value: _config.practiceShowFeedback,
                  onChanged: (v) => setState(() => _config.practiceShowFeedback = v),
                ),
                SwitchListTile(
                  title: const Text('正式试次显示反馈'),
                  value: _config.formalShowFeedback,
                  onChanged: (v) => setState(() => _config.formalShowFeedback = v),
                ),
              ],
            ),
            ExpansionTile(
              title: const Text('刺激与反应', style: TextStyle(fontWeight: FontWeight.bold)),
              children: [
                _slider('不一致比例', _config.incongruentRatio, 0.3, 0.7, 8, (v) {
                  setState(() {
                    _config.incongruentRatio = double.parse(v.toStringAsFixed(2));
                    _config.presetLabel = '';
                  });
                }),
                _intSlider('反应窗 (ms)', _config.responseWindowMs, 800, 2500, (v) {
                  setState(() {
                    _config.responseWindowMs = (v ~/ 100) * 100;
                    _config.presetLabel = '';
                  });
                }),
                _intSlider('ISI (ms)', _config.isiDurationMs, 300, 2000, (v) {
                  setState(() => _config.isiDurationMs = (v ~/ 100) * 100);
                }),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Text(
                    '每试次：注视 SOA → 五箭头刺激（保持至反应或超时）→ ISI',
                    style: const TextStyle(fontSize: 12, color: AppStyle.textSub),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: () {
                  GlobalState.getInstance().saveGameParams(_paramsKey, _config.toJson());
                  if (fromSetting) {
                    context.pop();
                  } else {
                    context.push('/flanker_tutorial_view', extra: _config);
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppStyle.primaryBlue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: Text(fromSetting ? '保存配置' : '下一步：说明'),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _summaryCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppStyle.cardDecoration,
      width: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _config.presetLabel.isEmpty ? '自定义配置' : '预设：${_config.presetLabel}',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),
          const SizedBox(height: 8),
          Text(_config.scheduleSummary, style: const TextStyle(color: AppStyle.textSub)),
          Text(
            '≈ ${_estimatedMinutes().toStringAsFixed(1)} 分钟',
            style: const TextStyle(color: AppStyle.textSub, height: 1.4),
          ),
        ],
      ),
    );
  }

  Widget _intSlider(String label, int value, int min, int max, ValueChanged<int> onChanged) {
    return _slider(label, value.toDouble(), min.toDouble(), max.toDouble(), max - min, (v) {
      onChanged(v.round());
    });
  }

  Widget _dropdown<T>(
    String label,
    T value,
    List<T> items,
    String Function(T) labelOf,
    ValueChanged<T> onChanged,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: DropdownButtonFormField<T>(
        value: value,
        decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
        items: items.map((e) => DropdownMenuItem(value: e, child: Text(labelOf(e)))).toList(),
        onChanged: (v) {
          if (v != null) onChanged(v);
        },
      ),
    );
  }

  Widget _slider(
    String label,
    double value,
    double min,
    double max,
    int divisions,
    ValueChanged<double> onChanged,
  ) {
    final divs = divisions > 0 ? divisions : 1;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$label：${value.toStringAsFixed(value == value.roundToDouble() ? 0 : 2)}',
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          ),
          Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            divisions: divs,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// 说明
// =============================================================================

class FlankerTutorialView extends StatelessWidget {
  final FlankerTaskConfig config;

  const FlankerTutorialView({super.key, required this.config});

  Future<void> _start(BuildContext context) async {
    await startParadigmFromTutorial(context, gamePage: FlankerGameEngine(config: config));
  }

  @override
  Widget build(BuildContext context) {
    return ParadigmTutorialPage(
      title: '只看中间箭头',
      subtitle: '一排五个箭头，两侧可能是干扰，只判断正中间那个的方向。',
      steps: [
        '先出现「+」，请盯住中央。',
        '随后出现五个箭头，例如 <<<<< 或 >><>>。',
        '按下方【左】或【右】按钮，表示中间箭头的方向。',
        '中间向左 → 按左；中间向右 → 按右。两侧箭头不用管。',
        ParadigmTutorialCopy.respondWithin(config.responseWindowMs),
        ParadigmTutorialCopy.practiceThenFormal(
          enablePractice: config.enablePractice,
          practiceCount: config.practiceTrials,
          formalCount: config.formalTrialCount,
        ),
      ],
      tip: '两侧箭头故意迷惑你，坚持只看正中间。',
      onStart: _start,
    );
  }
}

// =============================================================================
// 游戏引擎
// =============================================================================

enum _FlankerPhase { fixation, stimulus, iti, blockRest }

class FlankerGameEngine extends StatefulWidget {
  final FlankerTaskConfig config;

  const FlankerGameEngine({super.key, required this.config});

  @override
  State<FlankerGameEngine> createState() => _FlankerGameEngineState();
}

class _FlankerGameEngineState extends State<FlankerGameEngine> {
  late final List<FlankerTrialSpec> _schedule;
  int _scheduleIndex = 0;
  bool _isRunning = true;
  _FlankerPhase _phase = _FlankerPhase.fixation;

  FlankerTrialSpec? _currentSpec;
  DateTime? _sessionStart;
  DateTime? _fixationOnset;
  DateTime? _stimulusOnset;
  DateTime? _responseOnset;
  Timer? _phaseTimer;

  double _frameCompensationMs = 16.67;
  int _lastRecordedFormalBlock = 0;

  final List<FlankerTrialData> _completed = [];
  final FlankerBehaviorController _controller = FlankerBehaviorController();
  Map<String, dynamic> _sessionMeta = {};

  @override
  void initState() {
    super.initState();
    _sessionStart = DateTime.now();
    _schedule = widget.config.buildFullSchedule();
    _detectRefreshRate();

    final guineaPigId = GuineaPigCtl.instance.getCurrentGuineaPig().data?.id;
    ParadigmEegSessionTracker.instance.startSession(
      paradigmName: 'FLANKER',
      sessionId: _sessionStart!.millisecondsSinceEpoch.toString(),
      totalBlocks: widget.config.totalBlocks,
      guineaPigId: guineaPigId,
    );

    _sessionMeta = {
      'paradigmName': 'FLANKER',
      'paradigmVersion': '1.0',
      'presetLabel': widget.config.presetLabel,
      'scheduleSummary': widget.config.scheduleSummary,
      'difficultyScheduleSummary': widget.config.difficultyScheduleSummary,
      'difficultyScheduleMode': widget.config.difficultyScheduleMode.name,
      'difficultyLevels': widget.config.resolveDifficultyLevels(),
      'formalTrialCount': widget.config.formalTrialCount,
      'trialsPerBlockLadder': widget.config.trialsPerBlockLadder,
      'totalBlocks': widget.config.totalBlocks,
      'incongruentRatio': widget.config.incongruentRatio,
      'isiDurationMs': widget.config.isiDurationMs,
      'responseWindowMs': widget.config.responseWindowMs,
      'displayRefreshRateHz': 1000.0 / _frameCompensationMs,
      'frameCompensationMs': _frameCompensationMs,
      'eegChannelCount': 5,
    };

    WidgetsBinding.instance.addPostFrameCallback((_) => _beginTrial());
  }

  @override
  void dispose() {
    _isRunning = false;
    _phaseTimer?.cancel();
    super.dispose();
  }

  void _detectRefreshRate() {
    try {
      final displays = WidgetsBinding.instance.platformDispatcher.displays;
      if (displays.isNotEmpty && displays.first.refreshRate > 0) {
        _frameCompensationMs = 1000.0 / displays.first.refreshRate;
      }
    } catch (_) {}
  }

  int _compensatedEpoch(DateTime? t) {
    if (t == null) return DateTime.now().millisecondsSinceEpoch;
    return t.millisecondsSinceEpoch + _frameCompensationMs.round();
  }

  String _dirStr(FlankerDirection d) => d == FlankerDirection.left ? 'left' : 'right';

  bool get _canRespond => _phase == _FlankerPhase.stimulus;

  Future<void> _beginTrial() async {
    if (!_isRunning || !mounted) return;

    if (_scheduleIndex >= _schedule.length) {
      await _finishGame('完成所有试次');
      return;
    }

    final spec = _schedule[_scheduleIndex];
    if (_scheduleIndex > 0) {
      final prev = _schedule[_scheduleIndex - 1];
      if (!prev.isPractice && !spec.isPractice && spec.blockIndex > prev.blockIndex) {
        await _onFormalBlockBoundary(prev.blockIndex);
      }
    }

    _currentSpec = spec;
    _fixationOnset = null;
    _stimulusOnset = null;
    _responseOnset = null;
    _enterFixation(spec.soaMs);
  }

  void _enterFixation(int soaMs) {
    _phaseTimer?.cancel();
    setState(() => _phase = _FlankerPhase.fixation);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _fixationOnset = DateTime.now();
    });
    _phaseTimer = Timer(Duration(milliseconds: soaMs), _enterStimulus);
  }

  void _enterStimulus() {
    _phaseTimer?.cancel();
    setState(() => _phase = _FlankerPhase.stimulus);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _stimulusOnset = DateTime.now();
    });
    _phaseTimer = Timer(Duration(milliseconds: widget.config.responseWindowMs), () {
      _finalizeTrial(response: null, fromTimeout: true);
    });
  }

  void _onDirectionResponse(FlankerDirection direction) {
    if (!_isRunning || !_canRespond) return;
    _responseOnset = DateTime.now();
    _phaseTimer?.cancel();
    _finalizeTrial(response: direction, fromTimeout: false);
  }

  void _finalizeTrial({required FlankerDirection? response, required bool fromTimeout}) {
    final spec = _currentSpec!;
    final isMiss = fromTimeout || response == null;
    final isCorrect = !isMiss && response == spec.centerDirection;
    final trialEnd = DateTime.now();

    int? rt;
    if (!isMiss && _stimulusOnset != null && _responseOnset != null) {
      final raw = _responseOnset!.millisecondsSinceEpoch - _stimulusOnset!.millisecondsSinceEpoch;
      rt = (raw - _frameCompensationMs.round()).clamp(0, 999999);
    }

    _completed.add(FlankerTrialData(
      trialIndex: _completed.length,
      blockIndex: spec.blockIndex,
      isPractice: spec.isPractice,
      soaMs: spec.soaMs,
      condition: spec.condition,
      centerDirection: _dirStr(spec.centerDirection),
      arrowPattern: spec.arrowPattern,
      responseDirection: response != null ? _dirStr(response) : null,
      isCorrect: isCorrect,
      isMiss: isMiss,
      fixationOnset: _compensatedEpoch(_fixationOnset),
      stimulusOnset: _compensatedEpoch(_stimulusOnset),
      responseOnset: _responseOnset?.millisecondsSinceEpoch,
      trialEnd: _compensatedEpoch(trialEnd),
      rt: rt,
      trialSeed: spec.trialSeed,
    ));

    final showFb = spec.isPractice ? widget.config.practiceShowFeedback : widget.config.formalShowFeedback;
    if (showFb) {
      if (isMiss) {
        EasyLoading.showToast('超时');
      } else {
        EasyLoading.showToast(isCorrect ? '正确' : '错误');
      }
    }

    if (!spec.isPractice && spec.blockIndex > _lastRecordedFormalBlock) {
      _lastRecordedFormalBlock = spec.blockIndex;
    }

    _scheduleIndex++;
    _enterIti();
  }

  void _enterIti() {
    setState(() => _phase = _FlankerPhase.iti);
    _phaseTimer?.cancel();
    _phaseTimer = Timer(Duration(milliseconds: widget.config.isiDurationMs), () {
      if (_isRunning) _beginTrial();
    });
  }

  Future<void> _onFormalBlockBoundary(int completedBlockIndex) async {
    if (!mounted) return;
    setState(() => _phase = _FlankerPhase.blockRest);

    await ParadigmEegSessionTracker.instance.recordBlockEndAndWriteManifest(
      blockIndex: completedBlockIndex,
    );
    await RecordManager.instance.safeStopRecord();

    if (!mounted || !_isRunning) return;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('休息片刻'),
        content: Text('Block $completedBlockIndex 已完成，准备进入 Block ${completedBlockIndex + 1}。'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('继续')),
        ],
      ),
    );

    if (!mounted || !_isRunning) return;
    final ok = await RecordManager.instance.safeStartRecord();
    if (!ok) EasyLoading.showToast('录制启动失败');
  }

  Future<void> _finishGame(String reason) async {
    if (!_isRunning) return;
    _isRunning = false;
    _phaseTimer?.cancel();

    final lastFormalBlock = widget.config.totalBlocks.clamp(1, 20);
    if (_lastRecordedFormalBlock > 0) {
      await ParadigmEegSessionTracker.instance.recordBlockEndAndWriteManifest(
        blockIndex: _lastRecordedFormalBlock,
      );
    } else if (lastFormalBlock == 1 && _completed.any((t) => !t.isPractice)) {
      await ParadigmEegSessionTracker.instance.recordBlockEndAndWriteManifest(blockIndex: 1);
    }

    final recordingPath = GlobalStates.instance.currentRecord?.storagePath;
    await RecordManager.instance.safeStopRecord();
    await Future.delayed(const Duration(milliseconds: 500));

    final report = _buildReport();
    final eegBlocks = ParadigmEegSessionTracker.instance.blocks
        .map((block) => Map<String, dynamic>.from(block))
        .toList();
    final patientName = GuineaPigCtl.instance.getCurrentGuineaPig().data?.name;
    final patientId = report.guineaPigId;
    final eegMeta = ParadigmEegSessionTracker.instance.buildTrialsDataMetaExtension();

    if (patientId != null && patientId.isNotEmpty) {
      ParadigmEegSessionTracker.instance.setBehavioralRecordId(report.recordId);
      final localId = await _controller.saveToLocal(report);
      if (recordingPath != null && patientName != null) {
        await ParadigmEegSessionTracker.instance.writeSessionManifestTo(recordingPath);
        await _controller.saveToRecordingFolder(
          report,
          recordingPath,
          patientName,
          eegSessionMeta: eegMeta,
        );
      }
      await _controller.uploadToCloud(localId, eegSessionMeta: eegMeta);
    }

    ParadigmDisplayEegResult? eegResult;
    String? eegProcessingError;
    try {
      final eegInput = await ParadigmEegCsvLoader.load(
        blocks: eegBlocks,
        trials: flankerTrialsToOnsets(report.trials),
        recordingPath: recordingPath,
        paradigmLabel: 'Flanker',
      );
      eegResult = await ParadigmDisplayEegProcessor.processForReport(
        eegInput.eeg,
        eegInput.epochs,
        ParadigmDisplayEegProfile.flanker,
      );
    } catch (error) {
      eegProcessingError = error.toString();
    }

    ParadigmEegSessionTracker.instance.clear();

    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => FlankerCombinedReportView(
            report: report,
            eegResult: eegResult,
            eegProcessingError: eegProcessingError,
            endReason: reason,
          ),
        ),
      );
    }
  }

  FlankerReportData _buildReport() {
    final startMs = _sessionStart!.millisecondsSinceEpoch;
    final trials = List<FlankerTrialData>.from(_completed);
    return FlankerReportData(
      recordId: DateTime.now().millisecondsSinceEpoch.toString(),
      guineaPigId: GuineaPigCtl.instance.getCurrentGuineaPig().data?.id,
      sessionId: startMs.toString(),
      startTime: startMs,
      endTime: DateTime.now().millisecondsSinceEpoch,
      totalTrials: trials.length,
      formalTrials: trials.where((t) => !t.isPractice).length,
      practiceTrials: trials.where((t) => t.isPractice).length,
      sessionMeta: Map<String, dynamic>.from(_sessionMeta),
      trials: trials,
      summaryByCondition: FlankerBehaviorController.computeSummaryByCondition(trials),
      interferenceRtMs: FlankerBehaviorController.computeInterferenceRt(trials),
    );
  }

  Widget _buildArrowStimulus(String pattern) {
    final chars = pattern.split('');
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(chars.length, (i) {
        final isCenter = i == 2;
        return Padding(
          padding: EdgeInsets.symmetric(horizontal: isCenter ? 6 : 2),
          child: Text(
            chars[i],
            style: TextStyle(
              fontSize: isCenter ? 96 : 64,
              fontWeight: isCenter ? FontWeight.w900 : FontWeight.w600,
              color: isCenter ? const Color(0xFF1565C0) : Colors.black54,
              fontFamily: 'monospace',
              height: 1,
            ),
          ),
        );
      }),
    );
  }

  Widget _buildDirectionButton({
    required FlankerDirection direction,
    required IconData icon,
    required String label,
  }) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Material(
          color: direction == FlankerDirection.left ? const Color(0xFF1976D2) : const Color(0xFF388E3C),
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            onTap: () => _onDirectionResponse(direction),
            borderRadius: BorderRadius.circular(14),
            child: Container(
              height: 80,
              alignment: Alignment.center,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, color: Colors.white, size: 28),
                  const SizedBox(width: 8),
                  Text(
                    label,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final spec = _currentSpec;
    const bg = Colors.white;
    const fg = Colors.black87;
    const fixationColor = Colors.black54;

    if (_phase == _FlankerPhase.blockRest) {
      return const Scaffold(
        backgroundColor: bg,
        body: Center(child: Text('Block 休息…', style: TextStyle(fontSize: 20, color: fg))),
      );
    }

    final progress = '${_completed.length}/${_schedule.length}';
    final blockLabel = spec == null
        ? 'Flanker'
        : spec.isPractice
            ? '练习 · SOA ${spec.soaMs}ms · $progress'
            : 'Block ${spec.blockIndex} · SOA ${spec.soaMs}ms · $progress';

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: bg,
        appBar: AppBar(
          title: Text(blockLabel, style: const TextStyle(fontSize: 14)),
          leading: IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => _finishGame('用户退出'),
          ),
        ),
        body: ParadigmCenteredStimulusStage(
          stimulus: _phase == _FlankerPhase.fixation || _phase == _FlankerPhase.iti
              ? const Text(
                  '+',
                  style: TextStyle(
                    color: fixationColor,
                    fontSize: 56,
                    fontWeight: FontWeight.w300,
                    height: 1,
                  ),
                )
              : _phase == _FlankerPhase.stimulus && spec != null
                  ? _buildArrowStimulus(spec.arrowPattern)
                  : const SizedBox.shrink(),
          bottomChrome: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                  child: IgnorePointer(
                    ignoring: !_canRespond,
                    child: Opacity(
                      opacity: _canRespond ? 1 : 0,
                      child: Row(
                        children: [
                          _buildDirectionButton(
                            direction: FlankerDirection.left,
                            icon: Icons.arrow_back,
                            label: '左',
                          ),
                          _buildDirectionButton(
                            direction: FlankerDirection.right,
                            icon: Icons.arrow_forward,
                            label: '右',
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}

// =============================================================================
// 简要报告
// =============================================================================

class FlankerReportView extends StatelessWidget {
  final FlankerReportData report;
  final String endReason;

  const FlankerReportView({super.key, required this.report, required this.endReason});

  @override
  Widget build(BuildContext context) {
    final interference = report.interferenceRtMs;
    return ParadigmParticipantReportPage(
      taskTitle: 'Flanker 侧抑制',
      domainLine: '考察选择性注意与干扰抑制，与 Stroop 同属冲突加工经典范式',
      endReason: endReason,
      accentStart: const Color(0xFFEA580C),
      accentEnd: const Color(0xFFC2410C),
      heroLabel: interference != null ? '侧抑制效应（RT）' : null,
      heroValue: interference != null ? '${interference.toStringAsFixed(0)} ms' : null,
      heroHint: interference != null ? '不一致相对一致条件的反应时差' : null,
      summaryMetrics: [
        ParadigmReportMetric(
          label: '完成试次',
          value: '${report.totalTrials}',
          hint: '正式 ${report.formalTrials} · 练习 ${report.practiceTrials}',
          icon: Icons.compare_arrows,
        ),
      ],
      sections: [
        buildConditionSummarySection(
          title: '一致 / 不一致箭头',
          rows: report.summaryByCondition.map((s) => (
                condition: s.condition,
                trialCount: s.trialCount,
                accuracyMean: s.accuracyMean,
                rtMean: s.rtMean,
              )),
        ),
      ],
      insightLines: const [
        '在两侧干扰箭头存在时仍指向中央，体现注意聚焦能力。',
        'Flanker 效应广泛用于儿童发展、焦虑与脑电 ERP 研究。',
      ],
      onDone: () => Navigator.pop(context),
    );
  }
}
