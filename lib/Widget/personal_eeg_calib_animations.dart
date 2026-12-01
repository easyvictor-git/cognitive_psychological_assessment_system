import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:cognitive_psychological_assessment_system/Pages/personal_eeg_calib_task_config.dart';

enum PersonalCalibCueMode { instruction, demo, act, relax, hold, complete }

/// 由冻结时间表推导出的可视提示状态。游戏引擎也使用同一状态生成事件，
/// 从而保证“画面正在提示什么”和导出的 cue marker 一致。
class PersonalCalibCueState {
  const PersonalCalibCueState({
    required this.mode,
    required this.label,
    required this.scheduledLocalMs,
    this.repetitionIndex,
    this.repetitionTotal,
    this.direction,
  });

  final PersonalCalibCueMode mode;
  final String label;
  final int scheduledLocalMs;
  final int? repetitionIndex;
  final int? repetitionTotal;
  final String? direction;

  String? get eventName {
    switch (mode) {
      case PersonalCalibCueMode.demo:
        return 'demo_onset';
      case PersonalCalibCueMode.act:
        return direction == null
            ? 'action_prompt_onset'
            : 'target_prompt_onset';
      case PersonalCalibCueMode.relax:
        return 'relax_prompt_onset';
      case PersonalCalibCueMode.hold:
        return 'hold_onset';
      case PersonalCalibCueMode.complete:
        return 'recovery_onset';
      case PersonalCalibCueMode.instruction:
        return null;
    }
  }

  String? get eventKey => eventName == null
      ? null
      : '$eventName:$scheduledLocalMs:${repetitionIndex ?? 0}:${direction ?? ''}';

  String get counterText => repetitionIndex == null || repetitionTotal == null
      ? ''
      : '第 $repetitionIndex / $repetitionTotal 次';

  static PersonalCalibCueState forPhase(
    PersonalCalibPhaseSpec spec,
    int localMs,
  ) {
    final safeMs = localMs.clamp(0, spec.durationMs - 1).toInt();
    if (safeMs < spec.instructionMs) {
      return const PersonalCalibCueState(
        mode: PersonalCalibCueMode.instruction,
        label: '请先听语音说明',
        scheduledLocalMs: 0,
      );
    }
    if (safeMs < spec.instructionMs + spec.demoMs) {
      return PersonalCalibCueState(
        mode: PersonalCalibCueMode.demo,
        label: '先看动画示范 · 暂时不要做',
        scheduledLocalMs: spec.instructionMs,
      );
    }

    final actionStartLocalMs = spec.instructionMs + spec.demoMs;
    final actionMs = safeMs - actionStartLocalMs;
    switch (spec.kind) {
      case PersonalCalibPhaseKind.intro:
        return const PersonalCalibCueState(
          mode: PersonalCalibCueMode.instruction,
          label: '坐稳、看屏幕、双手放松',
          scheduledLocalMs: 0,
        );
      case PersonalCalibPhaseKind.eyesOpen:
        return PersonalCalibCueState(
          mode: PersonalCalibCueMode.hold,
          label: '保持头部不动 · 注视中央十字',
          scheduledLocalMs: actionStartLocalMs,
        );
      case PersonalCalibPhaseKind.eyesClosed:
        return PersonalCalibCueState(
          mode: PersonalCalibCueMode.hold,
          label: '保持闭眼、放松、不要说话',
          scheduledLocalMs: actionStartLocalMs,
        );
      case PersonalCalibPhaseKind.recovery:
        return const PersonalCalibCueState(
          mode: PersonalCalibCueMode.complete,
          label: '动作结束 · 自然放松',
          scheduledLocalMs: 0,
        );
      case PersonalCalibPhaseKind.blink:
        return _repeatedCue(
          actionMs: actionMs,
          actionStartMs: actionStartLocalMs,
          cycleMs: 2000,
          activeMs: 550,
          total: 5,
          actionLabel: '现在眨眼一次',
        );
      case PersonalCalibPhaseKind.browRaise:
        return _repeatedCue(
          actionMs: actionMs,
          actionStartMs: actionStartLocalMs,
          cycleMs: 4000,
          activeMs: 1500,
          total: 3,
          actionLabel: '现在轻轻抬眉',
        );
      case PersonalCalibPhaseKind.frown:
        return _repeatedCue(
          actionMs: actionMs,
          actionStartMs: actionStartLocalMs,
          cycleMs: 4000,
          activeMs: 1500,
          total: 3,
          actionLabel: '现在轻轻皱眉',
        );
      case PersonalCalibPhaseKind.jawClench:
        return _repeatedCue(
          actionMs: actionMs,
          actionStartMs: actionStartLocalMs,
          cycleMs: 4000,
          activeMs: 1500,
          total: 3,
          actionLabel: '现在轻咬牙齿',
        );
      case PersonalCalibPhaseKind.saccadeHorizontal:
        return _directionCue(
          actionMs: actionMs,
          actionStartMs: actionStartLocalMs,
          directions: const ['左', '中央', '右', '中央'],
          totalSlots: 8,
          prefix: '只动眼睛 · 看向',
        );
      case PersonalCalibPhaseKind.saccadeVertical:
        return _directionCue(
          actionMs: actionMs,
          actionStartMs: actionStartLocalMs,
          directions: const ['上', '中央', '下', '中央'],
          totalSlots: 8,
          prefix: '只动眼睛 · 看向',
        );
      case PersonalCalibPhaseKind.headTurn:
        return _directionCue(
          actionMs: actionMs,
          actionStartMs: actionStartLocalMs,
          directions: const ['左', '中央', '右', '中央'],
          slotMs: 1000,
          totalSlots: 12,
          prefix: '身体不动 · 缓慢转头向',
        );
      case PersonalCalibPhaseKind.headNod:
        return _directionCue(
          actionMs: actionMs,
          actionStartMs: actionStartLocalMs,
          directions: const ['下', '中央', '上', '中央'],
          slotMs: 1000,
          totalSlots: 12,
          prefix: '身体不动 · 缓慢看向',
        );
    }
  }

  static PersonalCalibCueState _repeatedCue({
    required int actionMs,
    required int actionStartMs,
    required int cycleMs,
    required int activeMs,
    required int total,
    required String actionLabel,
  }) {
    final index = (actionMs ~/ cycleMs).clamp(0, total - 1).toInt();
    final within = actionMs % cycleMs;
    final active = within < activeMs;
    return PersonalCalibCueState(
      mode: active ? PersonalCalibCueMode.act : PersonalCalibCueMode.relax,
      label: active ? actionLabel : '放松，等待下一次',
      scheduledLocalMs:
          actionStartMs + index * cycleMs + (active ? 0 : activeMs),
      repetitionIndex: index + 1,
      repetitionTotal: total,
    );
  }

  static PersonalCalibCueState _directionCue({
    required int actionMs,
    required int actionStartMs,
    required List<String> directions,
    required int totalSlots,
    required String prefix,
    int slotMs = 1500,
  }) {
    final index = (actionMs ~/ slotMs).clamp(0, totalSlots - 1).toInt();
    final direction = directions[index % directions.length];
    return PersonalCalibCueState(
      mode: PersonalCalibCueMode.act,
      label: '$prefix$direction',
      scheduledLocalMs: actionStartMs + index * slotMs,
      repetitionIndex: index + 1,
      repetitionTotal: totalSlots,
      direction: direction,
    );
  }
}

/// 校准阶段矢量动画（Flutter CustomPainter，无 GIF/视频）。
class PersonalCalibPhaseCanvas extends StatelessWidget {
  const PersonalCalibPhaseCanvas({
    super.key,
    required this.spec,
    required this.localMs,
    required this.inDemo,
    required this.inAction,
  });

  final PersonalCalibPhaseSpec spec;
  final int localMs;
  final bool inDemo;
  final bool inAction;

  @override
  Widget build(BuildContext context) {
    final cue = PersonalCalibCueState.forPhase(spec, localMs);
    return CustomPaint(
      painter: _PersonalCalibPainter(
        kind: spec.kind,
        localMs: localMs,
        cue: cue,
        inDemo: inDemo,
        inAction: inAction,
      ),
      child: const SizedBox.expand(),
    );
  }
}

class _PersonalCalibPainter extends CustomPainter {
  _PersonalCalibPainter({
    required this.kind,
    required this.localMs,
    required this.cue,
    required this.inDemo,
    required this.inAction,
  });

  final PersonalCalibPhaseKind kind;
  final int localMs;
  final PersonalCalibCueState cue;
  final bool inDemo;
  final bool inAction;

  static const _ink = Color(0xFF1E293B);
  static const _accent = Color(0xFF2563EB);
  static const _muted = Color(0xFF94A3B8);
  static const _skin = Color(0xFFFFE4CC);
  static const _guide = Color(0xFFBFDBFE);

  Color get _foreground =>
      kind == PersonalCalibPhaseKind.eyesClosed ? Colors.white : _ink;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    switch (kind) {
      case PersonalCalibPhaseKind.intro:
        _drawIntro(canvas, size, c);
        break;
      case PersonalCalibPhaseKind.eyesOpen:
        _drawEyesOpen(canvas, size, c);
        break;
      case PersonalCalibPhaseKind.recovery:
        _drawRecovery(canvas, size, c);
        break;
      case PersonalCalibPhaseKind.eyesClosed:
        _drawEyesClosed(canvas, size, c);
        break;
      case PersonalCalibPhaseKind.blink:
        _drawBlink(canvas, size, c);
        break;
      case PersonalCalibPhaseKind.saccadeHorizontal:
        _drawSaccade(canvas, size, c, horizontal: true);
        break;
      case PersonalCalibPhaseKind.saccadeVertical:
        _drawSaccade(canvas, size, c, horizontal: false);
        break;
      case PersonalCalibPhaseKind.browRaise:
      case PersonalCalibPhaseKind.frown:
      case PersonalCalibPhaseKind.jawClench:
        _drawFaceAction(canvas, size, c);
        break;
      case PersonalCalibPhaseKind.headTurn:
      case PersonalCalibPhaseKind.headNod:
        _drawHeadMotion(canvas, size, c);
        break;
    }
  }

  void _drawIntro(Canvas canvas, Size size, Offset c) {
    final r = size.shortestSide * 0.13;
    _drawShoulders(canvas, c, r, color: _muted.withOpacity(0.24));
    _drawFace(canvas, c - Offset(0, r * 0.22), r, neutral: true);

    final handPaint = Paint()
      ..color = _muted
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(c.dx - r * 1.05, c.dy + r * 1.3),
        Offset(c.dx - r * 0.35, c.dy + r * 1.45), handPaint);
    canvas.drawLine(Offset(c.dx + r * 1.05, c.dy + r * 1.3),
        Offset(c.dx + r * 0.35, c.dy + r * 1.45), handPaint);

    final badge = Offset(c.dx + r * 1.65, c.dy - r * 0.8);
    canvas.drawCircle(
        badge, r * 0.43, Paint()..color = const Color(0xFFDBEAFE));
    final crossPaint = Paint()
      ..color = _accent
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(badge - Offset(r * 0.2, r * 0.2),
        badge + Offset(r * 0.2, r * 0.2), crossPaint);
    canvas.drawLine(badge + Offset(r * 0.2, -r * 0.2),
        badge + Offset(-r * 0.2, r * 0.2), crossPaint);
    _drawText(canvas, '无需触屏', Offset(badge.dx, badge.dy + r * 0.62),
        color: _accent, fontSize: 16);
  }

  void _drawEyesOpen(Canvas canvas, Size size, Offset c) {
    final r = size.shortestSide * 0.15;
    _drawShoulders(canvas, c, r);
    _drawFace(canvas, c - Offset(0, r * 0.25), r, neutral: true);
    final target = Offset(c.dx, c.dy - r * 0.25);
    _drawFixation(canvas, target, r * 0.22, color: _accent);
    canvas.drawCircle(
        target,
        r * 0.55,
        Paint()
          ..color = _guide
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2);
  }

  void _drawRecovery(Canvas canvas, Size size, Offset c) {
    final radius = size.shortestSide * 0.13;
    canvas.drawCircle(c, radius, Paint()..color = const Color(0xFFDCFCE7));
    final p = Paint()
      ..color = const Color(0xFF16A34A)
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    final path = Path()
      ..moveTo(c.dx - radius * 0.45, c.dy)
      ..lineTo(c.dx - radius * 0.08, c.dy + radius * 0.35)
      ..lineTo(c.dx + radius * 0.52, c.dy - radius * 0.35);
    canvas.drawPath(path, p);
  }

  void _drawEyesClosed(Canvas canvas, Size size, Offset c) {
    final r = size.shortestSide * 0.15;
    _drawShoulders(canvas, c, r, color: Colors.white12);
    canvas.drawCircle(
        c - Offset(0, r * 0.25), r, Paint()..color = const Color(0xFF172033));
    _drawClosedEyePair(canvas, c - Offset(0, r * 0.28), r, color: Colors.white);
    final moon = Offset(c.dx + r * 1.65, c.dy - r * 1.05);
    canvas.drawCircle(moon, r * 0.33, Paint()..color = Colors.white70);
    canvas.drawCircle(moon + Offset(r * 0.15, -r * 0.08), r * 0.33,
        Paint()..color = Colors.black);
  }

  void _drawBlink(Canvas canvas, Size size, Offset c) {
    final r = size.shortestSide * 0.17;
    final demoClose = inDemo && ((localMs ~/ 700) % 2 == 1);
    final closed = cue.mode == PersonalCalibCueMode.act || demoClose;
    _drawShoulders(canvas, c, r);
    canvas.drawCircle(c - Offset(0, r * 0.22), r, Paint()..color = _skin);
    if (closed) {
      _drawClosedEyePair(canvas, c - Offset(0, r * 0.27), r);
    } else {
      _drawOpenEyePair(canvas, c - Offset(0, r * 0.27), r);
    }
  }

  void _drawSaccade(
    Canvas canvas,
    Size size,
    Offset c, {
    required bool horizontal,
  }) {
    // 头像偏小、靠边，给两侧/上下留出更大注视行程。
    final r = size.shortestSide * 0.12;
    final faceC = Offset(c.dx, c.dy + (horizontal ? r * 0.35 : r * 0.55));
    _drawShoulders(canvas, faceC + Offset(0, r * 0.22), r);
    canvas.drawCircle(faceC, r, Paint()..color = _skin);

    var direction = cue.direction ?? '中央';
    if (inDemo) {
      final demoDirs = horizontal
          ? const ['中央', '左', '中央', '右']
          : const ['中央', '上', '中央', '下'];
      direction = demoDirs[(localMs ~/ 800) % demoDirs.length];
    }

    // 瞳孔尽量顶到眼白边缘，让“看远”更明显。
    final pupilShift = switch (direction) {
      '左' => Offset(-r * 0.17, 0),
      '右' => Offset(r * 0.17, 0),
      '上' => Offset(0, -r * 0.11),
      '下' => Offset(0, r * 0.11),
      _ => Offset.zero,
    };
    _drawOpenEyePair(canvas, faceC, r, pupilShift: pupilShift, large: true);

    // 注视点贴近画布边缘，扩大左右/上下扫视幅度。
    final edgePad = size.shortestSide * 0.06;
    final left = Offset(edgePad, faceC.dy - r * 0.12);
    final right = Offset(size.width - edgePad, faceC.dy - r * 0.12);
    final up = Offset(faceC.dx, edgePad);
    final down = Offset(faceC.dx, size.height - edgePad * 1.2);
    final center = Offset(faceC.dx, faceC.dy - r * 0.12);

    final guidePaint = Paint()
      ..color = _guide
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    if (horizontal) {
      canvas.drawLine(left, right, guidePaint);
      _drawSaccadeTargetDot(canvas, left, active: direction == '左', label: '左');
      _drawSaccadeTargetDot(canvas, right, active: direction == '右', label: '右');
      _drawSaccadeTargetDot(canvas, center,
          active: direction == '中央', label: '中', small: true);
    } else {
      canvas.drawLine(up, down, guidePaint);
      _drawSaccadeTargetDot(canvas, up, active: direction == '上', label: '上');
      _drawSaccadeTargetDot(canvas, down, active: direction == '下', label: '下');
      _drawSaccadeTargetDot(canvas, center,
          active: direction == '中央', label: '中', small: true);
    }

    final target = switch (direction) {
      '左' => left,
      '右' => right,
      '上' => up,
      '下' => down,
      _ => center,
    };
    // 当前目标再画一层高亮十字，引导真去看那一点。
    _drawFixation(canvas, target, r * 0.28, color: _accent);
    _drawText(canvas, '只动眼睛 · 头不要动', Offset(c.dx, size.height - edgePad * 0.55),
        color: _muted, fontSize: 15);
  }

  void _drawSaccadeTargetDot(
    Canvas canvas,
    Offset c, {
    required bool active,
    required String label,
    bool small = false,
  }) {
    final radius = small ? 10.0 : (active ? 18.0 : 14.0);
    canvas.drawCircle(
      c,
      radius,
      Paint()..color = active ? _accent : _guide,
    );
    if (active) {
      canvas.drawCircle(
        c,
        radius + 6,
        Paint()
          ..color = _accent.withOpacity(0.28)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
    }
    _drawText(
      canvas,
      label,
      c + Offset(0, radius + 14),
      color: active ? _accent : _muted,
      fontSize: active ? 15 : 13,
    );
  }

  void _drawFaceAction(Canvas canvas, Size size, Offset c) {
    final r = size.shortestSide * 0.17;
    final active = cue.mode == PersonalCalibCueMode.act || inDemo;
    _drawShoulders(canvas, c, r);
    canvas.drawCircle(c - Offset(0, r * 0.22), r, Paint()..color = _skin);
    final faceC = c - Offset(0, r * 0.22);
    _drawOpenEyePair(canvas, faceC, r);
    final p = Paint()
      ..color = active ? _accent : _muted
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final browY = faceC.dy - r * 0.42;

    if (kind == PersonalCalibPhaseKind.browRaise) {
      final lift = active ? r * 0.16 : 0.0;
      canvas.drawLine(Offset(faceC.dx - r * 0.55, browY - lift),
          Offset(faceC.dx - r * 0.12, browY - lift), p);
      canvas.drawLine(Offset(faceC.dx + r * 0.12, browY - lift),
          Offset(faceC.dx + r * 0.55, browY - lift), p);
      if (active) {
        _drawArrow(canvas, Offset(faceC.dx - r * 0.34, browY - r * 0.2),
            Offset(faceC.dx - r * 0.34, browY - r * 0.55));
        _drawArrow(canvas, Offset(faceC.dx + r * 0.34, browY - r * 0.2),
            Offset(faceC.dx + r * 0.34, browY - r * 0.55));
      }
    } else if (kind == PersonalCalibPhaseKind.frown) {
      final inner = active ? r * 0.12 : 0.0;
      canvas.drawLine(Offset(faceC.dx - r * 0.52, browY),
          Offset(faceC.dx - r * 0.08, browY + inner), p);
      canvas.drawLine(Offset(faceC.dx + r * 0.08, browY + inner),
          Offset(faceC.dx + r * 0.52, browY), p);
      if (active) {
        _drawArrow(canvas, Offset(faceC.dx - r * 0.58, browY - r * 0.25),
            Offset(faceC.dx - r * 0.18, browY));
        _drawArrow(canvas, Offset(faceC.dx + r * 0.58, browY - r * 0.25),
            Offset(faceC.dx + r * 0.18, browY));
      }
    } else {
      final mouth = Rect.fromCenter(
        center: Offset(faceC.dx, faceC.dy + r * 0.48),
        width: r * 0.72,
        height: active ? r * 0.16 : r * 0.32,
      );
      canvas.drawRRect(
          RRect.fromRectAndRadius(mouth, Radius.circular(r * 0.08)), p);
      if (active) {
        canvas.drawLine(Offset(mouth.left, mouth.center.dy),
            Offset(mouth.right, mouth.center.dy), p);
      }
    }
  }

  void _drawHeadMotion(Canvas canvas, Size size, Offset c) {
    final r = size.shortestSide * 0.15;
    final bodyC = c + Offset(0, r * 0.15);
    // 肩膀固定作参照，强调“只动头”。
    _drawShoulders(canvas, bodyC, r, color: const Color(0xFFCBD5E1));
    // 固定锁骨线，强化身体不动。
    final lockPaint = Paint()
      ..color = _muted
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(bodyC.dx - r * 1.15, bodyC.dy + r * 0.95),
      Offset(bodyC.dx + r * 1.15, bodyC.dy + r * 0.95),
      lockPaint,
    );
    _drawText(canvas, '身体固定', Offset(bodyC.dx, bodyC.dy + r * 1.35),
        color: _muted, fontSize: 13);

    var direction = cue.direction ?? '中央';
    if (inDemo) {
      final demoDirs = kind == PersonalCalibPhaseKind.headTurn
          ? const ['中央', '左', '中央', '右']
          : const ['中央', '下', '中央', '上'];
      direction = demoDirs[(localMs ~/ 900) % demoDirs.length];
    }

    final neckTop = Offset(bodyC.dx, bodyC.dy + r * 0.35);
    canvas.drawLine(
      neckTop,
      Offset(bodyC.dx, bodyC.dy + r * 0.85),
      Paint()
        ..color = const Color(0xFF94A3B8)
        ..strokeWidth = r * 0.28
        ..strokeCap = StrokeCap.round,
    );

    if (kind == PersonalCalibPhaseKind.headTurn) {
      _drawHeadYaw(canvas, neckTop, r, direction);
    } else {
      _drawHeadPitch(canvas, neckTop, r, direction);
    }
  }

  /// 左右转头：头顶俯视圆盘 + 正面头像轻微侧转，一眼能懂“绕竖直轴转”。
  void _drawHeadYaw(Canvas canvas, Offset neckTop, double r, String direction) {
    final yaw = switch (direction) {
      '左' => -1.0,
      '右' => 1.0,
      _ => 0.0,
    };

    // 俯视转向盘（最直观）
    final dialC = Offset(neckTop.dx, neckTop.dy - r * 2.35);
    final dialR = r * 0.55;
    canvas.drawCircle(dialC, dialR, Paint()..color = const Color(0xFFEFF6FF));
    canvas.drawCircle(
      dialC,
      dialR,
      Paint()
        ..color = _accent.withOpacity(0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    _drawText(canvas, '俯视', dialC + Offset(0, -dialR - 14),
        color: _muted, fontSize: 12);
    // 鼻子朝向（转头方向）
    final noseAngle = -math.pi / 2 + yaw * 0.95;
    final noseTip = dialC +
        Offset(math.cos(noseAngle) * dialR * 0.82,
            math.sin(noseAngle) * dialR * 0.82);
    canvas.drawLine(
      dialC,
      noseTip,
      Paint()
        ..color = _accent
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(noseTip, 7, Paint()..color = _accent);
    _drawText(
      canvas,
      direction == '中央' ? '正对屏幕' : '转向$direction',
      dialC + Offset(0, dialR + 18),
      color: _accent,
      fontSize: 15,
    );

    // 正面头：侧转时露一侧耳朵、五官整体横移（不再压扁成奇怪椭圆）
    final faceC = neckTop - Offset(0, r * 0.95) + Offset(yaw * r * 0.18, 0);
    canvas.drawCircle(faceC, r, Paint()..color = _skin);
    if (yaw != 0) {
      final earSign = -yaw; // 转向左侧时右耳更可见
      final ear = Offset(faceC.dx + earSign * r * 0.98, faceC.dy);
      canvas.drawOval(
        Rect.fromCenter(center: ear, width: r * 0.28, height: r * 0.42),
        Paint()..color = const Color(0xFFFFD0A8),
      );
    }
    final featureShift = Offset(yaw * r * 0.22, 0);
    _drawOpenEyePair(canvas, faceC + featureShift, r);
    // 鼻尖示意朝向
    canvas.drawCircle(
      faceC + featureShift + Offset(0, r * 0.08),
      r * 0.07,
      Paint()..color = const Color(0xFFE2A06A),
    );
    // 当前方向大箭头
    if (yaw != 0) {
      final from = Offset(faceC.dx - yaw * r * 1.35, faceC.dy - r * 0.15);
      final to = Offset(faceC.dx - yaw * r * 1.95, faceC.dy - r * 0.15);
      _drawArrow(canvas, from, to);
    }
    _drawText(canvas, '身体不动 · 缓慢转头', Offset(faceC.dx, faceC.dy + r * 1.45),
        color: _muted, fontSize: 15);
  }

  /// 上下点头：侧视头轮廓绕横轴点/仰，比单纯上下平移更好懂。
  void _drawHeadPitch(
      Canvas canvas, Offset neckTop, double r, String direction) {
    final pitch = switch (direction) {
      '下' => 1.0,
      '上' => -1.0,
      _ => 0.0,
    };

    // 左侧画侧视剪影 + 弧线箭头
    final sideC = Offset(neckTop.dx - r * 1.55, neckTop.dy - r * 0.9);
    canvas.drawCircle(sideC, r * 0.62, Paint()..color = _skin);
    // 鼻子
    final nose = sideC + Offset(r * 0.55, pitch * r * 0.18);
    final nosePath = Path()
      ..moveTo(sideC.dx + r * 0.2, sideC.dy - r * 0.05)
      ..lineTo(nose.dx, nose.dy)
      ..lineTo(sideC.dx + r * 0.2, sideC.dy + r * 0.18);
    canvas.drawPath(
      nosePath,
      Paint()
        ..color = const Color(0xFFE2A06A)
        ..style = PaintingStyle.fill,
    );
    // 眼睛
    canvas.drawCircle(
      sideC + Offset(r * 0.12, -r * 0.12 + pitch * r * 0.08),
      r * 0.07,
      Paint()..color = _ink,
    );
    // 运动弧
    final arcRect = Rect.fromCenter(
      center: sideC + Offset(r * 0.05, 0),
      width: r * 1.7,
      height: r * 1.7,
    );
    final arcPaint = Paint()
      ..color = _accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    if (pitch > 0) {
      canvas.drawArc(arcRect, -0.2, 1.0, false, arcPaint);
      _drawArrow(
        canvas,
        sideC + Offset(r * 0.75, r * 0.35),
        sideC + Offset(r * 0.55, r * 0.7),
      );
      _drawText(canvas, '低头', sideC + Offset(0, r * 1.05),
          color: _accent, fontSize: 14);
    } else if (pitch < 0) {
      canvas.drawArc(arcRect, -1.2, 1.0, false, arcPaint);
      _drawArrow(
        canvas,
        sideC + Offset(r * 0.75, -r * 0.35),
        sideC + Offset(r * 0.55, -r * 0.7),
      );
      _drawText(canvas, '抬头', sideC + Offset(0, -r * 1.0),
          color: _accent, fontSize: 14);
    } else {
      _drawText(canvas, '回正', sideC + Offset(0, r * 1.0),
          color: _muted, fontSize: 14);
    }
    _drawText(canvas, '侧视', sideC + Offset(0, -r * 0.9),
        color: _muted, fontSize: 12);

    // 正面头随点头上下摆，幅度清晰但不夸张
    final faceC = neckTop - Offset(0, r * 0.95) + Offset(0, pitch * r * 0.32);
    canvas.save();
    // 轻微俯仰：用画布旋转模拟，比压扁椭圆自然
    canvas.translate(faceC.dx, faceC.dy);
    canvas.rotate(pitch * 0.28);
    canvas.translate(-faceC.dx, -faceC.dy);
    canvas.drawCircle(faceC, r, Paint()..color = _skin);
    _drawOpenEyePair(canvas, faceC, r);
    canvas.drawArc(
      Rect.fromCenter(
          center: faceC + Offset(0, r * 0.38), width: r * 0.5, height: r * 0.22),
      0.15,
      math.pi - 0.3,
      false,
      Paint()
        ..color = _ink
        ..strokeWidth = 3
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();

    if (pitch != 0) {
      final from = Offset(neckTop.dx + r * 1.55, faceC.dy - pitch * r * 0.2);
      final to = Offset(neckTop.dx + r * 1.55, faceC.dy + pitch * r * 0.55);
      _drawArrow(canvas, from, to);
    }
    _drawText(
      canvas,
      direction == '中央' ? '身体不动 · 头回正' : '身体不动 · 缓慢看向$direction',
      Offset(neckTop.dx, neckTop.dy + r * 1.55),
      color: _muted,
      fontSize: 15,
    );
  }

  void _drawFace(Canvas canvas, Offset c, double r, {bool neutral = false}) {
    canvas.drawCircle(c, r, Paint()..color = _skin);
    _drawOpenEyePair(canvas, c, r);
    final mouth = Paint()
      ..color = _ink
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCenter(
          center: c + Offset(0, r * 0.35), width: r * 0.55, height: r * 0.25),
      neutral ? 0 : 0.1,
      math.pi,
      false,
      mouth,
    );
  }

  void _drawShoulders(Canvas canvas, Offset c, double r, {Color? color}) {
    final p = Paint()
      ..color = color ?? const Color(0xFFE2E8F0)
      ..style = PaintingStyle.fill;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(c.dx, c.dy + r * 1.2),
          width: r * 3.2,
          height: r * 1.35,
        ),
        Radius.circular(r * 0.65),
      ),
      p,
    );
  }

  void _drawOpenEyePair(
    Canvas canvas,
    Offset c,
    double r, {
    Offset pupilShift = Offset.zero,
    bool large = false,
  }) {
    final eyeW = large ? r * 0.52 : r * 0.42;
    final eyeH = large ? r * 0.30 : r * 0.24;
    final pupilR = large ? r * 0.085 : r * 0.07;
    final eyePaint = Paint()
      ..color = _foreground
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;
    for (final sign in [-1.0, 1.0]) {
      final eye = Offset(c.dx + sign * r * 0.38, c.dy - r * 0.12);
      // 眼白填充，瞳孔偏移更易察觉
      canvas.drawOval(
        Rect.fromCenter(center: eye, width: eyeW, height: eyeH),
        Paint()..color = Colors.white,
      );
      canvas.drawOval(
        Rect.fromCenter(center: eye, width: eyeW, height: eyeH),
        eyePaint,
      );
      canvas.drawCircle(eye + pupilShift, pupilR, Paint()..color = _foreground);
    }
  }

  void _drawClosedEyePair(Canvas canvas, Offset c, double r, {Color? color}) {
    final p = Paint()
      ..color = color ?? _foreground
      ..strokeWidth = 5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    for (final sign in [-1.0, 1.0]) {
      final eye = Offset(c.dx + sign * r * 0.38, c.dy - r * 0.08);
      canvas.drawArc(
        Rect.fromCenter(center: eye, width: r * 0.44, height: r * 0.28),
        0,
        math.pi,
        false,
        p,
      );
    }
  }

  void _drawFixation(Canvas canvas, Offset c, double r, {Color? color}) {
    final p = Paint()
      ..color = color ?? _foreground
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(c - Offset(r, 0), c + Offset(r, 0), p);
    canvas.drawLine(c - Offset(0, r), c + Offset(0, r), p);
  }

  void _drawArrow(Canvas canvas, Offset from, Offset to) {
    final p = Paint()
      ..color = _accent
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(from, to, p);
    final angle = math.atan2(to.dy - from.dy, to.dx - from.dx);
    const wing = 10.0;
    canvas.drawLine(to,
        to - Offset(math.cos(angle - 0.6), math.sin(angle - 0.6)) * wing, p);
    canvas.drawLine(to,
        to - Offset(math.cos(angle + 0.6), math.sin(angle + 0.6)) * wing, p);
  }

  void _drawText(
    Canvas canvas,
    String text,
    Offset center, {
    required Color color,
    required double fontSize,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(
        canvas, center - Offset(painter.width / 2, painter.height / 2));
  }

  @override
  bool shouldRepaint(covariant _PersonalCalibPainter old) =>
      old.kind != kind ||
      old.localMs != localMs ||
      old.inDemo != inDemo ||
      old.inAction != inAction ||
      old.cue.eventKey != cue.eventKey;
}
