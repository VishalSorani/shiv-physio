import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '/data/base_class/base_screen.dart';
import '/data/models/appointment.dart';
import '/data/models/content_item.dart';
import '/data/models/enums.dart';
import '/screens/user_dashboard/exercises/exercises_controller.dart';
import '/screens/user_dashboard/home/home_controller.dart';
import '/utils/formatters.dart';
import '/widgets/app_bottom_nav_bar.dart';
import '/widgets/app_exercise_thumb.dart';
import '/widgets/app_kit.dart';

class HomeScreen extends BaseScreenView<HomeController> {
  const HomeScreen({super.key});

  @override
  Widget buildView(BuildContext context) {
    return Column(
      children: [
        const _Header(),
        Expanded(
          child: RefreshIndicator(
            onRefresh: controller.refreshData,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.only(
                bottom: AppBottomNavBar.clearance(context),
              ),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: GetBuilder<HomeController>(
                    id: HomeController.appointmentId,
                    builder: (c) => Column(
                      children: [
                        if (c.nextAppointment != null) ...[
                          _NextVisitCard(
                            controller: c,
                            appointment: c.nextAppointment!,
                          ),
                          const SizedBox(height: 14),
                        ] else if (c.appointmentLoaded) ...[
                          const _NoVisitCard(),
                          const SizedBox(height: 14),
                        ],
                        IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                child: _ExercisesCard(onTap: c.onExercisesTap),
                              ),
                              const SizedBox(width: 12),
                              Expanded(child: _BookCard(controller: c)),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        _Shortcuts(controller: c),
                      ],
                    ),
                  ),
                ),
                const _ClinicPosts(),
                const _DoctorCard(),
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
    return SafeArea(
      bottom: false,
      child: Container(
        constraints: const BoxConstraints(minHeight: 84),
        padding: const EdgeInsets.fromLTRB(20, 8, 16, 8),
        child: Row(
          children: [
            Expanded(
              child: GetBuilder<HomeController>(
                id: HomeController.headerId,
                builder: (c) => AppTappable(
                  onTap: c.onProfileTap,
                  child: Row(
                    children: [
                      AppAvatar(
                        name: c.userName,
                        imageUrl: c.avatarUrl,
                        size: 48,
                        background: AppColors.peach,
                        foreground: AppColors.ink,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              c.firstName.isEmpty
                                  ? 'Welcome'.tr
                                  : 'Hi, @name'.trParams({'name': c.firstName}),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 24,
                                height: 1.2,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.48,
                                color: AppColors.ink,
                              ),
                            ),
                            Text(
                              'How are you feeling today?'.tr,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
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
            ),
            GetBuilder<HomeController>(
              id: HomeController.notificationBadgeId,
              builder: (c) => AppIconButton(
                AppIcons.bell,
                tooltip: c.hasUnreadNotifications
                    ? 'Notifications, unread'.tr
                    : 'Notifications'.tr,
                onTap: c.onNotificationTap,
                background: Colors.white,
                elevated: true,
                showDot: c.hasUnreadNotifications,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NextVisitCard extends StatelessWidget {
  final HomeController controller;
  final Appointment appointment;

  const _NextVisitCard({required this.controller, required this.appointment});

  @override
  Widget build(BuildContext context) {
    final start = appointment.localStart;
    final confirmed = appointment.status == AppointmentStatus.confirmed;
    final hasAddress =
        controller.doctor?.clinicAddress?.trim().isNotEmpty ?? false;
    return AppHeroCard(
      radius: 26,
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 66,
                constraints: const BoxConstraints(minHeight: 74),
                padding: const EdgeInsets.symmetric(vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.peach,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: DefaultTextStyle.merge(
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(DateFormat('EEE').format(start).toUpperCase()),
                      Text(
                        '${start.day}',
                        style: const TextStyle(fontSize: 28, height: 1.05),
                      ),
                      Text(DateFormat('MMM').format(start).toUpperCase()),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          'NEXT VISIT'.tr,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.onPrimaryMuted,
                          ),
                        ),
                        AppBadge(
                          confirmed ? 'Confirmed'.tr : 'Pending'.tr,
                          tone: confirmed ? AppTone.peach : AppTone.amber,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      formatTime(start),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '@title · @minutes min'.trParams({
                        'title': appointment.title.tr,
                        'minutes': '${appointment.minutes}',
                      }),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.onPrimarySoft,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: AppButton(
                  'Reschedule'.tr,
                  height: 44,
                  style: AppButtonStyle.onTeal,
                  onPressed: controller.onRescheduleTap,
                ),
              ),
              if (hasAddress) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: AppButton(
                    'Directions'.tr,
                    height: 44,
                    style: AppButtonStyle.white,
                    icon: AppIcons.pin,
                    onPressed: controller.onDirectionsTap,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _NoVisitCard extends StatelessWidget {
  const _NoVisitCard();

  @override
  Widget build(BuildContext context) {
    return AppHeroCard(
      radius: 26,
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'No visit booked'.tr,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Book your next session and keep your recovery going.'.tr,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.45,
                    color: AppColors.onPrimarySoft,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          const AppIconTile(
            AppIcons.calendar,
            size: 64,
            iconSize: 30,
            radius: 20,
            background: AppColors.primarySoft,
            color: AppColors.peach,
          ),
        ],
      ),
    );
  }
}

class _ExercisesCard extends StatelessWidget {
  final VoidCallback onTap;

  const _ExercisesCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GetBuilder<ExercisesController>(
      id: ExercisesController.summaryId,
      builder: (c) {
        final left = c.todayTotal - c.todayDone;
        final subtitle = c.todayTotal == 0
            ? 'None for today'.tr
            : left == 0
            ? 'All done today'.tr
            : '@left left for today'.trParams({'left': '$left'});
        return AppCard(
          radius: 24,
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              AppProgressRing(
                value: c.todayProgress,
                label: '${c.todayDone}/${c.todayTotal}',
              ),
              const SizedBox(height: 12),
              _CardLabel(title: 'Exercises'.tr, subtitle: subtitle),
            ],
          ),
        );
      },
    );
  }
}

class _BookCard extends StatelessWidget {
  final HomeController controller;

  const _BookCard({required this.controller});

  @override
  Widget build(BuildContext context) {
    return AppTappable(
      onTap: controller.onBookTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.peach,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const AppIconTile(
              AppIcons.plus,
              size: 60,
              iconSize: 28,
              radius: 20,
              background: AppColors.ink,
              color: AppColors.peach,
            ),
            const SizedBox(height: 12),
            _CardLabel(
              title: 'Book a visit'.tr,
              subtitle: controller.nextSlotLabel,
              subtitleColor: AppColors.onPeach,
            ),
          ],
        ),
      ),
    );
  }
}

class _CardLabel extends StatelessWidget {
  final String title;
  final String subtitle;
  final Color subtitleColor;

  const _CardLabel({
    required this.title,
    required this.subtitle,
    this.subtitleColor = AppColors.muted,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: AppColors.ink,
          ),
        ),
        Text(subtitle, style: TextStyle(fontSize: 12, color: subtitleColor)),
      ],
    );
  }
}

class _Shortcuts extends StatelessWidget {
  final HomeController controller;

  const _Shortcuts({required this.controller});

  @override
  Widget build(BuildContext context) {
    final items = [
      (AppIcons.clipboard, 'History'.tr, controller.onHistoryTap),
      (AppIcons.receipt, 'Bills'.tr, controller.onBillsTap),
      (AppIcons.document, 'Reports'.tr, controller.onReportsTap),
    ];
    return Row(
      children: [
        for (final (index, (icon, label, onTap)) in items.indexed) ...[
          if (index > 0) const SizedBox(width: 8),
          Expanded(
            child: AppCard(
              radius: 16,
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 14),
              onTap: onTap,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AppIcon(icon, size: 18, color: AppColors.primary),
                  const SizedBox(width: 8),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        label,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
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

class _ClinicPosts extends StatelessWidget {
  const _ClinicPosts();

  @override
  Widget build(BuildContext context) {
    return GetBuilder<HomeController>(
      id: HomeController.highlightsId,
      builder: (c) {
        if (c.contentItems.isEmpty) return const SizedBox.shrink();
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 6),
              child: AppSectionTitle(
                'From the clinic'.tr,
                trailing: AppTextLink(
                  'See all'.tr,
                  onTap: c.onSeeAllHighlightsTap,
                ),
              ),
            ),
            SizedBox(
              height: 170,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: c.contentItems.length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (context, index) => _PostCard(
                  item: c.contentItems[index],
                  background: index.isEven
                      ? AppColors.primarySoft
                      : AppColors.primaryLight,
                  onTap: () => c.onHighlightTap(c.contentItems[index]),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _PostCard extends StatelessWidget {
  final ContentItem item;
  final Color background;
  final VoidCallback onTap;

  const _PostCard({
    required this.item,
    required this.background,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppTappable(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: SizedBox(
          width: 116,
          child: Stack(
            fit: StackFit.expand,
            children: [
              AppContentCover(item: item, background: background),
              if (AppContentCover.imageUrlOf(item) != null ||
                  item.type == ContentType.video)
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.center,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x00000000), Color(0xB3000000)],
                    ),
                  ),
                ),
              if (item.type == ContentType.video)
                Positioned(
                  top: 10,
                  left: 10,
                  child: Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.9),
                      shape: BoxShape.circle,
                    ),
                    child: const AppIcon(AppIcons.play, size: 14, filled: true),
                  ),
                ),
              Positioned(
                left: 10,
                right: 10,
                bottom: 10,
                child: Text(
                  item.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.3,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DoctorCard extends StatelessWidget {
  const _DoctorCard();

  @override
  Widget build(BuildContext context) {
    return GetBuilder<HomeController>(
      id: HomeController.doctorId,
      builder: (c) {
        if (c.doctor == null) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
          child: AppCard(
            padding: const EdgeInsets.all(12),
            onTap: c.onDoctorTap,
            child: Row(
              children: [
                AppAvatar(
                  name: c.doctor?.fullName ?? '',
                  imageUrl: c.doctor?.avatarUrl,
                  size: 56,
                  radius: 18,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _CardLabel(
                    title: c.doctorName,
                    subtitle: c.doctorSummary.isEmpty
                        ? 'Doctor and clinic details'.tr
                        : c.doctorSummary,
                  ),
                ),
                const SizedBox(width: 8),
                const AppIconTile(
                  AppIcons.chevronRight,
                  size: 36,
                  iconSize: 18,
                  radius: 18,
                  background: AppColors.canvas,
                  color: AppColors.ink,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
