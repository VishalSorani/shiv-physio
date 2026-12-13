import 'dart:math' as math;

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

import 'coach_exercise.dart';
import 'pose_camera.dart' show Median3;

/// Where the coached session is.
enum CoachPhase {
  /// Waiting until the body is in view and in the start position.
  setup,

  /// Counting down before a set.
  countdown,

  /// Counting reps.
  active,

  /// Rest between sets.
  rest,

  /// All sets finished.
  done,
}

/// Where the patient is within one rep, for the screen.
enum RepStage { waiting, up, hold, down }

/// Something to say: a text key for `.tr`, with optional values.
class Cue {
  final String key;
  final Map<String, String> params;

  /// Counts, holds and phase changes: always said, after what is being said.
  final bool important;

  /// Cuts off what is being said (a new phase).
  final bool interrupt;

  const Cue(
    this.key, {
    this.params = const {},
    this.important = false,
    this.interrupt = false,
  });

  @override
  String toString() => params.isEmpty ? key : '$key $params';
}

/// One counted rep, kept for the doctor.
class RepRecord {
  final int set;

  /// Range of motion reached, in degrees.
  final double? rom;
  final bool good;
  final bool fast;

  /// Corrections given during the rep (text keys).
  final List<String> issues;
  final double seconds;

  /// Time for the way up and the way down, in seconds.
  final double? upSeconds;
  final double? downSeconds;

  const RepRecord({
    this.upSeconds,
    this.downSeconds,
    required this.set,
    required this.rom,
    required this.good,
    required this.fast,
    required this.issues,
    required this.seconds,
  });

  Map<String, dynamic> toJson() => {
    'set': set,
    if (rom != null) 'rom': double.parse(rom!.toStringAsFixed(1)),
    'good': good,
    'fast': fast,
    'issues': issues,
    'seconds': double.parse(seconds.toStringAsFixed(1)),
    if (upSeconds != null) 'up': double.parse(upSeconds!.toStringAsFixed(1)),
    if (downSeconds != null)
      'down': double.parse(downSeconds!.toStringAsFixed(1)),
  };
}

/// Counts reps and coaches form from the body points of each camera frame,
/// the way a physiotherapist would: tells the patient what to do when they
/// wait, slows them down, corrects their form and counts out loud.
/// No camera or widgets here: give it poses and the time.
class RepEngine {
  final CoachExercise exercise;
  final BodySide side;
  final int sets;
  final int reps;
  final int holdSeconds;
  final Duration restTime;

  RepEngine({
    required this.exercise,
    required this.side,
    required this.sets,
    required this.reps,
    this.holdSeconds = 0,
    this.restTime = const Duration(seconds: 20),
  });

  static const double _minLikelihood = 0.5;
  static const double _smoothing = 0.6; // Weight of the newest angle
  final Median3 _angleMedian = Median3();

  /// Waiting this long at rest gets a prompt to move.
  static const Duration idlePrompt = Duration(seconds: 4);
  static const Duration _idleRepeat = Duration(seconds: 7);

  CoachPhase _phase = CoachPhase.setup;
  CoachPhase get phase => _phase;

  int _set = 1;
  int get set => _set;
  int _repsInSet = 0;
  int get repsInSet => _repsInSet;
  int _totalReps = 0;
  int get totalReps => _totalReps;
  int _goodReps = 0;
  int get goodReps => _goodReps;

  /// Goes up by one at each counted rep, for a short flash on screen.
  int _repEvents = 0;
  int get repEvents => _repEvents;
  bool _lastRepGood = true;
  bool get lastRepGood => _lastRepGood;

  /// Every counted rep, in order.
  final List<RepRecord> records = [];

  /// How often each correction came up, once per rep or attempt.
  final Map<String, int> corrections = {};

  /// When the first set started, and the last frame seen.
  DateTime? _startedAt;
  DateTime? get startedAt => _startedAt;
  DateTime get lastSeenAt => _now;

  final Set<String> _issuesInRep = {};

  /// Best range of motion of a counted rep, in degrees.
  double? _bestRom;
  double? get bestRom => _bestRom;

  /// Smoothed rep angle, or null when the joint is not seen.
  double? _angle;
  double? get angle => _angle;
  double? get rom => _angle == null ? null : exercise.rom(_angle!);

  /// How far into the rep, 0 at rest and 1 at the top.
  double get progress =>
      _angle == null ? 0 : exercise.progress(_angle!).clamp(0.0, 1.2);

  /// Seconds left of the hold at the top, while holding.
  int? _holdLeft;
  int? get holdLeft => _holdLeft;

  /// Seconds left of the countdown or the rest.
  int? _timerLeft;
  int? get timerLeft => _timerLeft;

  /// What the patient should do now, as a text key (with [statusParams]).
  String _status = 'Get into position';
  String get status => _status;
  Map<String, String> _statusParams = const {};
  Map<String, String> get statusParams => _statusParams;

  /// A second, smaller line: how to do it, or a calm word.
  String? _hint;
  String? get hint => _hint;

  /// True while the status is a correction (shown in red).
  bool _warning = false;
  bool get warning => _warning;

  /// Body points of the rep joint and rules that are not seen well.
  Set<PoseLandmarkType> _missing = {};
  Set<PoseLandmarkType> get missing => _missing;

  /// Rules broken in this frame, for colouring the joints.
  final Set<FormRule> _broken = {};
  Set<FormRule> get broken => _broken;

  bool get inView => _missing.isEmpty;

  Pose? _pose;
  DateTime _now = DateTime(0);

  /// A correction stays on screen at least this long.
  DateTime _warningUntil = DateTime(0);

  // Rep state
  bool _atTop = false;
  bool _moving = false;
  double _maxProgress = 0;
  double? _bestAngleInRep;
  bool _badForm = false;
  bool _fast = false;
  DateTime? _upStartAt;
  DateTime? _downStartAt;
  DateTime? _lastGainAt;
  DateTime? _holdStart;
  bool _holdDone = false;
  DateTime? _sagSince;
  bool _shortHoldSaid = false;
  int _downToldInSet = 0;

  // Speed of the movement over the last moment, progress per second
  // (negative on the way down). Measured over a window, because single
  // frames jitter.
  double _speed = 0;
  final List<(DateTime, double)> _recent = [];
  static const Duration _speedWindow = Duration(milliseconds: 450);
  double _fastestUp = 0;
  double _fastestDown = 0;
  double? _upSeconds;

  // Waiting
  DateTime? _restSince;
  DateTime? _nextIdlePrompt;
  int _idlePrompts = 0;

  // Timers
  DateTime? _inViewSince;
  DateTime? _outOfViewSince;
  DateTime? _timerEnd;
  final Map<FormRule, DateTime> _brokenSince = {};
  bool _briefed = false;
  bool _setupSaid = false;
  bool _restWarned = false;

  // Cue pacing
  DateTime? _lastCorrectionAt;
  DateTime? _lastImportantAt;
  final Map<String, DateTime> _lastSaid = {};

  /// Feed one camera frame. Returns what to say, if anything.
  List<Cue> update(Pose? pose, DateTime now) {
    _now = now;
    final cues = <Cue>[];
    _readPose(pose);

    switch (_phase) {
      case CoachPhase.setup:
        _setup(now, cues);
      case CoachPhase.countdown:
        _countdown(now, cues);
      case CoachPhase.active:
        _active(now, cues);
      case CoachPhase.rest:
        _rest(now, cues);
      case CoachPhase.done:
        break;
    }
    return _paced(cues, now);
  }

  /// Skip the rest between sets.
  void skipRest() {
    if (_phase == CoachPhase.rest) _timerEnd = DateTime(0);
  }

  void _readPose(Pose? pose) {
    _pose = pose;
    final needed = exercise.requiredPoints(side);
    final points = pose?.landmarks ?? const {};
    _missing = {
      for (final t in needed)
        if ((points[t]?.likelihood ?? 0) < _minLikelihood) t,
    };
    _broken.clear();
    final joint = exercise.repJoint(side);
    if (pose == null || joint.needs.any(_missing.contains)) {
      _angle = null;
      _angleMedian.clear();
      return;
    }
    // One wrong frame is dropped, then smoothed
    final raw = _angleMedian.add(joint.angle(points)!);
    _angle = _angle == null ? raw : _angle! + _smoothing * (raw - _angle!);
  }

  // --- Setup ---

  /// What keeps the camera from seeing the exercise, as a text key.
  String? _viewProblem() {
    final pose = _pose;
    final needed = exercise.requiredPoints(side);
    if (pose == null || _missing.length >= needed.length - 1) {
      return 'Come in front of the camera';
    }
    bool missing(List<String> parts) =>
        _missing.any((t) => parts.any(t.name.contains));
    if (missing(['Knee', 'Ankle'])) return 'Step back so your legs can be seen';
    if (missing(['Hip'])) return 'Step back so your hips can be seen';
    if (missing(['Elbow', 'Wrist'])) return 'Move so your arm can be seen';
    if (missing(['Shoulder'])) return 'Move so your shoulders can be seen';

    // Facing the right way: shoulders look wide from the front, narrow
    // from the side
    final p = pose.landmarks;
    final ls = p[PoseLandmarkType.leftShoulder];
    final rs = p[PoseLandmarkType.rightShoulder];
    final lh = p[PoseLandmarkType.leftHip];
    final rh = p[PoseLandmarkType.rightHip];
    // Lying down, the shoulders seen from the floor say nothing about the
    // way the patient faces: checked only when upright
    final upright =
        exercise.position == StartPosition.standing ||
        exercise.position == StartPosition.sitting;
    if (upright && ls != null && rs != null && lh != null && rh != null) {
      final width = _dist(ls.x, ls.y, rs.x, rs.y);
      final torso = _dist(
        (ls.x + rs.x) / 2,
        (ls.y + rs.y) / 2,
        (lh.x + rh.x) / 2,
        (lh.y + rh.y) / 2,
      );
      if (torso > 0) {
        final ratio = width / torso;
        if (exercise.view == CameraView.side && ratio > 0.45) {
          return 'Turn your side to the phone';
        }
        if (exercise.view == CameraView.front && ratio < 0.4) {
          return 'Face the phone';
        }
      }
    }
    return null;
  }

  static double _dist(double x1, double y1, double x2, double y2) =>
      math.sqrt((x1 - x2) * (x1 - x2) + (y1 - y2) * (y1 - y2));

  /// Lying needs the trunk flat, sitting and standing need it upright.
  bool _inStartPosition() {
    final p = _pose?.landmarks;
    if (p == null) return false;
    final s =
        p[CoachExercise.pick(
          side,
          PoseLandmarkType.leftShoulder,
          PoseLandmarkType.rightShoulder,
        )];
    final h =
        p[CoachExercise.pick(
          side,
          PoseLandmarkType.leftHip,
          PoseLandmarkType.rightHip,
        )];
    if (s == null || h == null) return false;
    final flat = (s.x - h.x).abs() > (s.y - h.y).abs();
    final atRest = exercise.timed || progress < 0.3;
    final placed = switch (exercise.position) {
      StartPosition.lying => flat,
      StartPosition.any => true,
      _ => !flat,
    };
    return placed && atRest;
  }

  String get _positionCue =>
      exercise.positionCue ??
      switch (exercise.position) {
        StartPosition.lying => 'Lie down on your back',
        StartPosition.sitting => 'Sit on the chair',
        StartPosition.standing => 'Stand with your arms by your side',
        StartPosition.any => 'Get into position',
      };

  void _setup(DateTime now, List<Cue> cues) {
    // Said once at the start, for patients who do not read: where the phone
    // goes and how to lie, sit or stand
    if (!_setupSaid) {
      _setupSaid = true;
      cues.add(Cue(exercise.setup[0], important: true));
      cues.add(Cue(exercise.setup[1], important: true));
    }
    final problem = _viewProblem();
    if (problem != null) {
      _inViewSince = null;
      _setStatus(problem, warning: true, hint: exercise.setup.first);
      cues.add(Cue(problem));
      return;
    }
    if (!_inStartPosition()) {
      _inViewSince = null;
      _setStatus(_positionCue, warning: true, hint: exercise.setup[1]);
      cues.add(Cue(_positionCue));
      return;
    }
    // A timed hold starts from the right position: say what is wrong now,
    // not after the countdown
    if (exercise.timed) {
      for (final rule in exercise.rules) {
        if (rule.check(_pose!.landmarks, side) == false) {
          _inViewSince = null;
          _broken.add(rule);
          _setStatus(rule.cue, warning: true, hint: exercise.setup[1]);
          cues.add(Cue(rule.cue));
          return;
        }
      }
    }
    _inViewSince ??= now;
    _setStatus('Good. Hold still');
    if (now.difference(_inViewSince!) >= const Duration(milliseconds: 1200)) {
      _startCountdown(now, cues);
    }
  }

  void _startCountdown(DateTime now, List<Cue> cues) {
    _phase = CoachPhase.countdown;
    // The first time there is time to hear how to do it
    final seconds = _briefed ? 3 : 7;
    _timerEnd = now.add(Duration(seconds: seconds));
    _timerLeft = seconds;
    if (!_briefed) {
      _briefed = true;
      _setStatus('Get ready', hint: exercise.brief);
      cues.add(Cue(exercise.brief, important: true, interrupt: true));
    } else {
      _setStatus('Set @set. Get ready', params: {'set': '$_set'});
      cues.add(
        Cue(
          'Set @set. Get ready',
          params: {'set': '$_set'},
          important: true,
          interrupt: true,
        ),
      );
    }
  }

  void _countdown(DateTime now, List<Cue> cues) {
    final left = _timerEnd!.difference(now);
    _timerLeft = (left.inMilliseconds / 1000).ceil().clamp(0, 99);
    if (left > Duration.zero) return;
    _timerLeft = null;
    _phase = CoachPhase.active;
    _startedAt ??= now;
    _resetRep();
    _downToldInSet = 0;
    _idlePrompts = 0;
    _restSince = now;
    _nextIdlePrompt = now.add(idlePrompt);
    _setStatus(exercise.upCue);
    cues.add(Cue(exercise.upCue, important: true));
  }

  // --- Rest ---

  void _rest(DateTime now, List<Cue> cues) {
    final left = _timerEnd!.difference(now);
    _timerLeft = (left.inMilliseconds / 1000).ceil().clamp(0, 999);
    if (!_restWarned && left <= const Duration(seconds: 5)) {
      _restWarned = true;
      cues.add(const Cue('Get ready for the next set', important: true));
    }
    if (left > Duration.zero) return;
    _timerLeft = null;
    _set++;
    _repsInSet = 0;
    _phase = CoachPhase.setup;
    _inViewSince = null;
  }

  // --- Reps ---

  void _active(DateTime now, List<Cue> cues) {
    if (exercise.timed) {
      _activeTimed(now, cues);
      return;
    }
    if (_angle == null) {
      _outOfViewSince ??= now;
      if (now.difference(_outOfViewSince!) > const Duration(seconds: 1)) {
        final problem =
            _viewProblem() ?? 'Move so your whole body is on the screen';
        _setStatus(problem, warning: true);
        cues.add(Cue(problem));
      }
      _recent.clear();
      _speed = 0;
      return;
    }
    _outOfViewSince = null;
    final p = exercise.progress(_angle!);
    _updateSpeed(p, now);
    _checkRules(now, cues);

    if (p > _maxProgress + 0.03) _lastGainAt = now;
    if (p > _maxProgress) {
      _maxProgress = p;
      _bestAngleInRep = _angle;
    }

    if (!_atTop) {
      _goingUp(p, now, cues);
    } else {
      _fromTop(p, now, cues);
    }
  }

  /// Hold time of a timed exercise: the doctor's, or 5 seconds.
  int get _timedHold => holdSeconds > 0 ? holdSeconds : 5;

  /// Relax between holds of a timed exercise.
  static const Duration _relax = Duration(seconds: 3);
  DateTime? _relaxUntil;

  /// A timed hold: position right, "tighten", count the hold, "relax".
  void _activeTimed(DateTime now, List<Cue> cues) {
    if (_angle == null) {
      _outOfViewSince ??= now;
      if (now.difference(_outOfViewSince!) > const Duration(seconds: 1)) {
        final problem =
            _viewProblem() ?? 'Move so your whole body is on the screen';
        _setStatus(problem, warning: true);
        cues.add(Cue(problem));
        // A hold the camera did not see is started again
        if (_holdStart != null) {
          _holdStart = null;
          _holdLeft = null;
          _atTop = false;
        }
      }
      return;
    }
    _outOfViewSince = null;
    _checkRules(now, cues);

    if (_relaxUntil != null) {
      if (now.isBefore(_relaxUntil!)) return;
      _relaxUntil = null;
    }

    final hold = _timedHold;
    if (_holdStart == null) {
      // The position must be right before tightening
      for (final rule in exercise.rules) {
        if (rule.check(_pose!.landmarks, side) == false) {
          _broken.add(rule);
          _correct(rule.cue, cues);
          return;
        }
      }
      _holdStart = now;
      _upStartAt = now;
      _atTop = true;
      _holdLeft = hold;
      _setStatus(exercise.upCue);
      cues.add(Cue(exercise.upCue, important: true));
      return;
    }

    // Position lost during the hold (corrected by the rule check): the hold
    // starts again once it is right
    if (_badForm) {
      _badForm = false;
      _holdStart = null;
      _holdLeft = null;
      _atTop = false;
      return;
    }

    final held = now.difference(_holdStart!).inMilliseconds / 1000;
    final left = (hold - held).ceil().clamp(0, hold);
    if (left != _holdLeft && left > 0 && hold <= 10) {
      cues.add(Cue('$left', important: true));
    }
    _holdLeft = left;
    if (held < hold) return;

    cues.add(Cue(exercise.downCue, important: true));
    _bestAngleInRep = _angle;
    _upSeconds = held;
    _relaxUntil = now.add(_relax);
    _countRep(now, cues);
    if (_phase == CoachPhase.active) {
      _setStatus(exercise.downCue, hint: 'Breathe normally and relax');
    }
  }

  void _updateSpeed(double raw, DateTime now) {
    // Only movement inside the exercise's range counts: a patient who sits
    // with the feet far back starts well below "rest", which is not speed
    final p = raw.clamp(0.0, 1.0);
    _recent.add((now, p));
    while (_recent.length > 2 &&
        now.difference(_recent.first.$1) > _speedWindow) {
      _recent.removeAt(0);
    }
    final span = now.difference(_recent.first.$1).inMilliseconds / 1000;
    // Too short a window says nothing reliable yet
    _speed = span < 0.3 ? 0 : (p - _recent.first.$2) / span;
    if (_moving && !_atTop && _speed > _fastestUp) _fastestUp = _speed;
    if (_atTop && -_speed > _fastestDown) _fastestDown = -_speed;
  }

  /// A full range in less than half of [seconds] is too fast; a normal,
  /// calm pace never is.
  static double _limit(double seconds) => 2 / seconds;

  /// Where the patient is within the rep.
  RepStage get stage {
    if (_phase != CoachPhase.active) return RepStage.waiting;
    if (exercise.timed) {
      return _holdStart != null ? RepStage.hold : RepStage.waiting;
    }
    if (_atTop) {
      return holdSeconds > 0 && !_holdDone ? RepStage.hold : RepStage.down;
    }
    return _moving ? RepStage.up : RepStage.waiting;
  }

  void _goingUp(double p, DateTime now, List<Cue> cues) {
    if (!_moving) {
      if (p >= 0.15) {
        _moving = true;
        _upStartAt = now;
        _lastGainAt = now;
        _restSince = null;
        _idlePrompts = 0;
        if (!_warning) _setStatus(exercise.upCue);
      } else {
        _waiting(now, cues);
        return;
      }
    }

    // Too quick on the way up
    if (_speed > _limit(exercise.minUpSeconds) && p > 0.3 && p < 0.85) {
      _fast = true;
      _correct('Slowly. Do not hurry', cues);
    }

    if (p >= 0.85) {
      _atTop = true;
      final up = now.difference(_upStartAt ?? now).inMilliseconds / 1000;
      _upSeconds = up;
      // 70% of the range in under a third of the time
      if (up < exercise.minUpSeconds * 0.3) {
        _fast = true;
        _correct('Slowly. Do not hurry', cues);
      }
      if (holdSeconds > 0) {
        _holdStart = now;
        _holdLeft = holdSeconds;
        _setStatus('Hold there');
        cues.add(const Cue('Hold there', important: true));
      } else if (_downToldInSet < 2) {
        _downToldInSet++;
        _setStatus(exercise.downCue);
        cues.add(Cue(exercise.downCue, important: true));
      } else {
        _setStatus(exercise.downCue);
      }
      return;
    }

    if (p <= 0.1) {
      // Came back without reaching the top
      if (_maxProgress >= 0.3) {
        _correct(exercise.shortCue, cues);
      }
      _resetRep();
      _restSince = now;
      _nextIdlePrompt = now.add(idlePrompt);
      return;
    }

    // Stuck part of the way up
    if (p >= 0.3 &&
        _lastGainAt != null &&
        now.difference(_lastGainAt!) > const Duration(milliseconds: 1500)) {
      _correct(exercise.shortCue, cues);
    }
  }

  /// At rest and not moving: after a few seconds, tell them what to do.
  void _waiting(DateTime now, List<Cue> cues) {
    _restSince ??= now;
    _nextIdlePrompt ??= now.add(idlePrompt);
    if (now.isBefore(_nextIdlePrompt!)) return;
    _nextIdlePrompt = now.add(_idleRepeat);
    _idlePrompts++;
    if (_idlePrompts >= 4) {
      _setStatus(exercise.upCue, hint: 'Take your time. Tap Stop to end.');
      if (_idlePrompts == 4) {
        cues.add(const Cue('Take your time. Tap Stop to end.'));
        return;
      }
    } else {
      _setStatus(exercise.upCue, hint: exercise.brief);
    }
    cues.add(
      Cue(
        _idlePrompts == 1 ? exercise.upCue : 'Now. @move',
        params: {'move': exercise.upCue},
        important: true,
      ),
    );
  }

  void _fromTop(double p, DateTime now, List<Cue> cues) {
    if (holdSeconds > 0 && !_holdDone) {
      // A small sag is still a hold; it breaks only when the limb comes
      // well down for a moment
      if (p >= 0.6) _sagSince = null;
      final sagging =
          p < 0.6 &&
          now.difference(_sagSince ??= now) >=
              const Duration(milliseconds: 400);
      if (!sagging && p > 0.2) {
        final held = now.difference(_holdStart!).inMilliseconds / 1000;
        final left = (holdSeconds - held).ceil().clamp(0, holdSeconds);
        if (left != _holdLeft && left > 0 && holdSeconds <= 10) {
          cues.add(Cue('$left', important: true));
        }
        _holdLeft = left;
        if (held >= holdSeconds) {
          _holdDone = true;
          _holdLeft = null;
          _setStatus(exercise.downCue);
          cues.add(Cue(exercise.downCue, important: true));
        }
      } else {
        _holdLeft = null;
        if (!_shortHoldSaid) {
          _shortHoldSaid = true;
          _correct(
            'Hold it up for @seconds seconds',
            cues,
            params: {'seconds': '$holdSeconds'},
            important: true,
          );
        }
        if (p <= 0.2) {
          _resetRep(); // Not counted without the hold
          _restSince = now;
          _nextIdlePrompt = now.add(idlePrompt);
        }
        return;
      }
    }

    if (p < 0.7) _downStartAt ??= now;

    // Too quick on the way down: a drop, not a controlled lowering
    if (-_speed > _limit(exercise.minDownSeconds) && p > 0.2 && p < 0.7) {
      _fast = true;
      _correct(exercise.fastDownCue, cues);
    }

    if (p <= 0.2) {
      final down = now.difference(_downStartAt ?? now).inMilliseconds / 1000;
      // Half the range in under a fifth of the time
      if (down < exercise.minDownSeconds * 0.2) {
        _fast = true;
        _correct(exercise.fastDownCue, cues);
      }
      _countRep(now, cues, downSeconds: down);
    }
  }

  void _countRep(DateTime now, List<Cue> cues, {double? downSeconds}) {
    // Faster than any person can move: the camera lost the body for a
    // moment. Not a rep, and nothing to correct.
    if ((_upSeconds ?? 1) < 0.2 || (downSeconds ?? 1) < 0.06) {
      debugPrint(
        '[Coach] ignored a tracking jump: up ${_upSeconds?.toStringAsFixed(2)}s '
        'down ${downSeconds?.toStringAsFixed(2)}s',
      );
      _issuesInRep.clear();
      _resetRep();
      _setStatus(exercise.upCue);
      return;
    }
    final good = !_badForm && !_fast;
    final wasFast = _fast;
    _repsInSet++;
    _totalReps++;
    if (good) _goodReps++;
    _repEvents++;
    _lastRepGood = good;
    final rom = _bestAngleInRep == null ? null : exercise.rom(_bestAngleInRep!);
    if (rom != null && (_bestRom == null || rom > _bestRom!)) _bestRom = rom;
    records.add(
      RepRecord(
        set: _set,
        rom: rom,
        good: good,
        fast: wasFast,
        issues: _issuesInRep.toList(),
        seconds: now.difference(_upStartAt ?? now).inMilliseconds / 1000,
        upSeconds: _upSeconds,
        downSeconds: downSeconds,
      ),
    );
    // For tuning on a phone: flutter logs show every rep
    debugPrint(
      '[Coach] ${exercise.id} rep $_totalReps: '
      'rom ${rom?.toStringAsFixed(0)} up ${_upSeconds?.toStringAsFixed(2)}s '
      'down ${downSeconds?.toStringAsFixed(2)}s '
      'fastest up ${_fastestUp.toStringAsFixed(2)}/s '
      'down ${_fastestDown.toStringAsFixed(2)}/s '
      'limit up ${_limit(exercise.minUpSeconds).toStringAsFixed(2)}/s '
      'down ${_limit(exercise.minDownSeconds).toStringAsFixed(2)}/s '
      'good $good issues $_issuesInRep',
    );
    _resetRep();
    _restSince = now;
    _nextIdlePrompt = now.add(idlePrompt);

    if (_repsInSet >= reps) {
      if (_set >= sets) {
        _phase = CoachPhase.done;
        _setStatus('Well done! All sets finished');
        cues.add(
          const Cue(
            'Well done! All sets finished',
            important: true,
            interrupt: true,
          ),
        );
      } else {
        _phase = CoachPhase.rest;
        _restWarned = false;
        _timerEnd = now.add(restTime);
        _timerLeft = restTime.inSeconds;
        _setStatus('Rest', hint: 'Breathe normally and relax');
        cues.add(
          Cue('Set @set done. Rest', params: {'set': '$_set'}, important: true),
        );
      }
      return;
    }

    final n = _repsInSet, left = reps - n;
    final key = switch (null) {
      _ when left == 1 => '@count. One more',
      _ when wasFast => '@count. Next one slower',
      _ when reps >= 6 && n == reps ~/ 2 => '@count. Halfway there, keep going',
      _ when good && n % 3 == 0 => '@count. Very good',
      _ => '@count',
    };
    cues.add(Cue(key, params: {'count': '$n'}, important: true));
    _setStatus(exercise.upCue);
  }

  void _checkRules(DateTime now, List<Cue> cues) {
    final points = _pose!.landmarks;
    var anyBroken = false;
    for (final rule in exercise.rules) {
      final active = rule.onlyAtTop ? _atTop : (_moving || _atTop);
      final ok = active ? rule.check(points, side) : null;
      if (ok != false) {
        _brokenSince.remove(rule);
        continue;
      }
      _broken.add(rule);
      final since = _brokenSince.putIfAbsent(rule, () => now);
      // A check at the top waits until the patient has settled there
      final wait = rule.onlyAtTop ? 700 : 400;
      if (now.difference(since) >= Duration(milliseconds: wait)) {
        _badForm = true;
        anyBroken = true;
        _correct(rule.cue, cues);
      }
    }
    if (!anyBroken &&
        _warning &&
        _phase == CoachPhase.active &&
        now.isAfter(_warningUntil)) {
      _warning = false;
      _setStatus(_atTop ? exercise.downCue : exercise.upCue);
    }
  }

  /// A correction: shown in red and said, if the voice is free for it.
  void _correct(
    String key,
    List<Cue> cues, {
    Map<String, String> params = const {},
    bool important = false,
  }) {
    _setStatus(key, params: params, warning: true);
    _warningUntil = _now.add(const Duration(seconds: 2));
    _issuesInRep.add(key);
    cues.add(Cue(key, params: params, important: important));
  }

  void _resetRep() {
    for (final issue in _issuesInRep) {
      corrections[issue] = (corrections[issue] ?? 0) + 1;
    }
    _issuesInRep.clear();
    _fastestUp = 0;
    _fastestDown = 0;
    _upSeconds = null;
    _atTop = false;
    _moving = false;
    _maxProgress = 0;
    _bestAngleInRep = null;
    _badForm = false;
    _fast = false;
    _upStartAt = null;
    _downStartAt = null;
    _lastGainAt = null;
    _holdStart = null;
    _sagSince = null;
    _holdDone = false;
    _holdLeft = null;
    _shortHoldSaid = false;
    _brokenSince.clear();
  }

  void _setStatus(
    String key, {
    Map<String, String> params = const {},
    bool warning = false,
    String? hint,
  }) {
    _status = key;
    _statusParams = params;
    _warning = warning;
    _hint = hint;
  }

  /// Keeps the voice calm: corrections at least 2.5 s apart and 1 s after
  /// a count or phase cue, the same correction not within 6 s. Counts and
  /// phase cues are always said.
  List<Cue> _paced(List<Cue> cues, DateTime now) {
    final out = <Cue>[];
    for (final cue in cues) {
      if (!cue.important) {
        bool within(DateTime? at, int ms) =>
            at != null && now.difference(at).inMilliseconds < ms;
        if (within(_lastCorrectionAt, 2500) ||
            within(_lastImportantAt, 1000) ||
            within(_lastSaid[cue.key], 6000)) {
          continue;
        }
        _lastCorrectionAt = now;
      } else {
        _lastImportantAt = now;
      }
      _lastSaid[cue.key] = now;
      out.add(cue);
    }
    return out;
  }
}
