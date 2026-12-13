import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '/core/exceptions/app_exceptions.dart';
import '../base_class/base_repository.dart';
import '../models/exercise.dart';
import '../service/storage_service.dart';

/// Repository for home exercises and the patient's daily check-ins.
class ExerciseRepository extends BaseRepository {
  static const String _assignments = 'exercise_assignments';
  static const String _logs = 'exercise_logs';
  static const String _sessions = 'exercise_sessions';

  final SupabaseClient _supabase;
  final StorageService _storageService;

  ExerciseRepository({
    required SupabaseClient supabase,
    required StorageService storageService,
  }) : _supabase = supabase,
       _storageService = storageService;

  static String _day(DateTime date) => DateFormat('yyyy-MM-dd').format(date);

  String get _userId {
    final user = _storageService.getUser();
    if (user == null) throw Exception('No user found in storage');
    return user.id;
  }

  /// The exercise tables come from a migration that may not be applied yet.
  bool _isTableMissing(Object error) =>
      error is PostgrestException &&
      (error.code == '42P01' || error.code == 'PGRST205');

  Never _handleWriteError(String message, Object error) {
    logE(message, error: error);
    if (_isTableMissing(error)) {
      throw UnknownException(
        'Exercises are not set up yet. Apply the migration '
        '202612120001_create_exercise_tables.sql in Supabase.',
      );
    }
    handleRepositoryError(error);
  }

  /// Exercises of the signed-in patient.
  Future<List<ExerciseAssignment>> getMyExercises() => getExercises(_userId);

  /// Active exercises of one patient, oldest first.
  Future<List<ExerciseAssignment>> getExercises(String patientId) async {
    try {
      final response = await _supabase
          .from(_assignments)
          .select('*, demo:content_id (*)')
          .eq('patient_id', patientId)
          .eq('is_active', true)
          .order('created_at', ascending: true);
      return response.map(ExerciseAssignment.fromJson).toList();
    } catch (e) {
      if (_isTableMissing(e)) {
        logW('Exercise tables are missing; showing no exercises');
        return [];
      }
      logE('Error fetching exercises', error: e);
      handleRepositoryError(e);
    }
  }

  /// Completed days since [from] for the signed-in patient.
  Future<List<ExerciseLog>> getMyLogs({required DateTime from}) =>
      getLogs(_userId, from: from);

  /// Completed days since [from] for one patient.
  Future<List<ExerciseLog>> getLogs(
    String patientId, {
    required DateTime from,
  }) async {
    try {
      final response = await _supabase
          .from(_logs)
          .select()
          .eq('patient_id', patientId)
          .gte('log_date', _day(from));
      return response.map(ExerciseLog.fromJson).toList();
    } catch (e) {
      if (_isTableMissing(e)) return [];
      logE('Error fetching exercise logs', error: e);
      handleRepositoryError(e);
    }
  }

  /// Mark an exercise as done for a day.
  Future<void> markDone(String assignmentId, DateTime day, {int? pain}) async {
    try {
      await _supabase.from(_logs).upsert({
        'assignment_id': assignmentId,
        'patient_id': _userId,
        'log_date': _day(day),
        'pain': pain,
      }, onConflict: 'assignment_id,log_date');
      logI('Exercise marked done');
    } catch (e) {
      _handleWriteError('Error marking exercise done', e);
    }
  }

  /// Undo [markDone].
  Future<void> markNotDone(String assignmentId, DateTime day) async {
    try {
      await _supabase
          .from(_logs)
          .delete()
          .eq('assignment_id', assignmentId)
          .eq('log_date', _day(day));
    } catch (e) {
      _handleWriteError('Error undoing exercise', e);
    }
  }

  /// Save the doctor's list for a patient: updates existing exercises, adds the
  /// new ones and ends those in [removedIds] (their history is kept).
  Future<void> saveExercises({
    required String patientId,
    required List<ExerciseDraft> drafts,
    required List<String> removedIds,
    required DateTime startDate,
    DateTime? endDate,
  }) async {
    try {
      final doctorId = _userId;
      Map<String, dynamic> row(ExerciseDraft d) => d.toJson(
        patientId: patientId,
        doctorId: doctorId,
        startDate: startDate,
        endDate: endDate,
      );

      final added = drafts.where((d) => d.id == null).map(row).toList();
      if (added.isNotEmpty) await _supabase.from(_assignments).insert(added);
      for (final draft in drafts.where((d) => d.id != null)) {
        await _supabase
            .from(_assignments)
            .update(row(draft))
            .eq('id', draft.id!);
      }
      if (removedIds.isNotEmpty) {
        await _supabase
            .from(_assignments)
            .update({'is_active': false})
            .inFilter('id', removedIds);
      }
      logI('Saved ${drafts.length} exercises');
    } catch (e) {
      _handleWriteError('Error saving exercises', e);
    }
  }

  /// Store a camera-coached session of the signed-in patient. [row] comes
  /// from the coach (numbers only).
  Future<void> saveSession(
    String assignmentId,
    Map<String, dynamic> row,
  ) async {
    try {
      await _supabase.from(_sessions).insert({
        ...row,
        'assignment_id': assignmentId,
        'patient_id': _userId,
      });
      logI('Exercise session saved');
    } catch (e) {
      logE('Error saving exercise session', error: e);
      if (_isTableMissing(e)) {
        throw UnknownException(
          'Exercise sessions are not set up yet. Apply the migration '
          '202612130003_create_exercise_sessions.sql in Supabase.',
        );
      }
      handleRepositoryError(e);
    }
  }

  /// Camera sessions of one patient, newest first.
  Future<List<ExerciseSession>> getSessions(
    String patientId, {
    int limit = 200,
  }) async {
    try {
      final response = await _supabase
          .from(_sessions)
          .select()
          .eq('patient_id', patientId)
          .order('started_at', ascending: false)
          .limit(limit);
      return response.map(ExerciseSession.fromJson).toList();
    } catch (e) {
      if (_isTableMissing(e)) return [];
      logE('Error fetching exercise sessions', error: e);
      handleRepositoryError(e);
    }
  }
}
