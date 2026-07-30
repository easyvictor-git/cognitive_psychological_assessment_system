import 'dart:convert';
import 'dart:io';
import 'dart:math';

import '../../Controller/stroop_behavior_controller.dart';
import 'stroop_eeg_processor.dart';

class StroopEegCsvException implements Exception {
  final String message;
  const StroopEegCsvException(this.message);

  @override
  String toString() => message;
}

class StroopEegCsvLoadResult {
  final StroopRawEEG eeg;
  final List<StroopEpoch> epochs;
  final int blockCount;
  final int excludedOutOfRangeTrials;

  const StroopEegCsvLoadResult({
    required this.eeg,
    required this.epochs,
    required this.blockCount,
    required this.excludedOutOfRangeTrials,
  });
}

class _CsvChannel {
  final List<int> timestamps;
  final List<double> values;

  const _CsvChannel(this.timestamps, this.values);
}

class StroopEegCsvAdapter {
  static const _channelNames = ['Fp1', 'F3', 'Fz', 'F4', 'Fp2'];
  static const _blockPaddingSamples = 1000;
  static final _filePattern =
      RegExp(r'^(.*)_eeg_EP_(\d+)-ch(\d+)\.csv$', caseSensitive: false);

  /// Loads current recorder CSVs and creates a 1000 Hz virtual signal.
  ///
  /// [blocks] is the snapshot of ParadigmEegSessionTracker.blocks captured
  /// before the tracker is cleared. If it is empty, [recordingPath] is used as
  /// a single-block fallback.
  static Future<StroopEegCsvLoadResult> load({
    required List<Map<String, dynamic>> blocks,
    required List<StroopTrialData> trials,
    String? recordingPath,
  }) async {
    final blockPaths = <int, String>{};
    for (final block in blocks) {
      final index = (block['blockIndex'] as num?)?.toInt();
      final path = block['storagePath']?.toString();
      if (index != null && path != null && path.isNotEmpty) {
        blockPaths[index] = path;
      }
    }
    if (blockPaths.isEmpty &&
        recordingPath != null &&
        recordingPath.isNotEmpty) {
      final formalBlocks = trials
          .where((trial) => !trial.isPractice)
          .map((trial) => trial.blockIndex)
          .toSet()
          .toList()
        ..sort();
      blockPaths[formalBlocks.isEmpty ? 1 : formalBlocks.first] = recordingPath;
    }
    if (blockPaths.isEmpty) {
      throw const StroopEegCsvException(
        '未找到 EEG Block 录制路径，无法生成脑电报告。',
      );
    }

    final output = List.generate(5, (_) => <double>[]);
    final epochs = <StroopEpoch>[];
    var excluded = 0;
    var loadedBlocks = 0;
    final orderedBlocks = blockPaths.keys.toList()..sort();

    for (final blockIndex in orderedBlocks) {
      final blockTrials = trials
          .where((trial) =>
              !trial.isPractice &&
              !trial.isMiss &&
              trial.blockIndex == blockIndex)
          .toList();
      if (blockTrials.isEmpty) continue;

      final channels = await _readFiveChannels(blockPaths[blockIndex]!);
      final overlapStart =
          channels.map((channel) => channel.timestamps.first).reduce(max);
      final overlapEnd =
          channels.map((channel) => channel.timestamps.last).reduce(min);
      if (overlapEnd - overlapStart < kEpochSamples) {
        throw StroopEegCsvException(
          'Block $blockIndex 的五通道共同时间范围不足 1000 ms。',
        );
      }

      if (loadedBlocks > 0) {
        for (final channel in output) {
          final padValue = channel.isEmpty ? 0.0 : channel.last;
          channel.addAll(List<double>.filled(_blockPaddingSamples, padValue));
        }
      }
      final blockOffset = output.first.length;
      final virtualLength = overlapEnd - overlapStart + 1;
      for (var channelIndex = 0;
          channelIndex < channels.length;
          channelIndex++) {
        output[channelIndex].addAll(
          _interpolateAtOneMillisecond(
            channels[channelIndex],
            overlapStart,
            virtualLength,
          ),
        );
      }

      for (final trial in blockTrials) {
        final localOnset = trial.stimulusOnset - overlapStart;
        if (localOnset < kPreStimMs ||
            localOnset + kPostStimMs > virtualLength) {
          excluded++;
          continue;
        }
        epochs.add(StroopEpoch(
          onsetSample: blockOffset + localOnset,
          isIncongruent: trial.condition == 'incongruent',
          isCorrect: trial.isCorrect,
        ));
      }
      loadedBlocks++;
    }

    if (loadedBlocks == 0) {
      throw const StroopEegCsvException(
        '录制路径中没有可与正式非遗漏试次匹配的 EEG Block。',
      );
    }
    if (epochs.isEmpty) {
      throw StroopEegCsvException(
        'EEG 时间范围内没有完整的 [-200,+800] ms 正式试次'
        '${excluded > 0 ? '（排除 $excluded 个越界试次）' : ''}。',
      );
    }
    final lengths = output.map((channel) => channel.length).toSet();
    if (lengths.length != 1 || output.any((channel) => channel.isEmpty)) {
      throw const StroopEegCsvException('五通道插值后长度不一致。');
    }

    return StroopEegCsvLoadResult(
      eeg: StroopRawEEG(
        sampleRate: kStroopFs,
        channels: List.of(_channelNames),
        data: output,
      ),
      epochs: epochs,
      blockCount: loadedBlocks,
      excludedOutOfRangeTrials: excluded,
    );
  }

  static Future<List<_CsvChannel>> _readFiveChannels(String storagePath) async {
    final epDirectory = Directory('$storagePath${Platform.pathSeparator}EP');
    if (!await epDirectory.exists()) {
      throw StroopEegCsvException('未找到 EEG CSV 目录：${epDirectory.path}');
    }

    final groups = <String, Map<int, File>>{};
    await for (final entity in epDirectory.list(followLinks: false)) {
      if (entity is! File) continue;
      final fileName = entity.uri.pathSegments.last;
      final match = _filePattern.firstMatch(fileName);
      if (match == null) continue;
      final epId = int.tryParse(match.group(2)!);
      final channelId = int.tryParse(match.group(3)!);
      if (epId == null || channelId == null || epId != channelId) continue;
      groups.putIfAbsent(match.group(1)!, () => {})[channelId] = entity;
    }
    final candidates = groups.entries
        .where((entry) => [1, 2, 3, 4, 5]
            .every((channel) => entry.value.containsKey(channel)))
        .toList();
    if (candidates.isEmpty) {
      throw StroopEegCsvException(
        '目录 ${epDirectory.path} 中未找到同一设备的 1..5 通道 '
        '*_eeg_EP_<id>-ch<id>.csv 文件。',
      );
    }
    candidates.sort((a, b) => a.key.compareTo(b.key));
    final files = candidates.first.value;
    final channels = <_CsvChannel>[];
    for (var channelId = 1; channelId <= 5; channelId++) {
      channels.add(await _readChannel(files[channelId]!));
    }
    return channels;
  }

  static Future<_CsvChannel> _readChannel(File file) async {
    final timestamps = <int>[];
    final values = <double>[];
    await for (final line in file
        .openRead()
        .transform(systemEncoding.decoder)
        .transform(const LineSplitter())) {
      if (line.trim().isEmpty) continue;
      final columns = line.split(',');
      if (columns.length < 3) continue;
      final timestamp = int.tryParse(columns[0].trim());
      final value = double.tryParse(columns[2].trim());
      if (timestamp == null || value == null || !value.isFinite) continue;
      if (timestamps.isNotEmpty && timestamp < timestamps.last) {
        throw StroopEegCsvException(
          'EEG CSV 时间戳不是递增顺序：${file.path}',
        );
      }
      if (timestamps.isNotEmpty && timestamp == timestamps.last) {
        values[values.length - 1] = value;
      } else {
        timestamps.add(timestamp);
        values.add(value);
      }
    }
    if (timestamps.length < 2) {
      throw StroopEegCsvException('EEG CSV 有效时间点不足：${file.path}');
    }
    return _CsvChannel(timestamps, values);
  }

  static List<double> _interpolateAtOneMillisecond(
      _CsvChannel channel, int startMs, int length) {
    final result = List<double>.filled(length, 0);
    var sourceIndex = 0;
    for (var outputIndex = 0; outputIndex < length; outputIndex++) {
      final target = startMs + outputIndex;
      while (sourceIndex + 1 < channel.timestamps.length &&
          channel.timestamps[sourceIndex + 1] < target) {
        sourceIndex++;
      }
      if (sourceIndex + 1 >= channel.timestamps.length) {
        result[outputIndex] = channel.values[sourceIndex];
        continue;
      }
      final leftTime = channel.timestamps[sourceIndex];
      final rightTime = channel.timestamps[sourceIndex + 1];
      final ratio = rightTime == leftTime
          ? 0.0
          : (target - leftTime) / (rightTime - leftTime);
      result[outputIndex] = channel.values[sourceIndex] +
          (channel.values[sourceIndex + 1] - channel.values[sourceIndex]) *
              ratio.clamp(0.0, 1.0);
    }
    return result;
  }
}
