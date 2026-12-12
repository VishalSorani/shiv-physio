import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:get/get.dart';
import 'package:shiv_physio_app/core/localization/app_language.dart';
import 'package:shiv_physio_app/core/di/injection.dart'
    as dependenciesInjection;
import 'package:shiv_physio_app/core/constants/supabase_config.dart';
import 'package:shiv_physio_app/data/service/firebase_service.dart';
import 'package:shiv_physio_app/data/service/push_notification_service.dart';
import 'package:shiv_physio_app/data/service/storage_service.dart';
import 'package:shiv_physio_app/data/service/remote_config_service.dart';
import 'package:shiv_physio_app/routes/route_imports.dart';
import 'package:shiv_physio_app/screens/user_dashboard/home/home_controller.dart';
import 'package:shiv_physio_app/screens/user_dashboard/appointments/appointments_controller.dart';
import 'package:shiv_physio_app/screens/doctor_dashboard/home/home_controller.dart'
    as doctor_home;
import 'package:shiv_physio_app/screens/doctor_dashboard/appointments/appointments_controller.dart'
    as doctor_appointments;
import 'package:shiv_physio_app/screens/doctor_dashboard/doctor_dashboard_controller.dart';
import 'package:shiv_physio_app/screens/doctor_dashboard/notifications/notifications_binding.dart';
import 'package:shiv_physio_app/screens/doctor_dashboard/notifications/notifications_screen.dart';
import 'package:shiv_physio_app/screens/force_update/force_update_screen.dart';
import 'package:shiv_physio_app/screens/login/login_screen.dart';
import 'package:shiv_physio_app/screens/splash/splash_screen.dart';
import 'package:shiv_physio_app/screens/user_dashboard/bills/my_bills_binding.dart';
import 'package:shiv_physio_app/screens/user_dashboard/bills/my_bills_screen.dart';
import 'package:shiv_physio_app/screens/user_dashboard/notifications/notifications_binding.dart';
import 'package:shiv_physio_app/screens/user_dashboard/notifications/notifications_screen.dart';
import 'package:shiv_physio_app/screens/user_dashboard/profile_setup/profile_setup_screen.dart';
import 'package:shiv_physio_app/theme/app_theme.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Push received while the app is open - refresh the visible screens
void _handleForegroundNotification(RemoteMessage message) {
  try {
    // Refresh user home screen if controller exists
    try {
      final homeController = Get.find<HomeController>();
      homeController.loadData();
      homeController.loadUnreadNotificationCount(); // Refresh unread count
    } catch (e) {
      // Controller not found, ignore
    }

    // Refresh user appointments screen if controller exists
    try {
      final appointmentsController = Get.find<AppointmentsController>();
      appointmentsController.refreshAppointments();
    } catch (e) {
      // Controller not found, ignore
    }

    // Refresh doctor home screen if controller exists
    try {
      final doctorHomeController = Get.find<doctor_home.DoctorHomeController>();
      doctorHomeController.refreshHomeData();
    } catch (e) {
      // Controller not found, ignore
    }

    // Refresh doctor appointments screen if controller exists
    try {
      final doctorAppointmentsController =
          Get.find<doctor_appointments.DoctorAppointmentsController>();
      doctorAppointmentsController.refreshAppointmentRequests();
    } catch (e) {
      // Controller not found, ignore
    }
  } catch (e) {
    debugPrint('Error handling foreground notification: $e');
  }
}

/// User tapped a push notification (app open, in background or closed).
Future<void> _handleNotificationTap(Map<String, dynamic> data) async {
  try {
    // When the tap launched the app, wait for splash/login to finish.
    const notReady = {
      '',
      '/',
      SplashScreen.splashScreen,
      LoginScreen.loginScreen,
      ForceUpdateScreen.forceUpdateScreen,
      ProfileSetupScreen.profileSetupScreen,
    };
    for (var i = 0; i < 40 && notReady.contains(Get.currentRoute); i++) {
      await Future.delayed(const Duration(milliseconds: 500));
    }
    if (notReady.contains(Get.currentRoute)) return;

    final user = Get.find<StorageService>().getUser();
    if (user == null) return;
    final type = data['type']?.toString() ?? '';

    if (user.isDoctor) {
      if (type == 'appointment_booked' || type == 'appointment_cancelled') {
        // Open the Appointments tab with the requests
        if (Get.isRegistered<DoctorDashboardController>()) {
          // Back to the dashboard (root) before switching tabs
          Get.until((route) => route.isFirst);
          Get.find<DoctorDashboardController>().onBottomNavTap(
            DoctorDashboardController.appointmentsTabIndex,
          );
          return;
        }
      }
      Get.to(
        () => const DoctorNotificationsScreen(),
        binding: DoctorNotificationsBinding(),
      );
    } else if (type == 'bill_created') {
      Get.to(() => const MyBillsScreen(), binding: MyBillsBinding());
    } else {
      Get.to(
        () => const NotificationsScreen(),
        binding: NotificationsBinding(),
      );
    }
  } catch (e) {
    debugPrint('Error handling notification tap: $e');
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await FirebaseAppService.initialize();

  // Push messages received while the app is in the background or closed
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

  // Initialize Remote Config for force update checking
  try {
    await RemoteConfigService.instance.initialize();
  } catch (e) {
    debugPrint('Remote Config initialization failed: $e');
    // Continue without Remote Config - app should still work
  }

  // Supabase must be initialized before repositories/controllers use it.
  if (SupabaseConfig.url.isEmpty || SupabaseConfig.anonKey.isEmpty) {
    throw Exception(
      'Supabase is not configured. Please set SupabaseConfig.url and SupabaseConfig.anonKey.',
    );
  }
  await Supabase.initialize(
    url: SupabaseConfig.url,
    anonKey: SupabaseConfig.anonKey,
  );

  await dependenciesInjection.init();

  // Push notifications (Firebase Cloud Messaging, Android only for now)
  try {
    await PushNotificationService.instance.initialize(
      onForegroundMessage: _handleForegroundNotification,
      onNotificationTap: (data) {
        // ignore: discarded_futures
        _handleNotificationTap(data);
      },
    );
  } catch (e) {
    // Push setup failure shouldn't break the app
    debugPrint('Push notification initialization failed: $e');
  }

  final language = await AppLanguage.load(Get.find<StorageService>());
  runApp(MyApp(language: language));
}

class MyApp extends StatelessWidget {
  final AppLanguage language;

  const MyApp({super.key, required this.language});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      debugShowCheckedModeBanner: false,
      initialRoute: AppPages.initialRoute,
      getPages: AppPages.routes,
      // The design is light only
      themeMode: ThemeMode.light,
      theme: AppTheme.light,
      translations: AppTranslations(),
      locale: language.locale,
      supportedLocales: [for (final l in AppLanguage.values) l.locale],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
    );
  }
}
