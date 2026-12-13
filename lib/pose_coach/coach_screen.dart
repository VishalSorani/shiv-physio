import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:get/get.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '/core/localization/app_language.dart';
import '/widgets/app_kit.dart';
import 'coach_exercise.dart';
import 'exercise_demo.dart';
import 'pose_camera.dart';
import 'upright.dart';
import 'coach_live_view.dart';
import 'rep_engine.dart';

/// What the patient did in a coached session.
class CoachResult {
  final String exercise;
  final BodySide side;
  final int setsPlanned;
  final int repsPlanned;
  final int holdSeconds;
  final int reps;
  final int goodReps;
  final int setsDone;
  final bool finished;
  final double? bestRom;
  final int? pain;
  final List<RepRecord> records;
  final Map<String, int> corrections;
  final DateTime startedAt;
  final Duration duration;

  const CoachResult({
    required this.exercise,
    required this.side,
    required this.setsPlanned,
    required this.repsPlanned,
    required this.holdSeconds,
    required this.reps,
    required this.goodReps,
    required this.setsDone,
    required this.finished,
    required this.records,
    required this.corrections,
    required this.startedAt,
    required this.duration,
    this.bestRom,
    this.pain,
  });

  double? get averageRom {
    final roms = [for (final r in records) ?r.rom];
    if (roms.isEmpty) return null;
    return roms.reduce((a, b) => a + b) / roms.length;
  }

  /// A row of `public.exercise_sessions`.
  Map<String, dynamic> toRow() {
    double? round(double? v) =>
        v == null ? null : double.parse(v.toStringAsFixed(1));
    return {
      'exercise': exercise,
      'side': side.name,
      'sets_planned': setsPlanned,
      'reps_planned': repsPlanned,
      'hold_seconds': holdSeconds,
      'sets_done': setsDone,
      'reps_done': reps,
      'good_reps': goodReps,
      'finished': finished,
      'best_rom': round(bestRom),
      'avg_rom': round(averageRom),
      'pain': pain,
      'duration_seconds': duration.inSeconds,
      'reps': [for (final r in records) r.toJson()],
      'corrections': corrections,
      'started_at': startedAt.toUtc().toIso8601String(),
    };
  }
}

enum _Stage { intro, live, summary }

/// Camera coaching for one exercise: shows how to set up, then counts reps,
/// checks form and speaks corrections, then shows a summary. Pops with a
/// [CoachResult] when the patient did at least one rep.
class CoachScreen extends StatefulWidget {
  final CoachExercise exercise;

  /// Name shown in the title, e.g. the doctor's name for the exercise.
  final String title;
  final int sets;
  final int reps;
  final int holdSeconds;

  /// Asks the pain level on the summary (for the patient's own log).
  final bool askPain;

  const CoachScreen({
    super.key,
    required this.exercise,
    required this.title,
    required this.sets,
    required this.reps,
    this.holdSeconds = 0,
    this.askPain = false,
  });

  static Future<CoachResult?> open({
    required CoachExercise exercise,
    required String title,
    required int sets,
    required int reps,
    int holdSeconds = 0,
    bool askPain = false,
  }) => Get.to<CoachResult>(
    () => CoachScreen(
      exercise: exercise,
      title: title,
      sets: sets,
      reps: reps,
      holdSeconds: holdSeconds,
      askPain: askPain,
    ),
  )!;

  @override
  State<CoachScreen> createState() => _CoachScreenState();
}

class _CoachScreenState extends State<CoachScreen> {
  _Stage _stage = _Stage.intro;
  BodySide _side = BodySide.right;

  PoseCamera? _camera;
  final PoseSmoother _smoother = PoseSmoother();
  final Upright _upright = Upright();
  final AutoZoom _autoZoom = AutoZoom();
  bool _zoomAuto = true;
  RepEngine? _engine;
  PoseFrame? _frame;
  String? _cameraError;

  final FlutterTts _tts = FlutterTts();
  bool _voiceOn = true;
  int? _pain;

  /// Keeps the countdown and rest timers moving when no body is seen.
  Timer? _ticker;

  /// True while the voice is talking: corrections wait, never pile up.
  bool _speaking = false;

  /// A big rep number shows for a moment after each rep.
  int _seenReps = 0;
  DateTime _flashUntil = DateTime(0);

  @override
  void initState() {
    super.initState();
    _setUpVoice();
  }

  /// Speaks in the app's language. In Gujarati it never falls back to an
  /// English voice: an English voice reading Gujarati sounds wrong.
  Future<void> _setUpVoice() async {
    try {
      final gujarati = AppLanguage.current == AppLanguage.gujarati;
      final language = gujarati ? 'gu-IN' : 'en-IN';
      await _tts.setLanguage(language);
      final voices = (await _tts.getVoices as List?) ?? const [];
      final matching = [
        for (final v in voices)
          if (v is Map &&
              '${v['locale']}'
                  .toLowerCase()
                  .replaceAll('_', '-')
                  .startsWith(gujarati ? 'gu' : 'en-in'))
            v,
      ];
      // A voice on the phone works offline; prefer it to a network one
      matching.sort(
        (a, b) => ('${a['name']}'.contains('network') ? 1 : 0).compareTo(
          '${b['name']}'.contains('network') ? 1 : 0,
        ),
      );
      if (matching.isNotEmpty) {
        final v = matching.first;
        await _tts.setVoice({
          'name': '${v['name']}',
          'locale': '${v['locale']}',
        });
      }
      debugPrint(
        '[Coach] voice $language: ${matching.length} voices, '
        'using ${matching.isEmpty ? 'default' : matching.first['name']}, '
        'available ${await _tts.isLanguageAvailable(language)}, '
        'installed ${GetPlatform.isAndroid ? await _tts.isLanguageInstalled(language) : '-'}',
      );
      await _tts.setSpeechRate(0.45);
      await _tts.awaitSpeakCompletion(false);
      // Queue, so a count does not cut a correction short
      if (GetPlatform.isAndroid) await _tts.setQueueMode(1);
      _tts.setStartHandler(() => _speaking = true);
      _tts.setCompletionHandler(() => _speaking = false);
      _tts.setCancelHandler(() => _speaking = false);
      _tts.setErrorHandler((_) => _speaking = false);
    } catch (_) {
      // No voice on this phone: the text on screen still guides
    }
  }

  /// A text key with its values, each value translated too.
  static String _text(String key, Map<String, String> params) => params.isEmpty
      ? key.tr
      : key.trParams({for (final e in params.entries) e.key: e.value.tr});

  Future<void> _speak(Cue cue) async {
    if (!_voiceOn) return;
    if (!cue.important && _speaking) return; // Said again later if needed
    try {
      if (cue.interrupt) await _tts.stop();
      _speaking = true;
      await _tts.speak(_text(cue.key, cue.params));
    } catch (_) {
      // Voice is a help, never a blocker
    }
  }

  Future<void> _start() async {
    final engine = RepEngine(
      exercise: widget.exercise,
      side: _side,
      sets: widget.sets,
      reps: widget.reps,
      holdSeconds: widget.holdSeconds,
    );
    setState(() {
      _stage = _Stage.live;
      _engine = engine;
      _cameraError = null;
      _frame = null;
    });
    unawaited(WakelockPlus.enable());
    final camera = PoseCamera(onFrame: _onFrame);
    _camera = camera;
    _upright.start();
    try {
      await camera.start();
      if (mounted) setState(() {});
    } on CameraException catch (e) {
      setState(
        () => _cameraError = e.code.contains('Access')
            ? 'Allow the camera to use this. Open the phone settings, find this app and allow Camera.'
            : 'The camera could not start. Close other apps using the camera and try again.',
      );
    }
    _ticker = Timer.periodic(const Duration(milliseconds: 300), (_) {
      // Timers run on frames; this keeps them going if frames stop
      final e = _engine;
      if (e == null || !mounted) return;
      if (e.phase == CoachPhase.countdown || e.phase == CoachPhase.rest) {
        _apply(e.update(_frame?.pose, DateTime.now()));
      }
    });
  }

  void _onFrame(PoseFrame raw) {
    final engine = _engine;
    if (engine == null || !mounted) return;
    final frame = PoseFrame(
      pose: _smoother.apply(
        raw.pose,
        picture: uprightSize(raw),
        at: DateTime.now(),
      ),
      imageSize: raw.imageSize,
      rotation: raw.rotation,
      lens: raw.lens,
    );
    _frame = frame;
    final now = DateTime.now();
    _zoomFor(frame, engine, now);
    // Judged as the room stands, even with the phone on its side
    final up = Upright.imageUp(
      _upright.screenUp,
      mirrored: raw.lens == CameraLensDirection.front,
    );
    _apply(engine.update(Upright.turn(frame.pose, up), now));
  }

  /// Auto zoom before the exercise and in the rest. During reps it only
  /// zooms out, and only if the body leaves the picture: the picture never
  /// pumps in and out while exercising.
  void _zoomFor(PoseFrame frame, RepEngine engine, DateTime now) {
    final camera = _camera;
    if (!_zoomAuto || camera == null) return;
    final active = engine.phase == CoachPhase.active;
    final next = _autoZoom.next(
      frame,
      camera,
      now,
      widget.exercise.requiredPoints(_side).toSet(),
    );
    if (next == null || (active && next >= camera.zoom)) return;
    debugPrint(
      '[Coach] auto zoom ${camera.zoom.toStringAsFixed(2)} -> '
      '${next.toStringAsFixed(2)}',
    );
    unawaited(camera.setZoom(next));
  }

  Future<void> _zoomBy(double factor) async {
    final camera = _camera;
    if (camera == null) return;
    setState(() => _zoomAuto = false);
    await camera.setZoom(camera.zoom * factor);
    if (mounted) setState(() {});
  }

  Future<void> _switchCamera() async {
    final camera = _camera;
    if (camera == null) return;
    setState(() => _frame = null);
    _smoother.reset();
    try {
      await camera.switchLens();
    } on CameraException catch (e) {
      debugPrint('[Coach] camera switch failed: $e');
    }
    if (mounted) setState(() {});
  }

  void _apply(List<Cue> cues) {
    cues.forEach(_speak);
    final engine = _engine;
    if (engine != null && engine.repEvents != _seenReps) {
      _seenReps = engine.repEvents;
      _flashUntil = DateTime.now().add(const Duration(milliseconds: 900));
      Future.delayed(const Duration(milliseconds: 950), () {
        if (mounted) setState(() {});
      });
    }
    if (_engine?.phase == CoachPhase.done) {
      _finish();
      return;
    }
    setState(() {});
  }

  Future<void> _stopCamera() async {
    _ticker?.cancel();
    _ticker = null;
    final camera = _camera;
    _camera = null;
    _upright.stop();
    await camera?.close();
    unawaited(WakelockPlus.disable());
  }

  Future<void> _finish() async {
    if (_stage == _Stage.summary) return;
    setState(() => _stage = _Stage.summary);
    await _stopCamera();
  }

  CoachResult? get _result {
    final e = _engine;
    if (e == null || e.totalReps == 0) return null;
    final finished = e.phase == CoachPhase.done;
    final started = e.startedAt ?? e.lastSeenAt;
    return CoachResult(
      exercise: widget.exercise.id,
      side: _side,
      setsPlanned: widget.sets,
      repsPlanned: widget.reps,
      holdSeconds: widget.holdSeconds,
      reps: e.totalReps,
      goodReps: e.goodReps,
      setsDone: finished ? e.sets : e.set - 1 + (e.repsInSet >= e.reps ? 1 : 0),
      finished: finished,
      bestRom: e.bestRom,
      pain: _pain,
      records: List.of(e.records),
      corrections: Map.of(e.corrections),
      startedAt: started,
      duration: e.lastSeenAt.difference(started),
    );
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _camera?.close();
    WakelockPlus.disable();
    _tts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Back during a session shows the summary; back on the summary keeps
    // the result, so a session is never lost by accident
    final canPop =
        _stage == _Stage.intro || (_stage == _Stage.live && _result == null);
    return PopScope(
      canPop: canPop,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_stage == _Stage.live) {
          _finish();
        } else if (_stage == _Stage.summary) {
          Get.back(result: _result);
        }
      },
      child: switch (_stage) {
        _Stage.intro => _intro(),
        _Stage.live => _live(),
        _Stage.summary => _summary(),
      },
    );
  }

  // --- Intro ---

  Widget _intro() {
    final e = widget.exercise;
    final limb = e.isArm
        ? 'Which arm?'.tr
        : e.bothSides
        ? 'Which side is towards the phone?'.tr
        : 'Which leg?'.tr;
    final dose = [
      '@sets sets × @reps reps'.trParams({
        'sets': '${widget.sets}',
        'reps': '${widget.reps}',
      }),
      if (widget.holdSeconds > 0)
        'hold @seconds s'.trParams({'seconds': '${widget.holdSeconds}'}),
    ].join(' · ');
    return Scaffold(
      appBar: AppPageHeader(
        title: widget.title.tr,
        subtitle: 'Exercise with the camera'.tr,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        children: [
          if (ExerciseDemo.of(e.id) case final demo?) ...[
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Do it like this'.tr,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  SizedBox(
                    height: 190,
                    width: double.infinity,
                    child: ExerciseDemoView(demo: demo),
                  ),
                  Text(
                    'The phone should see you like this.'.tr,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          AppCard(
            child: Row(
              children: [
                const AppIconTile(AppIcons.camera, size: 44),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    dose,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          AppSectionTitle('Before you start'.tr),
          const SizedBox(height: 8),
          for (final (i, step) in e.setup.indexed) _Step(i + 1, step.tr),
          const SizedBox(height: 12),
          AppField(
            label: limb,
            child: AppSegmentedControl(
              labels: ['Left'.tr, 'Right'.tr],
              selectedIndex: _side.index,
              onChanged: (i) => setState(() => _side = BodySide.values[i]),
            ),
          ),
          const SizedBox(height: 16),
          AppNotice(
            icon: const AppIcon(
              AppIcons.shield,
              size: 20,
              color: AppColors.warning,
            ),
            text:
                'Stop at once if you feel sharp pain. The camera only guides you; it does not replace your physiotherapist. Nothing is recorded or sent.'
                    .tr,
          ),
        ],
      ),
      bottomNavigationBar: AppBottomBar(
        child: AppButton(
          'Start camera'.tr,
          icon: AppIcons.camera,
          onPressed: _start,
        ),
      ),
    );
  }

  // --- Live ---

  Widget _live() => CoachLiveView(
    engine: _engine!,
    exercise: widget.exercise,
    side: _side,
    title: widget.title,
    controller: _camera?.controller,
    frame: _frame,
    cameraError: _cameraError,
    voiceOn: _voiceOn,
    flash: DateTime.now().isBefore(_flashUntil) && _engine!.totalReps > 0,
    text: _text,
    onStop: _result == null ? () => Get.back() : _finish,
    onToggleVoice: () {
      setState(() => _voiceOn = !_voiceOn);
      if (!_voiceOn) _tts.stop();
    },
    onSkipRest: () => setState(_engine!.skipRest),
    screenUp: _upright.screenUp,
    zoom: _camera?.zoom ?? 1,
    zoomAuto: _zoomAuto,
    canZoom: (_camera?.maxZoom ?? 1) > (_camera?.minZoom ?? 1),
    onZoomIn: () => _zoomBy(1.25),
    onZoomOut: () => _zoomBy(1 / 1.25),
    onZoomAuto: () => setState(() => _zoomAuto = true),
    onSwitchCamera: (_camera?.canSwitch ?? false) ? _switchCamera : null,
  );

  // --- Summary ---

  Widget _summary() {
    final e = _engine!;
    final result = _result;
    final rom = e.bestRom;
    return Scaffold(
      appBar: AppPageHeader(title: widget.title.tr, showBack: false),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  e.phase == CoachPhase.done
                      ? 'Well done! All sets finished'.tr
                      : 'Session stopped'.tr,
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 14),
                _SummaryRow('Reps done'.tr, '${e.totalReps}'),
                _SummaryRow('With good form'.tr, '${e.goodReps}'),
                if (rom != null)
                  _SummaryRow(
                    'Best @what'.trParams({
                      'what': widget.exercise.romLabel.tr,
                    }),
                    '${rom.round()}°',
                  ),
              ],
            ),
          ),
          if (widget.askPain && result != null) ...[
            const SizedBox(height: 16),
            AppField(
              label: 'Pain during exercise (0–10)'.tr,
              child: AppPainScale(
                value: _pain,
                onChanged: (v) => setState(() => _pain = _pain == v ? null : v),
              ),
            ),
          ],
          const SizedBox(height: 12),
          if (widget.askPain && result != null) ...[
            Text(
              'This session is saved for your doctor.'.tr,
              style: const TextStyle(fontSize: 13, color: AppColors.body),
            ),
            const SizedBox(height: 4),
          ],
          Text(
            'Angles from the camera are approximate.'.tr,
            style: const TextStyle(fontSize: 12, color: AppColors.muted),
          ),
        ],
      ),
      bottomNavigationBar: AppBottomBar(
        child: AppButton(
          result != null && widget.askPain ? 'Save and close'.tr : 'Close'.tr,
          icon: AppIcons.check,
          onPressed: () => Get.back(result: _result),
        ),
      ),
    );
  }
}

class _Step extends StatelessWidget {
  final int number;
  final String text;

  const _Step(this.number, this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 26,
            height: 26,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
            ),
            child: Text(
              '$number',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 15,
                height: 1.4,
                color: AppColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;

  const _SummaryRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 15, color: AppColors.body),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}
