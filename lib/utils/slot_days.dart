import 'package:get/get.dart';
import 'package:flutter/material.dart';

import '/data/models/available_slot.dart';

/// Free slots, sorted by time, with helpers to show them per day.
class SlotDays {
  final List<AvailableSlot> slots;

  const SlotDays(this.slots);

  bool get isEmpty => slots.isEmpty;

  static DateTime dayOf(AvailableSlot slot) =>
      DateUtils.dateOnly(slot.slotStartAt.toLocal());

  DateTime? get firstFreeDay => slots.isEmpty ? null : dayOf(slots.first);

  /// Days to show in a date strip: today until the last bookable day.
  int get dayCount {
    if (slots.isEmpty) return 14;
    final today = DateUtils.dateOnly(DateTime.now());
    // Rounded, because a day with a clock change is not 24 hours long
    final days = (dayOf(slots.last).difference(today).inHours / 24).round() + 1;
    return days < 14 ? 14 : days;
  }

  List<AvailableSlot> on(DateTime day) =>
      slots.where((s) => DateUtils.isSameDay(dayOf(s), day)).toList();

  /// Free slots of [day] by part of the day, empty groups left out.
  Map<String, List<AvailableSlot>> groupsOn(DateTime day) {
    final groups = <String, List<AvailableSlot>>{};
    for (final slot in on(day)) {
      groups.putIfAbsent(partOfDay(slot.slotStartAt), () => []).add(slot);
    }
    return groups;
  }

  /// First day after [day] that still has a free slot.
  DateTime? nextFreeDayAfter(DateTime day) {
    for (final slot in slots) {
      if (dayOf(slot).isAfter(day)) return dayOf(slot);
    }
    return null;
  }
}

String partOfDay(DateTime time) {
  final hour = time.toLocal().hour;
  if (hour < 12) return 'Morning'.tr;
  return hour < 17 ? 'Afternoon'.tr : 'Evening'.tr;
}
