import 'dart:math';
import 'dart:ui';

/// CANTAB SWM 箱位布局：每试次箱数对应一组归一化坐标（搜索区 0–1，左上为原点）。
class SwmBoxLayout {
  SwmBoxLayout._();

  static const double boxSizeNorm = 0.12;

  /// 箱心落在 [margin, 1-margin] 内，避免贴边或与代币列重叠。
  static Offset anchorInArea(Offset norm, double margin) {
    final m = margin.clamp(0.08, 0.35);
    return Offset(
      m + norm.dx * (1 - 2 * m),
      m + norm.dy * (1 - 2 * m),
    );
  }

  /// 固定散布模板坐标（不直接用于绘制，需经 [shuffledPositions] 每题洗牌）。
  static List<Offset> templatePositions(int boxCount) {
    switch (boxCount.clamp(2, 12)) {
      case 2:
        return const [
          Offset(0.22, 0.32),
          Offset(0.52, 0.58),
        ];
      case 3:
        return const [
          Offset(0.18, 0.28),
          Offset(0.48, 0.52),
          Offset(0.30, 0.68),
        ];
      case 4:
        return const [
          Offset(0.14, 0.26),
          Offset(0.42, 0.22),
          Offset(0.22, 0.58),
          Offset(0.50, 0.62),
        ];
      case 5:
        return const [
          Offset(0.12, 0.20),
          Offset(0.38, 0.18),
          Offset(0.62, 0.24),
          Offset(0.20, 0.55),
          Offset(0.52, 0.62),
        ];
      case 6:
        return const [
          Offset(0.12, 0.22),
          Offset(0.35, 0.18),
          Offset(0.55, 0.26),
          Offset(0.18, 0.48),
          Offset(0.42, 0.52),
          Offset(0.28, 0.72),
        ];
      case 7:
        return const [
          Offset(0.10, 0.16),
          Offset(0.34, 0.14),
          Offset(0.58, 0.20),
          Offset(0.16, 0.40),
          Offset(0.42, 0.44),
          Offset(0.62, 0.48),
          Offset(0.28, 0.70),
        ];
      case 8:
        return const [
          Offset(0.10, 0.16),
          Offset(0.32, 0.12),
          Offset(0.56, 0.18),
          Offset(0.72, 0.30),
          Offset(0.14, 0.44),
          Offset(0.40, 0.48),
          Offset(0.22, 0.72),
          Offset(0.58, 0.76),
        ];
      default:
        return List.generate(
          boxCount,
          (i) {
            final row = i ~/ 3;
            final col = i % 3;
            return Offset(0.12 + col * 0.22, 0.18 + row * 0.24);
          },
        );
    }
  }

  /// 每题在搜索区内随机散布（与模板不同的坐标），同箱数试次间屏幕位置也会变。
  /// 若随机失败则回退到 [templatePositions] 并整体旋转索引。
  static List<Offset> trialScatterPositions(int boxCount, Random rng) {
    final n = boxCount.clamp(2, 12);
    const lo = 0.08;
    const hi = 0.92;
    const minDist = 0.16;
    final placed = <Offset>[];

    bool farEnough(Offset p) {
      for (final q in placed) {
        if ((p - q).distance < minDist) return false;
      }
      return true;
    }

    for (var i = 0; i < n; i++) {
      var accepted = false;
      for (var tryN = 0; tryN < 80; tryN++) {
        final p = Offset(
          lo + rng.nextDouble() * (hi - lo),
          lo + rng.nextDouble() * (hi - lo),
        );
        if (farEnough(p)) {
          placed.add(p);
          accepted = true;
          break;
        }
      }
      if (!accepted) {
        return _fallbackRotatedTemplate(n, rng);
      }
    }
    return placed;
  }

  static List<Offset> positionsForTrial(int boxCount, Random rng, {required bool cantabFixed}) {
    if (cantabFixed) {
      return List<Offset>.from(templatePositions(boxCount));
    }
    return trialScatterPositions(boxCount, rng);
  }

  static List<Offset> _fallbackRotatedTemplate(int boxCount, Random rng) {
    final template = templatePositions(boxCount);
    final shift = rng.nextInt(template.length);
    return List.generate(template.length, (i) => template[(i + shift) % template.length]);
  }

  static List<Color> boxColors(int count, int seed) {
    const palette = [
      Color(0xFF5C6BC0),
      Color(0xFF26A69A),
      Color(0xFFEF6C00),
      Color(0xFFAB47BC),
      Color(0xFF42A5F5),
      Color(0xFFEC407A),
      Color(0xFF8D6E63),
      Color(0xFF66BB6A),
      Color(0xFFFF7043),
      Color(0xFF7E57C2),
      Color(0xFF29B6F6),
      Color(0xFFD4E157),
    ];
    return List.generate(count, (i) => palette[(i + seed) % palette.length]);
  }
}
