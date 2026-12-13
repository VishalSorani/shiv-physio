import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:shiv_physio_app/core/localization/app_language.dart';
import 'package:shiv_physio_app/data/models/exercise.dart';
import 'package:shiv_physio_app/pose_coach/coach_exercise.dart';
import 'package:shiv_physio_app/pose_coach/rep_engine.dart';
import 'package:shiv_physio_app/pose_coach/upright.dart';

typedef T = PoseLandmarkType;

PoseLandmark _p(T t, double x, double y) =>
    PoseLandmark(type: t, x: x, y: y, z: 0, likelihood: 0.95);

/// Right side, lying on the back (trunk flat). [lift] is the leg angle from
/// the floor; [kneeBend] bends the knee of the lifted leg.
Pose lying(double lift, {double kneeBend = 0}) {
  const shoulder = (100.0, 300.0), hip = (300.0, 300.0);
  final a = lift * math.pi / 180;
  final knee = (hip.$1 + 150 * math.cos(a), hip.$2 - 150 * math.sin(a));
  final b = (lift + kneeBend) * math.pi / 180;
  final ankle = (knee.$1 + 150 * math.cos(b), knee.$2 - 150 * math.sin(b));
  return Pose(
    landmarks: {
      T.rightShoulder: _p(T.rightShoulder, shoulder.$1, shoulder.$2),
      T.rightHip: _p(T.rightHip, hip.$1, hip.$2),
      T.rightKnee: _p(T.rightKnee, knee.$1, knee.$2),
      T.rightAnkle: _p(T.rightAnkle, ankle.$1, ankle.$2),
    },
  );
}

/// Standing, facing the phone ([width] apart at the shoulders), right arm
/// [lift] degrees out from the side.
Pose standing(double lift, {double width = 160}) {
  final a = lift * math.pi / 180;
  const sy = 200.0, hy = 420.0;
  final rs = (300 + width / 2, sy);
  final elbow = (rs.$1 + 120 * math.sin(a), sy + 120 * math.cos(a));
  final wrist = (rs.$1 + 240 * math.sin(a), sy + 240 * math.cos(a));
  return Pose(
    landmarks: {
      T.leftShoulder: _p(T.leftShoulder, 300 - width / 2, sy),
      T.rightShoulder: _p(T.rightShoulder, rs.$1, rs.$2),
      T.leftHip: _p(T.leftHip, 300 - width / 3, hy),
      T.rightHip: _p(T.rightHip, 300 + width / 3, hy),
      T.rightElbow: _p(T.rightElbow, elbow.$1, elbow.$2),
      T.rightWrist: _p(T.rightWrist, wrist.$1, wrist.$2),
    },
  );
}

/// Standing side-on, facing +x (nose ahead of the ear), right arm at
/// [lift] degrees: positive forward, negative back.
Pose sideOn(double lift) {
  final a = lift * math.pi / 180;
  const shoulder = (300.0, 200.0), hip = (300.0, 420.0);
  final elbow = (
    shoulder.$1 + 120 * math.sin(a),
    shoulder.$2 + 120 * math.cos(a),
  );
  final wrist = (
    shoulder.$1 + 240 * math.sin(a),
    shoulder.$2 + 240 * math.cos(a),
  );
  return Pose(
    landmarks: {
      T.nose: _p(T.nose, 330, 120),
      T.rightEar: _p(T.rightEar, 300, 115),
      T.rightShoulder: _p(T.rightShoulder, shoulder.$1, shoulder.$2),
      T.rightHip: _p(T.rightHip, hip.$1, hip.$2),
      T.rightElbow: _p(T.rightElbow, elbow.$1, elbow.$2),
      T.rightWrist: _p(T.rightWrist, wrist.$1, wrist.$2),
      T.rightKnee: _p(T.rightKnee, 300, 600),
      T.rightAnkle: _p(T.rightAnkle, 300, 780),
    },
  );
}

void main() {
  late DateTime t;
  late RepEngine engine;
  late List<String> said;

  void feed(Pose? pose, {int frames = 1, int ms = 100}) {
    for (var i = 0; i < frames; i++) {
      t = t.add(Duration(milliseconds: ms));
      said.addAll(engine.update(pose, t).map((c) => c.key));
    }
  }

  /// Ready, countdown (longer the first time, to hear how), active.
  void begin({bool first = true}) {
    feed(lying(0), frames: 15);
    expect(engine.phase, CoachPhase.countdown);
    feed(lying(0), frames: first ? 72 : 32);
    expect(engine.phase, CoachPhase.active);
  }

  /// Lift to [top] degrees, [step] degrees every 100 ms, stay [holdMs],
  /// lower again.
  void rep(double top, {int holdMs = 0, double kneeBend = 0, double step = 2}) {
    for (var a = 0.0; a <= top; a += step) {
      feed(lying(a, kneeBend: kneeBend));
    }
    feed(lying(top, kneeBend: kneeBend), frames: (holdMs / 100).ceil() + 3);
    for (var a = top; a >= 0; a -= step) {
      feed(lying(a));
    }
    feed(lying(0), frames: 3);
  }

  setUp(() {
    t = DateTime(2026, 12, 13, 10);
    said = [];
    engine = RepEngine(
      exercise: CoachExercise.straightLegRaise,
      side: BodySide.right,
      sets: 2,
      reps: 3,
      holdSeconds: 2,
      restTime: const Duration(seconds: 8),
    );
  });

  test('asks to come in front of the camera when no body is seen', () {
    feed(null, frames: 15);
    expect(engine.phase, CoachPhase.setup);
    // First where the phone goes and how to lie, then what is wrong
    expect(said.take(2), CoachExercise.straightLegRaise.setup.take(2));
    expect(said, contains('Come in front of the camera'));
  });

  test('explains the exercise before the first set', () {
    begin();
    expect(said, contains(CoachExercise.straightLegRaise.brief));
    expect(said, contains(CoachExercise.straightLegRaise.upCue));
  });

  test('tells a patient who waits what to do, again and again', () {
    begin();
    said.clear();
    feed(lying(0), frames: 45); // 4.5 s doing nothing
    expect(said, contains(CoachExercise.straightLegRaise.upCue));
    feed(lying(0), frames: 75);
    expect(said, contains('Now. @move'));
  });

  test('counts full reps with the hold, then rests, then finishes', () {
    begin();
    rep(40, holdMs: 2200);
    expect(engine.repsInSet, 1);
    expect(engine.goodReps, 1);
    expect(engine.bestRom, closeTo(40, 3));
    expect(said, contains('1')); // Hold counted down
    rep(40, holdMs: 2200);
    expect(said, contains('@count. One more'));
    rep(40, holdMs: 2200);
    expect(engine.phase, CoachPhase.rest);
    expect(said, contains('Set @set done. Rest'));

    feed(lying(0), frames: 85); // Rest runs out, back to setup
    expect(said, contains('Get ready for the next set'));
    begin(first: false);
    for (var i = 0; i < 3; i++) {
      rep(40, holdMs: 2200);
    }
    expect(engine.phase, CoachPhase.done);
    expect(engine.totalReps, 6);
    expect(engine.goodReps, 6);
  });

  test('a fast rep is slowed down and is not good form', () {
    begin();
    rep(40, holdMs: 2200, step: 10);
    expect(engine.repsInSet, 1);
    expect(engine.goodReps, 0);
    expect(
      said.where(
        (k) =>
            k == 'Slowly. Do not hurry' ||
            k == CoachExercise.straightLegRaise.fastDownCue,
      ),
      isNotEmpty,
    );
  });

  test('does not count a rep lowered before the hold ends', () {
    begin();
    rep(40); // Down again after about 1 s, the hold is 2 s
    expect(engine.repsInSet, 0);
    expect(said, contains('Hold it up for @seconds seconds'));
  });

  test('does not count a short lift and asks for more', () {
    begin();
    rep(18);
    expect(engine.repsInSet, 0);
    expect(said, contains('Lift a little higher'));
  });

  test('a bent knee is corrected and the rep is not good form', () {
    begin();
    rep(40, holdMs: 2200, kneeBend: 45);
    expect(said, contains('Keep your knee straight'));
    expect(engine.repsInSet, 1);
    expect(engine.goodReps, 0);
  });

  test('a calm rep with shaky points is not called too fast', () {
    engine = RepEngine(
      exercise: CoachExercise.shoulderAbduction,
      side: BodySide.right,
      sets: 1,
      reps: 5,
    );
    final random = math.Random(7);
    double jitter() => (random.nextDouble() - 0.5) * 8; // ±4 degrees
    void frames(double from, double to, int ms) {
      // About 15 frames a second, as on a mid-range phone
      for (var t0 = 0; t0 <= ms; t0 += 66) {
        final a = from + (to - from) * t0 / ms;
        feed(standing(a + jitter()), ms: 66);
      }
    }

    frames(10, 10, 1500); // Ready
    frames(10, 10, 7500); // First countdown, with the how-to
    frames(10, 10, 2000);
    expect(engine.phase, CoachPhase.active);
    said.clear();
    // Up in 1.5 s, down in 1.2 s: a normal, calm pace
    frames(10, 90, 1500);
    frames(90, 90, 300);
    frames(90, 10, 1200);
    frames(10, 10, 400);
    expect(engine.repsInSet, 1);
    expect(said, isNot(contains('Slowly. Do not hurry')));
    expect(said, isNot(contains(CoachExercise.shoulderAbduction.fastDownCue)));
    expect(engine.goodReps, 1);
  });

  test('phone on its side: a lying patient is still lying', () {
    // The picture of a lying patient, turned a quarter: the body is upright
    // in the picture and up in the room is +x
    Pose sideways(Pose p) => Pose(
      landmarks: {
        for (final MapEntry(key: t, value: l) in p.landmarks.entries)
          t: PoseLandmark(
            type: t,
            x: -l.y,
            y: l.x,
            z: l.z,
            likelihood: l.likelihood,
          ),
      },
    );
    final flat = lying(0);
    final back = Upright.turn(sideways(flat), const Offset(1, 0))!;
    for (final t in flat.landmarks.keys) {
      expect(back.landmarks[t]!.x, closeTo(flat.landmarks[t]!.x, 1e-9));
      expect(back.landmarks[t]!.y, closeTo(flat.landmarks[t]!.y, 1e-9));
    }
    // And the coach starts from it
    engine = RepEngine(
      exercise: CoachExercise.straightLegRaise,
      side: BodySide.right,
      sets: 1,
      reps: 3,
    );
    for (var i = 0; i < 10; i++) {
      t = t.add(const Duration(milliseconds: 100));
      engine.update(Upright.turn(sideways(flat), const Offset(1, 0)), t);
    }
    expect(engine.status, isNot('Lie down on your back'));
  });

  test('taking the arm back counts, lifting it forward does not', () {
    engine = RepEngine(
      exercise: CoachExercise.shoulderExtension,
      side: BodySide.right,
      sets: 1,
      reps: 3,
    );
    feed(sideOn(0), frames: 15);
    expect(engine.phase, CoachPhase.countdown);
    feed(sideOn(0), frames: 72);
    expect(engine.phase, CoachPhase.active);
    // Forward to 45 degrees and down: wrong way, nothing counted
    for (var a = 0.0; a <= 45; a += 2) {
      feed(sideOn(a));
    }
    for (var a = 45.0; a >= 0; a -= 2) {
      feed(sideOn(a));
    }
    expect(engine.repsInSet, 0);
    // Back to 45 degrees and down: one rep
    for (var a = 0.0; a >= -45; a -= 2) {
      feed(sideOn(a));
    }
    feed(sideOn(-45), frames: 3);
    for (var a = -45.0; a <= 0; a += 2) {
      feed(sideOn(a));
    }
    feed(sideOn(0), frames: 3);
    expect(engine.repsInSet, 1);
  });

  test('an arm lifted overhead, just past the shoulder line, still counts', () {
    engine = RepEngine(
      exercise: CoachExercise.shoulderFlexion,
      side: BodySide.right,
      sets: 1,
      reps: 3,
    );
    feed(sideOn(0), frames: 15);
    feed(sideOn(0), frames: 72);
    expect(engine.phase, CoachPhase.active);
    // sideOn: 180 is straight up; past it the elbow is behind the shoulder
    for (var a = 0.0; a <= 190; a += 4) {
      feed(sideOn(a));
    }
    feed(sideOn(190), frames: 3);
    for (var a = 190.0; a >= 0; a -= 4) {
      feed(sideOn(a));
    }
    feed(sideOn(0), frames: 3);
    expect(engine.repsInSet, 1);
  });

  test('a timed hold: tighten, count the hold, relax, count the rep', () {
    engine = RepEngine(
      exercise: CoachExercise.quadricepsSets,
      side: BodySide.right,
      sets: 1,
      reps: 2,
      holdSeconds: 3,
    );
    begin();
    expect(said, contains('Tighten the thigh and press the knee down'));
    feed(lying(0), frames: 31);
    expect(engine.repsInSet, 1);
    expect(said, contains('Relax'));
    // Relax for 3 seconds, then the next hold
    feed(lying(0), frames: 65);
    expect(engine.phase, CoachPhase.done);
    expect(engine.goodReps, 2);
  });

  test('a timed hold waits while the knee is bent', () {
    engine = RepEngine(
      exercise: CoachExercise.quadricepsSets,
      side: BodySide.right,
      sets: 1,
      reps: 2,
      holdSeconds: 3,
    );
    begin();
    feed(lying(0, kneeBend: 60), frames: 40);
    expect(engine.repsInSet, 0);
    expect(said, contains('Keep your knee straight'));
  });

  test('a timed hold does not start the countdown with the knee bent', () {
    engine = RepEngine(
      exercise: CoachExercise.quadricepsSets,
      side: BodySide.right,
      sets: 1,
      reps: 2,
      holdSeconds: 3,
    );
    feed(lying(0, kneeBend: 60), frames: 30);
    expect(engine.phase, CoachPhase.setup);
    expect(engine.status, 'Keep your knee straight');
    feed(lying(0), frames: 15);
    expect(engine.phase, CoachPhase.countdown);
  });

  test('a tracking jump is not a rep and is not scolded', () {
    engine = RepEngine(
      exercise: CoachExercise.straightLegRaise,
      side: BodySide.right,
      sets: 1,
      reps: 3,
    );
    begin();
    said.clear();
    feed(lying(45), frames: 2); // Wrong frames: the leg "jumps" up
    feed(lying(0), frames: 5);
    expect(engine.repsInSet, 0);
    expect(said, isNot(contains('Slowly. Do not hurry')));
    expect(said, isNot(contains(CoachExercise.straightLegRaise.fastDownCue)));
  });

  test('asks to face the phone for a front view exercise', () {
    engine = RepEngine(
      exercise: CoachExercise.shoulderAbduction,
      side: BodySide.right,
      sets: 1,
      reps: 5,
    );
    feed(standing(10, width: 40), frames: 15);
    expect(said, contains('Face the phone'));
    said.clear();
    feed(standing(10), frames: 15);
    expect(engine.phase, CoachPhase.countdown);
  });

  test('each library exercise opens its own camera coach', () {
    final expected = {
      'Quadriceps sets': 'quadriceps_sets',
      'Straight leg raise': 'straight_leg_raise',
      'Sit to stand': 'sit_to_stand',
      'Shoulder abduction': 'shoulder_abduction',
      'Heel slides': 'heel_slides',
      'Hamstring stretch': 'hamstring_stretch',
      'Wall squat': 'wall_squat',
      'Glute bridge': 'glute_bridge',
      'Pelvic tilt': 'pelvic_tilt',
      'Shoulder flexion': 'shoulder_flexion',
      'Shoulder extension': 'shoulder_extension',
      'Lying shoulder flexion': 'lying_shoulder_flexion',
      'Lying shoulder abduction': 'lying_shoulder_abduction',
      'Chin tucks': null,
      'Shoulder blade squeeze': null,
      'Calf raise': null,
    };
    for (final draft in ExerciseDraft.library) {
      expect(expected.containsKey(draft.name), isTrue, reason: draft.name);
      expect(
        CoachExercise.forName(draft.name)?.id,
        expected[draft.name],
        reason: draft.name,
      );
    }
    // Typed by the doctor in Gujarati, as in the library
    expect(
      CoachExercise.forName('સીધા સૂઈને હાથ સીધો ઊંચો કરવો')?.id,
      'lying_shoulder_flexion',
    );
    expect(CoachExercise.forName('એડી સરકાવવી')?.id, 'heel_slides');
  });

  test('every coaching text has a Gujarati version', () {
    final missing = <String>[];
    void check(String text) {
      if (!AppTranslations.gujarati.containsKey(text)) missing.add(text);
    }

    for (final e in CoachExercise.all) {
      [
        e.name,
        ...e.setup,
        e.brief,
        e.upCue,
        e.downCue,
        e.shortCue,
        e.fastDownCue,
        e.romLabel,
        ?e.positionCue,
        for (final r in e.rules) r.cue,
      ].forEach(check);
    }
    // Everything the engine can say or show while coaching
    final engine = File('lib/pose_coach/rep_engine.dart').readAsStringSync();
    final said = RegExp(
      r"(?:Cue|_correct|_setStatus|hint:)\(?\s*'([^']+)'",
    ).allMatches(engine);
    for (final m in said) {
      if (!m[1]!.contains(r'$')) check(m[1]!); // Spoken numbers
    }
    for (final key in [
      'Come in front of the camera',
      'Step back so your legs can be seen',
      'Turn your side to the phone',
      'Face the phone',
      'Lie down on your back',
      'Sit on the chair',
      'Stand with your arms by your side',
    ]) {
      check(key);
    }
    expect(missing, isEmpty);
  });
}
