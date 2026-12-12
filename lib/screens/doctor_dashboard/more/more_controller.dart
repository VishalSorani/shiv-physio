import 'package:get/get.dart';

import '/data/base_class/base_controller.dart';
import '/data/models/user.dart';
import '/data/modules/auth_repository.dart';
import '/data/service/remote_config_service.dart';
import '/data/service/storage_service.dart';
import '/screens/doctor_dashboard/chat/chat_list_screen.dart';
import '/screens/doctor_dashboard/doctor_dashboard_controller.dart';
import '/screens/doctor_dashboard/home/home_controller.dart';
import '/screens/doctor_dashboard/profile/profile_binding.dart';
import '/screens/doctor_dashboard/profile/profile_screen.dart';
import '/screens/login/login_screen.dart';
import '/utils/external_url.dart';
import '/widgets/app_kit.dart';
import '/widgets/app_snackbar.dart';

/// Settings menu of the doctor app.
class DoctorMoreController extends BaseController {
  static const String contentId = 'doctor_more_content';

  final StorageService _storageService;
  final AuthRepository _authRepository;
  final RemoteConfigService _remoteConfigService;

  DoctorMoreController(
    this._storageService,
    this._authRepository,
    this._remoteConfigService,
  );

  User? get doctor => _storageService.getUser();

  @override
  void onInit() {
    super.onInit();
    trackScreenView('doctor_more_screen');
  }

  Future<void> onClinicProfileTap() async {
    await Get.to(
      () => const ClinicProfileScreen(),
      binding: DoctorProfileBinding(),
    );
    update([contentId]);
  }

  Future<void> onDoctorProfileTap() async {
    await Get.to(
      () => const DoctorProfileScreen(),
      binding: DoctorProfileBinding(),
    );
    update([contentId]);
  }

  void onAvailabilityTap() =>
      Get.find<DoctorDashboardController>().openAvailability();

  void onMessagesTap() =>
      navigationService.navigateToRoute(DoctorChatListScreen.chatListScreen);

  void onAttendanceTap() =>
      Get.find<DoctorDashboardController>().openAttendance();

  void onNotificationsTap() =>
      Get.find<DoctorHomeController>().onNotificationTap();

  Future<void> onPrivacyTap() async {
    final url = _remoteConfigService.getPrivacyPolicyUrl().trim();
    final opened = url.isNotEmpty && await launchExternalHttpUrl(url);
    if (!opened) {
      AppSnackBar.error(
        title: 'Error'.tr,
        message: 'Could not open the privacy policy.'.tr,
      );
    }
  }

  Future<void> onSignOutTap() async {
    final confirmed = await showAppConfirm(
      Get.context!,
      title: 'Sign out?'.tr,
      message: 'You will need to sign in again to see your clinic.'.tr,
      confirmLabel: 'Sign out'.tr,
    );
    if (!confirmed) return;
    trackAnalyticsEvent('logout_attempt', parameters: {'user_type': 'doctor'});
    await handleAsyncOperation(() async {
      await _authRepository.signOut();
      navigationService.offAllToRoute(
        LoginScreen.loginScreen,
        requireNetwork: false,
      );
    });
  }

  @override
  void handleNetworkChange(bool isConnected) =>
      handleNetworkChangeDefault(isConnected);
}
