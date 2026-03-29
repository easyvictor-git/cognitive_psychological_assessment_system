import 'dart:math';

enum SsdMode { adaptive, random }

class SSTStaircaseController {
  SsdMode mode;
  int currentSsd;
  final int step;
  final int minSsd;
  final int maxSsd;
  int randomMinSsd;
  int randomMaxSsd;
  final Random _random = Random();

  SSTStaircaseController({
    this.mode = SsdMode.adaptive,
    this.currentSsd = 250,
    this.step = 50,
    this.minSsd = 50,
    this.maxSsd = 700,
    this.randomMinSsd = 50,
    this.randomMaxSsd = 700,
  });

  int getSsd() {
    if (mode == SsdMode.random) {
      // 确保randomMinSsd <= randomMaxSsd
      final effectiveMin = randomMinSsd.clamp(minSsd, maxSsd);
      final effectiveMax = randomMaxSsd.clamp(minSsd, maxSsd);
      final clampedMin = effectiveMin < effectiveMax ? effectiveMin : effectiveMax;
      final clampedMax = effectiveMax > effectiveMin ? effectiveMax : effectiveMin;
      
      int range = (clampedMax - clampedMin) ~/ step;
      return clampedMin + _random.nextInt(range + 1) * step;
    }
    return currentSsd;
  }

  void updateSsd(bool isSuccess) {
    if (mode != SsdMode.adaptive) return;
    if (isSuccess) {
      currentSsd += step;
      if (currentSsd > maxSsd) currentSsd = maxSsd;
    } else {
      currentSsd -= step;
      if (currentSsd < minSsd) currentSsd = minSsd;
    }
  }
}
