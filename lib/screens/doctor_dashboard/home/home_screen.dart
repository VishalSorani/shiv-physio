import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '/data/base_class/base_screen.dart';
import '/data/models/appointment_request.dart';
import '/screens/doctor_dashboard/doctor_dashboard_controller.dart';
import '/screens/doctor_dashboard/home/home_controller.dart';
import '/utils/formatters.dart';
import '/widgets/app_bar_chart.dart';
import '/widgets/app_bottom_nav_bar.dart';
import '/widgets/app_kit.dart';

class DoctorHomeScreen extends BaseScreenView<DoctorHomeController> {
  const DoctorHomeScreen({super.key});

  @override
  Widget buildView(BuildContext context) {
    const gap = SizedBox(height: 14);
    return Column(
      children: [
        const _Header(),
        Expanded(
          child: RefreshIndicator(
            onRefresh: controller.refreshHomeData,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                20,
                0,
                20,
                AppBottomNavBar.clearance(context),
              ),
              children: [
                const _Report(),
                GetBuilder<DoctorHomeController>(
                  id: DoctorHomeController.visitsId,
                  builder: (c) => c.nextVisit == null
                      ? const SizedBox.shrink()
                      : Padding(
                          padding: const EdgeInsets.only(top: 14),
                          child: _NextVisitCard(
                            controller: c,
                            request: c.nextVisit!,
                          ),
                        ),
                ),
                gap,
                const _Requests(),
                const SizedBox(height: 18),
                AppSectionTitle('Quick actions'.tr),
                const SizedBox(height: 12),
                const _QuickActions(),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return GetBuilder<DoctorHomeController>(
      id: DoctorHomeController.headerId,
      builder: (c) => SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 12, 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      DateFormat('EEEE, d MMM').format(DateTime.now()),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: AppColors.muted,
                      ),
                    ),
                    Text(
                      c.greeting,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.44,
                        color: AppColors.ink,
                      ),
                    ),
                  ],
                ),
              ),
              AppIconButton(
                AppIcons.bell,
                tooltip: c.hasUnreadNotifications
                    ? 'Notifications, unread'.tr
                    : 'Notifications'.tr,
                onTap: c.onNotificationTap,
                showDot: c.hasUnreadNotifications,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Visits, attendance and bills of the chosen days, with the days to show.
class _Report extends StatelessWidget {
  const _Report();

  static String _number(int? n) => n == null ? '–' : '$n';

  @override
  Widget build(BuildContext context) {
    return GetBuilder<DoctorHomeController>(
      id: DoctorHomeController.reportId,
      builder: (c) {
        final ready = c.reportLoaded && !c.reportFailed;
        String show(int value) => ready ? '$value' : '–';
        final stats = [
          (
            AppIcons.calendar,
            AppColors.primary,
            'Visits'.tr,
            show(c.visitCount),
          ),
          (AppIcons.check, AppColors.success, 'Came'.tr, show(c.cameCount)),
          (
            AppIcons.close,
            AppColors.danger,
            'Did not come'.tr,
            show(c.missedCount),
          ),
          (
            AppIcons.people,
            AppColors.primary,
            'Patients'.tr,
            show(c.patientCount),
          ),
          (
            AppIcons.receipt,
            AppColors.orange,
            'Bills'.tr,
            ready ? _number(c.billCount) : '–',
          ),
          (
            AppIcons.receipt,
            AppColors.orange,
            'Amount billed'.tr,
            ready && c.billedTotal != null ? formatRupees(c.billedTotal!) : '–',
          ),
        ];
        Widget row(int from) => IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = from; i < from + 3; i++) ...[
                if (i > from) const SizedBox(width: 10),
                Expanded(
                  child: _StatCard(
                    icon: stats[i].$1,
                    color: stats[i].$2,
                    label: stats[i].$3,
                    value: stats[i].$4,
                  ),
                ),
              ],
            ],
          ),
        );
        final bars = ready ? c.chartBars : const <ReportBar>[];
        final percent = ready ? c.attendancePercent : null;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppSectionTitle(
              'Report'.tr,
              trailing: Text(
                c.rangeLabel,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.muted,
                ),
              ),
            ),
            const SizedBox(height: 10),
            AppChipRow(
              labels: [
                'Today'.tr,
                'Yesterday'.tr,
                'This week'.tr,
                'This month'.tr,
                'Last month'.tr,
                'Pick dates'.tr,
              ],
              selectedIndex: c.period.index,
              onChanged: (i) => c.selectPeriod(ReportPeriod.values[i]),
            ),
            const SizedBox(height: 12),
            if (c.reportFailed)
              AppEmptyState(
                compact: true,
                title: 'Could not load the report'.tr,
                message: 'Check your internet connection and try again.'.tr,
                actionLabel: 'Try again'.tr,
                onAction: () => c.selectPeriod(c.period),
              )
            else ...[
              row(0),
              const SizedBox(height: 10),
              row(3),
              if (percent != null) ...[
                const SizedBox(height: 10),
                Text(
                  'Attendance: @percent% of marked visits'.trParams({
                    'percent': '$percent',
                  }),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.muted,
                  ),
                ),
              ],
              if (bars.isNotEmpty) ...[
                const SizedBox(height: 14),
                AppCard(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                  child: Column(
                    children: [
                      AppSectionTitle(c.chartTitle),
                      const SizedBox(height: 6),
                      AppBarChart(
                        labels: [for (final b in bars) b.label],
                        values: [for (final b in bars) b.value],
                        highlighted: bars.indexWhere((b) => b.current),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ],
        );
      },
    );
  }
}

class _StatCard extends StatelessWidget {
  final AppIcons icon;
  final Color color;
  final String label;
  final String value;

  const _StatCard({
    required this.icon,
    this.color = AppColors.primary,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              children: [
                AppIcon(icon, size: 18, color: color),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 24,
                height: 1.25,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NextVisitCard extends StatelessWidget {
  final DoctorHomeController controller;
  final AppointmentRequest request;

  const _NextVisitCard({required this.controller, required this.request});

  String get _when {
    final minutes = request.appointment.startAt
        .difference(DateTime.now())
        .inMinutes;
    if (minutes <= 0) return 'NOW'.tr;
    return minutes < 60
        ? 'NEXT · IN @minutes MIN'.trParams({'minutes': '$minutes'})
        : 'NEXT · @time'.trParams({
            'time': formatTime(request.appointment.startAt),
          });
  }

  @override
  Widget build(BuildContext context) {
    final details = [
      request.appointment.title.tr,
      ?controller.nextDiagnosis,
    ].join(' · ');
    return AppHeroCard(
      radius: 18,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _when,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.onPrimarySoft,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              AppAvatar(
                name: request.visitorName,
                imageUrl: request.patient.avatarUrl,
                background: Colors.white.withValues(alpha: 0.2),
                foreground: Colors.white,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${request.visitorName} · '
                      '${formatTime(request.appointment.startAt)}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 17,
                        height: 1.25,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      details,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.tint,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: AppButton(
                  'Open record'.tr,
                  height: 44,
                  style: AppButtonStyle.onTeal,
                  onPressed: () =>
                      controller.dashboard.openPatient(request.patient),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: AppButton(
                  'Start session'.tr,
                  height: 44,
                  style: AppButtonStyle.white,
                  onPressed: () => controller.dashboard.startSession(request),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Requests extends StatelessWidget {
  const _Requests();

  @override
  Widget build(BuildContext context) {
    return GetBuilder<DoctorHomeController>(
      id: DoctorHomeController.requestsId,
      builder: (c) => AppCard(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppSectionTitle(
              'Booking requests'.tr,
              trailing: c.requests.isEmpty
                  ? null
                  : AppBadge(
                      '@count new'.trParams({'count': '${c.requests.length}'}),
                      tone: AppTone.amber,
                    ),
            ),
            const SizedBox(height: 6),
            if (c.requests.isEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  'No requests are waiting for you.'.tr,
                  style: const TextStyle(fontSize: 13, color: AppColors.muted),
                ),
              )
            else
              AppDividedColumn(
                children: [
                  for (final request in c.requests)
                    _RequestRow(dashboard: c.dashboard, request: request),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _RequestRow extends StatelessWidget {
  final DoctorDashboardController dashboard;
  final AppointmentRequest request;

  const _RequestRow({required this.dashboard, required this.request});

  @override
  Widget build(BuildContext context) {
    final visit = request.appointment;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: AppTappable(
              onTap: () => dashboard.openVisit(request),
              child: Row(
                children: [
                  AppAvatar(
                    name: request.visitorName,
                    imageUrl: request.patient.avatarUrl,
                    size: 40,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          request.visitorName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          ),
                        ),
                        Text(
                          '${formatVisitTime(visit)} · ${visit.title.tr}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          AppIconButton(
            AppIcons.close,
            tooltip: 'Reject @name'.trParams({'name': request.visitorName}),
            size: 44,
            iconSize: 20,
            background: Colors.white,
            color: AppColors.danger,
            borderColor: AppColors.border,
            onTap: () => dashboard.rejectRequest(request),
          ),
          const SizedBox(width: 8),
          AppIconButton(
            AppIcons.check,
            tooltip: 'Accept @name'.trParams({'name': request.visitorName}),
            size: 44,
            iconSize: 20,
            background: AppColors.primary,
            color: Colors.white,
            onTap: () => dashboard.acceptRequest(request),
          ),
        ],
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions();

  @override
  Widget build(BuildContext context) {
    final dashboard = Get.find<DoctorDashboardController>();
    final actions = [
      (AppIcons.people, 'Add patient'.tr, dashboard.addPatient),
      (AppIcons.walk, 'Walk-in'.tr, dashboard.bookVisit),
      (AppIcons.receipt, 'New bill'.tr, dashboard.createBill),
      (AppIcons.upload, 'Post'.tr, dashboard.newPost),
      (AppIcons.check, 'Attendance'.tr, dashboard.openAttendance),
    ];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (icon, label, onTap) in actions)
          Expanded(
            child: AppTappable(
              onTap: () => onTap(),
              semanticLabel: label,
              child: Column(
                children: [
                  AppIconTile(icon, size: 52, radius: 16),
                  const SizedBox(height: 6),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      height: 1.25,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
