import 'dart:async';

import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../Colors/app_style.dart';
import '../Common/Utils/paradigm_eeg_session_tracker.dart';
import '../Common/Utils/paradigm_game_helpers.dart';
import '../Common/Utils/paradigm_tutorial_copy.dart';
import '../Common/Utils/paradigm_tutorial_start.dart';
import '../Common/Utils/record_manager.dart';
import '../Widget/paradigm_tutorial_page.dart';
import '../Widget/paradigm_participant_report.dart';
import '../Common/Utils/paradigm_report_builders.dart';
import '../Common/Algorithms/paradigm_display_eeg.dart';
import '../Controller/nback_behavior_controller.dart';
import '../States/global_state.dart';
import 'nback_combined_rpt.dart';
import 'nback_task_config.dart';

export 'nback_task_config.dart'
    show
        NbackTaskConfig,
        NbackPresets,
        NbackDifficultyScheduleMode,
        kNbackLetterPool,
        kNbackCantabCLevels,
        kNbackCantabTrialsPerLevel,
        kNbackCantabTargetRatio;

// =============================================================================
// 入口 / 配置
// =============================================================================

class NbackPage extends StatelessWidget {
  const NbackPage({super.key});

  @override
  Widget build(BuildContext context) => const NbackConfigView();
}

class NbackConfigView extends StatefulWidget {
  const NbackConfigView({super.key});

  @override
  State<NbackConfigView> createState() => _NbackConfigViewState();
}

class _NbackConfigViewState extends State<NbackConfigView> {
  static const _paramsKey = 'nback_params';
  final NbackTaskConfig _config = NbackTaskConfig();
  late TextEditingController _customNLevelsCtrl;
  late TextEditingController _zeroBackLetterCtrl;

  @override
  void initState() {
    super.initState();
    _customNLevelsCtrl =
        TextEditingController(text: _config.customNLevels.join(','));
    _zeroBackLetterCtrl =
        TextEditingController(text: _config.zeroBackTargetLetter);
    _loadParams();
  }

  @override
  void dispose() {
    _customNLevelsCtrl.dispose();
    _zeroBackLetterCtrl.dispose();
    super.dispose();
  }

  void _parseCustomNLevels(String text) {
    final parts = text.split(RegExp(r'[,，\s]+')).where((s) => s.isNotEmpty);
    final list =
        parts.map((s) => int.tryParse(s.trim())).whereType<int>().toList();
    if (list.isEmpty) return;
    setState(() {
      _config.customNLevels = list;
      _config.presetLabel = '';
    });
  }

  Future<void> _loadParams() async {
    final m = await GlobalState.getInstance()
        .loadGameParams(_paramsKey, _config.toJson());
    if (!mounted) return;
    setState(() {
      _config.applyPreset(NbackTaskConfig.fromJson(m));
      _customNLevelsCtrl.text = _config.customNLevels.join(',');
      _zeroBackLetterCtrl.text = _config.zeroBackTargetLetter;
    });
  }

  void _applyPreset(NbackTaskConfig preset) {
    setState(() {
      _config.applyPreset(preset);
      _customNLevelsCtrl.text = _config.customNLevels.join(',');
      _zeroBackLetterCtrl.text = _config.zeroBackTargetLetter;
    });
  }

  void _saveParams() {
    GlobalState.getInstance().saveGameParams(_paramsKey, _config.toJson());
  }

  double _estimatedDurationMinutes() {
    final perTrial = _config.fixationDurationMs +
        _config.responseWindowMs +
        _config.isiDurationMs;
    return (perTrial * _config.totalTrialCount) / 60000.0;
  }

  @override
  Widget build(BuildContext context) {
    final fromSetting = context.watch<GlobalState>().fromSetting;

    return Scaffold(
      appBar: AppBar(title: const Text('N-back 工作记忆')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _summaryCard(),
            const SizedBox(height: 16),
            const Text('推荐预设',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: NbackPresets.all().map((p) {
                return FilterChip(
                  label: Text(p.presetLabel),
                  selected: _config.presetLabel == p.presetLabel,
                  onSelected: (_) => _applyPreset(p),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            ExpansionTile(
              title: const Text('N 阶梯与 Block',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              initiallyExpanded: true,
              children: [
                _dropdown<NbackDifficultyScheduleMode>(
                  '安排模式',
                  _config.difficultyScheduleMode,
                  NbackDifficultyScheduleMode.values,
                  (m) => m == NbackDifficultyScheduleMode.gradient
                      ? '梯度（N 递增）'
                      : m == NbackDifficultyScheduleMode.single
                          ? '固定 N'
                          : '自定义列表',
                  (v) => setState(() {
                    _config.difficultyScheduleMode = v;
                    _config.presetLabel = '';
                  }),
                ),
                if (_config.difficultyScheduleMode ==
                    NbackDifficultyScheduleMode.gradient) ...[
                  _intSlider('最小 N', _config.minNLevel, 0, 4, (v) {
                    setState(() {
                      _config.minNLevel = v;
                      _config.presetLabel = '';
                    });
                  }),
                  _intSlider('最大 N', _config.maxNLevel, 0, 4, (v) {
                    setState(() {
                      _config.maxNLevel = v;
                      _config.presetLabel = '';
                    });
                  }),
                  _intSlider('N 步长', _config.nStep, 1, 2, (v) {
                    setState(() {
                      _config.nStep = v;
                      _config.presetLabel = '';
                    });
                  }),
                  _intSlider(
                      '每个 N 试次数', _config.trialsPerDifficultyLevel, 10, 80,
                      (v) {
                    setState(() {
                      _config.trialsPerDifficultyLevel = v;
                      _config.presetLabel = '';
                    });
                  }),
                ],
                if (_config.difficultyScheduleMode ==
                    NbackDifficultyScheduleMode.single) ...[
                  _intSlider('固定 N', _config.singleNLevel, 0, 4, (v) {
                    setState(() {
                      _config.singleNLevel = v;
                      _config.presetLabel = '';
                    });
                  }),
                  _intSlider(
                      '每 Block 试次数', _config.singleTrialCountPerBlock, 10, 120,
                      (v) {
                    setState(() {
                      _config.singleTrialCountPerBlock = v;
                      _config.presetLabel = '';
                    });
                  }),
                ],
                if (_config.difficultyScheduleMode ==
                    NbackDifficultyScheduleMode.customList) ...[
                  Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    child: TextField(
                      controller: _customNLevelsCtrl,
                      decoration: const InputDecoration(
                        labelText: '自定义 N 列表（逗号分隔，如 0,1,2）',
                        border: OutlineInputBorder(),
                      ),
                      onSubmitted: _parseCustomNLevels,
                    ),
                  ),
                  Padding(
                    padding:
                        const EdgeInsets.only(left: 16, right: 16, bottom: 8),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: () =>
                            _parseCustomNLevels(_customNLevelsCtrl.text),
                        child: const Text('应用自定义列表'),
                      ),
                    ),
                  ),
                  _intSlider(
                      '每个 N 试次数', _config.trialsPerDifficultyLevel, 10, 80,
                      (v) {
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
                    '每个 Block 重复一整条 N 阶梯 · 单 Block ${_config.trialsPerBlockLadder} 试'
                    ' · 正式合计 ${_config.formalTrialCount} 试'
                    ' · 约 ${_config.estimatedFormalTargetCount} 次目标'
                    ' · SOA≈${_config.trialSoaMs} ms',
                    style: const TextStyle(
                        fontSize: 12, color: AppStyle.textSub, height: 1.45),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Text(
                    'C 组文献：0-back + 2-back（dlPFC 负荷）；目标率 25–33%；'
                    'SOA 2000 ms（500 ms 字母 + 1500 ms ISI）。ERP 预设含 1-back 并增加每级试次。',
                    style: TextStyle(
                        fontSize: 12, color: AppStyle.textSub, height: 1.45),
                  ),
                ),
              ],
            ),
            ExpansionTile(
              title: const Text('目标与 0-back',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              children: [
                _slider('目标试次比例', _config.targetRatio, 0.2, 0.5, 6, (v) {
                  setState(() {
                    _config.targetRatio = double.parse(v.toStringAsFixed(2));
                    _config.presetLabel = '';
                  });
                }),
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: TextField(
                    controller: _zeroBackLetterCtrl,
                    maxLength: 1,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      labelText: '0-back 目标字母',
                      border: OutlineInputBorder(),
                      helperText: '0-back 时见到该字母按「匹配」',
                    ),
                    onChanged: (v) {
                      if (v.isEmpty) return;
                      setState(() {
                        _config.zeroBackTargetLetter =
                            v.substring(0, 1).toUpperCase();
                        _config.presetLabel = '';
                      });
                    },
                  ),
                ),
              ],
            ),
            ExpansionTile(
              title: const Text('练习与反馈',
                  style: TextStyle(fontWeight: FontWeight.bold)),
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
                  _intSlider('练习 N', _config.practiceNLevel, 0, 4, (v) {
                    setState(() {
                      _config.practiceNLevel = v;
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
                  onChanged: (v) =>
                      setState(() => _config.practiceShowFeedback = v),
                ),
                SwitchListTile(
                  title: const Text('正式试次显示反馈'),
                  value: _config.formalShowFeedback,
                  onChanged: (v) =>
                      setState(() => _config.formalShowFeedback = v),
                ),
              ],
            ),
            ExpansionTile(
              title: const Text('刺激与反应',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              children: [
                _intSlider('字母呈现 (ms)', _config.stimulusDisplayMs, 200, 800,
                    (v) {
                  setState(() {
                    _config.stimulusDisplayMs = (v ~/ 50) * 50;
                    _config.presetLabel = '';
                  });
                }),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                  child: Text(
                    '字母约 $_effectiveStimulusDisplayMs ms 后消失；'
                    '空屏期间仍可按「匹配」至反应窗结束',
                    style:
                        const TextStyle(fontSize: 12, color: AppStyle.textSub),
                  ),
                ),
                _intSlider('反应窗 (ms)', _config.responseWindowMs, 800, 3000,
                    (v) {
                  setState(() {
                    _config.responseWindowMs = (v ~/ 100) * 100;
                    _config.presetLabel = '';
                  });
                }),
                _intSlider('试次间 ITI (ms)', _config.isiDurationMs, 300, 2500,
                    (v) {
                  setState(() => _config.isiDurationMs = (v ~/ 100) * 100);
                }),
                _intSlider('注视 (ms)', _config.fixationDurationMs, 300, 1200,
                    (v) {
                  setState(() => _config.fixationDurationMs = (v ~/ 100) * 100);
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
                    context.push('/nback_tutorial_view', extra: _config);
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppStyle.primaryBlue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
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

  int get _effectiveStimulusDisplayMs {
    final maxDisplay = _config.responseWindowMs - 100;
    return _config.stimulusDisplayMs
        .clamp(150, maxDisplay > 150 ? maxDisplay : 150);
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
          Text(_config.scheduleSummary,
              style: const TextStyle(color: AppStyle.textSub)),
          Text(
            '≈ ${_estimatedDurationMinutes().toStringAsFixed(1)} 分钟 · '
            '正式目标约 ${_config.estimatedFormalTargetCount} 次',
            style: const TextStyle(color: AppStyle.textSub, height: 1.4),
          ),
        ],
      ),
    );
  }

  Widget _intSlider(
      String label, int value, int min, int max, ValueChanged<int> onChanged) {
    return _slider(
        label, value.toDouble(), min.toDouble(), max.toDouble(), max - min,
        (v) {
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
        decoration: InputDecoration(
            labelText: label, border: const OutlineInputBorder()),
        items: items
            .map((e) => DropdownMenuItem(value: e, child: Text(labelOf(e))))
            .toList(),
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

class NbackTutorialView extends StatelessWidget {
  final NbackTaskConfig config;
  final bool isInComboMode;
  final void Function(Map<String, dynamic> data)? onCompleted;
  final String? teachingVideoAsset;
  final String? startButtonLabel;
  final bool previewOnly;

  const NbackTutorialView({
    super.key,
    required this.config,
    this.isInComboMode = false,
    this.onCompleted,
    this.teachingVideoAsset,
    this.startButtonLabel,
    this.previewOnly = false,
  });

  Future<void> _start(BuildContext context) async {
    await startParadigmFromTutorial(
      context,
      teachingVideoAsset: teachingVideoAsset,
      previewOnly: previewOnly,
      onPreviewCompleted: onCompleted,
      gamePage: NbackGameEngine(
        config: config,
        isInComboMode: isInComboMode,
        onCompleted: onCompleted,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasVideo =
        teachingVideoAsset != null && teachingVideoAsset!.isNotEmpty;
    final levels = config.resolveDifficultyLevels();
    final matchRules = ParadigmTutorialCopy.nbackMatchRules(
      levels: levels,
      zeroBackTargetLetter: config.zeroBackTargetLetter,
      practiceNLevel: config.enablePractice ? config.practiceNLevel : null,
    );
    return ParadigmTutorialPage(
      title: '字母记忆匹配',
      subtitle: hasVideo ? '看中央字母，符合规则时按【匹配】。' : '看屏幕中央的字母，只在符合规则时按【匹配】，不要抢按。',
      automaticallyImplyLeading: !isInComboMode,
      startButtonLabel:
          startButtonLabel ?? (isInComboMode ? '进入范式练习和范式' : '开始测评'),
      deferLeadOffGateToVideo: hasVideo,
      steps: hasVideo
          ? ParadigmTutorialCopy.stepsWithTeachingVideo(const [
              '每段开始前会提示本段规则（如与上几格字母相同）。',
              '符合规则时按【匹配】，否则不要按；先做练习再正式测试。',
            ])
          : [
              '开始前先看清规则（不同段落规则可能不同）。',
              '随后出现一个大写英文字母，约 ${ParadigmTutorialCopy.durationMs(config.stimulusDisplayMs)} 后消失。',
              ...matchRules,
              ParadigmTutorialCopy.respondWithin(config.responseWindowMs),
              if (config.enablePractice) '练习阶段会提示对错，帮助熟悉【匹配】键；正式测试一般不再提示。',
              ParadigmTutorialCopy.practiceThenFormal(
                enablePractice: config.enablePractice,
                practiceCount: config.practiceTrials,
                formalCount: config.formalTrialCount,
              ),
              ParadigmTutorialCopy.sessionSegments(config.totalBlocks),
            ],
      tip: hasVideo ? null : '只用一只手操作即可；字母都是大写，没有小写。',
      onStart: _start,
    );
  }
}

// =============================================================================
// 游戏引擎
// =============================================================================

enum _NbackPhase { levelCue, fixation, stimulus, respond, iti, blockRest }

class NbackGameEngine extends StatefulWidget {
  final NbackTaskConfig config;
  final bool isInComboMode;
  final void Function(Map<String, dynamic> data)? onCompleted;

  const NbackGameEngine({
    super.key,
    required this.config,
    this.isInComboMode = false,
    this.onCompleted,
  });

  @override
  State<NbackGameEngine> createState() => _NbackGameEngineState();
}

class _NbackGameEngineState extends State<NbackGameEngine> {
  late final List<NbackTrialSpec> _schedule;
  int _scheduleIndex = 0;
  bool _isRunning = true;
  _NbackPhase _phase = _NbackPhase.fixation;

  NbackTrialSpec? _currentSpec;
  DateTime? _sessionStart;
  DateTime? _fixationOnset;
  DateTime? _stimulusOnset;
  DateTime? _stimulusOffsetTime;
  DateTime? _responseOnset;
  DateTime? _previousStimulusOnset;
  int? _soaFromPreviousMs;
  bool _hasResponded = false;
  Timer? _phaseTimer;
  Timer? _hideStimulusTimer;
  String? _itiFeedback;
  String? _levelCueTitle;
  String? _levelCueBody;

  double _frameCompensationMs = 16.67;
  int _lastRecordedFormalBlock = 0;

  final List<NbackTrialData> _completed = [];
  final NbackBehaviorController _controller = NbackBehaviorController();
  Map<String, dynamic> _sessionMeta = {};

  int get _effectiveStimulusDisplayMs {
    final maxDisplay = widget.config.responseWindowMs - 100;
    return widget.config.stimulusDisplayMs
        .clamp(150, maxDisplay > 150 ? maxDisplay : 150);
  }

  @override
  void initState() {
    super.initState();
    _sessionStart = DateTime.now();
    _schedule = widget.config.buildFullSchedule();
    _detectRefreshRate();

    final guineaPigId = GuineaPigCtl.instance.getCurrentGuineaPig().data?.id;
    ParadigmEegSessionTracker.instance.startSession(
      paradigmName: 'NBACK',
      sessionId: _sessionStart!.millisecondsSinceEpoch.toString(),
      totalBlocks: widget.config.totalBlocks,
      guineaPigId: guineaPigId,
    );

    _sessionMeta = {
      'paradigmName': 'NBACK',
      'paradigmVersion': NbackBehaviorController.paradigmVersion,
      'schemaVersion': NbackBehaviorController.schemaVersion,
      'presetLabel': widget.config.presetLabel,
      'scheduleSummary': widget.config.scheduleSummary,
      'difficultyScheduleSummary': widget.config.difficultyScheduleSummary,
      'difficultyScheduleMode': widget.config.difficultyScheduleMode.name,
      'difficultyLevels': widget.config.resolveDifficultyLevels(),
      'formalTrialCount': widget.config.formalTrialCount,
      'trialsPerBlockLadder': widget.config.trialsPerBlockLadder,
      'totalBlocks': widget.config.totalBlocks,
      'targetRatio': widget.config.targetRatio,
      'zeroBackTargetLetter': widget.config.zeroBackTargetLetter,
      'fixationDurationMs': widget.config.fixationDurationMs,
      'isiDurationMs': widget.config.isiDurationMs,
      'stimulusDisplayMs': _effectiveStimulusDisplayMs,
      'responseWindowMs': widget.config.responseWindowMs,
      'scheduledStimulusOnsetIntervalMs': widget.config.fixationDurationMs +
          widget.config.responseWindowMs +
          widget.config.isiDurationMs,
      'responseTerminatesTrial': false,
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
    _hideStimulusTimer?.cancel();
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
      if (!prev.isPractice &&
          !spec.isPractice &&
          spec.blockIndex > prev.blockIndex) {
        await _onFormalBlockBoundary(prev.blockIndex);
      }
      if (!_isRunning || !mounted) return;
      final levelChanged = prev.nLevel != spec.nLevel;
      final phaseChanged = prev.isPractice != spec.isPractice;
      if (levelChanged || phaseChanged) {
        await _showLevelCue(spec,
            enteringFormal: phaseChanged && !spec.isPractice);
      }
    } else {
      await _showLevelCue(spec, enteringFormal: false);
    }
    if (!_isRunning || !mounted) return;

    _currentSpec = spec;
    _fixationOnset = null;
    _stimulusOnset = null;
    _stimulusOffsetTime = null;
    _responseOnset = null;
    _soaFromPreviousMs = null;
    _hasResponded = false;
    _itiFeedback = null;
    _enterFixation();
  }

  Future<void> _showLevelCue(
    NbackTrialSpec spec, {
    required bool enteringFormal,
  }) async {
    ParadigmGameHelpers.dismissPracticeFeedback();
    final target = widget.config.zeroBackTargetLetter.trim().toUpperCase();
    final rule = switch (spec.nLevel) {
      0 => '看到字母「$target」就按【匹配】',
      1 => '与「上一个」字母相同就按【匹配】',
      2 => '与「上上个」字母相同就按【匹配】',
      _ => '与往前第 ${spec.nLevel} 个字母相同就按【匹配】',
    };
    final title = enteringFormal
        ? '正式测试 · ${spec.nLevel}-back'
        : (spec.isPractice
            ? '练习 · ${spec.nLevel}-back'
            : '进入 ${spec.nLevel}-back');
    _phaseTimer?.cancel();
    _hideStimulusTimer?.cancel();
    if (!mounted) return;
    setState(() {
      _phase = _NbackPhase.levelCue;
      _currentSpec = spec;
      _levelCueTitle = title;
      _levelCueBody = rule;
      _itiFeedback = null;
    });
    await Future.delayed(const Duration(milliseconds: 2000));
  }

  void _enterFixation() {
    ParadigmGameHelpers.dismissPracticeFeedback();
    _phaseTimer?.cancel();
    _hideStimulusTimer?.cancel();
    setState(() => _phase = _NbackPhase.fixation);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _fixationOnset = DateTime.now();
    });
    _phaseTimer = Timer(
        Duration(milliseconds: widget.config.fixationDurationMs),
        _enterStimulus);
  }

  void _enterStimulus() {
    _phaseTimer?.cancel();
    _hideStimulusTimer?.cancel();
    setState(() => _phase = _NbackPhase.stimulus);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        final now = DateTime.now();
        _soaFromPreviousMs = _previousStimulusOnset == null
            ? null
            : now.difference(_previousStimulusOnset!).inMilliseconds;
        _previousStimulusOnset = now;
        _stimulusOnset = now;
      }
    });

    final displayMs = _effectiveStimulusDisplayMs;
    _hideStimulusTimer =
        Timer(Duration(milliseconds: displayMs), _enterRespond);

    _phaseTimer =
        Timer(Duration(milliseconds: widget.config.responseWindowMs), () {
      _finalizeTrial(
        userResponded: _hasResponded,
        fromTimeout: !_hasResponded,
      );
    });
  }

  void _enterRespond() {
    if (!_isRunning || !mounted) return;
    if (_phase != _NbackPhase.stimulus && _phase != _NbackPhase.respond) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _stimulusOffsetTime = DateTime.now();
    });
    setState(() => _phase = _NbackPhase.respond);
  }

  bool get _canRespond =>
      !_hasResponded &&
      (_phase == _NbackPhase.stimulus || _phase == _NbackPhase.respond);

  void _onMatchPress() {
    if (!_isRunning || !_canRespond) return;
    HapticFeedback.lightImpact();
    _responseOnset = DateTime.now();
    _hasResponded = true;
    setState(() {});
  }

  void _finalizeTrial(
      {required bool userResponded, required bool fromTimeout}) {
    final spec = _currentSpec!;
    final targetLetter =
        widget.config.zeroBackTargetLetter.trim().toUpperCase();
    final letter = spec.letter.trim().toUpperCase();
    final isTarget = spec.nLevel == 0 ? letter == targetLetter : spec.isTarget;
    final isCorrect = isTarget == userResponded;
    final trialEnd = DateTime.now();
    final actualOffset = _stimulusOffsetTime ?? trialEnd;

    int? rt;
    if (userResponded && _stimulusOnset != null && _responseOnset != null) {
      final raw = _responseOnset!.millisecondsSinceEpoch -
          _stimulusOnset!.millisecondsSinceEpoch;
      rt = (raw - _frameCompensationMs.round()).clamp(0, 999999);
    }

    final outcomeLabel = isTarget
        ? (userResponded ? 'hit' : 'miss')
        : (userResponded ? 'false_alarm' : 'correct_rejection');
    final stimulusOnsetMs = _compensatedEpoch(_stimulusOnset);
    final stimulusOffsetMs = _compensatedEpoch(actualOffset);
    final responseOnsetMs =
        _responseOnset == null ? null : _compensatedEpoch(_responseOnset);
    final markers = <NbackPhaseMarker>[
      if (_fixationOnset != null)
        NbackPhaseMarker(
          phase: 'fixation_onset',
          onsetMs: _compensatedEpoch(_fixationOnset),
        ),
      NbackPhaseMarker(
        phase: 'stimulus_onset',
        onsetMs: stimulusOnsetMs,
        meta: {
          'nLevel': spec.nLevel,
          'segmentIndex': spec.segmentIndex,
          'positionInSegment': spec.positionInSegment,
          'lureType': spec.lureType,
          'isTarget': isTarget,
        },
      ),
      NbackPhaseMarker(
        phase: 'stimulus_offset',
        onsetMs: stimulusOffsetMs,
      ),
      if (responseOnsetMs != null)
        NbackPhaseMarker(
          phase: 'response_onset',
          onsetMs: responseOnsetMs,
          meta: {'outcomeLabel': outcomeLabel},
        ),
      NbackPhaseMarker(
        phase: outcomeLabel,
        onsetMs: responseOnsetMs ?? _compensatedEpoch(trialEnd),
      ),
      NbackPhaseMarker(
        phase: 'trial_end',
        onsetMs: _compensatedEpoch(trialEnd),
      ),
    ];

    _completed.add(NbackTrialData(
      trialIndex: _completed.length,
      blockIndex: spec.blockIndex,
      isPractice: spec.isPractice,
      nLevel: spec.nLevel,
      condition: spec.condition,
      letter: spec.letter,
      isTarget: isTarget,
      userResponded: userResponded,
      isCorrect: isCorrect,
      fixationOnset: _compensatedEpoch(_fixationOnset),
      stimulusOnset: stimulusOnsetMs,
      stimulusOffset: stimulusOffsetMs,
      responseOnset: responseOnsetMs,
      trialEnd: _compensatedEpoch(trialEnd),
      rt: rt,
      trialSeed: spec.trialSeed,
      segmentIndex: spec.segmentIndex,
      positionInSegment: spec.positionInSegment,
      lureType: spec.lureType,
      lureDistance: spec.lureDistance,
      comparisonLetter: spec.comparisonLetter,
      outcomeLabel: outcomeLabel,
      soaFromPreviousMs: _soaFromPreviousMs,
      scheduledStimulusOnsetIntervalMs: widget.config.fixationDurationMs +
          widget.config.responseWindowMs +
          widget.config.isiDurationMs,
      actualStimulusDurationMs: _stimulusOnset == null
          ? null
          : actualOffset.difference(_stimulusOnset!).inMilliseconds,
      responseTerminatedTrial: false,
      phaseMarkers: markers,
    ));

    final showFb = spec.isPractice
        ? widget.config.practiceShowFeedback
        : widget.config.formalShowFeedback;
    String? fb;
    if (showFb) {
      if (fromTimeout && isTarget) {
        fb = '漏报';
      } else if (userResponded && isTarget) {
        fb = '命中';
      } else if (userResponded && !isTarget) {
        fb = '虚报';
      } else if (!userResponded && !isTarget) {
        fb = '正确抑制';
      }
    }
    // 反馈放到 ISI，避免 EasyLoading 遮住中央字母。
    _itiFeedback = fb;

    if (!spec.isPractice && spec.blockIndex > _lastRecordedFormalBlock) {
      _lastRecordedFormalBlock = spec.blockIndex;
    }

    _scheduleIndex++;
    _enterIti();
  }

  void _enterIti() {
    _hideStimulusTimer?.cancel();
    setState(() => _phase = _NbackPhase.iti);
    final isi = widget.config.isiDurationMs;
    // 反馈只保留可读时长，避免长 ISI 时字还挂在屏上进下一题。
    final fbHoldMs = (isi * 0.55).round().clamp(350, 750);
    if ((_itiFeedback?.isNotEmpty ?? false) && fbHoldMs < isi) {
      Timer(Duration(milliseconds: fbHoldMs), () {
        if (!mounted || _phase != _NbackPhase.iti) return;
        setState(() => _itiFeedback = null);
      });
    }
    _phaseTimer = Timer(Duration(milliseconds: isi), () {
      _itiFeedback = null;
      if (_isRunning) _beginTrial();
    });
  }

  Future<void> _onFormalBlockBoundary(int completedBlockIndex) async {
    if (!mounted) return;
    setState(() => _phase = _NbackPhase.blockRest);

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
        content: Text(
            'Block $completedBlockIndex 已完成，准备进入 Block ${completedBlockIndex + 1}。'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('继续')),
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
    _hideStimulusTimer?.cancel();

    final lastFormalBlock = widget.config.totalBlocks.clamp(1, 20);
    if (_lastRecordedFormalBlock > 0) {
      await ParadigmEegSessionTracker.instance.recordBlockEndAndWriteManifest(
        blockIndex: _lastRecordedFormalBlock,
      );
    } else if (lastFormalBlock == 1 && _completed.any((t) => !t.isPractice)) {
      await ParadigmEegSessionTracker.instance
          .recordBlockEndAndWriteManifest(blockIndex: 1);
    }

    final recordingPath = GlobalStates.instance.currentRecord?.storagePath;
    await RecordManager.instance.safeStopRecord();
    await Future.delayed(const Duration(milliseconds: 500));
    EasyLoading.show(status: widget.isInComboMode ? '保存数据中...' : '报告生成中...');

    final report = _buildReport();
    final eegBlocks = ParadigmEegSessionTracker.instance.blocks
        .map((block) => Map<String, dynamic>.from(block))
        .toList();
    final patientName = GuineaPigCtl.instance.getCurrentGuineaPig().data?.name;
    final patientId = report.guineaPigId;
    final eegMeta =
        ParadigmEegSessionTracker.instance.buildTrialsDataMetaExtension();
    String? localRecordId;

    if (patientId != null && patientId.isNotEmpty) {
      ParadigmEegSessionTracker.instance.setBehavioralRecordId(report.recordId);
      localRecordId = await _controller.saveToLocal(report);
      if (recordingPath != null && patientName != null) {
        await ParadigmEegSessionTracker.instance
            .writeSessionManifestTo(recordingPath);
        await _controller.saveToRecordingFolder(
          report,
          recordingPath,
          patientName,
          eegSessionMeta: eegMeta,
        );
      }
      await _controller.uploadToCloud(localRecordId, eegSessionMeta: eegMeta);
    }

    ParadigmDisplayEegResult? eegResult;
    String? eegProcessingError;
    if (!widget.isInComboMode) {
      try {
        final eegInput = await ParadigmEegCsvLoader.load(
          blocks: eegBlocks,
          trials: nbackTrialsToOnsets(report.trials),
          recordingPath: recordingPath,
          paradigmLabel: 'N-back',
        );
        eegResult = await ParadigmDisplayEegProcessor.processForReport(
          eegInput.eeg,
          eegInput.epochs,
          ParadigmDisplayEegProfile.nback,
        );
      } catch (error) {
        eegProcessingError = error.toString();
      }
    }

    ParadigmEegSessionTracker.instance.clear();

    if (EasyLoading.isShow) EasyLoading.dismiss();
    if (mounted) {
      if (widget.isInComboMode && widget.onCompleted != null) {
        final summary = report.summaryByCondition;
        final overallAccuracy = summary.isNotEmpty
            ? (summary.first.accuracyMean * 100).toStringAsFixed(1) + '%'
            : 'N/A';
        final data = <String, dynamic>{
          'paradigmId': 'nback',
          'sessionId': report.sessionId,
          'localRecordId': localRecordId,
          'eegBlockManifests': eegMeta['eegBlockManifests'],
          'name': 'N-Back 工作记忆',
          'totalTrials': report.formalTrials,
          'accuracy': overallAccuracy,
          'color': Colors.indigo,
          'metrics': {
            '正确率': overallAccuracy,
            '总试次': '${report.formalTrials}',
          },
        };
        final cb = widget.onCompleted;
        Navigator.of(context).pop();
        cb!(data);
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => NbackCombinedReportView(
              report: report,
              eegResult: eegResult,
              eegProcessingError: eegProcessingError,
              endReason: reason,
            ),
          ),
        );
      }
    }
  }

  NbackReportData _buildReport() {
    final startMs = _sessionStart!.millisecondsSinceEpoch;
    final trials = List<NbackTrialData>.from(_completed);
    return NbackReportData(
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
      summaryByCondition:
          NbackBehaviorController.computeSummaryByCondition(trials),
    );
  }

  double _stimulusFontSize(BuildContext context) {
    final shortest = MediaQuery.sizeOf(context).shortestSide;
    final scale = (shortest / 360.0).clamp(1.0, 1.6);
    return 96 * scale;
  }

  String _blockLabel(NbackTrialSpec? spec) {
    if (spec == null) return 'N-back';
    final progress = '${_completed.length}/${_schedule.length}';
    if (spec.isPractice) return '练习 ${spec.nLevel}-back · $progress';
    return 'Block ${spec.blockIndex} · ${spec.nLevel}-back · $progress';
  }

  static const Color _stageBg = AppStyle.bg;

  PreferredSizeWidget _buildStageAppBar(NbackTrialSpec? spec) {
    return AppBar(
      backgroundColor: _stageBg,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      title: Text(_blockLabel(spec),
          style: const TextStyle(fontSize: 14, color: AppStyle.textMain)),
      iconTheme: const IconThemeData(color: AppStyle.textMain),
      leading: IconButton(
        icon: const Icon(Icons.close),
        onPressed: () => _finishGame('用户退出'),
      ),
    );
  }

  /// 固定尺寸锚点：字母居中；注视/ISI 阶段不显示十字（仅空屏等待）。
  Widget _buildAnchoredStimulus(BuildContext context, NbackTrialSpec? spec) {
    const fg = AppStyle.textMain;
    final letterSize = _stimulusFontSize(context);
    final slotSize = letterSize * 1.15;

    Widget? content;
    if (_phase == _NbackPhase.stimulus && spec != null) {
      content = Text(
        spec.letter,
        style: TextStyle(
          fontSize: letterSize,
          fontWeight: FontWeight.bold,
          color: fg,
          height: 1,
        ),
      );
    }

    return Center(
      child: SizedBox(
        width: slotSize,
        height: slotSize,
        child: Center(child: content ?? const SizedBox.shrink()),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final spec = _currentSpec;

    if (_phase == _NbackPhase.blockRest) {
      return Scaffold(
        backgroundColor: _stageBg,
        appBar: _buildStageAppBar(spec),
        body: const Center(
          child: Text('Block 休息…',
              style: TextStyle(fontSize: 20, color: AppStyle.textMain)),
        ),
      );
    }

    if (_phase == _NbackPhase.levelCue) {
      return Scaffold(
        backgroundColor: _stageBg,
        appBar: _buildStageAppBar(spec),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _levelCueTitle ?? '',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: AppStyle.textMain,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  _levelCueBody ?? '',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 20,
                    height: 1.4,
                    color: AppStyle.textMain,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: _stageBg,
        appBar: _buildStageAppBar(spec),
        body: ColoredBox(
          color: _stageBg,
          child: Stack(
            fit: StackFit.expand,
            children: [
              _buildAnchoredStimulus(context, spec),
              if (_phase == _NbackPhase.iti &&
                  (_itiFeedback?.isNotEmpty ?? false))
                Positioned(
                  left: 24,
                  right: 24,
                  top: 12,
                  child: SafeArea(
                    bottom: false,
                    child: Text(
                      _itiFeedback!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: AppStyle.textMain,
                      ),
                    ),
                  ),
                ),
              if (_canRespond)
                Positioned(
                  left: 24,
                  right: 24,
                  bottom: 16,
                  child: SafeArea(
                    top: false,
                    child: SizedBox(
                      height: 52,
                      child: ElevatedButton.icon(
                        onPressed: _onMatchPress,
                        icon: const Icon(Icons.check_circle_outline),
                        label: const Text('匹配',
                            style: TextStyle(
                                fontSize: 20, fontWeight: FontWeight.bold)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppStyle.primaryBlue,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// 简要报告
// =============================================================================

class NbackReportView extends StatelessWidget {
  final NbackReportData report;
  final String endReason;

  const NbackReportView(
      {super.key, required this.report, required this.endReason});

  @override
  Widget build(BuildContext context) {
    final targetSummary = report.summaryByCondition
        .where((s) => s.condition == 'target')
        .toList();
    final targetRt = targetSummary.isEmpty ? null : targetSummary.first.rtMean;
    final targetAcc =
        targetSummary.isEmpty ? null : targetSummary.first.accuracyMean * 100;

    return ParadigmParticipantReportPage(
      taskTitle: 'N-back 工作记忆',
      domainLine: '评估持续注意与工作记忆更新，是认知神经科学经典范式',
      endReason: endReason,
      accentStart: const Color(0xFF4F46E5),
      accentEnd: const Color(0xFF3730A3),
      heroLabel: targetRt != null ? '目标试次平均反应时' : null,
      heroValue: targetRt != null ? '${targetRt.toStringAsFixed(0)} ms' : null,
      heroHint: targetRt != null
          ? ParadigmParticipantReportPage.rtEncouragement(targetRt)
          : null,
      summaryMetrics: [
        ParadigmReportMetric(
          label: '完成试次',
          value: '${report.totalTrials}',
          hint: '正式 ${report.formalTrials} · 练习 ${report.practiceTrials}',
          icon: Icons.checklist_rtl,
        ),
        if (targetAcc != null)
          ParadigmReportMetric(
            label: '目标判断正确率',
            value: '${targetAcc.toStringAsFixed(1)}%',
            hint:
                ParadigmParticipantReportPage.accuracyEncouragement(targetAcc),
            icon: Icons.memory_outlined,
            accent: const Color(0xFF4F46E5),
          ),
      ],
      sections: [
        buildConditionSummarySection(
          title: '分项表现',
          subtitle: '文献常用指标：各条件下正确率与反应时（RT）',
          rows: report.summaryByCondition.map((s) => (
                condition: s.condition,
                trialCount: s.trialCount,
                accuracyMean: s.accuracyMean,
                rtMean: s.rtMean,
              )),
        ),
      ],
      insightLines: const [
        '工作记忆负荷越高，对信息保持与更新要求越强，您的数据反映了个体差异。',
        '本任务与 fMRI / EEG 研究中常用的 N-back 设计一致，具有良好生态效度。',
      ],
      onDone: () => Navigator.pop(context),
    );
  }
}
