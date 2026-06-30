import 'dart:async';
import 'dart:math' as math;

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
import '../Widget/paradigm_participant_report.dart';
import '../Controller/pal_behavior_controller.dart';
import '../States/global_state.dart';
import 'pal_task_config.dart';

export 'pal_task_config.dart'
    show PalTaskConfig, PalPresets, PalDifficultyScheduleMode, kPalSymbols, kPalCantabCLevels;

class PalPage extends StatelessWidget {
  const PalPage({super.key});
  @override
  Widget build(BuildContext context) => const PalConfigView();
}

class PalConfigView extends StatefulWidget {
  const PalConfigView({super.key});
  @override
  State<PalConfigView> createState() => _PalConfigViewState();
}

class _PalConfigViewState extends State<PalConfigView> {
  static const _paramsKey = 'pal_params';
  final PalTaskConfig _config = PalTaskConfig();
  late TextEditingController _customLevelsCtrl;

  @override
  void initState() {
    super.initState();
    _customLevelsCtrl = TextEditingController(text: _config.customDifficultyLevels.join(','));
    _loadParams();
  }

  @override
  void dispose() {
    _customLevelsCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadParams() async {
    final m = await GlobalState.getInstance().loadGameParams(_paramsKey, _config.toJson());
    if (!mounted) return;
    setState(() {
      _config.applyPreset(PalTaskConfig.fromJson(m));
      _customLevelsCtrl.text = _config.customDifficultyLevels.join(',');
    });
  }

  void _parseCustomLevels(String raw) {
    final parsed = raw
        .split(RegExp(r'[,，\s]+'))
        .map((s) => int.tryParse(s.trim()))
        .whereType<int>()
        .map((n) => n.clamp(1, 8))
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
      _config.customDifficultyLevels = List<int>.from(kPalCantabCLevels);
      _customLevelsCtrl.text = _config.customDifficultyLevels.join(',');
      _config.difficultyScheduleMode = PalDifficultyScheduleMode.customList;
      _config.trialsPerDifficultyLevel = 1;
      _config.presetLabel = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    final fromSetting = context.watch<GlobalState>().fromSetting;
    return Scaffold(
      appBar: AppBar(title: const Text('PAL 配对联想 配置')),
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
              children: PalPresets.all()
                  .map((p) => FilterChip(
                        label: Text(p.presetLabel),
                        selected: _config.presetLabel == p.presetLabel,
                        onSelected: (_) => setState(() {
                          _config.applyPreset(p);
                          _customLevelsCtrl.text = _config.customDifficultyLevels.join(',');
                        }),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 12),
            ExpansionTile(
              title: const Text('配对数阶梯与 Block', style: TextStyle(fontWeight: FontWeight.bold)),
              initiallyExpanded: true,
              children: [
                _dropdown<PalDifficultyScheduleMode>(
                  '安排模式',
                  _config.difficultyScheduleMode,
                  PalDifficultyScheduleMode.values,
                  (m) => m == PalDifficultyScheduleMode.gradient
                      ? '梯度（配对数递增）'
                      : m == PalDifficultyScheduleMode.single
                          ? '固定配对数'
                          : '自定义列表',
                  (v) => setState(() {
                    _config.difficultyScheduleMode = v;
                    _config.presetLabel = '';
                  }),
                ),
                if (_config.difficultyScheduleMode == PalDifficultyScheduleMode.gradient) ...[
                  _intSlider('最少配对数', _config.minDifficultyLevel, 1, 8, (v) {
                    setState(() {
                      _config.minDifficultyLevel = v;
                      _config.presetLabel = '';
                    });
                  }),
                  _intSlider('最多配对数', _config.maxDifficultyLevel, 1, 8, (v) {
                    setState(() {
                      _config.maxDifficultyLevel = v;
                      _config.presetLabel = '';
                    });
                  }),
                  _intSlider('每级增加配对数', _config.difficultyStep, 1, 3, (v) {
                    setState(() {
                      _config.difficultyStep = v;
                      _config.presetLabel = '';
                    });
                  }),
                  _intSlider('每级重复阶段数', _config.trialsPerDifficultyLevel, 1, 4, (v) {
                    setState(() {
                      _config.trialsPerDifficultyLevel = v;
                      _config.presetLabel = '';
                    });
                  }),
                ],
                if (_config.difficultyScheduleMode == PalDifficultyScheduleMode.single) ...[
                  _intSlider('固定配对数', _config.singleDifficultyLevel, 1, 8, (v) {
                    setState(() {
                      _config.singleDifficultyLevel = v;
                      _config.presetLabel = '';
                    });
                  }),
                  _intSlider('每 Block 重复阶段数', _config.singleTrialsPerBlock, 1, 4, (v) {
                    setState(() {
                      _config.singleTrialsPerBlock = v;
                      _config.presetLabel = '';
                    });
                  }),
                ],
                if (_config.difficultyScheduleMode == PalDifficultyScheduleMode.customList) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    child: TextField(
                      controller: _customLevelsCtrl,
                      decoration: const InputDecoration(
                        labelText: '自定义配对数阶梯（逗号分隔，如 1,2,3,6,8）',
                        border: OutlineInputBorder(),
                      ),
                      onSubmitted: _parseCustomLevels,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(left: 16, right: 16, bottom: 4),
                    child: Wrap(
                      spacing: 8,
                      children: [
                        TextButton(onPressed: () => _parseCustomLevels(_customLevelsCtrl.text), child: const Text('应用列表')),
                        TextButton(onPressed: _applyCantabCLevels, child: const Text('填入 C 组 1→8')),
                      ],
                    ),
                  ),
                  _intSlider('每级重复阶段数', _config.trialsPerDifficultyLevel, 1, 4, (v) {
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
                    '每阶段：编码 → 按对回忆（共 ${_config.recallsPerBlockLadder} 次回忆/段）'
                    ' · 正式合计 ${_config.formalTrialCount} 次回忆',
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
                  _intSlider('练习配对数', _config.practicePairCount, 1, 4, (v) {
                    setState(() {
                      _config.practicePairCount = v;
                      _config.presetLabel = '';
                    });
                  }),
                  _intSlider('练习阶段重复次数', _config.practiceTrials, 1, 4, (v) {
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
                  title: const Text('正式显示反馈'),
                  value: _config.formalShowFeedback,
                  onChanged: (v) => setState(() => _config.formalShowFeedback = v),
                ),
                _intSlider('阶段错误重学上限', _config.maxRetriesPerStage, 0, 8, (v) {
                  setState(() {
                    _config.maxRetriesPerStage = v;
                    _config.presetLabel = '';
                  });
                }),
              ],
            ),
            ExpansionTile(
              title: const Text('编码、回忆与布局', style: TextStyle(fontWeight: FontWeight.bold)),
              children: [
                _intSlider('逐框编码 (ms/框)', _config.encodingMsPerBox, 1000, 5000, (v) {
                  setState(() {
                    _config.encodingMsPerBox = (v ~/ 100) * 100;
                    _config.presetLabel = '';
                  });
                }),
                _intSlider('回忆时限 (ms，0=不限)', _config.recallResponseWindowMs, 0, 30000, (v) {
                  setState(() {
                    _config.recallResponseWindowMs = v <= 0 ? 0 : (v ~/ 1000) * 1000;
                    _config.presetLabel = '';
                  });
                }),
                _intSlider('注视 (ms)', _config.fixationDurationMs, 300, 1500, (v) {
                  setState(() => _config.fixationDurationMs = (v ~/ 100) * 100);
                }),
                _intSlider('回忆间 ISI (ms)', _config.isiDurationMs, 300, 2500, (v) {
                  setState(() => _config.isiDurationMs = (v ~/ 100) * 100);
                }),
                _intSlider('网格列数', _config.gridColumns, 2, 4, (v) {
                  setState(() => _config.gridColumns = v);
                }),
              ],
            ),
            ExpansionTile(
              title: const Text('EEG 打标点（文献建议）', style: TextStyle(fontWeight: FontWeight.bold)),
              children: const [
                Padding(
                  padding: EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: Text(
                    '行为 JSON → phaseMarkers（对齐 CSV timestamp_ms）：\n'
                    '· fixation_onset — 试次注视\n'
                    '· encoding_onset / encoding_box_onset — 学习阶段与逐框呈现\n'
                    '· encoding_end — 学习结束\n'
                    '· recall_onset — 提示符号呈现（刺激锁时）\n'
                    '· recall_response — 点选牌背\n'
                    '· recall_correct / recall_error / recall_miss\n'
                    '· stage_retry — 阶段重学\n'
                    '· trial_end\n\n'
                    '前额 5 导：主锁 recall_onset；学习负荷可看 encoding_box_onset；'
                    '记忆更新可看 encoding_end→recall_onset。\n'
                    '参考：CANTAB PAL；Owen et al.；配对联想 ERP/海马文献。',
                    style: TextStyle(fontSize: 12, color: AppStyle.textSub, height: 1.45),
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
                  await GlobalState.getInstance().saveGameParams(_paramsKey, _config.toJson());
                  if (!context.mounted) return;
                  if (fromSetting) {
                    context.pop();
                  } else {
                    context.push('/pal_tutorial_view', extra: _config);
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
          Text(_config.scheduleSummary, style: const TextStyle(color: AppStyle.textSub, height: 1.4)),
          Text(
            '≈ ${_config.estimatedDurationMinutes().toStringAsFixed(1)} 分钟 · 剑桥逐框编码',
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
          Text('$label：${value.toStringAsFixed(value == value.roundToDouble() ? 0 : 2)}',
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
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

class PalTutorialView extends StatelessWidget {
  final PalTaskConfig config;
  const PalTutorialView({super.key, required this.config});

  Future<void> _start(BuildContext context) async {
    await startParadigmFromTutorial(context, gamePage: PalGameEngine(config: config));
  }

  @override
  Widget build(BuildContext context) {
    return ParadigmTutorialPage(
      title: '配对联想学习',
      subtitle: '记住「谁和谁是一对」，稍后再根据提示找出配对的位置。',
      steps: [
        '先看「+」。',
        '学习阶段：多个格子里会出现符号，有的格子会依次高亮，表示符号放在哪里；请记住每一对符号分别在哪些格子。',
        '回忆阶段：屏幕只显示一个符号作提示，请点你认为与它配对的另一个格子。',
        '配对越来越多时难度会上升；某一组若多次点错，可能会重新学习这一组。',
        ParadigmTutorialCopy.practiceThenFormal(
          enablePractice: config.enablePractice,
          practiceCount: config.practiceRecallCount,
          formalCount: config.formalTrialCount,
          unit: '次回忆',
        ),
        if (config.recallResponseWindowMs <= 0) '回忆阶段不限时，想好了再点。' else '回忆请在${ParadigmTutorialCopy.durationMs(config.recallResponseWindowMs)}内完成。',
      ],
      tip: '不要只靠猜，尽量用刚学过的位置记忆。',
      onStart: _start,
    );
  }
}

enum _PalPhase { fixation, encoding, recall, iti, stageRetry }

class PalGameEngine extends StatefulWidget {
  final PalTaskConfig config;
  const PalGameEngine({super.key, required this.config});
  @override
  State<PalGameEngine> createState() => _PalGameEngineState();
}

class _PalGameEngineState extends State<PalGameEngine> {
  late final List<PalTrialSpec> _schedule;
  int _idx = 0;
  bool _active = true;
  _PalPhase _phase = _PalPhase.fixation;
  PalTrialSpec? _spec;
  Timer? _timer;
  double _frameMs = 16.67;
  DateTime? _fixationOnset, _encodingOnset, _encodingEnd, _recallOnset, _responseOnset;
  int _lastBlock = 0;
  bool _awaitingResponse = false;
  int _encodingHighlightBox = -1;
  int _stageStartIdx = 0;
  int _stageRetryCount = 0;
  bool _stageHadError = false;
  final List<PalPhaseMarker> _phaseMarkers = [];
  final _trials = <PalTrialData>[];
  final _ctrl = PalBehaviorController();
  late final DateTime _sessionStart;
  late final Map<String, dynamic> _sessionMeta;

  @override
  void initState() {
    super.initState();
    _sessionStart = DateTime.now();
    _frameMs = ParadigmGameHelpers.detectFrameCompensationMs();
    _schedule = widget.config.buildFullSchedule();
    ParadigmEegSessionTracker.instance.startSession(
      paradigmName: 'PAL',
      sessionId: _sessionStart.millisecondsSinceEpoch.toString(),
      totalBlocks: widget.config.totalBlocks,
      guineaPigId: GuineaPigCtl.instance.getCurrentGuineaPig().data?.id,
    );
    _sessionMeta = {
      'paradigmName': 'PAL',
      'paradigmFamily': 'CANTAB_PAL',
      'paradigmVersion': '1.1',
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

  void _markPhase(String phase, DateTime time, {Map<String, dynamic>? meta}) {
    _phaseMarkers.add(PalPhaseMarker(
      phase: phase,
      onsetMs: _epoch(time),
      meta: meta,
    ));
  }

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
    if (spec.recallIndexInStage == 0) {
      _stageStartIdx = _idx;
      if (_stageRetryCount == 0) _stageHadError = false;
    }
    _fixationOnset = _encodingOnset = _encodingEnd = _recallOnset = _responseOnset = null;
    _phaseMarkers.clear();
    _awaitingResponse = false;
    _encodingHighlightBox = -1;
    setState(() => _phase = _PalPhase.fixation);
    ParadigmGameHelpers.stampOnset((t) {
      _fixationOnset = t;
      _markPhase('fixation_onset', t);
    });
    _timer?.cancel();
    _timer = Timer(Duration(milliseconds: widget.config.fixationDurationMs), _startEncoding);
  }

  void _startEncoding() {
    if (!_active || !mounted || _spec == null) return;
    setState(() => _phase = _PalPhase.encoding);
    ParadigmGameHelpers.stampOnset((t) {
      _encodingOnset = t;
      _markPhase('encoding_onset', t, meta: {'pairCount': _spec!.pairCount});
    });
    _encodingHighlightBox = 0;
    _advanceEncodingBox();
  }

  void _advanceEncodingBox() {
    if (!_active || !mounted || _spec == null) return;
    final nBoxes = _spec!.pairCount * 2;
    if (_encodingHighlightBox >= nBoxes) {
      _startRecall();
      return;
    }
    _markPhase('encoding_box_onset', DateTime.now(), meta: {'boxIndex': _encodingHighlightBox});
    setState(() {});
    _timer?.cancel();
    _timer = Timer(Duration(milliseconds: widget.config.encodingMsPerBox), () {
      _encodingHighlightBox++;
      _advanceEncodingBox();
    });
  }

  void _startRecall() {
    if (!_active || !mounted || _spec == null) return;
    final encEnd = DateTime.now();
    _encodingEnd = encEnd;
    _markPhase('encoding_end', encEnd);
    setState(() {
      _phase = _PalPhase.recall;
      _awaitingResponse = true;
      _encodingHighlightBox = -1;
    });
    ParadigmGameHelpers.stampOnset((t) {
      _recallOnset = t;
      _markPhase('recall_onset', t, meta: {
        'cueBoxIndex': _spec!.cueBoxIndex,
        'recallIndexInStage': _spec!.recallIndexInStage,
      });
    });
    _timer?.cancel();
    final limit = widget.config.recallResponseWindowMs;
    if (limit > 0) {
      _timer = Timer(Duration(milliseconds: limit), () {
        if (_awaitingResponse) _finalize(selected: null, miss: true);
      });
    }
  }

  void _onBoxTap(int boxIndex) {
    if (!_awaitingResponse || _phase != _PalPhase.recall) return;
    _finalize(selected: boxIndex, miss: false);
  }

  void _finalize({required int? selected, required bool miss}) {
    if (!_awaitingResponse) return;
    _awaitingResponse = false;
    _timer?.cancel();
    final spec = _spec!;
    _responseOnset = miss ? null : DateTime.now();
    final correct = !miss && selected == spec.correctBoxIndex;
    int? rt;
    if (!miss && _recallOnset != null && _responseOnset != null) {
      rt = (_responseOnset!.millisecondsSinceEpoch - _recallOnset!.millisecondsSinceEpoch - _frameMs.round())
          .clamp(0, 999999);
    }
    final end = DateTime.now();
    if (!miss && _responseOnset != null) {
      _markPhase('recall_response', _responseOnset!, meta: {'selectedBoxIndex': selected});
    }
    _markPhase(
      miss ? 'recall_miss' : (correct ? 'recall_correct' : 'recall_error'),
      end,
      meta: {
        'selectedBoxIndex': selected,
        'correctBoxIndex': spec.correctBoxIndex,
      },
    );
    _markPhase('trial_end', end);
    _trials.add(PalTrialData(
      trialIndex: _trials.length,
      blockIndex: spec.blockIndex,
      isPractice: spec.isPractice,
      stageId: spec.stageId,
      pairCount: spec.pairCount,
      recallIndexInStage: spec.recallIndexInStage,
      cueBoxIndex: spec.cueBoxIndex,
      correctBoxIndex: spec.correctBoxIndex,
      selectedBoxIndex: selected,
      isCorrect: correct,
      isMiss: miss,
      fixationOnset: _epoch(_fixationOnset),
      encodingOnset: _epoch(_encodingOnset),
      encodingEndOnset: _encodingEnd != null ? _epoch(_encodingEnd) : null,
      recallOnset: _epoch(_recallOnset),
      responseOnset: _responseOnset?.millisecondsSinceEpoch,
      trialEnd: _epoch(end),
      rt: rt,
      trialSeed: spec.trialSeed,
      phaseMarkers: List<PalPhaseMarker>.from(_phaseMarkers),
    ));
    if (!spec.isPractice) _lastBlock = spec.blockIndex;
    if (!correct || miss) _stageHadError = true;

    final fb = spec.isPractice ? widget.config.practiceShowFeedback : widget.config.formalShowFeedback;
    if (fb) EasyLoading.showToast(miss ? '超时' : (correct ? '正确' : '错误'));

    if (spec.isLastRecallInStage &&
        _stageHadError &&
        _stageRetryCount < widget.config.maxRetriesPerStage) {
      _stageRetryCount++;
      _idx = _stageStartIdx;
      _markPhase('stage_retry', DateTime.now(), meta: {'retryCount': _stageRetryCount});
      if (mounted) {
        setState(() => _phase = _PalPhase.stageRetry);
        _timer?.cancel();
        _timer = Timer(const Duration(milliseconds: 1200), () {
          _stageHadError = false;
          _nextTrial();
        });
      }
      return;
    }

    if (spec.isLastRecallInStage) _stageRetryCount = 0;
    _idx++;
    setState(() => _phase = _PalPhase.iti);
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
    final report = PalReportData(
      recordId: DateTime.now().millisecondsSinceEpoch.toString(),
      guineaPigId: GuineaPigCtl.instance.getCurrentGuineaPig().data?.id,
      sessionId: _sessionStart.millisecondsSinceEpoch.toString(),
      startTime: _sessionStart.millisecondsSinceEpoch,
      endTime: DateTime.now().millisecondsSinceEpoch,
      totalTrials: _trials.length,
      formalTrials: _trials.where((t) => !t.isPractice).length,
      sessionMeta: {..._sessionMeta, 'endReason': reason},
      trials: _trials,
      accuracy: PalBehaviorController.computeAccuracy(_trials),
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
      final nav = Navigator.of(context);
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) {
            final acc = report.accuracy != null ? report.accuracy! * 100 : null;
            return ParadigmParticipantReportPage(
              taskTitle: '配对联想学习 PAL',
              domainLine: '评估情景学习与记忆巩固，是 CANTAB 记忆障碍筛查核心任务',
              endReason: reason,
              accentStart: const Color(0xFF0EA5E9),
              accentEnd: const Color(0xFF0369A1),
              heroLabel: acc != null ? '回忆正确率' : null,
              heroValue: acc != null ? '${acc.toStringAsFixed(1)}%' : null,
              heroHint: acc != null ? ParadigmParticipantReportPage.accuracyEncouragement(acc) : null,
              summaryMetrics: [
                ParadigmReportMetric(label: '完成试次', value: '${report.totalTrials}', icon: Icons.grid_on_outlined),
              ],
              insightLines: const [
                '在位置与图案配对后延迟回忆，反映学习与提取能力。',
                'PAL 常用于阿尔茨海默病早期筛查与记忆干预疗效评估。',
              ],
              onDone: () => nav.pop(),
            );
          },
        ),
      );
    }
  }

  Widget _buildGrid(
    PalTrialSpec spec, {
    required bool showCueOnly,
    int? highlightBox,
  }) {
    final n = spec.pairCount * 2;
    final cols = widget.config.gridColumns.clamp(2, 4);
    final rows = (n / cols).ceil();

    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 14.0;
        final cellW = (constraints.maxWidth - gap * (cols - 1)) / cols;
        final cellH = (constraints.maxHeight - gap * (rows - 1)) / rows;
        // 扑克牌比例约 2:3，在格子里尽量放大
        var cardW = cellW;
        var cardH = cardW * 1.38;
        if (cardH > cellH) {
          cardH = cellH;
          cardW = cardH / 1.38;
        }

        return Center(
          child: SizedBox(
            width: cardW * cols + gap * (cols - 1),
            height: cardH * rows + gap * (rows - 1),
            child: GridView.builder(
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: cols,
                mainAxisSpacing: gap,
                crossAxisSpacing: gap,
                childAspectRatio: cardW / cardH,
              ),
              itemCount: n,
              itemBuilder: (_, i) {
                final faceUp = (highlightBox != null && i == highlightBox) ||
                    (showCueOnly && i == spec.cueBoxIndex);
                final symIdx = spec.boxSymbols[i];
                final symbol = symIdx < kPalSymbols.length ? kPalSymbols[symIdx] : '?';
                final isCue = i == spec.cueBoxIndex;
                final canTap = showCueOnly && _awaitingResponse && !isCue;
                return _PalFlipCard(
                  key: ValueKey('pal_card_${spec.trialSeed}_$i'),
                  faceUp: faceUp,
                  symbol: symbol,
                  isCue: isCue && showCueOnly,
                  emphasized: highlightBox != null && i == highlightBox,
                  enabled: canTap,
                  onTap: canTap ? () => _onBoxTap(i) : null,
                );
              },
            ),
          ),
        );
      },
    );
  }

  String? _recallCueSymbol(PalTrialSpec spec) {
    final idx = spec.boxSymbols[spec.cueBoxIndex];
    return idx < kPalSymbols.length ? kPalSymbols[idx] : '?';
  }

  @override
  Widget build(BuildContext context) {
    final spec = _spec;
    return PopScope(
      canPop: false,
      child: Scaffold(
        appBar: AppBar(
          title: Text(spec == null
              ? 'PAL'
              : '${spec.isPractice ? "练习" : "Block ${spec.blockIndex}"} · ${_idx + 1}/${_schedule.length}'),
          leading: IconButton(icon: const Icon(Icons.close), onPressed: () => _finish('退出')),
        ),
        backgroundColor: const Color(0xFF1B5E20).withOpacity(0.06),
        body: spec == null
            ? const Center(child: CircularProgressIndicator())
            : Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Column(
                  children: [
                    if (_phase == _PalPhase.fixation)
                      const Expanded(child: Center(child: Text('+', style: TextStyle(fontSize: 56)))),
                    if (_phase == _PalPhase.encoding) ...[
                      Text(
                        '请记住翻开的图案与位置'
                        ' · ${spec.pairCount} 对'
                        '${_stageRetryCount > 0 ? " · 重学 $_stageRetryCount" : ""}',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '一次翻开一张',
                        style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
                      ),
                      const SizedBox(height: 12),
                      Expanded(
                        child: _buildGrid(
                          spec,
                          showCueOnly: false,
                          highlightBox: _encodingHighlightBox >= 0 ? _encodingHighlightBox : null,
                        ),
                      ),
                    ],
                    if (_phase == _PalPhase.stageRetry)
                      const Expanded(
                        child: Center(child: Text('错误较多，重新学习本难度…', style: TextStyle(fontSize: 18))),
                      ),
                    if (_phase == _PalPhase.recall) ...[
                      const Text(
                        '找出与提示图案配对的另一张牌',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 10),
                      _PalCueBanner(symbol: _recallCueSymbol(spec)!),
                      const SizedBox(height: 12),
                      Expanded(child: _buildGrid(spec, showCueOnly: true)),
                    ],
                    if (_phase == _PalPhase.iti) const Expanded(child: SizedBox()),
                  ],
                ),
              ),
      ),
    );
  }
}

/// 回忆阶段顶部大号提示图案。
class _PalCueBanner extends StatelessWidget {
  final String symbol;
  const _PalCueBanner({required this.symbol});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.amber.shade50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.amber.shade700, width: 2),
        boxShadow: [
          BoxShadow(color: Colors.amber.withOpacity(0.25), blurRadius: 8, offset: const Offset(0, 3)),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text('提示', style: TextStyle(fontSize: 15, color: Colors.amber.shade900, fontWeight: FontWeight.w600)),
          const SizedBox(width: 16),
          Text(
            symbol,
            style: TextStyle(
              fontSize: 52,
              height: 1,
              color: Colors.orange.shade900,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

/// 翻牌：背面花纹，正面大号符号；编码高亮时略放大。
class _PalFlipCard extends StatefulWidget {
  final bool faceUp;
  final String symbol;
  final bool isCue;
  final bool emphasized;
  final bool enabled;
  final VoidCallback? onTap;

  const _PalFlipCard({
    super.key,
    required this.faceUp,
    required this.symbol,
    this.isCue = false,
    this.emphasized = false,
    this.enabled = false,
    this.onTap,
  });

  @override
  State<_PalFlipCard> createState() => _PalFlipCardState();
}

class _PalFlipCardState extends State<_PalFlipCard> with SingleTickerProviderStateMixin {
  late AnimationController _flip;
  late Animation<double> _turns;

  @override
  void initState() {
    super.initState();
    _flip = AnimationController(vsync: this, duration: const Duration(milliseconds: 320));
    _turns = Tween<double>(begin: 0, end: 1).animate(CurvedAnimation(parent: _flip, curve: Curves.easeInOut));
    if (widget.faceUp) _flip.value = 1;
  }

  @override
  void didUpdateWidget(covariant _PalFlipCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.faceUp != widget.faceUp) {
      if (widget.faceUp) {
        _flip.forward();
      } else {
        _flip.reverse();
      }
    }
  }

  @override
  void dispose() {
    _flip.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final card = AnimatedBuilder(
      animation: _turns,
      builder: (context, _) {
        final t = _turns.value;
        final angle = t * math.pi;
        final scale = widget.emphasized ? 1.06 : 1.0;
        final underHalf = t < 0.5;
        return Transform.scale(
          scale: scale,
          child: Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.001)
              ..rotateY(angle),
            child: underHalf
                ? _back()
                : Transform(
                    transform: Matrix4.rotationY(math.pi),
                    alignment: Alignment.center,
                    child: _face(),
                  ),
          ),
        );
      },
    );

    // 回忆阶段点的是牌背，必须把点击包在整张牌外（不能只绑正面 InkWell）。
    if (!widget.enabled || widget.onTap == null) return card;
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(14),
        child: card,
      ),
    );
  }

  Widget _back() {
    return _cardShell(
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF1565C0), Color(0xFF0D47A1)],
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            CustomPaint(painter: _PalCardBackPatternPainter()),
            Center(child: Icon(Icons.auto_awesome, color: Colors.white.withOpacity(0.35), size: 36)),
          ],
        ),
      ),
    );
  }

  Widget _face() {
    final borderColor = widget.isCue ? Colors.amber.shade700 : const Color(0xFF5D4037);
    return _cardShell(
      borderColor: borderColor,
      borderWidth: widget.isCue ? 3 : 2,
      child: Material(
        color: const Color(0xFFFFF8E7),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: FittedBox(
            fit: BoxFit.contain,
            child: Text(
              widget.symbol,
              style: TextStyle(
                fontSize: 88,
                height: 1,
                fontWeight: FontWeight.bold,
                color: widget.isCue ? Colors.orange.shade900 : const Color(0xFF212121),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _cardShell({
    required Widget child,
    Color borderColor = const Color(0xFF0D47A1),
    double borderWidth = 2,
  }) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(widget.emphasized ? 0.28 : 0.18),
            blurRadius: widget.emphasized ? 12 : 6,
            offset: Offset(0, widget.emphasized ? 5 : 3),
          ),
        ],
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borderColor, width: borderWidth),
        ),
        child: ClipRRect(borderRadius: BorderRadius.circular(12), child: child),
      ),
    );
  }
}

class _PalCardBackPatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    const step = 14.0;
    for (var x = -size.height; x < size.width + size.height; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x + size.height, size.height), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
