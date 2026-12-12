import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '/core/constants/app_colors.dart';
import 'app_card.dart';
import 'app_tappable.dart';

/// Month grid, Monday first, with the number of items on each day.
class AppMonthCalendar extends StatelessWidget {
  final DateTime month;
  final int Function(DateTime day) countOn;
  final ValueChanged<DateTime> onDayTap;

  /// Day drawn with an outline.
  final DateTime? selected;

  /// Replaces the count under the day number, e.g. coloured dots.
  final Widget? Function(DateTime day)? markerOn;

  const AppMonthCalendar({
    super.key,
    required this.month,
    required this.countOn,
    required this.onDayTap,
    this.selected,
    this.markerOn,
  });

  /// Short weekday names in the app's language, Monday first.
  static List<String> get weekdayLetters {
    final monday = DateTime(2024, 1, 1);
    return [
      for (var i = 0; i < 7; i++)
        DateFormat('EEEEE').format(monday.add(Duration(days: i))),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final offset = DateTime(month.year, month.month).weekday - 1;
    final days = DateUtils.getDaysInMonth(month.year, month.month);
    final weeks = ((offset + days) / 7).ceil();
    return AppCard(
      padding: const EdgeInsets.fromLTRB(10, 14, 10, 10),
      child: Column(
        children: [
          Row(
            children: [
              for (final name in weekdayLetters)
                Expanded(
                  child: Text(
                    name,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.muted,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          for (var week = 0; week < weeks; week++)
            Row(
              children: [
                for (var i = week * 7; i < week * 7 + 7; i++)
                  Expanded(
                    child: i < offset || i >= offset + days
                        ? const SizedBox(height: 58)
                        : _DayCell(
                            day: DateTime(
                              month.year,
                              month.month,
                              i - offset + 1,
                            ),
                            countOn: countOn,
                            onTap: onDayTap,
                            selected: selected,
                            markerOn: markerOn,
                          ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  final DateTime day;
  final int Function(DateTime day) countOn;
  final ValueChanged<DateTime> onTap;
  final DateTime? selected;
  final Widget? Function(DateTime day)? markerOn;

  const _DayCell({
    required this.day,
    required this.countOn,
    required this.onTap,
    this.selected,
    this.markerOn,
  });

  @override
  Widget build(BuildContext context) {
    final count = countOn(day);
    final isToday = DateUtils.isSameDay(day, DateTime.now());
    final isSelected = DateUtils.isSameDay(day, selected);
    final marker = markerOn?.call(day);
    return AppTappable(
      onTap: () => onTap(day),
      semanticLabel: '@date, @count visits'.trParams({
        'date': MaterialLocalizations.of(context).formatFullDate(day),
        'count': '$count',
      }),
      child: SizedBox(
        height: 58,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isToday ? AppColors.primary : null,
                shape: BoxShape.circle,
                border: isSelected && !isToday
                    ? Border.all(color: AppColors.primary, width: 2)
                    : null,
              ),
              child: FittedBox(
                child: Text(
                  '${day.day}',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: isToday ? Colors.white : AppColors.ink,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 2),
            if (markerOn != null)
              SizedBox(height: 16, child: Center(child: marker))
            else
              Container(
                height: 16,
                constraints: const BoxConstraints(minWidth: 20),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: count == 0 ? null : AppColors.avatar,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: count == 0
                    ? null
                    : FittedBox(
                        child: Text(
                          '$count',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
              ),
          ],
        ),
      ),
    );
  }
}
