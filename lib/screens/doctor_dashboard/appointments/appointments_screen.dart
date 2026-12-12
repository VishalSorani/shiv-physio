import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '/data/base_class/base_screen.dart';
import '/data/models/appointment_request.dart';
import '/data/models/enums.dart';
import '/screens/doctor_dashboard/appointments/appointments_controller.dart';
import '/utils/formatters.dart';
import '/widgets/app_bottom_nav_bar.dart';
import '/widgets/app_kit.dart';
import '/widgets/app_month_calendar.dart';
import '/widgets/app_schedule_rows.dart';

class DoctorAppointmentsScreen
    extends BaseScreenView<DoctorAppointmentsController> {
  const DoctorAppointmentsScreen({super.key});

  @override
  Widget buildView(BuildContext context) {
    final clearance = AppBottomNavBar.clearance(context);
    return GetBuilder<DoctorAppointmentsController>(
      id: DoctorAppointmentsController.contentId,
      builder: (c) => Stack(
        children: [
          Column(
            children: [
              AppPageHeader(
                title: 'Schedule'.tr,
                subtitle: DateFormat('EEEE, d MMMM').format(c.selectedDate),
                showBack: false,
                actions: [
                  AppIconButton(
                    AppIcons.check,
                    tooltip: 'Attendance'.tr,
                    onTap: c.dashboard.openAttendance,
                  ),
                  AppIconButton(
                    AppIcons.block,
                    tooltip: 'Block time'.tr,
                    onTap: () => c.dashboard.blockTime(day: c.selectedDate),
                  ),
                  AppIconButton(
                    AppIcons.settings,
                    tooltip: 'Availability'.tr,
                    onTap: c.dashboard.openAvailability,
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: AppSegmentedControl(
                  labels: ['Day'.tr, 'Week'.tr, 'Month'.tr],
                  selectedIndex: c.mode.index,
                  onChanged: c.onModeChanged,
                ),
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: c.mode == ScheduleMode.day
                    ? AppDateStrip(
                        firstDate: c.firstDate,
                        dayCount: DoctorAppointmentsController.dayCount,
                        selected: c.selectedDate,
                        onSelected: c.onDateSelected,
                      )
                    : _PeriodBar(controller: c),
              ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: c.refreshAppointmentRequests,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(20, 12, 20, clearance + 68),
                    children: _content(c),
                  ),
                ),
              ),
            ],
          ),
          Positioned(
            right: 20,
            bottom: clearance + 4,
            child: AppFab(
              label: 'Appointment'.tr,
              onTap: c.dashboard.bookVisit,
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _content(DoctorAppointmentsController c) {
    if (c.isLoading) return const [AppLoading()];
    if (c.failed) {
      return [
        AppEmptyState(
          title: 'Could not load the schedule'.tr,
          message: 'Check your internet connection and try again.'.tr,
          actionLabel: 'Try again'.tr,
          onAction: c.retry,
        ),
      ];
    }
    return switch (c.mode) {
      ScheduleMode.day => _dayContent(c),
      ScheduleMode.week => _weekContent(c),
      ScheduleMode.month => [
        AppMonthCalendar(
          month: c.selectedDate,
          countOn: (day) => c.visitsOn(day).length,
          onDayTap: c.openDay,
        ),
      ],
    };
  }

  List<Widget> _dayContent(DoctorAppointmentsController c) {
    final groups = c.dayGroups;
    if (groups.isEmpty) {
      return [
        AppEmptyState(
          compact: true,
          icon: AppIcons.calendar,
          title: 'Nothing on this day'.tr,
          message: 'No visits and no free slots.'.tr,
        ),
      ];
    }
    return [
      Text(
        c.daySummary,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: AppColors.muted,
        ),
      ),
      for (final MapEntry(key: label, value: entries) in groups.entries) ...[
        const SizedBox(height: 14),
        AppOverline(label),
        const SizedBox(height: 10),
        for (final entry in entries)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: AppTimeRow(
              time: switch (entry) {
                BlockedEntry(allDay: true) => 'All day'.tr,
                _ => DateFormat('h:mm').format(entry.start),
              },
              child: switch (entry) {
                VisitEntry(:final request) => _VisitRow(
                  request: request,
                  onTap: () => c.dashboard.openVisit(request),
                ),
                FreeEntry(:final start) => AppFreeSlotRow(
                  onTap: () => c.onFreeSlotTap(start),
                ),
                BlockedEntry(:final timeOff) => AppBlockedRow(
                  label: [
                    'Blocked'.tr,
                    if (timeOff.reason?.isNotEmpty ?? false) timeOff.reason!,
                  ].join(' · '),
                  onTap: () => c.onBlockedTap(entry),
                ),
              },
            ),
          ),
      ],
    ];
  }

  List<Widget> _weekContent(DoctorAppointmentsController c) {
    final days = c.weekDaysWithVisits;
    if (days.isEmpty) {
      return [
        AppEmptyState(
          compact: true,
          icon: AppIcons.calendar,
          title: 'No visits this week'.tr,
          message: 'Visits you confirm or add are listed here.'.tr,
        ),
      ];
    }
    return [
      for (final day in days) ...[
        AppSectionTitle(
          formatRelativeDay(day),
          trailing: AppTextLink('Open day'.tr, onTap: () => c.openDay(day)),
        ),
        const SizedBox(height: 8),
        for (final request in c.visitsOn(day))
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: AppTimeRow(
              time: DateFormat(
                'h:mm',
              ).format(request.appointment.startAt.toLocal()),
              child: _VisitRow(
                request: request,
                onTap: () => c.dashboard.openVisit(request),
              ),
            ),
          ),
        const SizedBox(height: 10),
      ],
    ];
  }
}

class _PeriodBar extends StatelessWidget {
  final DoctorAppointmentsController controller;

  const _PeriodBar({required this.controller});

  @override
  Widget build(BuildContext context) {
    final unit = (controller.mode == ScheduleMode.week ? 'week' : 'month').tr;
    return Row(
      children: [
        AppIconButton(
          AppIcons.back,
          tooltip: 'Previous @unit'.trParams({'unit': unit}),
          background: Colors.white,
          borderColor: AppColors.border,
          onTap: () => controller.movePeriod(-1),
        ),
        Expanded(
          child: Text(
            controller.periodLabel,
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
          onTap: () => controller.movePeriod(1),
        ),
      ],
    );
  }
}

class _VisitRow extends StatelessWidget {
  final AppointmentRequest request;
  final VoidCallback onTap;

  const _VisitRow({required this.request, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final status = request.appointment.status;
    return AppVisitRow(
      title: request.visitorName,
      subtitle: request.appointment.title.tr,
      edgeColor: switch (status) {
        AppointmentStatus.completed => AppColors.success,
        AppointmentStatus.pending => AppColors.warning,
        AppointmentStatus.noShow => AppColors.danger,
        AppointmentStatus.cancelled => AppColors.outline,
        AppointmentStatus.confirmed => AppColors.primary,
      },
      badge: AppBadge.appointment(status),
      onTap: onTap,
    );
  }
}
