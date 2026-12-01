import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../Colors/app_style.dart';
import '../Common/Utils/interleaved_lead_off_flow.dart';
import '../Common/Utils/lead_off_measurement_service.dart';
import 'lead_off_checkpoint_card.dart';

/// 组合评估教学视频页：播完或手动跳过后返回 true，取消返回 false。
/// 若说明页已启动同一 [leadOffCheckpointId] 的 LeadOff，此处续跑不重开。
class ParadigmTeachingVideoPage extends StatefulWidget {
  final String assetPath;
  final String title;
  final bool enableBackgroundLeadOff;
  final String? leadOffCheckpointId;
  final String? leadOffCheckpointLabel;
  final String leadOffOverlapContext;
  final int? beforeItemIndex;
  final String? beforeParadigmCode;

  /// 教学视频页是否展示 LeadOff 卡片（间隙检测默认隐藏，进入范式前再跳转检测页）。
  final bool showLeadOffUi;
  final String continueButtonLabel;

  const ParadigmTeachingVideoPage({
    super.key,
    required this.assetPath,
    this.title = '教学视频',
    this.enableBackgroundLeadOff = false,
    this.leadOffCheckpointId,
    this.leadOffCheckpointLabel,
    this.leadOffOverlapContext = 'teaching_video',
    this.beforeItemIndex,
    this.beforeParadigmCode,
    this.showLeadOffUi = false,
    this.continueButtonLabel = '进入范式练习和范式',
  });

  @override
  State<ParadigmTeachingVideoPage> createState() =>
      _ParadigmTeachingVideoPageState();
}

class _ParadigmTeachingVideoPageState extends State<ParadigmTeachingVideoPage> {
  late final VideoPlayerController _controller;
  bool _ready = false;
  String? _error;
  bool _videoEnded = false;
  bool _finishing = false;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.asset(widget.assetPath)
      ..initialize().then((_) {
        if (!mounted) return;
        setState(() => _ready = true);
        _controller.play();
      }).catchError((e) {
        if (!mounted) return;
        setState(() => _error = e.toString());
      });
    _controller.addListener(_onTick);
    if (widget.enableBackgroundLeadOff) {
      _attachLeadOff();
    }
  }

  Future<void> _attachLeadOff() async {
    final result =
        await LeadOffMeasurementService.instance.awaitIfRunningOrCached(
      checkpointId: widget.leadOffCheckpointId ??
          'before_${widget.beforeParadigmCode ?? 'task'}_${widget.beforeItemIndex ?? 0}',
      checkpointLabel: widget.leadOffCheckpointLabel ?? '教学视频期间',
      overlapContext: widget.leadOffOverlapContext,
      beforeItemIndex: widget.beforeItemIndex,
      beforeParadigmCode: widget.beforeParadigmCode,
    );
    if (!mounted) return;
    if (_videoEnded && result?.canContinue == true) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _finish(true);
      });
    }
  }

  void _onTick() {
    if (!_controller.value.isInitialized) return;
    final v = _controller.value;
    if (!_videoEnded &&
        v.position >= v.duration &&
        v.duration > Duration.zero) {
      _videoEnded = true;
      _finish(true);
    }
  }

  Future<void> _finish(bool continueToTask) async {
    if (!mounted || _finishing) return;
    setState(() => _finishing = true);
    if (continueToTask && widget.enableBackgroundLeadOff) {
      final ok = await ensureInterleavedLeadOffBeforeParadigm(context);
      if (!ok || !mounted) {
        if (mounted) setState(() => _finishing = false);
        return;
      }
      Navigator.of(context).pop(true);
      return;
    }
    Navigator.of(context).pop(continueToTask);
  }

  @override
  void dispose() {
    _controller.removeListener(_onTick);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(widget.title),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: _finishing ? null : () => _finish(false),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: _error != null
                    ? Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          '视频加载失败\n$_error',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.white70),
                        ),
                      )
                    : !_ready
                        ? const CircularProgressIndicator(color: Colors.white54)
                        : AspectRatio(
                            aspectRatio: _controller.value.aspectRatio == 0
                                ? 16 / 9
                                : _controller.value.aspectRatio,
                            child: VideoPlayer(_controller),
                          ),
              ),
            ),
            if (_ready)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: VideoProgressIndicator(
                  _controller,
                  allowScrubbing: true,
                  colors: const VideoProgressColors(
                    playedColor: AppStyle.primaryBlue,
                    bufferedColor: Colors.white24,
                    backgroundColor: Colors.white12,
                  ),
                ),
              ),
            if (widget.enableBackgroundLeadOff && widget.showLeadOffUi)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: LeadOffCheckpointCard(
                  checkpointId: widget.leadOffCheckpointId ??
                      'before_${widget.beforeParadigmCode ?? 'task'}_${widget.beforeItemIndex ?? 0}',
                  checkpointLabel: widget.leadOffCheckpointLabel ?? '教学视频期间',
                  overlapContext: widget.leadOffOverlapContext,
                  beforeItemIndex: widget.beforeItemIndex,
                  beforeParadigmCode: widget.beforeParadigmCode,
                  dark: true,
                  onChanged: (result) {
                    if (!mounted) return;
                    if (_videoEnded && result?.canContinue == true) {
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted) _finish(true);
                      });
                    }
                  },
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        if (!_ready) return;
                        final playing = _controller.value.isPlaying;
                        setState(() {
                          playing ? _controller.pause() : _controller.play();
                        });
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white38),
                        minimumSize: const Size.fromHeight(48),
                      ),
                      child: Text(
                          _ready && _controller.value.isPlaying ? '暂停' : '播放'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: _finishing ? null : () => _finish(true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppStyle.primaryBlue,
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(48),
                      ),
                      child: _finishing
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: Colors.white,
                              ),
                            )
                          : Text(widget.continueButtonLabel,
                              style: const TextStyle(fontSize: 16)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
