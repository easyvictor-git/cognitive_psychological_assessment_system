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
import '../Controller/dms_behavior_controller.dart';
import '../States/global_state.dart';
import 'dms_combined_rpt.dart';
import 'dms_stimulus.dart';
import 'dms_task_config.dart';

export 'dms_task_config.dart'
    show
        DmsTaskConfig,
        DmsPresets,
        DmsShape,
        DmsFillPattern,
        DmsGridMode,
        DmsNonMatchDifficulty,
        DmsDifficultyScheduleMode,
        kDmsColorPalette;
export 'dms_stimulus.dart' show DmsCellSpec, DmsPatternGrid, DmsShapeWidget;

// =============================================================================
// 入口 / 配置
// =============================================================================

class DmsPage extends StatelessWidget {
  const DmsPage({super.key});

  @override
  Widget build(BuildContext context) => const DmsConfigView();
}

class DmsConfigView extends StatefulWidget {
  const DmsConfigView({super.key});

  @override
  State<DmsConfigView> createState() => _DmsConfigViewState();
}

class _DmsConfigViewState extends State<DmsConfigView> {
  static const _paramsKey = 'dms_params';
  final DmsTaskConfig _config = DmsTaskConfig();
  late TextEditingController _customDelaysCtrl;

  @override
  void initState() {
    super.initState();
    _customDelaysCtrl = TextEditingController(text: _config.customDelayLevels.join(','));
    _loadParams();
  }

  @override
  void dispose() {
    _customDelaysCtrl.dispose();
    super.dispose();
  }

  void _parseCustomDelays(String text) {
    final parts = text.split(RegExp(r'[,，\s]+')).where((s) => s.isNotEmpty);
    final list = parts.map((s) => int.tryParse(s.trim())).whereType<int>().toList();
    if (list.isEmpty) return;
    setState(() {
      _config.customDelayLevels = list;
      _config.presetLabel = '';
    });
  }

  Future<void> _loadParams() async {
    final m = await GlobalState.getInstance().loadGameParams(_paramsKey, _config.toJson());
    if (!mounted) return;
    setState(() {
      _config.applyPreset(DmsTaskConfig.fromJson(m));
      _customDelaysCtrl.text = _config.customDelayLevels.join(',');
    });
  }

  void _applyPreset(DmsTaskConfig preset) {
    setState(() {
      _config.applyPreset(preset);
      _customDelaysCtrl.text = _config.customDelayLevels.join(',');
    });
  }

  void _saveParams() {
    GlobalState.getInstance().saveGameParams(_paramsKey, _config.toJson());
  }

  @override
  Widget build(BuildContext context) {
    final fromSetting = context.watch<GlobalState>().fromSetting;

    return Scaffold(
      appBar: AppBar(title: const Text('DMS 延迟匹配样本')),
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
              children: DmsPresets.all().map((p) {
                return FilterChip(
                  label: Text(p.presetLabel),
                  selected: _config.presetLabel == p.presetLabel,
                  onSelected: (_) => _applyPreset(p),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            ExpansionTile(
              title: const Text('延迟阶梯与 Block', style: TextStyle(fontWeight: FontWeight.bold)),
              initiallyExpanded: true,
              children: [
                _dropdown<DmsDifficultyScheduleMode>(
                  '安排模式',
                  _config.difficultyScheduleMode,
                  DmsDifficultyScheduleMode.values,
                  (m) => m == DmsDifficultyScheduleMode.gradient
                      ? '梯度（延迟递增）'
                      : m == DmsDifficultyScheduleMode.single
                          ? '固定延迟'
                          : '自定义列表',
                  (v) => setState(() {
                    _config.difficultyScheduleMode = v;
                    _config.presetLabel = '';
                  }),
                ),
                if (_config.difficultyScheduleMode == DmsDifficultyScheduleMode.gradient) ...[
                  _intSlider('最短延迟 (s)', _config.minDelaySec, 0, 12, (v) {
                    setState(() {
                      _config.minDelaySec = v;
                      _config.presetLabel = '';
                    });
                  }),
                  _intSlider('最长延迟 (s)', _config.maxDelaySec, 0, 12, (v) {
                    setState(() {
                      _config.maxDelaySec = v;
                      _config.presetLabel = '';
                    });
                  }),
                  _intSlider('延迟步长 (s)', _config.delayStepSec, 1, 8, (v) {
                    setState(() {
                      _config.delayStepSec = v;
                      _config.presetLabel = '';
                    });
                  }),
                  _intSlider('每个延迟试次数', _config.trialsPerDifficultyLevel, 6, 36, (v) {
                    setState(() {
                      _config.trialsPerDifficultyLevel = v;
                      _config.presetLabel = '';
                    });
                  }),
                ],
                if (_config.difficultyScheduleMode == DmsDifficultyScheduleMode.single) ...[
                  _intSlider('固定延迟 (s)', _config.singleDelaySec, 0, 12, (v) {
                    setState(() {
                      _config.singleDelaySec = v;
                      _config.presetLabel = '';
                    });
                  }),
                  _intSlider('每 Block 试次数', _config.singleTrialCountPerBlock, 10, 120, (v) {
                    setState(() {
                      _config.singleTrialCountPerBlock = v;
                      _config.presetLabel = '';
                    });
                  }),
                ],
                if (_config.difficultyScheduleMode == DmsDifficultyScheduleMode.customList) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    child: TextField(
                      controller: _customDelaysCtrl,
                      decoration: const InputDecoration(
                        labelText: '自定义延迟（秒，逗号分隔，如 0,4,8）',
                        border: OutlineInputBorder(),
                      ),
                      onSubmitted: _parseCustomDelays,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(left: 16, right: 16, bottom: 8),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: () => _parseCustomDelays(_customDelaysCtrl.text),
                        child: const Text('应用自定义列表'),
                      ),
                    ),
                  ),
                  _intSlider('每个延迟试次数', _config.trialsPerDifficultyLevel, 6, 36, (v) {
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
                    '每个 Block 重复一整条延迟阶梯 · 单 Block ${_config.trialsPerBlockLadder} 试'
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
                  _intSlider('练习延迟 (s)', _config.practiceDelaySec, 0, 8, (v) {
                    setState(() {
                      _config.practiceDelaySec = v;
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
              title: const Text('图案布局', style: TextStyle(fontWeight: FontWeight.bold)),
              initiallyExpanded: true,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Text('呈现模式', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                ),
                ...DmsGridMode.values.map((mode) {
                  return RadioListTile<DmsGridMode>(
                    title: Text(mode.label),
                    subtitle: Text(
                      mode == DmsGridMode.single
                          ? '单个大图形（与旧版相近）'
                          : '每格一种彩色基础图形，需记住整幅图案',
                    ),
                    value: mode,
                    groupValue: _config.gridMode,
                    onChanged: (v) => setState(() {
                      if (v != null) {
                        _config.gridMode = v;
                        _config.presetLabel = '';
                      }
                    }),
                  );
                }),
                const Divider(height: 8),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                  child: Text('非匹配难度', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                ),
                RadioListTile<DmsNonMatchDifficulty>(
                  title: const Text('改 1 个宫格'),
                  subtitle: const Text('其余格子相同，仅位置打乱；匹配试次只打乱位置'),
                  value: DmsNonMatchDifficulty.oneCell,
                  groupValue: _config.nonMatchDifficulty,
                  onChanged: (v) => setState(() {
                    if (v != null) {
                      _config.nonMatchDifficulty = v;
                      _config.presetLabel = '';
                    }
                  }),
                ),
                RadioListTile<DmsNonMatchDifficulty>(
                  title: const Text('改 2 个宫格'),
                  subtitle: const Text('更难：两格换成新图形后再打乱'),
                  value: DmsNonMatchDifficulty.twoCells,
                  groupValue: _config.nonMatchDifficulty,
                  onChanged: (v) => setState(() {
                    if (v != null) {
                      _config.nonMatchDifficulty = v;
                      _config.presetLabel = '';
                    }
                  }),
                ),
              ],
            ),
            ExpansionTile(
              title: const Text('刺激与反应', style: TextStyle(fontWeight: FontWeight.bold)),
              children: [
                _slider('匹配试次比例', _config.matchRatio, 0.3, 0.7, 8, (v) {
                  setState(() {
                    _config.matchRatio = double.parse(v.toStringAsFixed(2));
                    _config.presetLabel = '';
                  });
                }),
                _intSlider('注视 (ms)', _config.fixationDurationMs, 300, 1200, (v) {
                  setState(() {
                    _config.fixationDurationMs = (v ~/ 100) * 100;
                    _config.presetLabel = '';
                  });
                }),
                _intSlider('样本呈现 (ms)', _config.sampleDisplayMs, 200, 1200, (v) {
                  setState(() {
                    _config.sampleDisplayMs = (v ~/ 50) * 50;
                    _config.presetLabel = '';
                  });
                }),
                _intSlider('反应窗 (ms)', _config.responseWindowMs, 800, 5000, (v) {
                  setState(() {
                    _config.responseWindowMs = (v ~/ 100) * 100;
                    _config.presetLabel = '';
                  });
                }),
                _intSlider('ITI (ms)', _config.isiDurationMs, 300, 2000, (v) {
                  setState(() => _config.isiDurationMs = (v ~/ 100) * 100);
                }),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: () {
                  _saveParams();
                  if (fromSetting) {
                    context.pop();
                  } else {
                    context.push('/dms_tutorial_view', extra: _config);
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
            '≈ ${_config.estimatedDurationMinutes().toStringAsFixed(1)} 分钟',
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

class DmsTutorialView extends StatelessWidget {
  final DmsTaskConfig config;

  const DmsTutorialView({super.key, required this.config});

  Future<void> _start(BuildContext context) async {
    await startParadigmFromTutorial(context, gamePage: DmsGameEngine(config: config));
  }

  @override
  Widget build(BuildContext context) {
    return ParadigmTutorialPage(
      title: '记住图形，稍后再比',
      subtitle: '先看到一个彩色图形，隔一会儿再出现第二个，判断是不是同一个。',
      steps: [
        '盯住「+」。',
        '先出现一幅「图案」：可能是单个大图形，或四宫格/九宫格（每格一种彩色基础图形）。'
            ' 请记住整幅图案，不要只盯一格。',
        '图案呈现约 ${ParadigmTutorialCopy.durationMs(config.sampleDisplayMs)}，然后短暂空白（延迟）。',
        '再出现第二幅图案：若与第一幅「内容相同」（图形种类与数量一致，位置可不同）点「相同」，否则点「不同」。',
        '非匹配时通常有 1～2 格图形被换掉，其余相同；配置里可调四宫格/九宫格与非匹配难度。',
        '每答完一题，屏幕会提示「准备好后点击继续」，点一下再开始下一题的第一幅图案，避免漏看样本。',
        '只比较形状+颜色，不要猜「差不多就行」。',
        ParadigmTutorialCopy.respondWithin(config.responseWindowMs),
        ParadigmTutorialCopy.practiceThenFormal(
          enablePractice: config.enablePractice,
          practiceCount: config.practiceTrials,
          formalCount: config.formalTrialCount,
        ),
      ],
      extra: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          DmsShapeWidget(shape: DmsShape.circle, color: Color(kDmsColorPalette[0]), size: 56),
          DmsShapeWidget(shape: DmsShape.square, color: Color(kDmsColorPalette[1]), size: 56),
          DmsShapeWidget(shape: DmsShape.triangle, color: Color(kDmsColorPalette[2]), size: 56),
        ],
      ),
      tip: '延迟时继续盯「+」，不要闭眼走神。',
      onStart: _start,
    );
  }
}

// =============================================================================
// 游戏引擎
// =============================================================================

enum _DmsPhase { fixation, sample, delay, test, awaitContinue, blockRest }

class DmsGameEngine extends StatefulWidget {
  final DmsTaskConfig config;

  const DmsGameEngine({super.key, required this.config});

  @override
  State<DmsGameEngine> createState() => _DmsGameEngineState();
}

class _DmsGameEngineState extends State<DmsGameEngine> {
  late final List<DmsTrialSpec> _schedule;
  int _scheduleIndex = 0;
  bool _isRunning = true;
  _DmsPhase _phase = _DmsPhase.fixation;

  DmsTrialSpec? _currentSpec;
  DateTime? _sessionStart;
  DateTime? _fixationOnset;
  DateTime? _sampleOnset;
  DateTime? _sampleOffsetTime;
  DateTime? _testOnset;
  DateTime? _responseOnset;
  Timer? _phaseTimer;

  double _frameCompensationMs = 16.67;
  int _lastRecordedFormalBlock = 0;

  final List<DmsTrialData> _completed = [];
  final DmsBehaviorController _controller = DmsBehaviorController();
  Map<String, dynamic> _sessionMeta = {};

  @override
  void initState() {
    super.initState();
    _sessionStart = DateTime.now();
    _schedule = widget.config.buildFullSchedule();
    _detectRefreshRate();

    final guineaPigId = GuineaPigCtl.instance.getCurrentGuineaPig().data?.id;
    ParadigmEegSessionTracker.instance.startSession(
      paradigmName: 'DMS',
      sessionId: _sessionStart!.millisecondsSinceEpoch.toString(),
      totalBlocks: widget.config.totalBlocks,
      guineaPigId: guineaPigId,
    );

    _sessionMeta = {
      'paradigmName': 'DMS',
      'paradigmVersion': '1.0',
      'presetLabel': widget.config.presetLabel,
      'scheduleSummary': widget.config.scheduleSummary,
      'difficultyScheduleSummary': widget.config.difficultyScheduleSummary,
      'difficultyScheduleMode': widget.config.difficultyScheduleMode.name,
      'difficultyLevels': widget.config.resolveDifficultyLevels(),
      'formalTrialCount': widget.config.formalTrialCount,
      'trialsPerBlockLadder': widget.config.trialsPerBlockLadder,
      'totalBlocks': widget.config.totalBlocks,
      'matchRatio': widget.config.matchRatio,
      'gridMode': widget.config.gridMode.name,
      'nonMatchDifficulty': widget.config.nonMatchDifficulty.name,
      'fixationDurationMs': widget.config.fixationDurationMs,
      'sampleDisplayMs': widget.config.sampleDisplayMs,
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
    _sampleOnset = null;
    _sampleOffsetTime = null;
    _testOnset = null;
    _responseOnset = null;
    _enterFixation();
  }

  void _enterFixation() {
    _phaseTimer?.cancel();
    setState(() => _phase = _DmsPhase.fixation);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _fixationOnset = DateTime.now();
    });
    _phaseTimer = Timer(Duration(milliseconds: widget.config.fixationDurationMs), _enterSample);
  }

  void _enterSample() {
    _phaseTimer?.cancel();
    setState(() => _phase = _DmsPhase.sample);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _sampleOnset = DateTime.now();
    });
    _phaseTimer = Timer(Duration(milliseconds: widget.config.sampleDisplayMs), _leaveSample);
  }

  void _leaveSample() {
    if (!_isRunning || !mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _sampleOffsetTime = DateTime.now();
    });
    _enterDelay();
  }

  void _enterDelay() {
    _phaseTimer?.cancel();
    setState(() => _phase = _DmsPhase.delay);
    final delayMs = (_currentSpec?.delaySec ?? 0) * 1000;
    _phaseTimer = Timer(Duration(milliseconds: delayMs), _enterTest);
  }

  void _enterTest() {
    _phaseTimer?.cancel();
    setState(() => _phase = _DmsPhase.test);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _testOnset = DateTime.now();
    });
    _phaseTimer = Timer(Duration(milliseconds: widget.config.responseWindowMs), () {
      _finalizeTrial(userSaidMatch: null, fromTimeout: true);
    });
  }

  bool get _canRespond => _phase == _DmsPhase.test;

  void _onMatchResponse(bool userSaidMatch) {
    if (!_isRunning || !_canRespond) return;
    _responseOnset = DateTime.now();
    _phaseTimer?.cancel();
    _finalizeTrial(userSaidMatch: userSaidMatch, fromTimeout: false);
  }

  void _finalizeTrial({required bool? userSaidMatch, required bool fromTimeout}) {
    final spec = _currentSpec!;
    final isMiss = fromTimeout || userSaidMatch == null;
    final isCorrect = !isMiss && userSaidMatch == spec.isMatch;
    final trialEnd = DateTime.now();

    int? rt;
    if (!isMiss && _testOnset != null && _responseOnset != null) {
      final raw = _responseOnset!.millisecondsSinceEpoch - _testOnset!.millisecondsSinceEpoch;
      rt = (raw - _frameCompensationMs.round()).clamp(0, 999999);
    }

    _completed.add(DmsTrialData(
      trialIndex: _completed.length,
      blockIndex: spec.blockIndex,
      isPractice: spec.isPractice,
      delaySec: spec.delaySec,
      condition: spec.condition,
      gridMode: spec.gridMode.name,
      nonMatchDifficulty: spec.nonMatchDifficulty.name,
      sampleCells: spec.sampleCells.map((c) => c.toJson()).toList(),
      testCells: spec.testCells.map((c) => c.toJson()).toList(),
      sampleShape: spec.sampleShape,
      sampleColor: spec.sampleColor,
      testShape: spec.testShape,
      testColor: spec.testColor,
      isMatch: spec.isMatch,
      userSaidMatch: userSaidMatch,
      isCorrect: isCorrect,
      isMiss: isMiss,
      fixationOnset: _compensatedEpoch(_fixationOnset),
      sampleOnset: _compensatedEpoch(_sampleOnset),
      sampleOffset: _sampleOffsetTime != null
          ? _compensatedEpoch(_sampleOffsetTime)
          : (_sampleOnset != null
              ? _compensatedEpoch(_sampleOnset) + widget.config.sampleDisplayMs.round()
              : null),
      testOnset: _compensatedEpoch(_testOnset),
      responseOnset: _responseOnset?.millisecondsSinceEpoch,
      trialEnd: _compensatedEpoch(trialEnd),
      rt: rt,
      trialSeed: spec.trialSeed,
    ));

    final showFb =
        spec.isPractice ? widget.config.practiceShowFeedback : widget.config.formalShowFeedback;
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
    _enterAwaitContinue();
  }

  void _enterAwaitContinue() {
    _phaseTimer?.cancel();
    setState(() => _phase = _DmsPhase.awaitContinue);
  }

  void _onAwaitContinueTap() {
    if (!_isRunning || _phase != _DmsPhase.awaitContinue) return;
    _beginTrial();
  }

  Future<void> _onFormalBlockBoundary(int completedBlockIndex) async {
    if (!mounted) return;
    setState(() => _phase = _DmsPhase.blockRest);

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
        trials: dmsTrialsToOnsets(report.trials),
        recordingPath: recordingPath,
        paradigmLabel: 'DMS',
      );
      eegResult = await ParadigmDisplayEegProcessor.processForReport(
        eegInput.eeg,
        eegInput.epochs,
        ParadigmDisplayEegProfile.dms,
      );
    } catch (error) {
      eegProcessingError = error.toString();
    }

    ParadigmEegSessionTracker.instance.clear();

    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => DmsCombinedReportView(
            report: report,
            eegResult: eegResult,
            eegProcessingError: eegProcessingError,
            endReason: reason,
          ),
        ),
      );
    }
  }

  DmsReportData _buildReport() {
    final startMs = _sessionStart!.millisecondsSinceEpoch;
    final trials = List<DmsTrialData>.from(_completed);
    return DmsReportData(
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
      summaryByCondition: DmsBehaviorController.computeSummaryByCondition(trials),
    );
  }

  double _patternExtent(BuildContext context, DmsGridMode mode) {
    final shortest = MediaQuery.sizeOf(context).shortestSide;
    return switch (mode) {
      DmsGridMode.single => (shortest * 0.32).clamp(100.0, 180.0),
      DmsGridMode.grid4 => (shortest * 0.52).clamp(220.0, 300.0),
      DmsGridMode.grid9 => (shortest * 0.58).clamp(260.0, 340.0),
    };
  }

  Widget _buildFixation() {
    return Text(
      '+',
      style: TextStyle(
        color: Colors.black54,
        fontSize: 56,
        fontWeight: FontWeight.w300,
      ),
    );
  }

  Widget _buildAwaitContinuePrompt() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Text(
        '准备好后，点击任意位置继续',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 20,
          color: AppStyle.textSub,
          height: 1.5,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget _buildStimulusArea(DmsTrialSpec? spec) {
    if (spec == null) return _buildFixation();

    switch (_phase) {
      case _DmsPhase.fixation:
      case _DmsPhase.delay:
        return _buildFixation();
      case _DmsPhase.awaitContinue:
        return _buildAwaitContinuePrompt();
      case _DmsPhase.sample:
        return DmsPatternGrid(
          cells: spec.sampleCells,
          gridMode: spec.gridMode,
          maxExtent: _patternExtent(context, spec.gridMode),
        );
      case _DmsPhase.test:
        return DmsPatternGrid(
          cells: spec.testCells,
          gridMode: spec.gridMode,
          maxExtent: _patternExtent(context, spec.gridMode),
        );
      case _DmsPhase.blockRest:
        return const SizedBox.shrink();
    }
  }

  Widget _buildResponseButtons() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
      child: Row(
        children: [
          Expanded(
            child: _responseButton(
              label: '相同',
              color: AppStyle.primaryBlue,
              onTap: () => _onMatchResponse(true),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: _responseButton(
              label: '不同',
              color: Colors.deepOrange,
              onTap: () => _onMatchResponse(false),
            ),
          ),
        ],
      ),
    );
  }

  Widget _responseButton({
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          height: 72,
          alignment: Alignment.center,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final spec = _currentSpec;
    final progress = '${_completed.length}/${_schedule.length}';
    final blockLabel = spec == null
        ? 'DMS'
        : spec.isPractice
            ? '练习 · $progress'
            : 'Block ${spec.blockIndex} · 延迟 ${spec.delaySec}s · $progress';

    if (_phase == _DmsPhase.blockRest) {
      return Scaffold(
        backgroundColor: Colors.white,
        body: Center(child: Text('Block 休息…', style: TextStyle(fontSize: 20, color: Colors.black87))),
      );
    }

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          title: Text(blockLabel, style: const TextStyle(fontSize: 14)),
          leading: IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => _finishGame('用户退出'),
          ),
        ),
        body: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _phase == _DmsPhase.awaitContinue ? _onAwaitContinueTap : null,
          child: ParadigmCenteredStimulusStage(
            stimulus: _buildStimulusArea(spec),
            bottomChrome: IgnorePointer(
              ignoring: !_canRespond,
              child: Opacity(
                opacity: _canRespond ? 1 : 0,
                child: _buildResponseButtons(),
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

class DmsReportView extends StatelessWidget {
  final DmsReportData report;
  final String endReason;

  const DmsReportView({super.key, required this.report, required this.endReason});

  @override
  Widget build(BuildContext context) {
    return ParadigmParticipantReportPage(
      taskTitle: '延迟匹配样本 DMS',
      domainLine: '测量视觉工作记忆与延迟回忆，是 CANTAB 记忆任务代表范式',
      endReason: endReason,
      accentStart: const Color(0xFF7C3AED),
      accentEnd: const Color(0xFF5B21B6),
      summaryMetrics: [
        ParadigmReportMetric(
          label: '完成试次',
          value: '${report.totalTrials}',
          hint: '正式 ${report.formalTrials} · 练习 ${report.practiceTrials}',
          icon: Icons.grid_view_rounded,
        ),
      ],
      sections: [
        buildConditionSummarySection(
          title: '匹配 vs 非匹配',
          subtitle: '不同延迟水平下的正确率与 RT 用于记忆负荷分析',
          rows: report.summaryByCondition.map((s) => (
                condition: s.condition,
                trialCount: s.trialCount,
                accuracyMean: s.accuracyMean,
                rtMean: s.rtMean,
              )),
        ),
      ],
      insightLines: const [
        '在图案消失后仍能判断异同，体现短时视觉记忆的保持能力。',
        '延迟越长难度越高，您的全程参与为个体差异研究提供宝贵数据。',
      ],
      onDone: () => Navigator.pop(context),
    );
  }
}
