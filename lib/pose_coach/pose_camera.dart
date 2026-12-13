import 'dart:io';
import 'dart:math' as math;

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

/// Body points found in one camera frame, with what is needed to draw them.
class PoseFrame {
  final Pose? pose;

  /// Camera image size as the camera gives it (before rotation).
  final Size imageSize;
  final InputImageRotation rotation;
  final CameraLensDirection lens;

  const PoseFrame({
    required this.pose,
    required this.imageSize,
    required this.rotation,
    required this.lens,
  });
}

/// Front camera with on-device pose detection (Google ML Kit, MediaPipe
/// BlazePose). Nothing leaves the phone. A frame is skipped while the
/// previous one is still being read, so slow phones stay smooth.
class PoseCamera {
  final ValueChanged<PoseFrame> onFrame;

  PoseCamera({required this.onFrame});

  CameraController? _controller;
  CameraController? get controller => _controller;

  final PoseDetector _detector = PoseDetector(
    options: PoseDetectorOptions(
      mode: PoseDetectionMode.stream,
      model: PoseDetectionModel.base,
    ),
  );

  bool _busy = false;
  bool _closed = false;

  /// Frames read per second, for checking speed on slow phones.
  double fps = 0;
  DateTime? _lastFrameAt;

  List<CameraDescription> _cameras = const [];
  bool _switching = false;

  /// The phone has a camera on both sides.
  bool get canSwitch =>
      _cameras.any((c) => c.lensDirection == CameraLensDirection.front) &&
      _cameras.any((c) => c.lensDirection == CameraLensDirection.back);

  CameraLensDirection get lens =>
      _controller?.description.lensDirection ?? CameraLensDirection.front;

  double minZoom = 1, maxZoom = 1, zoom = 1;

  /// Zoom limit: past this the picture is too soft for the body points.
  static const double zoomCap = 4;

  Future<void> start({
    CameraLensDirection lens = CameraLensDirection.front,
  }) async {
    _cameras = await availableCameras();
    await _open(lens);
  }

  Future<void> _open(CameraLensDirection lens) async {
    final camera = _cameras.firstWhere(
      (c) => c.lensDirection == lens,
      orElse: () => _cameras.first,
    );
    final controller = CameraController(
      camera,
      ResolutionPreset.medium,
      enableAudio: false,
      imageFormatGroup: Platform.isAndroid
          ? ImageFormatGroup.nv21
          : ImageFormatGroup.bgra8888,
    );
    await controller.initialize();
    if (_closed) {
      await controller.dispose();
      return;
    }
    await controller.lockCaptureOrientation(DeviceOrientation.portraitUp);
    try {
      minZoom = await controller.getMinZoomLevel();
      maxZoom = math.min(await controller.getMaxZoomLevel(), zoomCap);
      if (maxZoom < minZoom) maxZoom = minZoom;
    } catch (_) {
      minZoom = maxZoom = 1;
    }
    zoom = minZoom.clamp(1.0, maxZoom);
    await _applyZoom(controller);
    _controller = controller;
    await controller.startImageStream(_onImage);
  }

  /// Front to back camera, or back to front.
  Future<void> switchLens() async {
    if (_switching || _closed || !canSwitch) return;
    _switching = true;
    final next = lens == CameraLensDirection.front
        ? CameraLensDirection.back
        : CameraLensDirection.front;
    final old = _controller;
    _controller = null;
    try {
      if (old?.value.isStreamingImages ?? false) await old!.stopImageStream();
    } catch (_) {
      // Already stopped
    }
    await old?.dispose();
    try {
      await _open(next);
    } finally {
      _switching = false;
    }
  }

  /// Sets the zoom, within what the camera allows.
  Future<void> setZoom(double value) async {
    final controller = _controller;
    final next = value.clamp(minZoom, maxZoom);
    if (controller == null || (next - zoom).abs() < 0.01) return;
    zoom = next;
    await _applyZoom(controller);
  }

  Future<void> _applyZoom(CameraController controller) async {
    try {
      await controller.setZoomLevel(zoom);
    } catch (e) {
      debugPrint('[Coach] zoom $zoom failed: $e');
    }
  }

  Future<void> _onImage(CameraImage image) async {
    if (_busy || _closed) return;
    final controller = _controller;
    if (controller == null) return;
    final input = _toInputImage(image, controller);
    if (input == null) return;
    _busy = true;
    try {
      final poses = await _detector.processImage(input);
      if (_closed) return;
      final now = DateTime.now();
      if (_lastFrameAt != null) {
        final ms = now.difference(_lastFrameAt!).inMilliseconds;
        if (ms > 0) fps = fps * 0.8 + (1000 / ms) * 0.2;
      }
      _lastFrameAt = now;
      onFrame(
        PoseFrame(
          pose: poses.isEmpty ? null : poses.first,
          imageSize: Size(image.width.toDouble(), image.height.toDouble()),
          rotation: input.metadata!.rotation,
          lens: controller.description.lensDirection,
        ),
      );
    } catch (e) {
      debugPrint('Pose detection failed: $e');
    } finally {
      _busy = false;
    }
  }

  static const _deviceRotation = {
    DeviceOrientation.portraitUp: 0,
    DeviceOrientation.landscapeLeft: 90,
    DeviceOrientation.portraitDown: 180,
    DeviceOrientation.landscapeRight: 270,
  };

  InputImage? _toInputImage(CameraImage image, CameraController controller) {
    final camera = controller.description;
    final sensor = camera.sensorOrientation;
    InputImageRotation? rotation;
    if (Platform.isIOS) {
      rotation = InputImageRotationValue.fromRawValue(sensor);
    } else {
      var turn = _deviceRotation[controller.value.deviceOrientation] ?? 0;
      turn = camera.lensDirection == CameraLensDirection.front
          ? (sensor + turn) % 360
          : (sensor - turn + 360) % 360;
      rotation = InputImageRotationValue.fromRawValue(turn);
    }
    if (rotation == null) return null;

    final format = InputImageFormatValue.fromRawValue(image.format.raw);
    if (format == null ||
        (Platform.isAndroid && format != InputImageFormat.nv21) ||
        (Platform.isIOS && format != InputImageFormat.bgra8888)) {
      return null;
    }
    if (image.planes.length != 1) return null;
    final plane = image.planes.first;
    return InputImage.fromBytes(
      bytes: plane.bytes,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: format,
        bytesPerRow: plane.bytesPerRow,
      ),
    );
  }

  Future<void> close() async {
    _closed = true;
    final controller = _controller;
    _controller = null;
    try {
      if (controller?.value.isStreamingImages ?? false) {
        await controller!.stopImageStream();
      }
    } catch (_) {
      // Already stopped
    }
    await controller?.dispose();
    await _detector.close();
  }
}

/// The picture's size as the body points see it (upright).
Size uprightSize(PoseFrame frame) {
  final turned =
      frame.rotation == InputImageRotation.rotation90deg ||
      frame.rotation == InputImageRotation.rotation270deg;
  return !Platform.isIOS && turned
      ? Size(frame.imageSize.height, frame.imageSize.width)
      : frame.imageSize;
}

/// Cleans the detector's body points before anything uses them.
///
/// - A point is used only when it is clearly inside the picture and the
///   detector is sure of it. The detector also guesses body parts it cannot
///   see (legs under a blanket, feet out of the picture); those guesses
///   are dropped instead of being judged or drawn.
/// - Seen/not seen has a margin, so a point does not blink on and off.
/// - One wrong frame is dropped (middle of three), then points are
///   steadied with a One Euro filter: strong smoothing when
///   still (no shaking skeleton), little when moving (no lag).
class PoseSmoother {
  /// Smoothing when still, in Hz: lower is steadier.
  final double minCutoff;

  /// How fast smoothing lets go when moving.
  final double beta;

  // Tuned on a recorded session: a third less shaking when still than
  // (0.8, 0.012), no more lag when moving
  PoseSmoother({this.minCutoff = 0.3, this.beta = 0.008});

  static const double _seeAt = 0.75;
  static const double _loseAt = 0.5;

  final Map<PoseLandmarkType, _Track> _tracks = {};

  Pose? apply(Pose? pose, {required Size picture, required DateTime at}) {
    if (pose == null) {
      _tracks.clear();
      return null;
    }
    final out = <PoseLandmarkType, PoseLandmark>{};
    final margin = picture.shortestSide * 0.01;
    for (final MapEntry(key: type, value: p) in pose.landmarks.entries) {
      final inside =
          p.x >= margin &&
          p.y >= margin &&
          p.x <= picture.width - margin &&
          p.y <= picture.height - margin;
      final track = _tracks[type];
      final seen = inside && p.likelihood >= (track == null ? _seeAt : _loseAt);
      if (!seen) {
        _tracks.remove(type);
        continue;
      }
      final t = track ?? (_tracks[type] = _Track());
      out[type] = PoseLandmark(
        type: type,
        x: t.x.filter(t.mx.add(p.x), at, minCutoff, beta),
        y: t.y.filter(t.my.add(p.y), at, minCutoff, beta),
        z: p.z,
        // Seen for sure from here on
        likelihood: 1,
      );
    }
    return Pose(landmarks: out);
  }

  void reset() => _tracks.clear();
}

class _Track {
  final _OneEuro x = _OneEuro();
  final _OneEuro y = _OneEuro();
  final Median3 mx = Median3();
  final Median3 my = Median3();
}

/// Middle of the last three values: one wrong frame from the detector (a
/// knee jumping away and back) is dropped entirely, at one frame of delay.
class Median3 {
  final List<double> _last = [];

  double add(double v) {
    _last.add(v);
    if (_last.length > 3) _last.removeAt(0);
    if (_last.length < 3) return v;
    final s = [..._last]..sort();
    return s[1];
  }

  void clear() => _last.clear();
}

/// One Euro filter (Casiez et al., 2012) for one number.
class _OneEuro {
  double? _value;
  double _speed = 0;
  DateTime? _at;

  static double _alpha(double cutoff, double dt) {
    final tau = 1 / (2 * math.pi * cutoff);
    return 1 / (1 + tau / dt);
  }

  double filter(double v, DateTime at, double minCutoff, double beta) {
    final last = _value, lastAt = _at;
    _at = at;
    if (last == null || lastAt == null) return _value = v;
    final dt = math.max(at.difference(lastAt).inMicroseconds / 1e6, 1e-3);
    final speed = (v - last) / dt;
    _speed += _alpha(1, dt) * (speed - _speed);
    final cutoff = minCutoff + beta * _speed.abs();
    return _value = last + _alpha(cutoff, dt) * (v - last);
  }
}

/// Keeps the body a good size in the picture: zooms in when the patient is
/// small and far away, out when a part of the body touches the edge.
/// Zoom scales the picture evenly, so angles are not changed by it.
class AutoZoom {
  DateTime _lastChange = DateTime(0);
  DateTime? _lostSince;
  DateTime? _smallSince;

  /// The zoom to set now, or null to keep it. [needed] are the body points
  /// the exercise is judged on: it never zooms in unless all are seen.
  double? next(
    PoseFrame frame,
    PoseCamera camera,
    DateTime now,
    Set<PoseLandmarkType> needed,
  ) {
    if (camera.maxZoom <= camera.minZoom) return null;
    if (now.difference(_lastChange) < const Duration(milliseconds: 800)) {
      return null;
    }
    final zoom = camera.zoom;
    final pose = frame.pose;
    final points = pose == null
        ? const <PoseLandmark>[]
        : pose.landmarks.values.where((p) => p.likelihood > 0.5).toList();

    // A needed part not seen for a while: maybe the zoom cut it out
    final all = pose != null && needed.every(pose.landmarks.containsKey);
    if (!all) {
      _lostSince ??= now;
      if (zoom > camera.minZoom &&
          now.difference(_lostSince!) > const Duration(milliseconds: 1200)) {
        return _change(zoom / 1.5, camera, now);
      }
      return null;
    }
    _lostSince = null;

    final size = uprightSize(frame);
    final w = size.width, h = size.height;
    var minX = double.infinity, minY = double.infinity;
    var maxX = -double.infinity, maxY = -double.infinity;
    for (final p in points) {
      minX = math.min(minX, p.x);
      maxX = math.max(maxX, p.x);
      minY = math.min(minY, p.y);
      maxY = math.max(maxY, p.y);
    }
    // The head reaches above the eyes and ears
    final span = math.max((maxX - minX) / w, (maxY - minY) / h) * 1.12;
    final edge = math.min(
      math.min(minX / w, 1 - maxX / w),
      math.min(minY / h, 1 - maxY / h),
    );

    if (edge < 0.03 || span > 0.88) {
      return _change(zoom / 1.2, camera, now);
    }
    if (span < 0.55) {
      // Small for a full second, not for one odd frame
      _smallSince ??= now;
      if (now.difference(_smallSince!) < const Duration(seconds: 1)) {
        return null;
      }
      _smallSince = null;
      // Most of the way to a body filling about 70% of the picture
      return _change(zoom * math.min(1.25, 0.7 / span), camera, now);
    }
    _smallSince = null;
    return null;
  }

  /// The new zoom within what the camera can do, or null if that is no
  /// change (already as wide or as close as it goes).
  double? _change(double value, PoseCamera camera, DateTime now) {
    final next = value.clamp(camera.minZoom, camera.maxZoom);
    if ((next - camera.zoom).abs() < 0.01) return null;
    _lastChange = now;
    return next;
  }
}
