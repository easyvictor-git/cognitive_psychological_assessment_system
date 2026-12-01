import 'dart:math';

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
import '../Widget/paradigm_config_widgets.dart';
import '../Widget/paradigm_tutorial_page.dart';
import '../Widget/paradigm_participant_report.dart';
import '../Common/Algorithms/paradigm_display_eeg.dart';
import '../Controller/wcst_behavior_controller.dart';
import '../States/global_state.dart';
import 'wcst_combined_rpt.dart';
import 'wcst_task_config.dart';

export 'wcst_task_config.dart';

class WcstPage extends StatelessWidget {
  const WcstPage({super.key});

  @override
  Widget build(BuildContext context) => const WcstConfigView();
}

class WcstConfigView extends StatefulWidget {
  const WcstConfigView({super.key});

  @override
  State<WcstConfigView> createState() => _WcstConfigViewState();
}

class _WcstConfigViewState extends State<WcstConfigView> {
  static const _paramsKey = 'wcst_params';
  final WcstTaskConfig _config = WcstTaskConfig();

  @override
  void initState() {
    super.initState();
    _loadParams();
  }

  Future<void> _loadParams() async {
    final m = await GlobalState.getInstance()
        .loadGameParams(_paramsKey, _config.toJson());
    if (!mounted) return;
    setState(() => _config.applyPreset(WcstTaskConfig.fromJson(m)));
  }

  @override
  Widget build(BuildContext context) {
    final fromSetting = context.watch<GlobalState>().fromSetting;
    return Scaffold(
      appBar: AppBar(title: const Text('WCST 秘密规则')),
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
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text(_config.scheduleSummary,
                      style: const TextStyle(
                          color: AppStyle.textSub, height: 1.4)),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: WcstPresets.all()
                  .map((p) => FilterChip(
                        label: Text(p.presetLabel),
                        selected: _config.presetLabel == p.presetLabel,
                        onSelected: (_) =>
                            setState(() => _config.applyPreset(p)),
                      ))
                  .toList(),
            ),
            ExpansionTile(
              title: const Text('卡片与 Block',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              initiallyExpanded: true,
              children: [
                paradigmConfigIntSlider(
                  label: '正式卡片数',
                  value: _config.singleMaxCards,
                  min: 32,
                  max: 128,
                  step: 8,
                  onChanged: (v) => setState(() {
                    _config.singleMaxCards = v;
                    _config.presetLabel = '';
                  }),
                ),
                paradigmConfigIntSlider(
                  label: 'Block 数',
                  value: _config.totalBlocks,
                  min: 1,
                  max: 4,
                  onChanged: (v) => setState(() {
                    _config.totalBlocks = v;
                    _config.presetLabel = '';
                  }),
                ),
                paradigmConfigIntSlider(
                  label: '换规则连对数',
                  value: _config.ruleSwitchAfterCorrect,
                  min: 5,
                  max: 15,
                  onChanged: (v) => setState(() {
                    _config.ruleSwitchAfterCorrect = v;
                    _config.presetLabel = '';
                  }),
                ),
                paradigmConfigIntSlider(
                  label: '需完成类别数',
                  value: _config.maxCategories,
                  min: 3,
                  max: 8,
                  onChanged: (v) => setState(() {
                    _config.maxCategories = v;
                    _config.presetLabel = '';
                  }),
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
                if (_config.enablePractice)
                  paradigmConfigIntSlider(
                    label: '练习卡片数',
                    value: _config.practiceCards,
                    min: 4,
                    max: 16,
                    onChanged: (v) => setState(() {
                      _config.practiceCards = v;
                      _config.presetLabel = '';
                    }),
                  ),
                paradigmConfigIntSlider(
                  label: '反馈时长 (ms)',
                  value: _config.feedbackDurationMs,
                  min: 400,
                  max: 2000,
                  step: 100,
                  onChanged: (v) =>
                      setState(() => _config.feedbackDurationMs = v),
                ),
              ],
            ),
            paradigmConfigEegMarkersTile(markerLines: const [
              'card_onset — 反应卡呈现',
              'response_onset — 点选钥匙卡',
              'feedback_end — 正误反馈结束',
            ]),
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
                    context.push('/wcst_tutorial_view', extra: _config);
                  }
                },
                style: ElevatedButton.styleFrom(
                    backgroundColor: AppStyle.primaryBlue,
                    foregroundColor: Colors.white),
                child: Text(fromSetting ? '保存配置' : '下一步：说明'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class WcstTutorialView extends StatelessWidget {
  final WcstTaskConfig config;
  final bool isInComboMode;
  final void Function(Map<String, dynamic> data)? onCompleted;
  final String? teachingVideoAsset;
  final String startButtonLabel;
  final bool previewOnly;

  const WcstTutorialView({
    super.key,
    required this.config,
    this.isInComboMode = false,
    this.onCompleted,
    this.teachingVideoAsset,
    this.startButtonLabel = '进入教学视频',
    this.previewOnly = false,
  });

  Future<void> _start(BuildContext context) async {
    await startParadigmFromTutorial(
      context,
      teachingVideoAsset: teachingVideoAsset,
      teachingVideoTitle: 'WCST 教学视频',
      previewOnly: previewOnly,
      onPreviewCompleted: onCompleted,
      gamePage: WcstGameEngine(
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
    return ParadigmTutorialPage(
      automaticallyImplyLeading: !isInComboMode,
      startButtonLabel: startButtonLabel.isNotEmpty
          ? startButtonLabel
          : (isInComboMode ? '进入范式练习和范式' : '开始测评'),
      deferLeadOffGateToVideo: hasVideo,
      title: '卡片分类',
      subtitle:
          hasVideo ? '把上方牌点到下方样例之一，根据对错猜规则。' : '根据反馈猜规则：把上方反应牌点到下方四张「样例牌」中的一张。',
      steps: hasVideo
          ? ParadigmTutorialCopy.stepsWithTeachingVideo(const [
              '每次点一张下方样例牌；系统会提示对或错。',
              '规则可能是颜色、形状或数量，且可能悄悄改变。',
            ])
          : [
              '上方每次出现一张反应牌（题目）。',
              '下方固定有四张样例牌；请点选你认为该与反应牌归为一类的那一张（按颜色、形状或数量，规则不会告诉你）。',
              '点完后会提示对或错；请根据对错调整下一次的选择。',
              '连续对 ${config.ruleSwitchAfterCorrect} 次后，规则可能会悄悄改变，要继续根据新的反馈摸索。',
              '共约 ${config.formalTrialCount} 张牌；每次反馈大约 ${ParadigmTutorialCopy.durationMs(config.feedbackDurationMs)}。',
            ],
      tip: hasVideo ? null : '不要死守一种分类方式，一旦发现连续出错，试着换另一种特征（颜色/形状/数量）。',
      onStart: _start,
    );
  }
}

class WcstGameEngine extends StatefulWidget {
  final WcstTaskConfig config;
  final bool isInComboMode;
  final void Function(Map<String, dynamic> data)? onCompleted;

  const WcstGameEngine({
    super.key,
    required this.config,
    this.isInComboMode = false,
    this.onCompleted,
  });

  @override
  State<WcstGameEngine> createState() => _WcstGameEngineState();
}

class _WcstGameEngineState extends State<WcstGameEngine> {
  late final List<WcstTrialSpec> _schedule;
  int _scheduleIndex = 0;
  bool _isRunning = true;
  bool _processing = false;

  WcstRule _currentRule = WcstRule.color;
  WcstRule? _prevRule;
  int _consecutiveCorrect = 0;
  int _categoriesCompleted = 0;
  int _perseverativeErrors = 0;

  DateTime? _cardOnset;
  String _feedback = ' ';
  Color _feedbackColor = Colors.transparent;

  final List<WcstTrialData> _completed = [];
  final WcstBehaviorController _controller = WcstBehaviorController();
  DateTime? _sessionStart;

  @override
  void initState() {
    super.initState();
    _sessionStart = DateTime.now();
    _schedule = widget.config.buildFullSchedule();
    ParadigmEegSessionTracker.instance.startSession(
      paradigmName: 'WCST',
      sessionId: _sessionStart!.millisecondsSinceEpoch.toString(),
      totalBlocks: widget.config.totalBlocks,
      guineaPigId: GuineaPigCtl.instance.getCurrentGuineaPig().data?.id,
    );
    _showCurrentCard();
  }

  WcstTrialSpec? get _currentSpec =>
      _scheduleIndex < _schedule.length ? _schedule[_scheduleIndex] : null;

  void _showCurrentCard() {
    if (!_isRunning || _scheduleIndex >= _schedule.length) {
      _finishGame('完成');
      return;
    }
    _processing = true;
    _cardOnset = null;
    setState(() {
      _feedback = ' ';
      _feedbackColor = Colors.transparent;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_isRunning) return;
      _cardOnset = DateTime.now();
      _processing = false;
    });
  }

  void _onKeySelect(int keyIndex) {
    if (_processing || !_isRunning) return;
    final spec = _currentSpec;
    if (spec == null) return;
    _processing = true;
    final responseOnset = DateTime.now();
    final keyCard = WcstTaskConfig.keyCards[keyIndex];
    final ruleBefore = _currentRule;
    final previousRuleBefore = _prevRule;
    final consecutiveBefore = _consecutiveCorrect;
    final categoryIndexBefore = _categoriesCompleted + 1;
    final matchingDimensions = WcstRule.values
        .where((rule) => spec.responseCard.matches(keyCard, rule))
        .map((rule) => rule.name)
        .toList(growable: false);
    final correct = spec.responseCard.matches(keyCard, ruleBefore);
    final perseverative = !correct &&
        previousRuleBefore != null &&
        spec.responseCard.matches(keyCard, previousRuleBefore);
    if (perseverative) _perseverativeErrors++;
    var ruleSwitched = false;
    if (correct) {
      _consecutiveCorrect++;
      if (_consecutiveCorrect >= widget.config.ruleSwitchAfterCorrect) {
        _categoriesCompleted++;
        _prevRule = ruleBefore;
        _consecutiveCorrect = 0;
        _currentRule = ruleBefore == WcstRule.color
            ? WcstRule.shape
            : ruleBefore == WcstRule.shape
                ? WcstRule.number
                : WcstRule.color;
        ruleSwitched = true;
      }
    } else {
      _consecutiveCorrect = 0;
    }

    final showFeedback = spec.isPractice
        ? widget.config.practiceShowFeedback
        : widget.config.formalShowFeedback;
    setState(() {
      _feedback = showFeedback ? (correct ? '正确' : '错误') : ' ';
      _feedbackColor = showFeedback
          ? (correct ? Colors.green.shade700 : Colors.red.shade700)
          : Colors.transparent;
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_isRunning) return;
      final feedbackOnset = showFeedback ? DateTime.now() : null;
      Future.delayed(
        Duration(milliseconds: widget.config.feedbackDurationMs),
        () {
          if (!_isRunning) return;
          final feedbackOffset = showFeedback ? DateTime.now() : null;
          final trialEnd = DateTime.now();
          final markers = <WcstPhaseMarker>[
            if (_cardOnset != null)
              WcstPhaseMarker(
                phase: 'card_onset',
                onsetMs: _cardOnset!.millisecondsSinceEpoch,
                meta: {'responseCard': spec.responseCard.toJson()},
              ),
            WcstPhaseMarker(
              phase: 'response_onset',
              onsetMs: responseOnset.millisecondsSinceEpoch,
              meta: {
                'correct': correct,
                'rule': ruleBefore.name,
                'matchingDimensions': matchingDimensions,
              },
            ),
            if (feedbackOnset != null)
              WcstPhaseMarker(
                phase: 'feedback_onset',
                onsetMs: feedbackOnset.millisecondsSinceEpoch,
                meta: {'correct': correct},
              ),
            if (ruleSwitched)
              WcstPhaseMarker(
                phase: 'rule_switch',
                onsetMs: responseOnset.millisecondsSinceEpoch,
                meta: {
                  'fromRule': ruleBefore.name,
                  'toRule': _currentRule.name,
                },
              ),
            if (feedbackOffset != null)
              WcstPhaseMarker(
                phase: 'feedback_offset',
                onsetMs: feedbackOffset.millisecondsSinceEpoch,
              ),
            WcstPhaseMarker(
              phase: 'trial_end',
              onsetMs: trialEnd.millisecondsSinceEpoch,
            ),
          ];
          _completed.add(WcstTrialData(
            trialIndex: _completed.length,
            blockIndex: spec.blockIndex,
            isPractice: spec.isPractice,
            cardIndex: spec.cardIndex,
            rule: ruleBefore.name,
            keyIndex: keyIndex,
            isCorrect: correct,
            isPerseverative: perseverative,
            cardOnset: _cardOnset?.millisecondsSinceEpoch,
            responseOnset: responseOnset.millisecondsSinceEpoch,
            feedbackOnset: feedbackOnset?.millisecondsSinceEpoch,
            feedbackOffset: feedbackOffset?.millisecondsSinceEpoch,
            feedbackEnd: feedbackOffset?.millisecondsSinceEpoch,
            trialEnd: trialEnd.millisecondsSinceEpoch,
            rt: _cardOnset != null
                ? responseOnset.difference(_cardOnset!).inMilliseconds
                : null,
            previousRule: previousRuleBefore?.name,
            nextRule: _currentRule.name,
            ruleSwitched: ruleSwitched,
            categoryIndexBefore: categoryIndexBefore,
            categoriesCompletedAfter: _categoriesCompleted,
            consecutiveCorrectBefore: consecutiveBefore,
            consecutiveCorrectAfter: _consecutiveCorrect,
            responseCard: spec.responseCard.toJson(),
            selectedKeyCard: keyCard.toJson(),
            matchingDimensions: matchingDimensions,
            deckSeed: spec.deckSeed,
            feedbackShown: showFeedback,
            phaseMarkers: markers,
          ));

          if (_categoriesCompleted >= widget.config.maxCategories) {
            _finishGame('已完成全部 ${widget.config.maxCategories} 个分类（无需做完所有卡片）');
            return;
          }
          _scheduleIndex++;
          _showCurrentCard();
        },
      );
    });
  }

  Future<void> _finishGame(String reason) async {
    if (!_isRunning) return;
    _isRunning = false;
    await ParadigmEegSessionTracker.instance
        .recordBlockEndAndWriteManifest(blockIndex: widget.config.totalBlocks);
    final recordingPath = GlobalStates.instance.currentRecord?.storagePath;
    await RecordManager.instance.safeStopRecord();
    EasyLoading.show(status: widget.isInComboMode ? '保存数据中...' : '报告生成中...');
    final startMs = _sessionStart!.millisecondsSinceEpoch;
    final trials = List<WcstTrialData>.from(_completed);
    final acc = trials.isEmpty
        ? 0.0
        : trials.where((t) => t.isCorrect).length / trials.length;
    final report = WcstReportData(
      recordId: DateTime.now().millisecondsSinceEpoch.toString(),
      guineaPigId: GuineaPigCtl.instance.getCurrentGuineaPig().data?.id,
      sessionId: startMs.toString(),
      startTime: startMs,
      endTime: DateTime.now().millisecondsSinceEpoch,
      totalTrials: trials.length,
      categoriesCompleted: _categoriesCompleted,
      perseverativeErrors: _perseverativeErrors,
      accuracy: acc,
      sessionMeta: {
        'paradigmVersion': WcstBehaviorController.paradigmVersion,
        'schemaVersion': WcstBehaviorController.schemaVersion,
        'presetLabel': widget.config.presetLabel,
        'endReason': reason,
        'taskConfig': widget.config.toJson(),
        'keyCards':
            WcstTaskConfig.keyCards.map((card) => card.toJson()).toList(),
      },
      trials: trials,
    );
    final patientName = GuineaPigCtl.instance.getCurrentGuineaPig().data?.name;
    final eegBlocks = ParadigmEegSessionTracker.instance.blocks
        .map((block) => Map<String, dynamic>.from(block))
        .toList();
    final eegMeta =
        ParadigmEegSessionTracker.instance.buildTrialsDataMetaExtension();
    String? localId;
    if (report.guineaPigId != null && report.guineaPigId!.isNotEmpty) {
      localId = await _controller.saveToLocal(report);
      if (recordingPath != null && patientName != null) {
        await _controller.saveToRecordingFolder(
            report, recordingPath, patientName,
            eegSessionMeta: eegMeta);
      }
      await _controller.uploadToCloud(localId, eegSessionMeta: eegMeta);
    }

    ParadigmDisplayEegResult? eegResult;
    String? eegProcessingError;
    if (!widget.isInComboMode) {
      try {
        final eegInput = await ParadigmEegCsvLoader.load(
          blocks: eegBlocks,
          trials: wcstTrialsToOnsets(report.trials),
          recordingPath: recordingPath,
          paradigmLabel: 'WCST',
        );
        eegResult = await ParadigmDisplayEegProcessor.processForReport(
          eegInput.eeg,
          eegInput.epochs,
          ParadigmDisplayEegProfile.wcst,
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
          'paradigmId': 'wcst',
          'sessionId': report.sessionId,
          'localRecordId': localId,
          'eegBlockManifests': eegMeta['eegBlockManifests'],
          'name': 'WCST 规则解码',
          'totalTrials': report.totalTrials,
          'accuracy': '${(acc * 100).toStringAsFixed(1)}%',
          'color': const Color(0xFF00897B),
          'metrics': {
            '正确率': '${(acc * 100).toStringAsFixed(1)}%',
            '完成分类': '${report.categoriesCompleted}',
            '总试次': '${report.totalTrials}',
          },
        };
        final cb = widget.onCompleted;
        Navigator.of(context).pop();
        cb!(data);
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => WcstCombinedReportView(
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

  @override
  Widget build(BuildContext context) {
    final spec = _currentSpec;
    return PopScope(
      canPop: false,
      child: Scaffold(
        appBar: AppBar(
          title: Text(spec == null
              ? 'WCST'
              : '${spec.isPractice ? "练习" : "Block ${spec.blockIndex}"} · ${_scheduleIndex + 1}/${_schedule.length}'),
          leading: IconButton(
              icon: const Icon(Icons.close),
              onPressed: () => _finishGame('用户退出')),
        ),
        body: spec == null
            ? const Center(child: Text('完成'))
            : Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                    child: Text(
                      '反应牌 · 已完成分类 ${_categoriesCompleted}/${widget.config.maxCategories}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 13, color: AppStyle.textSub),
                    ),
                  ),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (_feedback.trim().isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 24),
                            child: Text(
                              _feedback,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.bold,
                                  color: _feedbackColor),
                            ),
                          ),
                        const SizedBox(height: 16),
                        _WcstCardWidget(
                            card: spec.responseCard, size: 104, active: true),
                        const SizedBox(height: 12),
                        const Text(
                          '点下方样例牌完成分类',
                          style:
                              TextStyle(fontSize: 14, color: AppStyle.textSub),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 20),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: List.generate(
                        4,
                        (i) => GestureDetector(
                          onTap: () => _onKeySelect(i),
                          child: _WcstCardWidget(
                              card: WcstTaskConfig.keyCards[i], size: 66),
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

class _WcstCardWidget extends StatelessWidget {
  final WcstCardSpec card;
  final double size;
  final bool active;
  const _WcstCardWidget(
      {required this.card, required this.size, this.active = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size * 1.35,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
            color: active ? AppStyle.primaryBlue : Colors.grey.shade300,
            width: active ? 2 : 1),
        boxShadow: active
            ? [
                const BoxShadow(
                    color: Colors.black12, blurRadius: 8, offset: Offset(0, 3))
              ]
            : null,
      ),
      child: CustomPaint(painter: _WcstShapePainter(card)),
    );
  }
}

class _WcstShapePainter extends CustomPainter {
  final WcstCardSpec card;
  _WcstShapePainter(this.card);

  Color get _color {
    switch (card.color) {
      case WcstAttributeColor.red:
        return const Color(0xFFD32F2F);
      case WcstAttributeColor.green:
        return const Color(0xFF2E7D32);
      case WcstAttributeColor.yellow:
        return const Color(0xFFF9A825);
      case WcstAttributeColor.blue:
        return const Color(0xFF1565C0);
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = _color
      ..style = PaintingStyle.fill;
    final itemSize = size.width * 0.4;
    final positions = _positions(size, itemSize, card.number);
    for (final p in positions) {
      canvas.save();
      canvas.translate(p.dx, p.dy);
      _drawShape(canvas, itemSize, paint);
      canvas.restore();
    }
  }

  List<Offset> _positions(Size size, double s, int n) {
    final cx = size.width / 2, cy = size.height / 2, off = s * 0.55;
    if (n == 1) return [Offset(cx, cy)];
    if (n == 2) return [Offset(cx, cy - off), Offset(cx, cy + off)];
    if (n == 3)
      return [
        Offset(cx, cy - off * 1.2),
        Offset(cx - off, cy + off),
        Offset(cx + off, cy + off)
      ];
    return [
      Offset(cx - off * 0.8, cy - off * 0.8),
      Offset(cx + off * 0.8, cy - off * 0.8),
      Offset(cx - off * 0.8, cy + off * 0.8),
      Offset(cx + off * 0.8, cy + off * 0.8),
    ];
  }

  void _drawShape(Canvas canvas, double s, Paint paint) {
    final r = s / 2;
    switch (card.shape) {
      case WcstAttributeShape.circle:
        canvas.drawCircle(Offset.zero, r * 0.85, paint);
      case WcstAttributeShape.triangle:
        final path = Path()
          ..moveTo(0, -r * 0.9)
          ..lineTo(r * 0.9, r * 0.8)
          ..lineTo(-r * 0.9, r * 0.8)
          ..close();
        canvas.drawPath(path, paint);
      case WcstAttributeShape.cross:
        canvas.drawRect(
            Rect.fromCenter(
                center: Offset.zero, width: r * 0.35, height: r * 1.9),
            paint);
        canvas.drawRect(
            Rect.fromCenter(
                center: Offset.zero, width: r * 1.9, height: r * 0.35),
            paint);
      case WcstAttributeShape.star:
        final path = Path();
        for (var i = 0; i < 10; i++) {
          final R = i.isEven ? r * 0.95 : r * 0.4;
          path.lineTo(
              R * cos(i * pi / 5 - pi / 2), R * sin(i * pi / 5 - pi / 2));
        }
        path.close();
        canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _WcstShapePainter old) => old.card != card;
}

class WcstReportView extends StatelessWidget {
  final WcstReportData report;
  final String endReason;
  const WcstReportView(
      {super.key, required this.report, required this.endReason});

  @override
  Widget build(BuildContext context) {
    final acc = report.accuracy * 100;
    return ParadigmParticipantReportPage(
      taskTitle: '威斯康星卡片 WCST',
      domainLine: '测量认知灵活性与规则转换，是执行功能临床评估经典工具',
      endReason: endReason,
      accentStart: const Color(0xFF6366F1),
      accentEnd: const Color(0xFF4338CA),
      heroLabel: '总体正确率',
      heroValue: '${acc.toStringAsFixed(1)}%',
      heroHint: ParadigmParticipantReportPage.accuracyEncouragement(acc),
      summaryMetrics: [
        ParadigmReportMetric(
            label: '完成试次',
            value: '${report.totalTrials}',
            icon: Icons.layers_outlined),
        ParadigmReportMetric(
          label: '达成类别数',
          value: '${report.categoriesCompleted}',
          hint: '反映规则学习与转换能力',
          icon: Icons.category_outlined,
        ),
        ParadigmReportMetric(
          label: '固着错误',
          value: '${report.perseverativeErrors}',
          hint: '文献核心指标：规则改变后仍沿用旧策略的次数',
          icon: Icons.repeat,
        ),
      ],
      insightLines: const [
        '在反馈提示下调整分类规则，需要前额叶执行控制参与。',
        'WCST 广泛用于精神分裂症、额叶损伤等认知灵活性评估。',
      ],
      onDone: () => Navigator.pop(context),
    );
  }
}
