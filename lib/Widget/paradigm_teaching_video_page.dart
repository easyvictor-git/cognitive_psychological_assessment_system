import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../Colors/app_style.dart';

/// 组合评估教学视频页：播完或手动跳过后返回 true，取消返回 false。
class ParadigmTeachingVideoPage extends StatefulWidget {
  final String assetPath;
  final String title;

  const ParadigmTeachingVideoPage({
    super.key,
    required this.assetPath,
    this.title = '教学视频',
  });

  @override
  State<ParadigmTeachingVideoPage> createState() =>
      _ParadigmTeachingVideoPageState();
}

class _ParadigmTeachingVideoPageState extends State<ParadigmTeachingVideoPage> {
  late final VideoPlayerController _controller;
  bool _ready = false;
  String? _error;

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
  }

  void _onTick() {
    if (!_controller.value.isInitialized) return;
    final v = _controller.value;
    if (v.position >= v.duration && v.duration > Duration.zero) {
      _finish(true);
    }
  }

  void _finish(bool continueToTask) {
    if (!mounted) return;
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
          onPressed: () => _finish(false),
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
                      child: Text(_ready && _controller.value.isPlaying ? '暂停' : '播放'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: () => _finish(true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppStyle.primaryBlue,
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(48),
                      ),
                      child: const Text('进入范式练习和范式',
                          style: TextStyle(fontSize: 16)),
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
