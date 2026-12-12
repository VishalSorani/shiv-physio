import 'package:get/get.dart';
import 'package:shiv_physio_app/data/chat/enum/chat_enums.dart';
import 'package:shiv_physio_app/data/chat/model/base_conversation_model.dart';
import 'package:shiv_physio_app/data/chat/model/base_conversation_participant.dart';
import 'package:shiv_physio_app/data/chat/model/chat_message.dart';
import 'package:shiv_physio_app/data/models/appointment.dart';
import 'package:shiv_physio_app/data/models/appointment_request.dart';
import 'package:shiv_physio_app/data/models/available_slot.dart';
import 'package:shiv_physio_app/data/models/bill.dart';
import 'package:shiv_physio_app/data/models/clinic_settings.dart';
import 'package:shiv_physio_app/data/models/content_item.dart';
import 'package:shiv_physio_app/data/models/doctor_availability_window.dart';
import 'package:shiv_physio_app/data/models/doctor_time_off.dart';
import 'package:shiv_physio_app/data/models/enums.dart';
import 'package:shiv_physio_app/data/models/exercise.dart';
import 'package:shiv_physio_app/data/models/notification.dart' as model;
import 'package:shiv_physio_app/data/models/patient_display.dart';
import 'package:shiv_physio_app/data/models/treatment_plan.dart';
import 'package:shiv_physio_app/data/models/user.dart';
import 'package:shiv_physio_app/data/modules/appointments_repository.dart';
import 'package:shiv_physio_app/data/modules/availability_repository.dart';
import 'package:shiv_physio_app/data/modules/bills_repository.dart';
import 'package:shiv_physio_app/data/modules/chat_repository.dart';
import 'package:shiv_physio_app/data/modules/content_repository.dart';
import 'package:shiv_physio_app/data/modules/exercise_repository.dart';
import 'package:shiv_physio_app/data/modules/notification_repository.dart';
import 'package:shiv_physio_app/data/modules/patients_repository.dart';
import 'package:shiv_physio_app/data/modules/profile_repository.dart';

import 'fakes.dart';

/// What the doctor screens asked the repositories to store.
final List<String> calls = [];

User _person(String id, String name) => User(
  id: id,
  isDoctor: false,
  fullName: name,
  email: '$id@example.com',
  phone: '+91 90000 0000${id.length}',
  age: 41,
  gender: 'female',
  avatarUrl: null,
  createdAt: today,
  updatedAt: today,
);

final people = [
  patient,
  _person('p2', 'Sample Person One'),
  _person('p3', 'Sample Person Two'),
  _person('p4', 'Sample Person Three'),
];

AppointmentRequest visit(
  String id,
  User who,
  DateTime start,
  AppointmentStatus status, {
  String reason = 'Follow-up session',
}) => AppointmentRequest(
  patient: who,
  appointment: Appointment(
    id: id,
    patientId: who.id,
    doctorId: 'd1',
    startAt: start,
    endAt: start.add(const Duration(minutes: 30)),
    status: status,
    patientNote: null,
    doctorNote: null,
    cancelledBy: null,
    cancelReason: null,
    reason: reason,
    createdAt: today,
    updatedAt: today,
  ),
);

final schedule = [
  visit('v1', people[0], at(0, 9), AppointmentStatus.completed),
  visit('v2', people[1], at(0, 9, 30), AppointmentStatus.confirmed),
  visit('v3', people[2], at(0, 10), AppointmentStatus.confirmed),
  visit('v4', people[3], at(0, 17), AppointmentStatus.confirmed),
  visit('v5', people[0], at(1, 10), AppointmentStatus.confirmed),
];

final requests = [
  visit(
    'r1',
    people[2],
    at(0, 17, 30),
    AppointmentStatus.pending,
    reason: 'First consultation',
  ),
  visit('r2', people[3], at(1, 18), AppointmentStatus.pending),
];

class DoctorAppointments extends FakeAppointments {
  /// The database leaves booked times out.
  @override
  Future<List<AvailableSlot>> getAvailableSlots() async => slots
      .where(
        (slot) =>
            schedule.every((v) => v.appointment.startAt != slot.slotStartAt),
      )
      .toList();
  @override
  Future<List<AppointmentRequest>> getDoctorSchedule({
    required DateTime from,
    required DateTime to,
  }) async => [...schedule, ...requests]
      .where(
        (v) =>
            !v.appointment.startAt.isBefore(from) &&
            v.appointment.startAt.isBefore(to),
      )
      .toList();
  @override
  Future<List<AppointmentRequest>> getAppointmentRequests({
    AppointmentStatus? statusFilter,
    int? limit,
  }) async => requests;
  @override
  Future<void> approveAppointment(String appointmentId) async =>
      calls.add('approve $appointmentId');
  @override
  Future<void> completeAppointment(
    String appointmentId, {
    String? note,
  }) async => calls.add('complete $appointmentId $note');
  @override
  Future<Appointment> recordAttendance({
    required User patient,
    required DateTime start,
    required DateTime end,
    required bool came,
    String? note,
  }) async {
    calls.add(
      'attendance ${patient.id} ${came ? 'came' : 'missed'} '
      '${start.hour}:${start.minute.toString().padLeft(2, '0')} $note',
    );
    return visit('new', patient, start, AppointmentStatus.completed)
        .appointment;
  }
  @override
  Future<void> setAttendance(
    String appointmentId, {
    required bool came,
    String? note,
  }) async => calls.add('set $appointmentId ${came ? 'came' : 'missed'}');
  @override
  Future<void> deleteVisit(String appointmentId) async =>
      calls.add('delete $appointmentId');
  @override
  Future<void> bookForPatient({
    required User patient,
    required AvailableSlot slot,
    required String visitType,
    String? note,
  }) async => calls.add('book ${patient.id} $visitType');
}

class FakeAvailability extends AvailabilityRepositoryFake {
  @override
  Future<List<DoctorAvailabilityWindow>> getAvailabilityWindows() async =>
      hours;
  @override
  Future<List<DoctorTimeOff>> getTimeOffList() async => [
    for (final (id, from, to, reason) in [
      ('o1', at(0, 18), at(0, 19), 'Staff meeting'),
      ('o2', at(12, 0), at(13, 0), 'Public holiday'),
    ])
      DoctorTimeOff(
        id: id,
        doctorId: 'd1',
        startAt: from,
        endAt: to,
        reason: reason,
        createdAt: today,
        updatedAt: today,
      ),
  ];
  @override
  Future<void> addTimeOff({
    required DateTime startAt,
    required DateTime endAt,
    String? reason,
  }) async => calls.add('time off ${endAt.difference(startAt).inMinutes}');
  @override
  Future<ClinicSettings> getClinicSettings() async => ClinicSettings(
    id: true,
    clinicTimezone: 'Asia/Kolkata',
    slotMinutes: 30,
    minBookingNoticeMinutes: 120,
    maxBookingDaysAhead: 30,
    createdAt: today,
    updatedAt: today,
  );
  @override
  Future<void> saveAvailabilityWindows(
    List<DoctorAvailabilityWindow> windows,
  ) async => calls.add(
    'windows ${windows.length}, closed days '
    '${{for (final w in windows)
      if (!w.isActive) w.dayOfWeek}.toList()}',
  );
  @override
  Future<void> saveClinicSettings(ClinicSettings settings) async =>
      calls.add('slot ${settings.slotMinutes}');
}

abstract class AvailabilityRepositoryFake implements AvailabilityRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

class DoctorPatients extends FakePatients {
  @override
  Future<List<PatientDisplay>> getPatients({
    int page = 1,
    int limit = 10,
    String? searchQuery,
    PatientFilter filter = PatientFilter.all,
  }) async => [
    for (final (i, person) in people.indexed)
      PatientDisplay(
        patient: person,
        nextAppointment: i == 0 ? appointments.first : null,
        lastAppointment: i < 2 ? appointments[2] : null,
        activePlan: i.isEven ? plans.first : null,
      ),
  ];
  @override
  Future<int> getPatientsCount({
    String? searchQuery,
    PatientFilter filter = PatientFilter.all,
  }) async => 24;
  @override
  Future<User?> getPatientById(String patientId) async => patient;
  @override
  Future<List<Appointment>> getPatientAppointments(String patientId) async =>
      [...appointments]..sort((a, b) => b.startAt.compareTo(a.startAt));
  @override
  Future<List<TreatmentPlan>> getPatientTreatmentPlans(
    String patientId,
  ) async => plans;
  @override
  Future<User> createPatient({
    required String fullName,
    String? email,
    String? phone,
    int? age,
    String? gender,
    String? address,
  }) async {
    calls.add('create $fullName $phone $age $gender');
    return patient;
  }
}

class DoctorExercises extends FakeExercises {
  @override
  Future<void> saveExercises({
    required String patientId,
    required List<ExerciseDraft> drafts,
    required List<String> removedIds,
    required DateTime startDate,
    DateTime? endDate,
  }) async => calls.add('exercises ${drafts.length} removed $removedIds');
  @override
  Future<List<ExerciseAssignment>> getExercises(String patientId) async =>
      exercises;
  @override
  Future<List<ExerciseLog>> getLogs(
    String patientId, {
    required DateTime from,
  }) => getMyLogs(from: from);
}

class DoctorBills extends FakeBills {
  @override
  Future<List<Bill>> getPatientBills(String patientId) async => bills;
  @override
  Future<int> getBilledTotal({
    required DateTime from,
    required DateTime to,
  }) async => 2500;
}

class DoctorContent extends FakeContent {
  @override
  Future<List<ContentItem>> getContentItems({
    ContentCategory? categoryFilter,
    bool includeExerciseDemos = false,
  }) async => [
    ...posts,
    post('c4', 'Wall squats', ContentType.video, true),
    posts.first.copyWith(isPublished: false),
  ];
  @override
  Future<void> updateContent(ContentItem content) async =>
      calls.add('content ${content.title} ${content.isPublished}');
}

final conversation = BaseConversationModel(
  id: 'k1',
  participantIds: const ['d1', 'p1'],
  participantData: [
    for (final person in [doctor, patient])
      BaseConversationParticipant(
        userId: person.id,
        name: person.fullName!,
        typingStatus: false,
        lastActiveAt: today,
        unreadCount: 2,
        blockedUsers: const [],
      ),
  ],
  createdAt: today,
  isGroupChat: false,
);

class SampleChat extends FakeChat {
  @override
  Future<List<BaseConversationModel>> getConversations() async => [
    conversation,
  ];
  @override
  Stream<List<BaseConversationModel>> listenToConversations() =>
      const Stream.empty();
  @override
  Future<int> getTotalUnreadCount() async => 2;
  @override
  Future<List<ChatMessage>> getMessages(
    String conversationId, {
    int limit = 50,
    String? lastMessageId,
  }) async => [
    for (final (i, (sender, text)) in [
      ('p1', 'My knee feels better since the last visit.'),
      ('d1', 'Good. Keep doing the wall squats, two times a day.'),
      ('p1', 'Okay, thank you!'),
    ].indexed)
      ChatMessage(
        id: 'm$i',
        conversationId: 'k1',
        senderId: sender,
        content: text,
        type: MessageType.text,
        timestamp: at(0, 8, i),
        readStatus: const {},
      ),
  ];
  @override
  Stream<List<ChatMessage>> listenToMessages(String conversationId) =>
      const Stream.empty();
  @override
  Stream<BaseConversationModel> listenToConversation(String conversationId) =>
      const Stream.empty();
  @override
  Future<void> markMessagesAsRead(String conversationId) async {}
}

class SampleNotifications extends FakeNotifications {
  @override
  Future<List<model.Notification>> getUserNotifications({
    int? limit,
    bool unreadOnly = false,
  }) async => [
    for (final (i, (type, title, message)) in [
      ('appointment_booked', 'New booking request', 'Tomorrow, 10:00 AM'),
      ('appointment_cancelled', 'Visit cancelled', 'The visit was cancelled.'),
    ].indexed)
      model.Notification(
        id: 'n$i',
        userId: 'd1',
        title: title,
        message: message,
        notificationType: type,
        sentAt: at(-i, 8),
        readAt: i == 0 ? null : today,
        createdAt: today,
        updatedAt: today,
      ),
  ];
}

class DoctorProfile extends FakeProfile {
  @override
  Future<Map<String, dynamic>?> getDoctorProfile() async => doctor.toJson();
}

void registerDoctorFakes() {
  registerFakes(user: doctor);
  calls.clear();
  void swap<T>(T fake) {
    Get.delete<T>(force: true);
    Get.put<T>(fake, permanent: true);
  }

  swap<AppointmentsRepository>(DoctorAppointments());
  swap<PatientsRepository>(DoctorPatients());
  swap<ExerciseRepository>(DoctorExercises());
  swap<BillsRepository>(DoctorBills());
  swap<ContentRepository>(DoctorContent());
  swap<ProfileRepository>(DoctorProfile());
  swap<ChatRepository>(SampleChat());
  swap<NotificationRepository>(SampleNotifications());
  Get.put<AvailabilityRepository>(FakeAvailability(), permanent: true);
}
