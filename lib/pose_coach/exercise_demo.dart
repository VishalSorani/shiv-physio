import 'dart:math' as math;

import 'package:flutter/material.dart';

/// A pose of the demo figure. Seen from the side, facing right; or from the
/// front ([ExerciseDemo.front]). Angles are directions of each body part:
/// 0 points down, 90 forward (right), 180 up, -90 back (left).
class DemoPose {
  /// Hip to shoulder.
  final double trunk;

  /// Hip to knee and knee to ankle of the near (exercising) leg.
  final double thigh;
  final double shin;

  /// Shoulder to elbow and elbow to wrist of the near arm.
  final double arm;
  final double fore;

  /// The other leg and arm, drawn lighter; same as the near ones if null.
  final double? farThigh;
  final double? farShin;
  final double? farArm;
  final double? farFore;

  const DemoPose({
    this.trunk = 180,
    this.thigh = 0,
    this.shin = 0,
    this.arm = 0,
    double? fore,
    this.farThigh,
    this.farShin,
    this.farArm,
    this.farFore,
  }) : fore = fore ?? arm;

  DemoPose lerp(DemoPose b, double t) {
    double l(double x, double y) => x + (y - x) * t;
    double? n(double? x, double? y) =>
        x == null || y == null ? x ?? y : l(x, y);
    return DemoPose(
      trunk: l(trunk, b.trunk),
      thigh: l(thigh, b.thigh),
      shin: l(shin, b.shin),
      arm: l(arm, b.arm),
      fore: l(fore, b.fore),
      farThigh: n(farThigh, b.farThigh),
      farShin: n(farShin, b.farShin),
      farArm: n(farArm, b.farArm),
      farFore: n(farFore, b.farFore),
    );
  }
}

/// Which body point stays in place while the figure moves.
enum DemoAnchor { hip, ankle, shoulder }

/// What the patient lies, sits or leans on.
enum DemoProp { floor, chair, wall, bed }

/// The animated figure for one exercise: start pose, end pose and props.
class ExerciseDemo {
  final DemoPose rest;
  final DemoPose top;
  final DemoAnchor anchor;
  final DemoProp prop;

  /// Seen from the front (both arms and legs side by side).
  final bool front;

  /// A hold with no visible movement: a pulsing ring shows where to tighten.
  final DemoSpot? tighten;

  const ExerciseDemo({
    required this.rest,
    required this.top,
    this.anchor = DemoAnchor.hip,
    this.prop = DemoProp.floor,
    this.front = false,
    this.tighten,
  });

  /// The demo for a coached exercise, by its id.
  static ExerciseDemo? of(String id) => _all[id];

  static const _lying = DemoPose(trunk: -90, thigh: 90, shin: 90, arm: 90);
  static const _kneesBent = DemoPose(trunk: -90, thigh: 135, shin: 45, arm: 90);

  static const Map<String, ExerciseDemo> _all = {
    'quadriceps_sets': ExerciseDemo(
      rest: DemoPose(trunk: -90, thigh: 96, shin: 84, arm: 90, farThigh: 90),
      top: _lying,
      tighten: DemoSpot.thigh,
    ),
    'straight_leg_raise': ExerciseDemo(
      rest: DemoPose(
        trunk: -90,
        thigh: 90,
        shin: 90,
        arm: 90,
        farThigh: 135,
        farShin: 45,
      ),
      top: DemoPose(
        trunk: -90,
        thigh: 135,
        shin: 135,
        arm: 90,
        farThigh: 135,
        farShin: 45,
      ),
    ),
    'heel_slides': ExerciseDemo(
      rest: DemoPose(trunk: -90, thigh: 90, shin: 90, arm: 90, farThigh: 90),
      top: DemoPose(trunk: -90, thigh: 135, shin: 45, arm: 90, farThigh: 90),
    ),
    'hamstring_stretch': ExerciseDemo(
      rest: DemoPose(trunk: 180, thigh: 90, shin: 90, arm: 120),
      top: DemoPose(trunk: 135, thigh: 90, shin: 90, arm: 100),
    ),
    'wall_squat': ExerciseDemo(
      rest: DemoPose(),
      top: DemoPose(thigh: 50, shin: -15),
      anchor: DemoAnchor.ankle,
      prop: DemoProp.wall,
    ),
    'glute_bridge': ExerciseDemo(
      rest: _kneesBent,
      top: DemoPose(trunk: -65, thigh: 105, shin: 38, arm: 90),
      anchor: DemoAnchor.shoulder,
    ),
    'pelvic_tilt': ExerciseDemo(
      rest: _kneesBent,
      top: _kneesBent,
      anchor: DemoAnchor.shoulder,
      tighten: DemoSpot.lowerBack,
    ),
    'sit_to_stand': ExerciseDemo(
      rest: DemoPose(trunk: 160, thigh: 90, shin: 0, arm: 30, fore: 90),
      top: DemoPose(arm: 10, fore: 60),
      anchor: DemoAnchor.ankle,
      prop: DemoProp.chair,
    ),
    'shoulder_flexion': ExerciseDemo(
      rest: DemoPose(arm: 5),
      top: DemoPose(arm: 150),
      anchor: DemoAnchor.ankle,
    ),
    'shoulder_extension': ExerciseDemo(
      rest: DemoPose(arm: 0),
      top: DemoPose(arm: -40),
      anchor: DemoAnchor.ankle,
    ),
    'shoulder_abduction': ExerciseDemo(
      rest: DemoPose(arm: 10),
      top: DemoPose(arm: 90),
      anchor: DemoAnchor.ankle,
      front: true,
    ),
    'lying_shoulder_flexion': ExerciseDemo(
      rest: _lying,
      top: DemoPose(trunk: -90, thigh: 90, shin: 90, arm: 220),
    ),
    'lying_shoulder_abduction': ExerciseDemo(
      rest: DemoPose(arm: 10),
      top: DemoPose(arm: 90),
      front: true,
      prop: DemoProp.bed,
    ),
  };
}

/// Where to tighten in a hold.
enum DemoSpot { thigh, lowerBack }

/// The figure moving through one rep, again and again: hold at rest, move,
/// hold at the top, come back.
class ExerciseDemoView extends StatefulWidget {
  final ExerciseDemo demo;
  final Color limbColor;
  final Color bodyColor;

  const ExerciseDemoView({
    super.key,
    required this.demo,
    this.limbColor = const Color(0xFF1E9E8F),
    this.bodyColor = const Color(0xFF1D2B36),
  });

  @override
  State<ExerciseDemoView> createState() => _ExerciseDemoViewState();
}

class _ExerciseDemoViewState extends State<ExerciseDemoView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _cycle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 4200),
  )..repeat();

  @override
  void dispose() {
    _cycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _cycle,
      builder: (context, _) => CustomPaint(
        painter: _DemoPainter(
          demo: widget.demo,
          cycle: _cycle.value,
          limb: widget.limbColor,
          body: widget.bodyColor,
        ),
      ),
    );
  }
}

/// Body part lengths, the figure about 100 tall.
const double _trunkLen = 34, _thighLen = 26, _shinLen = 26;
const double _armLen = 19, _foreLen = 17, _neckLen = 7, _headR = 7;

Offset _dir(double degrees) {
  final r = degrees * math.pi / 180;
  return Offset(math.sin(r), math.cos(r));
}

/// Body points of a pose, before placing.
class _Figure {
  final Map<String, Offset> p;
  _Figure(this.p);

  Offset operator [](String k) => p[k]!;

  _Figure shift(Offset d) => _Figure(p.map((k, v) => MapEntry(k, v + d)));

  static _Figure side(DemoPose s) {
    const hip = Offset.zero;
    final shoulder = hip + _dir(s.trunk) * _trunkLen;
    final head = shoulder + _dir(s.trunk) * (_neckLen + _headR);
    Offset leg(double thigh, double shin, String k, Map<String, Offset> m) {
      final knee = hip + _dir(thigh) * _thighLen;
      final ankle = knee + _dir(shin) * _shinLen;
      m['${k}knee'] = knee;
      m['${k}ankle'] = ankle;
      m['${k}toe'] = ankle + _dir(shin + 90) * 7;
      return ankle;
    }

    void arm(double a, double f, String k, Map<String, Offset> m) {
      final elbow = shoulder + _dir(a) * _armLen;
      m['${k}elbow'] = elbow;
      m['${k}wrist'] = elbow + _dir(f) * _foreLen;
    }

    final m = <String, Offset>{'hip': hip, 'shoulder': shoulder, 'head': head};
    leg(s.thigh, s.shin, '', m);
    leg(s.farThigh ?? s.thigh, s.farShin ?? s.farThigh ?? s.shin, 'far', m);
    arm(s.arm, s.fore, '', m);
    arm(s.farArm ?? s.arm, s.farFore ?? s.farArm ?? s.fore, 'far', m);
    return _Figure(m);
  }

  /// Front view: the moving arm on the right of the picture.
  static _Figure front(DemoPose s) {
    const pelvis = Offset.zero;
    const halfHip = 7.0, halfShoulder = 11.0;
    final neck = pelvis + const Offset(0, -_trunkLen);
    final m = <String, Offset>{
      'hip': pelvis + const Offset(halfHip, 0),
      'farhip': pelvis + const Offset(-halfHip, 0),
      'shoulder': neck + const Offset(halfShoulder, 0),
      'farshoulder': neck + const Offset(-halfShoulder, 0),
      'head': neck + const Offset(0, -(_neckLen + _headR)),
    };
    m['knee'] = m['hip']! + _dir(4) * _thighLen;
    m['ankle'] = m['knee']! + _dir(0) * _shinLen;
    m['farknee'] = m['farhip']! + _dir(-4) * _thighLen;
    m['farankle'] = m['farknee']! + _dir(0) * _shinLen;
    m['elbow'] = m['shoulder']! + _dir(s.arm) * _armLen;
    m['wrist'] = m['elbow']! + _dir(s.arm) * _foreLen;
    m['farelbow'] = m['farshoulder']! + _dir(-10) * _armLen;
    m['farwrist'] = m['farelbow']! + _dir(-10) * _foreLen;
    return _Figure(m);
  }
}

class _DemoPainter extends CustomPainter {
  final ExerciseDemo demo;
  final double cycle;
  final Color limb;
  final Color body;

  _DemoPainter({
    required this.demo,
    required this.cycle,
    required this.limb,
    required this.body,
  });

  /// 0 at rest, 1 at the top: hold, move, hold, come back.
  static double _phase(double c) {
    double ease(double t) =>
        t < 0.5 ? 2 * t * t : 1 - math.pow(-2 * t + 2, 2) / 2;
    if (c < 0.15) return 0;
    if (c < 0.42) return ease((c - 0.15) / 0.27);
    if (c < 0.62) return 1;
    if (c < 0.89) return 1 - ease((c - 0.62) / 0.27);
    return 0;
  }

  _Figure _build(DemoPose pose) {
    final f = demo.front ? _Figure.front(pose) : _Figure.side(pose);
    // Keep the anchor point where it is in the start pose
    final key = switch (demo.anchor) {
      DemoAnchor.hip => 'hip',
      DemoAnchor.ankle => 'ankle',
      DemoAnchor.shoulder => 'shoulder',
    };
    final start = demo.front
        ? _Figure.front(demo.rest)
        : _Figure.side(demo.rest);
    return f.shift(start[key] - f[key]);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final rest = _build(demo.rest);
    final top = _build(demo.top);
    final now = _build(demo.rest.lerp(demo.top, _phase(cycle)));

    // Fit both poses and the props in the box
    final all = [...rest.p.values, ...top.p.values];
    var box = Rect.fromPoints(all.first, all.first);
    for (final o in all) {
      box = box.expandToInclude(Rect.fromCircle(center: o, radius: _headR + 2));
    }
    final ground = _groundY(rest);
    if (ground != null) {
      box = box.expandToInclude(Rect.fromLTWH(box.left, ground, 1, 4));
    }
    if (demo.prop == DemoProp.chair) {
      box = box.expandToInclude(_chairRect(rest).inflate(2));
    }
    if (demo.prop == DemoProp.wall) {
      box = box.expandToInclude(Rect.fromLTWH(_wallX(rest) - 6, box.top, 6, 1));
    }
    if (demo.prop == DemoProp.bed) box = box.inflate(8);
    final scale = math.min(
      (size.width - 16) / box.width,
      (size.height - 16) / box.height,
    );
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(scale);
    canvas.translate(-box.center.dx, -box.center.dy);
    final w = 1 / scale; // One screen pixel

    _props(canvas, rest, box, ground, w);
    _path(canvas, rest, top, w);
    _figure(canvas, now, w);
    if (demo.tighten != null) _tighten(canvas, now, w);
    canvas.restore();
  }

  double? _groundY(_Figure f) {
    if (demo.prop == DemoProp.bed) return null;
    if (demo.front) return f['ankle'].dy + 1;
    // Lowest of the hip, ankles and shoulder at rest: what touches the floor
    return [
          f['hip'],
          f['ankle'],
          f['farankle'],
          f['shoulder'],
        ].map((o) => o.dy).reduce(math.max) +
        (demo.anchor == DemoAnchor.ankle || demo.prop == DemoProp.chair
            ? 1
            : 3.5);
  }

  Rect _chairRect(_Figure rest) {
    final hip = rest['hip'];
    return Rect.fromLTRB(hip.dx - 14, hip.dy - 26, hip.dx + 8, hip.dy + 26);
  }

  double _wallX(_Figure rest) => rest['shoulder'].dx - 5;

  void _props(Canvas canvas, _Figure rest, Rect box, double? ground, double w) {
    final prop = Paint()
      ..color = const Color(0xFFB9C4CC)
      ..strokeWidth = 3 * w
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    if (ground != null) {
      canvas.drawLine(
        Offset(box.left - 4, ground),
        Offset(box.right + 4, ground),
        prop,
      );
    }
    switch (demo.prop) {
      case DemoProp.chair:
        final hip = rest['hip'];
        final seat = hip.dy + 3;
        final path = Path()
          ..moveTo(hip.dx - 13, seat - 28) // Back rest
          ..lineTo(hip.dx - 13, ground ?? seat + 24)
          ..moveTo(hip.dx - 13, seat)
          ..lineTo(hip.dx + 9, seat) // Seat
          ..lineTo(hip.dx + 9, ground ?? seat + 24);
        canvas.drawPath(path, prop);
      case DemoProp.wall:
        final x = _wallX(rest);
        canvas.drawLine(
          Offset(x, box.top),
          Offset(x, ground ?? box.bottom),
          prop,
        );
        for (var y = box.top + 4; y < (ground ?? box.bottom); y += 7) {
          canvas.drawLine(
            Offset(x, y),
            Offset(x - 4, y + 4),
            prop..strokeWidth = 1.5 * w,
          );
        }
      case DemoProp.bed:
        canvas.drawRRect(
          RRect.fromRectAndRadius(box.deflate(2), Radius.circular(6)),
          prop..strokeWidth = 2 * w,
        );
      case DemoProp.floor:
        break;
    }
  }

  /// The path of the part that moves most, as a dotted line with an arrow.
  void _path(Canvas canvas, _Figure rest, _Figure top, double w) {
    if (demo.tighten != null) return;
    String? key;
    var far = 0.0;
    for (final k in rest.p.keys) {
      final d = (top[k] - rest[k]).distance;
      if (d > far) {
        far = d;
        key = k;
      }
    }
    if (key == null || far < 4) return;
    final points = [
      for (var i = 0; i <= 24; i++)
        _build(demo.rest.lerp(demo.top, i / 24))[key],
    ];
    final dot = Paint()..color = limb.withValues(alpha: 0.45);
    for (var i = 0; i < points.length - 2; i += 2) {
      canvas.drawCircle(points[i], 1.6 * w, dot);
    }
    // Arrow head at the end
    final end = points.last, before = points[points.length - 3];
    final d = end - before;
    if (d.distance == 0) return;
    final u = d / d.distance;
    final n = Offset(-u.dy, u.dx);
    final head = Path()
      ..moveTo(end.dx + u.dx * 3, end.dy + u.dy * 3)
      ..lineTo(end.dx - u.dx * 4 + n.dx * 4, end.dy - u.dy * 4 + n.dy * 4)
      ..lineTo(end.dx - u.dx * 4 - n.dx * 4, end.dy - u.dy * 4 - n.dy * 4)
      ..close();
    canvas.drawPath(head, Paint()..color = limb.withValues(alpha: 0.7));
  }

  void _figure(Canvas canvas, _Figure f, double w) {
    Paint line(Color c, double width) => Paint()
      ..color = c
      ..strokeWidth = width * w
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final farPaint = line(body.withValues(alpha: 0.35), 7);
    final bodyPaint = line(body, 7.5);
    final moving = line(limb, 8);

    void bone(String a, String b, Paint p) => canvas.drawLine(f[a], f[b], p);

    // Far side first, lighter
    final farHip = f.p.containsKey('farhip') ? 'farhip' : 'hip';
    final farShoulder = f.p.containsKey('farshoulder')
        ? 'farshoulder'
        : 'shoulder';
    bone(farHip, 'farknee', farPaint);
    bone('farknee', 'farankle', farPaint);
    if (!demo.front) bone('farankle', 'fartoe', farPaint);
    bone(farShoulder, 'farelbow', farPaint);
    bone('farelbow', 'farwrist', farPaint);

    // Trunk and head
    if (demo.front) {
      final hips = (f['hip'] + f['farhip']) / 2;
      final shoulders = (f['shoulder'] + f['farshoulder']) / 2;
      bone('farshoulder', 'shoulder', bodyPaint);
      bone('farhip', 'hip', bodyPaint);
      canvas.drawLine(hips, shoulders, bodyPaint);
      canvas.drawLine(shoulders, f['head'], bodyPaint);
    } else {
      bone('hip', 'shoulder', bodyPaint);
      canvas.drawLine(f['shoulder'], f['head'], bodyPaint);
    }
    canvas.drawCircle(f['head'], _headR, Paint()..color = body);
    // A nose, so it is clear which way the figure faces
    final look = demo.front ? null : _dir(_trunkAngle(f) - 90);
    if (look != null) {
      canvas.drawLine(
        f['head'] + look * (_headR - 1),
        f['head'] + look * (_headR + 3.5),
        line(body, 4),
      );
    }

    // Near leg and arm: the one that moves in teal
    final legMoves = _moves('ankle');
    final armMoves = _moves('wrist');
    final trunkMoves = _moves('shoulder') || _moves('hip');
    bone('hip', 'knee', legMoves || trunkMoves ? moving : bodyPaint);
    bone('knee', 'ankle', legMoves ? moving : bodyPaint);
    if (!demo.front) bone('ankle', 'toe', legMoves ? moving : bodyPaint);
    if (trunkMoves && !demo.front) bone('hip', 'shoulder', moving);
    bone('shoulder', 'elbow', armMoves ? moving : bodyPaint);
    bone('elbow', 'wrist', armMoves ? moving : bodyPaint);
  }

  /// Direction of the trunk, hip to shoulder, in the angles of [_dir].
  static double _trunkAngle(_Figure f) {
    final d = f['shoulder'] - f['hip'];
    return math.atan2(d.dx, d.dy) * 180 / math.pi;
  }

  bool _moves(String key) {
    final a = _build(demo.rest), b = _build(demo.top);
    if (!a.p.containsKey(key)) return false;
    return (a[key] - b[key]).distance > 6;
  }

  /// A ring growing and fading at the spot to tighten, during the hold.
  void _tighten(Canvas canvas, _Figure f, double w) {
    final at = switch (demo.tighten!) {
      DemoSpot.thigh => Offset.lerp(f['hip'], f['knee'], 0.55)!,
      DemoSpot.lowerBack => Offset.lerp(f['hip'], f['shoulder'], 0.2)!,
    };
    final p = _phase(cycle);
    canvas.drawCircle(
      at,
      6 + 4 * p,
      Paint()..color = limb.withValues(alpha: 0.25 + 0.35 * p),
    );
    canvas.drawCircle(
      at,
      6 + 9 * p,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2 * w
        ..color = limb.withValues(alpha: 0.6 * p),
    );
  }

  @override
  bool shouldRepaint(_DemoPainter old) =>
      old.cycle != cycle || old.demo != demo;
}
