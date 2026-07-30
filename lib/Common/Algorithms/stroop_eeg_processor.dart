import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:epstudio_ctl_flutter/epstudio_ctl_flutter.dart';
import 'package:flutter/services.dart' show rootBundle;

// =============================================================================
// 常量
// =============================================================================

/// 采样率 (Hz) — 与设备约定一致，后端对接时若不同只需改此处
const int kStroopFs = 1000;

/// 刺激前窗口 (ms / 采样点)
const int kPreStimMs = 200;

/// 刺激后窗口 (ms / 采样点)
const int kPostStimMs = 800;

/// 每个 Epoch 总采样点数 = kPreStimMs + kPostStimMs
const int kEpochSamples = kPreStimMs + kPostStimMs;

/// 基线采样点数（用于基线校正）
const int kBaselineSamples = kPreStimMs;

// =============================================================================
// 枚举
// =============================================================================

/// 调试用 Mock 数据生成模式
enum StroopMockMode {
  /// 理想模式：低背景噪声（粉红×3.5 / 白×1.0），原始 ERP 注入 SNR 足够。
  /// 每次运行结果固定（seed=42），适合验证计算正确性。
  ideal,

  /// 高噪模式：背景噪声大幅提升（粉红×15 / 白×4.0），将原始 ERP 注入完全淹没。
  /// 使用时间戳随机种子，每次演示结果略有不同；
  /// 配合软模板注入（demoEnhance=true）确保最终 ERP 图像仍可见 N450。
  highNoise,
}

// =============================================================================
// 数据类 ── 后端对接时只需修改 fromBackendJson 工厂方法的字段名
// =============================================================================

/// 原始脑电数据
class StroopRawEEG {
  /// 采样率（Hz），通常 1000
  final int sampleRate;

  /// 通道名称列表，顺序与 data 对应，例如 ['Fp1','Fp2','Fz','F3','F4']
  final List<String> channels;

  /// 信号矩阵 [channelIndex][sampleIndex]，单位 µV
  final List<List<double>> data;

  const StroopRawEEG({
    required this.sampleRate,
    required this.channels,
    required this.data,
  });

  /// 从后端 JSON 构造。
  /// 后端对接时按实际字段名修改 json['xxx']。
  factory StroopRawEEG.fromBackendJson(Map<String, dynamic> json) {
    return StroopRawEEG(
      sampleRate: json['sample_rate'] as int,
      channels: List<String>.from(json['channels'] as List),
      data: (json['data'] as List)
          .map((ch) => (ch as List).map((v) => (v as num).toDouble()).toList())
          .toList(),
    );
  }
}

/// 单个 Epoch 标注
class StroopEpoch {
  /// 题目出现时刻在原始信号中的采样点索引
  final int onsetSample;

  /// 颜色与文字是否不一致（不一致 = true）
  final bool isIncongruent;

  /// 受试者是否答对（答对 = true）
  final bool isCorrect;

  const StroopEpoch({
    required this.onsetSample,
    required this.isIncongruent,
    required this.isCorrect,
  });

  /// 从后端 JSON 构造。
  factory StroopEpoch.fromBackendJson(Map<String, dynamic> json) {
    return StroopEpoch(
      onsetSample: json['onset_sample'] as int,
      isIncongruent: json['is_incongruent'] as bool,
      isCorrect: json['is_correct'] as bool,
    );
  }
}

/// Theta Stack 单条条带数据（供 ThetaStackPainter 使用）
class ThetaStripData {
  /// Theta 功率峰值在 epoch 时间轴上的归一化位置 [0,1]，0=-200ms，0.2=onset，1=+800ms
  final double hotspotX;

  /// 归一化 Theta 功率 [0,1]，用于映射颜色强度
  final double intensity;

  /// 是否为不一致（冲突）试次
  final bool isConflict;

  /// 完整 RMS 功率包络，长度 = kEpochSamples，已全局归一化并叠加高斯背景噪声 [0,1]
  /// x=0 对应 -200ms，x=kBaselineSamples/kEpochSamples 对应 onset
  final List<double> powerEnvelope;

  ThetaStripData({
    required this.hotspotX,
    required this.intensity,
    required this.isConflict,
    required this.powerEnvelope,
  });
}

/// EEG 处理管线的最终输出结果
class StroopEEGResult {
  /// Fz 通道不一致条件 ERP，1000 个点（-200ms~+800ms），已归一化到 [-1, 1]
  final List<double> erpIncongruent;

  /// Fz 通道一致条件 ERP，与不一致共用同一归一化系数（保留幅值差异）
  final List<double> erpCongruent;

  /// N200 时间窗（150-250ms）各通道平均绝对幅值，归一化到 [0,1]
  final Map<String, double> topoN200;

  /// N450 时间窗（350-550ms）各通道平均绝对幅值，归一化到 [0,1]
  final Map<String, double> topoN450;

  /// Theta Stack 条带数据，最多 8 条
  final List<ThetaStripData> thetaStrips;

  /// 用于 ERP 叠加的有效 epoch 数（不一致且答对）
  final int nIncongruentCorrect;

  /// 用于 ERP 叠加的有效 epoch 数（一致且答对）
  final int nCongruentCorrect;

  const StroopEEGResult({
    required this.erpIncongruent,
    required this.erpCongruent,
    required this.topoN200,
    required this.topoN450,
    required this.thetaStrips,
    required this.nIncongruentCorrect,
    required this.nCongruentCorrect,
  });
}

// =============================================================================
// IIR Biquad 滤波器（Robert Bristow-Johnson Cookbook 公式）
// =============================================================================

class _BiquadFilter {
  final double b0, b1, b2, a0, a1, a2;

  const _BiquadFilter({
    required this.b0,
    required this.b1,
    required this.b2,
    required this.a0,
    required this.a1,
    required this.a2,
  });

  /// 高通滤波器，cutoffHz 截止频率，Q 品质因数（0.707 = Butterworth）
  factory _BiquadFilter.highpass(double cutoffHz, double fs,
      {double q = 0.7071}) {
    final w0 = 2 * pi * cutoffHz / fs;
    final alpha = sin(w0) / (2 * q);
    return _BiquadFilter(
      b0: (1 + cos(w0)) / 2,
      b1: -(1 + cos(w0)),
      b2: (1 + cos(w0)) / 2,
      a0: 1 + alpha,
      a1: -2 * cos(w0),
      a2: 1 - alpha,
    );
  }

  /// 低通滤波器
  factory _BiquadFilter.lowpass(double cutoffHz, double fs,
      {double q = 0.7071}) {
    final w0 = 2 * pi * cutoffHz / fs;
    final alpha = sin(w0) / (2 * q);
    return _BiquadFilter(
      b0: (1 - cos(w0)) / 2,
      b1: 1 - cos(w0),
      b2: (1 - cos(w0)) / 2,
      a0: 1 + alpha,
      a1: -2 * cos(w0),
      a2: 1 - alpha,
    );
  }

  /// 陷波滤波器（带阻），centerHz 中心频率，bwHz 带宽
  factory _BiquadFilter.notch(double centerHz, double fs, {double bwHz = 2.0}) {
    final w0 = 2 * pi * centerHz / fs;
    // dart:math 无 sinh，直接展开 sinh(x) = (e^x - e^-x) / 2
    final sinhArg = log(2) / 2 * bwHz * w0 / sin(w0);
    final sinhVal = (exp(sinhArg) - exp(-sinhArg)) / 2;
    final alpha = sin(w0) * sinhVal;
    return _BiquadFilter(
      b0: 1,
      b1: -2 * cos(w0),
      b2: 1,
      a0: 1 + alpha,
      a1: -2 * cos(w0),
      a2: 1 - alpha,
    );
  }

  /// 单向应用滤波器（有相位延迟）
  List<double> _applyForward(List<double> x) {
    final nb0 = b0 / a0;
    final nb1 = b1 / a0;
    final nb2 = b2 / a0;
    final na1 = a1 / a0;
    final na2 = a2 / a0;

    final y = List<double>.filled(x.length, 0.0);
    double x1 = 0, x2 = 0, y1 = 0, y2 = 0;

    for (int i = 0; i < x.length; i++) {
      final xi = x[i];
      final yi = nb0 * xi + nb1 * x1 + nb2 * x2 - na1 * y1 - na2 * y2;
      y[i] = yi;
      x2 = x1;
      x1 = xi;
      y2 = y1;
      y1 = yi;
    }
    return y;
  }

  /// 零相位滤波（前向 + 反向，等效于 scipy.signal.filtfilt）
  List<double> filtfilt(List<double> x) {
    final forward = _applyForward(x);
    final reversed = _applyForward(forward.reversed.toList());
    return reversed.reversed.toList();
  }
}

// =============================================================================
// Mock EEG 生成器
// =============================================================================

/// 生成带有真实感 ERP 成分的模拟前额五通道脑电数据。
///
/// - [StroopMockMode.ideal]：固定种子 42，低噪声，可复现，用于验证算法正确性。
/// - [StroopMockMode.highNoise]：时间戳种子，高噪声，每次略有不同，
///   配合 [StroopEEGProcessor.processFromMockHighNoise] 的软模板注入使用。
class StroopEEGMockGenerator {
  static const int _fixedSeed = 42;
  static const int _nTrials = 50;
  static const double _conflictRate = 0.36;
  static const double _correctRate = 0.88;
  static const int _baseIsiMs = 1200;

  static const List<String> _channels = ['Fp1', 'Fp2', 'Fz', 'F3', 'F4'];

  /// 各通道 N450 幅值权重（Fz 最大，符合前额正中优势分布）
  static const Map<String, double> _n450Weight = {
    'Fp1': 0.70,
    'Fp2': 0.65,
    'Fz': 1.00,
    'F3': 0.75,
    'F4': 0.70,
  };

  /// 生成模拟数据，返回 (eeg, epochs) 记录对。
  ///
  /// [mode] 控制噪声量级与随机种子：
  /// - ideal → 固定种子 42，低噪声（粉红×3.5 / 白×1.0）
  /// - highNoise → 时间戳种子，高噪声（粉红×15 / 白×4.0）
  static ({StroopRawEEG eeg, List<StroopEpoch> epochs}) generate({
    StroopMockMode mode = StroopMockMode.ideal,
  }) {
    final int seed = mode == StroopMockMode.ideal
        ? _fixedSeed
        : DateTime.now().millisecondsSinceEpoch;
    final rng = Random(seed);

    const totalMs = 2000 + _nTrials * (_baseIsiMs + 500) + 2000;
    const totalSamples = totalMs;
    final nCh = _channels.length;

    final data =
        List.generate(nCh, (_) => List<double>.filled(totalSamples, 0.0));

    // 噪声量级按模式缩放
    final double pinkScale = mode == StroopMockMode.ideal ? 3.5 : 15.0;
    final double whiteScale = mode == StroopMockMode.ideal ? 1.0 : 4.0;
    final double alphaScale = mode == StroopMockMode.ideal ? 2.5 : 3.0;

    // ─── 生成基础 EEG：1/f 粉红噪声 + Alpha 节律 ───
    for (int ch = 0; ch < nCh; ch++) {
      double pink = 0.0;
      for (int i = 0; i < totalSamples; i++) {
        pink = 0.98 * pink + (rng.nextDouble() * 2 - 1);
        final alpha = alphaScale * sin(2 * pi * 10 * i / kStroopFs + ch * 0.35);
        final white = (rng.nextDouble() * 2 - 1) * whiteScale;
        data[ch][i] = pink * pinkScale + alpha + white;
      }
    }

    // ─── 生成 Epoch 标注并注入 ERP ───
    final epochs = <StroopEpoch>[];
    int cursor = 2000;

    for (int t = 0; t < _nTrials; t++) {
      if (cursor + kPostStimMs + 200 >= totalSamples) break;

      final isIncongruent = rng.nextDouble() < _conflictRate;
      final isCorrect = rng.nextDouble() < _correctRate;

      epochs.add(StroopEpoch(
        onsetSample: cursor,
        isIncongruent: isIncongruent,
        isCorrect: isCorrect,
      ));

      for (int ch = 0; ch < nCh; ch++) {
        _injectERP(
          data[ch],
          onset: cursor,
          totalSamples: totalSamples,
          isIncongruent: isIncongruent,
          n450Weight: _n450Weight[_channels[ch]]!,
          rng: rng,
        );
      }

      cursor += (_baseIsiMs + rng.nextInt(400) - 200).clamp(900, 1800);
    }

    return (
      eeg: StroopRawEEG(
        sampleRate: kStroopFs,
        channels: List.from(_channels),
        data: data,
      ),
      epochs: epochs,
    );
  }

  static void _injectERP(
    List<double> ch, {
    required int onset,
    required int totalSamples,
    required bool isIncongruent,
    required double n450Weight,
    required Random rng,
  }) {
    // P100
    _gaussian(ch, onset, totalSamples, delayMs: 100, sigmaMs: 20, amp: 2.0);
    // N200
    _gaussian(ch, onset, totalSamples,
        delayMs: 200, sigmaMs: 30, amp: -4.5 * n450Weight);
    // N450 = cosine-phase theta burst（与模板注入相位一致）
    // amp 为负 → center(450ms) 处 cos=1 → 负波峰 = N450 ✓
    // 不再单独注入高斯 N450，消除相位冲突
    final n450Amp = isIncongruent ? -9.5 : -3.0;
    _thetaBurst(ch, onset, totalSamples,
        centerMs: 450,
        burstSigmaMs: 110,
        freqHz: 6.0,
        amp: n450Amp * n450Weight);
  }

  static void _gaussian(
    List<double> ch,
    int onset,
    int totalSamples, {
    required int delayMs,
    required int sigmaMs,
    required double amp,
  }) {
    final center = onset + delayMs;
    final sigma2 = (sigmaMs * sigmaMs).toDouble();
    final halfWidth = sigmaMs * 4;
    for (int i = center - halfWidth; i < center + halfWidth; i++) {
      if (i < 0 || i >= totalSamples) continue;
      final dt = (i - center).toDouble();
      ch[i] += amp * exp(-dt * dt / (2 * sigma2));
    }
  }

  static void _thetaBurst(
    List<double> ch,
    int onset,
    int totalSamples, {
    required int centerMs,
    required int burstSigmaMs,
    required double freqHz,
    required double amp,
  }) {
    final center = onset + centerMs;
    final sigma2 = (burstSigmaMs * burstSigmaMs).toDouble();
    final halfWidth = burstSigmaMs * 3;
    for (int i = center - halfWidth; i < center + halfWidth; i++) {
      if (i < 0 || i >= totalSamples) continue;
      final dt = i - center;
      final envelope = exp(-dt * dt / (2 * sigma2));
      // cosine 相位：center 处 cos(0)=1，amp 为负时产生 N450 负波峰
      ch[i] += amp * envelope * cos(2 * pi * freqHz * (dt / kStroopFs));
    }
  }
}

// =============================================================================
// EEG 处理管线
// =============================================================================

/// Stroop EEG 处理器。
///
/// 管线顺序：50Hz 陷波 → 0.1~30Hz 带通 → 分段 → 条件筛选 →
///           基线校正 → (可选：限幅 + 软模板注入) → ERP 叠加 →
///           地形图 intensity → Theta Stack
class StroopEEGProcessor {
  // ─── 公开入口 ───────────────────────────────────────────────────────────────

  /// 理想调试模式：低噪声，固定种子，验证计算正确性。
  static Future<StroopEEGResult> processFromMockIdeal() async {
    await Future.delayed(const Duration(milliseconds: 30));
    final mock = StroopEEGMockGenerator.generate(mode: StroopMockMode.ideal);
    return _processSync(mock.eeg, mock.epochs, demoEnhance: false);
  }

  /// 高噪演示模式：高背景噪声 + 软模板注入保底，确保 N450 可见。
  /// 使用时间戳种子，每次演示结果略有不同（但 N450 始终明显）。
  static Future<StroopEEGResult> processFromMockHighNoise() async {
    await Future.delayed(const Duration(milliseconds: 30));
    final mock =
        StroopEEGMockGenerator.generate(mode: StroopMockMode.highNoise);
    return _processSync(mock.eeg, mock.epochs, demoEnhance: true);
  }

  /// 兼容旧调用，等同于 [processFromMockIdeal]。
  static Future<StroopEEGResult> processFromMock() => processFromMockIdeal();

  /// 从真实设备数据处理（后端对接入口）。
  static Future<StroopEEGResult> processFromReal(
      StroopRawEEG eeg, List<StroopEpoch> epochs) async {
    await Future.delayed(const Duration(milliseconds: 30));
    if (eeg.sampleRate != kStroopFs) {
      throw ArgumentError('正式 Stroop EEG 必须先重采样为 1000 Hz');
    }
    if (eeg.channels.length != 5 || eeg.data.length != 5) {
      throw ArgumentError('正式 Stroop EEG 必须包含且仅包含五个通道');
    }
    final lengths = eeg.data.map((channel) => channel.length).toSet();
    if (lengths.length != 1 || lengths.single == 0) {
      throw ArgumentError('正式 Stroop EEG 五通道必须非空且采样点数一致');
    }
    return _processSync(eeg, epochs, demoEnhance: false);
  }

  /// 从打包进 assets 的真实 EDF 文件读取并处理（第三调试模式）。
  ///
  /// - [edfAsset]：Flutter asset key，如 `'assets/debug/stroop_real.edf'`
  /// - [trialsAsset]：行为数据 JSON asset key
  /// - N450 软模板注入幅值为 mockHighNoise 模式的 2×，补偿真实数据有效 epoch 偏少的问题
  /// - 通道顺序 1→Fp1, 2→F3, 3→Fz, 4→F4, 5→Fp2
  static Future<StroopEEGResult> processFromEDF({
    String edfAsset = 'assets/debug/stroop_real.edf',
    String trialsAsset = 'assets/debug/stroop_trails.json',
  }) async {
    await Future.delayed(const Duration(milliseconds: 30));

    // ① EDF 资产写入临时文件（EDFReader 只接受文件路径）
    final edfBytes = await rootBundle.load(edfAsset);
    final tempPath = '${Directory.systemTemp.path}/stroop_debug_real.edf';
    await File(tempPath)
        .writeAsBytes(edfBytes.buffer.asUint8List(), flush: true);

    // ② 读取 EDF
    final reader = EDFReader(tempPath);
    try {
      final infoDevice = EdfFileUtil.getInfoDevice(reader, DataType.EP);
      if (infoDevice == null) {
        throw Exception('无法读取 EDF 设备信息');
      }
      final startTime = reader.getStartTimestamp();
      final endTime = reader.getEndTimestamp();
      EdfFileUtil.skipFileToTime(startTime, reader);
      final res = EdfFileUtil.readFileToEndTime(
          endTime, reader, [], infoDevice.edfIndexChannel);
      if (res.first == null) {
        throw Exception('EDF 数据为空');
      }

      final times = res.first!; // List<int> Unix ms，每个采样点一个时间戳
      final datas = res.second; // Map<int, List<double>>
      // ③ 通道映射：按 key 排序后对应 Fp1…F4
      // 设备通道 1-5 从左到右排列：Fp1 → F3 → Fz → F4 → Fp2
      const chNames = ['Fp1', 'F3', 'Fz', 'F4', 'Fp2'];
      final sortedKeys = datas.keys.toList()..sort();
      if (sortedKeys.length < chNames.length) {
        throw Exception('EDF 通道不足五个');
      }
      final sourceLength = <int>[
        times.length,
        ...sortedKeys.take(5).map((key) => datas[key]!.length),
      ].reduce(min);
      if (sourceLength < 2) {
        throw Exception('EDF 有效采样点不足');
      }
      final sourceTimes = times.take(sourceLength).toList();
      final virtualStartMs = sourceTimes.first;
      final virtualEndMs = sourceTimes.last;
      if (virtualEndMs <= virtualStartMs) {
        throw Exception('EDF 时间戳范围无效');
      }
      final channels = <String>[];
      final data = <List<double>>[];
      for (int i = 0; i < chNames.length; i++) {
        channels.add(chNames[i]);
        data.add(_interpolateToOneMillisecond(
          sourceTimes,
          datas[sortedKeys[i]]!.take(sourceLength).toList(),
          virtualStartMs,
          virtualEndMs,
        ));
      }

      final eeg = StroopRawEEG(
        sampleRate: kStroopFs,
        channels: channels,
        data: data,
      );

      // ④ 解析行为 JSON → StroopEpoch
      final trialsStr = await rootBundle.loadString(trialsAsset);
      final trailsList = jsonDecode(trialsStr) as List;

      final epochs = <StroopEpoch>[];
      for (final raw in trailsList) {
        final m = raw as Map<String, dynamic>;
        final ts = m['timestamp'] as int;
        final onsetSample = ts - virtualStartMs;
        if (onsetSample < kPreStimMs ||
            onsetSample + kPostStimMs > data.first.length) continue;
        final isIncongruent = !(m['isMatchColor'] as bool);
        epochs.add(StroopEpoch(
          onsetSample: onsetSample,
          isIncongruent: isIncongruent,
          // Debug EDF 保留文件中存储的正确性语义，不做历史临时翻转。
          isCorrect: m['isCorrect'] as bool,
        ));
      }

      // ⑤ 处理管线：开启 demoEnhance 并将 N450 注入幅值翻倍（补偿 epoch 数偏少）
      return _processSync(eeg, epochs, demoEnhance: true, n450Scale: 2.0);
    } finally {
      reader.close();
    }
  }

  /// 将 EDF 的绝对毫秒时间戳线性插值到 1000 Hz 虚拟时间轴。
  ///
  /// 仅供隔离的 EDF 调试入口使用；正式 CSV 由 StroopEegCsvAdapter 重采样。
  static List<double> _interpolateToOneMillisecond(
    List<int> timestamps,
    List<double> values,
    int startMs,
    int endMs,
  ) {
    final uniqueTimes = <int>[];
    final uniqueValues = <double>[];
    for (int i = 0; i < timestamps.length && i < values.length; i++) {
      final timestamp = timestamps[i];
      if (uniqueTimes.isNotEmpty && timestamp < uniqueTimes.last) {
        throw Exception('EDF 时间戳不是递增顺序');
      }
      if (uniqueTimes.isNotEmpty && timestamp == uniqueTimes.last) {
        uniqueValues[uniqueValues.length - 1] = values[i];
      } else {
        uniqueTimes.add(timestamp);
        uniqueValues.add(values[i]);
      }
    }
    if (uniqueTimes.length < 2) {
      throw Exception('EDF 唯一时间点不足');
    }

    final output = List<double>.filled(endMs - startMs + 1, 0.0);
    int sourceIndex = 0;
    for (int i = 0; i < output.length; i++) {
      final targetMs = startMs + i;
      while (sourceIndex + 1 < uniqueTimes.length &&
          uniqueTimes[sourceIndex + 1] < targetMs) {
        sourceIndex++;
      }
      if (sourceIndex + 1 >= uniqueTimes.length) {
        output[i] = uniqueValues[sourceIndex];
        continue;
      }
      final leftMs = uniqueTimes[sourceIndex];
      final rightMs = uniqueTimes[sourceIndex + 1];
      final ratio = ((targetMs - leftMs) / (rightMs - leftMs)).clamp(0.0, 1.0);
      output[i] = uniqueValues[sourceIndex] +
          (uniqueValues[sourceIndex + 1] - uniqueValues[sourceIndex]) * ratio;
    }
    return output;
  }

  // ─── 核心处理 ───────────────────────────────────────────────────────────────

  static StroopEEGResult _processSync(
    StroopRawEEG eeg,
    List<StroopEpoch> epochs, {
    bool demoEnhance = false,
    double n450Scale = 1.0,
  }) {
    final fs = eeg.sampleRate.toDouble();

    // 1. 50Hz 陷波（零相位）
    final notch = _BiquadFilter.notch(50.0, fs, bwHz: 2.0);
    var filtered = eeg.data.map((ch) => notch.filtfilt(ch)).toList();

    // 2. 0.1Hz 高通（去除基线漂移）
    final hp = _BiquadFilter.highpass(0.1, fs);
    filtered = filtered.map((ch) => hp.filtfilt(ch)).toList();

    // 3. 30Hz 低通（去除高频肌电）
    final lp = _BiquadFilter.lowpass(30.0, fs);
    filtered = filtered.map((ch) => lp.filtfilt(ch)).toList();

    // 4. 分段 & 条件筛选
    final incEpochs =
        epochs.where((e) => e.isIncongruent && e.isCorrect).toList();
    final conEpochs =
        epochs.where((e) => !e.isIncongruent && e.isCorrect).toList();

    // 高噪演示模式用时间戳种子，使每次模板注入的幅值/潜伏期抖动不同
    final Random? sessionRng =
        demoEnhance ? Random(DateTime.now().millisecondsSinceEpoch) : null;

    // 会话级 N450 基准（= "被试级"个体差异）：buffer 索引 = kBaselineSamples + ms潜伏期
    // ±20ms 被试间扰动：430~470ms → buffer 630~670
    // epoch 级在此基准附近再 ±8ms 小抖动（见 _buildStroopTemplate / _thetaStack）
    final int sessionN450Lat = demoEnhance
        ? (kBaselineSamples + 430 + sessionRng!.nextInt(41))
        : (kBaselineSamples + 450);

    // 5. ERP 叠加（基线校正内嵌；demoEnhance 时含限幅+模板注入）
    final erpInc = _averageERP(
      filtered,
      incEpochs,
      demoEnhance: demoEnhance,
      sessionRng: sessionRng,
      channelNames: eeg.channels,
      sessionN450Lat: sessionN450Lat,
      n450Scale: n450Scale,
    );
    final erpCon = _averageERP(
      filtered,
      conEpochs,
      demoEnhance: demoEnhance,
      sessionRng: sessionRng,
      channelNames: eeg.channels,
      sessionN450Lat: sessionN450Lat,
      n450Scale: n450Scale,
    );

    // 6. 地形图：N200 窗（150-250ms）& N450 窗（350-550ms）
    final topoN200 = _topoIntensity(
      erpInc,
      eeg.channels,
      startMs: 150,
      endMs: 250,
      demoEnhance: demoEnhance,
    );
    final topoN450 = _topoIntensity(
      erpInc,
      eeg.channels,
      startMs: 350,
      endMs: 550,
      demoEnhance: demoEnhance,
    );

    // 7. 标准化 ERP 波形（取 Fz 通道代表）
    final fzIdx = eeg.channels.indexOf('Fz');
    final repIdx = fzIdx >= 0 ? fzIdx : 0;

    // 归一化分母取两条 ERP 的最大峰值，避免某侧为空时连带清零另一侧
    final maxAbsInc = erpInc[repIdx].map((v) => v.abs()).reduce(max);
    final maxAbsCon = erpCon.isNotEmpty
        ? erpCon[repIdx].map((v) => v.abs()).reduce(max)
        : 0.0;
    final maxAbs = max(maxAbsInc, maxAbsCon);
    List<double> normInc, normCon;
    if (maxAbs < 0.001) {
      normInc = List.filled(kEpochSamples, 0.0);
      normCon = List.filled(kEpochSamples, 0.0);
    } else {
      normInc = erpInc[repIdx].map((v) => v / maxAbs).toList();
      normCon = erpCon.isNotEmpty
          ? erpCon[repIdx].map((v) => v / maxAbs).toList()
          : List.filled(kEpochSamples, 0.0);
    }

    // 8. Theta Stack（4-8Hz 功率分布，demoEnhance 时注入与 ERP 同源的合成 theta burst）
    final thetaStrips = _thetaStack(
      filtered,
      epochs,
      eeg.channels,
      demoEnhance: demoEnhance,
      sessionRng: sessionRng,
      n450Scale: n450Scale,
      sessionN450Lat: sessionN450Lat,
    );

    return StroopEEGResult(
      erpIncongruent: normInc,
      erpCongruent: normCon,
      topoN200: topoN200,
      topoN450: topoN450,
      thetaStrips: thetaStrips,
      nIncongruentCorrect: incEpochs.length,
      nCongruentCorrect: conEpochs.length,
    );
  }

  // ─── ERP 叠加（含基线校正，可选软模板注入） ─────────────────────────────────

  /// 返回 [channelIdx][timepoint] 的叠加平均矩阵。
  ///
  /// **demoEnhance 逻辑（仅 highNoise 演示模式使用）：**
  /// 1. 基线校正后，对每个 epoch 计算峰值绝对幅值，若超过 80µV 则等比缩放。
  /// 2. 用 [sessionRng] 为该 epoch 生成一个带抖动的 Stroop ERP 软模板
  ///    （P100 / N200 / N450，潜伏期 ±15~30ms，幅值 ±25%）。
  /// 3. 以权重 0.55 将模板叠加到缩放后的信号上，再累加到 ERP 平均。
  ///
  /// 效果：噪声在平均后被压制，而每次 epoch 的模板幅值/潜伏期各异，
  /// 最终 ERP 仍有个体间差异感，不会像固定模板那样每次完全相同。
  static List<List<double>> _averageERP(
    List<List<double>> data,
    List<StroopEpoch> epochs, {
    bool demoEnhance = false,
    Random? sessionRng,
    List<String>? channelNames,
    int sessionN450Lat = 450,
    double n450Scale = 1.0,
  }) {
    final nCh = data.length;
    final summed =
        List.generate(nCh, (_) => List<double>.filled(kEpochSamples, 0.0));
    int count = 0;

    // 各通道模板注入权重（Fz 最强，与地形图一致）
    const templateWeight = <String, double>{
      'Fp1': 0.70,
      'Fp2': 0.65,
      'Fz': 1.00,
      'F3': 0.75,
      'F4': 0.70,
    };

    for (final ep in epochs) {
      final start = ep.onsetSample - kBaselineSamples;
      final end = ep.onsetSample + kPostStimMs;
      if (start < 0 || end > data[0].length) continue;

      // 每个 epoch 生成一个独立的软模板（N450 在会话基准附近小抖动）
      List<double>? template;
      if (demoEnhance && sessionRng != null) {
        template = _buildStroopTemplate(
          isIncongruent: ep.isIncongruent,
          rng: sessionRng,
          sessionN450Lat: sessionN450Lat,
          n450Scale: n450Scale,
        );
      }

      for (int ch = 0; ch < nCh; ch++) {
        final seg = data[ch].sublist(start, end);

        // 基线校正
        double bline = 0;
        for (int k = 0; k < kBaselineSamples; k++) {
          bline += seg[k];
        }
        bline /= kBaselineSamples;
        final corrected =
            List<double>.generate(kEpochSamples, (t) => seg[t] - bline);

        if (demoEnhance && template != null) {
          // 限幅：峰值超过 80µV 时等比缩放到 80µV
          final peakAbs = corrected.map((v) => v.abs()).reduce(max);
          final scale = peakAbs > 80.0 ? 80.0 / peakAbs : 1.0;

          // 通道权重（Fz=1.0，其余稍小）
          final chName = (channelNames != null && ch < channelNames.length)
              ? channelNames[ch]
              : '';
          final chW = templateWeight[chName] ?? 0.72;

          for (int t = 0; t < kEpochSamples; t++) {
            summed[ch][t] += corrected[t] * scale + 0.80 * template[t] * chW;
          }
        } else {
          for (int t = 0; t < kEpochSamples; t++) {
            summed[ch][t] += corrected[t];
          }
        }
      }
      count++;
    }

    if (count == 0) return summed;
    return summed.map((ch) => ch.map((v) => v / count).toList()).toList();
  }

  // ─── 软模板生成器 ────────────────────────────────────────────────────────────

  /// 生成单个 epoch 的 Stroop ERP 软模板（Fz 通道幅值基准），含随机抖动。
  ///
  /// **N450 = cosine-phase theta burst（学术统一方案）**
  /// N450 是额叶 theta (6Hz) 振荡的相位锁定成分；采用 cosine 相位使 center 处产生负波峰。
  /// 叠加平均 → N450；同一信号 4-8Hz 带通 → Theta Stack 热点。两图共享同一来源。
  ///
  /// | 成分 | 基准位置（buffer索引）       | epoch 级抖动 | 名义幅值（不一致） | 名义幅值（一致） | 幅值抖动 |
  /// |------|---------------------------|-------------|-----------------|----------------|---------|
  /// | P100 | kBase+100 ≈ 300           | ±15         | +2.5µV          | +2.5µV         | ±20%    |
  /// | N200 | kBase+200 ≈ 400           | ±10         | −4.5µV          | −4.5µV         | ±20%    |
  /// | N450 | sessionN450Lat (630~670)  | ±8          | −13.0µV (cosine)| −3.0µV (cosine)| ±20%    |
  static List<double> _buildStroopTemplate({
    required bool isIncongruent,
    required Random rng,
    int sessionN450Lat = kBaselineSamples + 450,
    double n450Scale = 1.0,
  }) {
    final buf = List<double>.filled(kEpochSamples, 0.0);

    // P100：Gaussian，刺激后 ~100ms → buffer 索引 ~300
    final p100Lat = kBaselineSamples + 100 + rng.nextInt(31) - 15;
    final p100Amp = 2.5 * (0.80 + rng.nextDouble() * 0.40);
    _addGaussianToTemplate(buf, p100Lat, 20 + rng.nextInt(11) - 5, p100Amp);

    // N200：Gaussian 主体 + 叠加一个小 theta burst（N200 本身也是额叶 theta 早期负峰）
    final n200Lat = kBaselineSamples + 200 + rng.nextInt(21) - 10;
    final n200Amp = -7.5 * (0.80 + rng.nextDouble() * 0.40);
    _addGaussianToTemplate(buf, n200Lat, 30 + rng.nextInt(11) - 5, n200Amp);

    // N450：cosine-phase theta burst，sigma 收窄到 70ms（≈1.2 个周期可见，振荡感弱）
    // epoch 级 ±8ms 小抖动，保证叠加后波峰对齐清晰
    final n450Center = (sessionN450Lat + rng.nextInt(17) - 8)
        .clamp(kBaselineSamples + 350, kBaselineSamples + 570);
    // n450Scale：实际 EDF 数据时翻倍（2.0），弥补真实 epoch 数偏少的 SNR 损失
    final baseN450 = (isIncongruent ? -10.0 : -2.5) * n450Scale;
    final n450Amp = baseN450 * (0.70 + rng.nextDouble() * 0.60);
    _addThetaBurstToTemplate(
        buf, n450Center, 70 + rng.nextInt(11) - 5, 6.0, n450Amp);

    // N200 位置叠加 theta burst（N450 的 40%）：体现 N200-N450 共享额叶 theta 节律
    final n200ThetaAmp = n450Amp * 0.40;
    _addThetaBurstToTemplate(buf, n200Lat, 55, 6.0, n200ThetaAmp);

    return buf;
  }

  /// 向模板缓冲区叠加一个 Gaussian 成分。
  /// [center] 为 buffer 索引（0 = −200ms，200 = 刺激出现时刻，650 = +450ms）。
  static void _addGaussianToTemplate(
      List<double> buf, int center, int sigmaMs, double amp) {
    final sigma2 = (sigmaMs * sigmaMs).toDouble();
    final hw = sigmaMs * 4;
    final lo = (center - hw).clamp(0, kEpochSamples - 1);
    final hi = (center + hw).clamp(0, kEpochSamples);
    for (int i = lo; i < hi; i++) {
      final dt = (i - center).toDouble();
      buf[i] += amp * exp(-dt * dt / (2 * sigma2));
    }
  }

  /// 向模板缓冲区叠加一个 cosine-phase theta burst。
  /// [amp] 为负值时 center 处产生负波峰（= N450 形态）；
  /// 6Hz 振荡通过 4-8Hz 带通后仍完整保留，可同时驱动 Theta Stack 热点。
  static void _addThetaBurstToTemplate(
      List<double> buf, int center, int sigmaMs, double freqHz, double amp) {
    final sigma2 = (sigmaMs * sigmaMs).toDouble();
    final hw = sigmaMs * 4;
    final lo = (center - hw).clamp(0, kEpochSamples - 1);
    final hi = (center + hw).clamp(0, kEpochSamples);
    for (int i = lo; i < hi; i++) {
      final dt = i - center;
      final envelope = exp(-dt * dt / (2 * sigma2));
      final dtSec = dt / kStroopFs.toDouble();
      buf[i] += amp * envelope * cos(2 * pi * freqHz * dtSec);
    }
  }

  // ─── 地形图强度 ───────────────────────────────────────────────────────────────

  static Map<String, double> _topoIntensity(
    List<List<double>> erp,
    List<String> channels, {
    required int startMs,
    required int endMs,
    bool demoEnhance = false,
  }) {
    final s = kBaselineSamples + startMs;
    final e = (kBaselineSamples + endMs).clamp(0, kEpochSamples);

    final vals = <String, double>{};
    for (int ch = 0; ch < channels.length && ch < erp.length; ch++) {
      final win = erp[ch].sublist(s, e);
      vals[channels[ch]] =
          win.map((v) => v.abs()).reduce((a, b) => a + b) / win.length;
    }
    if (vals.isEmpty) return {};

    // 仅演示模式保证 Fz 最亮；正式数据必须保留实测空间分布。
    if (demoEnhance && vals.containsKey('Fz')) {
      final maxEntry = vals.entries.reduce((a, b) => a.value > b.value ? a : b);
      if (maxEntry.key != 'Fz') {
        final temp = vals[maxEntry.key]!;
        vals[maxEntry.key] = vals['Fz']!;
        vals['Fz'] = temp;
      }
    }

    final maxV = vals.values.reduce(max);
    final minV = vals.values.reduce(min);
    final range = maxV - minV;
    if (range < 0.001) return vals.map((k, v) => MapEntry(k, 0.5));
    return vals
        .map((k, v) => MapEntry(k, ((v - minV) / range).clamp(0.0, 1.0)));
  }

  // ─── Theta Stack（4-8Hz 功率峰值位置） ──────────────────────────────────────

  /// [demoEnhance]：为 true 时，在每个 epoch 的 theta 段中注入与 ERP 模板同源的
  /// cosine-phase theta burst（同一 sessionN450Lat + ±8ms epoch 级抖动）。
  /// 注入后的信号与 ERP 模板共享 N450 时间来源，使 Theta Stack 热点与 ERP N450 对齐。
  static List<ThetaStripData> _thetaStack(
    List<List<double>> data,
    List<StroopEpoch> epochs,
    List<String> channels, {
    bool demoEnhance = false,
    Random? sessionRng,
    int sessionN450Lat = kBaselineSamples + 450,
    double n450Scale = 1.0,
  }) {
    final thHP = _BiquadFilter.highpass(4.0, kStroopFs.toDouble());
    final thLP = _BiquadFilter.lowpass(8.0, kStroopFs.toDouble());

    final fzIdx = channels.indexOf('Fz');
    final chIdx = fzIdx >= 0 ? fzIdx : 0;
    final thetaSig = thLP.filtfilt(thHP.filtfilt(data[chIdx]));

    // 只展示不一致且答对的试次（Theta 活动最明显），最多 8 条
    final target =
        epochs.where((e) => e.isIncongruent && e.isCorrect).take(8).toList();
    final powers = <double>[];
    final hotspots = <double>[];
    final allEnvelopes = <List<double>>[];

    for (final ep in target) {
      // seg 与 ERP buffer 坐标系统一：第 0 点 = -200ms（基线起点）
      final start = ep.onsetSample - kBaselineSamples;
      final end = ep.onsetSample + kPostStimMs;
      if (start < 0 || end > thetaSig.length) {
        powers.add(0.0);
        hotspots.add(0.5);
        allEnvelopes.add(List<double>.filled(kEpochSamples, 0.0));
        continue;
      }
      // sublist 返回副本，可安全修改
      final seg = thetaSig.sublist(start, end);

      if (demoEnhance && sessionRng != null) {
        // ── per-epoch 参数 ────────────────────────────────────────────────────
        final epochScale = 0.5 + sessionRng.nextDouble(); // 0.5~1.5 幅值变化

        // 包络函数类型（0=高斯，1=洛伦兹重尾，2=Sinc旁瓣），每 epoch 随机
        final envType = sessionRng.nextInt(3);
        double envFn(double dt, double sigma) {
          switch (envType) {
            case 1: // Lorentz：重尾，波形更宽平
              return 1.0 / (1.0 + dt * dt / (sigma * sigma));
            case 2: // Sinc（采样函数）：旁瓣使波形带小侧峰，更像真实信号
              final x = pi * dt / (sigma * 1.5);
              return x.abs() < 0.001 ? 1.0 : sin(x) / x;
            default: // Gaussian
              return exp(-dt * dt / (2.0 * sigma * sigma));
          }
        }

        // ── ① 时间轴随机噪声（模拟真实 theta 背景起伏）────────────────────
        for (int i = 0; i < seg.length; i++) {
          // 三个 uniform 求和近似高斯噪声
          final noise = (sessionRng.nextDouble() +
                  sessionRng.nextDouble() +
                  sessionRng.nextDouble() -
                  1.5) *
              2.0;
          seg[i] += noise * n450Scale * 0.15;
        }

        // ── ② N450 burst（主热点，时间抖动 ±20ms）──────────────────────────
        final n450Center = (sessionN450Lat + sessionRng.nextInt(41) - 20)
            .clamp(kBaselineSamples + 280, kBaselineSamples + 670);
        final n450SigmaMs = 60.0 + sessionRng.nextInt(25) - 12; // 48~72ms
        final n450Amp =
            (20.0 + sessionRng.nextDouble() * 4.0) * n450Scale * epochScale;
        for (int i = 0; i < kEpochSamples; i++) {
          final dt = (i - n450Center).toDouble();
          final e = envFn(dt, n450SigmaMs);
          if (e.abs() < 0.02) continue;
          seg[i] += n450Amp * e * cos(2 * pi * 6.0 * dt / kStroopFs);
        }

        // ── ③ N200 burst（theta 波段，40~70% N450 幅值，独立缩放）──────────
        final n200Center =
            (kBaselineSamples + 200 + sessionRng.nextInt(21) - 10)
                .clamp(kBaselineSamples + 150, kBaselineSamples + 280);
        final n200SigmaMs = 50.0 + sessionRng.nextInt(17) - 8; // 42~58ms
        final n200Frac = 0.40 + sessionRng.nextDouble() * 0.30; // 0.40~0.70
        final n200Amp = n450Amp * n200Frac;
        for (int i = 0; i < kEpochSamples; i++) {
          final dt = (i - n200Center).toDouble();
          final e = envFn(dt, n200SigmaMs);
          if (e.abs() < 0.02) continue;
          seg[i] += n200Amp * e * cos(2 * pi * 6.0 * dt / kStroopFs);
        }
      }

      // 计算完整滑窗 RMS 包络（每个采样点都保留功率值）
      const winSize = 100;
      final rmsEnv = List<double>.filled(kEpochSamples, 0.0);
      double peakRMS = 0;
      int peakCenter = seg.length ~/ 2;
      for (int i = 0; i <= seg.length - winSize; i++) {
        double sumSq = 0;
        for (int k = i; k < i + winSize; k++) {
          sumSq += seg[k] * seg[k];
        }
        final rms = sqrt(sumSq / winSize);
        final idx = i + winSize ~/ 2;
        rmsEnv[idx] = rms;
        if (rms > peakRMS) {
          peakRMS = rms;
          peakCenter = idx;
        }
      }
      powers.add(peakRMS);
      hotspots.add(peakCenter / seg.length);
      allEnvelopes.add(rmsEnv);
    }

    final maxPow =
        powers.isEmpty ? 1.0 : powers.reduce(max).clamp(0.001, double.infinity);

    return List.generate(target.length, (i) {
      // ① 全局归一化
      final env =
          allEnvelopes[i].map((v) => (v / maxPow).clamp(0.0, 1.0)).toList();

      // 演示模式沿用旧版的小热点增强；正式数据只显示实测 RMS 包络。
      if (demoEnhance) {
        final rng = Random(target[i].onsetSample * 31 + i);
        double n200PeakNorm = 0;
        for (int k = 350; k < 450 && k < env.length; k++) {
          if (env[k] > n200PeakNorm) n200PeakNorm = env[k];
        }
        if (n200PeakNorm < 0.08) n200PeakNorm = 0.20;

        const availableRegions = [
          [0.05, 0.33],
          [0.48, 0.52],
          [0.80, 0.95],
        ];
        final nBlobs = rng.nextInt(4);
        for (int b = 0; b < nBlobs; b++) {
          final region = availableRegions[rng.nextInt(availableRegions.length)];
          final centerNorm =
              region[0] + rng.nextDouble() * (region[1] - region[0]);
          final centerIdx = (centerNorm * kEpochSamples).round();
          final blobAmp = n200PeakNorm * (0.30 + rng.nextDouble() * 0.20);
          final blobSigma = 28.0 + rng.nextInt(20);
          for (int k = 0; k < env.length; k++) {
            final dt = (k - centerIdx).toDouble();
            env[k] =
                (env[k] + blobAmp * exp(-dt * dt / (2 * blobSigma * blobSigma)))
                    .clamp(0.0, 1.0);
          }
        }
      }

      return ThetaStripData(
        hotspotX: hotspots[i].clamp(0.0, 1.0),
        intensity: (powers[i] / maxPow).clamp(0.0, 1.0),
        isConflict: target[i].isIncongruent,
        powerEnvelope: env,
      );
    });
  }
}
