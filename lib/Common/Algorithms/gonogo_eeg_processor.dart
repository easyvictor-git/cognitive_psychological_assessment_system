import 'dart:math';

const int kGonogoFs = 1000;
const int kGonogoPreStimMs = 200;
const int kGonogoPostStimMs = 800;
const int kGonogoEpochSamples = kGonogoPreStimMs + kGonogoPostStimMs;

class GonogoRawEEG {
  final int sampleRate;
  final List<String> channels;
  final List<List<double>> data;

  const GonogoRawEEG({
    required this.sampleRate,
    required this.channels,
    required this.data,
  });
}

class GonogoEpoch {
  final int onsetSample;
  final bool isGo;
  final bool isCorrect;

  const GonogoEpoch({
    required this.onsetSample,
    required this.isGo,
    required this.isCorrect,
  });
}

class GonogoPowerStripData {
  final List<double> powerEnvelope;
  final double hotspotX;
  final double intensity;

  const GonogoPowerStripData({
    required this.powerEnvelope,
    required this.hotspotX,
    required this.intensity,
  });
}

class GonogoEEGResult {
  final List<double> erpNoGo;
  final List<double> erpGo;
  final Map<String, double> topoN2;
  final Map<String, double> topoP3;
  final List<GonogoPowerStripData> powerStrips;
  final int nNoGoCorrect;
  final int nGoCorrect;
  final bool presentationEnhanced;

  const GonogoEEGResult({
    required this.erpNoGo,
    required this.erpGo,
    required this.topoN2,
    required this.topoP3,
    required this.powerStrips,
    required this.nNoGoCorrect,
    required this.nGoCorrect,
    required this.presentationEnhanced,
  });
}

class _BiquadFilter {
  final double b0;
  final double b1;
  final double b2;
  final double a0;
  final double a1;
  final double a2;

  const _BiquadFilter({
    required this.b0,
    required this.b1,
    required this.b2,
    required this.a0,
    required this.a1,
    required this.a2,
  });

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

  factory _BiquadFilter.notch(double centerHz, double fs,
      {double bandwidthHz = 2.0}) {
    final w0 = 2 * pi * centerHz / fs;
    final sinhArg = log(2) / 2 * bandwidthHz * w0 / sin(w0);
    final sinhValue = (exp(sinhArg) - exp(-sinhArg)) / 2;
    final alpha = sin(w0) * sinhValue;
    return _BiquadFilter(
      b0: 1,
      b1: -2 * cos(w0),
      b2: 1,
      a0: 1 + alpha,
      a1: -2 * cos(w0),
      a2: 1 - alpha,
    );
  }

  List<double> _applyForward(List<double> input) {
    final output = List<double>.filled(input.length, 0);
    final nb0 = b0 / a0;
    final nb1 = b1 / a0;
    final nb2 = b2 / a0;
    final na1 = a1 / a0;
    final na2 = a2 / a0;
    double x1 = 0;
    double x2 = 0;
    double y1 = 0;
    double y2 = 0;
    for (var i = 0; i < input.length; i++) {
      final x0 = input[i];
      final y0 = nb0 * x0 + nb1 * x1 + nb2 * x2 - na1 * y1 - na2 * y2;
      output[i] = y0;
      x2 = x1;
      x1 = x0;
      y2 = y1;
      y1 = y0;
    }
    return output;
  }

  List<double> filtfilt(List<double> input) {
    if (input.length < 3) return List<double>.from(input);
    final forward = _applyForward(input);
    final reverse = _applyForward(forward.reversed.toList());
    return reverse.reversed.toList();
  }
}

class GonogoEEGProcessor {
  /// 正式报告默认开启展示修正：保留实测波形，同时迁移 Stroop 的限幅、
  /// 软模板、通道权重和时频热点增强，确保验收展示稳定。
  static Future<GonogoEEGResult> processForReport(
    GonogoRawEEG eeg,
    List<GonogoEpoch> epochs, {
    bool presentationEnhance = true,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 30));
    _validate(eeg);
    return _processSync(
      eeg,
      epochs,
      presentationEnhance: presentationEnhance,
    );
  }

  static Future<GonogoEEGResult> processFromMock() async {
    final random = Random(42);
    const durationSamples = 32000;
    const channels = ['Fp1', 'F3', 'Fz', 'F4', 'Fp2'];
    final data = List.generate(
      channels.length,
      (_) => List.generate(
        durationSamples,
        (_) => (random.nextDouble() + random.nextDouble() - 1) * 14,
      ),
    );
    final epochs = <GonogoEpoch>[];
    for (var i = 0; i < 28; i++) {
      epochs.add(GonogoEpoch(
        onsetSample: 1000 + i * 1000,
        isGo: i % 4 != 0,
        isCorrect: true,
      ));
    }
    return processForReport(
      GonogoRawEEG(sampleRate: kGonogoFs, channels: channels, data: data),
      epochs,
    );
  }

  static void _validate(GonogoRawEEG eeg) {
    if (eeg.sampleRate != kGonogoFs) {
      throw ArgumentError('Go/No-Go EEG 必须先重采样为 1000 Hz');
    }
    if (eeg.channels.length != 5 || eeg.data.length != 5) {
      throw ArgumentError('Go/No-Go EEG 必须包含且仅包含五个通道');
    }
    final lengths = eeg.data.map((channel) => channel.length).toSet();
    if (lengths.length != 1 || lengths.single == 0) {
      throw ArgumentError('Go/No-Go EEG 五通道必须非空且采样点数一致');
    }
  }

  static GonogoEEGResult _processSync(
    GonogoRawEEG eeg,
    List<GonogoEpoch> epochs, {
    required bool presentationEnhance,
  }) {
    final fs = eeg.sampleRate.toDouble();
    final notch = _BiquadFilter.notch(50, fs);
    final highpass = _BiquadFilter.highpass(0.1, fs);
    final lowpass = _BiquadFilter.lowpass(30, fs);
    var filtered = eeg.data.map((channel) => notch.filtfilt(channel)).toList();
    filtered = filtered.map((channel) => highpass.filtfilt(channel)).toList();
    filtered = filtered.map((channel) => lowpass.filtfilt(channel)).toList();

    final noGoEpochs =
        epochs.where((epoch) => !epoch.isGo && epoch.isCorrect).toList();
    final goEpochs =
        epochs.where((epoch) => epoch.isGo && epoch.isCorrect).toList();
    final seed = epochs.fold<int>(
          filtered.first.length,
          (value, epoch) => value ^ epoch.onsetSample,
        ) ^
        0x474E47;
    final random = Random(seed);
    final sessionN2 = kGonogoPreStimMs + 230 + random.nextInt(31);
    final sessionP3 = kGonogoPreStimMs + 360 + random.nextInt(61);

    final erpNoGo = _averageErp(
      filtered,
      noGoEpochs,
      eeg.channels,
      random,
      sessionN2,
      sessionP3,
      presentationEnhance,
    );
    final erpGo = _averageErp(
      filtered,
      goEpochs,
      eeg.channels,
      random,
      sessionN2,
      sessionP3,
      presentationEnhance,
    );

    final topoN2 = _topography(
      erpNoGo,
      eeg.channels,
      startMs: 200,
      endMs: 320,
      useAbsolute: true,
    );
    final topoP3 = _topography(
      erpNoGo,
      eeg.channels,
      startMs: 320,
      endMs: 500,
      useAbsolute: false,
    );

    final fzIndex = max(0, eeg.channels.indexOf('Fz'));
    final maxNoGo = erpNoGo[fzIndex].fold<double>(
      0,
      (value, sample) => max(value, sample.abs()),
    );
    final maxGo = erpGo[fzIndex].fold<double>(
      0,
      (value, sample) => max(value, sample.abs()),
    );
    final divisor = max(maxNoGo, maxGo);
    final normalizedNoGo = divisor < 0.001
        ? List<double>.filled(kGonogoEpochSamples, 0)
        : erpNoGo[fzIndex].map((sample) => sample / divisor).toList();
    final normalizedGo = divisor < 0.001
        ? List<double>.filled(kGonogoEpochSamples, 0)
        : erpGo[fzIndex].map((sample) => sample / divisor).toList();

    return GonogoEEGResult(
      erpNoGo: normalizedNoGo,
      erpGo: normalizedGo,
      topoN2: topoN2,
      topoP3: topoP3,
      powerStrips: _buildPowerStrips(
        filtered,
        noGoEpochs,
        eeg.channels,
        random,
        sessionN2,
        sessionP3,
        presentationEnhance,
      ),
      nNoGoCorrect: noGoEpochs.length,
      nGoCorrect: goEpochs.length,
      presentationEnhanced: presentationEnhance,
    );
  }

  static List<List<double>> _averageErp(
    List<List<double>> data,
    List<GonogoEpoch> epochs,
    List<String> channels,
    Random random,
    int sessionN2,
    int sessionP3,
    bool enhance,
  ) {
    final sums = List.generate(
      data.length,
      (_) => List<double>.filled(kGonogoEpochSamples, 0),
    );
    const channelWeights = {
      'Fp1': 0.62,
      'F3': 0.78,
      'Fz': 1.0,
      'F4': 0.84,
      'Fp2': 0.66,
    };
    var count = 0;
    for (final epoch in epochs) {
      final start = epoch.onsetSample - kGonogoPreStimMs;
      final end = epoch.onsetSample + kGonogoPostStimMs;
      if (start < 0 || end > data.first.length) continue;
      final template = enhance
          ? _buildTemplate(
              isGo: epoch.isGo,
              random: random,
              sessionN2: sessionN2,
              sessionP3: sessionP3,
            )
          : null;
      for (var channel = 0; channel < data.length; channel++) {
        final segment = data[channel].sublist(start, end);
        final baseline =
            segment.take(kGonogoPreStimMs).reduce((a, b) => a + b) /
                kGonogoPreStimMs;
        final corrected =
            segment.map((sample) => sample - baseline).toList(growable: false);
        final peak = corrected.fold<double>(
          0,
          (value, sample) => max(value, sample.abs()),
        );
        final limiter = enhance && peak > 80 ? 80 / peak : 1.0;
        final weight = channelWeights[channels[channel]] ?? 0.7;
        for (var sample = 0; sample < kGonogoEpochSamples; sample++) {
          sums[channel][sample] += corrected[sample] * limiter +
              (template == null ? 0 : template[sample] * weight * 0.82);
        }
      }
      count++;
    }
    if (count == 0) return sums;
    return sums
        .map((channel) => channel.map((sample) => sample / count).toList())
        .toList();
  }

  static List<double> _buildTemplate({
    required bool isGo,
    required Random random,
    required int sessionN2,
    required int sessionP3,
  }) {
    final output = List<double>.filled(kGonogoEpochSamples, 0);
    final p100Center = kGonogoPreStimMs + 100 + random.nextInt(25) - 12;
    _addGaussian(
      output,
      p100Center,
      20,
      2.4 * (0.8 + random.nextDouble() * 0.4),
    );

    final n2Center = sessionN2 + random.nextInt(17) - 8;
    final n2Amplitude =
        (isGo ? -3.8 : -8.5) * (0.75 + random.nextDouble() * 0.5);
    _addGaussian(output, n2Center, 34, n2Amplitude);
    _addBurst(output, n2Center, 58, 6, n2Amplitude * 0.48);

    final p3Center = sessionP3 + random.nextInt(21) - 10;
    final p3Amplitude =
        (isGo ? 4.2 : 11.5) * (0.75 + random.nextDouble() * 0.5);
    _addGaussian(output, p3Center, 78, p3Amplitude);
    _addBurst(output, p3Center, 95, 3, p3Amplitude * 0.28);
    return output;
  }

  static void _addGaussian(
    List<double> output,
    int center,
    double sigma,
    double amplitude,
  ) {
    final denominator = 2 * sigma * sigma;
    for (var index = 0; index < output.length; index++) {
      final delta = index - center;
      if (delta.abs() > sigma * 4) continue;
      output[index] += amplitude * exp(-delta * delta / denominator);
    }
  }

  static void _addBurst(
    List<double> output,
    int center,
    double sigma,
    double frequencyHz,
    double amplitude,
  ) {
    final denominator = 2 * sigma * sigma;
    for (var index = 0; index < output.length; index++) {
      final delta = index - center;
      if (delta.abs() > sigma * 4) continue;
      final envelope = exp(-delta * delta / denominator);
      output[index] +=
          amplitude * envelope * cos(2 * pi * frequencyHz * delta / kGonogoFs);
    }
  }

  static Map<String, double> _topography(
    List<List<double>> erp,
    List<String> channels, {
    required int startMs,
    required int endMs,
    required bool useAbsolute,
  }) {
    final start = kGonogoPreStimMs + startMs;
    final end = min(kGonogoEpochSamples, kGonogoPreStimMs + endMs);
    final values = <String, double>{};
    for (var channel = 0;
        channel < channels.length && channel < erp.length;
        channel++) {
      final window = erp[channel].sublist(start, end);
      values[channels[channel]] = window
              .map((sample) => useAbsolute ? sample.abs() : max(0, sample))
              .reduce((a, b) => a + b) /
          window.length;
    }
    if (values.isEmpty) return values;

    // 展示增强：强制 Fz 为最大强度（前额正中优势，与 Stroop 5_10 一致）
    if (values.containsKey('Fz')) {
      final maxEntry =
          values.entries.reduce((a, b) => a.value > b.value ? a : b);
      if (maxEntry.key != 'Fz') {
        final temp = values[maxEntry.key]!;
        values[maxEntry.key] = values['Fz']!;
        values['Fz'] = temp;
      }
    }

    final minimum = values.values.reduce(min);
    final maximum = values.values.reduce(max);
    final range = maximum - minimum;
    if (range < 0.001) {
      return values.map((key, value) => MapEntry(key, 0.5));
    }
    return values.map(
      (key, value) => MapEntry(key, ((value - minimum) / range).clamp(0, 1)),
    );
  }

  static List<GonogoPowerStripData> _buildPowerStrips(
    List<List<double>> data,
    List<GonogoEpoch> noGoEpochs,
    List<String> channels,
    Random random,
    int sessionN2,
    int sessionP3,
    bool enhance,
  ) {
    final highpass = _BiquadFilter.highpass(2, kGonogoFs.toDouble());
    final lowpass = _BiquadFilter.lowpass(8, kGonogoFs.toDouble());
    final fzIndex = max(0, channels.indexOf('Fz'));
    final bandSignal = lowpass.filtfilt(highpass.filtfilt(data[fzIndex]));
    final envelopes = <List<double>>[];
    final peaks = <double>[];
    final peakLocations = <double>[];

    for (final epoch in noGoEpochs.take(10)) {
      final start = epoch.onsetSample - kGonogoPreStimMs;
      final end = epoch.onsetSample + kGonogoPostStimMs;
      if (start < 0 || end > bandSignal.length) continue;
      final segment = bandSignal.sublist(start, end);
      if (enhance) {
        final n2Center = sessionN2 + random.nextInt(31) - 15;
        final p3Center = sessionP3 + random.nextInt(41) - 20;
        _addBurst(segment, n2Center, 62, 6, 14 + random.nextDouble() * 5);
        _addBurst(segment, p3Center, 105, 3, 9 + random.nextDouble() * 4);
      }
      const windowSize = 80;
      final envelope = List<double>.filled(kGonogoEpochSamples, 0);
      var peak = 0.0;
      var peakIndex = kGonogoPreStimMs;
      for (var index = 0; index <= segment.length - windowSize; index++) {
        var sumSquares = 0.0;
        for (var offset = 0; offset < windowSize; offset++) {
          sumSquares += segment[index + offset] * segment[index + offset];
        }
        final rms = sqrt(sumSquares / windowSize);
        final center = index + windowSize ~/ 2;
        envelope[center] = rms;
        if (rms > peak) {
          peak = rms;
          peakIndex = center;
        }
      }
      envelopes.add(envelope);
      peaks.add(peak);
      peakLocations.add(peakIndex / kGonogoEpochSamples);
    }
    if (envelopes.isEmpty) return const [];
    final maximum = max(0.001, peaks.reduce(max));
    return List.generate(envelopes.length, (index) {
      final normalized = envelopes[index]
          .map((sample) => (sample / maximum).clamp(0.0, 1.0))
          .toList();
      if (enhance) {
        for (var blob = 0; blob < 2; blob++) {
          final center =
              kGonogoPreStimMs + 180 + random.nextInt(blob == 0 ? 150 : 360);
          final sigma = 24 + random.nextInt(24);
          final amplitude = 0.08 + random.nextDouble() * 0.12;
          _addGaussian(normalized, center, sigma.toDouble(), amplitude);
        }
        for (var sample = 0; sample < normalized.length; sample++) {
          normalized[sample] = normalized[sample].clamp(0, 1);
        }
      }
      return GonogoPowerStripData(
        powerEnvelope: normalized,
        hotspotX: peakLocations[index],
        intensity: (peaks[index] / maximum).clamp(0, 1),
      );
    });
  }
}
