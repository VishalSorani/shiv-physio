import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shiv_physio_app/data/models/appointment.dart';
import 'package:shiv_physio_app/data/models/available_slot.dart';
import 'package:shiv_physio_app/data/models/bill.dart';
import 'package:shiv_physio_app/data/models/content_item.dart';
import 'package:shiv_physio_app/data/models/doctor_availability_window.dart';
import 'package:shiv_physio_app/data/models/enums.dart';
import 'package:shiv_physio_app/data/models/exercise.dart';
import 'package:shiv_physio_app/data/models/treatment_plan.dart';
import 'package:shiv_physio_app/data/models/user.dart';
import 'package:shiv_physio_app/data/modules/appointments_repository.dart';
import 'package:shiv_physio_app/data/modules/auth_repository.dart';
import 'package:shiv_physio_app/data/modules/bills_repository.dart';
import 'package:shiv_physio_app/data/modules/chat_repository.dart';
import 'package:shiv_physio_app/data/modules/content_repository.dart';
import 'package:shiv_physio_app/data/modules/exercise_repository.dart';
import 'package:shiv_physio_app/data/modules/notification_repository.dart';
import 'package:shiv_physio_app/data/modules/patients_repository.dart';
import 'package:shiv_physio_app/data/modules/profile_repository.dart';
import 'package:shiv_physio_app/data/service/navigation_service/navigation_import.dart';
import 'package:shiv_physio_app/data/service/network_service.dart';
import 'package:shiv_physio_app/data/service/remote_config_service.dart';
import 'package:shiv_physio_app/data/service/storage_service.dart';

/// Today at midnight; every sample date is relative to it.
final today = DateUtils.dateOnly(DateTime.now());
DateTime at(int day, int hour, [int minute = 0]) =>
    DateTime(today.year, today.month, today.day + day, hour, minute);

final patient = User(
  id: 'p1',
  isDoctor: false,
  fullName: 'Test Patient',
  email: 'patient@example.com',
  phone: '+91 90000 00000',
  age: 34,
  gender: 'male',
  address: '12 Sample Street',
  avatarUrl: null,
  createdAt: today,
  updatedAt: today,
);

final doctor = User(
  id: 'd1',
  isDoctor: true,
  fullName: 'Dr. Test Doctor',
  email: 'doctor@example.com',
  phone: '+91 90000 00001',
  age: null,
  avatarUrl: null,
  title: 'Consultant Physiotherapist',
  qualifications: 'BPT, MPT (Ortho)',
  specializations: 'Back & neck pain, Sports injury, Post-surgery',
  yearsOfExperience: 12,
  clinicName: 'Shiv Physiotherapy Clinic',
  clinicAddress: '1 Sample Road, Test City',
  consultationFee: 500,
  createdAt: today,
  updatedAt: today,
);

Appointment appointment(
  String id,
  DateTime start,
  AppointmentStatus status, {
  String reason = 'Follow-up session',
  String? doctorNote,
}) => Appointment(
  id: id,
  patientId: 'p1',
  doctorId: 'd1',
  startAt: start,
  endAt: start.add(const Duration(minutes: 30)),
  status: status,
  patientNote: null,
  doctorNote: doctorNote,
  cancelledBy: null,
  cancelReason: null,
  reason: reason,
  createdAt: today,
  updatedAt: today,
);

final appointments = [
  appointment('a1', at(1, 10), AppointmentStatus.confirmed),
  appointment('a2', at(4, 18, 30), AppointmentStatus.pending),
  appointment(
    'a3',
    at(-3, 10),
    AppointmentStatus.completed,
    doctorNote: 'Pain down from 6 to 4. Continue heel slides, add wall squats.',
  ),
  appointment('a4', at(-6, 10), AppointmentStatus.completed),
  appointment(
    'a5',
    at(-9, 11),
    AppointmentStatus.cancelled,
    reason: 'First consultation',
  ),
];

final slots = [
  for (var day = 0; day < 6; day++)
    for (final hour in [9, 10, 11, 12, 17, 18, 19])
      for (final minute in [0, 30])
        AvailableSlot(
          doctorId: 'd1',
          slotStartAt: at(day, hour, minute),
          slotEndAt: at(day, hour, minute + 30),
        ),
];

ContentItem post(String id, String title, ContentType type, bool exercise) =>
    ContentItem(
      id: id,
      title: title,
      description: 'Three sets of ten, morning and evening.',
      type: type,
      category: exercise
          ? ContentCategory.exercise
          : ContentCategory.promotional,
      fileUrl: '',
      fileSize: 100,
      createdAt: today,
      updatedAt: today,
    );

final posts = [
  post('c1', 'Posture at your desk', ContentType.image, true),
  post('c2', 'Shoulder mobility', ContentType.image, true),
  post('c3', 'Clinic closed on Friday', ContentType.image, false),
];

final exercises = [
  for (final (i, d) in ExerciseDraft.library.take(4).indexed)
    ExerciseAssignment(
      id: 'e$i',
      patientId: 'p1',
      name: d.name,
      sets: d.sets,
      reps: d.reps,
      holdSeconds: d.holdSeconds,
      perDay: d.perDay,
      instructions: d.instructions,
      note: i == 0 ? 'Stop if sharp pain starts.' : null,
      startDate: at(-5, 0),
    ),
];

final plans = [
  TreatmentPlan(
    id: 't1',
    patientId: 'p1',
    doctorId: 'd1',
    diagnosis: 'Knee osteoarthritis, right knee',
    medicalConditions: const ['High blood pressure'],
    treatmentGoals: 'Pain below 2 and full bend',
    treatmentPlan: 'Ultrasound, quad strengthening',
    durationWeeks: 4,
    frequencyPerWeek: 3,
    notes: 'Private note',
    createdAt: at(-10, 9),
    updatedAt: today,
  ),
];

Bill bill(String id, int sessions, int amount, int daysAgo) => Bill(
  id: id,
  patientId: 'p1',
  doctorId: 'd1',
  patientName: 'Test Patient',
  fromDate: at(-daysAgo - 10, 0),
  toDate: at(-daysAgo, 0),
  totalSessions: sessions,
  pricePerSession: amount ~/ sessions,
  totalAmount: amount,
  isHomeTreatment: false,
  reportData: null,
  pdfUrl: '',
  storagePath: null,
  fileName: 'bill.pdf',
  createdAt: at(-daysAgo, 12),
);

final bills = [bill('b1', 10, 4500, 1), bill('b2', 1, 500, 12)];

final hours = [
  for (var day = 0; day < 6; day++)
    for (final (from, to) in [
      ('09:00:00', '13:00:00'),
      ('17:00:00', '20:30:00'),
    ])
      DoctorAvailabilityWindow(
        id: '$day$from',
        doctorId: 'd1',
        dayOfWeek: day,
        startTime: from,
        endTime: to,
        isActive: true,
        createdAt: today,
        updatedAt: today,
      ),
];

mixin _Fake {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not faked');
}

class FakeNetwork extends GetxService with _Fake implements NetworkService {
  @override
  void addConnectivityListener(Function(bool) callback) {}
  @override
  void removeConnectivityListener(Function(bool) callback) {}
}

class FakeNavigation with _Fake implements NavigationService {}

class FakeRemoteConfig with _Fake implements RemoteConfigService {}

class FakeAuth with _Fake implements AuthRepository {}

class FakeProfile with _Fake implements ProfileRepository {}

class FakeChat with _Fake implements ChatRepository {}

class FakeStorage with _Fake implements StorageService {
  FakeStorage(this.user);
  final User user;
  @override
  User? getUser() => user;
  @override
  Set<String> getSavedPosts() => {'c1'};
  @override
  Future<void> setSavedPosts(Set<String> ids) async {}
  @override
  Map<String, dynamic>? getBillReportSettings() => null;
}

class FakeNotifications with _Fake implements NotificationRepository {
  @override
  Future<int> getUnreadNotificationCount() async => 2;
}

class FakeAppointments with _Fake implements AppointmentsRepository {
  final List<String> calls = [];

  @override
  Future<Appointment?> getNextAppointment() async => appointments.first;
  @override
  Future<List<AvailableSlot>> getAvailableSlots() async => slots;
  @override
  Future<Map<String, dynamic>?> getDoctorInfo() async => doctor.toJson();
  @override
  Future<List<DoctorAvailabilityWindow>> getClinicHours(String id) async =>
      hours;
  @override
  Future<List<Appointment>> getPatientAppointments({
    AppointmentStatus? statusFilter,
    int? limit,
  }) async => appointments
      .where((a) => statusFilter == null || a.status == statusFilter)
      .toList();

  @override
  Future<Appointment> createAppointment({
    required DateTime startAt,
    required DateTime endAt,
    String? bookedFor,
    String? otherPersonName,
    String? otherPersonPhone,
    int? otherPersonAge,
    String? reason,
    String? patientNote,
  }) async {
    calls.add('create $reason ${endAt.difference(startAt).inMinutes}');
    return appointment('new', startAt, AppointmentStatus.pending);
  }

  @override
  Future<Appointment> cancelAppointment({
    required String appointmentId,
    String? cancelReason,
  }) async {
    calls.add('cancel $appointmentId');
    return appointments.first;
  }
}

class FakeContent with _Fake implements ContentRepository {
  @override
  Future<List<ContentItem>> getContentItemsForPatients({
    ContentCategory? categoryFilter,
  }) async => posts;
}

class FakeExercises with _Fake implements ExerciseRepository {
  bool fail = false;

  @override
  Future<List<ExerciseAssignment>> getMyExercises() async => exercises;
  @override
  Future<List<ExerciseLog>> getMyLogs({required DateTime from}) async => [
    ExerciseLog(assignmentId: 'e0', date: today),
    ExerciseLog(assignmentId: 'e1', date: today),
  ];
  @override
  Future<void> markDone(String id, DateTime day, {int? pain}) async {
    if (fail) throw Exception('offline');
  }

  @override
  Future<void> markNotDone(String id, DateTime day) async {}
}

class FakePatients with _Fake implements PatientsRepository {
  @override
  Future<List<TreatmentPlan>> getMyTreatmentPlans() async => plans;
}

class FakeBills with _Fake implements BillsRepository {
  @override
  Future<List<Bill>> getMyBills() async => bills;
}

/// Registers every fake, signed in as [user].
void registerFakes({required User user}) {
  Get.reset();
  Get.put<NetworkService>(FakeNetwork(), permanent: true);
  Get.put<NavigationService>(FakeNavigation(), permanent: true);
  Get.put<StorageService>(FakeStorage(user), permanent: true);
  Get.put<RemoteConfigService>(FakeRemoteConfig(), permanent: true);
  Get.put<AuthRepository>(FakeAuth(), permanent: true);
  Get.put<ProfileRepository>(FakeProfile(), permanent: true);
  Get.put<ChatRepository>(FakeChat(), permanent: true);
  Get.put<NotificationRepository>(FakeNotifications(), permanent: true);
  Get.put<AppointmentsRepository>(FakeAppointments(), permanent: true);
  Get.put<ContentRepository>(FakeContent(), permanent: true);
  Get.put<ExerciseRepository>(FakeExercises(), permanent: true);
  Get.put<PatientsRepository>(FakePatients(), permanent: true);
  Get.put<BillsRepository>(FakeBills(), permanent: true);
}
