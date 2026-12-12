import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '/data/base_class/base_screen.dart';
import '/data/models/appointment_request.dart';
import '/data/models/enums.dart';
import '/screens/doctor_dashboard/attendance/attendance_controller.dart';
import '/utils/formatters.dart';
import '/widgets/app_kit.dart';
import '/widgets/app_month_calendar.dart';
import '/widgets/app_schedule_rows.dart';

/// Month calendar of who came, and the list of the chosen day.
class AttendanceScreen extends BaseScreenView<AttendanceController> {
  const AttendanceScreen({super.key});

  @override
  Widget buildView(BuildContext context) {
    return GetBuilder<AttendanceController>(
      id: AttendanceController.contentId,
      builder: (c) => Scaffold(
        appBar: AppPageHeader(
          title: 'Attendance'.tr,
          subtitle: c.patient?.fullName,
        ),
        body: RefreshIndicator(
          onRefresh: c.load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 110),
            children: [
              _MonthBar(controller: c),
              const SizedBox(height: 12),
              _Summary(controller: c),
              const SizedBox(height: 12),
              AppMonthCalendar(
                month: c.month,
                selected: c.selectedDay,
                countOn: (day) => c.visitsOn(day).length,
                markerOn: (day) => _DayMarks(
                  came: c.cameOn(day),
                  missed: c.missedOn(day),
                  unmarked: c.unmarkedOn(day),
                ),
                onDayTap: c.selectDay,
              ),
              const SizedBox(height: 10),
              const _Legend(),
              const SizedBox(height: 18),
              ..._dayList(c),
            ],
          ),
        ),
        floatingActionButton: c.canMarkSelectedDay
            ? AppFab(
                label: 'Mark attendance'.tr,
                icon: AppIcons.check,
                onTap: c.onMarkTap,
              )
            : null,
      ),
    );
  }

  List<Widget> _dayList(AttendanceController c) {
    if (c.isLoading) return const [AppLoading(padding: 24)];
    if (c.failed) {
      return [
        AppEmptyState(
          compact: true,
          title: 'Could not load attendance'.tr,
          message: 'Check your internet connection and try again.'.tr,
          actionLabel: 'Try again'.tr,
          onAction: c.load,
        ),
      ];
    }
    final visits = c.visitsOn(c.selectedDay);
    return [
      AppSectionTitle(
        formatRelativeDay(c.selectedDay),
        trailing: Text(
          '@came came · @missed did not come'.trParams({
            'came': '${c.cameOn(c.selectedDay)}',
            'missed': '${c.missedOn(c.selectedDay)}',
          }),
          style: const TextStyle(fontSize: 12, color: AppColors.muted),
        ),
      ),
      const SizedBox(height: 8),
      if (visits.isEmpty)
        AppEmptyState(
          compact: true,
          icon: AppIcons.calendar,
          title: 'Nobody marked on this day'.tr,
          message: c.canMarkSelectedDay
              ? 'Tap Mark attendance to add a patient who came.'.tr
              : 'Attendance can be marked for today or an earlier day.'.tr,
        )
      else
        for (final visit in visits) ...[
          _Row(request: visit, onTap: () => c.onVisitTap(visit)),
          const SizedBox(height: 8),
        ],
    ];
  }
}

class _MonthBar extends StatelessWidget {
  final AttendanceController controller;

  const _MonthBar({required this.controller});

  @override
  Widget build(BuildContext context) {
    final unit = 'month'.tr;
    return Row(
      children: [
        AppIconButton(
          AppIcons.back,
          tooltip: 'Previous @unit'.trParams({'unit': unit}),
          background: Colors.white,
          borderColor: AppColors.border,
          onTap: () => controller.changeMonth(-1),
        ),
        Expanded(
          child: Text(
            DateFormat('MMMM y').format(controller.month),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
        ),
        AppIconButton(
          AppIcons.chevronRight,
          tooltip: 'Next @unit'.trParams({'unit': unit}),
          background: Colors.white,
          borderColor: AppColors.border,
          onTap: controller.isCurrentMonth
              ? null
              : () => controller.changeMonth(1),
        ),
      ],
    );
  }
}

/// Totals of the month.
class _Summary extends StatelessWidget {
  final AttendanceController controller;

  const _Summary({required this.controller});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final came = c.monthCame;
    final missed = c.monthMissed;
    final stats = [
      ('Came'.tr, '$came', AppColors.success),
      ('Did not come'.tr, '$missed', AppColors.danger),
      if (c.patient == null)
        ('Patients'.tr, '${c.monthPatients}', AppColors.primary)
      else
        (
          'Attendance'.tr,
          came + missed == 0
              ? '–'
              : '${(came * 100 / (came + missed)).round()}%',
          AppColors.primary,
        ),
    ];
    return Row(
      children: [
        for (final (i, (label, value, color)) in stats.indexed) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: AppCard(
              radius: 16,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    c.isLoading ? '–' : value,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: color,
                    ),
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      label,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.muted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Small coloured counts under a day number.
class _DayMarks extends StatelessWidget {
  final int came;
  final int missed;
  final int unmarked;

  const _DayMarks({
    required this.came,
    required this.missed,
    required this.unmarked,
  });

  @override
  Widget build(BuildContext context) {
    Widget dot(int count, Color color, Color background) => Container(
      height: 16,
      constraints: const BoxConstraints(minWidth: 16),
      padding: const EdgeInsets.symmetric(horizontal: 3),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: FittedBox(
        child: Text(
          '$count',
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
      ),
    );
    final marks = [
      if (came > 0) dot(came, AppColors.success, AppColors.successBg),
      if (missed > 0) dot(missed, AppColors.danger, AppColors.dangerBg),
      if (came + missed == 0 && unmarked > 0)
        dot(unmarked, AppColors.warning, AppColors.warningBg),
    ];
    if (marks.isEmpty) return const SizedBox.shrink();
    return FittedBox(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (i, mark) in marks.indexed) ...[
            if (i > 0) const SizedBox(width: 2),
            mark,
          ],
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    final items = [
      ('Came'.tr, AppColors.success, AppColors.successBg),
      ('Did not come'.tr, AppColors.danger, AppColors.dangerBg),
      ('Not marked'.tr, AppColors.warning, AppColors.warningBg),
    ];
    return Wrap(
      spacing: 14,
      runSpacing: 6,
      alignment: WrapAlignment.center,
      children: [
        for (final (label, color, background) in items)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: background,
                  border: Border.all(color: color, width: 1.5),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 5),
              Text(
                label,
                style: const TextStyle(fontSize: 12, color: AppColors.body),
              ),
            ],
          ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  final AppointmentRequest request;
  final VoidCallback onTap;

  const _Row({required this.request, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final visit = request.appointment;
    final passed = visit.startAt.isBefore(DateTime.now());
    final (label, tone, edge) = switch (visit.status) {
      AppointmentStatus.completed => (
        'Came'.tr,
        AppTone.green,
        AppColors.success,
      ),
      AppointmentStatus.noShow => (
        'Did not come'.tr,
        AppTone.red,
        AppColors.danger,
      ),
      _ when passed => ('Not marked'.tr, AppTone.amber, AppColors.warning),
      _ => ('Booked'.tr, AppTone.teal, AppColors.primary),
    };
    final note = visit.doctorNote?.trim() ?? '';
    return AppVisitRow(
      title: request.visitorName,
      subtitle: [
        formatTime(visit.startAt),
        if (note.isNotEmpty) note else visit.title.tr,
      ].join(' · '),
      edgeColor: edge,
      badge: AppBadge(label, tone: tone),
      onTap: onTap,
    );
  }
}
