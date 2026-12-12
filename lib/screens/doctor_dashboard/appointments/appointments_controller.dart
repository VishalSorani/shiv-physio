import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '/data/base_class/base_controller.dart';
import '/data/models/appointment_request.dart';
import '/data/models/doctor_availability_window.dart';
import '/data/models/doctor_time_off.dart';
import '/data/models/enums.dart';
import '/data/modules/appointments_repository.dart';
import '/data/modules/availability_repository.dart';
import '/screens/doctor_dashboard/doctor_dashboard_controller.dart';
import '/utils/formatters.dart';
import '/utils/slot_days.dart';
import '/widgets/app_kit.dart';

enum ScheduleMode { day, week, month }

/// One line of the day view: a visit, a free slot or blocked time.
sealed class ScheduleEntry {
  DateTime get start;
}

class VisitEntry extends ScheduleEntry {
  final AppointmentRequest request;
  VisitEntry(this.request);

  @override
  DateTime get start => request.appointment.startAt.toLocal();
}

class FreeEntry extends ScheduleEntry {
  @override
  final DateTime start;
  FreeEntry(this.start);
}

class BlockedEntry extends ScheduleEntry {
  final DoctorTimeOff timeOff;
  final bool allDay;

  @override
  final DateTime start;

  BlockedEntry(this.timeOff, this.start, {required this.allDay});
}

/// The doctor's calendar by day, week or month.
class DoctorAppointmentsController extends BaseController {
  static const String contentId = 'schedule_content';

  final AppointmentsRepository _appointmentsRepository;
  final AvailabilityRepository _availabilityRepository;

  DoctorAppointmentsController(
    this._appointmentsRepository,
    this._availabilityRepository,
  );

  DoctorDashboardController get dashboard =>
      Get.find<DoctorDashboardController>();

  /// How far back and ahead the day strip goes.
  static const int _daysBack = 60;
  static const int dayCount = _daysBack + 120;
  final DateTime firstDate = DateUtils.addDaysToDate(
    DateUtils.dateOnly(DateTime.now()),
    -_daysBack,
  );

  ScheduleMode _mode = ScheduleMode.day;
  ScheduleMode get mode => _mode;

  DateTime _selectedDate = DateUtils.dateOnly(DateTime.now());
  DateTime get selectedDate => _selectedDate;

  bool _isLoading = true;
  @override
  bool get isLoading => _isLoading;
  bool _failed = false;
  bool get failed => _failed;

  List<AppointmentRequest> _visits = [];
  List<DoctorTimeOff> _timeOff = [];
  List<DoctorAvailabilityWindow> _hours = [];
  SlotDays _freeSlots = const SlotDays([]);

  /// Start and end (exclusive) of the period on screen.
  (DateTime, DateTime) get _range {
    switch (_mode) {
      case ScheduleMode.day:
        return (_selectedDate, DateUtils.addDaysToDate(_selectedDate, 1));
      case ScheduleMode.week:
        final monday = weekStart;
        return (monday, DateUtils.addDaysToDate(monday, 7));
      case ScheduleMode.month:
        final first = DateTime(_selectedDate.year, _selectedDate.month);
        return (first, DateTime(first.year, first.month + 1));
    }
  }

  DateTime get weekStart =>
      DateUtils.addDaysToDate(_selectedDate, 1 - _selectedDate.weekday);

  /// "7 – 13 Dec" or "December 2026"
  String get periodLabel {
    if (_mode == ScheduleMode.month) {
      return DateFormat('MMMM y').format(_selectedDate);
    }
    final last = DateUtils.addDaysToDate(weekStart, 6);
    final sameMonth = last.month == weekStart.month;
    return '${DateFormat(sameMonth ? 'd' : 'd MMM').format(weekStart)} – '
        '${DateFormat('d MMM').format(last)}';
  }

  List<AppointmentRequest> visitsOn(DateTime day) => _visits
      .where((r) => DateUtils.isSameDay(r.appointment.startAt.toLocal(), day))
      .toList();

  /// Days of the week on screen that have visits.
  List<DateTime> get weekDaysWithVisits => [
    for (var i = 0; i < 7; i++) DateUtils.addDaysToDate(weekStart, i),
  ].where((day) => visitsOn(day).isNotEmpty).toList();

  /// "14 booked · 2 free · 6 done"
  String get daySummary {
    final visits = visitsOn(_selectedDate);
    int count(AppointmentStatus s) =>
        visits.where((r) => r.appointment.status == s).length;
    final done = count(AppointmentStatus.completed);
    return [
      '@count booked'.trParams({
        'count': '${done + count(AppointmentStatus.confirmed)}',
      }),
      if (count(AppointmentStatus.pending) > 0)
        '@count pending'.trParams({
          'count': '${count(AppointmentStatus.pending)}',
        }),
      '@count free'.trParams({
        'count': '${_freeSlots.on(_selectedDate).length}',
      }),
      '@done done'.trParams({'done': '$done'}),
    ].join('  ·  ');
  }

  /// The selected day in time order, split into morning, afternoon, evening.
  Map<String, List<ScheduleEntry>> get dayGroups {
    final day = _selectedDate;
    final nextDay = DateUtils.addDaysToDate(day, 1);
    final entries = <ScheduleEntry>[
      for (final request in visitsOn(day)) VisitEntry(request),
      for (final slot in _freeSlots.on(day))
        FreeEntry(slot.slotStartAt.toLocal()),
      for (final off in _timeOff)
        if (off.startAt.isBefore(nextDay) && off.endAt.isAfter(day))
          BlockedEntry(
            off,
            off.startAt.isBefore(day) ? day : off.startAt.toLocal(),
            allDay: !off.startAt.isAfter(day) && !off.endAt.isBefore(nextDay),
          ),
    ]..sort((a, b) => a.start.compareTo(b.start));

    final groups = <String, List<ScheduleEntry>>{};
    for (final entry in entries) {
      groups.putIfAbsent(_groupLabel(entry.start), () => []).add(entry);
    }
    return groups;
  }

  /// "Morning · 9:00 AM – 1:00 PM" when the clinic has hours in that part.
  String _groupLabel(DateTime time) {
    final part = partOfDay(time);
    for (final window in _hours) {
      if (!window.isActive || window.dayOfWeek != time.weekday - 1) continue;
      final hour = int.tryParse(window.startTime.split(':').first) ?? 0;
      if (partOfDay(DateTime(time.year, time.month, time.day, hour)) == part) {
        return '$part · ${formatClock(window.startTime)} – '
            '${formatClock(window.endTime)}';
      }
    }
    return part;
  }

  @override
  void onInit() {
    super.onInit();
    trackScreenView('doctor_schedule_screen');
    refreshAppointmentRequests();
  }

  /// Reload the period on screen.
  Future<void> refreshAppointmentRequests() async {
    final range = _range;
    try {
      final (visits, timeOff, hours, slots) = await (
        _appointmentsRepository.getDoctorSchedule(from: range.$1, to: range.$2),
        _availabilityRepository.getTimeOffList(),
        _availabilityRepository.getAvailabilityWindows(),
        _appointmentsRepository.getAvailableSlots(),
      ).wait;
      if (range != _range) return; // The doctor has moved to another period
      // A cancelled visit frees its slot, so it is not part of the schedule
      _visits = visits
          .where((r) => r.appointment.status != AppointmentStatus.cancelled)
          .toList();
      _timeOff = timeOff;
      _hours = hours;
      _freeSlots = SlotDays(slots);
      _failed = false;
    } catch (_) {
      if (range != _range) return;
      _failed = true; // Logged by the repository
    }
    _isLoading = false;
    update([contentId]);
  }

  void _show({ScheduleMode? mode, DateTime? date}) {
    _mode = mode ?? _mode;
    _selectedDate = DateUtils.dateOnly(date ?? _selectedDate);
    _visits = [];
    _isLoading = true;
    update([contentId]);
    refreshAppointmentRequests();
  }

  Future<void> retry() {
    _isLoading = true;
    update([contentId]);
    return refreshAppointmentRequests();
  }

  void onModeChanged(int index) => _show(mode: ScheduleMode.values[index]);

  void onDateSelected(DateTime date) => _show(date: date);

  /// A day picked in the week or month view opens in the day view.
  void openDay(DateTime date) => _show(mode: ScheduleMode.day, date: date);

  /// Move one week or month back (-1) or ahead (1).
  void movePeriod(int step) => _show(
    date: _mode == ScheduleMode.month
        ? DateTime(_selectedDate.year, _selectedDate.month + step)
        : DateUtils.addDaysToDate(_selectedDate, 7 * step),
  );

  void onFreeSlotTap(DateTime start) => dashboard.bookVisit(slotStart: start);

  /// Offer to open up blocked time again.
  Future<void> onBlockedTap(BlockedEntry entry) async {
    final confirmed = await showAppConfirm(
      Get.context!,
      title: 'Open this time again?'.tr,
      message: '@period becomes free for bookings again.'.trParams({
        'period': formatTimeOff(entry.timeOff),
      }),
      confirmLabel: 'Remove block'.tr,
    );
    if (!confirmed) return;
    await handleAsyncOperation(
      () => _availabilityRepository.deleteTimeOff(entry.timeOff.id),
    );
    await refreshAppointmentRequests();
  }

  @override
  void handleNetworkChange(bool isConnected) {
    handleNetworkChangeDefault(isConnected);
    if (isConnected) refreshAppointmentRequests();
  }
}
