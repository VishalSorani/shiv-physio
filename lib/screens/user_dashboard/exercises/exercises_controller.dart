import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '/data/base_class/base_controller.dart';
import '/data/models/exercise.dart';
import '/data/modules/exercise_repository.dart';
import '/screens/user_dashboard/exercises/exercise_detail_screen.dart';
import '/pose_coach/coach_exercise.dart';
import '/pose_coach/coach_screen.dart';

/// The patient's home exercises and daily check-ins.
class ExercisesController extends BaseController {
  static const String contentId = 'exercises_content';
  static const String summaryId = 'exercises_summary';
  static const String detailId = 'exercise_detail';

  final ExerciseRepository _repository;

  ExercisesController(this._repository);

  // Tabs
  static List<String> get tabs => ['Today'.tr, 'This week'.tr, 'All'.tr];
  int _tabIndex = 0;
  int get tabIndex => _tabIndex;

  List<ExerciseAssignment> _exercises = [];
  List<ExerciseAssignment> get exercises => _exercises;

  /// Done days per exercise id, for the current week.
  Map<String, Set<DateTime>> _doneDays = {};

  bool _loading = true;
  bool get loading => _loading;

  bool _failed = false;
  bool get failed => _failed;

  DateTime get _today => DateUtils.dateOnly(DateTime.now());
  DateTime get _weekStart =>
      DateUtils.addDaysToDate(_today, 1 - _today.weekday);

  /// Monday to Sunday of the current week.
  List<DateTime> get weekDays =>
      List.generate(7, (i) => DateUtils.addDaysToDate(_weekStart, i));

  List<ExerciseAssignment> get todayExercises =>
      _exercises.where((e) => e.isScheduledOn(_today)).toList();

  int get todayTotal => todayExercises.length;
  int get todayDone => todayExercises.where(isDoneToday).length;
  double get todayProgress => todayTotal == 0 ? 0 : todayDone / todayTotal;

  bool isDoneToday(ExerciseAssignment e) => isDoneOn(e, _today);

  bool isDoneOn(ExerciseAssignment e, DateTime day) =>
      _doneDays[e.id]?.contains(DateUtils.dateOnly(day)) ?? false;

  int doneThisWeek(ExerciseAssignment e) => _doneDays[e.id]?.length ?? 0;

  // Detail screen
  ExerciseAssignment? _selected;
  ExerciseAssignment? get selected => _selected;
  int? _pain;
  int? get pain => _pain;
  bool _saving = false;
  bool get saving => _saving;

  @override
  void onInit() {
    super.onInit();
    trackScreenView('user_exercises_screen');
    load();
  }

  Future<void> load() async {
    _failed = false;
    try {
      await handleAsyncOperation(() async {
        final results = await Future.wait([
          _repository.getMyExercises(),
          _repository.getMyLogs(from: _weekStart),
        ]);
        _exercises = results[0] as List<ExerciseAssignment>;
        _doneDays = {};
        for (final log in results[1] as List<ExerciseLog>) {
          _doneDays
              .putIfAbsent(log.assignmentId, () => {})
              .add(DateUtils.dateOnly(log.date));
        }
      }, showLoading: false);
    } catch (_) {
      _failed = true; // Already reported by handleAsyncOperation
    } finally {
      _loading = false;
      update([contentId, summaryId]);
    }
  }

  void onTabChanged(int index) {
    _tabIndex = index;
    update([contentId]);
  }

  void onExerciseTap(ExerciseAssignment exercise) {
    _selected = exercise;
    _pain = null;
    Get.to(() => const ExerciseDetailScreen());
  }

  void onPainSelected(int value) {
    _pain = _pain == value ? null : value;
    update([detailId]);
  }

  Future<void> onMarkDone() async {
    final exercise = _selected;
    if (exercise == null || _saving) return;
    _saving = true;
    update([detailId]);
    try {
      await _setDone(exercise, true, pain: _pain);
      Get.back();
    } finally {
      _saving = false;
      update([detailId]);
    }
  }

  /// The selected exercise with the camera coach. Saves the session for the
  /// doctor, and marks the exercise done when every set was finished, with
  /// the pain given on the summary.
  Future<void> onCameraTap() async {
    final exercise = _selected;
    final coach = exercise == null
        ? null
        : CoachExercise.forName(exercise.name);
    if (exercise == null || coach == null) return;
    trackAnalyticsEvent('exercise_camera_start', parameters: {'id': coach.id});
    final result = await CoachScreen.open(
      exercise: coach,
      title: exercise.name,
      sets: exercise.sets,
      reps: exercise.reps,
      holdSeconds: exercise.holdSeconds,
      askPain: true,
    );
    if (result == null) return;
    // Kept for the doctor, every time, finished or not
    try {
      await handleAsyncOperation(
        () => _repository.saveSession(exercise.id, result.toRow()),
        showLoading: false,
      );
    } catch (_) {
      // Shown to the patient by handleAsyncOperation
    }
    trackAnalyticsEvent(
      'exercise_camera_result',
      parameters: {
        'id': coach.id,
        'reps': result.reps,
        'good_reps': result.goodReps,
        'finished': result.finished,
      },
    );
    if (result.finished && !isDoneToday(exercise)) {
      _pain = result.pain ?? _pain;
      await onMarkDone();
    }
  }

  /// Tick or untick an exercise straight from the list.
  Future<void> onToggleDone(ExerciseAssignment exercise) =>
      _setDone(exercise, !isDoneToday(exercise));

  Future<void> _setDone(ExerciseAssignment e, bool done, {int? pain}) async {
    final today = _today;
    void apply(bool value) {
      final days = _doneDays.putIfAbsent(e.id, () => {});
      value ? days.add(today) : days.remove(today);
      update([contentId, summaryId, detailId]);
    }

    final before = isDoneToday(e);
    apply(done); // Show the tick right away
    try {
      await handleAsyncOperation(
        () => done
            ? _repository.markDone(e.id, today, pain: pain)
            : _repository.markNotDone(e.id, today),
        showLoading: false,
      );
      trackAnalyticsEvent(done ? 'exercise_done' : 'exercise_undone');
    } catch (_) {
      apply(before);
      rethrow;
    }
  }

  @override
  void handleNetworkChange(bool isConnected) {
    handleNetworkChangeDefault(isConnected);
    if (isConnected && _failed) load();
  }
}
