// Replays body points recorded from a real session through the coach.
// Not part of the normal test run: needs COACH_REPLAY=<points.json>.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:shiv_physio_app/pose_coach/coach_exercise.dart';
import 'package:shiv_physio_app/pose_coach/pose_camera.dart';
import 'package:shiv_physio_app/pose_coach/rep_engine.dart';
import 'package:shiv_physio_app/pose_coach/upright.dart';

void main() {
  final path = Platform.environment['COACH_REPLAY'];
  final exerciseId = Platform.environment['COACH_EXERCISE'] ?? 'straight_leg_raise';
  final upName = Platform.environment['COACH_UP'] ?? 'left';
  final out = Platform.environment['COACH_OUT'];

  test('replay', () {
    final data = jsonDecode(File(path!).readAsStringSync()) as Map;
    final size = Size(
      (data['width'] as num).toDouble(),
      (data['height'] as num).toDouble(),
    );
    final up = switch (upName) {
      'left' => const Offset(-1, 0),
      'right' => const Offset(1, 0),
      _ => const Offset(0, -1),
    };
    final exercise = CoachExercise.all.firstWhere((e) => e.id == exerciseId);
    for (final side in BodySide.values) {
      final smoother = PoseSmoother();
      final engine = RepEngine(
        exercise: exercise,
        side: side,
        sets: 1,
        reps: 99,
        holdSeconds: exercise.id == 'straight_leg_raise' ? 3 : 0,
      );
      final start = DateTime(2026, 12, 13, 16);
      final said = <String>[];
      final rawRows = <String>[];
      for (final f in (data['frames'] as List).cast<Map>()) {
        final at = start.add(Duration(milliseconds: f['ms'] as int));
        final pts = f['p'] as List?;
        Pose? raw;
        if (pts != null) {
          raw = Pose(
            landmarks: {
              for (var i = 0; i < pts.length; i++)
                PoseLandmarkType.values[i]: PoseLandmark(
                  type: PoseLandmarkType.values[i],
                  x: (pts[i][0] as num).toDouble(),
                  y: (pts[i][1] as num).toDouble(),
                  z: 0,
                  likelihood: (pts[i][2] as num).toDouble(),
                ),
            },
          );
        }
        final smooth = smoother.apply(raw, picture: size, at: at);
        final cues = engine.update(Upright.turn(smooth, up), at);
        final trace = Platform.environment['COACH_TRACE'];
        if (trace != null && side == BodySide.right) {
          final r = trace.split('-').map(int.parse).toList();
          final ms = f['ms'] as int;
          if (ms >= r[0] && ms <= r[1]) {
            // ignore: avoid_print
            print('$ms angle ${engine.angle?.toStringAsFixed(1)} '
                'p ${engine.progress.toStringAsFixed(2)} ${engine.stage.name} '
                'missing ${engine.missing.map((t) => t.name).join(' ')}');
          }
        }
        for (final c in cues) {
          said.add('${(f['ms'] as int) ~/ 1000}s ${c.key} ${c.params.isEmpty ? '' : c.params}');
        }
        if (out != null && side == BodySide.values.first) {
          String xy(Pose? p, PoseLandmarkType t) {
            final l = p?.landmarks[t];
            return l == null ? ',' : '${l.x.toStringAsFixed(1)},${l.y.toStringAsFixed(1)}';
          }
          rawRows.add([
            f['ms'],
            for (final t in [
              PoseLandmarkType.leftHip,
              PoseLandmarkType.leftKnee,
              PoseLandmarkType.leftAnkle,
              PoseLandmarkType.leftShoulder,
            ]) ...[xy(raw, t), xy(smooth, t)],
          ].join(','));
        }
      }
      // ignore: avoid_print
      print('--- ${exercise.id} side ${side.name}: reps ${engine.totalReps}, '
          'good ${engine.goodReps}, best ${engine.bestRom?.round()}');
      // ignore: avoid_print
      print(said.join('\n'));
      if (out != null && side == BodySide.values.first) {
        File(out).writeAsStringSync(
          'ms,hip_raw_x,hip_raw_y,hip_x,hip_y,knee_raw_x,knee_raw_y,knee_x,knee_y,'
          'ankle_raw_x,ankle_raw_y,ankle_x,ankle_y,sh_raw_x,sh_raw_y,sh_x,sh_y\n'
          '${rawRows.join('\n')}',
        );
      }
    }
  }, skip: path == null ? 'Set COACH_REPLAY to a points file' : false);
}

double hypot(double a, double b) => math.sqrt(a * a + b * b);
