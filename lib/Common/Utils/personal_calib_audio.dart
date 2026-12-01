import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import 'package:cognitive_psychological_assessment_system/Pages/personal_eeg_calib_task_config.dart';

/// 预加载并播放校准固定语音；记录实际 onset/end。
class PersonalCalibAudio {
  PersonalCalibAudio._();
  static final instance = PersonalCalibAudio._();

  final _player = AudioPlayer();
  final _loaded = <String, bool>{};
  DateTime? _lastPlayStart;
  String? _lastKey;

  Future<void> preloadAll(PersonalCalibTaskConfig config) async {
    final keys = <String>{
      ...config.phases.map((p) => p.audioKey).whereType<String>(),
      'eyes_closed_end',
    };
    for (final key in keys) {
      await _preload(key);
    }
  }

  Future<void> _preload(String key) async {
    if (_loaded[key] == true) return;
    try {
      await _player.setSource(
        AssetSource(
          '${PersonalCalibTaskConfig.audioRoot}/$key.${PersonalCalibTaskConfig.audioExtension}',
        ),
      );
      _loaded[key] = true;
    } catch (e) {
      debugPrint('⚠️ [PersonalCalibAudio] preload $key: $e');
    }
  }

  /// 返回实际播放开始时刻（若失败则为 null）
  Future<DateTime?> play(String key) async {
    try {
      await _preload(key);
      await _player.stop();
      _lastKey = key;
      _lastPlayStart = DateTime.now();
      await _player.play(
        AssetSource(
          '${PersonalCalibTaskConfig.audioRoot}/$key.${PersonalCalibTaskConfig.audioExtension}',
        ),
      );
      return _lastPlayStart;
    } catch (e) {
      debugPrint('⚠️ [PersonalCalibAudio] play $key: $e');
      return null;
    }
  }

  DateTime? get lastPlayStart => _lastPlayStart;
  String? get lastKey => _lastKey;

  Future<void> dispose() async {
    await _player.dispose();
  }
}
