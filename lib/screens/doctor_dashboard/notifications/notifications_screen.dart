import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '/data/base_class/base_screen.dart';
import '/screens/doctor_dashboard/notifications/notifications_controller.dart';
import '/widgets/app_kit.dart';
import '/widgets/app_notification_tile.dart';

class DoctorNotificationsScreen
    extends BaseScreenView<DoctorNotificationsController> {
  const DoctorNotificationsScreen({super.key});

  static const String notificationsScreen = '/doctor-notifications';

  @override
  Widget buildView(BuildContext context) {
    return Scaffold(
      body: GetBuilder<DoctorNotificationsController>(
        id: DoctorNotificationsController.contentId,
        builder: (c) => Column(
          children: [
            AppPageHeader(
              title: 'Notifications'.tr,
              actions: [
                if (c.unreadCount > 0)
                  AppTextLink('Mark all read'.tr, onTap: c.markAllAsRead),
                const SizedBox(width: 8),
              ],
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: c.refreshNotifications,
                child: ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                  itemCount: c.notifications.isEmpty
                      ? 1
                      : c.notifications.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, index) {
                    if (c.notifications.isEmpty) {
                      return c.isFirstLoad
                          ? const AppLoading()
                          : AppEmptyState(
                              icon: AppIcons.bell,
                              title: 'Nothing new'.tr,
                              message:
                                  'New bookings and cancellations show up here.'
                                      .tr,
                            );
                    }
                    final notification = c.notifications[index];
                    return AppNotificationTile(
                      notification: notification,
                      onTap: () => c.onNotificationTap(notification),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
