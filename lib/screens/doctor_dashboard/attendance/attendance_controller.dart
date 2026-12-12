import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '/data/base_class/base_controller.dart';
import '/data/models/appointment_request.dart';
import '/data/models/enums.dart';
import '/data/models/user.dart';
import '/data/modules/appointments_repository.dart';
import '/data/modules/availability_repository.dart';
import '/screens/doctor_dashboard/attendance/mark_attendance_sheet.dart';
import '/screens/doctor_dashboard/doctor_dashboard_controller.dart';
import '/screens/doctor_dashboard/patients/patients_screen.dart';
import '/utils/formatters.dart';
import '/widgets/app_kit.dart';
import '/widgets/app_snackbar.dart';

/// Attendance by month: which patients came on which day. The doctor marks a
/// patient as came or did not come, for today or any earlier day.
class AttendanceController extends BaseController {
  static const String contentId = 'attendance_content';

  final AppointmentsRepository _appointmentsRepository;
  final AvailabilityRepository _availabilityRepository;

  /// Shows only this patient, when opened from their record.
  final User? patient;

  AttendanceController(
    this._appointmentsRepository,
    this._availabilityRepository, {
    this.patient,
  });

  static DateTime get _today => DateUtils.dateOnly(DateTime.now());

  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime get month => _month;

  DateTime _selectedDay = _today;
  DateTime get selectedDay => _selectedDay;

  bool _isLoading = true;
  @override
  bool get isLoading => _isLoading;
  bool _failed = false;
  bool get failed => _failed;

  /// Visits of the month, cancelled ones left out.
  List<AppointmentRequest> _visits = [];

  int _slotMinutes = 30;

  /// Number of the load, so an older answer never replaces a newer one.
  int _loadToken = 0;

  @override
  void onInit() {
    super.onInit();
    trackScreenView('doctor_attendance_screen');
    load();
    _loadSlotLength();
  }

  Future<void> _loadSlotLength() async {
    try {
      _slotMinutes =
          (await _availabilityRepository.getClinicSettings()).slotMinutes;
    } catch (_) {
      // Logged by the repository; 30 minutes is fine for a record
    }
  }

  Future<void> load() async {
    final token = ++_loadToken;
    _isLoading = true;
    _failed = false;
    update([contentId]);
    try {
      final visits = await _appointmentsRepository.getDoctorSchedule(
        from: _month,
        to: DateTime(_month.year, _month.month + 1),
      );
      if (token != _loadToken) return;
      _visits = visits
          .where(
            (v) =>
                v.appointment.status != AppointmentStatus.cancelled &&
                (patient == null || v.patient.id == patient!.id),
          )
          .toList();
    } catch (_) {
      if (token != _loadToken) return;
      _failed = true; // Logged by the repository
    }
    _isLoading = false;
    update([contentId]);
  }

  // --- What the screen shows ---

  List<AppointmentRequest> visitsOn(DateTime day) =>
      _visits
          .where((v) => DateUtils.isSameDay(v.appointment.localStart, day))
          .toList()
        ..sort(
          (a, b) => a.appointment.startAt.compareTo(b.appointment.startAt),
        );

  int _countOn(DateTime day, AppointmentStatus status) => _visits
      .where(
        (v) =>
            v.appointment.status == status &&
            DateUtils.isSameDay(v.appointment.localStart, day),
      )
      .length;

  int cameOn(DateTime day) => _countOn(day, AppointmentStatus.completed);
  int missedOn(DateTime day) => _countOn(day, AppointmentStatus.noShow);

  /// Bookings of a day that has passed and nobody marked yet.
  int unmarkedOn(DateTime day) => day.isAfter(_today)
      ? 0
      : _visits
            .where(
              (v) =>
                  isOpen(v) &&
                  DateUtils.isSameDay(v.appointment.localStart, day) &&
                  v.appointment.startAt.isBefore(DateTime.now()),
            )
            .length;

  int get monthCame => _visits
      .where((v) => v.appointment.status == AppointmentStatus.completed)
      .length;
  int get monthMissed => _visits
      .where((v) => v.appointment.status == AppointmentStatus.noShow)
      .length;

  /// Different patients who came this month.
  int get monthPatients => {
    for (final v in _visits)
      if (v.appointment.status == AppointmentStatus.completed) v.patient.id,
  }.length;

  static bool isOpen(AppointmentRequest v) =>
      v.appointment.status == AppointmentStatus.pending ||
      v.appointment.status == AppointmentStatus.confirmed;

  bool get canMarkSelectedDay => !_selectedDay.isAfter(_today);

  bool get isCurrentMonth =>
      _month.year == _today.year && _month.month == _today.month;

  // --- Moving around ---

  void selectDay(DateTime day) {
    _selectedDay = DateUtils.dateOnly(day);
    update([contentId]);
  }

  /// One month back (-1) or ahead (1).
  void changeMonth(int step) {
    _month = DateTime(_month.year, _month.month + step);
    _selectedDay = _month.year == _today.year && _month.month == _today.month
        ? _today
        : _month;
    load();
  }

  // --- Marking ---

  /// Mark a patient for the chosen day.
  Future<void> onMarkTap() async {
    if (!canMarkSelectedDay) {
      AppSnackBar.error(
        title: 'This day has not come yet'.tr,
        message: 'Attendance can be marked for today or an earlier day.'.tr,
      );
      return;
    }
    final who = patient ?? await PatientPickerScreen.open();
    if (who == null) return;
    final name = who.fullName ?? 'Patient'.tr;

    // A booking that day is marked instead of adding a second visit
    final booking = visitsOn(
      _selectedDay,
    ).where((v) => v.patient.id == who.id && isOpen(v)).firstOrNull;
    if (booking != null) {
      final choice = await showAppOptions(
        Get.context!,
        title: '@name has a booking on this day'.trParams({'name': name}),
        options: [
          'Mark the @time booking'.trParams({
            'time': formatTime(booking.appointment.startAt),
          }),
          'Add a new entry'.tr,
        ],
      );
      if (choice == null) return;
      if (choice == 0) {
        await onVisitTap(booking);
        return;
      }
    }

    final entry = await showMarkAttendanceSheet(
      Get.context!,
      patientName: name,
      day: _selectedDay,
    );
    if (entry == null) return;
    final start = DateTime(
      _selectedDay.year,
      _selectedDay.month,
      _selectedDay.day,
      entry.time.hour,
      entry.time.minute,
    );
    if (start.isAfter(DateTime.now())) {
      AppSnackBar.error(
        title: 'This time has not come yet'.tr,
        message: 'Pick a time that has already passed.'.tr,
      );
      return;
    }
    try {
      await handleAsyncOperation(
        () => _appointmentsRepository.recordAttendance(
          patient: who,
          start: start,
          end: start.add(Duration(minutes: _slotMinutes)),
          came: entry.came,
          note: entry.note,
        ),
      );
    } catch (_) {
      return; // Already reported by handleAsyncOperation
    }
    trackAnalyticsEvent(entry.came ? 'attendance_came' : 'attendance_missed');
    AppSnackBar.success(
      title: 'Attendance saved'.tr,
      message: '@name, @time'.trParams({
        'name': name,
        'time': '${formatRelativeDay(start)}, ${formatTime(start)}',
      }),
    );
    _afterChange();
  }

  /// Came, did not come, open the record or remove the entry.
  Future<void> onVisitTap(AppointmentRequest request) async {
    final visit = request.appointment;
    final started = !visit.startAt.isAfter(
      DateTime.now().add(const Duration(minutes: 15)),
    );
    final actions = <(String, Future<void> Function())>[
      if (started && visit.status != AppointmentStatus.completed)
        ('Came'.tr, () => _setCame(request, true)),
      if (started && visit.status != AppointmentStatus.noShow)
        ('Did not come'.tr, () => _setCame(request, false)),
      if (patient == null)
        (
          'Open record'.tr,
          () => Get.find<DoctorDashboardController>().openPatient(
            request.patient,
          ),
        ),
      if (!isOpen(request)) ('Remove this entry'.tr, () => _remove(request)),
    ];
    final choice = await showAppOptions(
      Get.context!,
      title: '@name · @time'.trParams({
        'name': request.visitorName,
        'time': formatTime(visit.startAt),
      }),
      options: [for (final (label, _) in actions) label],
    );
    if (choice == null) return;
    await actions[choice].$2();
  }

  Future<void> _setCame(AppointmentRequest request, bool came) async {
    try {
      await handleAsyncOperation(
        () => _appointmentsRepository.setAttendance(
          request.appointment.id,
          came: came,
        ),
      );
    } catch (_) {
      return;
    }
    trackAnalyticsEvent(came ? 'attendance_came' : 'attendance_missed');
    _afterChange();
  }

  Future<void> _remove(AppointmentRequest request) async {
    final confirmed = await showAppConfirm(
      Get.context!,
      title: 'Remove this entry?'.tr,
      message: '@name, @time. Use this only for an entry made by mistake.'
          .trParams({
            'name': request.visitorName,
            'time': formatVisitTime(request.appointment),
          }),
      confirmLabel: 'Remove'.tr,
      destructive: true,
    );
    if (!confirmed) return;
    try {
      await handleAsyncOperation(
        () => _appointmentsRepository.deleteVisit(request.appointment.id),
      );
    } catch (_) {
      return;
    }
    trackAnalyticsEvent('attendance_removed');
    _afterChange();
  }

  void _afterChange() {
    load();
    if (Get.isRegistered<DoctorDashboardController>()) {
      Get.find<DoctorDashboardController>().refreshVisits();
    }
  }

  @override
  void handleNetworkChange(bool isConnected) {
    handleNetworkChangeDefault(isConnected);
    if (isConnected && _failed) load();
  }
}
