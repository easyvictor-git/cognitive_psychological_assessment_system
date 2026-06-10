import 'dart:async';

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
import '../Widget/paradigm_config_widgets.dart';
import '../Widget/paradigm_tutorial_page.dart';
import '../Widget/paradigm_participant_report.dart';
import '../Controller/soc_behavior_controller.dart';
import '../States/global_state.dart';
import 'soc_ball_stacks.dart';
import 'soc_task_config.dart';

export 'soc_task_config.dart' show SocTaskConfig, SocPresets, kSocProblems;

class SocPage extends StatelessWidget {
  const SocPage({super.key});
  @override
  Widget build(BuildContext context) => const SocConfigView();
}

class SocConfigView extends StatefulWidget {
  const SocConfigView({super.key});
  @override
  State<SocConfigView> createState() => _SocConfigViewState();
}

class _SocConfigViewState extends State<SocConfigView> {
  static const _paramsKey = 'soc_params';
  final SocTaskConfig _config = SocTaskConfig();

  @override
  void initState() {
    super.initState();
    _loadParams();
  }

  Future<void> _loadParams() async {
    final m = await GlobalState.getInstance().loadGameParams(_paramsKey, _config.toJson());
    if (!mounted) return;
    setState(() => _config.applyPreset(SocTaskConfig.fromJson(m)));
  }

  @override
  Widget build(BuildContext context) {
    final fromSetting = context.watch<GlobalState>().fromSetting;
    final totalTrials = _config.buildFullSchedule().length;
    return Scaffold(
      appBar: AppBar(title: const Text('剑桥袜带 SOC 配置')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: AppStyle.cardDecoration,
              width: double.infinity,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_config.presetLabel.isEmpty ? '自定义' : _config.presetLabel,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text(_config.scheduleSummary, style: const TextStyle(color: AppStyle.textSub, height: 1.4)),
                  const SizedBox(height: 6),
                  Text(
                    '合计约 $totalTrials 题 · 预估 ${_config.estimatedDurationMinutes} 分钟',
                    style: const TextStyle(fontSize: 12, color: AppStyle.textSub),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Text('推荐预设', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: SocPresets.all()
                  .map((p) => FilterChip(
                        label: Text(p.presetLabel),
                        selected: _config.presetLabel == p.presetLabel,
                        onSelected: (_) => setState(() => _config.applyPreset(p)),
                      ))
                  .toList(),
            ),
            ExpansionTile(
              title: const Text('CANTAB 题表与 Block', style: TextStyle(fontWeight: FontWeight.bold)),
              initiallyExpanded: true,
              children: [
                SwitchListTile(
                  title: const Text('CANTAB C 组排期'),
                  subtitle: Text(
                    _config.useCantabSchedule
                        ? '步数 $kSocCantabMinMovesMin–$kSocCantabMinMovesMax · ${socCantabCProblems().length} 题 × ${_config.repsPerProblem} 次'
                        : '12 题简化表 · 每 Block ${_config.singleTrialsPerBlock} 题',
                  ),
                  value: _config.useCantabSchedule,
                  onChanged: (v) => setState(() {
                    _config.useCantabSchedule = v;
                    _config.presetLabel = '';
                  }),
                ),
                if (_config.useCantabSchedule)
                  paradigmConfigIntSlider(
                    label: '每题重复次数',
                    value: _config.repsPerProblem,
                    min: 1,
                    max: 12,
                    onChanged: (v) => setState(() {
                      _config.repsPerProblem = v;
                      _config.presetLabel = '';
                    }),
                  )
                else
                  paradigmConfigIntSlider(
                    label: '每 Block 题数',
                    value: _config.singleTrialsPerBlock,
                    min: 1,
                    max: 12,
                    onChanged: (v) => setState(() {
                      _config.singleTrialsPerBlock = v;
                      _config.presetLabel = '';
                    }),
                  ),
                paradigmConfigIntSlider(
                  label: '正式 Block 数',
                  value: _config.totalBlocks,
                  min: 1,
                  max: 4,
                  onChanged: (v) => setState(() {
                    _config.totalBlocks = v;
                    _config.presetLabel = '';
                  }),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Text(
                    '正式 ${_config.formalTrialCount} 题 · 单 Block ${_config.trialsPerBlockLadder} 题',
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
                if (_config.enablePractice)
                  paradigmConfigIntSlider(
                    label: '练习题数',
                    value: _config.practiceTrials,
                    min: 1,
                    max: 6,
                    onChanged: (v) => setState(() {
                      _config.practiceTrials = v;
                      _config.presetLabel = '';
                    }),
                  ),
                SwitchListTile(
                  title: const Text('练习显示反馈'),
                  value: _config.practiceShowFeedback,
                  onChanged: (v) => setState(() => _config.practiceShowFeedback = v),
                ),
                SwitchListTile(
                  title: const Text('正式题显示反馈'),
                  value: _config.formalShowFeedback,
                  onChanged: (v) => setState(() => _config.formalShowFeedback = v),
                ),
                SwitchListTile(
                  title: const Text('袜袋容量限制（伦敦塔规则）'),
                  subtitle: const Text('较大球不能压在较小球上；非法落子不计步'),
                  value: _config.enforceHanoiRules,
                  onChanged: (v) => setState(() {
                    _config.enforceHanoiRules = v;
                    _config.presetLabel = '';
                  }),
                ),
              ],
            ),
            ExpansionTile(
              title: const Text('时间与呈现', style: TextStyle(fontWeight: FontWeight.bold)),
              children: [
                paradigmConfigIntSlider(
                  label: '注视点 (ms)',
                  value: _config.fixationDurationMs,
                  min: 300,
                  max: 1500,
                  step: 100,
                  onChanged: (v) => setState(() => _config.fixationDurationMs = v),
                ),
                paradigmConfigIntSlider(
                  label: '单题时限 (0=不限)',
                  value: _config.responseWindowMs,
                  min: 0,
                  max: 300000,
                  step: 5000,
                  onChanged: (v) => setState(() {
                    _config.responseWindowMs = v;
                    _config.presetLabel = '';
                  }),
                ),
                paradigmConfigIntSlider(
                  label: '题间 ISI (ms)',
                  value: _config.isiDurationMs,
                  min: 300,
                  max: 2500,
                  step: 100,
                  onChanged: (v) => setState(() => _config.isiDurationMs = v),
                ),
              ],
            ),
            paradigmConfigEegMarkersTile(markerLines: const [
              'fixation_onset — 注视点',
              'problem_onset — 三根柱与目标呈现',
              'peg_select — 选中源柱',
              'move — 合法落子',
              'illegal_move — 袜袋已满或叠放非法',
              'problem_solved — 摆成目标',
              'problem_end — 本题结束（含超时/跳过）',
            ]),
            const SizedBox(height: 16),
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
                    context.push('/soc_tutorial_view', extra: _config);
                  }
                },
                style: ElevatedButton.styleFrom(backgroundColor: AppStyle.primaryBlue, foregroundColor: Colors.white),
                child: Text(fromSetting ? '保存配置' : '下一步：说明'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SocTutorialView extends StatelessWidget {
  final SocTaskConfig config;
  const SocTutorialView({super.key, required this.config});

  Future<void> _start(BuildContext context) async {
    await startParadigmFromTutorial(context, gamePage: SocGameEngine(config: config));
  }

  @override
  Widget build(BuildContext context) {
    return ParadigmTutorialPage(
      title: '剑桥袜带',
      subtitle: '上半部是目标排列，下半部拖动红绿蓝彩球，摆成与目标相同。',
      steps: [
        '上方三根袜袋深度不同（左 1 球、中 2 球、右 3 球），显示目标彩球排列。',
        '下方操作区：先点有球的袜袋选中，再点目标袜袋，移动最上面那颗球。',
        '每次只能移动最上层一球，且不能超过该袜袋容量（默认按伦敦塔规则，不叠大小）。',
        '下半部摆成与上半部完全一致即完成；步数越少越好。',
        if (config.responseWindowMs <= 0) '每题不限时，可以慢慢想。' else '每题请在${ParadigmTutorialCopy.durationMs(config.responseWindowMs)}内完成。',
        ParadigmTutorialCopy.practiceThenFormal(
          enablePractice: config.enablePractice,
          practiceCount: config.practiceTrials,
          formalCount: config.formalTrialCount,
          unit: '题',
        ),
      ],
      tip: '想好了再动，避免反复来回搬同一颗球。',
      onStart: _start,
    );
  }
}

enum _SocPhase { fixation, problem, iti }

class SocGameEngine extends StatefulWidget {
  final SocTaskConfig config;
  const SocGameEngine({super.key, required this.config});
  @override
  State<SocGameEngine> createState() => _SocGameEngineState();
}

class _SocGameEngineState extends State<SocGameEngine> {
  late final List<SocTrialSpec> _schedule;
  int _idx = 0;
  bool _active = true;
  _SocPhase _phase = _SocPhase.fixation;
  SocTrialSpec? _spec;
  Timer? _timer;
  double _frameMs = 16.67;
  DateTime? _fixationOnset, _problemOnset, _firstMoveOnset, _solveOnset;
  int _lastBlock = 0;
  List<List<int>> _stacks = [<int>[], <int>[], <int>[]];
  List<List<int>> _targetStacks = [<int>[], <int>[], <int>[]];
  int? _selectedPeg;
  int _moveCount = 0;
  int _illegalMoveAttempts = 0;
  final _phaseMarkers = <SocPhaseMarker>[];
  final _trials = <SocTrialData>[];
  final _ctrl = SocBehaviorController();
  late final DateTime _sessionStart;
  late final Map<String, dynamic> _sessionMeta;

  @override
  void initState() {
    super.initState();
    socValidateProblemBank();
    _sessionStart = DateTime.now();
    _frameMs = ParadigmGameHelpers.detectFrameCompensationMs();
    _schedule = widget.config.buildFullSchedule();
    ParadigmEegSessionTracker.instance.startSession(
      paradigmName: 'SOC',
      sessionId: _sessionStart.millisecondsSinceEpoch.toString(),
      totalBlocks: widget.config.totalBlocks,
      guineaPigId: GuineaPigCtl.instance.getCurrentGuineaPig().data?.id,
    );
    _sessionMeta = {
      'paradigmName': 'SOC',
      'presetLabel': widget.config.presetLabel,
      'scheduleSummary': widget.config.scheduleSummary,
    };
    WidgetsBinding.instance.addPostFrameCallback((_) => _nextTrial());
  }

  @override
  void dispose() {
    _active = false;
    _timer?.cancel();
    super.dispose();
  }

  int _epoch(DateTime? t) => ParadigmGameHelpers.compensatedEpoch(t, _frameMs);

  void _stampPhase(String phase, {Map<String, dynamic>? meta}) {
    final now = DateTime.now();
    _phaseMarkers.add(SocPhaseMarker(
      phase: phase,
      onsetMs: _epoch(now),
      meta: meta,
    ));
  }

  void _clearTrialMarkers() => _phaseMarkers.clear();

  Future<void> _nextTrial() async {
    if (!_active || !mounted) return;
    if (_idx >= _schedule.length) {
      await _finish('完成');
      return;
    }
    final spec = _schedule[_idx];
    if (_idx > 0) {
      final prev = _schedule[_idx - 1];
      if (!prev.isPractice && !spec.isPractice && spec.blockIndex > prev.blockIndex) {
        await ParadigmGameHelpers.onFormalBlockBoundary(
          context: context,
          completedBlockIndex: prev.blockIndex,
          isActive: () => _active,
        );
      }
    }
    _spec = spec;
    _stacks = socCloneStacks(spec.problem.buildStartStacks());
    _targetStacks = spec.problem.buildTargetStacks();
    _selectedPeg = null;
    _moveCount = 0;
    _illegalMoveAttempts = 0;
    _fixationOnset = _problemOnset = _firstMoveOnset = _solveOnset = null;
    _clearTrialMarkers();
    setState(() => _phase = _SocPhase.fixation);
    ParadigmGameHelpers.stampOnset((t) {
      _fixationOnset = t;
      _stampPhase('fixation_onset');
    });
    _timer?.cancel();
    _timer = Timer(Duration(milliseconds: widget.config.fixationDurationMs), _startProblem);
  }

  void _startProblem() {
    if (!_active || !mounted) return;
    setState(() => _phase = _SocPhase.problem);
    ParadigmGameHelpers.stampOnset((t) {
      _problemOnset = t;
      _stampPhase('problem_onset', meta: {'problemIndex': _spec!.problem.problemIndex});
    });
    _timer?.cancel();
    final limit = widget.config.responseWindowMs;
    if (limit > 0) {
      _timer = Timer(Duration(milliseconds: limit), () {
        if (_phase == _SocPhase.problem) _completeTrial(solved: false, timedOut: true);
      });
    }
  }

  void _onPegTap(int pegIndex) {
    if (_phase != _SocPhase.problem || _spec == null) return;
    if (_selectedPeg == null) {
      if (_stacks[pegIndex].isEmpty) return;
      setState(() => _selectedPeg = pegIndex);
      _stampPhase('peg_select', meta: {'peg': pegIndex});
      return;
    }
    if (_selectedPeg == pegIndex) {
      setState(() => _selectedPeg = null);
      return;
    }
    final from = _selectedPeg!;
    if (_stacks[from].isEmpty) {
      setState(() => _selectedPeg = null);
      return;
    }
    if (!socCanMoveBall(_stacks, from, pegIndex, enforceHanoiRules: widget.config.enforceHanoiRules)) {
      _illegalMoveAttempts++;
      _stampPhase('illegal_move', meta: {'from': from, 'to': pegIndex});
      final cap = kSocPegCapacities[pegIndex];
      EasyLoading.showToast(
        widget.config.enforceHanoiRules ? '该袜袋已满或不能叠放' : '该袜袋已满（最多 $cap 个球）',
      );
      setState(() => _selectedPeg = null);
      return;
    }
    setState(() {
      socMoveBall(_stacks, from, pegIndex);
      _moveCount++;
      _selectedPeg = null;
    });
    if (_firstMoveOnset == null) {
      ParadigmGameHelpers.stampOnset((t) => _firstMoveOnset = t);
    }
    _stampPhase('move', meta: {'from': from, 'to': pegIndex, 'moveCount': _moveCount});
    if (socStacksEqual(_stacks, _targetStacks)) {
      _stampPhase('problem_solved');
      _completeTrial(solved: true, timedOut: false);
    }
  }

  void _completeTrial({required bool solved, required bool timedOut}) {
    if (_phase != _SocPhase.problem) return;
    _timer?.cancel();
    _solveOnset = solved ? DateTime.now() : null;
    final spec = _spec!;
    final end = DateTime.now();
    int? solveMs;
    if (solved && _problemOnset != null && _solveOnset != null) {
      solveMs = _solveOnset!.millisecondsSinceEpoch - _problemOnset!.millisecondsSinceEpoch;
    }
    _stampPhase('problem_end', meta: {'solved': solved, 'timedOut': timedOut});
    _trials.add(SocTrialData(
      trialIndex: _trials.length,
      blockIndex: spec.blockIndex,
      isPractice: spec.isPractice,
      problemIndex: spec.problem.problemIndex,
      minMoves: spec.problem.minMoves,
      moveCount: _moveCount,
      illegalMoveAttempts: _illegalMoveAttempts,
      solved: solved,
      timedOut: timedOut,
      fixationOnset: _epoch(_fixationOnset),
      problemOnset: _epoch(_problemOnset),
      firstMoveOnset: _firstMoveOnset != null ? _epoch(_firstMoveOnset) : null,
      solveOnset: _solveOnset != null ? _epoch(_solveOnset) : null,
      trialEnd: _epoch(end),
      solveTimeMs: solveMs,
      trialSeed: spec.trialSeed,
      phaseMarkers: List<SocPhaseMarker>.from(_phaseMarkers),
    ));
    if (!spec.isPractice) _lastBlock = spec.blockIndex;
    final fb = spec.isPractice ? widget.config.practiceShowFeedback : widget.config.formalShowFeedback;
    if (fb) {
      if (timedOut) {
        EasyLoading.showToast('超时');
      } else if (solved) {
        EasyLoading.showToast('完成 $_moveCount 步 (最少 ${spec.problem.minMoves})');
      }
    }
    _idx++;
    setState(() => _phase = _SocPhase.iti);
    _timer = Timer(Duration(milliseconds: widget.config.isiDurationMs), _nextTrial);
  }

  Future<void> _finish(String reason) async {
    if (!_active) return;
    _active = false;
    _timer?.cancel();
    if (_lastBlock > 0) {
      await ParadigmEegSessionTracker.instance.recordBlockEndAndWriteManifest(blockIndex: _lastBlock);
    } else if (_trials.any((t) => !t.isPractice)) {
      await ParadigmEegSessionTracker.instance.recordBlockEndAndWriteManifest(blockIndex: 1);
    }
    final recPath = GlobalStates.instance.currentRecord?.storagePath;
    await RecordManager.instance.safeStopRecord();
    final report = SocReportData(
      recordId: DateTime.now().millisecondsSinceEpoch.toString(),
      guineaPigId: GuineaPigCtl.instance.getCurrentGuineaPig().data?.id,
      sessionId: _sessionStart.millisecondsSinceEpoch.toString(),
      startTime: _sessionStart.millisecondsSinceEpoch,
      endTime: DateTime.now().millisecondsSinceEpoch,
      totalTrials: _trials.length,
      formalTrials: _trials.where((t) => !t.isPractice).length,
      sessionMeta: {..._sessionMeta, 'endReason': reason},
      trials: _trials,
      meanExcessMoves: SocBehaviorController.computeMeanExcessMoves(_trials),
    );
    final pid = report.guineaPigId;
    final eegMeta = ParadigmEegSessionTracker.instance.buildTrialsDataMetaExtension();
    if (pid != null && pid.isNotEmpty) {
      ParadigmEegSessionTracker.instance.setBehavioralRecordId(report.recordId);
      final localId = await _ctrl.saveToLocal(report);
      final name = GuineaPigCtl.instance.getCurrentGuineaPig().data?.name;
      if (recPath != null && name != null) {
        await ParadigmEegSessionTracker.instance.writeSessionManifestTo(recPath);
        await _ctrl.saveToRecordingFolder(report, recPath, name, eegSessionMeta: eegMeta);
      }
      await _ctrl.uploadToCloud(localId, eegSessionMeta: eegMeta);
    }
    ParadigmEegSessionTracker.instance.clear();
    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => ParadigmParticipantReportPage(
            taskTitle: '剑桥袜带 SOC',
            domainLine: '测量计划与问题解决（伦敦塔变式），是执行功能前沿评估工具',
            endReason: reason,
            accentStart: const Color(0xFF92400E),
            accentEnd: const Color(0xFF78350F),
            heroLabel: report.meanExcessMoves != null ? '平均规划效率' : null,
            heroValue: report.meanExcessMoves != null
                ? '+${report.meanExcessMoves!.toStringAsFixed(1)} 步'
                : null,
            heroHint: report.meanExcessMoves != null ? '相对最少步数的额外步数，越小越好' : null,
            summaryMetrics: [
              ParadigmReportMetric(
                label: '完成题目',
                value: '${report.totalTrials}',
                icon: Icons.account_tree_outlined,
              ),
            ],
            insightLines: const [
              '在容量限制下规划移动顺序，需要工作记忆与前瞻性思维。',
              'SOC 与 CANTAB、脑损伤康复评估中的执行功能维度直接对应。',
            ],
            onDone: () => Navigator.pop(context),
          ),
        ),
      );
    }
  }

  Widget _coloredBall(int ballId, {bool ghost = false}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 5),
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: socBallColor(ballId).withOpacity(ghost ? 0.35 : 1),
        shape: BoxShape.circle,
        border: Border.all(color: ghost ? Colors.grey : Colors.black26, width: ghost ? 1.5 : 1),
        boxShadow: ghost
            ? null
            : [BoxShadow(color: Colors.black.withOpacity(0.12), blurRadius: 2, offset: const Offset(0, 1))],
      ),
    );
  }

  Widget _sockPeg({
    required int pegIndex,
    required List<int> balls,
    required bool interactive,
    bool ghost = false,
  }) {
    final cap = kSocPegCapacities[pegIndex];
    final slotH = 38.0;
    final sockH = cap * slotH + 12;
    final selected = interactive && _selectedPeg == pegIndex;

    Widget slotColumn() {
      return Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          for (var slot = 0; slot < cap; slot++)
            SizedBox(
              height: slotH,
              child: Center(
                child: slot < balls.length ? _coloredBall(balls[slot], ghost: ghost) : null,
              ),
            ),
        ],
      );
    }

    final pegBody = Container(
      margin: const EdgeInsets.symmetric(horizontal: 8),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Container(
            width: double.infinity,
            height: 6,
            decoration: BoxDecoration(
              color: Colors.brown.shade600,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          Container(
            width: double.infinity,
            height: sockH,
            decoration: BoxDecoration(
              color: ghost ? Colors.grey.shade100 : Colors.white,
              border: Border.all(
                color: selected ? Colors.orange : Colors.grey.shade500,
                width: selected ? 3 : 1.5,
              ),
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(14),
                bottomRight: Radius.circular(14),
              ),
            ),
            child: slotColumn(),
          ),
          const SizedBox(height: 4),
          Text('$cap球', style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
        ],
      ),
    );

    return Expanded(
      child: interactive
          ? GestureDetector(
              onTap: () => _onPegTap(pegIndex),
              behavior: HitTestBehavior.opaque,
              child: pegBody,
            )
          : pegBody,
    );
  }

  Widget _targetRow() {
    return Column(
      children: [
        const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('照此摆放', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            SizedBox(width: 8),
            Text('COPY THIS', style: TextStyle(color: Colors.grey, fontSize: 12)),
          ],
        ),
        const SizedBox(height: 8),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: List.generate(
              3,
              (i) => _sockPeg(pegIndex: i, balls: _targetStacks[i], interactive: false, ghost: true),
            ),
          ),
        ),
      ],
    );
  }

  Widget _workspaceRow() {
    return Column(
      children: [
        const Text('拖动彩球到目标排列', style: TextStyle(fontSize: 13, color: Colors.grey)),
        const SizedBox(height: 8),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: List.generate(
              3,
              (i) => _sockPeg(pegIndex: i, balls: _stacks[i], interactive: _phase == _SocPhase.problem),
            ),
          ),
        ),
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
              ? 'SOC'
              : '${spec.isPractice ? "练习" : "Block ${spec.blockIndex}"} · ${_idx + 1}/${_schedule.length}'),
          leading: IconButton(icon: const Icon(Icons.close), onPressed: () => _finish('退出')),
        ),
        body: spec == null
            ? const Center(child: CircularProgressIndicator())
            : Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    if (_phase == _SocPhase.fixation)
                      const Expanded(child: Center(child: Text('+', style: TextStyle(fontSize: 56)))),
                    if (_phase == _SocPhase.problem || _phase == _SocPhase.iti) ...[
                      Text(
                        '题 ${spec.problem.problemIndex} · 最少 ${spec.problem.minMoves} 步 · 已走 $_moveCount 步',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Expanded(flex: 5, child: _targetRow()),
                      const Divider(height: 24),
                      Expanded(flex: 6, child: _workspaceRow()),
                      if (_phase == _SocPhase.problem)
                        TextButton(
                          onPressed: () => _completeTrial(solved: false, timedOut: false),
                          child: const Text('跳过本题'),
                        ),
                    ],
                  ],
                ),
              ),
      ),
    );
  }
}
