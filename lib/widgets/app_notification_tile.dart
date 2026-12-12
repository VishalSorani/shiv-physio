import 'package:get/get.dart';
import 'package:flutter/material.dart';

import '/core/localization/notification_text.dart';
import '/data/models/notification.dart' as model;
import '/utils/chat_display.dart';
import '/widgets/app_kit.dart';

/// One notification; unread ones have a dot and a white card.
class AppNotificationTile extends StatelessWidget {
  final model.Notification notification;
  final VoidCallback onTap;

  const AppNotificationTile({
    super.key,
    required this.notification,
    required this.onTap,
  });

  AppIcons get _icon => switch (notification.notificationType) {
    'appointment_booked' => AppIcons.calendar,
    'appointment_approved' => AppIcons.check,
    'appointment_cancelled' || 'appointment_rejected' => AppIcons.close,
    _ => AppIcons.bell,
  };

  @override
  Widget build(BuildContext context) {
    final isRead = notification.isRead;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppIconTile(_icon),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  NotificationText.shown(notification.title),
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: isRead ? FontWeight.w600 : FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  NotificationText.shown(notification.message),
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: AppColors.muted,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  formatChatTime(notification.sentAt),
                  style: const TextStyle(fontSize: 12, color: AppColors.muted),
                ),
              ],
            ),
          ),
          if (!isRead)
            Semantics(
              label: 'Unread'.tr,
              child: Container(
                width: 9,
                height: 9,
                margin: const EdgeInsets.only(left: 8, top: 5),
                decoration: const BoxDecoration(
                  color: AppColors.peach,
                  shape: BoxShape.circle,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
