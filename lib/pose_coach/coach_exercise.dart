import 'dart:math' as math;

import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

import '/core/localization/gujarati_patient.dart';

/// Which side of the body is exercised.
enum BodySide { left, right }

/// Where the phone looks at the patient from.
enum CameraView { front, side }

/// Body position the exercise starts from.
enum StartPosition {
  standing,
  sitting,
  lying,

  /// Sitting or lying both do (the coach only checks the limb).
  any,
}

/// Where the target line on the screen points from the moving joint.
enum TargetDirection {
  /// Upwards on the screen (a leg lifted while lying).
  up,

  /// Away from the body (an arm lifted to the side).
  outward,

  /// Nearest the limb as it is now (a leg straightening).
  nearest,

  /// In front of the body, the way the face looks (arm lifted forward).
  forward,

  /// Behind the body (arm taken back).
  backward,

  /// No target line (a hold, or a movement of the whole trunk).
  none,
}

/// Which way from the body a limb must move for the angle to count.
enum Facing {
  any,

  /// In front: the side the face looks to.
  front,

  /// Behind.
  back,
}

typedef _T = PoseLandmarkType;
typedef Points = Map<PoseLandmarkType, PoseLandmark>;

/// Three body points; the angle is measured at the middle one.
///
/// With [facing], the angle counts only on that side of the body: an arm
/// lifted forward reads as a negative angle for "take the arm back", so a
/// wrong movement is never counted. Front is where the face looks, from the
/// ear to the nose.
class Joint {
  final PoseLandmarkType a;
  final PoseLandmarkType b;
  final PoseLandmarkType c;
  final Facing facing;

  /// The ear on the measured side, for [facing].
  final PoseLandmarkType? ear;

  const Joint(this.a, this.b, this.c, {this.facing = Facing.any, this.ear});

  List<PoseLandmarkType> get points => [a, b, c];

  /// Points that must be seen to measure it.
  List<PoseLandmarkType> get needs => [
    a,
    b,
    c,
    if (facing != Facing.any) ...[_T.nose, ?ear],
  ];

  double? angle(Points p) {
    final pa = p[a], pb = p[b], pc = p[c];
    if (pa == null || pb == null || pc == null) return null;
    final raw = angleAt(pa, pb, pc);
    if (facing == Facing.any) return raw;
    final ahead = forwardOf(p, ear);
    if (ahead == null) return null;
    final dot = (pc.x - pb.x) * ahead.$1 + (pc.y - pb.y) * ahead.$2;
    final inFront = dot > 0;
    // Lifted high, an arm in front may pass just behind the shoulder line
    // (overhead): that is still the forward lift, not a wrong movement
    if (facing == Facing.front && raw > 90) return raw;
    return (facing == Facing.front) == inFront ? raw : -raw;
  }

  /// The way the face looks, from the ear to the nose.
  static (double, double)? forwardOf(Points p, PoseLandmarkType? ear) {
    final nose = p[_T.nose];
    final e = ear == null ? null : p[ear];
    if (nose == null || e == null) return null;
    return (nose.x - e.x, nose.y - e.y);
  }
}

/// A form check, e.g. "keep the knee straight". Spoken and shown when it
/// fails for a moment; a rep with a failed check is not "good form".
class FormRule {
  /// Text key of the correction, said like a physio would say it.
  final String cue;

  /// Joints drawn red while the rule fails.
  final Joint Function(BodySide side) joint;

  /// True when the form is fine, false when not, null when it can't tell.
  final bool? Function(Points points, BodySide side) check;

  /// Checked only near the top of the movement, or during all of it.
  final bool onlyAtTop;

  const FormRule({
    required this.cue,
    required this.joint,
    required this.check,
    this.onlyAtTop = false,
  });

  /// The angle of [joint] must stay at or above [min].
  factory FormRule.atLeast(
    String cue,
    Joint Function(BodySide side) joint,
    double min, {
    bool onlyAtTop = false,
  }) => FormRule(
    cue: cue,
    joint: joint,
    onlyAtTop: onlyAtTop,
    check: (p, s) {
      final a = joint(s).angle(p);
      return a == null ? null : a >= min;
    },
  );

  /// The angle of [joint] must stay at or below [max].
  factory FormRule.atMost(
    String cue,
    Joint Function(BodySide side) joint,
    double max, {
    bool onlyAtTop = false,
  }) => FormRule(
    cue: cue,
    joint: joint,
    onlyAtTop: onlyAtTop,
    check: (p, s) {
      final a = joint(s).angle(p);
      return a == null ? null : a <= max;
    },
  );
}

/// One exercise the camera can coach: how to measure it, count it and
/// correct it, and what to say. Angles are in degrees.
class CoachExercise {
  final String id;

  /// English name; translated with `.tr` like the rest of the app.
  final String name;

  /// Names of assigned exercises this one coaches (lower case).
  final List<String> matches;

  final CameraView view;
  final StartPosition position;

  /// How to place the phone and stand or lie, in order.
  final List<String> setup;

  /// Said once before the first set: how to do one rep.
  final String brief;

  /// Said to start a rep, and again when the patient waits.
  final String upCue;

  /// Said at the top of the first reps of a set.
  final String downCue;

  /// The angle that makes a rep.
  final Joint Function(BodySide side) repJoint;

  /// Angle at rest and at the top of a full rep. [top] may be smaller than
  /// [rest] (the angle closes as the patient moves).
  final double rest;
  final double top;

  /// Shortest time for the way up and the way down, in seconds.
  final double minUpSeconds;
  final double minDownSeconds;

  /// Shown range of motion from the rep angle, e.g. leg lift = 180 - hip.
  final double Function(double angle) rom;
  final String romLabel;

  final List<FormRule> rules;

  /// Said when a rep stops short of the top.
  final String shortCue;

  /// Said when the way down is too quick.
  final String fastDownCue;

  final TargetDirection target;

  /// Coached by time, not movement: for muscle tightening the camera cannot
  /// see (quadriceps sets, pelvic tilt). Checks the position, says when to
  /// tighten, counts the hold and says when to relax.
  final bool timed;

  /// Said when the start position is wrong; a default by [position].
  final String? positionCue;

  /// Bones of the moving limb, drawn in teal.
  final List<(PoseLandmarkType, PoseLandmarkType)> Function(BodySide side) limb;

  const CoachExercise({
    this.timed = false,
    this.positionCue,
    required this.limb,
    required this.id,
    required this.name,
    required this.matches,
    required this.view,
    required this.position,
    required this.setup,
    required this.brief,
    required this.upCue,
    required this.downCue,
    required this.repJoint,
    required this.rest,
    required this.top,
    this.minUpSeconds = 1,
    this.minDownSeconds = 1,
    required this.rom,
    required this.romLabel,
    this.rules = const [],
    required this.shortCue,
    required this.fastDownCue,
    required this.target,
  });

  /// An arm exercise (else a leg or trunk one).
  bool get isArm =>
      repJoint(BodySide.right).points.contains(PoseLandmarkType.rightElbow);

  /// Both legs work together: the side only says which faces the phone.
  bool get bothSides => const {
    'wall_squat',
    'glute_bridge',
    'pelvic_tilt',
    'sit_to_stand',
  }.contains(id);

  /// Body points that must be seen for this side.
  Set<PoseLandmarkType> requiredPoints(BodySide side) => {
    ...repJoint(side).needs,
    for (final r in rules) ...r.joint(side).needs,
  };

  /// 0 at rest, 1 at the top of a full rep (can go past either end).
  double progress(double angle) => (angle - rest) / (top - rest);

  /// The coachable exercise for an assigned exercise name, if any: the
  /// library name, a known other name, or the same name in Gujarati.
  /// The longest match wins, so "Lying shoulder flexion" is not taken for
  /// "Shoulder flexion".
  static CoachExercise? forName(String name) {
    final n = name.toLowerCase().trim();
    CoachExercise? best;
    var bestLength = 0;
    for (final e in all) {
      final names = [
        e.name.toLowerCase(),
        ...e.matches,
        ?gujaratiPatient[e.name],
      ];
      for (final m in names) {
        if (m.length > bestLength && n.contains(m)) {
          best = e;
          bestLength = m.length;
        }
      }
    }
    return best;
  }

  static final List<CoachExercise> all = [
    // Legs
    quadricepsSets,
    straightLegRaise,
    heelSlides,
    hamstringStretch,
    wallSquat,
    gluteBridge,
    pelvicTilt,
    sitToStand,
    // Arms
    shoulderFlexion,
    shoulderAbduction,
    shoulderExtension,
    lyingShoulderFlexion,
    lyingShoulderAbduction,
  ];

  static PoseLandmarkType pick(
    BodySide s,
    PoseLandmarkType left,
    PoseLandmarkType right,
  ) => s == BodySide.left ? left : right;

  static List<(PoseLandmarkType, PoseLandmarkType)> _arm(BodySide s) => [
    (
      pick(s, _T.leftShoulder, _T.rightShoulder),
      pick(s, _T.leftElbow, _T.rightElbow),
    ),
    (
      pick(s, _T.leftElbow, _T.rightElbow),
      pick(s, _T.leftWrist, _T.rightWrist),
    ),
  ];

  static List<(PoseLandmarkType, PoseLandmarkType)> _leg(BodySide s) => [
    (pick(s, _T.leftHip, _T.rightHip), pick(s, _T.leftKnee, _T.rightKnee)),
    (pick(s, _T.leftKnee, _T.rightKnee), pick(s, _T.leftAnkle, _T.rightAnkle)),
  ];

  static Joint _hip(BodySide s) => Joint(
    pick(s, _T.leftShoulder, _T.rightShoulder),
    pick(s, _T.leftHip, _T.rightHip),
    pick(s, _T.leftAnkle, _T.rightAnkle),
  );

  static Joint _trunkThigh(BodySide s) => Joint(
    pick(s, _T.leftShoulder, _T.rightShoulder),
    pick(s, _T.leftHip, _T.rightHip),
    pick(s, _T.leftKnee, _T.rightKnee),
  );

  static Joint _knee(BodySide s) => Joint(
    pick(s, _T.leftHip, _T.rightHip),
    pick(s, _T.leftKnee, _T.rightKnee),
    pick(s, _T.leftAnkle, _T.rightAnkle),
  );

  static Joint _shoulder(BodySide s) => Joint(
    pick(s, _T.leftHip, _T.rightHip),
    pick(s, _T.leftShoulder, _T.rightShoulder),
    pick(s, _T.leftElbow, _T.rightElbow),
  );

  static Joint _elbow(BodySide s) => Joint(
    pick(s, _T.leftShoulder, _T.rightShoulder),
    pick(s, _T.leftElbow, _T.rightElbow),
    pick(s, _T.leftWrist, _T.rightWrist),
  );

  static List<(PoseLandmarkType, PoseLandmarkType)> _trunkAndThigh(
    BodySide s,
  ) => [
    (
      pick(s, _T.leftShoulder, _T.rightShoulder),
      pick(s, _T.leftHip, _T.rightHip),
    ),
    (pick(s, _T.leftHip, _T.rightHip), pick(s, _T.leftKnee, _T.rightKnee)),
  ];

  static List<(PoseLandmarkType, PoseLandmarkType)> _trunkAndLeg(BodySide s) =>
      [..._trunkAndThigh(s), _leg(s).last];

  /// Arm angle at the shoulder, counted only in front of the body.
  static Joint _shoulderFront(BodySide s) => Joint(
    pick(s, _T.leftHip, _T.rightHip),
    pick(s, _T.leftShoulder, _T.rightShoulder),
    pick(s, _T.leftElbow, _T.rightElbow),
    facing: Facing.front,
    ear: pick(s, _T.leftEar, _T.rightEar),
  );

  /// Arm angle at the shoulder, counted only behind the body.
  static Joint _shoulderBack(BodySide s) => Joint(
    pick(s, _T.leftHip, _T.rightHip),
    pick(s, _T.leftShoulder, _T.rightShoulder),
    pick(s, _T.leftElbow, _T.rightElbow),
    facing: Facing.back,
    ear: pick(s, _T.leftEar, _T.rightEar),
  );

  /// Lean of the trunk from upright, in degrees, from the near side only
  /// (side view: the far shoulder is often hidden).
  static double? trunkLean(Points p, BodySide s) {
    final rise = trunkRise(p, s);
    return rise == null ? null : 90 - rise;
  }

  static FormRule _flatOnFloor() => FormRule(
    cue: 'Keep your head and back on the floor',
    joint: _trunkThigh,
    check: (p, s) {
      final rise = trunkRise(p, s);
      return rise == null ? null : rise <= 25;
    },
  );

  static FormRule _upright(String cue, double maxLean) => FormRule(
    cue: cue,
    joint: _trunkThigh,
    check: (p, s) {
      final lean = trunkLean(p, s);
      return lean == null ? null : lean <= maxLean;
    },
  );

  /// Trunk drawn from the far shoulder through both hips.
  static Joint _trunk(BodySide s) => Joint(
    pick(s, _T.leftShoulder, _T.rightShoulder),
    pick(s, _T.leftHip, _T.rightHip),
    pick(s, _T.rightHip, _T.leftHip),
  );

  /// Tilt of the trunk from upright, in degrees (front view).
  static double? trunkTilt(Points p) {
    final ls = p[_T.leftShoulder], rs = p[_T.rightShoulder];
    final lh = p[_T.leftHip], rh = p[_T.rightHip];
    if (ls == null || rs == null || lh == null || rh == null) return null;
    final dx = (ls.x + rs.x - lh.x - rh.x) / 2;
    final dy = (ls.y + rs.y - lh.y - rh.y) / 2;
    return math.atan2(dx.abs(), dy.abs()) * 180 / math.pi;
  }

  /// Rise of the trunk from flat, in degrees (side view, lying).
  static double? trunkRise(Points p, BodySide s) {
    final sh = p[pick(s, _T.leftShoulder, _T.rightShoulder)];
    final hip = p[pick(s, _T.leftHip, _T.rightHip)];
    if (sh == null || hip == null) return null;
    final dx = (sh.x - hip.x).abs(), dy = (sh.y - hip.y).abs();
    return math.atan2(dy, dx) * 180 / math.pi;
  }

  /// Lying on the back, lift the straight leg. Phone on the floor at the side.
  static final straightLegRaise = CoachExercise(
    id: 'straight_leg_raise',
    name: 'Straight leg raise',
    matches: ['straight leg raise', 'slr'],
    view: CameraView.side,
    position: StartPosition.lying,
    setup: [
      'Put the phone on the floor, about 2 metres away, standing up.',
      'Lie on your back with the exercising leg nearest to the phone.',
      'Your head, hips and feet must be on the screen.',
    ],
    brief:
        'Tighten your thigh, keep the knee straight and lift the leg slowly. Then lower it slowly.',
    upCue: 'Tighten the thigh and lift the straight leg',
    downCue: 'Good. Now lower the leg slowly',
    // Trunk-to-leg angle: about 180 lying flat, smaller as the leg lifts
    repJoint: _hip,
    rest: 172,
    top: 145,
    minUpSeconds: 1.2,
    minDownSeconds: 1.2,
    rom: (angle) => 180 - angle,
    romLabel: 'Leg lift',
    rules: [
      FormRule.atLeast('Keep your knee straight', _knee, 155),
      FormRule(
        cue: 'Keep your head and back on the floor',
        joint: _trunkThigh,
        check: (p, s) {
          final rise = trunkRise(p, s);
          return rise == null ? null : rise <= 25;
        },
      ),
      FormRule.atLeast(
        'That is high enough. Do not lift higher',
        _hip,
        110,
        onlyAtTop: true,
      ),
    ],
    shortCue: 'Lift a little higher',
    fastDownCue: 'Do not drop the leg. Lower it slowly',
    target: TargetDirection.up,
    limb: _leg,
  );

  /// Stand up from a chair and sit back down. Phone at the side.
  static final sitToStand = CoachExercise(
    id: 'sit_to_stand',
    name: 'Sit to stand',
    matches: ['sit to stand', 'sit-to-stand'],
    view: CameraView.side,
    position: StartPosition.sitting,
    setup: [
      'Put the phone about 2 metres away at the side of a chair, standing up.',
      'Sit on the chair with your side to the phone.',
      'Your head and feet must be on the screen, also when you stand.',
    ],
    brief:
        'Lean forward a little and stand up fully using your legs. Then sit down slowly.',
    upCue: 'Lean forward and stand up',
    downCue: 'Good. Now sit down slowly',
    // Knee angle: about 90 sitting, about 175 standing
    repJoint: _knee,
    rest: 100,
    top: 160,
    minUpSeconds: 0.8,
    minDownSeconds: 1.2,
    rom: (angle) => angle,
    romLabel: 'Knee straightening',
    rules: [
      FormRule.atLeast('Stand up tall', _trunkThigh, 145, onlyAtTop: true),
    ],
    shortCue: 'Stand up fully',
    fastDownCue: 'Do not drop into the chair. Sit down slowly',
    target: TargetDirection.nearest,
    limb: _leg,
  );

  /// Lift the straight arm out to the side. Phone in front.
  static final shoulderAbduction = CoachExercise(
    id: 'shoulder_abduction',
    name: 'Shoulder abduction',
    matches: ['shoulder abduction', 'arm raise to side', 'side arm raise'],
    view: CameraView.front,
    position: StartPosition.standing,
    setup: [
      'Put the phone about 2 metres in front of you, standing up.',
      'Stand or sit facing the phone, arms by your side.',
      'Your head and hips must be on the screen.',
    ],
    brief:
        'Keep the elbow straight and lift the arm out to the side up to shoulder height. Then bring it down slowly.',
    upCue: 'Lift your arm out to the side',
    downCue: 'Good. Now bring the arm down slowly',
    // Arm-to-trunk angle at the shoulder: about 15 down, 90 at shoulder level
    repJoint: _shoulder,
    rest: 25,
    top: 85,
    minUpSeconds: 1,
    minDownSeconds: 1,
    rom: (angle) => angle,
    romLabel: 'Arm lift',
    rules: [
      FormRule.atLeast('Keep your elbow straight', _elbow, 145),
      FormRule(
        cue: 'Keep your body straight, do not lean',
        joint: _trunk,
        check: (p, s) {
          final tilt = trunkTilt(p);
          return tilt == null ? null : tilt <= 12;
        },
      ),
      FormRule.atMost(
        'Only up to shoulder height',
        _shoulder,
        120,
        onlyAtTop: true,
      ),
    ],
    shortCue: 'Lift your arm a little higher',
    fastDownCue: 'Do not drop the arm. Bring it down slowly',
    target: TargetDirection.outward,
    limb: _arm,
  );

  // --- Legs ---

  /// Tighten the thigh with the leg straight. The camera cannot see a
  /// muscle tighten: it checks the knee stays straight and times the holds.
  static final quadricepsSets = CoachExercise(
    id: 'quadriceps_sets',
    name: 'Quadriceps sets',
    matches: ['quadriceps set', 'quad set', 'static quad'],
    view: CameraView.side,
    position: StartPosition.any,
    timed: true,
    setup: [
      'Put the phone about 2 metres away at your side, standing up or on its side.',
      'Sit or lie with the exercising leg straight, nearest to the phone.',
      'Your hips, knee and foot must be on the screen.',
    ],
    brief:
        'Tighten the thigh muscle and press the back of the knee down. Hold, then relax fully.',
    upCue: 'Tighten the thigh and press the knee down',
    downCue: 'Relax',
    repJoint: _knee,
    rest: 170,
    top: 180,
    rom: (angle) => angle,
    romLabel: 'Knee straightening',
    rules: [FormRule.atLeast('Keep your knee straight', _knee, 160)],
    shortCue: 'Tighten the thigh and press the knee down',
    fastDownCue: 'Relax',
    target: TargetDirection.none,
    limb: _leg,
  );

  /// Lying on the back, slide the heel towards the hip and back.
  static final heelSlides = CoachExercise(
    id: 'heel_slides',
    name: 'Heel slides',
    matches: ['heel slide'],
    view: CameraView.side,
    position: StartPosition.lying,
    setup: [
      'Put the phone on the floor, about 2 metres away, standing up or on its side.',
      'Lie on your back with the exercising leg nearest to the phone.',
      'Your head, hips and feet must be on the screen.',
    ],
    brief:
        'Slide your heel towards your hip, bending the knee as far as is comfortable. Then slide it back slowly.',
    upCue: 'Slide the heel towards your hip',
    downCue: 'Good. Now slide the leg back slowly',
    // Knee angle: about 175 straight, smaller as the heel comes in
    repJoint: _knee,
    rest: 165,
    top: 100,
    minUpSeconds: 1.2,
    minDownSeconds: 1.2,
    rom: (angle) => 180 - angle,
    romLabel: 'Knee bend',
    rules: [_flatOnFloor()],
    shortCue: 'Bend the knee a little more',
    fastDownCue: 'Slowly. Slide the leg back slowly',
    target: TargetDirection.nearest,
    limb: _leg,
  );

  /// Sitting with the leg straight, lean forward from the hips and hold.
  static final hamstringStretch = CoachExercise(
    id: 'hamstring_stretch',
    name: 'Hamstring stretch',
    matches: ['hamstring stretch'],
    view: CameraView.side,
    position: StartPosition.sitting,
    positionCue: 'Sit with your leg straight in front of you',
    setup: [
      'Put the phone about 2 metres away at your side, standing up.',
      'Sit with the exercising leg straight in front of you, your side to the phone.',
      'Your head, hips and feet must be on the screen.',
    ],
    brief:
        'Keep the knee straight and lean forward from the hips until you feel a gentle stretch. Hold without bouncing.',
    upCue: 'Lean forward from the hips',
    downCue: 'Good. Now sit up slowly',
    // Trunk-to-thigh angle: about 95 sitting tall, smaller leaning forward
    repJoint: _trunkThigh,
    rest: 95,
    top: 75,
    minUpSeconds: 1.5,
    minDownSeconds: 1,
    rom: (angle) => math.max(0, 95 - angle),
    romLabel: 'Forward lean',
    rules: [FormRule.atLeast('Keep your knee straight', _knee, 160)],
    shortCue: 'Lean a little more, only until you feel a gentle stretch',
    fastDownCue: 'Slowly. Sit up slowly',
    target: TargetDirection.none,
    limb: _trunkAndLeg,
  );

  /// Back against a wall, slide down a short way, hold, slide back up.
  static final wallSquat = CoachExercise(
    id: 'wall_squat',
    name: 'Wall squat',
    matches: ['wall squat', 'wall sit'],
    view: CameraView.side,
    position: StartPosition.standing,
    positionCue: 'Stand with your back against the wall',
    setup: [
      'Put the phone about 2 metres away at your side, standing up.',
      'Stand with your back against a wall, your side to the phone.',
      'Your head and feet must be on the screen.',
    ],
    brief:
        'Keep your back on the wall and slide down a short way, knees over the feet. Hold, then slide back up.',
    upCue: 'Slide down the wall',
    downCue: 'Good. Now slide back up slowly',
    // Knee angle: about 175 standing, about 130 a short way down
    repJoint: _knee,
    rest: 165,
    top: 130,
    minUpSeconds: 1.2,
    minDownSeconds: 1.2,
    rom: (angle) => 180 - angle,
    romLabel: 'Knee bend',
    rules: [
      _upright('Keep your back against the wall', 25),
      FormRule.atLeast(
        'That is low enough. Do not go lower',
        _knee,
        85,
        onlyAtTop: true,
      ),
    ],
    shortCue: 'Go a little lower',
    fastDownCue: 'Slowly. Slide back up slowly',
    target: TargetDirection.nearest,
    limb: _leg,
  );

  /// Lying with knees bent, lift the hips until shoulders, hips and knees
  /// are in a line.
  static final gluteBridge = CoachExercise(
    id: 'glute_bridge',
    name: 'Glute bridge',
    matches: ['glute bridge', 'bridge', 'bridging'],
    view: CameraView.side,
    position: StartPosition.lying,
    positionCue: 'Lie on your back with both knees bent',
    setup: [
      'Put the phone on the floor, about 2 metres away, standing up or on its side.',
      'Lie on your back with both knees bent, your side to the phone.',
      'Your head, hips and feet must be on the screen.',
    ],
    brief:
        'Tighten your buttocks and lift your hips until your body is straight from the shoulders to the knees. Hold, then lower slowly.',
    upCue: 'Tighten the buttocks and lift the hips',
    downCue: 'Good. Now lower the hips slowly',
    // Shoulder-hip-knee: about 135 hips down, about 170 lifted
    repJoint: _trunkThigh,
    rest: 140,
    top: 165,
    minUpSeconds: 1,
    minDownSeconds: 1.2,
    rom: (angle) => angle,
    romLabel: 'Hip straightening',
    rules: [
      FormRule.atMost(
        'Keep your knees bent, feet flat on the floor',
        _knee,
        125,
      ),
    ],
    shortCue: 'Lift the hips a little higher',
    fastDownCue: 'Do not drop. Lower the hips slowly',
    target: TargetDirection.none,
    limb: _trunkAndThigh,
  );

  /// Lying with knees bent, flatten the lower back. Too small a movement
  /// for the camera: it checks the position and times the holds.
  static final pelvicTilt = CoachExercise(
    id: 'pelvic_tilt',
    name: 'Pelvic tilt',
    matches: ['pelvic tilt'],
    view: CameraView.side,
    position: StartPosition.lying,
    positionCue: 'Lie on your back with both knees bent',
    timed: true,
    setup: [
      'Put the phone on the floor, about 2 metres away, standing up or on its side.',
      'Lie on your back with both knees bent, your side to the phone.',
      'Your head, hips and feet must be on the screen.',
    ],
    brief:
        'Tighten your stomach and press your lower back flat to the floor. Hold, then relax.',
    upCue: 'Tighten the stomach and press the back down',
    downCue: 'Relax',
    repJoint: _knee,
    rest: 90,
    top: 60,
    rom: (angle) => angle,
    romLabel: 'Knee angle',
    rules: [
      FormRule.atMost(
        'Keep your knees bent, feet flat on the floor',
        _knee,
        125,
      ),
      _flatOnFloor(),
    ],
    shortCue: 'Tighten the stomach and press the back down',
    fastDownCue: 'Relax',
    target: TargetDirection.none,
    limb: _leg,
  );

  // --- Arms ---

  /// Standing, lift the straight arm forward and up. Phone at the side.
  static final shoulderFlexion = CoachExercise(
    id: 'shoulder_flexion',
    name: 'Shoulder flexion',
    matches: ['shoulder flexion', 'forward arm raise', 'arm raise forward'],
    view: CameraView.side,
    position: StartPosition.standing,
    setup: [
      'Put the phone about 2 metres away at your side, standing up.',
      'Stand with your side to the phone, arms by your side.',
      'Your head and hips must be on the screen.',
    ],
    brief:
        'Keep the elbow straight and lift the arm forward and up, as high as is comfortable. Then bring it down slowly.',
    upCue: 'Lift your arm forward and up',
    downCue: 'Good. Now bring the arm down slowly',
    // Arm-to-trunk angle in front of the body: about 15 down, 140 up high
    repJoint: _shoulderFront,
    rest: 25,
    top: 140,
    minUpSeconds: 1.2,
    minDownSeconds: 1.2,
    rom: (angle) => math.max(0, angle),
    romLabel: 'Arm lift',
    rules: [
      FormRule.atLeast('Keep your elbow straight', _elbow, 145),
      _upright('Keep your body straight, do not lean back', 15),
    ],
    shortCue: 'Lift your arm a little higher',
    fastDownCue: 'Do not drop the arm. Bring it down slowly',
    target: TargetDirection.forward,
    limb: _arm,
  );

  /// Standing, take the straight arm back. Phone at the side.
  static final shoulderExtension = CoachExercise(
    id: 'shoulder_extension',
    name: 'Shoulder extension',
    matches: ['shoulder extension', 'arm backward', 'arm back'],
    view: CameraView.side,
    position: StartPosition.standing,
    setup: [
      'Put the phone about 2 metres away at your side, standing up.',
      'Stand with your side to the phone, arms by your side.',
      'Your head and hips must be on the screen.',
    ],
    brief:
        'Keep the elbow straight and take the arm straight back, as far as is comfortable. Then bring it back slowly.',
    upCue: 'Take your arm straight back',
    downCue: 'Good. Now bring the arm back to your side slowly',
    // Arm-to-trunk angle behind the body: about 10 down, 40 back
    repJoint: _shoulderBack,
    rest: 10,
    top: 40,
    minUpSeconds: 0.8,
    minDownSeconds: 0.8,
    rom: (angle) => math.max(0, angle),
    romLabel: 'Arm back',
    rules: [
      FormRule.atLeast('Keep your elbow straight', _elbow, 145),
      _upright('Keep your body straight, do not lean forward', 15),
    ],
    shortCue: 'Take it a little further back',
    fastDownCue: 'Do not swing the arm. Bring it back slowly',
    target: TargetDirection.backward,
    limb: _arm,
  );

  /// Lying on the back, lift the straight arm up and over towards the head.
  static final lyingShoulderFlexion = CoachExercise(
    id: 'lying_shoulder_flexion',
    name: 'Lying shoulder flexion',
    matches: [
      'lying shoulder flexion',
      'supine shoulder flexion',
      'lying arm raise',
    ],
    view: CameraView.side,
    position: StartPosition.lying,
    setup: [
      'Put the phone on the floor, about 2 metres away, standing up or on its side.',
      'Lie on your back with the exercising arm nearest to the phone.',
      'Your head, hips and arm must be on the screen.',
    ],
    brief:
        'Keep the elbow straight and lift the arm up and over towards your head, as far as is comfortable. Then bring it back slowly.',
    upCue: 'Lift your arm up and over your head',
    downCue: 'Good. Now bring the arm back down slowly',
    repJoint: _shoulder,
    rest: 25,
    top: 140,
    minUpSeconds: 1.2,
    minDownSeconds: 1.2,
    rom: (angle) => angle,
    romLabel: 'Arm lift',
    rules: [
      FormRule.atLeast('Keep your elbow straight', _elbow, 145),
      _flatOnFloor(),
    ],
    shortCue: 'Lift your arm a little higher',
    fastDownCue: 'Do not drop the arm. Bring it down slowly',
    target: TargetDirection.up,
    limb: _arm,
  );

  /// Lying on the back, move the straight arm out to the side along the
  /// bed. Seen from above: someone holds the phone.
  static final lyingShoulderAbduction = CoachExercise(
    id: 'lying_shoulder_abduction',
    name: 'Lying shoulder abduction',
    matches: ['lying shoulder abduction', 'supine shoulder abduction'],
    view: CameraView.front,
    position: StartPosition.any,
    positionCue: 'Lie on your back with your arms by your side',
    setup: [
      'Ask someone to hold the phone above you, looking down, about 1.5 metres away.',
      'Lie on your back with your arms by your side.',
      'Your head, both shoulders and hips must be on the screen.',
    ],
    brief:
        'Keep the elbow straight and move the arm out to the side along the bed, as far as is comfortable. Then bring it back slowly.',
    upCue: 'Move your arm out to the side',
    downCue: 'Good. Now bring the arm back slowly',
    repJoint: _shoulder,
    rest: 20,
    top: 90,
    minUpSeconds: 1,
    minDownSeconds: 1,
    rom: (angle) => angle,
    romLabel: 'Arm lift',
    rules: [FormRule.atLeast('Keep your elbow straight', _elbow, 145)],
    shortCue: 'Move your arm a little further',
    fastDownCue: 'Do not drop the arm. Bring it down slowly',
    target: TargetDirection.outward,
    limb: _arm,
  );
}

/// Angle at [b] between [a] and [c], 0–180 degrees, in the image plane.
double angleAt(PoseLandmark a, PoseLandmark b, PoseLandmark c) {
  final v1x = a.x - b.x, v1y = a.y - b.y;
  final v2x = c.x - b.x, v2y = c.y - b.y;
  final dot = v1x * v2x + v1y * v2y;
  final len =
      math.sqrt(v1x * v1x + v1y * v1y) * math.sqrt(v2x * v2x + v2y * v2y);
  if (len == 0) return 0;
  return math.acos((dot / len).clamp(-1.0, 1.0)) * 180 / math.pi;
}
