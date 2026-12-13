import 'dart:math' as math;

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart' show Ticker;
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:get/get.dart';

import 'coach_exercise.dart';
import 'exercise_demo.dart';
import 'pose_camera.dart';
import 'pose_painter.dart';
import 'rep_engine.dart';

const _teal = Color(0xFF2EC4B6);
const _tealDark = Color(0xFF0B6E66);
const _red = Color(0xFFD92D20);
const _amber = Color(0xFFF5A524);

/// The whole screen while exercising: the camera picture edge to edge with
/// the body drawn on it, what to do now at the top, a movement meter at the
/// side and the rep counter at the bottom, like a fitness app.
class CoachLiveView extends StatelessWidget {
  final RepEngine engine;
  final CoachExercise exercise;
  final BodySide side;
  final String title;
  final CameraController? controller;
  final PoseFrame? frame;
  final String? cameraError;
  final bool voiceOn;

  /// Shows the rep badge for a moment after each rep.
  final bool flash;
  final String Function(String key, Map<String, String> params) text;
  final VoidCallback onStop;
  final VoidCallback onToggleVoice;
  final VoidCallback onSkipRest;

  /// Up on the screen, for the target line when the phone is on its side.
  final Offset screenUp;
  final double zoom;
  final bool zoomAuto;
  final bool canZoom;
  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;
  final VoidCallback onZoomAuto;

  /// Null when the phone has only one camera.
  final VoidCallback? onSwitchCamera;

  const CoachLiveView({
    required this.screenUp,
    required this.zoom,
    required this.zoomAuto,
    required this.canZoom,
    required this.onZoomIn,
    required this.onZoomOut,
    required this.onZoomAuto,
    required this.onSwitchCamera,
    super.key,
    required this.engine,
    required this.exercise,
    required this.side,
    required this.title,
    required this.controller,
    required this.frame,
    required this.cameraError,
    required this.voiceOn,
    required this.flash,
    required this.text,
    required this.onStop,
    required this.onToggleVoice,
    required this.onSkipRest,
  });

  @override
  Widget build(BuildContext context) {
    final controller = this.controller;
    final ready = controller != null && controller.value.isInitialized;
    final active = engine.phase == CoachPhase.active;
    final hold = active ? engine.holdLeft : null;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (cameraError != null)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  cameraError!.tr,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 16),
                ),
              ),
            )
          else if (!ready)
            const Center(child: CircularProgressIndicator(color: Colors.white))
          else
            _FullCamera(
              controller: controller,
              overlay: frame == null
                  ? null
                  : _GlidingSkeleton(
                      frame: frame!,
                      painter: (shown) => PosePainter(
                        frame: shown,
                        exercise: exercise,
                        side: side,
                        broken: engine.broken,
                        angle: engine.angle,
                        reached: engine.progress >= 0.85,
                        up: screenUp,
                      ),
                    ),
            ),

          // Shade at the top and bottom so the text reads on any picture
          const _Shade(top: true),
          const _Shade(top: false),

          // Top: stop, title, sets, voice; then what to do now
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
              child: Column(
                children: [
                  Row(
                    children: [
                      _GlassButton(
                        icon: Icons.close_rounded,
                        label: 'Stop'.tr,
                        onTap: onStop,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          children: [
                            Text(
                              title.tr,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 6),
                            _SetDots(done: engine.set - 1, total: engine.sets),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      if (onSwitchCamera != null) ...[
                        _GlassButton(
                          icon: Icons.cameraswitch_rounded,
                          label: 'Switch camera'.tr,
                          onTap: onSwitchCamera!,
                        ),
                        const SizedBox(width: 8),
                      ],
                      _GlassButton(
                        icon: voiceOn
                            ? Icons.volume_up_rounded
                            : Icons.volume_off_rounded,
                        label: voiceOn ? 'Voice on'.tr : 'Voice off'.tr,
                        onTap: onToggleVoice,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _InstructionCard(
                    icon: _stageIcon(),
                    title: text(engine.status, engine.statusParams),
                    hint: engine.hint?.tr,
                    warning: engine.warning,
                  ),
                ],
              ),
            ),
          ),

          // Side: how far into the rep, with the target mark
          if (active && !exercise.timed)
            Positioned(
              right: 14,
              top: MediaQuery.sizeOf(context).height * 0.36,
              bottom: MediaQuery.sizeOf(context).height * 0.3,
              child: _MoveMeter(progress: engine.progress),
            ),

          // While getting into position: how to lie, sit or stand
          if (engine.phase == CoachPhase.setup ||
              engine.phase == CoachPhase.countdown)
            if (ExerciseDemo.of(exercise.id) case final demo?)
              Positioned(
                right: 12,
                top: MediaQuery.paddingOf(context).top + 150,
                child: _DemoCard(demo: demo),
              ),

          // Left side: zoom, automatic or by hand
          if (ready && canZoom && engine.phase != CoachPhase.rest)
            Positioned(
              left: 12,
              top: MediaQuery.sizeOf(context).height * 0.36,
              child: _ZoomControl(
                zoom: zoom,
                auto: zoomAuto,
                onIn: onZoomIn,
                onOut: onZoomOut,
                onAuto: onZoomAuto,
              ),
            ),

          // Middle: countdown, hold timer or the rep that was just counted
          if (engine.phase == CoachPhase.countdown && engine.timerLeft != null)
            Center(
              child: _BigRing(
                value: engine.timerLeft!.toString(),
                label: 'Get ready'.tr,
                color: Colors.white,
              ),
            )
          else if (hold != null)
            Center(
              child: _BigRing(
                value: '$hold',
                label: 'Hold there'.tr,
                color: _teal,
              ),
            )
          else if (flash && active)
            Center(
              child: _RepBadge(
                count: engine.repsInSet,
                good: engine.lastRepGood,
              ),
            ),

          // Bottom: range, reps, good form
          if (engine.phase != CoachPhase.rest)
            Positioned(
              left: 12,
              right: 12,
              bottom: 0,
              child: SafeArea(
                top: false,
                minimum: const EdgeInsets.only(bottom: 14),
                child: _BottomStats(engine: engine, exercise: exercise),
              ),
            ),

          if (engine.phase == CoachPhase.rest)
            _RestView(engine: engine, onSkip: onSkipRest),
        ],
      ),
    );
  }

  IconData _stageIcon() {
    if (engine.warning) return Icons.error_outline_rounded;
    return switch (engine.phase) {
      CoachPhase.setup => Icons.accessibility_new_rounded,
      CoachPhase.countdown => Icons.timer_outlined,
      CoachPhase.rest => Icons.self_improvement_rounded,
      CoachPhase.done => Icons.emoji_events_rounded,
      CoachPhase.active => switch (engine.stage) {
        RepStage.up => Icons.arrow_upward_rounded,
        RepStage.hold => Icons.pan_tool_rounded,
        RepStage.down => Icons.arrow_downward_rounded,
        RepStage.waiting => Icons.directions_run_rounded,
      },
    };
  }
}

/// Draws the skeleton at the screen's own rate (60 times a second), gliding
/// from one camera frame's points to the next. The camera gives about 15
/// frames a second: drawn as they come, the skeleton jumps in steps.
class _GlidingSkeleton extends StatefulWidget {
  final PoseFrame frame;
  final CustomPainter Function(PoseFrame shown) painter;

  const _GlidingSkeleton({required this.frame, required this.painter});

  @override
  State<_GlidingSkeleton> createState() => _GlidingSkeletonState();
}

class _GlidingSkeletonState extends State<_GlidingSkeleton>
    with SingleTickerProviderStateMixin {
  /// Time to cover most of the way to new points, in seconds.
  static const double _ease = 0.06;

  late final Ticker _ticker;
  Map<PoseLandmarkType, PoseLandmark> _shown = const {};
  Duration _last = Duration.zero;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick)..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _tick(Duration elapsed) {
    final dt = (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    final target = widget.frame.pose?.landmarks ?? const {};
    final a = dt <= 0 ? 1.0 : 1 - math.exp(-dt / _ease);
    final next = <PoseLandmarkType, PoseLandmark>{};
    for (final MapEntry(key: type, value: to) in target.entries) {
      final from = _shown[type];
      next[type] = from == null
          ? to
          : PoseLandmark(
              type: type,
              x: from.x + (to.x - from.x) * a,
              y: from.y + (to.y - from.y) * a,
              z: to.z,
              likelihood: to.likelihood,
            );
    }
    setState(() => _shown = next);
  }

  @override
  Widget build(BuildContext context) {
    final f = widget.frame;
    return CustomPaint(
      painter: widget.painter(
        PoseFrame(
          pose: f.pose == null ? null : Pose(landmarks: _shown),
          imageSize: f.imageSize,
          rotation: f.rotation,
          lens: f.lens,
        ),
      ),
    );
  }
}

/// The camera picture filling the screen (cropped, never squeezed), with
/// the body drawn in the same frame so it stays on the person.
class _FullCamera extends StatelessWidget {
  final CameraController controller;
  final Widget? overlay;

  const _FullCamera({required this.controller, required this.overlay});

  @override
  Widget build(BuildContext context) {
    final size = controller.value.previewSize;
    if (size == null) return const SizedBox.shrink();
    // The preview size is given in landscape; the screen is portrait
    final width = math.min(size.width, size.height);
    final height = math.max(size.width, size.height);
    // The whole picture, never cropped: the patient sees exactly what the
    // coach sees, and nothing at the edges is hidden
    return ClipRect(
      child: FittedBox(
        fit: BoxFit.contain,
        child: SizedBox(
          width: width,
          height: height,
          child: CameraPreview(controller, child: overlay),
        ),
      ),
    );
  }
}

class _Shade extends StatelessWidget {
  final bool top;

  const _Shade({required this.top});

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.sizeOf(context).height * (top ? 0.3 : 0.32);
    return Positioned(
      left: 0,
      right: 0,
      top: top ? 0 : null,
      bottom: top ? null : 0,
      height: height,
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: top ? Alignment.topCenter : Alignment.bottomCenter,
              end: top ? Alignment.bottomCenter : Alignment.topCenter,
              colors: [
                Colors.black.withValues(alpha: 0.72),
                Colors.black.withValues(alpha: 0),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Zoom in and out by hand; "Auto" lets the coach keep the body in view.
class _ZoomControl extends StatelessWidget {
  final double zoom;
  final bool auto;
  final VoidCallback onIn;
  final VoidCallback onOut;
  final VoidCallback onAuto;

  const _ZoomControl({
    required this.zoom,
    required this.auto,
    required this.onIn,
    required this.onOut,
    required this.onAuto,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: 'Zoom in'.tr,
            onPressed: onIn,
            icon: const Icon(Icons.add_rounded, color: Colors.white),
          ),
          Text(
            '${zoom.toStringAsFixed(1)}×',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
          IconButton(
            tooltip: 'Zoom out'.tr,
            onPressed: onOut,
            icon: const Icon(Icons.remove_rounded, color: Colors.white),
          ),
          GestureDetector(
            onTap: onAuto,
            child: Container(
              margin: const EdgeInsets.fromLTRB(6, 2, 6, 6),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              decoration: BoxDecoration(
                color: auto ? _teal : Colors.white.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'Auto'.tr,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A small moving figure: the position and the movement to copy.
class _DemoCard extends StatelessWidget {
  final ExerciseDemo demo;

  const _DemoCard({required this.demo});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 150,
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: double.infinity,
            height: 105,
            child: ExerciseDemoView(demo: demo),
          ),
          const SizedBox(height: 2),
          Text(
            'Do it like this'.tr,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: _tealDark,
            ),
          ),
        ],
      ),
    );
  }
}

class _GlassButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _GlassButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: Colors.white.withValues(alpha: 0.18),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(11),
            child: Icon(icon, color: Colors.white, size: 24),
          ),
        ),
      ),
    );
  }
}

/// Sets as dots: filled when done, ringed for the current one.
class _SetDots extends StatelessWidget {
  final int done;
  final int total;

  const _SetDots({required this.done, required this.total});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Set @current of @total'.trParams({
            'current': '${math.min(done + 1, total)}',
            'total': '$total',
          }),
          style: const TextStyle(color: Colors.white70, fontSize: 12),
        ),
        const SizedBox(width: 8),
        for (var i = 0; i < total && total <= 10; i++)
          Container(
            width: 9,
            height: 9,
            margin: const EdgeInsets.symmetric(horizontal: 2),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: i < done ? _teal : Colors.transparent,
              border: Border.all(
                color: i <= done ? _teal : Colors.white54,
                width: 1.6,
              ),
            ),
          ),
      ],
    );
  }
}

/// What to do now: big and clear, red when it is a correction.
class _InstructionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? hint;
  final bool warning;

  const _InstructionCard({
    required this.icon,
    required this.title,
    required this.hint,
    required this.warning,
  });

  @override
  Widget build(BuildContext context) {
    final background = warning ? _red : Colors.white;
    final foreground = warning ? Colors.white : const Color(0xFF14213D);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 12, 16, 12),
      decoration: BoxDecoration(
        color: background.withValues(alpha: warning ? 0.94 : 0.95),
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: warning
                  ? Colors.white.withValues(alpha: 0.2)
                  : _teal.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: warning ? Colors.white : _tealDark,
              size: 26,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: foreground,
                    fontSize: 19,
                    height: 1.25,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (hint != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    hint!,
                    style: TextStyle(
                      color: foreground.withValues(alpha: 0.75),
                      fontSize: 13.5,
                      height: 1.35,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A tall bar: fills as the limb moves, teal past the target mark.
class _MoveMeter extends StatelessWidget {
  final double progress;

  const _MoveMeter({required this.progress});

  @override
  Widget build(BuildContext context) {
    final value = progress.clamp(0.0, 1.0);
    final reached = progress >= 0.85;
    return LayoutBuilder(
      builder: (context, box) {
        final h = box.maxHeight;
        return SizedBox(
          width: 22,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.bottomCenter,
            children: [
              Container(
                width: 16,
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.white38, width: 1.5),
                ),
              ),
              AnimatedContainer(
                duration: const Duration(milliseconds: 120),
                width: 16,
                height: math.max(h * value, 16),
                decoration: BoxDecoration(
                  color: reached ? _teal : Colors.white,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              // Target mark
              Positioned(
                bottom: h * 0.85 - 2,
                child: Container(
                  width: 26,
                  height: 4,
                  decoration: BoxDecoration(
                    color: _teal,
                    borderRadius: BorderRadius.circular(2),
                    boxShadow: const [
                      BoxShadow(color: Colors.black45, blurRadius: 4),
                    ],
                  ),
                ),
              ),
              Positioned(
                top: -26,
                child: Icon(
                  Icons.flag_rounded,
                  color: reached ? _teal : Colors.white,
                  size: 20,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _BigRing extends StatelessWidget {
  final String value;
  final String label;
  final Color color;

  const _BigRing({
    required this.value,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 170,
      height: 170,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.black.withValues(alpha: 0.4),
        border: Border.all(color: color, width: 6),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 72,
              height: 1,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(color: Colors.white, fontSize: 14),
          ),
        ],
      ),
    );
  }
}

/// A short "✓ 3" after each rep: teal when well done, amber when it needs
/// work.
class _RepBadge extends StatelessWidget {
  final int count;
  final bool good;

  const _RepBadge({required this.count, required this.good});

  @override
  Widget build(BuildContext context) {
    final color = good ? _teal : _amber;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.5, end: 1),
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutBack,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: Container(
        width: 150,
        height: 150,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.9),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 4),
          boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 20)],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              good ? Icons.check_rounded : Icons.tips_and_updates_rounded,
              color: Colors.white,
              size: 34,
            ),
            Text(
              '$count',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 54,
                height: 1,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BottomStats extends StatelessWidget {
  final RepEngine engine;
  final CoachExercise exercise;

  const _BottomStats({required this.engine, required this.exercise});

  @override
  Widget build(BuildContext context) {
    final rom = engine.rom;
    Widget side(String value, String label, IconData icon) => Expanded(
      child: Column(
        children: [
          Icon(icon, color: Colors.white70, size: 20),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
        ],
      ),
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        side(
          rom == null ? '–' : '${rom.round()}°',
          exercise.romLabel.tr,
          Icons.straighten_rounded,
        ),
        _RepRing(done: engine.repsInSet, total: engine.reps),
        side('${engine.goodReps}', 'With good form'.tr, Icons.verified_rounded),
      ],
    );
  }
}

/// Reps of this set as a ring, the number in the middle.
class _RepRing extends StatelessWidget {
  final int done;
  final int total;

  const _RepRing({required this.done, required this.total});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 120,
      height: 120,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.black.withValues(alpha: 0.45),
            ),
          ),
          SizedBox.expand(
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: total == 0 ? 0 : done / total),
              duration: const Duration(milliseconds: 350),
              builder: (context, value, _) => CircularProgressIndicator(
                value: value,
                strokeWidth: 9,
                strokeCap: StrokeCap.round,
                backgroundColor: Colors.white24,
                valueColor: const AlwaysStoppedAnimation(_teal),
              ),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: '$done',
                      style: const TextStyle(
                        fontSize: 40,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    TextSpan(
                      text: '/$total',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
                style: const TextStyle(color: Colors.white, height: 1),
              ),
              Text(
                'Reps'.tr,
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Between sets: a calm full-screen rest with a timer.
class _RestView extends StatelessWidget {
  final RepEngine engine;
  final VoidCallback onSkip;

  const _RestView({required this.engine, required this.onSkip});

  @override
  Widget build(BuildContext context) {
    final left = engine.timerLeft ?? 0;
    final total = engine.restTime.inSeconds;
    return Container(
      color: const Color(0xE60B3B3C),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(),
              const Icon(
                Icons.self_improvement_rounded,
                color: Colors.white,
                size: 48,
              ),
              const SizedBox(height: 10),
              Text(
                'Rest'.tr,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Breathe normally and relax'.tr,
                style: const TextStyle(color: Colors.white70, fontSize: 15),
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: 190,
                height: 190,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox.expand(
                      child: CircularProgressIndicator(
                        value: total == 0 ? 0 : left / total,
                        strokeWidth: 10,
                        strokeCap: StrokeCap.round,
                        backgroundColor: Colors.white24,
                        valueColor: const AlwaysStoppedAnimation(_teal),
                      ),
                    ),
                    Text(
                      '$left',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 64,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Next: set @current of @total'.trParams({
                  'current': '${engine.set + 1}',
                  'total': '${engine.sets}',
                }),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: onSkip,
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: _tealDark,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Text(
                    'Skip rest'.tr,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
