import 'package:intl/intl.dart';
import '/core/localization/notification_text.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb_auth;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../base_class/base_repository.dart';
import '../models/appointment.dart';
import '../models/notification.dart' as notification_model;
import '../models/user.dart' as model;
import '../service/storage_service.dart';

/// Push and in-app notifications.
///
/// Sending goes through the `send-push` Supabase Edge Function
/// (supabase/functions/send-push). It verifies the caller's Firebase ID token,
/// saves the in-app notification row and delivers the push with Firebase Cloud
/// Messaging (HTTP v1). No push credentials are stored in the app.
class NotificationRepository extends BaseRepository {
  static const String _sendPushFunction = 'send-push';

  final SupabaseClient _supabase;
  final StorageService _storageService;

  NotificationRepository({
    required SupabaseClient supabase,
    required StorageService storageService,
  }) : _supabase = supabase,
       _storageService = storageService;

  /// The clinic's (single) doctor id
  Future<String?> getDoctorId() async {
    try {
      final doctorId = (await _supabase.rpc('get_doctor_id'))?.toString();
      return (doctorId == null || doctorId.isEmpty) ? null : doctorId;
    } catch (e) {
      logE('Error fetching doctor id', error: e);
      return null;
    }
  }

  /// Save an in-app notification for [userId] and push it to their device.
  /// Returns true when the push was delivered to FCM.
  Future<bool> sendNotificationToUser({
    required String userId,
    required String title,
    required String message,
    required String notificationType,
    String? relatedId,
    Map<String, dynamic>? data,
  }) async {
    try {
      final idToken = await fb_auth.FirebaseAuth.instance.currentUser
          ?.getIdToken();
      if (idToken == null || idToken.isEmpty) {
        logW('Not signed in to Firebase; notification not sent');
        return false;
      }

      final response = await _supabase.functions.invoke(
        _sendPushFunction,
        headers: {'Authorization': 'Bearer $idToken'},
        body: {
          'user_id': userId,
          'title': title,
          'body': message,
          'type': notificationType,
          'related_id': relatedId,
          'data': data ?? <String, dynamic>{},
        },
      );

      final result = response.data;
      final pushed = result is Map && result['pushed'] == true;
      logI('Notification "$notificationType" to $userId: $result');
      return pushed;
    } catch (e) {
      logE('Error sending notification', error: e);
      return false;
    }
  }

  /// Get notifications for current user
  Future<List<notification_model.Notification>> getUserNotifications({
    int? limit,
    bool unreadOnly = false,
  }) async {
    try {
      final user = _storageService.getUser();
      if (user == null) {
        logW('No user found in storage');
        return [];
      }

      dynamic query = _supabase
          .from('notifications')
          .select()
          .eq('user_id', user.id)
          .order('sent_at', ascending: false);

      if (unreadOnly) {
        query = query.isFilter('read_at', null);
      }

      if (limit != null) {
        query = query.limit(limit);
      }

      final response = await query;

      if (response.isEmpty) {
        return [];
      }

      final notifications = (response as List)
          .map((json) => notification_model.Notification.fromJson(json))
          .toList();

      logI('Fetched ${notifications.length} notifications');
      return notifications;
    } catch (e) {
      logE('Error fetching notifications', error: e);
      handleRepositoryError(e);
      return [];
    }
  }

  /// Mark notification as read
  Future<void> markNotificationAsRead(String notificationId) async {
    try {
      await _supabase
          .from('notifications')
          .update({'read_at': DateTime.now().toUtc().toIso8601String()})
          .eq('id', notificationId);

      logI('Notification marked as read: $notificationId');
    } catch (e) {
      logE('Error marking notification as read', error: e);
      handleRepositoryError(e);
    }
  }

  /// Mark all notifications as read
  Future<void> markAllNotificationsAsRead() async {
    try {
      final user = _storageService.getUser();
      if (user == null) {
        logW('No user found in storage');
        return;
      }

      await _supabase
          .from('notifications')
          .update({'read_at': DateTime.now().toUtc().toIso8601String()})
          .eq('user_id', user.id)
          .isFilter('read_at', null);

      logI('All notifications marked as read');
    } catch (e) {
      logE('Error marking all notifications as read', error: e);
      handleRepositoryError(e);
    }
  }

  /// Get unread notification count
  Future<int> getUnreadNotificationCount() async {
    try {
      final user = _storageService.getUser();
      if (user == null) {
        return 0;
      }

      final response = await _supabase
          .from('notifications')
          .select()
          .eq('user_id', user.id)
          .isFilter('read_at', null);

      return (response as List).length;
    } catch (e) {
      logE('Error getting unread notification count', error: e);
      return 0;
    }
  }

  /// Send notification on appointment booking
  Future<void> sendAppointmentBookedNotification({
    required Appointment appointment,
    required model.User patient,
  }) async {
    try {
      // Send to doctor
      final doctorId = await getDoctorId() ?? appointment.doctorId;
      {
        final patientName = patient.fullName ?? _word('Patient');
        final when = _when(appointment);

        await sendNotificationToUser(
          userId: doctorId,
          title: NotificationText.outgoing('New Appointment Request'),
          message: NotificationText.outgoing(NotificationText.booked, {
            'name': patientName,
            ...when,
          }),
          notificationType: 'appointment_booked',
          relatedId: appointment.id,
          data: {
            'type': 'appointment_booked',
            'appointment_id': appointment.id,
            'patient_id': appointment.patientId,
          },
        );
      }

      // Send to patient
      {
        final when = _when(appointment);

        await sendNotificationToUser(
          userId: appointment.patientId,
          title: NotificationText.outgoing('Appointment Requested'),
          message: NotificationText.outgoing(NotificationText.requested, when),
          notificationType: 'appointment_booked',
          relatedId: appointment.id,
          data: {
            'type': 'appointment_booked',
            'appointment_id': appointment.id,
          },
        );
      }
    } catch (e) {
      logE('Error sending appointment booked notification', error: e);
      // Don't throw - notification failure shouldn't break the flow
    }
  }

  /// Send notification on appointment cancellation
  Future<void> sendAppointmentCancelledNotification({
    required Appointment appointment,
    required model.User cancelledBy,
    String? reason,
  }) async {
    try {
      final isDoctor = cancelledBy.isDoctor;
      final cancelledByName =
          cancelledBy.fullName ?? _word(isDoctor ? 'Doctor' : 'Patient');

      // The other person is told
      final title = NotificationText.outgoing('Appointment Cancelled');
      final message = _withReason(
        isDoctor
            ? NotificationText.cancelledByDoctor
            : NotificationText.cancelledByPatient,
        {'name': cancelledByName, ..._when(appointment)},
        reason,
      );

      {
        final targetUserId = isDoctor
            ? appointment.patientId
            : (await getDoctorId() ?? appointment.doctorId);
        await sendNotificationToUser(
          userId: targetUserId,
          title: title,
          message: message,
          notificationType: 'appointment_cancelled',
          relatedId: appointment.id,
          data: {
            'type': 'appointment_cancelled',
            'appointment_id': appointment.id,
            'cancelled_by': cancelledBy.id,
          },
        );
      }
    } catch (e) {
      logE('Error sending appointment cancelled notification', error: e);
      // Don't throw - notification failure shouldn't break the flow
    }
  }

  /// Send notification on appointment approval
  Future<void> sendAppointmentApprovedNotification({
    required Appointment appointment,
    required model.User patient,
  }) async {
    try {
      {
        await sendNotificationToUser(
          userId: appointment.patientId,
          title: NotificationText.outgoing('Appointment Confirmed'),
          message: NotificationText.outgoing(
            NotificationText.confirmed,
            _when(appointment),
          ),
          notificationType: 'appointment_approved',
          relatedId: appointment.id,
          data: {
            'type': 'appointment_approved',
            'appointment_id': appointment.id,
          },
        );
      }
    } catch (e) {
      logE('Error sending appointment approved notification', error: e);
      // Don't throw - notification failure shouldn't break the flow
    }
  }

  /// Send notification on appointment rejection
  Future<void> sendAppointmentRejectedNotification({
    required Appointment appointment,
    required model.User patient,
    String? reason,
  }) async {
    try {
      {
        final message = _withReason(
          NotificationText.declined,
          _when(appointment),
          reason,
        );

        await sendNotificationToUser(
          userId: appointment.patientId,
          title: NotificationText.outgoing('Appointment Declined'),
          message: message,
          notificationType: 'appointment_rejected',
          relatedId: appointment.id,
          data: {
            'type': 'appointment_rejected',
            'appointment_id': appointment.id,
          },
        );
      }
    } catch (e) {
      logE('Error sending appointment rejected notification', error: e);
      // Don't throw - notification failure shouldn't break the flow
    }
  }

  String _word(String text) => NotificationText.outgoing(text);

  /// Date and time of a visit for the message.
  Map<String, String> _when(Appointment appointment) {
    final start = appointment.startAt.toLocal();
    return {
      'date': DateFormat('d/M/y', 'en').format(start),
      'time': DateFormat('h:mm a', 'en').format(start),
    };
  }

  String _withReason(
    String template,
    Map<String, String> params,
    String? reason,
  ) => reason == null || reason.isEmpty
      ? NotificationText.outgoing(template, params)
      : NotificationText.outgoing(template + NotificationText.reason, {
          ...params,
          'reason': _word(reason),
        });
}
