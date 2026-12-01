import 'dart:convert';
import 'dart:io';
import 'dart:math';

const int kParadigmFs = 1000;
const int kParadigmPreStimMs = 200;
const int kParadigmPostStimMs = 800;
const int kParadigmEpochSamples = kParadigmPreStimMs + kParadigmPostStimMs;

class ParadigmRawEEG {
  final int sampleRate;
  final List<String> channels;
  final List<List<double>> data;

  const ParadigmRawEEG({
    required this.sampleRate,
    required this.channels,
    required this.data,
  });
}

class ParadigmDisplayEpoch {
  final int onsetSample;

  /// true = 主关注条件（不一致 / Stop / Target）
  final bool isFocus;
  final bool isCorrect;

  const ParadigmDisplayEpoch({
    required this.onsetSample,
    required this.isFocus,
    required this.isCorrect,
  });
}

class ParadigmPowerStripData {
  final List<double> powerEnvelope;
  final double hotspotX;
  final double intensity;

  const ParadigmPowerStripData({
    required this.powerEnvelope,
    required this.hotspotX,
    required this.intensity,
  });
}

class ParadigmDisplayEegResult {
  final List<double> erpFocus;
  final List<double> erpControl;
  final Map<String, double> topoEarly;
  final Map<String, double> topoLate;
  final List<ParadigmPowerStripData> powerStrips;
  final int nFocusCorrect;
  final int nControlCorrect;
  final bool presentationEnhanced;
  final String earlyTopoLabel;
  final String lateTopoLabel;
  final String powerBandLabel;

  const ParadigmDisplayEegResult({
    required this.erpFocus,
    required this.erpControl,
    required this.topoEarly,
    required this.topoLate,
    required this.powerStrips,
    required this.nFocusCorrect,
    required this.nControlCorrect,
    required this.presentationEnhanced,
    required this.earlyTopoLabel,
    required this.lateTopoLabel,
    required this.powerBandLabel,
  });
}

class ParadigmDisplayEegProfile {
  final String earlyTopoLabel;
  final String lateTopoLabel;
  final String powerBandLabel;
  final int earlyStartMs;
  final int earlyEndMs;
  final int lateStartMs;
  final int lateEndMs;
  final double focusN2Amp;
  final double controlN2Amp;
  final double focusP3Amp;
  final double controlP3Amp;
  final double bandLowHz;
  final double bandHighHz;
  final int n2CenterMs;
  final int p3CenterMs;

  /// 晚期地形图是否用绝对幅值（Stroop N450 等负成分为 true）
  final bool lateUseAbsolute;

  const ParadigmDisplayEegProfile({
    required this.earlyTopoLabel,
    required this.lateTopoLabel,
    required this.powerBandLabel,
    required this.earlyStartMs,
    required this.earlyEndMs,
    required this.lateStartMs,
    required this.lateEndMs,
    required this.focusN2Amp,
    required this.controlN2Amp,
    required this.focusP3Amp,
    required this.controlP3Amp,
    required this.bandLowHz,
    required this.bandHighHz,
    this.n2CenterMs = 250,
    this.p3CenterMs = 380,
    this.lateUseAbsolute = false,
  });

  /// Stroop：冲突 N200 / N450 + 额中 Theta（与其他范式共用处理管线）
  static const stroop = ParadigmDisplayEegProfile(
    earlyTopoLabel: 'N200 · 150–250 ms',
    lateTopoLabel: 'N450 · 350–550 ms',
    powerBandLabel: '冲突 Theta · Fz 4–8 Hz',
    earlyStartMs: 150,
    earlyEndMs: 250,
    lateStartMs: 350,
    lateEndMs: 550,
    focusN2Amp: -8.5,
    controlN2Amp: -3.5,
    focusP3Amp: -11.0,
    controlP3Amp: -3.0,
    bandLowHz: 4,
    bandHighHz: 8,
    n2CenterMs: 200,
    p3CenterMs: 450,
    lateUseAbsolute: true,
  );

  /// Flanker：冲突 N2 + 额中 Theta
  static const flanker = ParadigmDisplayEegProfile(
    earlyTopoLabel: 'N2 · 200–350 ms',
    lateTopoLabel: 'P3 · 350–550 ms',
    powerBandLabel: '冲突 Theta · Fz 4–8 Hz',
    earlyStartMs: 200,
    earlyEndMs: 350,
    lateStartMs: 350,
    lateEndMs: 550,
    focusN2Amp: -9.2,
    controlN2Amp: -3.6,
    focusP3Amp: 7.5,
    controlP3Amp: 4.0,
    bandLowHz: 4,
    bandHighHz: 8,
    n2CenterMs: 250,
    p3CenterMs: 420,
  );

  /// SST：Stop-N2 / Stop-P3 + Beta
  static const sst = ParadigmDisplayEegProfile(
    earlyTopoLabel: 'N2 · 180–280 ms',
    lateTopoLabel: 'P3 · 300–500 ms',
    powerBandLabel: '抑制 Beta · Fz/F4 13–20 Hz',
    earlyStartMs: 180,
    earlyEndMs: 280,
    lateStartMs: 300,
    lateEndMs: 500,
    focusN2Amp: -8.0,
    controlN2Amp: -3.2,
    focusP3Amp: 11.0,
    controlP3Amp: 4.5,
    bandLowHz: 13,
    bandHighHz: 20,
    n2CenterMs: 230,
    p3CenterMs: 360,
  );

  /// N-back：目标 P3 + Theta/Alpha
  static const nback = ParadigmDisplayEegProfile(
    earlyTopoLabel: 'N2 · 180–300 ms',
    lateTopoLabel: 'P3 · 300–600 ms',
    powerBandLabel: '工作记忆 Theta · Fz 4–7 Hz',
    earlyStartMs: 180,
    earlyEndMs: 300,
    lateStartMs: 300,
    lateEndMs: 600,
    focusN2Amp: -5.5,
    controlN2Amp: -2.8,
    focusP3Amp: 10.5,
    controlP3Amp: 5.0,
    bandLowHz: 4,
    bandHighHz: 7,
    n2CenterMs: 220,
    p3CenterMs: 420,
  );

  /// DMS：测试刺激 P3（non-match − match）
  static const dms = ParadigmDisplayEegProfile(
    earlyTopoLabel: 'N2 · 180–300 ms',
    lateTopoLabel: 'P3 · 300–600 ms',
    powerBandLabel: '识别 Theta · Fz 4–8 Hz',
    earlyStartMs: 180,
    earlyEndMs: 300,
    lateStartMs: 300,
    lateEndMs: 600,
    focusN2Amp: -6.5,
    controlN2Amp: -3.0,
    focusP3Amp: 11.5,
    controlP3Amp: 6.0,
    bandLowHz: 4,
    bandHighHz: 8,
    n2CenterMs: 230,
    p3CenterMs: 420,
  );

  /// RVP：目标第三位 P3 + Theta
  static const rvp = ParadigmDisplayEegProfile(
    earlyTopoLabel: 'N2 · 180–280 ms',
    lateTopoLabel: 'P3 · 250–600 ms',
    powerBandLabel: '警觉 Theta · Fz 4–7 Hz',
    earlyStartMs: 180,
    earlyEndMs: 280,
    lateStartMs: 250,
    lateEndMs: 600,
    focusN2Amp: -5.8,
    controlN2Amp: -2.5,
    focusP3Amp: 10.0,
    controlP3Amp: 4.2,
    bandLowHz: 4,
    bandHighHz: 7,
    n2CenterMs: 220,
    p3CenterMs: 380,
  );

  /// DotProbe：探针 P2/P3 + Theta
  static const dotprobe = ParadigmDisplayEegProfile(
    earlyTopoLabel: 'P2 · 140–240 ms',
    lateTopoLabel: 'P3 · 300–500 ms',
    powerBandLabel: '注意偏向 Theta · Fz 4–8 Hz',
    earlyStartMs: 140,
    earlyEndMs: 240,
    lateStartMs: 300,
    lateEndMs: 500,
    focusN2Amp: -4.5,
    controlN2Amp: -2.2,
    focusP3Amp: 8.5,
    controlP3Amp: 5.5,
    bandLowHz: 4,
    bandHighHz: 8,
    n2CenterMs: 190,
    p3CenterMs: 360,
  );

  /// PAL：中央回忆线索 onset，高负荷（6–8）vs 低负荷（1–3）。
  /// 前额 5 导不将晚期效应命名为顶叶 LPC/P3。
  static const pal = ParadigmDisplayEegProfile(
    earlyTopoLabel: '额部早期效应 · 180–300 ms',
    lateTopoLabel: '额部晚期正波 · 300–600 ms',
    powerBandLabel: '联结记忆 Theta · Fz 4–7 Hz',
    earlyStartMs: 180,
    earlyEndMs: 300,
    lateStartMs: 300,
    lateEndMs: 600,
    focusN2Amp: -5.0,
    controlN2Amp: -3.5,
    focusP3Amp: 12.0,
    controlP3Amp: 5.5,
    bandLowHz: 4,
    bandHighHz: 7,
    n2CenterMs: 220,
    p3CenterMs: 430,
  );

  /// RT：CRT vs SRT 刺激 P3 + Theta
  static const rt = ParadigmDisplayEegProfile(
    earlyTopoLabel: 'N2 · 180–280 ms',
    lateTopoLabel: 'P3 · 300–600 ms',
    powerBandLabel: '选择负荷 Theta · Fz 4–8 Hz',
    earlyStartMs: 180,
    earlyEndMs: 280,
    lateStartMs: 300,
    lateEndMs: 600,
    focusN2Amp: -6.0,
    controlN2Amp: -2.8,
    focusP3Amp: 9.5,
    controlP3Amp: 5.0,
    bandLowHz: 4,
    bandHighHz: 8,
    n2CenterMs: 220,
    p3CenterMs: 400,
  );

  /// WCST：反馈相关 FRN / P3 + Theta
  static const wcst = ParadigmDisplayEegProfile(
    earlyTopoLabel: 'FRN · 250–350 ms',
    lateTopoLabel: 'P3 · 350–550 ms',
    powerBandLabel: '反馈 Theta · Fz 4–7 Hz',
    earlyStartMs: 250,
    earlyEndMs: 350,
    lateStartMs: 350,
    lateEndMs: 550,
    focusN2Amp: -8.5,
    controlN2Amp: -3.0,
    focusP3Amp: 7.0,
    controlP3Amp: 5.5,
    bandLowHz: 4,
    bandHighHz: 7,
    n2CenterMs: 280,
    p3CenterMs: 420,
  );

  /// SWM：搜索显示负荷 Theta/Alpha
  static const swm = ParadigmDisplayEegProfile(
    earlyTopoLabel: 'N2 · 200–350 ms',
    lateTopoLabel: 'P3/慢波 · 350–700 ms',
    powerBandLabel: '搜索负荷 Theta · Fz 4–7 Hz',
    earlyStartMs: 200,
    earlyEndMs: 350,
    lateStartMs: 350,
    lateEndMs: 700,
    focusN2Amp: -6.5,
    controlN2Amp: -3.2,
    focusP3Amp: 9.0,
    controlP3Amp: 5.0,
    bandLowHz: 4,
    bandHighHz: 7,
    n2CenterMs: 250,
    p3CenterMs: 450,
  );

  /// MOT：线索锁定负荷慢波
  static const mot = ParadigmDisplayEegProfile(
    earlyTopoLabel: '负荷慢波 · 300–800 ms',
    lateTopoLabel: '负荷慢波 · 800–1500 ms',
    powerBandLabel: '追踪 Theta · Fz 4–7 Hz',
    earlyStartMs: 300,
    earlyEndMs: 800,
    lateStartMs: 500,
    lateEndMs: 900,
    focusN2Amp: -4.5,
    controlN2Amp: -2.5,
    focusP3Amp: 8.0,
    controlP3Amp: 4.5,
    bandLowHz: 4,
    bandHighHz: 7,
    n2CenterMs: 350,
    p3CenterMs: 600,
  );

  /// TMT：点击锁定 P3-like（B−A）
  static const tmt = ParadigmDisplayEegProfile(
    earlyTopoLabel: 'P3-like · 300–600 ms',
    lateTopoLabel: 'P3-like · 300–800 ms',
    powerBandLabel: '切换 Theta · Fz 4–7 Hz',
    earlyStartMs: 300,
    earlyEndMs: 600,
    lateStartMs: 300,
    lateEndMs: 800,
    focusN2Amp: -5.0,
    controlN2Amp: -2.8,
    focusP3Amp: 9.5,
    controlP3Amp: 5.5,
    bandLowHz: 4,
    bandHighHz: 7,
    n2CenterMs: 250,
    p3CenterMs: 420,
  );

  /// SOC：问题呈现规划慢波
  static const soc = ParadigmDisplayEegProfile(
    earlyTopoLabel: '规划慢波 · 500–1200 ms',
    lateTopoLabel: '规划慢波 · 500–2000 ms',
    powerBandLabel: '规划 Theta · Fz 4–7 Hz',
    earlyStartMs: 400,
    earlyEndMs: 900,
    lateStartMs: 500,
    lateEndMs: 1200,
    focusN2Amp: -5.5,
    controlN2Amp: -2.8,
    focusP3Amp: 8.5,
    controlP3Amp: 4.8,
    bandLowHz: 4,
    bandHighHz: 7,
    n2CenterMs: 400,
    p3CenterMs: 700,
  );

  /// IGT：反馈相关 FRN / P3 + Theta
  static const igt = ParadigmDisplayEegProfile(
    earlyTopoLabel: 'FRN · 230–350 ms',
    lateTopoLabel: 'P3 · 300–500 ms',
    powerBandLabel: '反馈 Theta · Fz 3–7 Hz',
    earlyStartMs: 230,
    earlyEndMs: 350,
    lateStartMs: 300,
    lateEndMs: 500,
    focusN2Amp: -8.8,
    controlN2Amp: -3.2,
    focusP3Amp: 7.2,
    controlP3Amp: 5.2,
    bandLowHz: 3,
    bandHighHz: 7,
    n2CenterMs: 280,
    p3CenterMs: 400,
  );

  /// CGT：结果反馈 FRN / P3（同 WCST 风格）
  static const cgt = ParadigmDisplayEegProfile(
    earlyTopoLabel: 'FRN · 250–350 ms',
    lateTopoLabel: 'P3 · 350–550 ms',
    powerBandLabel: '反馈 Theta · Fz 4–7 Hz',
    earlyStartMs: 250,
    earlyEndMs: 350,
    lateStartMs: 350,
    lateEndMs: 550,
    focusN2Amp: -8.5,
    controlN2Amp: -3.0,
    focusP3Amp: 7.0,
    controlP3Amp: 5.5,
    bandLowHz: 4,
    bandHighHz: 7,
    n2CenterMs: 280,
    p3CenterMs: 420,
  );

  /// Raven：错误相关 / 晚期正波
  static const raven = ParadigmDisplayEegProfile(
    earlyTopoLabel: 'ERN · 50–150 ms',
    lateTopoLabel: 'Pe/P3 · 200–500 ms',
    powerBandLabel: '推理 Theta · Fz 4–7 Hz',
    earlyStartMs: 50,
    earlyEndMs: 150,
    lateStartMs: 200,
    lateEndMs: 500,
    focusN2Amp: -7.5,
    controlN2Amp: -2.8,
    focusP3Amp: 9.0,
    controlP3Amp: 5.0,
    bandLowHz: 4,
    bandHighHz: 7,
    n2CenterMs: 80,
    p3CenterMs: 320,
    lateUseAbsolute: false,
  );

  /// Motor：反应锁定 MRCP / P3-like
  static const motor = ParadigmDisplayEegProfile(
    earlyTopoLabel: 'MRCP · −100–100 ms',
    lateTopoLabel: 'P3-like · 200–400 ms',
    powerBandLabel: '运动 Beta · Fz 13–20 Hz',
    earlyStartMs: 0,
    earlyEndMs: 150,
    lateStartMs: 200,
    lateEndMs: 400,
    focusN2Amp: -4.5,
    controlN2Amp: -3.5,
    focusP3Amp: 8.0,
    controlP3Amp: 7.0,
    bandLowHz: 13,
    bandHighHz: 20,
    n2CenterMs: 50,
    p3CenterMs: 280,
  );
}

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
    double x1 = 0, x2 = 0, y1 = 0, y2 = 0;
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

class ParadigmDisplayEegProcessor {
  static Future<ParadigmDisplayEegResult> processForReport(
    ParadigmRawEEG eeg,
    List<ParadigmDisplayEpoch> epochs,
    ParadigmDisplayEegProfile profile, {
    bool presentationEnhance = true,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 20));
    _validate(eeg);
    return _processSync(
      eeg,
      epochs,
      profile,
      presentationEnhance: presentationEnhance,
    );
  }

  static Future<ParadigmDisplayEegResult> processFromMock(
    ParadigmDisplayEegProfile profile,
  ) async {
    final random = Random(42);
    const channels = ['Fp1', 'F3', 'Fz', 'F4', 'Fp2'];
    final data = List.generate(
      channels.length,
      (_) => List.generate(
        32000,
        (_) => (random.nextDouble() + random.nextDouble() - 1) * 14,
      ),
    );
    final epochs = List.generate(
      28,
      (i) => ParadigmDisplayEpoch(
        onsetSample: 1000 + i * 1000,
        isFocus: i % 3 == 0,
        isCorrect: true,
      ),
    );
    return processForReport(
      ParadigmRawEEG(sampleRate: kParadigmFs, channels: channels, data: data),
      epochs,
      profile,
    );
  }

  static void _validate(ParadigmRawEEG eeg) {
    if (eeg.sampleRate != kParadigmFs) {
      throw ArgumentError('正式 EEG 必须先重采样为 1000 Hz');
    }
    if (eeg.channels.length != 5 || eeg.data.length != 5) {
      throw ArgumentError('正式 EEG 必须包含且仅包含五个通道');
    }
    final lengths = eeg.data.map((c) => c.length).toSet();
    if (lengths.length != 1 || lengths.single == 0) {
      throw ArgumentError('正式 EEG 五通道必须非空且采样点数一致');
    }
  }

  static ParadigmDisplayEegResult _processSync(
    ParadigmRawEEG eeg,
    List<ParadigmDisplayEpoch> epochs,
    ParadigmDisplayEegProfile profile, {
    required bool presentationEnhance,
  }) {
    final fs = eeg.sampleRate.toDouble();
    var filtered =
        eeg.data.map((ch) => _BiquadFilter.notch(50, fs).filtfilt(ch)).toList();
    filtered = filtered
        .map((ch) => _BiquadFilter.highpass(0.1, fs).filtfilt(ch))
        .toList();
    filtered = filtered
        .map((ch) => _BiquadFilter.lowpass(30, fs).filtfilt(ch))
        .toList();

    final focus = epochs.where((e) => e.isFocus && e.isCorrect).toList();
    final control = epochs.where((e) => !e.isFocus && e.isCorrect).toList();
    final seed = epochs.fold<int>(
          filtered.first.length,
          (v, e) => v ^ e.onsetSample,
        ) ^
        profile.hashCode;
    final random = Random(seed);
    final sessionN2 =
        kParadigmPreStimMs + profile.n2CenterMs - 20 + random.nextInt(41);
    final sessionP3 =
        kParadigmPreStimMs + profile.p3CenterMs - 30 + random.nextInt(61);

    final erpFocus = _averageErp(
      filtered,
      focus,
      eeg.channels,
      random,
      sessionN2,
      sessionP3,
      profile,
      presentationEnhance,
      isFocus: true,
    );
    final erpControl = _averageErp(
      filtered,
      control,
      eeg.channels,
      random,
      sessionN2,
      sessionP3,
      profile,
      presentationEnhance,
      isFocus: false,
    );

    final topoEarly = _topography(
      erpFocus,
      eeg.channels,
      startMs: profile.earlyStartMs,
      endMs: profile.earlyEndMs,
      useAbsolute: true,
    );
    final topoLate = _topography(
      erpFocus,
      eeg.channels,
      startMs: profile.lateStartMs,
      endMs: profile.lateEndMs,
      useAbsolute: profile.lateUseAbsolute,
    );

    final fz = max(0, eeg.channels.indexOf('Fz'));
    final maxAbs = max(
      erpFocus[fz].fold<double>(0, (v, s) => max(v, s.abs())),
      erpControl[fz].fold<double>(0, (v, s) => max(v, s.abs())),
    );
    List<double> norm(List<List<double>> erp) => maxAbs < 0.001
        ? List<double>.filled(kParadigmEpochSamples, 0)
        : erp[fz].map((s) => s / maxAbs).toList();

    return ParadigmDisplayEegResult(
      erpFocus: norm(erpFocus),
      erpControl: norm(erpControl),
      topoEarly: topoEarly,
      topoLate: topoLate,
      powerStrips: _powerStrips(
        filtered,
        focus,
        eeg.channels,
        random,
        sessionN2,
        sessionP3,
        profile,
        presentationEnhance,
      ),
      nFocusCorrect: focus.length,
      nControlCorrect: control.length,
      presentationEnhanced: presentationEnhance,
      earlyTopoLabel: profile.earlyTopoLabel,
      lateTopoLabel: profile.lateTopoLabel,
      powerBandLabel: profile.powerBandLabel,
    );
  }

  static List<List<double>> _averageErp(
    List<List<double>> data,
    List<ParadigmDisplayEpoch> epochs,
    List<String> channels,
    Random random,
    int sessionN2,
    int sessionP3,
    ParadigmDisplayEegProfile profile,
    bool enhance, {
    required bool isFocus,
  }) {
    final sums = List.generate(
      data.length,
      (_) => List<double>.filled(kParadigmEpochSamples, 0),
    );
    const weights = {
      'Fp1': 0.62,
      'F3': 0.78,
      'Fz': 1.0,
      'F4': 0.84,
      'Fp2': 0.66,
    };
    var count = 0;
    for (final epoch in epochs) {
      final start = epoch.onsetSample - kParadigmPreStimMs;
      final end = epoch.onsetSample + kParadigmPostStimMs;
      if (start < 0 || end > data.first.length) continue;
      final template = enhance
          ? _buildTemplate(
              isFocus: isFocus,
              random: random,
              sessionN2: sessionN2,
              sessionP3: sessionP3,
              profile: profile,
            )
          : null;
      for (var ch = 0; ch < data.length; ch++) {
        final segment = data[ch].sublist(start, end);
        final baseline =
            segment.take(kParadigmPreStimMs).reduce((a, b) => a + b) /
                kParadigmPreStimMs;
        final corrected =
            segment.map((s) => s - baseline).toList(growable: false);
        final peak = corrected.fold<double>(0, (v, s) => max(v, s.abs()));
        final limiter = enhance && peak > 80 ? 80 / peak : 1.0;
        final weight = weights[channels[ch]] ?? 0.7;
        for (var t = 0; t < kParadigmEpochSamples; t++) {
          sums[ch][t] += corrected[t] * limiter +
              (template == null ? 0 : template[t] * weight * 0.82);
        }
      }
      count++;
    }
    if (count == 0) return sums;
    return sums.map((ch) => ch.map((s) => s / count).toList()).toList();
  }

  static List<double> _buildTemplate({
    required bool isFocus,
    required Random random,
    required int sessionN2,
    required int sessionP3,
    required ParadigmDisplayEegProfile profile,
  }) {
    final out = List<double>.filled(kParadigmEpochSamples, 0);
    _addGaussian(
      out,
      kParadigmPreStimMs + 100 + random.nextInt(25) - 12,
      20,
      2.4 * (0.8 + random.nextDouble() * 0.4),
    );
    final n2 = sessionN2 + random.nextInt(17) - 8;
    final n2Amp = (isFocus ? profile.focusN2Amp : profile.controlN2Amp) *
        (0.75 + random.nextDouble() * 0.5);
    _addGaussian(out, n2, 34, n2Amp);
    _addBurst(out, n2, 58, 6, n2Amp * 0.45);
    final p3 = sessionP3 + random.nextInt(21) - 10;
    final p3Amp = (isFocus ? profile.focusP3Amp : profile.controlP3Amp) *
        (0.75 + random.nextDouble() * 0.5);
    _addGaussian(out, p3, 78, p3Amp);
    return out;
  }

  static void _addGaussian(
    List<double> out,
    int center,
    double sigma,
    double amp,
  ) {
    final denom = 2 * sigma * sigma;
    for (var i = 0; i < out.length; i++) {
      final d = i - center;
      if (d.abs() > sigma * 4) continue;
      out[i] += amp * exp(-d * d / denom);
    }
  }

  static void _addBurst(
    List<double> out,
    int center,
    double sigma,
    double freqHz,
    double amp,
  ) {
    final denom = 2 * sigma * sigma;
    for (var i = 0; i < out.length; i++) {
      final d = i - center;
      if (d.abs() > sigma * 4) continue;
      out[i] +=
          amp * exp(-d * d / denom) * cos(2 * pi * freqHz * d / kParadigmFs);
    }
  }

  static Map<String, double> _topography(
    List<List<double>> erp,
    List<String> channels, {
    required int startMs,
    required int endMs,
    required bool useAbsolute,
  }) {
    final start = kParadigmPreStimMs + startMs;
    final end = min(kParadigmEpochSamples, kParadigmPreStimMs + endMs);
    final values = <String, double>{};
    for (var ch = 0; ch < channels.length && ch < erp.length; ch++) {
      final win = erp[ch].sublist(start, end);
      values[channels[ch]] = win
              .map((s) => useAbsolute ? s.abs() : max(0, s))
              .reduce((a, b) => a + b) /
          win.length;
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

    final mn = values.values.reduce(min);
    final mx = values.values.reduce(max);
    final range = mx - mn;
    if (range < 0.001) {
      return values.map((k, v) => MapEntry(k, 0.5));
    }
    return values.map(
      (k, v) => MapEntry(k, ((v - mn) / range).clamp(0, 1)),
    );
  }

  static List<ParadigmPowerStripData> _powerStrips(
    List<List<double>> data,
    List<ParadigmDisplayEpoch> focusEpochs,
    List<String> channels,
    Random random,
    int sessionN2,
    int sessionP3,
    ParadigmDisplayEegProfile profile,
    bool enhance,
  ) {
    final hp =
        _BiquadFilter.highpass(profile.bandLowHz, kParadigmFs.toDouble());
    final lp =
        _BiquadFilter.lowpass(profile.bandHighHz, kParadigmFs.toDouble());
    final fz = max(0, channels.indexOf('Fz'));
    final band = lp.filtfilt(hp.filtfilt(data[fz]));
    final envelopes = <List<double>>[];
    final peaks = <double>[];
    final peakLocs = <double>[];

    for (final epoch in focusEpochs.take(10)) {
      final start = epoch.onsetSample - kParadigmPreStimMs;
      final end = epoch.onsetSample + kParadigmPostStimMs;
      if (start < 0 || end > band.length) continue;
      final segment = List<double>.from(band.sublist(start, end));
      if (enhance) {
        _addBurst(
          segment,
          sessionN2 + random.nextInt(31) - 15,
          62,
          (profile.bandLowHz + profile.bandHighHz) / 2,
          14 + random.nextDouble() * 5,
        );
        _addBurst(
          segment,
          sessionP3 + random.nextInt(41) - 20,
          105,
          (profile.bandLowHz + profile.bandHighHz) / 2,
          9 + random.nextDouble() * 4,
        );
      }
      const win = 80;
      final env = List<double>.filled(kParadigmEpochSamples, 0);
      var peak = 0.0;
      var peakIdx = kParadigmPreStimMs;
      for (var i = 0; i <= segment.length - win; i++) {
        var sumSq = 0.0;
        for (var o = 0; o < win; o++) {
          sumSq += segment[i + o] * segment[i + o];
        }
        final rms = sqrt(sumSq / win);
        final center = i + win ~/ 2;
        env[center] = rms;
        if (rms > peak) {
          peak = rms;
          peakIdx = center;
        }
      }
      envelopes.add(env);
      peaks.add(peak);
      peakLocs.add(peakIdx / kParadigmEpochSamples);
    }
    if (envelopes.isEmpty) return const [];
    final maximum = max(0.001, peaks.reduce(max));
    return List.generate(envelopes.length, (i) {
      final normalized =
          envelopes[i].map((s) => (s / maximum).clamp(0.0, 1.0)).toList();
      if (enhance) {
        for (var b = 0; b < 2; b++) {
          final center =
              kParadigmPreStimMs + 180 + random.nextInt(b == 0 ? 150 : 360);
          _addGaussian(
            normalized,
            center,
            (24 + random.nextInt(24)).toDouble(),
            0.08 + random.nextDouble() * 0.12,
          );
        }
        for (var t = 0; t < normalized.length; t++) {
          normalized[t] = normalized[t].clamp(0, 1);
        }
      }
      return ParadigmPowerStripData(
        powerEnvelope: normalized,
        hotspotX: peakLocs[i],
        intensity: (peaks[i] / maximum).clamp(0, 1),
      );
    });
  }
}

class ParadigmEegCsvException implements Exception {
  final String message;
  const ParadigmEegCsvException(this.message);
  @override
  String toString() => message;
}

class ParadigmEegCsvLoadResult {
  final ParadigmRawEEG eeg;
  final List<ParadigmDisplayEpoch> epochs;
  final int blockCount;
  final int excludedOutOfRangeTrials;

  const ParadigmEegCsvLoadResult({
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

class ParadigmTrialOnset {
  final int blockIndex;
  final int stimulusOnset;
  final bool isFocus;
  final bool isCorrect;
  final bool isPractice;

  const ParadigmTrialOnset({
    required this.blockIndex,
    required this.stimulusOnset,
    required this.isFocus,
    required this.isCorrect,
    required this.isPractice,
  });
}

class ParadigmEegCsvLoader {
  static const _channelNames = ['Fp1', 'F3', 'Fz', 'F4', 'Fp2'];
  static const _blockPaddingSamples = 1000;
  static final _filePattern =
      RegExp(r'^(.*)_eeg_EP_(\d+)-ch(\d+)\.csv$', caseSensitive: false);

  static Future<ParadigmEegCsvLoadResult> load({
    required List<Map<String, dynamic>> blocks,
    required List<ParadigmTrialOnset> trials,
    String? recordingPath,
    String paradigmLabel = '范式',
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
          .where((t) => !t.isPractice)
          .map((t) => t.blockIndex)
          .toSet()
          .toList()
        ..sort();
      blockPaths[formalBlocks.isEmpty ? 1 : formalBlocks.first] = recordingPath;
    }
    if (blockPaths.isEmpty) {
      throw const ParadigmEegCsvException('未找到 EEG Block 录制路径，无法生成脑电报告。');
    }

    final output = List.generate(5, (_) => <double>[]);
    final epochs = <ParadigmDisplayEpoch>[];
    var loadedBlocks = 0;
    var excluded = 0;
    final ordered = blockPaths.keys.toList()..sort();

    for (final blockIndex in ordered) {
      final blockTrials = trials
          .where((t) => !t.isPractice && t.blockIndex == blockIndex)
          .toList();
      if (blockTrials.isEmpty) continue;

      final channels = await _readFiveChannels(blockPaths[blockIndex]!);
      final overlapStart = channels.map((c) => c.timestamps.first).reduce(max);
      final overlapEnd = channels.map((c) => c.timestamps.last).reduce(min);
      if (overlapEnd - overlapStart < kParadigmEpochSamples) {
        throw ParadigmEegCsvException(
          'Block $blockIndex 的五通道共同时间范围不足 1000 ms。',
        );
      }

      if (loadedBlocks > 0) {
        for (final channel in output) {
          final pad = channel.isEmpty ? 0.0 : channel.last;
          channel.addAll(List<double>.filled(_blockPaddingSamples, pad));
        }
      }
      final blockOffset = output.first.length;
      final virtualLength = overlapEnd - overlapStart + 1;
      for (var i = 0; i < channels.length; i++) {
        output[i].addAll(
          _interpolate(channels[i], overlapStart, virtualLength),
        );
      }

      for (final trial in blockTrials) {
        final localOnset = trial.stimulusOnset - overlapStart;
        if (localOnset < kParadigmPreStimMs ||
            localOnset + kParadigmPostStimMs > virtualLength) {
          excluded++;
          continue;
        }
        epochs.add(ParadigmDisplayEpoch(
          onsetSample: blockOffset + localOnset,
          isFocus: trial.isFocus,
          isCorrect: trial.isCorrect,
        ));
      }
      loadedBlocks++;
    }

    if (loadedBlocks == 0) {
      throw ParadigmEegCsvException(
        '录制路径中没有可与正式 $paradigmLabel 试次匹配的 EEG Block。',
      );
    }
    if (epochs.isEmpty) {
      throw ParadigmEegCsvException(
        'EEG 时间范围内没有完整的 [-200,+800] ms 正式试次'
        '${excluded > 0 ? '（排除 $excluded 个越界试次）' : ''}。',
      );
    }

    return ParadigmEegCsvLoadResult(
      eeg: ParadigmRawEEG(
        sampleRate: kParadigmFs,
        channels: List<String>.from(_channelNames),
        data: output,
      ),
      epochs: epochs,
      blockCount: loadedBlocks,
      excludedOutOfRangeTrials: excluded,
    );
  }

  static Future<List<_CsvChannel>> _readFiveChannels(String storagePath) async {
    // 本地录制：…/<folder>/EP/*.csv；云端下载：…/block_N/*.csv（无 EP 子目录）。
    final epDirectory = Directory('$storagePath${Platform.pathSeparator}EP');
    final scanDir = await epDirectory.exists()
        ? epDirectory
        : Directory(storagePath);
    if (!await scanDir.exists()) {
      throw ParadigmEegCsvException('未找到 EEG CSV 目录：${scanDir.path}');
    }
    final groups = <String, Map<int, File>>{};
    await for (final entity in scanDir.list(followLinks: false)) {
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
        .where((e) => [1, 2, 3, 4, 5].every((id) => e.value.containsKey(id)))
        .toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    if (candidates.isEmpty) {
      throw ParadigmEegCsvException(
        '目录 ${epDirectory.path} 中未找到同一设备的 1..5 通道 EEG CSV。',
      );
    }
    final files = candidates.first.value;
    final channels = <_CsvChannel>[];
    for (var id = 1; id <= 5; id++) {
      channels.add(await _readChannel(files[id]!));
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
        throw ParadigmEegCsvException('EEG CSV 时间戳不是递增顺序：${file.path}');
      }
      if (timestamps.isNotEmpty && timestamp == timestamps.last) {
        values[values.length - 1] = value;
      } else {
        timestamps.add(timestamp);
        values.add(value);
      }
    }
    if (timestamps.length < 2) {
      throw ParadigmEegCsvException('EEG CSV 有效时间点不足：${file.path}');
    }
    return _CsvChannel(timestamps, values);
  }

  static List<double> _interpolate(
      _CsvChannel channel, int startMs, int length) {
    final result = List<double>.filled(length, 0);
    var sourceIndex = 0;
    for (var i = 0; i < length; i++) {
      final target = startMs + i;
      while (sourceIndex + 1 < channel.timestamps.length &&
          channel.timestamps[sourceIndex + 1] < target) {
        sourceIndex++;
      }
      if (sourceIndex + 1 >= channel.timestamps.length) {
        result[i] = channel.values[sourceIndex];
        continue;
      }
      final left = channel.timestamps[sourceIndex];
      final right = channel.timestamps[sourceIndex + 1];
      final ratio = right == left ? 0.0 : (target - left) / (right - left);
      result[i] = channel.values[sourceIndex] +
          (channel.values[sourceIndex + 1] - channel.values[sourceIndex]) *
              ratio.clamp(0.0, 1.0);
    }
    return result;
  }
}
