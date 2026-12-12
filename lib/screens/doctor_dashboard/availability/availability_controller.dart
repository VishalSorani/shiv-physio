import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '/data/base_class/base_controller.dart';
import '/data/models/clinic_settings.dart';
import '/data/models/doctor_availability_window.dart';
import '/data/models/doctor_time_off.dart';
import '/data/modules/availability_repository.dart';
import '/screens/doctor_dashboard/appointments/block_time_screen.dart';
import '/utils/formatters.dart';
import '/widgets/app_kit.dart';
import '/widgets/app_snackbar.dart';

/// Opening time and closing time of one part of a day.
typedef DayHours = ({TimeOfDay start, TimeOfDay end});

/// One weekday: open or closed, with one or more opening times.
class DaySchedule {
  bool isOpen;
  List<DayHours> hours;

  DaySchedule({required this.isOpen, required this.hours});
}

/// Weekly hours, booking rules and days off.
class AvailabilityController extends BaseController {
  static const String contentId = 'availability_content';
  static const String savingId = 'availability_saving';

  static List<String> get dayNames => [
    'Mon'.tr,
    'Tue'.tr,
    'Wed'.tr,
    'Thu'.tr,
    'Fri'.tr,
    'Sat'.tr,
    'Sun'.tr,
  ];

  /// Slot lengths the database accepts for the whole hour.
  static const List<int> slotLengths = [15, 20, 30, 60];
  static const List<int> daysAheadOptions = [7, 14, 30, 60, 90];
  static const List<int> noticeOptions = [0, 30, 60, 120, 240, 720, 1440];

  final AvailabilityRepository _availabilityRepository;

  AvailabilityController(this._availabilityRepository);

  bool _isLoading = true;
  @override
  bool get isLoading => _isLoading;
  bool _failed = false;
  bool get failed => _failed;
  bool _isSaving = false;
  bool get isSaving => _isSaving;

  List<DaySchedule> _week = [];
  List<DaySchedule> get week => _week;

  late ClinicSettings _settings;
  ClinicSettings get settings => _settings;

  List<DoctorTimeOff> _timeOff = [];
  List<DoctorTimeOff> get timeOff => _timeOff;

  /// There are edits that "Save availability" has not stored yet.
  bool _hasChanges = false;
  bool get hasChanges => _hasChanges;

  @override
  void onInit() {
    super.onInit();
    trackScreenView('doctor_availability_screen');
    load();
  }

  Future<void> load() async {
    _isLoading = true;
    _failed = false;
    update([contentId, savingId]);
    try {
      final (windows, settings, timeOff) = await (
        _availabilityRepository.getAvailabilityWindows(),
        _availabilityRepository.getClinicSettings(),
        _availabilityRepository.getTimeOffList(),
      ).wait;
      _week = [for (var day = 0; day < 7; day++) _daySchedule(windows, day)];
      _settings = settings;
      _timeOff = timeOff;
      _hasChanges = false;
    } catch (_) {
      _failed = true; // Logged by the repository
    }
    _isLoading = false;
    update([contentId, savingId]);
  }

  static DaySchedule _daySchedule(
    List<DoctorAvailabilityWindow> windows,
    int day,
  ) {
    final ofDay = windows.where((w) => w.dayOfWeek == day).toList();
    final active = ofDay.where((w) => w.isActive).toList();
    // A closed day keeps its hours, ready for when it is opened again
    final shown = active.isEmpty ? ofDay : active;
    return DaySchedule(
      isOpen: active.isNotEmpty,
      hours: [
        for (final w in shown)
          (start: _parseTime(w.startTime), end: _parseTime(w.endTime)),
      ]..sort((a, b) => _minutes(a.start) - _minutes(b.start)),
    );
  }

  static TimeOfDay _parseTime(String time) {
    final parts = time.split(':');
    return TimeOfDay(
      hour: int.tryParse(parts.first) ?? 0,
      minute: parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0,
    );
  }

  static int _minutes(TimeOfDay time) => time.hour * 60 + time.minute;

  static String _clock(TimeOfDay time) =>
      '${'${time.hour}'.padLeft(2, '0')}:${'${time.minute}'.padLeft(2, '0')}:00';

  static String timeLabel(TimeOfDay time) => formatClock(_clock(time));

  /// "9:00 AM – 1:00 PM, 5:00 PM – 8:30 PM" or "Closed"
  String hoursLabel(int day) {
    final schedule = _week[day];
    if (!schedule.isOpen) return 'Closed'.tr;
    return schedule.hours
        .map((h) => '${timeLabel(h.start)} – ${timeLabel(h.end)}')
        .join(',\n');
  }

  String noticeLabel(int minutes) {
    if (minutes == 0) return 'None'.tr;
    if (minutes < 60) return '@minutes min'.trParams({'minutes': '$minutes'});
    final hours = minutes ~/ 60;
    return hours == 1
        ? '1 hour'.tr
        : '@hours hours'.trParams({'hours': '$hours'});
  }

  void _changed() {
    _hasChanges = true;
    update([contentId, savingId]);
  }

  void onDayToggled(int day, bool isOpen) {
    final schedule = _week[day];
    schedule.isOpen = isOpen;
    if (isOpen && schedule.hours.isEmpty) {
      schedule.hours = [
        (
          start: const TimeOfDay(hour: 9, minute: 0),
          end: const TimeOfDay(hour: 13, minute: 0),
        ),
      ];
    }
    _changed();
  }

  // --- Editing the hours of one day ---

  void onHoursAdded(int day) {
    final hours = _week[day].hours;
    final lastEnd = hours.isEmpty ? 9 * 60 : _minutes(hours.last.end);
    final start = (lastEnd ~/ 60 + 1).clamp(0, 22);
    hours.add((
      start: TimeOfDay(hour: start, minute: 0),
      end: TimeOfDay(hour: start + 1, minute: 0),
    ));
    _changed();
  }

  void onHoursRemoved(int day, int index) {
    final schedule = _week[day];
    schedule.hours.removeAt(index);
    if (schedule.hours.isEmpty) schedule.isOpen = false;
    _changed();
  }

  Future<void> pickTime(int day, int index, {required bool isStart}) async {
    final hours = _week[day].hours[index];
    final picked = await showAppTimePicker(
      Get.context!,
      initial: isStart ? hours.start : hours.end,
    );
    if (picked == null) return;
    _week[day].hours[index] = isStart
        ? (start: picked, end: hours.end)
        : (start: hours.start, end: picked);
    _changed();
  }

  /// Use [day]'s hours on every day that is open.
  void copyToOpenDays(int day) {
    for (final schedule in _week) {
      if (schedule.isOpen) schedule.hours = List.of(_week[day].hours);
    }
    _changed();
  }

  // --- Booking rules ---

  Future<void> pickSlotLength() async {
    final value = await _pick(
      'Slot length'.tr,
      slotLengths,
      _settings.slotMinutes,
      (v) => '@v min'.trParams({'v': '$v'}),
    );
    if (value != null) _updateSettings(_settings.copyWith(slotMinutes: value));
  }

  Future<void> pickDaysAhead() async {
    final value = await _pick(
      'Patients can book up to'.tr,
      daysAheadOptions,
      _settings.maxBookingDaysAhead,
      (v) => '@v days ahead'.trParams({'v': '$v'}),
    );
    if (value != null) {
      _updateSettings(_settings.copyWith(maxBookingDaysAhead: value));
    }
  }

  Future<void> pickNotice() async {
    final value = await _pick(
      'Minimum notice'.tr,
      noticeOptions,
      _settings.minBookingNoticeMinutes,
      noticeLabel,
    );
    if (value != null) {
      _updateSettings(_settings.copyWith(minBookingNoticeMinutes: value));
    }
  }

  void _updateSettings(ClinicSettings settings) {
    _settings = settings;
    _changed();
  }

  Future<int?> _pick(
    String title,
    List<int> options,
    int current,
    String Function(int) label,
  ) async {
    final index = await showAppOptions(
      Get.context!,
      title: title,
      options: options.map(label).toList(),
      selectedIndex: options.indexOf(current),
    );
    return index == null ? null : options[index];
  }

  // --- Days off, stored right away ---

  Future<void> addTimeOff() async {
    final saved = await Get.to<bool>(
      () => const BlockTimeScreen(),
      binding: BlockTimeBinding(wholeDay: true),
    );
    if (saved == true) await _reloadTimeOff();
  }

  Future<void> removeTimeOff(DoctorTimeOff off) async {
    final confirmed = await showAppConfirm(
      Get.context!,
      title: 'Open this time again?'.tr,
      message: '@period becomes free for bookings again.'.trParams({
        'period': formatTimeOff(off),
      }),
      confirmLabel: 'Remove'.tr,
    );
    if (!confirmed) return;
    await handleAsyncOperation(
      () => _availabilityRepository.deleteTimeOff(off.id),
    );
    await _reloadTimeOff();
  }

  Future<void> _reloadTimeOff() async {
    _timeOff = await handleAsyncOperation(
      _availabilityRepository.getTimeOffList,
      showLoading: false,
    );
    update([contentId]);
  }

  // --- Save ---

  /// The first problem with the weekly hours, or null.
  String? _problem() {
    for (final (day, schedule) in _week.indexed) {
      if (!schedule.isOpen) continue;
      final name = dayNames[day];
      final hours = List.of(schedule.hours)
        ..sort((a, b) => _minutes(a.start) - _minutes(b.start));
      for (final (i, h) in hours.indexed) {
        if (_minutes(h.end) <= _minutes(h.start)) {
          return '@name: the closing time must be after the opening time.'
              .trParams({'name': name});
        }
        if (_minutes(h.end) - _minutes(h.start) < _settings.slotMinutes) {
          return '@name: @time – @end is shorter than one @minutes min slot.'
              .trParams({
                'name': name,
                'time': timeLabel(h.start),
                'end': timeLabel(h.end),
                'minutes': '${_settings.slotMinutes}',
              });
        }
        if (h.start.minute % _settings.slotMinutes != 0) {
          return '@name: with @minutes min slots, @time is not a possible start. Try @xtime.'
              .trParams({
                'name': name,
                'minutes': '${_settings.slotMinutes}',
                'time': timeLabel(h.start),
                'xtime': timeLabel(TimeOfDay(hour: h.start.hour, minute: 0)),
              });
        }
        if (i > 0 && _minutes(h.start) < _minutes(hours[i - 1].end)) {
          return '@name: two opening times overlap.'.trParams({'name': name});
        }
      }
    }
    return null;
  }

  Future<void> onSave() async {
    if (_isSaving) return;
    final problem = _problem();
    if (problem != null) {
      AppSnackBar.error(title: 'Check the hours'.tr, message: problem);
      return;
    }
    _isSaving = true;
    update([savingId]);
    try {
      final now = DateTime.now();
      await handleAsyncOperation(() async {
        await _availabilityRepository.saveClinicSettings(_settings);
        await _availabilityRepository.saveAvailabilityWindows([
          for (final (day, schedule) in _week.indexed)
            for (final h in schedule.hours)
              DoctorAvailabilityWindow(
                id: '',
                doctorId: '',
                dayOfWeek: day,
                startTime: _clock(h.start),
                endTime: _clock(h.end),
                isActive: schedule.isOpen,
                createdAt: now,
                updatedAt: now,
              ),
        ]);
      }, showLoading: false);
      _hasChanges = false;
      trackAnalyticsEvent('availability_saved');
      AppSnackBar.success(
        title: 'Availability saved'.tr,
        message: 'Patients now see the new times.'.tr,
      );
    } catch (_) {
      // Already reported by handleAsyncOperation
    } finally {
      _isSaving = false;
      if (!isClosed) update([savingId]);
    }
  }

  /// Ask before leaving with unsaved hours.
  Future<void> onBack() async {
    if (_hasChanges) {
      final leave = await showAppConfirm(
        Get.context!,
        title: 'Leave without saving?'.tr,
        message: 'Your changes to the hours and rules are lost.'.tr,
        confirmLabel: 'Leave'.tr,
        cancelLabel: 'Stay'.tr,
        destructive: true,
      );
      if (!leave) return;
      _hasChanges = false;
      update([savingId]);
    }
    Get.back();
  }

  @override
  void handleNetworkChange(bool isConnected) {
    handleNetworkChangeDefault(isConnected);
    if (isConnected && _failed) load();
  }
}
