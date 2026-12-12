import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '/data/base_class/base_controller.dart';
import '/data/models/doctor_time_off.dart';
import '/data/modules/availability_repository.dart';
import '/utils/formatters.dart';
import '/widgets/app_form.dart';
import '/widgets/app_snackbar.dart';

/// Closes the clinic for whole days or for part of one day.
class BlockTimeController extends BaseController {
  static const String formId = 'block_time_form';

  final AvailabilityRepository _availabilityRepository;

  BlockTimeController(
    this._availabilityRepository, {
    DateTime? day,
    bool wholeDay = false,
  }) : _wholeDay = wholeDay,
       _from = _laterOf(day),
       _to = _laterOf(day);

  static DateTime _laterOf(DateTime? day) {
    final today = DateUtils.dateOnly(DateTime.now());
    return day == null || day.isBefore(today) ? today : DateUtils.dateOnly(day);
  }

  bool _wholeDay;
  bool get wholeDay => _wholeDay;

  DateTime _from;
  DateTime get from => _from;

  /// Last closed day, only used for whole days.
  DateTime _to;
  DateTime get to => _to;

  TimeOfDay _startTime = const TimeOfDay(hour: 13, minute: 0);
  TimeOfDay get startTime => _startTime;
  TimeOfDay _endTime = const TimeOfDay(hour: 14, minute: 0);
  TimeOfDay get endTime => _endTime;

  final TextEditingController reasonController = TextEditingController();

  bool _isSaving = false;
  bool get isSaving => _isSaving;

  @override
  void onClose() {
    reasonController.dispose();
    super.onClose();
  }

  void onModeChanged(int index) {
    _wholeDay = index == 1;
    update([formId]);
  }

  Future<void> pickFrom() async {
    final picked = await _pickDate(_from, first: DateTime.now());
    if (picked == null) return;
    _from = picked;
    if (_to.isBefore(_from)) _to = _from;
    update([formId]);
  }

  Future<void> pickTo() async {
    final picked = await _pickDate(_to, first: _from);
    if (picked == null) return;
    _to = picked;
    update([formId]);
  }

  Future<DateTime?> _pickDate(DateTime initial, {required DateTime first}) =>
      showDatePicker(
        context: Get.context!,
        initialDate: initial,
        firstDate: DateUtils.dateOnly(first),
        lastDate: DateUtils.addDaysToDate(DateTime.now(), 365),
      );

  Future<void> pickStartTime() async {
    final picked = await showAppTimePicker(Get.context!, initial: _startTime);
    if (picked == null) return;
    _startTime = picked;
    update([formId]);
  }

  Future<void> pickEndTime() async {
    final picked = await showAppTimePicker(Get.context!, initial: _endTime);
    if (picked == null) return;
    _endTime = picked;
    update([formId]);
  }

  DateTime _at(TimeOfDay time) =>
      DateTime(_from.year, _from.month, _from.day, time.hour, time.minute);

  Future<void> onSave() async {
    if (_isSaving) return;
    final start = _wholeDay ? _from : _at(_startTime);
    final end = _wholeDay ? DateUtils.addDaysToDate(_to, 1) : _at(_endTime);
    if (!end.isAfter(start)) {
      AppSnackBar.error(
        title: 'Check the time'.tr,
        message: 'The end must be after the start.'.tr,
      );
      return;
    }
    if (!end.isAfter(DateTime.now())) {
      AppSnackBar.error(
        title: 'Check the time'.tr,
        message: 'This time has already passed.'.tr,
      );
      return;
    }

    _isSaving = true;
    update([formId]);
    try {
      final reason = reasonController.text.trim();
      final saved = await handleAsyncOperation(() async {
        final blocks = await _availabilityRepository.getTimeOffList();
        for (final DoctorTimeOff block in blocks) {
          if (block.startAt.isBefore(end) && block.endAt.isAfter(start)) {
            AppSnackBar.error(
              title: 'Already blocked'.tr,
              message: 'This overlaps @period.'.trParams({
                'period': formatTimeOff(block),
              }),
            );
            return false;
          }
        }
        await _availabilityRepository.addTimeOff(
          startAt: start,
          endAt: end,
          reason: reason.isEmpty ? null : reason,
        );
        return true;
      }, showLoading: false);
      if (!saved) return;
      trackAnalyticsEvent('time_blocked');
      Get.back(result: true);
      AppSnackBar.success(
        title: 'Time blocked'.tr,
        message: 'Patients cannot book this time.'.tr,
      );
    } catch (_) {
      // Already reported by handleAsyncOperation
    } finally {
      _isSaving = false;
      if (!isClosed) update([formId]);
    }
  }

  @override
  void handleNetworkChange(bool isConnected) =>
      handleNetworkChangeDefault(isConnected);
}
