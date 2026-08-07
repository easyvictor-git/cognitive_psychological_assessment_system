import 'dart:async';

import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../Colors/app_style.dart';
import '../Common/Algorithms/paradigm_display_eeg.dart';
import '../Common/Utils/paradigm_eeg_session_tracker.dart';
import '../Common/Utils/paradigm_game_helpers.dart';
import '../Common/Utils/paradigm_tutorial_copy.dart';
import '../Common/Utils/paradigm_tutorial_start.dart';
import '../Common/Utils/record_manager.dart';
import '../Widget/paradigm_tutorial_page.dart';
import '../Controller/cgt_behavior_controller.dart';
import '../States/global_state.dart';
import 'package:cognitive_psychological_assessment_system/Pages/cgt_combined_rpt.dart';
import 'cgt_task_config.dart';

export 'cgt_task_config.dart' show CgtTaskConfig, CgtPresets, CgtTrialSpec;

class CgtPage extends StatelessWidget {
  const CgtPage({super.key});
  @override
  Widget build(BuildContext context) => const CgtConfigView();
}

class CgtConfigView extends StatefulWidget {
  const CgtConfigView({super.key});
  @override
  State<CgtConfigView> createState() => _CgtConfigViewState();
}

class _CgtConfigViewState extends State<CgtConfigView> {
  static const _paramsKey = 'cgt_params';
  final CgtTaskConfig _config = CgtTaskConfig();

  @override
  void initState() {
    super.initState();
    _loadParams();
  }

  Future<void> _loadParams() async {
    final m = await GlobalState.getInstance().loadGameParams(_paramsKey, _config.toJson());
    if (!mounted) return;
    setState(() => _config.applyPreset(CgtTaskConfig.fromJson(m)));
  }

  Widget _slider(String label, int value, int min, int max, ValueChanged<int> onChanged) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(width: 120, child: Text(label)),
          Expanded(
            child: Slider(
              value: value.toDouble(),
              min: min.toDouble(),
              max: max.toDouble(),
              divisions: (max - min) ~/ 5,
              label: '$value',
              onChanged: (v) => setState(() {
                onChanged(v.round());
                _config.presetLabel = '';
              }),
            ),
          ),
          Text('$value'),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final fromSetting = context.watch<GlobalState>().fromSetting;
    return Scaffold(
      appBar: AppBar(title: const Text('CGT 剑桥博弈')),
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
                ],
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: CgtPresets.all()
                  .map((p) => FilterChip(
                        label: Text(p.presetLabel),
                        selected: _config.presetLabel == p.presetLabel,
                        onSelected: (_) => setState(() => _config.applyPreset(p)),
                      ))
                  .toList(),
            ),
            if (_config.useCantabRatioLadder)
              Text(
                'CANTAB：9 比例 × ${_config.ratioCycles} 轮 = ${_config.trialsPerBlockLadder} 试/Block，决策无时限',
                style: const TextStyle(color: AppStyle.textSub, height: 1.4),
              )
            else
              _slider('每 Block 试次', _config.singleTrialsPerBlock, 12, 80, (v) => _config.singleTrialsPerBlock = v),
            _slider('起始分数', _config.startingPoints, 50, 200, (v) => _config.startingPoints = v),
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
                    context.push('/cgt_tutorial_view', extra: _config);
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

class CgtTutorialView extends StatelessWidget {
  final CgtTaskConfig config;
  const CgtTutorialView({super.key, required this.config});

  Future<void> _start(BuildContext context) async {
    await startParadigmFromTutorial(context, gamePage: CgtGameEngine(config: config));
  }

  @override
  Widget build(BuildContext context) {
    return ParadigmTutorialPage(
      title: '剑桥博弈',
      subtitle: '根据红盒、蓝盒里的代币数量，决定押哪一边、押多少分。',
      steps: [
        '先看「+」。',
        '屏幕上会出现红色盒子和蓝色盒子，盒内数字表示该颜色代币有多少枚。',
        '先点你要押的颜色（红或蓝），再点下注分数（例如 5、10、25、50）。',
        '系统会从两色代币中随机抽一枚：押中颜色则加上你押的分数，押错则扣除同样分数。',
        '你有 ${config.startingPoints} 分起步，尽量在结束时不亏本（分数会显示在屏幕上）。',
        if (config.decisionWindowMs <= 0) '每次下注不限时，想好了再选。' else '每次请在${ParadigmTutorialCopy.durationMs(config.decisionWindowMs)}内完成选择。',
        ParadigmTutorialCopy.practiceThenFormal(
          enablePractice: config.enablePractice,
          practiceCount: config.practiceTrials,
          formalCount: config.formalTrialCount,
        ),
      ],
      tip: '盒子里代币多并不等于一定赢，只是概率更大；按自己的把握下注即可。',
      onStart: _start,
    );
  }
}

enum _CgtPhase { fixation, decision, outcome, iti }

class CgtGameEngine extends StatefulWidget {
  final CgtTaskConfig config;
  const CgtGameEngine({super.key, required this.config});
  @override
  State<CgtGameEngine> createState() => _CgtGameEngineState();
}

class _CgtGameEngineState extends State<CgtGameEngine> {
  late final List<CgtTrialSpec> _schedule;
  int _idx = 0;
  bool _active = true;
  _CgtPhase _phase = _CgtPhase.fixation;
  CgtTrialSpec? _spec;
  Timer? _timer;
  double _frameMs = 16.67;
  DateTime? _fixationOnset, _decisionOnset, _responseOnset, _outcomeOnset;
  int _lastBlock = 0;
  int _points = 0;
  String? _chosenColor;
  int? _chosenBet;
  final _trials = <CgtTrialData>[];
  final _ctrl = CgtBehaviorController();
  late final DateTime _sessionStart;
  late final Map<String, dynamic> _sessionMeta;
  String _outcomeText = '';

  @override
  void initState() {
    super.initState();
    _sessionStart = DateTime.now();
    _points = widget.config.startingPoints;
    _frameMs = ParadigmGameHelpers.detectFrameCompensationMs();
    _schedule = widget.config.buildFullSchedule();
    ParadigmEegSessionTracker.instance.startSession(
      paradigmName: 'CGT',
      sessionId: _sessionStart.millisecondsSinceEpoch.toString(),
      totalBlocks: widget.config.totalBlocks,
      guineaPigId: GuineaPigCtl.instance.getCurrentGuineaPig().data?.id,
    );
    _sessionMeta = {
      'paradigmName': 'CGT',
      'presetLabel': widget.config.presetLabel,
      'scheduleSummary': widget.config.scheduleSummary,
      'startingPoints': widget.config.startingPoints,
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
    _chosenColor = _chosenBet = null;
    _outcomeText = '';
    _fixationOnset = _decisionOnset = _responseOnset = _outcomeOnset = null;
    setState(() => _phase = _CgtPhase.fixation);
    ParadigmGameHelpers.stampOnset((t) => _fixationOnset = t);
    _timer?.cancel();
    _timer = Timer(Duration(milliseconds: widget.config.fixationDurationMs), _startDecision);
  }

  void _startDecision() {
    if (!_active || !mounted) return;
    setState(() => _phase = _CgtPhase.decision);
    ParadigmGameHelpers.stampOnset((t) => _decisionOnset = t);
    _timer?.cancel();
    final limit = widget.config.decisionWindowMs;
    if (limit > 0) {
      _timer = Timer(Duration(milliseconds: limit), () {
        if (_phase == _CgtPhase.decision) _finalizeDecision(miss: true);
      });
    }
  }

  void _pickColor(String color) {
    if (_phase != _CgtPhase.decision) return;
    setState(() => _chosenColor = color);
  }

  void _pickBet(int bet) {
    if (_phase != _CgtPhase.decision) return;
    if (_chosenColor == null) {
      EasyLoading.showToast('请先点选红盒或蓝盒');
      return;
    }
    _responseOnset = DateTime.now();
    _chosenBet = bet;
    _finalizeDecision(miss: false);
  }

  void _finalizeDecision({required bool miss}) {
    if (_phase != _CgtPhase.decision) return;
    _timer?.cancel();
    final spec = _spec!;
    bool? won;
    var delta = 0;
    if (!miss && _chosenColor != null && _chosenBet != null) {
      final didWin = _chosenColor == spec.winningColor;
      won = didWin;
      delta = didWin ? _chosenBet! : -_chosenBet!;
      _points += delta;
    }
    _outcomeText = miss
        ? '超时'
        : won == null
            ? ''
            : '${won ? "+" : ""}$delta 分 · 当前 $_points';
    setState(() => _phase = _CgtPhase.outcome);
    ParadigmGameHelpers.stampOnset((t) => _outcomeOnset = t);
    int? rt;
    if (!miss && _decisionOnset != null && _responseOnset != null) {
      rt = (_responseOnset!.millisecondsSinceEpoch - _decisionOnset!.millisecondsSinceEpoch - _frameMs.round())
          .clamp(0, 999999);
    }
    final end = DateTime.now();
    _trials.add(CgtTrialData(
      trialIndex: _trials.length,
      blockIndex: spec.blockIndex,
      isPractice: spec.isPractice,
      redCount: spec.redCount,
      blueCount: spec.blueCount,
      winningColor: spec.winningColor,
      betAmount: _chosenBet,
      chosenColor: _chosenColor,
      won: won,
      pointsAfter: _points,
      isMiss: miss,
      fixationOnset: _epoch(_fixationOnset),
      decisionOnset: _epoch(_decisionOnset),
      responseOnset: _responseOnset?.millisecondsSinceEpoch,
      outcomeOnset: _epoch(_outcomeOnset),
      trialEnd: _epoch(end),
      rt: rt,
      trialSeed: spec.trialSeed,
    ));
    if (!spec.isPractice) _lastBlock = spec.blockIndex;
    final fb = spec.isPractice ? widget.config.practiceShowFeedback : widget.config.formalShowFeedback;
    if (fb && !miss && won != null) EasyLoading.showToast(won ? '赢 +$_chosenBet' : '输 -$_chosenBet');
    _idx++;
    _timer = Timer(Duration(milliseconds: widget.config.outcomeDisplayMs), () {
      if (!mounted) return;
      setState(() => _phase = _CgtPhase.iti);
      _timer = Timer(Duration(milliseconds: widget.config.isiDurationMs), _nextTrial);
    });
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
    final report = CgtReportData(
      recordId: DateTime.now().millisecondsSinceEpoch.toString(),
      guineaPigId: GuineaPigCtl.instance.getCurrentGuineaPig().data?.id,
      sessionId: _sessionStart.millisecondsSinceEpoch.toString(),
      startTime: _sessionStart.millisecondsSinceEpoch,
      endTime: DateTime.now().millisecondsSinceEpoch,
      totalTrials: _trials.length,
      formalTrials: _trials.where((t) => !t.isPractice).length,
      sessionMeta: {..._sessionMeta, 'endReason': reason},
      trials: _trials,
      finalPoints: _points,
    );
    final pid = report.guineaPigId;
    final eegBlocks = ParadigmEegSessionTracker.instance.blocks
        .map((block) => Map<String, dynamic>.from(block))
        .toList();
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

    ParadigmDisplayEegResult? eegResult;
    String? eegProcessingError;
    try {
      final eegInput = await ParadigmEegCsvLoader.load(
        blocks: eegBlocks,
        trials: cgtTrialsToOnsets(report.trials),
        recordingPath: recPath,
        paradigmLabel: 'CGT',
      );
      eegResult = await ParadigmDisplayEegProcessor.processForReport(
        eegInput.eeg,
        eegInput.epochs,
        ParadigmDisplayEegProfile.cgt,
      );
    } catch (error) {
      eegProcessingError = error.toString();
    }

    ParadigmEegSessionTracker.instance.clear();
    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => CgtCombinedReportView(
            report: report,
            eegResult: eegResult,
            eegProcessingError: eegProcessingError,
            endReason: reason,
          ),
        ),
      );
    }
  }

  Widget _box(String color, int count, Color bg) {
    final selected = _chosenColor == color;
    return Expanded(
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: _phase == _CgtPhase.decision ? () => _pickColor(color) : null,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: selected ? Border.all(color: Colors.black, width: 3) : null,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(color == 'red' ? '红盒' : '蓝盒', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                Text('$count 枚', style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDecisionPanel(CgtTrialSpec spec) {
    final showHint = spec.isPractice;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 520),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              _box('red', spec.redCount, Colors.red.shade100),
              const SizedBox(width: 10),
              _box('blue', spec.blueCount, Colors.blue.shade100),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            showHint ? '先选盒，再点下注分数' : '选盒并下注',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            runSpacing: 10,
            children: spec.betOptions
                .map((b) => SizedBox(
                      width: 72,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: () => _pickBet(b),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _chosenColor == null ? Colors.grey.shade400 : AppStyle.primaryBlue,
                          foregroundColor: Colors.white,
                          padding: EdgeInsets.zero,
                        ),
                        child: Text('$b', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                      ),
                    ))
                .toList(),
          ),
        ],
      ),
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
              ? 'CGT'
              : '${spec.isPractice ? "练习" : "Block ${spec.blockIndex}"} · ${_idx + 1}/${_schedule.length}'),
          leading: IconButton(icon: const Icon(Icons.close), onPressed: () => _finish('退出')),
        ),
        body: spec == null
            ? const Center(child: CircularProgressIndicator())
            : Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Column(
                  children: [
                    Text('当前 $_points 分', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Expanded(
                      child: Center(
                        child: _phase == _CgtPhase.fixation
                            ? const Text('+', style: TextStyle(fontSize: 56, height: 1))
                            : _phase == _CgtPhase.decision
                                ? _buildDecisionPanel(spec)
                                : _phase == _CgtPhase.outcome
                                    ? Text(_outcomeText,
                                        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold))
                                    : const SizedBox.shrink(),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
