import 'dart:async';
import 'dart:math';

import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:flutter/material.dart';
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
import '../Common/Algorithms/paradigm_display_eeg.dart';
import '../Controller/swm_behavior_controller.dart';
import '../States/global_state.dart';
import 'swm_box_layout.dart';
import 'swm_combined_rpt.dart';
import 'swm_task_config.dart';

export 'swm_task_config.dart'
    show
        SwmTaskConfig,
        SwmPresets,
        SwmDifficultyScheduleMode,
        kSwmCantabCLevels;

class SwmPage extends StatelessWidget {
  const SwmPage({super.key});
  @override
  Widget build(BuildContext context) => const SwmConfigView();
}

class SwmConfigView extends StatefulWidget {
  const SwmConfigView({super.key});
  @override
  State<SwmConfigView> createState() => _SwmConfigViewState();
}

class _SwmConfigViewState extends State<SwmConfigView> {
  static const _paramsKey = 'swm_params';
  final SwmTaskConfig _config = SwmTaskConfig();
  late TextEditingController _customLevelsCtrl;

  @override
  void initState() {
    super.initState();
    _customLevelsCtrl =
        TextEditingController(text: _config.customDifficultyLevels.join(','));
    _loadParams();
  }

  @override
  void dispose() {
    _customLevelsCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadParams() async {
    final m = await GlobalState.getInstance()
        .loadGameParams(_paramsKey, _config.toJson());
    if (!mounted) return;
    setState(() {
      _config.applyPreset(SwmTaskConfig.fromJson(m));
      _customLevelsCtrl.text = _config.customDifficultyLevels.join(',');
    });
  }

  void _parseCustomLevels(String raw) {
    final parsed = raw
        .split(RegExp(r'[,，\s]+'))
        .map((s) => int.tryParse(s.trim()))
        .whereType<int>()
        .map((n) => n.clamp(2, 12))
        .toList();
    if (parsed.isEmpty) return;
    setState(() {
      _config.customDifficultyLevels = parsed.toSet().toList()..sort();
      _customLevelsCtrl.text = _config.customDifficultyLevels.join(',');
      _config.presetLabel = '';
    });
  }

  void _applyCantabCLevels() {
    setState(() {
      _config.customDifficultyLevels = List<int>.from(kSwmCantabCLevels);
      _customLevelsCtrl.text = _config.customDifficultyLevels.join(',');
      _config.difficultyScheduleMode = SwmDifficultyScheduleMode.customList;
      _config.trialsPerDifficultyLevel = 0;
      _config.presetLabel = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    final fromSetting = context.watch<GlobalState>().fromSetting;
    return Scaffold(
      appBar: AppBar(title: const Text('空间工作记忆 SWM 配置')),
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
              children: SwmPresets.all()
                  .map((p) => FilterChip(
                        label: Text(p.presetLabel),
                        selected: _config.presetLabel == p.presetLabel,
                        onSelected: (_) => setState(() {
                          _config.applyPreset(p);
                          _customLevelsCtrl.text =
                              _config.customDifficultyLevels.join(',');
                        }),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 12),
            ExpansionTile(
              title: const Text('箱数阶梯与 Block',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              initiallyExpanded: true,
              children: [
                _dropdown<SwmDifficultyScheduleMode>(
                  '安排模式',
                  _config.difficultyScheduleMode,
                  SwmDifficultyScheduleMode.values,
                  (m) => m == SwmDifficultyScheduleMode.gradient
                      ? '梯度（箱数递增）'
                      : m == SwmDifficultyScheduleMode.single
                          ? '固定箱数'
                          : '自定义列表',
                  (v) => setState(() {
                    _config.difficultyScheduleMode = v;
                    _config.presetLabel = '';
                  }),
                ),
                if (_config.difficultyScheduleMode ==
                    SwmDifficultyScheduleMode.gradient) ...[
                  _intSlider('最少箱数', _config.minDifficultyLevel, 2, 12, (v) {
                    setState(() {
                      _config.minDifficultyLevel = v;
                      _config.presetLabel = '';
                    });
                  }),
                  _intSlider('最多箱数', _config.maxDifficultyLevel, 2, 12, (v) {
                    setState(() {
                      _config.maxDifficultyLevel = v;
                      _config.presetLabel = '';
                    });
                  }),
                  _intSlider('每级增加箱数', _config.difficultyStep, 1, 3, (v) {
                    setState(() {
                      _config.difficultyStep = v;
                      _config.presetLabel = '';
                    });
                  }),
                  _intSlider('每级题数（0=自动 CANTAB）',
                      _config.trialsPerDifficultyLevel, 0, 12, (v) {
                    setState(() {
                      _config.trialsPerDifficultyLevel = v;
                      _config.presetLabel = '';
                    });
                  }),
                ],
                if (_config.difficultyScheduleMode ==
                    SwmDifficultyScheduleMode.single) ...[
                  _intSlider('固定箱数', _config.singleDifficultyLevel, 2, 12, (v) {
                    setState(() {
                      _config.singleDifficultyLevel = v;
                      _config.presetLabel = '';
                    });
                  }),
                  _intSlider('每 Block 题数', _config.singleTrialsPerBlock, 1, 20,
                      (v) {
                    setState(() {
                      _config.singleTrialsPerBlock = v;
                      _config.presetLabel = '';
                    });
                  }),
                ],
                if (_config.difficultyScheduleMode ==
                    SwmDifficultyScheduleMode.customList) ...[
                  Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    child: TextField(
                      controller: _customLevelsCtrl,
                      decoration: const InputDecoration(
                        labelText: '自定义箱数阶梯（逗号分隔，如 2,3,4,6,8）',
                        border: OutlineInputBorder(),
                      ),
                      onSubmitted: _parseCustomLevels,
                    ),
                  ),
                  Padding(
                    padding:
                        const EdgeInsets.only(left: 16, right: 16, bottom: 4),
                    child: Wrap(
                      spacing: 8,
                      children: [
                        TextButton(
                            onPressed: () =>
                                _parseCustomLevels(_customLevelsCtrl.text),
                            child: const Text('应用列表')),
                        TextButton(
                            onPressed: _applyCantabCLevels,
                            child: const Text('填入 C 组 2→8')),
                      ],
                    ),
                  ),
                  _intSlider('每级题数（0=自动 CANTAB）',
                      _config.trialsPerDifficultyLevel, 0, 12, (v) {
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
                    '每个 Block 重复一整条箱数阶梯 · 单 Block ${_config.trialsPerBlockLadder} 题 · 正式合计 ${_config.formalTrialCount} 题',
                    style:
                        const TextStyle(fontSize: 12, color: AppStyle.textSub),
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
                  _intSlider('练习箱数', _config.practiceBoxCount, 2, 6, (v) {
                    setState(() {
                      _config.practiceBoxCount = v;
                      _config.presetLabel = '';
                    });
                  }),
                  _intSlider('练习题数', _config.practiceTrials, 1, 6, (v) {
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
                  title: const Text('正式题显示反馈'),
                  value: _config.formalShowFeedback,
                  onChanged: (v) =>
                      setState(() => _config.formalShowFeedback = v),
                ),
                SwitchListTile(
                  title: const Text('正式题标出已出代币的箱'),
                  subtitle: const Text('关=剑桥标准（箱外观不变，靠记忆；再点记 between 错）'),
                  value: _config.formalMarkFoundBoxes,
                  onChanged: (v) => setState(() {
                    _config.formalMarkFoundBoxes = v;
                    _config.presetLabel = '';
                  }),
                ),
                SwitchListTile(
                  title: const Text('记录策略分'),
                  subtitle: const Text('找完一枚后首点若非「最小未出代币箱」则 +1'),
                  value: _config.enableStrategyScoring,
                  onChanged: (v) => setState(() {
                    _config.enableStrategyScoring = v;
                    _config.presetLabel = '';
                  }),
                ),
              ],
            ),
            ExpansionTile(
              title: const Text('箱位布局',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              children: [
                SwitchListTile(
                  title: const Text('固定箱位（CANTAB 标准）'),
                  subtitle: Text(
                    _config.useCantabFixedBoxLayout
                        ? '同色箱在屏幕上位置不变，仅代币换箱（推荐行为学/剑桥对齐）'
                        : '每题在左侧重新随机散布，记忆负荷高于原版',
                  ),
                  value: _config.useCantabFixedBoxLayout,
                  onChanged: (v) => setState(() {
                    _config.useCantabFixedBoxLayout = v;
                    _config.presetLabel = '';
                  }),
                ),
              ],
            ),
            ExpansionTile(
              title: const Text('时间与呈现',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              children: [
                _intSlider('注视点 (ms)', _config.fixationDurationMs, 300, 1500,
                    (v) {
                  setState(() => _config.fixationDurationMs = (v ~/ 100) * 100);
                }),
                _intSlider(
                    '单题时限 (ms，0=不限)', _config.problemTimeLimitMs, 0, 120000,
                    (v) {
                  setState(() {
                    _config.problemTimeLimitMs =
                        v <= 0 ? 0 : (v ~/ 5000) * 5000;
                    _config.presetLabel = '';
                  });
                }),
                _intSlider('代币飞入动画 (ms)', _config.tokenRevealMs, 200, 1200,
                    (v) {
                  setState(() => _config.tokenRevealMs = (v ~/ 50) * 50);
                }),
                _intSlider('题间 ISI (ms)', _config.isiDurationMs, 300, 2500,
                    (v) {
                  setState(() => _config.isiDurationMs = (v ~/ 100) * 100);
                }),
              ],
            ),
            const ExpansionTile(
              title: Text('EEG 打标点（文献建议）',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: Text(
                    '行为 JSON 写入 phaseMarkers（与 CSV timestamp_ms 对齐）：\n'
                    '· fixation_onset — 新题注视\n'
                    '· search_display_onset — 箱阵呈现（刺激锁时）\n'
                    '· first_touch_onset — 首次开箱（运动/决策起始）\n'
                    '· open_empty / token_found — 每次探索结果\n'
                    '· token_reveal_onset — 代币反馈窗\n'
                    '· next_search_onset — 找下一枚前的搜索段\n'
                    '· within_error / between_error — CANTAB 错误类型\n'
                    '· problem_end — 本题结束\n\n'
                    '前额 5 导：建议刺激锁 search_display；负荷分析可叠 next_search；'
                    '错误相关成分锁 within/between（试次需够多）。'
                    '参考：Owen et al. CANTAB SWM；Cambridge Cognition 手册。',
                    style: TextStyle(
                        fontSize: 12, color: AppStyle.textSub, height: 1.45),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: () async {
                  await GlobalState.getInstance()
                      .saveGameParams(_paramsKey, _config.toJson());
                  if (!context.mounted) return;
                  if (fromSetting) {
                    context.pop();
                  } else {
                    context.push('/swm_tutorial_view', extra: _config);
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
              style: const TextStyle(color: AppStyle.textSub, height: 1.4)),
          Text(
            '≈ ${_config.estimatedDurationMinutes().toStringAsFixed(1)} 分钟 · 剑桥箱内搜索，无预览亮格',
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
              style:
                  const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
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

class SwmTutorialView extends StatelessWidget {
  final SwmTaskConfig config;
  final bool isInComboMode;
  final void Function(Map<String, dynamic> data)? onCompleted;
  final String? teachingVideoAsset;
  final String? startButtonLabel;
  final bool previewOnly;

  const SwmTutorialView({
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
      gamePage: SwmGameEngine(
        config: config,
        isInComboMode: isInComboMode,
        onCompleted: onCompleted,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ParadigmTutorialPage(
      automaticallyImplyLeading: !isInComboMode,
      startButtonLabel:
          startButtonLabel ?? (isInComboMode ? '进入范式练习和范式' : '开始测评'),
      deferLeadOffGateToVideo:
          teachingVideoAsset != null && teachingVideoAsset!.isNotEmpty,
      title: '空间工作记忆（剑桥版）',
      subtitle: '彩色箱子分布在左侧，右侧有一列空槽。请用排除法找代币，不要事先看到答案。',
      steps: [
        '每一题开始前短暂出现「+」。',
        '左侧出现若干彩色箱子（数量会随难度增加），右侧是空槽列。',
        if (config.useCantabFixedBoxLayout)
          '当前使用固定研究布局：同一箱数下箱位保持不变。'
        else
          '当前按公开的剑桥式研究方法：每一题箱子的位置和颜色都会变化，避免形成固定位置策略。',
        '点击箱子打开：有代币则飞入右侧列；若没有，该箱在本轮搜索中会显示为空箱。',
        '每找到一枚新代币后，会开始找下一枚——先前开过的空箱会重新关好，里面也可能藏着下一枚代币。',
        '同一轮搜索里，再点已确认过的空箱算 within 错误；再点曾经出过代币的箱算 between 错误。',
        if (config.formalMarkFoundBoxes)
          '正式题会在已出代币的箱上显示标记（非剑桥默认）。'
        else
          '正式题里已出代币的箱看起来与其它关着的箱一样，必须自己记住；乱点会记 between 错误。',
        '右侧代币列只显示已找到几枚，不显示是哪几个箱找到的。',
        '每箱最多一枚代币；找齐本题所有代币后进入下一题。',
        '尽量每轮从同一个位置开始，再按固定顺序搜索；使用的起始箱越少，策略分越低。',
        if (config.problemTimeLimitMs <= 0)
          '本题不限时，想清楚再点。'
        else
          '每题限时约 ${ParadigmTutorialCopy.durationMs(config.problemTimeLimitMs)}。',
        ParadigmTutorialCopy.practiceThenFormal(
          enablePractice: config.enablePractice,
          practiceCount: config.practiceTrials,
          formalCount: config.formalTrialCount,
          unit: '题',
        ),
      ],
      tip: '没有「先亮格子让你记」这一步；必须靠搜索与记住哪些箱已经开过。',
      onStart: _start,
    );
  }
}

enum _SwmPhase { fixation, search, tokenFly, iti }

enum _BoxVisual { closed, empty, tokenFound }

class SwmGameEngine extends StatefulWidget {
  final SwmTaskConfig config;
  final bool isInComboMode;
  final void Function(Map<String, dynamic> data)? onCompleted;

  const SwmGameEngine({
    super.key,
    required this.config,
    this.isInComboMode = false,
    this.onCompleted,
  });
  @override
  State<SwmGameEngine> createState() => _SwmGameEngineState();
}

class _SwmGameEngineState extends State<SwmGameEngine> {
  late final List<SwmTrialSpec> _schedule;
  late Random _problemRng;
  int _idx = 0;
  bool _active = true;
  _SwmPhase _phase = _SwmPhase.fixation;
  SwmTrialSpec? _spec;
  Timer? _timer;
  double _frameMs = 16.67;

  DateTime? _fixationOnset;
  DateTime? _searchDisplayOnset;
  DateTime? _firstTouchOnset;
  final List<SwmPhaseMarker> _phaseMarkers = [];
  int _lastBlock = 0;

  final _trials = <SwmTrialData>[];
  final _ctrl = SwmBehaviorController();
  late final DateTime _sessionStart;
  late final Map<String, dynamic> _sessionMeta;

  // Per-problem CANTAB state
  final Set<int> _tokenFoundBoxes = {};

  /// 当前这枚代币的搜索中，已确认为空的箱（找到下一枚后清空，空箱可再开）。
  final Set<int> _emptyThisSearch = {};
  int? _hiddenTokenBox;
  int _tokensInColumn = 0;
  int _withinErrors = 0;
  int _betweenErrors = 0;
  int _doubleErrors = 0;
  int _strategyScore = 0;
  bool _awaitingFirstTapAfterToken = false;
  final List<SwmTouchRecord> _touchLog = [];
  final List<int> _tokenBoxSequence = [];
  final List<int> _searchStartBoxes = [];
  final Map<int, _BoxVisual> _boxVisual = {};

  int? _flyingFromBox;
  int _flyingToSlot = -1;

  @override
  void initState() {
    super.initState();
    _sessionStart = DateTime.now();
    _frameMs = ParadigmGameHelpers.detectFrameCompensationMs();
    _schedule = widget.config.buildFullSchedule();
    ParadigmEegSessionTracker.instance.startSession(
      paradigmName: 'SWM',
      sessionId: _sessionStart.millisecondsSinceEpoch.toString(),
      totalBlocks: widget.config.totalBlocks,
      guineaPigId: GuineaPigCtl.instance.getCurrentGuineaPig().data?.id,
    );
    _sessionMeta = {
      'paradigmName': 'SWM',
      'paradigmFamily': 'CANTAB_SWM',
      'paradigmVersion': '2.2',
      'schemaVersion': 2,
      'presetLabel': widget.config.presetLabel,
      'scheduleSummary': widget.config.scheduleSummary,
      'useCantabFixedBoxLayout': widget.config.useCantabFixedBoxLayout,
      'formalMarkFoundBoxes': widget.config.formalMarkFoundBoxes,
      'normativeComparisonEligible': false,
      'methodComparisonEligible': true,
      'strategyDefinition': 'distinct_search_start_boxes',
    };
    WidgetsBinding.instance.addPostFrameCallback((_) => _nextProblem());
  }

  @override
  void dispose() {
    _active = false;
    _timer?.cancel();
    super.dispose();
  }

  int _epoch(DateTime? t) => ParadigmGameHelpers.compensatedEpoch(t, _frameMs);

  /// 练习可标出已出代币箱；正式默认不标（剑桥：外观与其它关箱相同，靠记忆）。
  bool _showFoundBoxMarker() {
    final spec = _spec;
    if (spec == null) return false;
    if (spec.isPractice) return true;
    return widget.config.formalMarkFoundBoxes;
  }

  void _markPhase(String phase, DateTime time, {Map<String, dynamic>? meta}) {
    _phaseMarkers.add(SwmPhaseMarker(
      phase: phase,
      onsetMs: _epoch(time),
      meta: meta,
    ));
  }

  /// 下一枚代币藏在「尚未贡献代币」的任一箱中（含先前开过但为空的箱）。
  void _placeNextToken() {
    final eligible = List.generate(_spec!.boxCount, (i) => i)
        .where((i) => !_tokenFoundBoxes.contains(i))
        .toList();
    if (eligible.isEmpty) {
      _hiddenTokenBox = null;
      return;
    }
    _hiddenTokenBox = eligible[_problemRng.nextInt(eligible.length)];
  }

  void _resetProblemState() {
    _problemRng =
        Random(_spec?.trialSeed ?? DateTime.now().millisecondsSinceEpoch);
    _emptyThisSearch.clear();
    _tokenFoundBoxes.clear();
    _boxVisual.clear();
    _touchLog.clear();
    _tokenBoxSequence.clear();
    _searchStartBoxes.clear();
    _phaseMarkers.clear();
    _firstTouchOnset = null;
    _searchDisplayOnset = null;
    _tokensInColumn = 0;
    _withinErrors = 0;
    _betweenErrors = 0;
    _doubleErrors = 0;
    _strategyScore = 0;
    _awaitingFirstTapAfterToken = true;
    _flyingFromBox = null;
    _flyingToSlot = -1;
    for (var i = 0; i < (_spec?.boxCount ?? 0); i++) {
      _boxVisual[i] = _BoxVisual.closed;
    }
    _placeNextToken();
  }

  Future<void> _nextProblem() async {
    if (!_active || !mounted) return;
    if (_idx >= _schedule.length) {
      await _finish('完成');
      return;
    }
    final spec = _schedule[_idx];
    if (_idx > 0) {
      final prev = _schedule[_idx - 1];
      if (!prev.isPractice &&
          !spec.isPractice &&
          spec.blockIndex > prev.blockIndex) {
        await ParadigmGameHelpers.onFormalBlockBoundary(
          context: context,
          completedBlockIndex: prev.blockIndex,
          isActive: () => _active,
        );
      }
    }
    _spec = spec;
    _fixationOnset = _searchDisplayOnset = null;
    _resetProblemState();
    setState(() => _phase = _SwmPhase.fixation);
    ParadigmGameHelpers.stampOnset((t) {
      _fixationOnset = t;
      _markPhase('fixation_onset', t);
    });
    _timer?.cancel();
    _timer = Timer(
        Duration(milliseconds: widget.config.fixationDurationMs), _startSearch);
  }

  void _startSearch() {
    if (!_active || !mounted || _spec == null) return;
    setState(() => _phase = _SwmPhase.search);
    ParadigmGameHelpers.stampOnset((t) {
      _searchDisplayOnset = t;
      _markPhase('search_display_onset', t,
          meta: {'boxCount': _spec!.boxCount});
    });
    _timer?.cancel();
    final limit = widget.config.problemTimeLimitMs;
    if (limit > 0) {
      _timer = Timer(Duration(milliseconds: limit), () {
        if (_phase == _SwmPhase.search) {
          _endProblem(completed: false, timedOut: true);
        }
      });
    }
  }

  void _logTouch(int boxIndex, String outcome, {bool isSearchStart = false}) {
    _touchLog.add(SwmTouchRecord(
      boxIndex: boxIndex,
      timestampMs: DateTime.now().millisecondsSinceEpoch,
      outcome: outcome,
      searchIndex: _tokensInColumn,
      tokenIndex: _tokensInColumn,
      isSearchStart: isSearchStart,
    ));
  }

  void _onBoxTap(int boxIndex) {
    if (_phase != _SwmPhase.search || _spec == null) return;
    if (_firstTouchOnset == null) {
      final now = DateTime.now();
      _firstTouchOnset = now;
      _markPhase('first_touch_onset', now);
    }

    final isSearchStart = _awaitingFirstTapAfterToken;
    if (isSearchStart) {
      _searchStartBoxes.add(boxIndex);
      _strategyScore = widget.config.enableStrategyScoring
          ? swmStrategyDistinctStartCount(_searchStartBoxes)
          : 0;
      _awaitingFirstTapAfterToken = false;
      _markPhase('search_start', DateTime.now(), meta: {
        'searchIndex': _tokensInColumn,
        'boxIndex': boxIndex,
      });
    }

    if (_tokenFoundBoxes.contains(boxIndex)) {
      _betweenErrors++;
      final isDouble = _emptyThisSearch.contains(boxIndex);
      if (isDouble) {
        _withinErrors++;
        _doubleErrors++;
      } else {
        _emptyThisSearch.add(boxIndex);
      }
      _boxVisual[boxIndex] = _BoxVisual.empty;
      _logTouch(boxIndex, isDouble ? 'double_error' : 'between_error',
          isSearchStart: isSearchStart);
      _markPhase(isDouble ? 'double_error' : 'between_error', DateTime.now(),
          meta: {
            'boxIndex': boxIndex,
            'searchIndex': _tokensInColumn,
          });
      _showFb('该箱已找到过代币');
      setState(() {});
      return;
    }

    if (_emptyThisSearch.contains(boxIndex)) {
      _withinErrors++;
      _logTouch(boxIndex, 'within_error', isSearchStart: isSearchStart);
      _markPhase('within_error', DateTime.now(), meta: {'boxIndex': boxIndex});
      _showFb('本枚搜索中已是空箱');
      setState(() {});
      return;
    }

    if (boxIndex == _hiddenTokenBox) {
      _logTouch(boxIndex, 'found_token', isSearchStart: isSearchStart);
      _markPhase('token_found', DateTime.now(), meta: {
        'boxIndex': boxIndex,
        'tokenIndex': _tokensInColumn,
      });
      _tokenFoundBoxes.add(boxIndex);
      _tokenBoxSequence.add(boxIndex);
      _boxVisual[boxIndex] =
          _showFoundBoxMarker() ? _BoxVisual.tokenFound : _BoxVisual.closed;
      _tokensInColumn++;
      _flyingFromBox = boxIndex;
      _flyingToSlot = _tokensInColumn - 1;
      setState(() => _phase = _SwmPhase.tokenFly);
      _timer?.cancel();
      ParadigmGameHelpers.stampOnset((t) {
        _markPhase('token_reveal_onset', t, meta: {
          'tokenIndex': _tokensInColumn - 1,
          'boxIndex': boxIndex,
        });
        _timer = Timer(
          Duration(milliseconds: widget.config.tokenRevealMs),
          _afterTokenPlaced,
        );
      });
    } else {
      _emptyThisSearch.add(boxIndex);
      _boxVisual[boxIndex] = _BoxVisual.empty;
      _logTouch(boxIndex, 'open_empty', isSearchStart: isSearchStart);
      _markPhase('open_empty', DateTime.now(), meta: {'boxIndex': boxIndex});
      setState(() {});
    }
  }

  /// 找到一枚后开启新一轮搜索：清空「本枚空箱」记忆，未出代币的箱恢复可点击。
  void _beginNextTokenSearch() {
    _emptyThisSearch.clear();
    for (var i = 0; i < _spec!.boxCount; i++) {
      if (!_tokenFoundBoxes.contains(i)) {
        _boxVisual[i] = _BoxVisual.closed;
      }
    }
    _placeNextToken();
    _awaitingFirstTapAfterToken = true;
  }

  void _afterTokenPlaced() {
    if (!_active || _spec == null) return;
    _flyingFromBox = null;
    if (_tokensInColumn >= _spec!.tokensRequired) {
      _endProblem(completed: true, timedOut: false);
      return;
    }
    _beginNextTokenSearch();
    setState(() => _phase = _SwmPhase.search);
    ParadigmGameHelpers.stampOnset((t) {
      _markPhase('next_search_onset', t, meta: {
        'searchIndex': _tokensInColumn,
      });
    });
  }

  void _showFb(String msg) {
    final fb = _spec!.isPractice
        ? widget.config.practiceShowFeedback
        : widget.config.formalShowFeedback;
    if (fb) {
      ParadigmGameHelpers.showPracticeFeedback(
        msg,
        interStimulusGapMs: widget.config.isiDurationMs,
      );
    }
  }

  void _endProblem({required bool completed, required bool timedOut}) {
    if (!_active || _spec == null) return;
    _timer?.cancel();
    final spec = _spec!;
    final end = DateTime.now();
    _markPhase('problem_end', end, meta: {
      'completed': completed,
      'timedOut': timedOut,
      'tokensFound': _tokensInColumn,
    });
    final searchStart = _searchDisplayOnset ?? _firstTouchOnset ?? end;
    _trials.add(SwmTrialData(
      trialIndex: _trials.length,
      blockIndex: spec.blockIndex,
      problemIndex: spec.problemIndex,
      isPractice: spec.isPractice,
      boxCount: spec.boxCount,
      tokensRequired: spec.tokensRequired,
      tokensFound: _tokensInColumn,
      withinErrors: _withinErrors,
      betweenErrors: _betweenErrors,
      doubleErrors: _doubleErrors,
      strategyScore: _strategyScore,
      completed: completed,
      timedOut: timedOut,
      fixationOnset: _epoch(_fixationOnset),
      searchDisplayOnset: _epoch(_searchDisplayOnset ?? searchStart),
      firstTouchOnset:
          _firstTouchOnset != null ? _epoch(_firstTouchOnset) : null,
      trialEnd: _epoch(end),
      durationMs: end.difference(searchStart).inMilliseconds,
      trialSeed: spec.trialSeed,
      touches: List<SwmTouchRecord>.from(_touchLog),
      phaseMarkers: List<SwmPhaseMarker>.from(_phaseMarkers),
      boxPositions: spec.boxPositions
          .map((p) => <double>[p.dx, p.dy])
          .toList(growable: false),
      boxColorsArgb: spec.boxColors.map((c) => c.value).toList(growable: false),
      tokenBoxSequence: List<int>.from(_tokenBoxSequence),
      searchStartBoxes: List<int>.from(_searchStartBoxes),
    ));
    if (!spec.isPractice) _lastBlock = spec.blockIndex;
    _showFb(completed ? '本题完成' : (timedOut ? '超时' : '未完成'));
    _idx++;
    setState(() => _phase = _SwmPhase.iti);
    _timer = Timer(
        Duration(milliseconds: widget.config.isiDurationMs), _nextProblem);
  }

  Future<void> _finish(String reason) async {
    if (!_active) return;
    _active = false;
    _timer?.cancel();
    if (_lastBlock > 0) {
      await ParadigmEegSessionTracker.instance
          .recordBlockEndAndWriteManifest(blockIndex: _lastBlock);
    } else if (_trials.any((t) => !t.isPractice)) {
      await ParadigmEegSessionTracker.instance
          .recordBlockEndAndWriteManifest(blockIndex: 1);
    }
    final recPath = GlobalStates.instance.currentRecord?.storagePath;
    await RecordManager.instance.safeStopRecord();
    EasyLoading.show(status: widget.isInComboMode ? '保存数据中...' : '报告生成中...');
    final report = SwmBehaviorController.buildReport(
      recordId: DateTime.now().millisecondsSinceEpoch.toString(),
      guineaPigId: GuineaPigCtl.instance.getCurrentGuineaPig().data?.id,
      sessionId: _sessionStart.millisecondsSinceEpoch.toString(),
      startTime: _sessionStart.millisecondsSinceEpoch,
      endTime: DateTime.now().millisecondsSinceEpoch,
      sessionMeta: {..._sessionMeta, 'endReason': reason},
      trials: _trials,
    );
    final pid = report.guineaPigId;
    final eegBlocks = ParadigmEegSessionTracker.instance.blocks
        .map((block) => Map<String, dynamic>.from(block))
        .toList();
    final eegMeta =
        ParadigmEegSessionTracker.instance.buildTrialsDataMetaExtension();
    String? localRecordId;
    if (pid != null && pid.isNotEmpty) {
      ParadigmEegSessionTracker.instance.setBehavioralRecordId(report.recordId);
      localRecordId = await _ctrl.saveToLocal(report);
      final name = GuineaPigCtl.instance.getCurrentGuineaPig().data?.name;
      if (recPath != null && name != null) {
        await ParadigmEegSessionTracker.instance
            .writeSessionManifestTo(recPath);
        await _ctrl.saveToRecordingFolder(report, recPath, name,
            eegSessionMeta: eegMeta);
      }
      await _ctrl.uploadToCloud(localRecordId, eegSessionMeta: eegMeta);
    }

    ParadigmDisplayEegResult? eegResult;
    String? eegProcessingError;
    if (!widget.isInComboMode) {
      try {
        final eegInput = await ParadigmEegCsvLoader.load(
          blocks: eegBlocks,
          trials: swmTrialsToOnsets(report.trials),
          recordingPath: recPath,
          paradigmLabel: 'SWM',
        );
        eegResult = await ParadigmDisplayEegProcessor.processForReport(
          eegInput.eeg,
          eegInput.epochs,
          ParadigmDisplayEegProfile.swm,
        );
      } catch (error) {
        eegProcessingError = error.toString();
      }
    }

    ParadigmEegSessionTracker.instance.clear();
    if (EasyLoading.isShow) EasyLoading.dismiss();
    if (mounted) {
      if (widget.isInComboMode && widget.onCompleted != null) {
        final data = <String, dynamic>{
          'paradigmId': 'swm',
          'sessionId': report.sessionId,
          'localRecordId': localRecordId,
          'eegBlockManifests': eegMeta['eegBlockManifests'],
          'name': 'SWM 空间工作记忆',
          'totalTrials': report.formalTrials,
          'accuracy': report.completionRate == null
              ? 'N/A'
              : '${(report.completionRate! * 100).toStringAsFixed(1)}%',
          'color': const Color(0xFF00897B),
          'metrics': {
            '完成率': report.completionRate == null
                ? 'N/A'
                : '${(report.completionRate! * 100).toStringAsFixed(1)}%',
            'Within错误': report.meanWithinErrors?.toStringAsFixed(2) ?? 'N/A',
            'Between错误': report.meanBetweenErrors?.toStringAsFixed(2) ?? 'N/A',
          },
        };
        final cb = widget.onCompleted;
        Navigator.of(context).pop();
        cb!(data);
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => SwmCombinedReportView(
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

  Widget _buildSearchArea(SwmTrialSpec spec, BoxConstraints area) {
    final searchW = area.maxWidth * 0.68;
    final searchH = area.maxHeight;
    final boxPx = (searchW * SwmBoxLayout.boxSizeNorm).clamp(36.0, 72.0);
    const margin = 0.10;

    double boxLeft(int i) {
      final a = SwmBoxLayout.anchorInArea(spec.boxPositions[i], margin);
      return a.dx * searchW - boxPx / 2;
    }

    double boxTop(int i) {
      final a = SwmBoxLayout.anchorInArea(spec.boxPositions[i], margin);
      return a.dy * searchH - boxPx / 2;
    }

    Offset boxCenter(int i) =>
        Offset(boxLeft(i) + boxPx / 2, boxTop(i) + boxPx / 2);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: searchW,
          height: searchH,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              for (var i = 0; i < spec.boxCount; i++)
                Positioned(
                  left: boxLeft(i),
                  top: boxTop(i),
                  child: _buildBox(i, spec, boxPx),
                ),
              if (_phase == _SwmPhase.tokenFly && _flyingFromBox != null)
                _buildFlyingToken(boxCenter(_flyingFromBox!)),
            ],
          ),
        ),
        Expanded(child: _buildTokenColumn(spec)),
      ],
    );
  }

  Widget _buildBox(int index, SwmTrialSpec spec, double boxPx) {
    var visual = _boxVisual[index] ?? _BoxVisual.closed;
    if (visual == _BoxVisual.tokenFound && !_showFoundBoxMarker()) {
      visual = _BoxVisual.closed;
    }
    final color = spec.boxColors[index];
    final canTap = _phase == _SwmPhase.search;

    Color fill;
    Widget? center;
    switch (visual) {
      case _BoxVisual.closed:
        fill = color;
        center = null;
        break;
      case _BoxVisual.empty:
        fill = color.withOpacity(0.35);
        center =
            Icon(Icons.close, color: Colors.grey.shade700, size: boxPx * 0.35);
        break;
      case _BoxVisual.tokenFound:
        fill = color.withOpacity(0.45);
        center = Icon(Icons.check_circle,
            color: Colors.amber.shade800, size: boxPx * 0.38);
        break;
    }

    return Material(
      elevation: visual == _BoxVisual.closed ? 3 : 1,
      borderRadius: BorderRadius.circular(6),
      color: fill,
      child: InkWell(
        onTap: canTap ? () => _onBoxTap(index) : null,
        borderRadius: BorderRadius.circular(6),
        child: SizedBox(
          width: boxPx,
          height: boxPx,
          child: Center(child: center),
        ),
      ),
    );
  }

  Widget _buildFlyingToken(Offset center) {
    const tokenSize = 28.0;
    return Positioned(
      left: center.dx - tokenSize / 2,
      top: center.dy - tokenSize / 2,
      child: Container(
        width: tokenSize,
        height: tokenSize,
        decoration:
            const BoxDecoration(color: Colors.amber, shape: BoxShape.circle),
        child: const Icon(Icons.circle, color: Colors.white, size: 12),
      ),
    );
  }

  Widget _buildTokenColumn(SwmTrialSpec spec) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Text('代币列',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        const SizedBox(height: 12),
        ...List.generate(spec.boxCount, (slot) {
          final filled = slot < _tokensInColumn;
          final highlight =
              _flyingToSlot == slot && _phase == _SwmPhase.tokenFly;
          return Container(
            margin: const EdgeInsets.symmetric(vertical: 4),
            width: 48,
            height: 40,
            decoration: BoxDecoration(
              border: Border.all(
                color: highlight ? Colors.amber : Colors.grey.shade500,
                width: highlight ? 2.5 : 1.2,
              ),
              borderRadius: BorderRadius.circular(6),
              color: filled ? Colors.amber.shade100 : Colors.grey.shade200,
            ),
            child: Center(
              child: filled
                  ? Container(
                      width: 22,
                      height: 22,
                      decoration: const BoxDecoration(
                          color: Colors.amber, shape: BoxShape.circle),
                    )
                  : null,
            ),
          );
        }),
        const SizedBox(height: 8),
        Text('$_tokensInColumn/${spec.tokensRequired}',
            style: const TextStyle(color: AppStyle.textSub)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final spec = _spec;
    return PopScope(
      canPop: false,
      child: Scaffold(
        appBar: AppBar(
          title: Text(spec == null
              ? 'SWM'
              : '${spec.isPractice ? "练习" : "第 ${spec.blockIndex} 段"} · ${_idx + 1}/${_schedule.length}'),
          leading: IconButton(
              icon: const Icon(Icons.close), onPressed: () => _finish('退出')),
        ),
        body: spec == null
            ? const Center(child: CircularProgressIndicator())
            : LayoutBuilder(
                builder: (context, constraints) {
                  if (_phase == _SwmPhase.fixation) {
                    return const Center(
                        child: Text('+', style: TextStyle(fontSize: 56)));
                  }
                  if (_phase == _SwmPhase.iti) {
                    return const SizedBox();
                  }
                  return Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '点击箱子找代币（已找到 $_tokensInColumn/${spec.tokensRequired}）'
                          '${_withinErrors + _betweenErrors > 0 ? " · 错${_withinErrors + _betweenErrors}次" : ""}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        Expanded(
                          child: LayoutBuilder(
                            builder: (context, area) =>
                                _buildSearchArea(spec, area),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
      ),
    );
  }
}
