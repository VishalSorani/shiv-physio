import 'package:get/get.dart';

import '/data/base_class/base_controller.dart';
import '/data/models/user.dart';
import '/data/modules/auth_repository.dart';
import '/data/service/remote_config_service.dart';
import '/data/service/storage_service.dart';
import '/screens/login/login_screen.dart';
import '/screens/user_dashboard/chat/chat_list_screen.dart';
import '/screens/user_dashboard/content/content_controller.dart';
import '/screens/user_dashboard/home/home_controller.dart';
import '/screens/user_dashboard/profile_setup/profile_setup_binding.dart';
import '/screens/user_dashboard/profile_setup/profile_setup_screen.dart';
import '/screens/user_dashboard/user_dashboard_controller.dart';
import '/utils/external_url.dart';
import '/widgets/app_form.dart';
import '/widgets/app_snackbar.dart';

/// Profile tab: account, documents, messages, help and sign out.
class ProfileController extends BaseController {
  static const String contentId = 'profile_content';

  final StorageService _storageService;
  final AuthRepository _authRepository;
  final RemoteConfigService _remoteConfigService;

  ProfileController(
    this._storageService,
    this._authRepository,
    this._remoteConfigService,
  );

  User? get user => _storageService.getUser();

  @override
  void onInit() {
    super.onInit();
    trackScreenView('user_profile_screen');
  }

  HomeController get _home => Get.find<HomeController>();

  void refreshProfile() => update([contentId]);

  void onPersonalDetailsTap() => Get.to(
    () => const PersonalDetailsScreen(),
    binding: ProfileSetupBinding(),
  );

  void onDocumentsTap() => _home.onReportsTap();

  void onBillsTap() => _home.onBillsTap();

  void onNotificationsTap() => _home.onNotificationTap();

  void onClinicTap() => _home.onDoctorTap();

  void onMessagesTap() =>
      navigationService.navigateToRoute(UserChatListScreen.chatListScreen);

  void onSavedPostsTap() {
    Get.find<ContentController>().onFilterChanged(
      ContentController.savedFilter,
    );
    Get.find<UserDashboardController>().onBottomNavTap(
      UserDashboardController.feedTabIndex,
    );
  }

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
      message: 'You will need to sign in again to see your visits.'.tr,
      confirmLabel: 'Sign out'.tr,
    );
    if (!confirmed) return;
    trackAnalyticsEvent('logout_attempt', parameters: {'user_type': 'patient'});
    await handleAsyncOperation(() async {
      await _authRepository.signOut();
      navigationService.offAllToRoute(
        LoginScreen.loginScreen,
        requireNetwork: false,
      );
    });
  }

  /// Accounts hold medical records, so the clinic removes them on request.
  Future<void> onDeleteAccountTap() async {
    final confirmed = await showAppConfirm(
      Get.context!,
      title: 'Delete your account?'.tr,
      message:
          'The clinic keeps your health records, so it has to delete the '
                  'account for you. We will open a chat where you can ask for it.'
              .tr,
      confirmLabel: 'Open chat'.tr,
    );
    if (confirmed) await _home.onChatTap();
  }

  @override
  void handleNetworkChange(bool isConnected) =>
      handleNetworkChangeDefault(isConnected);
}
