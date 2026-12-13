import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/painting.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:sensors_plus/sensors_plus.dart';

/// Which way is up, from the phone's gravity sensor. The app screen stays
/// upright, so with the phone on its side (often the only way to see a
/// patient lying down) the picture is turned. Body points are turned back
/// before they are judged, so "lying", "lift up" and "lean" stay true to
/// the room.
class Upright {
  StreamSubscription<AccelerometerEvent>? _sub;

  /// Up on the screen, snapped to an edge: (0, -1) when the phone stands
  /// upright, (1, 0) when it lies on its left edge.
  Offset screenUp = const Offset(0, -1);

  void start() {
    _sub ??= accelerometerEventStream(samplingPeriod: SensorInterval.uiInterval)
        .listen(
          (e) {
            final x = e.x, y = e.y;
            // Phone flat on its back: no edge is up, keep the last answer
            if (math.sqrt(x * x + y * y) < 4) return;
            // A margin, so it does not flicker when held at a slant
            if (x.abs() > y.abs() * 1.3) {
              screenUp = Offset(x.sign, 0);
            } else if (y.abs() > x.abs() * 1.3) {
              screenUp = Offset(0, -y.sign);
            }
          },
          onError: (_) {
            // No sensor: treat the phone as upright
          },
        );
  }

  void stop() {
    _sub?.cancel();
    _sub = null;
  }

  /// Up in the detector's points. The front camera's picture is shown
  /// mirrored, its points are not.
  static Offset imageUp(Offset screenUp, {required bool mirrored}) =>
      mirrored ? Offset(-screenUp.dx, screenUp.dy) : screenUp;

  /// The pose turned so that [up] (in its own points) points to -y.
  static Pose? turn(Pose? pose, Offset up) {
    if (pose == null || up.dy < -0.5) return pose;
    (double, double) map(double x, double y) => up.dx > 0.5
        ? (y, -x)
        : up.dx < -0.5
        ? (-y, x)
        : (-x, -y);
    return Pose(
      landmarks: {
        for (final MapEntry(key: type, value: p) in pose.landmarks.entries)
          type: () {
            final (x, y) = map(p.x, p.y);
            return PoseLandmark(
              type: type,
              x: x,
              y: y,
              z: p.z,
              likelihood: p.likelihood,
            );
          }(),
      },
    );
  }
}
