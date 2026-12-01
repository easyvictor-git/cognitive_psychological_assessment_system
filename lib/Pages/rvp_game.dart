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
import '../Common/Algorithms/paradigm_display_eeg.dart';
import '../Controller/rvp_behavior_controller.dart';
import '../States/global_state.dart';
import 'rvp_combined_rpt.dart';
import 'rvp_task_config.dart';

export 'rvp_task_config.dart'
    show
        RvpTaskConfig,
        RvpPresets,
        RvpSoaScheduleMode,
        kRvpDefaultTargetSequences,
        kRvpCantabDigitsPerTarget,
        kRvpErpDigitsPerTarget;

// =============================================================================
// 入口 / 配置
// =============================================================================

class RvpPage extends StatelessWidget {
  const RvpPage({super.key});

  @override
  Widget build(BuildContext context) => const RvpConfigView();
}

class RvpConfigView extends StatefulWidget {
  const RvpConfigView({super.key});

  @override
  State<RvpConfigView> createState() => _RvpConfigViewState();
}

class _RvpConfigViewState extends State<RvpConfigView> {
  static const _paramsKey = 'rvp_params';
  final RvpTaskConfig _config = RvpTaskConfig();

  @override
  void initState() {
    super.initState();
    _loadParams();
  }

  Future<void> _loadParams() async {
    final m = await GlobalState.getInstance()
        .loadGameParams(_paramsKey, _config.toJson());
    if (!mounted) return;
    setState(() => _config.applyPreset(RvpTaskConfig.fromJson(m)));
  }

  void _syncSoaFromParts() {
    _config.singleSoaMs = _config.digitDisplayMs + _config.isiDurationMs;
  }

  @override
  Widget build(BuildContext context) {
    final fromSetting = context.watch<GlobalState>().fromSetting;
    final streamLen = _config.buildFullDigitStream().length;
    final anchors =
        _config.buildFullDigitStream().where((e) => e.isResponseAnchor).length;

    return Scaffold(
      appBar: AppBar(title: const Text('数字哨兵 (RVP) 配置')),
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
                  Text(
                    _config.presetLabel.isEmpty ? '自定义' : _config.presetLabel,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                  const SizedBox(height: 8),
                  Text(_config.scheduleSummary,
                      style: const TextStyle(
                          color: AppStyle.textSub, height: 1.45)),
                  Text(
                    '数字流 $streamLen · 目标锚点 $anchors',
                    style:
                        const TextStyle(fontSize: 12, color: AppStyle.textSub),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            const Text('推荐预设', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: RvpPresets.all()
                  .map((p) => FilterChip(
                        label: Text(p.presetLabel),
                        selected: _config.presetLabel == p.presetLabel,
                        onSelected: (_) =>
                            setState(() => _config.applyPreset(p)),
                      ))
                  .toList(),
            ),
            ExpansionTile(
              title: const Text('时间与 SOA',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              initiallyExpanded: true,
              children: [
                _intSlider('数字显示 (ms)', _config.digitDisplayMs, 50, 400, (v) {
                  setState(() {
                    _config.digitDisplayMs = (v ~/ 10) * 10;
                    _syncSoaFromParts();
                    _config.presetLabel = '';
                  });
                }),
                _intSlider('ISI 空屏 (ms)', _config.isiDurationMs, 200, 2000,
                    (v) {
                  setState(() {
                    _config.isiDurationMs = (v ~/ 50) * 50;
                    _syncSoaFromParts();
                    _config.presetLabel = '';
                  });
                }),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Text(
                    'SOA = 显示 + ISI = ${_config.digitDisplayMs + _config.isiDurationMs} ms',
                    style:
                        const TextStyle(fontSize: 12, color: AppStyle.textSub),
                  ),
                ),
                _intSlider('反应窗 (ms)', _config.responseWindowMs, 800, 2500,
                    (v) {
                  setState(() => _config.responseWindowMs = (v ~/ 100) * 100);
                }),
              ],
            ),
            ExpansionTile(
              title: const Text('目标序列',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              children: [
                _intSlider('并行序列数', _config.targetSequenceCount, 1, 3, (v) {
                  setState(() {
                    _config.targetSequenceCount = v;
                    _config.presetLabel = '';
                  });
                }),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Text(
                    '公开标准方法使用 3 条目标序列；单序列是更简单的研究变体。当前：'
                    '${_config.activeTargetSequences().map((s) => s.join("-")).join(" · ")}',
                    style:
                        const TextStyle(fontSize: 12, color: AppStyle.textSub),
                  ),
                ),
                _intervalSlider(
                  '正式：每 N 个数字嵌入 1 次目标',
                  _config.digitsPerTarget,
                  12,
                  60,
                  hintScope: '正式流',
                  estimatedTargets: _config.estimatedFormalTargetCount,
                  onChanged: (v) {
                    setState(() {
                      _config.digitsPerTarget = v;
                      _config.presetLabel = '';
                    });
                  },
                ),
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 0, 16, 4),
                  child: Text(
                    '公开标准方法约每 30 个数字嵌入 1 次目标序列（≈3.3%）。'
                    '7 分钟、SOA 600 ms、700 个数字 → 约 23 次目标，'
                    '属正常偏低频率；练习可单独调密（下方）。',
                    style: TextStyle(
                        fontSize: 12, color: AppStyle.textSub, height: 1.45),
                  ),
                ),
                _intervalSlider(
                  '练习：每 N 个数字嵌入 1 次目标',
                  _config.practiceDigitsPerTarget,
                  6,
                  25,
                  hintScope: '练习段',
                  estimatedTargets: _config.estimatedPracticeTargetCount,
                  onChanged: (v) {
                    setState(() {
                      _config.practiceDigitsPerTarget = v;
                      _config.presetLabel = '';
                    });
                  },
                ),
              ],
            ),
            ExpansionTile(
              title: const Text('Block 与数字总量',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              initiallyExpanded: true,
              children: [
                _intSlider('正式 Block 数', _config.totalBlocks, 1, 4, (v) {
                  setState(() {
                    _config.totalBlocks = v;
                    _config.presetLabel = '';
                  });
                }),
                if (_config.soaScheduleMode == RvpSoaScheduleMode.single) ...[
                  _digitCountSlider(
                    '每 Block 数字个数',
                    _config.formalDigitsPerBlock,
                    120,
                    900,
                    _config.effectiveSoaMs,
                    (v) {
                      setState(() {
                        _config.formalDigitsPerBlock = v;
                        _config.presetLabel = '';
                      });
                    },
                  ),
                ] else ...[
                  _digitCountSlider(
                    '每个 SOA 等级数字个数',
                    _config.digitsPerSoaLevel,
                    60,
                    450,
                    _config.resolveSoaLevels().isNotEmpty
                        ? _config.resolveSoaLevels().first
                        : _config.effectiveSoaMs,
                    (v) {
                      setState(() {
                        _config.digitsPerSoaLevel = v;
                        _config.presetLabel = '';
                      });
                    },
                  ),
                ],
                SwitchListTile(
                  title: const Text('启用练习',
                      style:
                          TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                  value: _config.enablePractice,
                  onChanged: (v) => setState(() {
                    _config.enablePractice = v;
                    _config.presetLabel = '';
                  }),
                ),
                if (_config.enablePractice)
                  _digitCountSlider(
                    '练习数字个数',
                    _config.practiceDigitCount,
                    30,
                    120,
                    _config.effectiveSoaMs,
                    (v) {
                      setState(() {
                        _config.practiceDigitCount = v;
                        _config.presetLabel = '';
                      });
                    },
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: Text(
                    '正式合计 ${_config.formalDigitCountTotal} 个数字 · '
                    '≈ ${RvpTaskConfig.formatDurationZh(_config.formalDurationSec)} · '
                    '预期目标 ≈${_config.estimatedFormalTargetCount} 次\n'
                    '${_config.soaScheduleSummary}',
                    style: const TextStyle(
                        fontSize: 12, color: AppStyle.textSub, height: 1.45),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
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
                    context.push('/rvp_tutorial_view', extra: _config);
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
          ],
        ),
      ),
    );
  }

  Widget _intSlider(
      String label, int value, int min, int max, ValueChanged<int> onChanged) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 8),
            child: Text('$label：$value',
                style:
                    const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
          ),
          Slider(
            value: value.clamp(min, max).toDouble(),
            min: min.toDouble(),
            max: max.toDouble(),
            divisions: (max - min).clamp(1, 200),
            onChanged: (v) => onChanged(v.round()),
          ),
        ],
      ),
    );
  }

  Widget _digitCountSlider(
    String label,
    int digitCount,
    int min,
    int max,
    int soaMs,
    ValueChanged<int> onChanged,
  ) {
    final sec = RvpTaskConfig.secondsFromDigitCount(digitCount, soaMs);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 8),
            child: Text(
              '$label：$digitCount 个（≈ ${RvpTaskConfig.formatDurationZh(sec)}）',
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
          ),
          Slider(
            value: digitCount.clamp(min, max).toDouble(),
            min: min.toDouble(),
            max: max.toDouble(),
            divisions: ((max - min) / 10).clamp(5, 80).round(),
            onChanged: (v) =>
                onChanged(((v / 10).round() * 10).clamp(min, max)),
          ),
        ],
      ),
    );
  }

  Widget _intervalSlider(
    String label,
    int interval,
    int min,
    int max, {
    required String hintScope,
    required int estimatedTargets,
    required ValueChanged<int> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 8),
            child: Text(
              '$label：N = $interval（$hintScope约 $estimatedTargets 次目标）',
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
          ),
          Slider(
            value: interval.clamp(min, max).toDouble(),
            min: min.toDouble(),
            max: max.toDouble(),
            divisions: max - min,
            onChanged: (v) => onChanged(v.round()),
          ),
        ],
      ),
    );
  }
}

// =============================================================================
// 说明
// =============================================================================

class RvpTutorialView extends StatelessWidget {
  final RvpTaskConfig config;
  final bool isInComboMode;
  final void Function(Map<String, dynamic> data)? onCompleted;
  final String? teachingVideoAsset;
  final String? startButtonLabel;
  final bool previewOnly;

  const RvpTutorialView({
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
      gamePage: RvpGameEngine(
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
    final seqLines = config.activeTargetSequences().map((s) {
      final a = s[0];
      final b = s[1];
      final c = s[2];
      return '连续看到 $a、$b，再出现 $c 时立刻按键（三个数字必须紧挨着出现）。';
    }).join('\n');
    return ParadigmTutorialPage(
      automaticallyImplyLeading: !isInComboMode,
      startButtonLabel:
          startButtonLabel ?? (isInComboMode ? '进入范式练习和范式' : '开始测评'),
      deferLeadOffGateToVideo: hasVideo,
      title: '数字哨兵',
      subtitle:
          hasVideo ? '数字快闪，发现目标三连的第三个时按键。' : '数字会一个接一个快闪，发现特定「三连」的第三个数字时马上按按钮。',
      steps: hasVideo
          ? ParadigmTutorialCopy.stepsWithTeachingVideo(const [
              '盯住屏幕中央，数字会连续闪过。',
              '目标序列与按键时机见教学视频；非目标不要乱按。',
            ])
          : [
              '盯住屏幕中央。',
              '每次出现一个数字（2～9），大约 ${ParadigmTutorialCopy.durationMs(config.digitDisplayMs)} 后消失，再出现下一个。',
              '你要记住最近两个数字，对照下面的目标：',
              seqLines,
              '不是目标时不要乱按；漏按目标会算错误。',
              '练习约 ${config.practiceDigitCount} 个数字（${RvpTaskConfig.formatDurationZh(config.practiceDurationSec)}），会有提示。',
              '正式约 ${config.formalDigitCountTotal} 个数字（${RvpTaskConfig.formatDurationZh(config.formalDurationSec)}），'
                  '大约会遇到 ${config.estimatedFormalTargetCount} 次需要按键的情况，一般不再提示对错。',
            ],
      tip: hasVideo ? null : '节奏较快，提前把手指放在按钮附近，但别抢按。',
      onStart: _start,
    );
  }
}

// =============================================================================
// 游戏引擎
// =============================================================================

enum _RvpUiPhase { digit, isi, blockRest }

class _RvpDigitRuntime {
  final RvpDigitEvent event;
  String outcome;
  int? digitOnset;
  int? digitOffset;
  int? resolutionOnset;
  int? rt;
  int? actualSoaMs;
  final List<int> responseOnsets = [];
  final List<RvpPhaseMarker> markers = [];

  _RvpDigitRuntime(this.event)
      : outcome = event.isResponseAnchor
            ? 'miss'
            : (event.isScorableSequence ? 'correct_rejection' : 'warmup');

  RvpTrialData toData(int trialIndex) => RvpTrialData(
        trialIndex: trialIndex,
        blockIndex: event.blockIndex,
        isPractice: event.isPractice,
        trialType: outcome,
        targetSequenceKey: event.targetSequenceKey,
        anchorDigit: event.digit,
        digit: event.digit,
        digitOnset: digitOnset,
        digitOffset: digitOffset,
        responseOnset: responseOnsets.isEmpty ? null : responseOnsets.first,
        trialEnd: resolutionOnset ?? digitOffset ?? digitOnset,
        rt: rt,
        globalDigitIndex: event.globalIndex,
        segmentIndex: event.segmentIndex,
        positionInSegment: event.positionInSegment,
        sequenceWindowKey: event.sequenceWindowKey,
        isScorableSequence: event.isScorableSequence,
        targetSequenceHit: event.targetSequenceHit,
        isTargetAnchor: event.isResponseAnchor,
        soaMs: event.soaMs,
        digitDisplayMs: event.digitDisplayMs,
        isiDurationMs: event.isiDurationMs,
        streamSeed: event.streamSeed,
        actualSoaMs: actualSoaMs,
        responseOnsets: List.unmodifiable(responseOnsets),
        phaseMarkers: List.unmodifiable(markers),
      );
}

class RvpGameEngine extends StatefulWidget {
  final RvpTaskConfig config;
  final bool isInComboMode;
  final void Function(Map<String, dynamic> data)? onCompleted;

  const RvpGameEngine({
    super.key,
    required this.config,
    this.isInComboMode = false,
    this.onCompleted,
  });

  @override
  State<RvpGameEngine> createState() => _RvpGameEngineState();
}

class _RvpGameEngineState extends State<RvpGameEngine> {
  static const _bg = Colors.white;
  static const _panel = Color(0xFFF7F8FA);
  static const _ink = Color(0xFF1A202C);
  static const _muted = Color(0xFF718096);
  static const _accent = Color(0xFF0066CC);
  static const _fixBorder = Color(0xFFE2E8F0);

  late final List<RvpDigitEvent> _stream;
  late final int _streamSeed;
  final _controller = RvpBehaviorController();
  final _trials = <RvpTrialData>[];
  final Map<int, _RvpDigitRuntime> _digitRecords = {};

  int _index = 0;
  bool _running = true;
  _RvpUiPhase _phase = _RvpUiPhase.isi;
  int? _shownDigit;
  int _lastBlock = 0;

  DateTime? _sessionStart;
  int? _previousDigitOnset;
  double _frameCompMs = 16.67;

  _RvpDigitRuntime? _currentDigitRecord;
  _RvpDigitRuntime? _openAnchor;
  Timer? _digitTimer;
  Timer? _isiTimer;
  Timer? _anchorTimer;

  @override
  void initState() {
    super.initState();
    _sessionStart = DateTime.now();
    _streamSeed = _sessionStart!.millisecondsSinceEpoch;
    _stream = widget.config.buildFullDigitStream(shuffleSeed: _streamSeed);
    _detectRefreshRate();
    ParadigmEegSessionTracker.instance.startSession(
      paradigmName: 'RVP',
      sessionId: _sessionStart!.millisecondsSinceEpoch.toString(),
      totalBlocks: widget.config.totalBlocks,
      guineaPigId: GuineaPigCtl.instance.getCurrentGuineaPig().data?.id,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => _advanceStream());
  }

  @override
  void dispose() {
    _running = false;
    _digitTimer?.cancel();
    _isiTimer?.cancel();
    _anchorTimer?.cancel();
    super.dispose();
  }

  void _detectRefreshRate() {
    try {
      final d = WidgetsBinding.instance.platformDispatcher.displays;
      if (d.isNotEmpty && d.first.refreshRate > 0) {
        _frameCompMs = 1000.0 / d.first.refreshRate;
      }
    } catch (_) {}
  }

  void _closeAnchorAsMiss() {
    final a = _openAnchor;
    if (a == null || a.outcome == 'hit') return;
    final now = DateTime.now().millisecondsSinceEpoch;
    a.outcome = 'miss';
    a.resolutionOnset = now;
    a.markers.add(RvpPhaseMarker(
      phase: 'target_outcome',
      onsetMs: now,
      meta: const {'outcome': 'miss'},
    ));
    _openAnchor = null;
    _anchorTimer?.cancel();
    if (a.event.isPractice && widget.config.practiceShowFeedback) {
      ParadigmGameHelpers.showPracticeFeedback('漏报',
          interStimulusGapMs: a.event.soaMs);
    }
  }

  void _onResponse() {
    if (!_running) return;
    HapticFeedback.lightImpact();
    final now = DateTime.now();

    if (_openAnchor != null && _openAnchor!.outcome != 'hit') {
      final cur = _currentDigitRecord;
      // 新目标序列的第 1/2/3 拍出现时，不再接受上一目标的迟滞按键。
      if (cur != null &&
          cur.event.globalIndex != _openAnchor!.event.globalIndex &&
          cur.event.targetSequenceHit > 0) {
        _closeAnchorAsMiss();
      } else {
        final a = _openAnchor!;
        _anchorTimer?.cancel();
        final responseMs = now.millisecondsSinceEpoch;
        a.outcome = 'hit';
        a.responseOnsets.add(responseMs);
        a.resolutionOnset = responseMs;
        a.rt = a.digitOnset == null
            ? null
            : (responseMs - a.digitOnset!).clamp(0, 999999);
        a.markers.add(RvpPhaseMarker(
          phase: 'response_onset',
          onsetMs: responseMs,
          meta: {'outcome': 'hit', 'rtMs': a.rt},
        ));
        a.markers.add(RvpPhaseMarker(
          phase: 'target_outcome',
          onsetMs: responseMs,
          meta: {'outcome': 'hit'},
        ));
        if (a.event.isPractice && widget.config.practiceShowFeedback) {
          ParadigmGameHelpers.showPracticeFeedback('正确',
              interStimulusGapMs: a.event.soaMs);
        }
        _openAnchor = null;
        return;
      }
    }

    final current = _currentDigitRecord;
    if (current == null) return;
    final responseMs = now.millisecondsSinceEpoch;
    current.responseOnsets.add(responseMs);
    current.outcome =
        current.event.isScorableSequence ? 'false_alarm' : 'premature_response';
    current.resolutionOnset = responseMs;
    current.rt = current.digitOnset == null
        ? null
        : (responseMs - current.digitOnset!).clamp(0, 999999);
    current.markers.add(RvpPhaseMarker(
      phase: 'response_onset',
      onsetMs: responseMs,
      meta: {'outcome': current.outcome, 'rtMs': current.rt},
    ));
    if (current.event.isPractice && widget.config.practiceShowFeedback) {
      ParadigmGameHelpers.showPracticeFeedback('非目标',
          interStimulusGapMs: current.event.soaMs);
    }
  }

  Future<void> _advanceStream() async {
    if (!_running || !mounted) return;

    if (_index >= _stream.length) {
      await _finishGame();
      return;
    }

    final e = _stream[_index];
    if (_index > 0) {
      final prev = _stream[_index - 1];
      if (!prev.isPractice && !e.isPractice && e.blockIndex > prev.blockIndex) {
        await _onBlockEnd(prev.blockIndex);
        if (!_running || !mounted) return;
      }
    }
    _lastBlock = e.blockIndex;

    final runtime = _RvpDigitRuntime(e);
    _digitRecords[e.globalIndex] = runtime;
    _currentDigitRecord = runtime;
    setState(() {
      _phase = _RvpUiPhase.digit;
      _shownDigit = e.digit;
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_running || _currentDigitRecord != runtime) return;
      final onset =
          DateTime.now().millisecondsSinceEpoch + _frameCompMs.round();
      runtime.digitOnset ??= onset;
      if (_previousDigitOnset != null) {
        runtime.actualSoaMs = onset - _previousDigitOnset!;
      }
      _previousDigitOnset = onset;
      runtime.markers.add(RvpPhaseMarker(
        phase: 'digit_onset',
        onsetMs: onset,
        meta: {
          'digit': e.digit,
          'targetSequenceHit': e.targetSequenceHit,
          'isTargetAnchor': e.isResponseAnchor,
          'positionInSegment': e.positionInSegment,
          'sequenceWindowKey': e.sequenceWindowKey,
        },
      ));

      if (e.isResponseAnchor) {
        _closeAnchorAsMiss();
        _openAnchor = runtime;
        _anchorTimer?.cancel();
        _anchorTimer = Timer(
          Duration(milliseconds: widget.config.responseWindowMs),
          () {
            if (_openAnchor?.event.globalIndex == e.globalIndex) {
              _closeAnchorAsMiss();
            }
          },
        );
      } else if (_openAnchor != null &&
          _openAnchor!.outcome != 'hit' &&
          e.targetSequenceHit > 0 &&
          e.globalIndex != _openAnchor!.event.globalIndex) {
        // 下一目标序列已开始：上一目标窗口关闭，避免把迟滞按键记到旧锚点。
        _closeAnchorAsMiss();
      }

      _digitTimer?.cancel();
      _digitTimer = Timer(Duration(milliseconds: e.digitDisplayMs), () {
        if (!_running || !mounted || _currentDigitRecord != runtime) return;
        setState(() => _phase = _RvpUiPhase.isi);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || !_running) return;
          final offset =
              DateTime.now().millisecondsSinceEpoch + _frameCompMs.round();
          runtime.digitOffset ??= offset;
          runtime.resolutionOnset ??= offset;
          runtime.markers.add(RvpPhaseMarker(
            phase: 'digit_offset',
            onsetMs: offset,
            meta: {'outcomeAtOffset': runtime.outcome},
          ));
          _isiTimer?.cancel();
          _isiTimer = Timer(Duration(milliseconds: e.isiDurationMs), () {
            if (!_running || !mounted) return;
            ParadigmGameHelpers.dismissPracticeFeedback();
            _index++;
            _advanceStream();
          });
        });
      });
    });
  }

  Future<void> _onBlockEnd(int completedBlock) async {
    _closeAnchorAsMiss();
    _currentDigitRecord = null;
    setState(() => _phase = _RvpUiPhase.blockRest);

    await ParadigmEegSessionTracker.instance
        .recordBlockEndAndWriteManifest(blockIndex: completedBlock);
    await RecordManager.instance.safeStopRecord();
    if (!mounted || !_running) return;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('休息片刻'),
        content:
            Text('Block $completedBlock 已完成，准备进入 Block ${completedBlock + 1}。'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('继续')),
        ],
      ),
    );

    if (!mounted || !_running) return;
    final ok = await RecordManager.instance.safeStartRecord();
    if (!ok) EasyLoading.showToast('录制启动失败');
  }

  Future<void> _finishGame() async {
    if (!_running) return;
    _running = false;
    _digitTimer?.cancel();
    _isiTimer?.cancel();
    _anchorTimer?.cancel();
    _closeAnchorAsMiss();
    _trials
      ..clear()
      ..addAll((_digitRecords.values.toList()
            ..sort(
                (a, b) => a.event.globalIndex.compareTo(b.event.globalIndex)))
          .asMap()
          .entries
          .map((entry) => entry.value.toData(entry.key + 1)));

    if (_lastBlock > 0) {
      await ParadigmEegSessionTracker.instance
          .recordBlockEndAndWriteManifest(blockIndex: _lastBlock);
    }

    final recordingPath = GlobalStates.instance.currentRecord?.storagePath;
    await RecordManager.instance.safeStopRecord();
    await Future.delayed(const Duration(milliseconds: 400));
    EasyLoading.show(status: widget.isInComboMode ? '保存数据中...' : '报告生成中...');

    final sessionMeta = {
      'paradigmName': 'RVP',
      'paradigmVersion': RvpBehaviorController.paradigmVersion,
      'schemaVersion': RvpBehaviorController.schemaVersion,
      'presetLabel': widget.config.presetLabel,
      'scheduleSummary': widget.config.scheduleSummary,
      'targetSequenceCount': widget.config.targetSequenceCount,
      'digitDisplayMs': widget.config.digitDisplayMs,
      'isiDurationMs': widget.config.isiDurationMs,
      'startTime': _sessionStart!.millisecondsSinceEpoch,
      'frameCompensationMs': _frameCompMs.round(),
      'rowGranularity': 'one_row_per_displayed_digit',
      'digitOnsetSource': 'post_frame_callback',
      'streamSeed': _streamSeed,
      'normativeComparisonEligible': false,
      'methodComparisonEligible': true,
    };

    final report = _controller.buildReport(
      sessionId: _sessionStart!.millisecondsSinceEpoch.toString(),
      totalBlocks: widget.config.totalBlocks,
      trials: _trials,
      sessionMeta: sessionMeta,
      totalDigits: _stream.length,
    );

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
            report, recordingPath, patientName,
            eegSessionMeta: eegMeta);
      }
      await _controller.uploadToCloud(localRecordId, eegSessionMeta: eegMeta);
    }

    ParadigmDisplayEegResult? eegResult;
    String? eegProcessingError;
    if (!widget.isInComboMode) {
      try {
        final eegInput = await ParadigmEegCsvLoader.load(
          blocks: eegBlocks,
          trials: rvpTrialsToOnsets(report.trials),
          recordingPath: recordingPath,
          paradigmLabel: 'RVP',
        );
        eegResult = await ParadigmDisplayEegProcessor.processForReport(
          eegInput.eeg,
          eegInput.epochs,
          ParadigmDisplayEegProfile.rvp,
        );
      } catch (error) {
        eegProcessingError = error.toString();
      }
    }

    ParadigmEegSessionTracker.instance.clear();

    if (EasyLoading.isShow) EasyLoading.dismiss();
    if (mounted) {
      if (widget.isInComboMode && widget.onCompleted != null) {
        final aPrime = RvpBehaviorController.computeAPrime(
          report.hitCount,
          report.missCount,
          report.falseAlarmCount,
          report.correctRejectionCount,
        );
        final hitDenom = report.hitCount + report.missCount;
        final hitRate = hitDenom == 0 ? null : report.hitCount / hitDenom;
        final data = <String, dynamic>{
          'paradigmId': 'rvp',
          'sessionId': report.sessionId,
          'localRecordId': localRecordId,
          'eegBlockManifests': eegMeta['eegBlockManifests'],
          'name': 'RVP 快速视觉信息处理',
          'totalTrials': report.anchorCount,
          'accuracy': hitRate == null
              ? 'N/A'
              : '${(hitRate * 100).toStringAsFixed(1)}%',
          'color': const Color(0xFF1E88E5),
          'metrics': {
            '命中': '${report.hitCount}',
            '虚报': '${report.falseAlarmCount}',
            "A'": aPrime?.toStringAsFixed(3) ?? 'N/A',
          },
        };
        final cb = widget.onCompleted;
        Navigator.of(context).pop();
        cb!(data);
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => RvpCombinedReportView(
              report: report,
              eegResult: eegResult,
              eegProcessingError: eegProcessingError,
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_phase == _RvpUiPhase.blockRest) {
      return const Scaffold(
        backgroundColor: _bg,
        body: Center(
          child:
              Text('Block 休息…', style: TextStyle(color: _muted, fontSize: 18)),
        ),
      );
    }

    final progress = _stream.isEmpty ? 0.0 : _index / _stream.length;
    final e = _index < _stream.length ? _stream[_index] : null;
    final label = e == null
        ? 'RVP'
        : e.isPractice
            ? '练习'
            : 'Block ${e.blockIndex} · SOA ${e.soaMs}ms';

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: _bg,
        appBar: AppBar(
          backgroundColor: _panel,
          foregroundColor: _ink,
          elevation: 0,
          title: Text(label, style: const TextStyle(fontSize: 14, color: _ink)),
          leading: IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => _finishGame(),
          ),
        ),
        body: Column(
          children: [
            LinearProgressIndicator(
              value: progress,
              backgroundColor: const Color(0xFFEDF2F7),
              color: _accent,
              minHeight: 3,
            ),
            // 上方说明区
            Container(
              width: double.infinity,
              color: _panel,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '目标序列（看到完整三连序后点击下方）',
                    style: TextStyle(fontSize: 12, color: _muted),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: widget.config.activeTargetSequences().map((seq) {
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: _fixBorder),
                        ),
                        child: Text(
                          seq.join(' '),
                          style: const TextStyle(
                            color: _ink,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 2,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            // 中间刺激区：数字 / ISI 空屏（无注视十字）
            Expanded(
              child: ColoredBox(
                color: _bg,
                child: Center(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 60),
                    child: _phase == _RvpUiPhase.digit && _shownDigit != null
                        ? Text(
                            '$_shownDigit',
                            key: ValueKey<int>(_shownDigit!),
                            style: const TextStyle(
                              fontSize: 108,
                              fontWeight: FontWeight.w800,
                              color: _ink,
                              height: 1,
                            ),
                          )
                        : const SizedBox.shrink(key: ValueKey<String>('isi')),
                  ),
                ),
              ),
            ),
            // 下方点击区
            Container(
              width: double.infinity,
              color: _panel,
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: _onResponse,
                  borderRadius: BorderRadius.circular(16),
                  child: Ink(
                    height: 64,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: _accent, width: 1.5),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.touch_app_outlined,
                            color: _accent, size: 26),
                        SizedBox(width: 10),
                        Text(
                          '点击反应',
                          style: TextStyle(
                            color: _ink,
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class RvpReportView extends StatelessWidget {
  final RvpReportData report;
  const RvpReportView({super.key, required this.report});

  @override
  Widget build(BuildContext context) {
    final aPrime = RvpBehaviorController.computeAPrime(
      report.hitCount,
      report.missCount,
      report.falseAlarmCount,
      report.totalDigits -
          report.hitCount -
          report.missCount -
          report.falseAlarmCount,
    );
    return ParadigmParticipantReportPage(
      taskTitle: '快速视觉加工 RVP',
      domainLine: '测量持续注意与靶子检测，类似 CPT 的临床与药研应用广泛',
      endReason: '任务完成',
      accentStart: const Color(0xFF2563EB),
      accentEnd: const Color(0xFF1D4ED8),
      heroLabel: aPrime != null ? '辨别力 A′' : null,
      heroValue: aPrime?.toStringAsFixed(2),
      heroHint: aPrime != null ? '综合命中与虚报的信号检测指标' : null,
      summaryMetrics: [
        ParadigmReportMetric(
            label: '呈现数字',
            value: '${report.totalDigits}',
            icon: Icons.pin_outlined),
        ParadigmReportMetric(
            label: '正确命中',
            value: '${report.hitCount}',
            icon: Icons.check_circle_outline,
            accent: const Color(0xFF059669)),
        ParadigmReportMetric(
            label: '漏报',
            value: '${report.missCount}',
            icon: Icons.remove_circle_outline),
        ParadigmReportMetric(
            label: '虚报',
            value: '${report.falseAlarmCount}',
            icon: Icons.error_outline),
      ],
      insightLines: const [
        '在快速流水数字中捕捉目标，考验警觉维持与反应决断。',
        'RVP / CPT 类指标常用于 ADHD、精神分裂症注意缺陷研究。',
      ],
      onDone: () => Navigator.pop(context),
    );
  }
}
