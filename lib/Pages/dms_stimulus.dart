import 'package:flutter/material.dart';

import 'dms_task_config.dart';

// =============================================================================
// 单格形状绘制
// =============================================================================

class DmsShapeWidget extends StatelessWidget {
  final DmsShape shape;
  final Color color;
  final double size;
  final DmsFillPattern pattern;

  const DmsShapeWidget({
    super.key,
    required this.shape,
    required this.color,
    this.size = 120,
    this.pattern = DmsFillPattern.solid,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, shape == DmsShape.triangle ? size * 0.866 : size),
      painter: _DmsShapePainter(shape: shape, color: color, pattern: pattern),
    );
  }
}

class _DmsShapePainter extends CustomPainter {
  final DmsShape shape;
  final Color color;
  final DmsFillPattern pattern;

  _DmsShapePainter({
    required this.shape,
    required this.color,
    required this.pattern,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final path = _shapePath(shape, size);
    canvas.save();
    canvas.clipPath(path);
    canvas.drawPath(path, Paint()..color = color);
    _drawPattern(canvas, size, color);
    canvas.restore();
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = Colors.black26
        ..strokeWidth = 2,
    );
  }

  Path _shapePath(DmsShape shape, Size size) {
    switch (shape) {
      case DmsShape.circle:
        return Path()..addOval(Rect.fromLTWH(0, 0, size.width, size.height));
      case DmsShape.square:
        final r = size.width * 0.08;
        return Path()..addRRect(RRect.fromRectAndRadius(Rect.fromLTWH(0, 0, size.width, size.height), Radius.circular(r)));
      case DmsShape.triangle:
        return Path()
          ..moveTo(size.width / 2, 0)
          ..lineTo(size.width, size.height)
          ..lineTo(0, size.height)
          ..close();
    }
  }

  void _drawPattern(Canvas canvas, Size size, Color base) {
    final dark = Paint()..color = base.withOpacity(0.45);
    switch (pattern) {
      case DmsFillPattern.solid:
        return;
      case DmsFillPattern.stripes:
        for (var y = 0.0; y < size.height; y += 10) {
          canvas.drawRect(Rect.fromLTWH(0, y, size.width, 5), dark);
        }
        break;
      case DmsFillPattern.dots:
        for (var x = 8.0; x < size.width; x += 14) {
          for (var y = 8.0; y < size.height; y += 14) {
            canvas.drawCircle(Offset(x, y), 3, dark);
          }
        }
        break;
      case DmsFillPattern.cross:
        final line = Paint()
          ..color = base.withOpacity(0.45)
          ..strokeWidth = 2;
        for (var x = 0.0; x < size.width; x += 12) {
          for (var y = 0.0; y < size.height; y += 12) {
            canvas.drawLine(Offset(x, y), Offset(x + 8, y + 8), line);
            canvas.drawLine(Offset(x + 8, y), Offset(x, y + 8), line);
          }
        }
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _DmsShapePainter old) =>
      old.shape != shape || old.color != color || old.pattern != pattern;
}

/// 单格：基础形状 + 颜色 + 纹理。
class DmsCellSpec {
  final DmsShape shape;
  final int color;
  final DmsFillPattern pattern;

  const DmsCellSpec({
    required this.shape,
    required this.color,
    this.pattern = DmsFillPattern.solid,
  });

  String get signature => '${shape.name}_${color}_${pattern.name}';

  @override
  bool operator ==(Object other) =>
      other is DmsCellSpec && other.shape == shape && other.color == color && other.pattern == pattern;

  @override
  int get hashCode => Object.hash(shape, color, pattern);

  Map<String, dynamic> toJson() => {
        'shape': shape.name,
        'color': color,
        'pattern': pattern.name,
      };

  factory DmsCellSpec.fromJson(Map<String, dynamic> json) {
    final shapeStr = json['shape'] as String? ?? 'circle';
    final patternStr = json['pattern'] as String? ?? 'solid';
    return DmsCellSpec(
      shape: DmsShape.values.firstWhere((e) => e.name == shapeStr, orElse: () => DmsShape.circle),
      color: (json['color'] as num?)?.toInt() ?? kDmsColorPalette.first,
      pattern: DmsFillPattern.values.firstWhere((e) => e.name == patternStr, orElse: () => DmsFillPattern.solid),
    );
  }
}

extension DmsGridModeExt on DmsGridMode {
  int get cellCount => switch (this) {
        DmsGridMode.single => 1,
        DmsGridMode.grid4 => 4,
        DmsGridMode.grid9 => 9,
      };

  int get crossAxisCount => switch (this) {
        DmsGridMode.single => 1,
        DmsGridMode.grid4 => 2,
        DmsGridMode.grid9 => 3,
      };

  String get label => switch (this) {
        DmsGridMode.single => '单图',
        DmsGridMode.grid4 => '四宫格 (2×2)',
        DmsGridMode.grid9 => '九宫格 (3×3)',
      };
}

bool dmsCellsMultisetEqual(List<DmsCellSpec> a, List<DmsCellSpec> b) {
  if (a.length != b.length) return false;
  final sa = a.map((c) => c.signature).toList()..sort();
  final sb = b.map((c) => c.signature).toList()..sort();
  for (var i = 0; i < sa.length; i++) {
    if (sa[i] != sb[i]) return false;
  }
  return true;
}

/// 呈现样本/测试图案（每格一种基础图形）。
class DmsPatternGrid extends StatelessWidget {
  final List<DmsCellSpec> cells;
  final DmsGridMode gridMode;
  final double maxExtent;

  const DmsPatternGrid({
    super.key,
    required this.cells,
    required this.gridMode,
    this.maxExtent = 280,
  });

  @override
  Widget build(BuildContext context) {
    final cols = gridMode.crossAxisCount;
    final gap = gridMode == DmsGridMode.grid9 ? 6.0 : 10.0;
    final cellOuter = (maxExtent - gap * (cols - 1)) / cols;
    final shapeSize = cellOuter * (gridMode == DmsGridMode.grid9 ? 0.52 : 0.58);

    return SizedBox(
      width: maxExtent,
      height: maxExtent,
      child: GridView.builder(
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: cols,
          crossAxisSpacing: gap,
          mainAxisSpacing: gap,
        ),
        itemCount: cells.length,
        itemBuilder: (context, index) {
          final cell = cells[index];
          return DecoratedBox(
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.black12),
            ),
            child: Center(
              child: DmsShapeWidget(
                shape: cell.shape,
                color: Color(cell.color),
                pattern: cell.pattern,
                size: shapeSize,
              ),
            ),
          );
        },
      ),
    );
  }
}
