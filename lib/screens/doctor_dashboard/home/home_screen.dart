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
                const _Stats(),
                gap,
                GetBuilder<DoctorHomeController>(
                  id: DoctorHomeController.visitsId,
                  builder: (c) => Column(
                    children: [
                      AppCard(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                        child: Column(
                          children: [
                            AppSectionTitle(
                              'This week'.tr,
                              trailing: Text(
                                c.weekCount == 1
                                    ? '1 visit'.tr
                                    : '@weekCount visits'.trParams({
                                        'weekCount': '${c.weekCount}',
                                      }),
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.muted,
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            AppBarChart(
                              labels: [
                                'Mon'.tr,
                                'Tue'.tr,
                                'Wed'.tr,
                                'Thu'.tr,
                                'Fri'.tr,
                                'Sat'.tr,
                                'Sun'.tr,
                              ],
                              values: c.visitsPerDay,
                              highlighted: DateTime.now().weekday - 1,
                            ),
                          ],
                        ),
                      ),
                      if (c.nextVisit != null) ...[
                        gap,
                        _NextVisitCard(controller: c, request: c.nextVisit!),
                      ],
                    ],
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

class _Stats extends StatelessWidget {
  const _Stats();

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: GetBuilder<DoctorHomeController>(
              id: DoctorHomeController.visitsId,
              builder: (c) => _StatCard(
                icon: AppIcons.calendar,
                label: 'Today'.tr,
                value: c.visitsLoaded ? '${c.todayCount}' : '–',
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: GetBuilder<DoctorHomeController>(
              id: DoctorHomeController.visitsId,
              builder: (c) => _StatCard(
                icon: AppIcons.check,
                color: AppColors.success,
                label: 'Done'.tr,
                value: c.visitsLoaded ? '${c.doneCount}' : '–',
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: GetBuilder<DoctorHomeController>(
              id: DoctorHomeController.billedId,
              builder: (c) => _StatCard(
                icon: AppIcons.rupee,
                color: AppColors.orange,
                label: 'Billed'.tr,
                value: c.billedToday == null
                    ? '–'
                    : formatRupees(c.billedToday!),
              ),
            ),
          ),
        ],
      ),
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
