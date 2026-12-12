import 'package:flutter/material.dart';
import 'package:get/get_utils/get_utils.dart';
import 'package:intl/intl.dart';

import '/data/models/appointment.dart';
import '/data/models/doctor_availability_window.dart';
import '/data/models/doctor_time_off.dart';
import '/data/models/user.dart';

/// "₹4,500" with Indian digit grouping.
String formatRupees(num amount) => NumberFormat.currency(
  locale: 'en_IN',
  symbol: '₹',
  decimalDigits: 0,
).format(amount);

/// "10:10 AM"
String formatTime(DateTime time) => DateFormat('h:mm a').format(time.toLocal());

/// "Today", "Tomorrow", or "Tue, 15 Dec"
String formatRelativeDay(DateTime date) {
  final day = DateUtils.dateOnly(date.toLocal());
  final today = DateUtils.dateOnly(DateTime.now());
  if (day == today) return 'Today'.tr;
  if (day == DateUtils.addDaysToDate(today, 1)) return 'Tomorrow'.tr;
  return DateFormat('EEE, d MMM').format(day);
}

/// "Dr. Asha Patel", without doubling an existing "Dr."
String formatDoctorName(String? name) {
  final trimmed = name?.trim() ?? '';
  if (trimmed.isEmpty) return 'Your doctor'.tr;
  return RegExp(r'^dr\b', caseSensitive: false).hasMatch(trimmed)
      ? trimmed
      : 'Dr. @trimmed'.trParams({'trimmed': trimmed});
}

/// Display helpers for an appointment. All times are local.
extension AppointmentDisplay on Appointment {
  DateTime get localStart => startAt.toLocal();
  DateTime get localEnd => endAt.toLocal();
  int get minutes => endAt.difference(startAt).inMinutes;

  /// Visit type or reason typed while booking.
  String get title {
    final text = reason?.trim() ?? '';
    return text.isEmpty ? 'Physiotherapy visit'.tr : text;
  }
}

/// "Today, 10:10 AM"
String formatVisitTime(Appointment visit) =>
    '${formatRelativeDay(visit.localStart)}, ${formatTime(visit.startAt)}';

/// "25 Dec", "25 – 27 Dec" or "Today, 1:00 PM – 2:00 PM"
String formatTimeOff(DoctorTimeOff off) {
  final start = off.startAt.toLocal();
  final end = off.endAt.toLocal();
  bool isMidnight(DateTime t) => t.hour == 0 && t.minute == 0;
  final day = DateFormat('d MMM');
  if (isMidnight(start) && isMidnight(end)) {
    final last = DateUtils.addDaysToDate(end, -1);
    if (DateUtils.isSameDay(start, last)) return day.format(start);
    return '${(start.month == last.month ? DateFormat('d') : day).format(start)}'
        ' – ${day.format(last)}';
  }
  if (DateUtils.isSameDay(start, end)) {
    return '${formatRelativeDay(start)}, ${formatTime(start)} – '
        '${formatTime(end)}';
  }
  return '${day.format(start)}, ${formatTime(start)} – '
      '${day.format(end)}, ${formatTime(end)}';
}

/// "34 · Male", leaving out what is not known.
String formatAgeGender(User patient) => [
  if (patient.age != null) '${patient.age}',
  if (patient.gender?.isNotEmpty ?? false) patient.gender!.capitalizeFirst!.tr,
].join(' · ');

/// Groups weekly hours into short lines such as
/// "Mon–Sat · 9:00 AM – 1:00 PM, 5:00 PM – 8:30 PM".
List<String> formatWeeklyHours(List<DoctorAvailabilityWindow> windows) {
  final names = [
    'Mon'.tr,
    'Tue'.tr,
    'Wed'.tr,
    'Thu'.tr,
    'Fri'.tr,
    'Sat'.tr,
    'Sun'.tr,
  ];
  final byDay = List.generate(7, (day) {
    final slots =
        windows.where((w) => w.isActive && w.dayOfWeek == day).toList()
          ..sort((a, b) => a.startTime.compareTo(b.startTime));
    return slots
        .map((w) => '${formatClock(w.startTime)} – ${formatClock(w.endTime)}')
        .join(', ');
  });

  final lines = <String>[];
  for (var day = 0; day < 7; day++) {
    if (byDay[day].isEmpty) continue;
    var last = day;
    while (last < 6 && byDay[last + 1] == byDay[day]) {
      last++;
    }
    final label = last == day ? names[day] : '${names[day]}–${names[last]}';
    lines.add('$label · ${byDay[day]}');
    day = last;
  }
  return lines;
}

/// "5:30 PM"
String formatTimeOfDay(TimeOfDay time) =>
    formatClock('${time.hour}:${time.minute}');

/// Database time "17:30:00" to "5:30 PM".
String formatClock(String time) {
  final parts = time.split(':');
  final hour = int.tryParse(parts.first) ?? 0;
  final minute = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
  return DateFormat('h:mm a').format(DateTime(2000, 1, 1, hour, minute));
}
