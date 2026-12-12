import 'package:get/get.dart';
import '/data/models/appointment.dart';
import '/screens/user_dashboard/book_appointment/book_appointment_screen.dart';
import '/widgets/app_icon.dart';
import 'package:flutter/material.dart';

import '../../data/base_class/base_controller.dart';
import '../../data/service/location_service.dart';
import '../../data/service/remote_config_service.dart';
import '../../widgets/app_bottom_nav_bar.dart';
import '../../widgets/service_unavailable_dialog.dart';

class UserDashboardController extends BaseController {
  static const String contentId = 'user_dashboard_content';
  static const String bottomNavId = 'bottom_nav';

  int _currentTabIndex = 0;
  int get currentTabIndex => _currentTabIndex;

  // City availability
  bool? _isCityAvailable;
  bool? get isCityAvailable => _isCityAvailable;
  String? _userCity;
  String? get userCity => _userCity;

  // Tab indices
  static const int homeTabIndex = 0;
  static const int appointmentsTabIndex = 1;
  static const int feedTabIndex = 2;
  static const int exercisesTabIndex = 3;
  static const int profileTabIndex = 4;

  // Bottom nav items
  static List<BottomNavItem> get bottomNavItems => [
    BottomNavItem(icon: AppIcons.home, label: 'Home'.tr, index: homeTabIndex),
    BottomNavItem(
      icon: AppIcons.calendar,
      label: 'Bookings'.tr,
      index: appointmentsTabIndex,
    ),
    BottomNavItem(icon: AppIcons.feed, label: 'Feed'.tr, index: feedTabIndex),
    BottomNavItem(
      icon: AppIcons.pulse,
      label: 'Exercises'.tr,
      index: exercisesTabIndex,
    ),
    BottomNavItem(
      icon: AppIcons.person,
      label: 'Profile'.tr,
      index: profileTabIndex,
    ),
  ];

  @override
  void onInit() {
    super.onInit();
    // Track screen view
    trackScreenView('user_dashboard_screen');
    // Check city availability on dashboard load
    _checkCityAvailability();
  }

  /// Check if user's city is in allowed cities list
  Future<void> _checkCityAvailability() async {
    try {
      // Get user's city from IP API
      final city = await LocationService.instance.getCity();
      _userCity = city;

      if (city == null || city.isEmpty) {
        // If city cannot be determined, allow access (graceful degradation)
        _isCityAvailable = true;
        return;
      }

      // Check if city is in allowed cities from Remote Config
      if (RemoteConfigService.isInitialized) {
        final remoteConfigService = RemoteConfigService.instance;
        _isCityAvailable = remoteConfigService.isCityAllowed(city);

        // Track analytics event
        trackAnalyticsEvent(
          'city_availability_checked',
          parameters: {
            'city': city,
            'is_available': (_isCityAvailable ?? false).toString(),
          },
        );
      } else {
        // If Remote Config not initialized, allow access
        _isCityAvailable = true;
      }
    } catch (e) {
      debugPrint('Error checking city availability: $e');
      // On error, allow access (graceful degradation)
      _isCityAvailable = true;
    }
  }

  /// Check if booking is allowed and show dialog if not
  bool canBookAppointment(BuildContext context) {
    if (_isCityAvailable == false) {
      // Show service unavailable dialog
      ServiceUnavailableDialog.show(context);

      // Track analytics event
      trackAnalyticsEvent(
        'booking_blocked_city_unavailable',
        parameters: {'city': _userCity ?? 'unknown'},
      );

      return false;
    }
    return true;
  }

  void onBottomNavTap(int index) {
    if (_currentTabIndex == index) return;

    _currentTabIndex = index;
    update([bottomNavId, contentId]);
  }

  /// Open the booking flow, unless the clinic does not serve the user's city.
  /// Pass [reschedule] to move an existing visit to a new time.
  void openBooking(BuildContext context, {Appointment? reschedule}) {
    if (!canBookAppointment(context)) return;
    navigationService.navigateToRoute(
      BookAppointmentScreen.bookAppointmentScreen,
      arguments: reschedule,
    );
  }

  @override
  void handleNetworkChange(bool isConnected) {
    // ignore: discarded_futures
    handleNetworkChangeDefault(isConnected);
  }
}
