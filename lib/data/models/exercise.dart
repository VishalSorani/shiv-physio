import 'package:flutter/material.dart' show DateUtils;
import 'package:get/get_utils/get_utils.dart';

import 'package:intl/intl.dart';

import 'content_item.dart';
import 'model_parsers.dart';

/// An exercise the doctor gave to a patient (`public.exercise_assignments`).
class ExerciseAssignment {
  final String id;
  final String patientId;
  final String name;
  final int sets;
  final int reps;
  final int holdSeconds;
  final int perDay;
  final String? instructions;
  final String? note;
  final String? contentId;

  /// Demo video or photo, when the doctor attached one.
  final ContentItem? demo;
  final DateTime startDate;
  final DateTime? endDate;

  const ExerciseAssignment({
    required this.id,
    required this.patientId,
    required this.name,
    required this.sets,
    required this.reps,
    this.holdSeconds = 0,
    this.perDay = 1,
    this.instructions,
    this.note,
    this.contentId,
    this.demo,
    required this.startDate,
    this.endDate,
  });

  factory ExerciseAssignment.fromJson(Map<String, dynamic> json) {
    final demo = json['demo'];
    return ExerciseAssignment(
      id: (json['id'] ?? '').toString(),
      patientId: (json['patient_id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      sets: ModelParsers.intValue(json['sets'], fallback: 1),
      reps: ModelParsers.intValue(json['reps'], fallback: 1),
      holdSeconds: ModelParsers.intValue(json['hold_seconds'], fallback: 0),
      perDay: ModelParsers.intValue(json['per_day'], fallback: 1),
      instructions: ModelParsers.stringOrNull(json['instructions']),
      note: ModelParsers.stringOrNull(json['note']),
      contentId: ModelParsers.stringOrNull(json['content_id']),
      demo: demo is Map<String, dynamic> ? ContentItem.fromJson(demo) : null,
      startDate:
          ModelParsers.calendarDateOrNull(json['start_date']) ??
          DateUtils.dateOnly(DateTime.now()),
      endDate: ModelParsers.calendarDateOrNull(json['end_date']),
    );
  }

  /// "3 sets × 10 reps · hold 5 s · 2× a day"
  String get dosage {
    final parts = [
      (sets == 1 ? '@sets set × ' : '@sets sets × ').trParams({
            'sets': '$sets',
          }) +
          (reps == 1 ? '@reps rep' : '@reps reps').trParams({'reps': '$reps'}),
      if (holdSeconds > 0)
        'hold @seconds s'.trParams({'seconds': '$holdSeconds'}),
      perDay == 1
          ? 'once a day'.tr
          : '@count× a day'.trParams({'count': '$perDay'}),
    ];
    return parts.join(' · ');
  }

  /// The instructions split into steps, one per line.
  List<String> get steps => (instructions ?? '')
      .split('\n')
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .toList();

  bool isScheduledOn(DateTime day) {
    final date = DateTime(day.year, day.month, day.day);
    final start = DateTime(startDate.year, startDate.month, startDate.day);
    final end = endDate;
    if (date.isBefore(start)) return false;
    return end == null || !date.isAfter(DateTime(end.year, end.month, end.day));
  }
}

/// One completed day of an exercise (`public.exercise_logs`).
class ExerciseLog {
  final String assignmentId;
  final DateTime date;
  final int? pain;

  const ExerciseLog({
    required this.assignmentId,
    required this.date,
    this.pain,
  });

  factory ExerciseLog.fromJson(Map<String, dynamic> json) {
    return ExerciseLog(
      assignmentId: (json['assignment_id'] ?? '').toString(),
      date:
          ModelParsers.calendarDateOrNull(json['log_date']) ??
          DateUtils.dateOnly(DateTime.now()),
      pain: ModelParsers.intOrNull(json['pain']),
    );
  }
}

/// One rep of a camera session, as stored in [ExerciseSession.reps].
class SessionRep {
  final int set;
  final double? rom;
  final bool good;
  final bool fast;
  final List<String> issues;

  const SessionRep({
    required this.set,
    required this.rom,
    required this.good,
    required this.fast,
    required this.issues,
  });

  factory SessionRep.fromJson(Map<String, dynamic> json) => SessionRep(
    set: ModelParsers.intValue(json['set'], fallback: 1),
    rom: (json['rom'] as num?)?.toDouble(),
    good: ModelParsers.boolValue(json['good'], fallback: false),
    fast: ModelParsers.boolValue(json['fast'], fallback: false),
    issues: [
      for (final i in (json['issues'] as List?) ?? const []) i.toString(),
    ],
  );
}

/// One time the patient exercised with the camera coach
/// (`public.exercise_sessions`). Only numbers; no pictures.
class ExerciseSession {
  final String id;
  final String? assignmentId;
  final String exercise;
  final String side;
  final int setsPlanned;
  final int repsPlanned;
  final int holdSeconds;
  final int setsDone;
  final int repsDone;
  final int goodReps;
  final bool finished;
  final double? bestRom;
  final double? averageRom;
  final int? pain;
  final Duration duration;
  final List<SessionRep> reps;

  /// Correction (text key) → how many reps needed it.
  final Map<String, int> corrections;
  final DateTime startedAt;

  const ExerciseSession({
    required this.id,
    required this.assignmentId,
    required this.exercise,
    required this.side,
    required this.setsPlanned,
    required this.repsPlanned,
    required this.holdSeconds,
    required this.setsDone,
    required this.repsDone,
    required this.goodReps,
    required this.finished,
    required this.bestRom,
    required this.averageRom,
    required this.pain,
    required this.duration,
    required this.reps,
    required this.corrections,
    required this.startedAt,
  });

  /// Share of reps done with good form, 0–100.
  int get goodPercent =>
      repsDone == 0 ? 0 : (goodReps * 100 / repsDone).round();

  /// Corrections, most frequent first.
  List<MapEntry<String, int>> get topCorrections =>
      corrections.entries.toList()..sort((a, b) => b.value - a.value);

  factory ExerciseSession.fromJson(Map<String, dynamic> json) {
    final corrections = <String, int>{};
    final raw = json['corrections'];
    if (raw is Map) {
      for (final e in raw.entries) {
        corrections[e.key.toString()] = ModelParsers.intValue(
          e.value,
          fallback: 0,
        );
      }
    }
    return ExerciseSession(
      id: (json['id'] ?? '').toString(),
      assignmentId: ModelParsers.stringOrNull(json['assignment_id']),
      exercise: (json['exercise'] ?? '').toString(),
      side: (json['side'] ?? 'right').toString(),
      setsPlanned: ModelParsers.intValue(json['sets_planned'], fallback: 1),
      repsPlanned: ModelParsers.intValue(json['reps_planned'], fallback: 1),
      holdSeconds: ModelParsers.intValue(json['hold_seconds'], fallback: 0),
      setsDone: ModelParsers.intValue(json['sets_done'], fallback: 0),
      repsDone: ModelParsers.intValue(json['reps_done'], fallback: 0),
      goodReps: ModelParsers.intValue(json['good_reps'], fallback: 0),
      finished: ModelParsers.boolValue(json['finished'], fallback: false),
      bestRom:
          (json['best_rom'] as num?)?.toDouble() ??
          double.tryParse('${json['best_rom']}'),
      averageRom:
          (json['avg_rom'] as num?)?.toDouble() ??
          double.tryParse('${json['avg_rom']}'),
      pain: ModelParsers.intOrNull(json['pain']),
      duration: Duration(
        seconds: ModelParsers.intValue(json['duration_seconds'], fallback: 0),
      ),
      reps: [
        for (final r in (json['reps'] as List?) ?? const [])
          if (r is Map) SessionRep.fromJson(Map<String, dynamic>.from(r)),
      ],
      corrections: corrections,
      startedAt: ModelParsers.dateTime(
        json['started_at'],
        fallback: DateTime.now(),
      ).toLocal(),
    );
  }
}

/// Editable exercise on the doctor's assign screen.
class ExerciseDraft {
  /// Set when editing an exercise that is already assigned.
  final String? id;
  String name;
  int sets;
  int reps;
  int holdSeconds;
  int perDay;
  String instructions;
  String note;
  String? contentId;

  ExerciseDraft({
    this.id,
    required this.name,
    this.sets = 3,
    this.reps = 10,
    this.holdSeconds = 0,
    this.perDay = 1,
    this.instructions = '',
    this.note = '',
    this.contentId,
  });

  factory ExerciseDraft.from(ExerciseAssignment a) => ExerciseDraft(
    id: a.id,
    name: a.name,
    sets: a.sets,
    reps: a.reps,
    holdSeconds: a.holdSeconds,
    perDay: a.perDay,
    instructions: a.instructions ?? '',
    note: a.note ?? '',
    contentId: a.contentId,
  );

  ExerciseDraft copy() => ExerciseDraft(
    name: name,
    sets: sets,
    reps: reps,
    holdSeconds: holdSeconds,
    perDay: perDay,
    instructions: instructions,
    note: note,
    contentId: contentId,
  );

  Map<String, dynamic> toJson({
    required String patientId,
    required String doctorId,
    required DateTime startDate,
    DateTime? endDate,
  }) {
    final format = DateFormat('yyyy-MM-dd');
    return {
      'patient_id': patientId,
      'doctor_id': doctorId,
      'name': name.trim(),
      'sets': sets,
      'reps': reps,
      'hold_seconds': holdSeconds,
      'per_day': perDay,
      'instructions': instructions.trim().isEmpty ? null : instructions.trim(),
      'note': note.trim().isEmpty ? null : note.trim(),
      'content_id': contentId,
      'start_date': format.format(startDate),
      'end_date': endDate == null ? null : format.format(endDate),
      'is_active': true,
    };
  }

  /// Starting points for common exercises. Everything stays editable, so the
  /// doctor sets the final dosage and wording for each patient.
  static final List<ExerciseDraft> library = [
    ExerciseDraft(
      name: 'Quadriceps sets',
      holdSeconds: 5,
      perDay: 2,
      instructions:
          'Sit or lie with the leg straight.\n'
          'Tighten the thigh muscle and press the back of the knee down.\n'
          'Hold, then relax fully.',
    ),
    ExerciseDraft(
      name: 'Straight leg raise',
      holdSeconds: 5,
      perDay: 2,
      instructions:
          'Lie on your back with one knee bent and the other leg straight.\n'
          'Tighten the thigh of the straight leg.\n'
          'Lift it to the height of the bent knee and hold.\n'
          'Lower slowly.',
    ),
    ExerciseDraft(
      name: 'Sit to stand',
      sets: 2,
      reps: 8,
      perDay: 2,
      instructions:
          'Sit on a firm chair with your feet flat, a little apart.\n'
          'Lean forward and stand up fully, using your legs.\n'
          'Sit back down slowly.',
    ),
    ExerciseDraft(
      name: 'Shoulder abduction',
      sets: 2,
      reps: 10,
      perDay: 2,
      instructions:
          'Stand or sit tall with your arms by your side.\n'
          'Lift one straight arm out to the side up to shoulder height.\n'
          'Lower it slowly.',
    ),
    ExerciseDraft(
      name: 'Shoulder flexion',
      sets: 2,
      reps: 10,
      perDay: 2,
      instructions:
          'Stand tall with your arms by your side.\n'
          'Keep the elbow straight and lift the arm forward and up.\n'
          'Lower it slowly.',
    ),
    ExerciseDraft(
      name: 'Shoulder extension',
      sets: 2,
      reps: 10,
      perDay: 2,
      instructions:
          'Stand tall with your arms by your side.\n'
          'Keep the elbow straight and take the arm straight back.\n'
          'Bring it back slowly.',
    ),
    ExerciseDraft(
      name: 'Lying shoulder flexion',
      sets: 2,
      reps: 10,
      perDay: 2,
      instructions:
          'Lie on your back with your arms by your side.\n'
          'Keep the elbow straight and lift the arm up and over towards your head.\n'
          'Bring it back slowly.',
    ),
    ExerciseDraft(
      name: 'Lying shoulder abduction',
      sets: 2,
      reps: 10,
      perDay: 2,
      instructions:
          'Lie on your back with your arms by your side.\n'
          'Keep the elbow straight and move the arm out to the side along the bed.\n'
          'Bring it back slowly.',
    ),
    ExerciseDraft(
      name: 'Heel slides',
      sets: 2,
      reps: 15,
      perDay: 2,
      instructions:
          'Lie on your back with both legs straight.\n'
          'Slide one heel towards your hip, bending the knee.\n'
          'Slide it back slowly.',
    ),
    ExerciseDraft(
      name: 'Hamstring stretch',
      sets: 3,
      reps: 1,
      holdSeconds: 30,
      instructions:
          'Sit with one leg straight in front of you.\n'
          'Lean forward from the hips until you feel a gentle stretch.\n'
          'Hold without bouncing.',
    ),
    ExerciseDraft(
      name: 'Wall squat',
      sets: 2,
      reps: 8,
      holdSeconds: 5,
      instructions:
          'Stand with your back against a wall, feet a little forward.\n'
          'Slide down a short way, keeping the knees over the feet.\n'
          'Hold, then slide back up.',
    ),
    ExerciseDraft(
      name: 'Glute bridge',
      holdSeconds: 3,
      instructions:
          'Lie on your back with both knees bent.\n'
          'Tighten the buttocks and lift the hips.\n'
          'Hold, then lower slowly.',
    ),
    ExerciseDraft(
      name: 'Pelvic tilt',
      holdSeconds: 5,
      perDay: 2,
      instructions:
          'Lie on your back with both knees bent.\n'
          'Tighten the stomach and flatten the lower back to the floor.\n'
          'Hold, then relax.',
    ),
    ExerciseDraft(
      name: 'Chin tucks',
      sets: 2,
      holdSeconds: 5,
      perDay: 2,
      instructions:
          'Sit tall and look straight ahead.\n'
          'Draw the chin straight back without tilting the head.\n'
          'Hold, then relax.',
    ),
    ExerciseDraft(
      name: 'Shoulder blade squeeze',
      holdSeconds: 5,
      perDay: 2,
      instructions:
          'Sit or stand tall with arms by your side.\n'
          'Squeeze the shoulder blades together and down.\n'
          'Hold, then relax.',
    ),
    ExerciseDraft(
      name: 'Calf raise',
      sets: 3,
      reps: 12,
      instructions:
          'Stand holding a chair or wall for balance.\n'
          'Rise up on your toes.\n'
          'Lower the heels slowly.',
    ),
  ];
}
