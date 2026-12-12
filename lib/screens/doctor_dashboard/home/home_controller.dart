import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '/data/base_class/base_controller.dart';
import '/data/models/appointment_request.dart';
import '/data/models/enums.dart';
import '/data/modules/appointments_repository.dart';
import '/data/modules/bills_repository.dart';
import '/data/modules/notification_repository.dart';
import '/data/modules/patients_repository.dart';
import '/data/service/storage_service.dart';
import '/screens/doctor_dashboard/doctor_dashboard_controller.dart';
import '/screens/doctor_dashboard/notifications/notifications_binding.dart';
import '/screens/doctor_dashboard/notifications/notifications_screen.dart';

class DoctorHomeController extends BaseController {
  static const String headerId = 'doctor_home_header';
  static const String visitsId = 'doctor_home_visits';
  static const String billedId = 'doctor_home_billed';
  static const String requestsId = 'doctor_home_requests';

  final StorageService _storageService;
  final AppointmentsRepository _appointmentsRepository;
  final BillsRepository _billsRepository;
  final PatientsRepository _patientsRepository;
  final NotificationRepository _notificationRepository;

  DoctorHomeController(
    this._storageService,
    this._appointmentsRepository,
    this._billsRepository,
    this._patientsRepository,
    this._notificationRepository,
  );

  DoctorDashboardController get dashboard =>
      Get.find<DoctorDashboardController>();

  /// "Good morning, Doctor"
  String get greeting {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning, Doctor'.tr;
    if (hour < 17) return 'Good afternoon, Doctor'.tr;
    return 'Good evening, Doctor'.tr;
  }

  String? get avatarUrl => _storageService.getUser()?.avatarUrl;

  int _unreadNotificationCount = 0;
  bool get hasUnreadNotifications => _unreadNotificationCount > 0;

  /// Booked visits of this week, Monday to Sunday.
  List<AppointmentRequest> _week = [];

  bool _visitsLoaded = false;
  bool get visitsLoaded => _visitsLoaded;

  static DateTime get _today => DateUtils.dateOnly(DateTime.now());
  static DateTime get _monday =>
      DateUtils.addDaysToDate(_today, 1 - _today.weekday);

  List<AppointmentRequest> get _todaysVisits => _week
      .where(
        (r) => DateUtils.isSameDay(r.appointment.startAt.toLocal(), _today),
      )
      .toList();

  int get todayCount => _todaysVisits.length;
  int get doneCount => _todaysVisits
      .where((r) => r.appointment.status == AppointmentStatus.completed)
      .length;

  int get weekCount => _week.length;

  /// Visits per day, Monday first.
  List<int> get visitsPerDay {
    final counts = List.filled(7, 0);
    for (final r in _week) {
      counts[r.appointment.startAt.toLocal().weekday - 1]++;
    }
    return counts;
  }

  /// The confirmed visit going on now, or the next one today.
  AppointmentRequest? get nextVisit {
    final now = DateTime.now();
    for (final r in _todaysVisits) {
      if (r.appointment.status == AppointmentStatus.confirmed &&
          r.appointment.endAt.isAfter(now)) {
        return r;
      }
    }
    return null;
  }

  /// Diagnosis from the active plan of [nextVisit]'s patient.
  String? _nextDiagnosis;
  String? get nextDiagnosis => _nextDiagnosis;

  /// Null until loaded.
  int? _billedToday;
  int? get billedToday => _billedToday;

  List<AppointmentRequest> _requests = [];
  List<AppointmentRequest> get requests => _requests;

  @override
  void onInit() {
    super.onInit();
    trackScreenView('doctor_home_screen');
    refreshHomeData();
  }

  Future<void> refreshHomeData() => Future.wait([
    _load(visitsId, _loadWeek),
    _load(billedId, () async {
      _billedToday = await _billsRepository.getBilledTotal(
        from: _today,
        to: DateUtils.addDaysToDate(_today, 1),
      );
    }),
    _load(requestsId, () async {
      final pending = await _appointmentsRepository.getAppointmentRequests(
        statusFilter: AppointmentStatus.pending,
      );
      // Soonest first; a request whose time has passed can no longer be booked
      _requests =
          pending
              .where((r) => r.appointment.startAt.isAfter(DateTime.now()))
              .toList()
            ..sort(
              (a, b) => a.appointment.startAt.compareTo(b.appointment.startAt),
            );
    }),
    loadUnreadNotificationCount(),
  ]);

  Future<void> _loadWeek() async {
    try {
      final visits = await _appointmentsRepository.getDoctorSchedule(
        from: _monday,
        to: DateUtils.addDaysToDate(_monday, 7),
      );
      _week = visits
          .where(
            (r) =>
                r.appointment.status == AppointmentStatus.confirmed ||
                r.appointment.status == AppointmentStatus.completed,
          )
          .toList();
    } finally {
      _visitsLoaded = true;
    }
    update([visitsId]);

    final next = nextVisit;
    _nextDiagnosis = null;
    if (next == null) return;
    final plans = await _patientsRepository.getPatientTreatmentPlans(
      next.patient.id,
    );
    for (final plan in plans) {
      if (plan.isActive) _nextDiagnosis ??= plan.diagnosis;
    }
  }

  /// Load one section. A failing section keeps its old content so the rest of
  /// the dashboard still works; repositories log the error.
  Future<void> _load(String id, Future<void> Function() load) async {
    try {
      await load();
    } catch (_) {
      // Logged by the repository
    } finally {
      update([id]);
    }
  }

  Future<void> loadUnreadNotificationCount() => _load(headerId, () async {
    _unreadNotificationCount = await _notificationRepository
        .getUnreadNotificationCount();
  });

  void onNotificationTap() {
    Get.to(
      () => const DoctorNotificationsScreen(),
      binding: DoctorNotificationsBinding(),
    )?.then((_) => loadUnreadNotificationCount());
  }

  @override
  void handleNetworkChange(bool isConnected) {
    handleNetworkChangeDefault(isConnected);
    if (isConnected) refreshHomeData();
  }
}
