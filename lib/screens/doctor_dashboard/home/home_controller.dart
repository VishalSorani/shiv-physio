import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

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

/// Days the dashboard report covers.
enum ReportPeriod { today, yesterday, thisWeek, thisMonth, lastMonth, custom }

/// One bar of the report chart.
typedef ReportBar = ({String label, int value, bool current});

class DoctorHomeController extends BaseController {
  static const String headerId = 'doctor_home_header';
  static const String visitsId = 'doctor_home_visits';
  static const String reportId = 'doctor_home_report';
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

  /// Booked visits of today, for the next-visit card.
  List<AppointmentRequest> _todaysVisits = [];

  static DateTime get _today => DateUtils.dateOnly(DateTime.now());

  // --- Report: visits, attendance and bills of the chosen days ---

  ReportPeriod _period = ReportPeriod.today;
  ReportPeriod get period => _period;

  /// Days picked for [ReportPeriod.custom], both included.
  DateTimeRange? _customRange;

  /// First and last day of the report, both included.
  DateTimeRange get range {
    final today = _today;
    switch (_period) {
      case ReportPeriod.today:
        return DateTimeRange(start: today, end: today);
      case ReportPeriod.yesterday:
        final day = DateUtils.addDaysToDate(today, -1);
        return DateTimeRange(start: day, end: day);
      case ReportPeriod.thisWeek:
        return DateTimeRange(
          start: DateUtils.addDaysToDate(today, 1 - today.weekday),
          end: today,
        );
      case ReportPeriod.thisMonth:
        return DateTimeRange(
          start: DateTime(today.year, today.month),
          end: today,
        );
      case ReportPeriod.lastMonth:
        return DateTimeRange(
          start: DateTime(today.year, today.month - 1),
          end: DateTime(today.year, today.month, 0),
        );
      case ReportPeriod.custom:
        return _customRange ?? DateTimeRange(start: today, end: today);
    }
  }

  /// "13 Dec 2026" or "1 Dec – 13 Dec 2026"
  String get rangeLabel {
    final r = range;
    final full = DateFormat('d MMM y');
    if (DateUtils.isSameDay(r.start, r.end)) return full.format(r.start);
    final first = r.start.year == r.end.year
        ? DateFormat('d MMM').format(r.start)
        : full.format(r.start);
    return '$first – ${full.format(r.end)}';
  }

  /// Visits of the report days: booked, came or did not come.
  List<AppointmentRequest> _reportVisits = [];
  ({int count, int total})? _bills;

  bool _reportLoaded = false;
  bool get reportLoaded => _reportLoaded;
  bool _reportFailed = false;
  bool get reportFailed => _reportFailed;

  /// Number of the load, so an older answer never replaces a newer one.
  int _reportToken = 0;

  int _countStatus(AppointmentStatus status) =>
      _reportVisits.where((r) => r.appointment.status == status).length;

  int get visitCount => _reportVisits.length;
  int get cameCount => _countStatus(AppointmentStatus.completed);
  int get missedCount => _countStatus(AppointmentStatus.noShow);

  /// Different patients who came.
  int get patientCount => {
    for (final r in _reportVisits)
      if (r.appointment.status == AppointmentStatus.completed) r.patient.id,
  }.length;

  int? get billCount => _bills?.count;
  int? get billedTotal => _bills?.total;

  /// Came out of came + did not come, or null when nobody was marked.
  int? get attendancePercent {
    final marked = cameCount + missedCount;
    return marked == 0 ? null : (cameCount * 100 / marked).round();
  }

  /// Visits split into at most a few bars: by day for a week, by week for
  /// up to two months, by month for longer. Empty for a single day.
  List<ReportBar> get chartBars {
    final r = range;
    final days = r.end.difference(r.start).inDays + 1;
    if (days <= 1) return [];
    final today = _today;
    final bars = <ReportBar>[];
    int countIn(DateTime from, DateTime to) => _reportVisits.where((v) {
      final day = DateUtils.dateOnly(v.appointment.startAt.toLocal());
      return !day.isBefore(from) && day.isBefore(to);
    }).length;

    if (days <= 7) {
      for (var i = 0; i < days; i++) {
        final day = DateUtils.addDaysToDate(r.start, i);
        bars.add((
          label: DateFormat('E').format(day),
          value: countIn(day, DateUtils.addDaysToDate(day, 1)),
          current: DateUtils.isSameDay(day, today),
        ));
      }
    } else if (days <= 62) {
      for (var from = r.start; !from.isAfter(r.end);) {
        final to = DateUtils.addDaysToDate(from, 7);
        bars.add((
          label: DateFormat('d/M').format(from),
          value: countIn(from, to),
          current: !today.isBefore(from) && today.isBefore(to),
        ));
        from = to;
      }
    } else {
      for (
        var from = DateTime(r.start.year, r.start.month);
        !from.isAfter(r.end);
      ) {
        final to = DateTime(from.year, from.month + 1);
        bars.add((
          label: DateFormat('MMM').format(from),
          value: countIn(from, to),
          current: from.year == today.year && from.month == today.month,
        ));
        from = to;
      }
    }
    return bars;
  }

  /// "Visits per day", per week or per month, matching [chartBars].
  String get chartTitle {
    final r = range;
    final days = r.end.difference(r.start).inDays + 1;
    if (days <= 7) return 'Visits per day'.tr;
    if (days <= 62) return 'Visits per week'.tr;
    return 'Visits per month'.tr;
  }

  Future<void> selectPeriod(ReportPeriod period) async {
    if (period == ReportPeriod.custom) {
      final picked = await showDateRangePicker(
        context: Get.context!,
        firstDate: DateTime(2025),
        lastDate: _today,
        initialDateRange: range,
        helpText: 'Choose dates'.tr,
        saveText: 'Show'.tr,
      );
      if (picked == null) return;
      _customRange = DateTimeRange(
        start: DateUtils.dateOnly(picked.start),
        end: DateUtils.dateOnly(picked.end),
      );
    }
    _period = period;
    update([reportId]);
    trackAnalyticsEvent(
      'doctor_report_period',
      parameters: {'period': period.name},
    );
    await _loadReport();
  }

  Future<void> _loadReport() async {
    final token = ++_reportToken;
    final r = range;
    final from = r.start;
    final to = DateUtils.addDaysToDate(r.end, 1);
    _reportFailed = false;
    _reportLoaded = false;
    update([reportId]);
    try {
      final (visits, bills) = await (
        _appointmentsRepository.getDoctorSchedule(from: from, to: to),
        _billsRepository.getBillsSummary(from: from, to: to),
      ).wait;
      if (token != _reportToken) return;
      _reportVisits = visits
          .where(
            (v) =>
                v.appointment.status == AppointmentStatus.confirmed ||
                v.appointment.status == AppointmentStatus.completed ||
                v.appointment.status == AppointmentStatus.noShow,
          )
          .toList();
      _bills = bills;
    } catch (_) {
      if (token != _reportToken) return;
      _reportFailed = true; // Logged by the repositories
    }
    _reportLoaded = true;
    update([reportId]);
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

  List<AppointmentRequest> _requests = [];
  List<AppointmentRequest> get requests => _requests;

  @override
  void onInit() {
    super.onInit();
    trackScreenView('doctor_home_screen');
    refreshHomeData();
  }

  Future<void> refreshHomeData() => Future.wait([
    _load(visitsId, _loadToday),
    _loadReport(),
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

  Future<void> _loadToday() async {
    try {
      final visits = await _appointmentsRepository.getDoctorSchedule(
        from: _today,
        to: DateUtils.addDaysToDate(_today, 1),
      );
      _todaysVisits = visits
          .where(
            (r) =>
                r.appointment.status == AppointmentStatus.confirmed ||
                r.appointment.status == AppointmentStatus.completed,
          )
          .toList();
    } finally {
      update([visitsId]);
    }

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
