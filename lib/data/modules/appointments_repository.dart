import 'package:shiv_physio_app/data/models/enums.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../base_class/base_repository.dart';
import '../models/appointment.dart';
import '../models/appointment_request.dart';
import '../models/available_slot.dart';
import '../models/doctor_availability_window.dart';
import '../models/user.dart' as model;
import '../service/storage_service.dart';
import 'package:get/get.dart';
import 'notification_repository.dart';

/// Repository for managing doctor appointments
class AppointmentsRepository extends BaseRepository {
  final SupabaseClient _supabase;
  final StorageService _storageService;
  NotificationRepository? _notificationRepository;

  AppointmentsRepository({
    required SupabaseClient supabase,
    required StorageService storageService,
    NotificationRepository? notificationRepository,
  }) : _supabase = supabase,
       _storageService = storageService {
    // Get notification repository from DI if not provided
    try {
      _notificationRepository =
          notificationRepository ?? Get.find<NotificationRepository>();
    } catch (e) {
      logW('NotificationRepository not available: $e');
      _notificationRepository = null;
    }
  }

  /// The clinic's main doctor, also when another doctor account is logged in.
  String? _getDoctorId() => _storageService.getClinicDoctorId();

  /// Get all appointment requests for the doctor
  /// Filters by status: pending, confirmed, completed, cancelled
  Future<List<AppointmentRequest>> getAppointmentRequests({
    AppointmentStatus? statusFilter,
    int? limit,
  }) async {
    try {
      final doctorId = _getDoctorId();
      if (doctorId == null) {
        logW('No doctor ID found in storage');
        return [];
      }

      logD('Fetching appointment requests for doctor: $doctorId');

      // Build query with proper chaining
      dynamic query = _supabase
          .from('appointments')
          .select('''
            *,
            patient:patient_id (
              id,
              full_name,
              avatar_url,
              email,
              phone,
              age,
              is_doctor,
              created_at,
              updated_at
            )
          ''')
          .eq('doctor_id', doctorId);

      // Apply status filter if provided
      if (statusFilter != null) {
        query = query.eq('status', statusFilter.toDb());
      }

      // Order by start_at descending (newest first)
      query = query.order('start_at', ascending: false);

      // Apply limit if provided
      if (limit != null) {
        query = query.limit(limit);
      }

      final response = await query;

      if (response.isEmpty) {
        logD('No appointment requests found');
        return [];
      }

      final requests = (response as List)
          .map((json) => AppointmentRequest.fromJson(json))
          .toList();

      logI('Fetched ${requests.length} appointment requests');
      return requests;
    } catch (e) {
      logE('Error fetching appointment requests', error: e);
      handleRepositoryError(e);
    }
  }

  /// Approve an appointment (change status from pending to confirmed)
  Future<void> approveAppointment(String appointmentId) async {
    try {
      final doctorId = _getDoctorId();
      if (doctorId == null) {
        throw Exception('No doctor ID found in storage');
      }

      logD('Approving appointment: $appointmentId');

      final response = await _supabase
          .from('appointments')
          .update({'status': 'confirmed'})
          .eq('id', appointmentId)
          .eq('doctor_id', doctorId)
          .select()
          .single();

      final appointment = Appointment.fromJson(response);

      // Get patient info for notification
      model.User? patient;
      try {
        final patientResponse = await _supabase
            .from('users')
            .select()
            .eq('id', appointment.patientId)
            .maybeSingle();

        if (patientResponse != null) {
          patient = model.User.fromJson(patientResponse);
        }
      } catch (e) {
        logW('Error fetching patient for notification: $e');
      }

      logI('Appointment approved successfully');

      // Send notification
      try {
        if (_notificationRepository != null && patient != null) {
          await _notificationRepository!.sendAppointmentApprovedNotification(
            appointment: appointment,
            patient: patient,
          );
        }
      } catch (e) {
        logE('Error sending appointment approved notification', error: e);
        // Don't throw - notification failure shouldn't break approval
      }
    } catch (e) {
      logE('Error approving appointment', error: e);
      handleRepositoryError(e);
    }
  }

  /// Reject an appointment (change status from pending to cancelled)
  Future<void> rejectAppointment(String appointmentId, {String? reason}) async {
    try {
      final doctorId = _getDoctorId();
      if (doctorId == null) {
        throw Exception('No doctor ID found in storage');
      }

      logD('Rejecting appointment: $appointmentId');

      final response = await _supabase
          .from('appointments')
          .update({
            'status': 'cancelled',
            'cancel_reason': reason,
            'cancelled_by': doctorId,
          })
          .eq('id', appointmentId)
          .eq('doctor_id', doctorId)
          .select()
          .single();

      final appointment = Appointment.fromJson(response);

      // Get patient info for notification
      model.User? patient;
      try {
        final patientResponse = await _supabase
            .from('users')
            .select()
            .eq('id', appointment.patientId)
            .maybeSingle();

        if (patientResponse != null) {
          patient = model.User.fromJson(patientResponse);
        }
      } catch (e) {
        logW('Error fetching patient for notification: $e');
      }

      logI('Appointment rejected successfully');

      // Send notification
      try {
        if (_notificationRepository != null && patient != null) {
          await _notificationRepository!.sendAppointmentRejectedNotification(
            appointment: appointment,
            patient: patient,
            reason: reason,
          );
        }
      } catch (e) {
        logE('Error sending appointment rejected notification', error: e);
        // Don't throw - notification failure shouldn't break rejection
      }
    } catch (e) {
      logE('Error rejecting appointment', error: e);
      handleRepositoryError(e);
    }
  }

  /// Get patient appointments (for patient users)
  /// Uses doctor ID from Supabase function
  Future<List<Appointment>> getPatientAppointments({
    AppointmentStatus? statusFilter,
    int? limit,
  }) async {
    try {
      final user = _storageService.getUser();
      if (user == null) {
        logW('No user found in storage');
        return [];
      }

      final patientId = user.id;

      logD('Fetching appointments for patient: $patientId');

      // Get doctor ID using Supabase function
      final doctorIdResponse = await _supabase.rpc('get_doctor_id');
      final doctorId = doctorIdResponse?.toString();

      if (doctorId == null || doctorId.isEmpty) {
        logW('No doctor ID found');
        return [];
      }

      // Build query - with complex select, build conditionally to include all filters in initial chain
      dynamic query;

      if (statusFilter != null) {
        // Include status filter in initial chain
        query = _supabase
            .from('appointments')
            .select('''
              *,
              doctor:doctor_id (
                id,
                full_name,
                avatar_url,
                email,
                phone
              )
            ''')
            .eq('patient_id', patientId)
            .eq('doctor_id', doctorId)
            .eq('status', statusFilter.toDb());
      } else {
        // Without status filter
        query = _supabase
            .from('appointments')
            .select('''
              *,
              doctor:doctor_id (
                id,
                full_name,
                avatar_url,
                email,
                phone
              )
            ''')
            .eq('patient_id', patientId)
            .eq('doctor_id', doctorId);
      }

      // Apply ordering (after all filters, before limit)
      query = query.order('start_at', ascending: true);

      // Apply limit if provided (must be last)
      if (limit != null) {
        query = query.limit(limit);
      }

      final response = await query;

      if (response.isEmpty) {
        logD('No appointments found');
        return [];
      }

      final appointments = (response as List)
          .map((json) => Appointment.fromJson(json))
          .toList();

      logI('Fetched ${appointments.length} appointments for patient');
      return appointments;
    } catch (e) {
      logE('Error fetching patient appointments', error: e);
      handleRepositoryError(e);
    }
  }

  /// Get doctor info for patients
  Future<Map<String, dynamic>?> getDoctorInfo() async {
    try {
      logD('Fetching doctor info for patient');

      // Get doctor ID using Supabase function
      final doctorIdResponse = await _supabase.rpc('get_doctor_id');
      final doctorId = doctorIdResponse?.toString();

      if (doctorId == null || doctorId.isEmpty) {
        logW('No doctor ID found');
        return null;
      }

      // Fetch doctor profile
      final response = await _supabase
          .from('users')
          .select()
          .eq('id', doctorId)
          .eq('is_doctor', true)
          .maybeSingle();

      if (response == null) {
        logD('No doctor profile found');
        return null;
      }

      logI('Doctor info fetched successfully');
      return Map<String, dynamic>.from(response);
    } catch (e) {
      logE('Error fetching doctor info', error: e);
      handleRepositoryError(e);
    }
  }

  /// Every bookable slot from now on, earliest first (UTC times).
  ///
  /// The `get_available_slots` database function applies the weekly hours, time
  /// off, existing bookings, slot length, minimum notice and how far ahead the
  /// clinic accepts bookings.
  Future<List<AvailableSlot>> getAvailableSlots() async {
    try {
      final doctorIdResponse = await _supabase.rpc('get_doctor_id');
      final doctorId = doctorIdResponse?.toString();
      if (doctorId == null || doctorId.isEmpty) {
        logW('No doctor ID found');
        return [];
      }

      final response = await _supabase.rpc(
        'get_available_slots',
        params: {'p_days_ahead': null, 'p_doctor_id': doctorId},
      );
      final slots =
          (response as List? ?? [])
              .map((json) => AvailableSlot.fromJson(json))
              .toList()
            ..sort((a, b) => a.slotStartAt.compareTo(b.slotStartAt));
      logI('Fetched ${slots.length} available slots');
      return slots;
    } catch (e) {
      logE('Error fetching available slots', error: e);
      handleRepositoryError(e);
    }
  }

  /// The doctor's open hours, for showing clinic timings to patients.
  Future<List<DoctorAvailabilityWindow>> getClinicHours(String doctorId) async {
    try {
      final response = await _supabase
          .from('doctor_availability_windows')
          .select()
          .eq('doctor_id', doctorId)
          .eq('is_active', true)
          .order('day_of_week')
          .order('start_time');
      return response.map(DoctorAvailabilityWindow.fromJson).toList();
    } catch (e) {
      logE('Error fetching clinic hours', error: e);
      handleRepositoryError(e);
    }
  }

  /// The doctor's appointments that start in [from, to), earliest first.
  Future<List<AppointmentRequest>> getDoctorSchedule({
    required DateTime from,
    required DateTime to,
  }) async {
    try {
      final doctorId = _getDoctorId();
      if (doctorId == null) {
        logW('No doctor ID found in storage');
        return [];
      }
      final response = await _supabase
          .from('appointments')
          .select('*, patient:patient_id (*)')
          .eq('doctor_id', doctorId)
          .gte('start_at', from.toUtc().toIso8601String())
          .lt('start_at', to.toUtc().toIso8601String())
          .order('start_at', ascending: true);
      return response.map(AppointmentRequest.fromJson).toList();
    } catch (e) {
      logE('Error fetching doctor schedule', error: e);
      handleRepositoryError(e);
    }
  }

  /// Book a confirmed visit for a patient, done by the doctor.
  Future<void> bookForPatient({
    required model.User patient,
    required AvailableSlot slot,
    required String visitType,
    String? note,
  }) async {
    try {
      final doctorId = _getDoctorId();
      if (doctorId == null) throw Exception('No doctor ID found in storage');

      final response = await _supabase
          .from('appointments')
          .insert({
            'patient_id': patient.id,
            'doctor_id': doctorId,
            'start_at': slot.slotStartAt.toUtc().toIso8601String(),
            'end_at': slot.slotEndAt.toUtc().toIso8601String(),
            'status': AppointmentStatus.confirmed.toDb(),
            'booked_for': 'self',
            'reason': visitType,
            'patient_note': note,
          })
          .select()
          .single();

      // Failures are logged inside; they never undo the booking.
      await _notificationRepository?.sendAppointmentApprovedNotification(
        appointment: Appointment.fromJson(response),
        patient: patient,
      );
    } catch (e) {
      logE('Error booking for patient', error: e);
      handleRepositoryError(e);
    }
  }

  /// Close a visit. [note] is shown to the patient in their treatment history.
  Future<void> completeAppointment(String appointmentId, {String? note}) =>
      _setOutcome(appointmentId, {
        'status': AppointmentStatus.completed.toDb(),
        'doctor_note': note,
      });

  /// Attendance: record that [patient] came (or did not come) at [start].
  /// Works for any time of today or an earlier day, also outside the slots.
  Future<Appointment> recordAttendance({
    required model.User patient,
    required DateTime start,
    required DateTime end,
    required bool came,
    String? note,
  }) async {
    try {
      final doctorId = _getDoctorId();
      if (doctorId == null) throw Exception('No doctor ID found in storage');
      final response = await _supabase
          .from('appointments')
          .insert({
            'patient_id': patient.id,
            'doctor_id': doctorId,
            'start_at': start.toUtc().toIso8601String(),
            'end_at': end.toUtc().toIso8601String(),
            'status':
                (came ? AppointmentStatus.completed : AppointmentStatus.noShow)
                    .toDb(),
            'booked_for': 'self',
            'reason': 'Follow-up session',
            'doctor_note': came ? note : null,
          })
          .select()
          .single();
      logI('Attendance saved for ${patient.id}');
      return Appointment.fromJson(response);
    } catch (e) {
      logE('Error saving attendance', error: e);
      handleRepositoryError(e);
    }
  }

  /// Change a visit to came / did not come. A note replaces the old one only
  /// when given.
  Future<void> setAttendance(
    String appointmentId, {
    required bool came,
    String? note,
  }) => _setOutcome(appointmentId, {
    'status': (came ? AppointmentStatus.completed : AppointmentStatus.noShow)
        .toDb(),
    if (note != null) 'doctor_note': note.isEmpty ? null : note,
  });

  /// Delete a visit entered by mistake.
  Future<void> deleteVisit(String appointmentId) async {
    try {
      final doctorId = _getDoctorId();
      if (doctorId == null) throw Exception('No doctor ID found in storage');
      await _supabase
          .from('appointments')
          .delete()
          .eq('id', appointmentId)
          .eq('doctor_id', doctorId);
      logI('Appointment $appointmentId deleted');
    } catch (e) {
      logE('Error deleting appointment', error: e);
      handleRepositoryError(e);
    }
  }

  Future<void> markNoShow(String appointmentId) =>
      _setOutcome(appointmentId, {'status': AppointmentStatus.noShow.toDb()});

  Future<void> _setOutcome(
    String appointmentId,
    Map<String, dynamic> values,
  ) async {
    try {
      final doctorId = _getDoctorId();
      if (doctorId == null) throw Exception('No doctor ID found in storage');
      await _supabase
          .from('appointments')
          .update(values)
          .eq('id', appointmentId)
          .eq('doctor_id', doctorId);
      logI('Appointment $appointmentId set to ${values['status']}');
    } catch (e) {
      logE('Error updating appointment', error: e);
      handleRepositoryError(e);
    }
  }

  /// Create a new appointment request
  Future<Appointment> createAppointment({
    required DateTime startAt,
    required DateTime endAt,
    String? patientNote,
    String? bookedFor,
    String? otherPersonName,
    String? otherPersonPhone,
    int? otherPersonAge,
    String? reason,
  }) async {
    try {
      final user = _storageService.getUser();
      if (user == null) {
        throw Exception('No user found in storage');
      }

      final patientId = user.id;

      // Get doctor ID using Supabase function
      final doctorIdResponse = await _supabase.rpc('get_doctor_id');
      final doctorId = doctorIdResponse?.toString();

      if (doctorId == null || doctorId.isEmpty) {
        throw Exception('No doctor ID found');
      }

      logD('Creating appointment for patient: $patientId');

      final appointmentData = {
        'patient_id': patientId,
        'doctor_id': doctorId,
        'start_at': startAt.toIso8601String(),
        'end_at': endAt.toIso8601String(),
        'status': 'pending',
        'patient_note': patientNote,
        'booked_for': bookedFor ?? 'self',
        'other_person_name': otherPersonName,
        'other_person_phone': otherPersonPhone,
        'other_person_age': otherPersonAge,
        'reason': reason,
      };

      final response = await _supabase
          .from('appointments')
          .insert(appointmentData)
          .select()
          .single();

      final appointment = Appointment.fromJson(response);
      logI('Appointment created successfully: ${appointment.id}');

      // Send notification
      try {
        if (_notificationRepository != null) {
          await _notificationRepository!.sendAppointmentBookedNotification(
            appointment: appointment,
            patient: user,
          );
        }
      } catch (e) {
        logE('Error sending appointment booked notification', error: e);
        // Don't throw - notification failure shouldn't break appointment creation
      }

      return appointment;
    } catch (e) {
      logE('Error creating appointment', error: e);
      handleRepositoryError(e);
    }
  }

  /// Next visit of the signed-in patient: the earliest pending or confirmed
  /// appointment that has not started yet.
  Future<Appointment?> getNextAppointment() async {
    final now = DateTime.now();
    final appointments = await getPatientAppointments();
    // The list is already ordered by start time.
    for (final a in appointments) {
      final isOpen =
          a.status == AppointmentStatus.confirmed ||
          a.status == AppointmentStatus.pending;
      if (isOpen && a.startAt.isAfter(now)) return a;
    }
    return null;
  }

  /// Cancel an appointment
  Future<Appointment> cancelAppointment({
    required String appointmentId,
    String? cancelReason,
  }) async {
    try {
      final user = _storageService.getUser();
      if (user == null) {
        throw Exception('No user found in storage');
      }

      final userId = user.id;

      logD('Cancelling appointment: $appointmentId');

      final updateData = {
        'status': AppointmentStatus.cancelled.toDb(),
        'cancelled_by': userId,
        'cancel_reason': cancelReason,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      };

      final response = await _supabase
          .from('appointments')
          .update(updateData)
          .eq('id', appointmentId)
          .select()
          .single();

      logI('Appointment cancelled successfully: $appointmentId');
      final appointment = Appointment.fromJson(response);

      // Send notification
      try {
        if (_notificationRepository != null) {
          await _notificationRepository!.sendAppointmentCancelledNotification(
            appointment: appointment,
            cancelledBy: user,
            reason: cancelReason,
          );
        }
      } catch (e) {
        logE('Error sending appointment cancelled notification', error: e);
        // Don't throw - notification failure shouldn't break cancellation
      }

      return appointment;
    } catch (e) {
      logE('Error cancelling appointment', error: e);
      handleRepositoryError(e);
    }
  }
}
