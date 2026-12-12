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
      startDate: ModelParsers.dateTime(
        json['start_date'],
        fallback: DateTime.now(),
      ),
      endDate: ModelParsers.dateTimeOrNull(json['end_date']),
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
      date: ModelParsers.dateTime(json['log_date'], fallback: DateTime.now()),
      pain: ModelParsers.intOrNull(json['pain']),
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
