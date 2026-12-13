import 'dart:io';
import 'dart:math' as math;

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

import 'coach_exercise.dart';
import 'pose_camera.dart';

typedef _T = PoseLandmarkType;

/// A clean skeleton over the camera picture: thin white bones with a soft
/// shadow so they show on any background, small round joints and a head
/// ring. The limb being coached is drawn thicker in teal (red when its form
/// is wrong), with an arc showing its angle and a dashed line to the target.
class PosePainter extends CustomPainter {
  final PoseFrame frame;
  final CoachExercise exercise;
  final BodySide side;
  final Set<FormRule> broken;
  final double? angle;

  /// The limb is at the target: the target line turns teal.
  final bool reached;

  /// Up on the screen: (0, -1) unless the phone lies on its side.
  final Offset up;

  PosePainter({
    this.up = const Offset(0, -1),
    required this.frame,
    required this.exercise,
    required this.side,
    required this.broken,
    required this.angle,
    required this.reached,
  });

  static const _teal = Color(0xFF2EC4B6);
  static const _tealDark = Color(0xFF0B6E66);
  static const _red = Color(0xFFFF4D4F);

  static const _bones = [
    (_T.leftShoulder, _T.rightShoulder),
    (_T.leftHip, _T.rightHip),
    (_T.leftShoulder, _T.leftHip),
    (_T.rightShoulder, _T.rightHip),
    (_T.leftShoulder, _T.leftElbow),
    (_T.leftElbow, _T.leftWrist),
    (_T.rightShoulder, _T.rightElbow),
    (_T.rightElbow, _T.rightWrist),
    (_T.leftWrist, _T.leftIndex),
    (_T.rightWrist, _T.rightIndex),
    (_T.leftHip, _T.leftKnee),
    (_T.leftKnee, _T.leftAnkle),
    (_T.rightHip, _T.rightKnee),
    (_T.rightKnee, _T.rightAnkle),
    (_T.leftAnkle, _T.leftHeel),
    (_T.leftHeel, _T.leftFootIndex),
    (_T.leftAnkle, _T.leftFootIndex),
    (_T.rightAnkle, _T.rightHeel),
    (_T.rightHeel, _T.rightFootIndex),
    (_T.rightAnkle, _T.rightFootIndex),
  ];

  static const _joints = [
    _T.leftShoulder,
    _T.rightShoulder,
    _T.leftElbow,
    _T.rightElbow,
    _T.leftWrist,
    _T.rightWrist,
    _T.leftHip,
    _T.rightHip,
    _T.leftKnee,
    _T.rightKnee,
    _T.leftAnkle,
    _T.rightAnkle,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final pose = frame.pose;
    if (pose == null) return;
    Offset? at(PoseLandmarkType t) {
      final p = pose.landmarks[t];
      if (p == null || p.likelihood < 0.5) return null;
      return Offset(_x(p.x, size), _y(p.y, size));
    }

    // Line width follows the body's size on screen, within limits
    final ls = at(_T.leftShoulder), rs = at(_T.rightShoulder);
    final lh = at(_T.leftHip), rh = at(_T.rightHip);
    final shoulderMid = ls != null && rs != null ? (ls + rs) / 2 : ls ?? rs;
    final hipMid = lh != null && rh != null ? (lh + rh) / 2 : lh ?? rh;
    final trunk = shoulderMid != null && hipMid != null
        ? (shoulderMid - hipMid).distance
        : size.shortestSide * 0.3;
    final line = (trunk * 0.025).clamp(2.5, 5.0);
    final dot = line * 1.35;

    final shadow = Paint()
      ..color = Colors.black.withValues(alpha: 0.35)
      ..strokeCap = StrokeCap.round
      ..strokeWidth = line + 3;
    final bone = Paint()
      ..color = Colors.white.withValues(alpha: 0.92)
      ..strokeCap = StrokeCap.round
      ..strokeWidth = line;

    // Bones: shadow first, then white on top
    final segments = [
      for (final (a, b) in _bones)
        if (at(a) case final pa?)
          if (at(b) case final pb?) (pa, pb),
    ];
    for (final (a, b) in segments) {
      canvas.drawLine(a, b, shadow);
    }
    for (final (a, b) in segments) {
      canvas.drawLine(a, b, bone);
    }

    // Neck: one line from between the shoulders to the head, no ring
    final nose = at(_T.nose);
    final le = at(_T.leftEar), re = at(_T.rightEar);
    final ears = le != null && re != null ? (le + re) / 2 : le ?? re;
    final head = ears != null && nose != null
        ? Offset.lerp(ears, nose, 0.5)!
        : nose ?? ears;
    if (head != null && shoulderMid != null) {
      canvas.drawLine(shoulderMid, head, shadow);
      canvas.drawLine(shoulderMid, head, bone);
      canvas.drawCircle(head, dot * 1.2, Paint()..color = Colors.white);
    }

    // The moving limb in teal, and any part with a form problem in red
    final rep = exercise.repJoint(side);
    _target(canvas, at, rep, line);
    void bones(
      Iterable<(PoseLandmarkType, PoseLandmarkType)> pairs,
      Color color,
    ) {
      for (final (a, b) in pairs) {
        final pa = at(a), pb = at(b);
        if (pa == null || pb == null) continue;
        canvas.drawLine(
          pa,
          pb,
          Paint()
            ..color = color.withValues(alpha: 0.35)
            ..strokeCap = StrokeCap.round
            ..strokeWidth = line * 4.5,
        );
        canvas.drawLine(
          pa,
          pb,
          Paint()
            ..color = color
            ..strokeCap = StrokeCap.round
            ..strokeWidth = line * 2.2,
        );
      }
    }

    final repColor = broken.any((r) => r.joint(side) == rep) ? _red : _teal;
    _arc(canvas, at, rep, trunk, repColor);
    bones(exercise.limb(side), _teal);
    for (final rule in broken) {
      final j = rule.joint(side);
      bones([(j.a, j.b), (j.b, j.c)], _red);
    }

    // Joints: small white dots with a dark ring; coached ones larger
    final coached = {
      for (final (a, b) in exercise.limb(side)) ...[a, b],
      rep.b,
    };
    for (final t in _joints) {
      final p = at(t);
      if (p == null) continue;
      final big = coached.contains(t);
      final r = big ? dot * 1.6 : dot;
      canvas.drawCircle(
        p,
        r + 1.5,
        Paint()..color = Colors.black.withValues(alpha: 0.35),
      );
      canvas.drawCircle(p, r, Paint()..color = Colors.white);
      canvas.drawCircle(
        p,
        r * 0.55,
        Paint()..color = big ? (repColor == _red ? _red : _tealDark) : _teal,
      );
    }

    // Angle next to the moving joint, on a small pill
    final b = at(rep.b);
    if (b != null && angle != null) {
      final text = TextPainter(
        text: TextSpan(
          text: '${exercise.rom(angle!).round()}°',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 17,
            fontWeight: FontWeight.w800,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final box = Rect.fromLTWH(
        math.min(b.dx + 16, size.width - text.width - 20),
        math.max(b.dy - text.height - 22, 4),
        text.width + 16,
        text.height + 8,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(box, const Radius.circular(12)),
        Paint()..color = repColor.withValues(alpha: 0.9),
      );
      text.paint(canvas, box.topLeft + const Offset(8, 4));
    }
  }

  /// A filled arc at the moving joint, from one bone to the other, like a
  /// physio's goniometer.
  void _arc(
    Canvas canvas,
    Offset? Function(PoseLandmarkType) at,
    Joint j,
    double trunk,
    Color color,
  ) {
    final a = at(j.a), b = at(j.b), c = at(j.c);
    if (a == null || b == null || c == null) return;
    final start = math.atan2(a.dy - b.dy, a.dx - b.dx);
    var sweep = math.atan2(c.dy - b.dy, c.dx - b.dx) - start;
    while (sweep > math.pi) {
      sweep -= 2 * math.pi;
    }
    while (sweep < -math.pi) {
      sweep += 2 * math.pi;
    }
    final radius = (trunk * 0.18).clamp(18.0, 60.0);
    final rect = Rect.fromCircle(center: b, radius: radius);
    canvas.drawArc(
      rect,
      start,
      sweep,
      true,
      Paint()..color = color.withValues(alpha: 0.22),
    );
    canvas.drawArc(
      rect,
      start,
      sweep,
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
  }

  /// Thin dashed line from the moving joint to where the limb should reach.
  void _target(
    Canvas canvas,
    Offset? Function(PoseLandmarkType) at,
    Joint j,
    double line,
  ) {
    if (exercise.target == TargetDirection.none) return;
    final a = at(j.a), b = at(j.b), c = at(j.c);
    if (a == null || b == null || c == null) return;
    final base = a - b;
    final length = (c - b).distance;
    if (base.distance == 0 || length == 0) return;
    final dir = base / base.distance;
    Offset turned(double degrees) {
      final r = degrees * math.pi / 180;
      return Offset(
        dir.dx * math.cos(r) - dir.dy * math.sin(r),
        dir.dx * math.sin(r) + dir.dy * math.cos(r),
      );
    }

    final one = b + turned(exercise.top) * length;
    final two = b + turned(-exercise.top) * length;
    Offset nearest() => (one - c).distance < (two - c).distance ? one : two;
    // The way the face looks, from the ear to the nose
    final nose = at(PoseLandmarkType.nose);
    final ear = j.ear == null ? null : at(j.ear!);
    Offset ahead(bool front) {
      if (nose == null || ear == null) return nearest();
      final look = nose - ear;
      double score(Offset o) => (o - b).dx * look.dx + (o - b).dy * look.dy;
      return (score(one) > score(two)) == front ? one : two;
    }

    final end = switch (exercise.target) {
      TargetDirection.up =>
        (one - b).dx * up.dx + (one - b).dy * up.dy >
                (two - b).dx * up.dx + (two - b).dy * up.dy
            ? one
            : two,
      TargetDirection.nearest || TargetDirection.none => nearest(),
      TargetDirection.forward => ahead(true),
      TargetDirection.backward => ahead(false),
      TargetDirection.outward => () {
        final other = at(
          CoachExercise.pick(
            side,
            PoseLandmarkType.rightShoulder,
            PoseLandmarkType.leftShoulder,
          ),
        );
        if (other == null) return nearest();
        return (one - other).distance > (two - other).distance ? one : two;
      }(),
    };

    final color = reached ? _teal : Colors.white;
    final along = end - b;
    final total = along.distance;
    final step = along / total;
    final dash = Paint()
      ..color = color.withValues(alpha: 0.95)
      ..strokeWidth = line
      ..strokeCap = StrokeCap.round;
    final dashShadow = Paint()
      ..color = Colors.black.withValues(alpha: 0.3)
      ..strokeWidth = line + 3
      ..strokeCap = StrokeCap.round;
    for (var d = 0.0; d < total; d += 16) {
      final p1 = b + step * d, p2 = b + step * math.min(d + 8, total);
      canvas.drawLine(p1, p2, dashShadow);
      canvas.drawLine(p1, p2, dash);
    }
    // Target: a ring with a dot
    final r = line * 4;
    canvas.drawCircle(
      end,
      r,
      Paint()..color = color.withValues(alpha: reached ? 0.45 : 0.15),
    );
    canvas.drawCircle(
      end,
      r,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = line,
    );
    canvas.drawCircle(end, line, Paint()..color = color);
  }

  // Image points to screen points, as in Google's ML Kit samples. The
  // front camera preview is mirrored, so x is flipped for it.
  double _x(double x, Size canvas) {
    final image = frame.imageSize;
    switch (frame.rotation) {
      case InputImageRotation.rotation90deg:
        return x * canvas.width / (Platform.isIOS ? image.width : image.height);
      case InputImageRotation.rotation270deg:
        return canvas.width -
            x * canvas.width / (Platform.isIOS ? image.width : image.height);
      case InputImageRotation.rotation0deg:
      case InputImageRotation.rotation180deg:
        final scaled = x * canvas.width / image.width;
        return frame.lens == CameraLensDirection.back
            ? scaled
            : canvas.width - scaled;
    }
  }

  double _y(double y, Size canvas) {
    final image = frame.imageSize;
    switch (frame.rotation) {
      case InputImageRotation.rotation90deg:
      case InputImageRotation.rotation270deg:
        return y *
            canvas.height /
            (Platform.isIOS ? image.height : image.width);
      case InputImageRotation.rotation0deg:
      case InputImageRotation.rotation180deg:
        return y * canvas.height / image.height;
    }
  }

  @override
  bool shouldRepaint(PosePainter old) => true;
}
