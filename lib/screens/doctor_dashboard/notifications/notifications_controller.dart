import 'package:get/get.dart';

import '../../../data/base_class/base_controller.dart';
import '../../../data/models/notification.dart' as notification_model;
import '../../../data/modules/notification_repository.dart';
import '/screens/doctor_dashboard/doctor_dashboard_controller.dart';

class DoctorNotificationsController extends BaseController {
  static const String contentId = 'doctor_notifications_content';

  final NotificationRepository _notificationRepository;

  DoctorNotificationsController(this._notificationRepository);

  // Notification data
  List<notification_model.Notification> _notifications = [];
  List<notification_model.Notification> get notifications => _notifications;

  bool _isFirstLoad = true;
  bool get isFirstLoad => _isFirstLoad;

  int get unreadCount => _notifications.where((n) => !n.isRead).length;

  @override
  void onInit() {
    super.onInit();
    loadNotifications();
  }

  Future<void> loadNotifications() async {
    try {
      await handleAsyncOperation(() async {
        _notifications = await _notificationRepository.getUserNotifications();
      }, showLoading: false);
    } catch (_) {
      // Already reported by handleAsyncOperation
    }
    _isFirstLoad = false;
    if (!isClosed) update([contentId]);
  }

  Future<void> refreshNotifications() async {
    await loadNotifications();
  }

  Future<void> _markAsRead(notification_model.Notification notification) async {
    try {
      await _notificationRepository.markNotificationAsRead(notification.id);
    } catch (_) {
      return; // Logged by the repository; it simply stays unread
    }
    final index = _notifications.indexWhere((n) => n.id == notification.id);
    if (index == -1 || isClosed) return;
    _notifications[index] = notification.copyWith(readAt: DateTime.now());
    update([contentId]);
  }

  Future<void> markAllAsRead() async {
    await handleAsyncOperation(() async {
      await _notificationRepository.markAllNotificationsAsRead();

      // Update local state
      _notifications = _notifications.map((n) {
        if (!n.isRead) {
          return n.copyWith(readAt: DateTime.now());
        }
        return n;
      }).toList();

      update([contentId]);
    });
  }

  /// Marks it as read and opens the visits it is about.
  void onNotificationTap(notification_model.Notification notification) {
    // ignore: discarded_futures
    if (!notification.isRead) _markAsRead(notification);
    if (notification.notificationType.startsWith('appointment_') &&
        Get.isRegistered<DoctorDashboardController>()) {
      Get.back();
      Get.find<DoctorDashboardController>().onBottomNavTap(
        DoctorDashboardController.appointmentsTabIndex,
      );
    }
  }

  @override
  void handleNetworkChange(bool isConnected) {
    handleNetworkChangeDefault(isConnected);
    if (isConnected) {
      loadNotifications();
    }
  }
}
