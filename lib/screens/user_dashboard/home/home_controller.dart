import 'package:get/get.dart';

import '/data/base_class/base_controller.dart';
import '/data/models/appointment.dart';
import '/data/models/available_slot.dart';
import '/data/models/content_item.dart';
import '/data/models/user.dart';
import '/data/modules/appointments_repository.dart';
import '/data/modules/chat_repository.dart';
import '/data/modules/content_repository.dart';
import '/data/modules/notification_repository.dart';
import '/data/service/storage_service.dart';
import '/screens/user_dashboard/bills/my_bills_binding.dart';
import '/screens/user_dashboard/bills/my_bills_screen.dart';
import '/screens/user_dashboard/chat/chat_conversation_screen.dart';
import '/screens/user_dashboard/clinic/clinic_screen.dart';
import '/screens/user_dashboard/content/content_controller.dart';
import '/screens/user_dashboard/exercises/exercises_controller.dart';
import '/screens/user_dashboard/history/treatment_history_binding.dart';
import '/screens/user_dashboard/history/treatment_history_screen.dart';
import '/screens/user_dashboard/notifications/notifications_binding.dart';
import '/screens/user_dashboard/notifications/notifications_screen.dart';
import '/screens/user_dashboard/user_dashboard_controller.dart';
import '/utils/contact_actions.dart';
import '/utils/formatters.dart';

class HomeController extends BaseController {
  static const String headerId = 'home_header';
  static const String appointmentId = 'home_appointment';
  static const String highlightsId = 'home_highlights';
  static const String doctorId = 'home_doctor';
  static const String notificationBadgeId = 'notification_badge';

  final StorageService _storageService;
  final AppointmentsRepository _appointmentsRepository;
  final ContentRepository _contentRepository;
  final NotificationRepository _notificationRepository;
  final ChatRepository _chatRepository;

  HomeController(
    this._storageService,
    this._appointmentsRepository,
    this._contentRepository,
    this._notificationRepository,
    this._chatRepository,
  );

  // User info
  String get userName => _storageService.getUser()?.fullName?.trim() ?? '';
  String get firstName => userName.split(' ').first;
  String? get avatarUrl => _storageService.getUser()?.avatarUrl;

  /// Next visit that is confirmed or waiting for the doctor.
  Appointment? _nextAppointment;
  Appointment? get nextAppointment => _nextAppointment;

  bool _appointmentLoaded = false;
  bool get appointmentLoaded => _appointmentLoaded;

  /// Earliest slot a patient can book right now.
  AvailableSlot? _nextSlot;
  String get nextSlotLabel {
    final slot = _nextSlot;
    if (slot == null) return 'Pick a day and time'.tr;
    return 'Next free: @day, @time'.trParams({
      'day': formatRelativeDay(slot.slotStartAt),
      'time': formatTime(slot.slotStartAt),
    });
  }

  User? _doctor;
  User? get doctor => _doctor;
  String get doctorName => formatDoctorName(_doctor?.fullName);

  /// "BPT, MPT · 12 yrs · Shiv Physiotherapy Clinic"
  String get doctorSummary => [
    _doctor?.qualifications ?? _doctor?.title,
    if (_doctor?.yearsOfExperience != null)
      '@years yrs'.trParams({'years': '${_doctor!.yearsOfExperience}'}),
    _doctor?.clinicName,
  ].whereType<String>().where((s) => s.trim().isNotEmpty).join(' · ');

  List<ContentItem> _contentItems = [];
  List<ContentItem> get contentItems => _contentItems;

  int _unreadNotificationCount = 0;
  bool get hasUnreadNotifications => _unreadNotificationCount > 0;

  @override
  void onInit() {
    super.onInit();
    trackScreenView('user_home_screen');
    loadData();
    loadUnreadNotificationCount();
  }

  Future<void> loadData() => Future.wait([
    _load(appointmentId, () async {
      try {
        _nextAppointment = await _appointmentsRepository.getNextAppointment();
      } finally {
        _appointmentLoaded = true;
      }
    }),
    _load(appointmentId, () async {
      final slots = await _appointmentsRepository.getAvailableSlots();
      _nextSlot = slots.isEmpty ? null : slots.first;
    }),
    _load(doctorId, () async {
      final info = await _appointmentsRepository.getDoctorInfo();
      _doctor = info == null ? null : User.fromJson(info);
    }),
    _load(highlightsId, () async {
      final items = await _contentRepository.getContentItemsForPatients();
      _contentItems = items.take(6).toList();
    }),
  ]);

  /// Load one section. A failing section keeps its old content so the rest of
  /// the home screen still works; repositories log the error.
  Future<void> _load(String id, Future<void> Function() load) async {
    try {
      await load();
    } catch (_) {
      // Logged by the repository
    } finally {
      update([id]);
    }
  }

  /// Pull to refresh
  Future<void> refreshData() => Future.wait([
    loadData(),
    loadUnreadNotificationCount(),
    if (Get.isRegistered<ExercisesController>())
      Get.find<ExercisesController>().load(),
  ]);

  Future<void> loadUnreadNotificationCount() async {
    try {
      _unreadNotificationCount = await _notificationRepository
          .getUnreadNotificationCount();
      update([notificationBadgeId]);
    } catch (_) {
      // Logged by the repository
    }
  }

  /// Name or photo changed on the profile screen.
  void onProfileUpdated() => update([headerId]);

  UserDashboardController get _dashboard => Get.find<UserDashboardController>();

  void onNotificationTap() {
    Get.to(
      () => const NotificationsScreen(),
      binding: NotificationsBinding(),
    )?.then((_) => loadUnreadNotificationCount());
  }

  void onProfileTap() =>
      _dashboard.onBottomNavTap(UserDashboardController.profileTabIndex);

  void onExercisesTap() =>
      _dashboard.onBottomNavTap(UserDashboardController.exercisesTabIndex);

  void onBookTap() => _dashboard.openBooking(Get.context!);

  void onRescheduleTap() =>
      _dashboard.openBooking(Get.context!, reschedule: _nextAppointment);

  void onDirectionsTap() => openMap(_doctor!.clinicAddress!);

  void onBillsTap() =>
      Get.to(() => const MyBillsScreen(), binding: MyBillsBinding());

  void onHistoryTap() => Get.to(
    () => const TreatmentHistoryScreen(),
    binding: TreatmentHistoryBinding(),
  );

  void onReportsTap() => Get.to(
    () => const PatientDocumentsScreen(),
    binding: TreatmentHistoryBinding(),
  );

  void onDoctorTap() =>
      Get.to(() => const ClinicScreen(), binding: ClinicBinding());

  void onSeeAllHighlightsTap() {
    Get.find<ContentController>().onFilterChanged(0);
    _dashboard.onBottomNavTap(UserDashboardController.feedTabIndex);
  }

  void onHighlightTap(ContentItem item) {
    Get.find<ContentController>().openPost(item);
    _dashboard.onBottomNavTap(UserDashboardController.feedTabIndex);
  }

  /// Open the one-to-one chat with the doctor.
  Future<void> onChatTap() async {
    await handleAsyncOperation(() async {
      final conversation = await _chatRepository
          .getOrCreateDoctorConversation();
      final details = await _chatRepository.getConversation(conversation.id);
      navigationService.navigateToRoute(
        UserChatConversationScreen.chatConversationScreen,
        arguments: {'conversationId': conversation.id, 'conversation': details},
      );
      trackAnalyticsEvent(
        'chat_started_from_home',
        parameters: {'conversation_id': conversation.id},
      );
    });
  }

  @override
  void handleNetworkChange(bool isConnected) {
    handleNetworkChangeDefault(isConnected);
    if (isConnected) loadData();
  }
}
