import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '/core/constants/app_colors.dart';
import '/core/constants/app_constants.dart';
import 'app_tappable.dart';

/// Scrollable row of days; seven are visible at once.
class AppDateStrip extends StatefulWidget {
  final DateTime firstDate;
  final int dayCount;
  final DateTime selected;
  final ValueChanged<DateTime> onSelected;

  const AppDateStrip({
    super.key,
    required this.firstDate,
    required this.dayCount,
    required this.selected,
    required this.onSelected,
  });

  @override
  State<AppDateStrip> createState() => _AppDateStripState();
}

class _AppDateStripState extends State<AppDateStrip> {
  static const double _gap = 6;
  ScrollController? _scroll;

  int get _selectedIndex => DateUtils.dateOnly(
    widget.selected,
  ).difference(DateUtils.dateOnly(widget.firstDate)).inDays;

  @override
  void dispose() {
    _scroll?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth - _gap * 6) / 7;
        final lastStart = widget.dayCount > 7 ? widget.dayCount - 7 : 0;
        _scroll ??= ScrollController(
          initialScrollOffset:
              (_selectedIndex - 2).clamp(0, lastStart) * (width + _gap),
        );
        return SizedBox(
          height: 64,
          child: ListView.separated(
            controller: _scroll,
            scrollDirection: Axis.horizontal,
            itemCount: widget.dayCount,
            separatorBuilder: (_, _) => const SizedBox(width: _gap),
            itemBuilder: (context, index) {
              final day = DateUtils.addDaysToDate(
                DateUtils.dateOnly(widget.firstDate),
                index,
              );
              return SizedBox(
                width: width,
                child: _DayCell(
                  day: day,
                  selected: DateUtils.isSameDay(day, widget.selected),
                  onTap: () => widget.onSelected(day),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _DayCell extends StatelessWidget {
  final DateTime day;
  final bool selected;
  final VoidCallback onTap;

  const _DayCell({
    required this.day,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final foreground = selected ? Colors.white : AppColors.ink;
    return AppTappable(
      onTap: onTap,
      selected: selected,
      semanticLabel: DateFormat('EEEE d MMMM').format(day),
      child: ExcludeSemantics(
        child: AnimatedContainer(
          duration: AppConstants.shortAnimation,
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.border,
            ),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  DateFormat('EEE').format(day),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: foreground,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${day.day}',
                  style: TextStyle(
                    fontSize: 17,
                    height: 1.2,
                    fontWeight: FontWeight.w800,
                    color: foreground,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Month + day tile shown beside an appointment.
class AppDateTile extends StatelessWidget {
  final DateTime date;
  final Color background;
  final Color foreground;

  const AppDateTile(
    this.date, {
    super.key,
    this.background = AppColors.tint,
    this.foreground = AppColors.primary,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 54,
      height: 58,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            DateFormat('MMM').format(date).toUpperCase(),
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: foreground,
            ),
          ),
          Text(
            '${date.day}',
            style: TextStyle(
              fontSize: 20,
              height: 1.2,
              fontWeight: FontWeight.w800,
              color: foreground,
            ),
          ),
        ],
      ),
    );
  }
}
