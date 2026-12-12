import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '/data/base_class/base_screen.dart';
import '/data/models/appointment.dart';
import '/data/models/enums.dart';
import '/screens/user_dashboard/appointments/appointments_controller.dart';
import '/utils/formatters.dart';
import '/widgets/app_bottom_nav_bar.dart';
import '/widgets/app_kit.dart';

/// "Bookings" tab: upcoming and past visits.
class AppointmentsScreen extends BaseScreenView<AppointmentsController> {
  const AppointmentsScreen({super.key});

  @override
  Widget buildView(BuildContext context) {
    return GetBuilder<AppointmentsController>(
      id: AppointmentsController.contentId,
      builder: (controller) => Column(
        children: [
          AppPageHeader(
            title: 'Appointments'.tr,
            showBack: false,
            actions: [
              AppIconButton(
                AppIcons.plus,
                tooltip: 'Book appointment'.tr,
                onTap: controller.onBookAppointmentTap,
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: AppSegmentedControl(
              labels: AppointmentsController.tabs,
              selectedIndex: controller.tabIndex,
              onChanged: controller.onTabChanged,
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: controller.refreshAppointments,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  20,
                  16,
                  20,
                  AppBottomNavBar.clearance(context),
                ),
                children: controller.loading
                    ? const [AppLoading()]
                    : controller.tabIndex == 0
                    ? _upcoming(controller)
                    : _past(controller),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _upcoming(AppointmentsController c) {
    final recent = c.past.take(4).toList();
    return [
      if (c.upcoming.isEmpty)
        c.failed
            ? AppEmptyState(
                title: 'Could not load your visits'.tr,
                message: 'Check your internet connection and try again.'.tr,
                actionLabel: 'Try again'.tr,
                onAction: c.refreshAppointments,
              )
            : AppEmptyState(
                icon: AppIcons.calendar,
                title: 'No upcoming visits'.tr,
                message: 'Book a visit and it will show up here.'.tr,
                actionLabel: 'Book a visit'.tr,
                onAction: c.onBookAppointmentTap,
              ),
      for (final appointment in c.upcoming) ...[
        _VisitCard(controller: c, appointment: appointment),
        const SizedBox(height: 14),
      ],
      if (recent.isNotEmpty) ...[
        AppSectionTitle(
          'Past visits'.tr,
          trailing: AppTextLink('Full history'.tr, onTap: c.onHistoryTap),
        ),
        const SizedBox(height: 4),
        AppDividedColumn(
          children: [for (final a in recent) _PastVisitRow(appointment: a)],
        ),
      ],
    ];
  }

  List<Widget> _past(AppointmentsController c) {
    if (c.past.isEmpty) {
      return [
        AppEmptyState(
          icon: AppIcons.calendar,
          title: 'No past visits'.tr,
          message: 'Your finished and cancelled visits will show up here.'.tr,
        ),
      ];
    }
    return [
      AppSectionTitle(
        c.past.length == 1
            ? '1 visit'.tr
            : '@count visits'.trParams({'count': '${c.past.length}'}),
        trailing: AppTextLink('Treatment history'.tr, onTap: c.onHistoryTap),
      ),
      const SizedBox(height: 4),
      AppDividedColumn(
        children: [for (final a in c.past) _PastVisitRow(appointment: a)],
      ),
    ];
  }
}

class _VisitCard extends StatelessWidget {
  final AppointmentsController controller;
  final Appointment appointment;

  const _VisitCard({required this.controller, required this.appointment});

  @override
  Widget build(BuildContext context) {
    final start = appointment.localStart;
    final pending = appointment.status == AppointmentStatus.pending;
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppDateTile(start),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      appointment.title.tr,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    Text(
                      '@date · @time · @minutes min'.trParams({
                        'date': DateFormat('EEE').format(start),
                        'time': formatTime(start),
                        'minutes': '${appointment.minutes}',
                      }),
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              pending
                  ? AppBadge('Pending'.tr, tone: AppTone.amber)
                  : AppBadge('Confirmed'.tr, tone: AppTone.green),
            ],
          ),
          if (appointment.bookedFor == 'other' &&
              appointment.otherPersonName != null) ...[
            const SizedBox(height: 8),
            Text(
              'For @name'.trParams({'name': '${appointment.otherPersonName}'}),
              style: const TextStyle(fontSize: 13, color: AppColors.body),
            ),
          ],
          if (pending) ...[
            const SizedBox(height: 8),
            Text(
              'Waiting for the doctor to confirm'.tr,
              style: const TextStyle(fontSize: 13, color: AppColors.warning),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              if (!pending) ...[
                Expanded(
                  child: AppButton(
                    'Reschedule'.tr,
                    height: 44,
                    style: AppButtonStyle.tint,
                    onPressed: () => controller.onRescheduleTap(appointment),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: AppButton(
                  pending ? 'Cancel request'.tr : 'Cancel'.tr,
                  height: 44,
                  style: AppButtonStyle.danger,
                  onPressed: () => controller.onCancelTap(appointment),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PastVisitRow extends StatelessWidget {
  final Appointment appointment;

  const _PastVisitRow({required this.appointment});

  @override
  Widget build(BuildContext context) {
    final open =
        appointment.status == AppointmentStatus.pending ||
        appointment.status == AppointmentStatus.confirmed;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  appointment.title.tr,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
                Text(
                  '${DateFormat('EEE, d MMM y').format(appointment.localStart)}'
                  ' · ${formatTime(appointment.startAt)}',
                  style: const TextStyle(fontSize: 12, color: AppColors.muted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          // The time has passed but the clinic has not closed the visit yet
          open
              ? AppBadge('Past'.tr, tone: AppTone.neutral)
              : AppBadge.appointment(appointment.status),
        ],
      ),
    );
  }
}
