import 'package:get/get.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../../data/base_class/base_controller.dart';
import '../../data/modules/auth_repository.dart';
import '../../data/service/remote_config_service.dart';
import '../../data/service/storage_service.dart';
import '../../utils/external_url.dart';
import '../../widgets/app_snackbar.dart';
import '../doctor_dashboard/doctor_dashboard_screen.dart';
import '../user_dashboard/user_dashboard_screen.dart';
import '../user_dashboard/profile_setup/profile_setup_screen.dart';

class LoginController extends BaseController {
  // GetBuilder IDs
  static const String buttonId = 'login_google_button';

  final AuthRepository _authRepository;
  final StorageService _storageService;
  final RemoteConfigService _remoteConfigService;

  LoginController(
    this._authRepository,
    this._storageService,
    this._remoteConfigService,
  );

  bool _isSigningIn = false;
  bool get isSigningIn => _isSigningIn;

  @override
  void onInit() {
    super.onInit();
    // Track screen view
    trackScreenView('login_screen');
  }

  Future<void> onGoogleSignIn() async {
    if (_isSigningIn) return;
    await _safeHaptic(() => HapticFeedback.selectionClick());

    // Track login attempt
    trackAnalyticsEvent('login_attempt', parameters: {'method': 'google'});

    _isSigningIn = true;
    update([buttonId]);

    try {
      final bool? isDoctor = await handleAsyncOperationWithOnlyErrorHandling(
        () async {
          return await _authRepository.signInWithGoogle();
        },
        showMaintenanceDialog: false,
      );

      if (isDoctor == null) {
        return;
      }

      await _safeHaptic(() => HapticFeedback.lightImpact());

      // Get user from storage and set analytics
      final user = _storageService.getUser();
      if (user != null) {
        await setUserAnalytics(
          userId: user.id,
          userType: isDoctor ? 'doctor' : 'patient',
          email: user.email,
          hasPhone: user.phone != null && user.phone!.isNotEmpty,
        );
      } else {
        // Fallback: set basic analytics if user not found
        await setAnalyticsUserProperties({
          'user_type': isDoctor ? 'doctor' : 'patient',
        });
        await setCrashlyticsCustomKey(
          'user_type',
          isDoctor ? 'doctor' : 'patient',
        );
      }

      // Track successful login
      trackAnalyticsEvent(
        'login_success',
        parameters: {
          'method': 'google',
          'user_type': isDoctor ? 'doctor' : 'patient',
        },
      );

      // Check if user is a doctor or patient
      if (isDoctor) {
        navigationService.offAllToRoute(
          DoctorDashboardScreen.doctorDashboardScreen,
          requireNetwork: false,
        );
      } else {
        // For patients, check if profile is complete
        final isProfileComplete = await _authRepository.isUserProfileComplete();
        if (isProfileComplete) {
          navigationService.offAllToRoute(
            UserDashboardScreen.userDashboardScreen,
            requireNetwork: false,
          );
        } else {
          // Navigate to profile setup if profile is incomplete
          navigationService.offAllToRoute(
            ProfileSetupScreen.profileSetupScreen,
            requireNetwork: false,
          );
        }
      }
    } catch (e) {
      // Track login failure
      trackAnalyticsEvent(
        'login_failure',
        parameters: {'method': 'google', 'error': e.toString()},
      );
      rethrow;
    } finally {
      _isSigningIn = false;
      update([buttonId]);
    }
  }

  Future<void> onTermsTap() async {
    await _safeHaptic(() => HapticFeedback.selectionClick());
    try {
      final termsUrl = _remoteConfigService.getTermsOfServiceUrl().trim();

      if (termsUrl.isEmpty) {
        AppSnackBar.error(
          title: 'Error'.tr,
          message: 'Terms of Service URL is not configured'.tr,
        );
        return;
      }

      final opened = await launchExternalHttpUrl(termsUrl);
      if (!opened) {
        AppSnackBar.error(
          title: 'Error'.tr,
          message: 'Could not open Terms of Service URL'.tr,
        );
        return;
      }

      trackAnalyticsEvent(
        'terms_of_service_opened',
        parameters: {'source': 'login_screen'},
      );
    } catch (e) {
      debugPrint('Error opening Terms of Service: $e');
      AppSnackBar.error(
        title: 'Error'.tr,
        message: 'Failed to open Terms of Service'.tr,
      );
    }
  }

  Future<void> onPrivacyTap() async {
    await _safeHaptic(() => HapticFeedback.selectionClick());
    try {
      final privacyUrl = _remoteConfigService.getPrivacyPolicyUrl().trim();

      if (privacyUrl.isEmpty) {
        AppSnackBar.error(
          title: 'Error'.tr,
          message: 'Privacy Policy URL is not configured'.tr,
        );
        return;
      }

      final opened = await launchExternalHttpUrl(privacyUrl);
      if (!opened) {
        AppSnackBar.error(
          title: 'Error'.tr,
          message: 'Could not open Privacy Policy URL'.tr,
        );
        return;
      }

      trackAnalyticsEvent(
        'privacy_policy_opened',
        parameters: {'source': 'login_screen'},
      );
    } catch (e) {
      debugPrint('Error opening Privacy Policy: $e');
      AppSnackBar.error(
        title: 'Error'.tr,
        message: 'Failed to open Privacy Policy'.tr,
      );
    }
  }

  Future<void> _safeHaptic(Future<void> Function() action) async {
    try {
      await action();
    } catch (_) {}
  }

  @override
  void handleNetworkChange(bool isConnected) {
    // Login should be usable offline, but sign-in needs network.
    // ignore: discarded_futures
    handleNetworkChangeDefault(isConnected);
  }
}
