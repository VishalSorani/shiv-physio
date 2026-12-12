import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shiv_physio_app/data/models/enums.dart';
import 'package:shiv_physio_app/data/modules/appointments_repository.dart';
import 'package:shiv_physio_app/data/modules/auth_repository.dart';
import 'package:shiv_physio_app/data/modules/bills_repository.dart';
import 'package:shiv_physio_app/data/modules/exercise_repository.dart';
import 'package:shiv_physio_app/data/modules/profile_repository.dart';
import 'package:shiv_physio_app/data/service/remote_config_service.dart';
import 'package:shiv_physio_app/data/service/storage_service.dart';
import 'package:shiv_physio_app/screens/bills/bill_viewer_screen.dart';
import 'package:shiv_physio_app/screens/login/login_controller.dart';
import 'package:shiv_physio_app/screens/login/login_screen.dart';
import 'package:shiv_physio_app/screens/user_dashboard/appointment_confirmation/appointment_confirmation_controller.dart';
import 'package:shiv_physio_app/screens/user_dashboard/appointment_confirmation/appointment_confirmation_screen.dart';
import 'package:shiv_physio_app/screens/user_dashboard/appointments/appointments_binding.dart';
import 'package:shiv_physio_app/screens/user_dashboard/bills/my_bills_controller.dart';
import 'package:shiv_physio_app/screens/user_dashboard/bills/my_bills_screen.dart';
import 'package:shiv_physio_app/screens/user_dashboard/book_appointment/book_appointment_binding.dart';
import 'package:shiv_physio_app/screens/user_dashboard/book_appointment/book_appointment_controller.dart';
import 'package:shiv_physio_app/screens/user_dashboard/book_appointment/book_appointment_screen.dart';
import 'package:shiv_physio_app/screens/user_dashboard/clinic/clinic_screen.dart';
import 'package:shiv_physio_app/screens/user_dashboard/content/content_binding.dart';
import 'package:shiv_physio_app/screens/user_dashboard/exercises/exercises_binding.dart';
import 'package:shiv_physio_app/screens/user_dashboard/exercises/exercises_controller.dart';
import 'package:shiv_physio_app/screens/user_dashboard/history/treatment_history_binding.dart';
import 'package:shiv_physio_app/screens/user_dashboard/history/treatment_history_screen.dart';
import 'package:shiv_physio_app/screens/user_dashboard/home/home_binding.dart';
import 'package:shiv_physio_app/screens/user_dashboard/profile/profile_controller.dart';
import 'package:shiv_physio_app/screens/user_dashboard/profile_setup/profile_setup_controller.dart';
import 'package:shiv_physio_app/screens/user_dashboard/profile_setup/profile_setup_screen.dart';
import 'package:shiv_physio_app/screens/user_dashboard/user_dashboard_controller.dart';
import 'package:shiv_physio_app/screens/user_dashboard/user_dashboard_screen.dart';

import 'support/fakes.dart';
import 'support/render.dart';

class _Dashboard extends UserDashboardController {
  @override
  // ignore: must_call_super
  void onInit() {} // Skips the city lookup, which needs the network
}

void main() {
  setUpAll(loadAppFonts);
  setUp(() => registerFakes(user: patient));

  void bindDashboard() {
    HomeBinding().dependencies();
    AppointmentsBinding().dependencies();
    ContentBinding().dependencies();
    ExercisesBinding().dependencies();
    Get.put(
      ProfileController(
        Get.find<StorageService>(),
        Get.find<AuthRepository>(),
        Get.find<RemoteConfigService>(),
      ),
    );
    Get.put<UserDashboardController>(_Dashboard());
  }

  for (final (index, name) in [
    'PHome',
    'PAppointments',
    'PFeed',
    'PExercises',
    'PProfile',
  ].indexed) {
    testWidgets('$name tab', (tester) async {
      bindDashboard();
      await render(
        tester,
        name,
        const UserDashboardScreen(),
        before: () async =>
            Get.find<UserDashboardController>().onBottomNavTap(index),
      );
    });

    testWidgets('$name tab on a small phone with large text', (tester) async {
      bindDashboard();
      await render(
        tester,
        '${name}_small',
        const UserDashboardScreen(),
        size: const Size(340, 640),
        textScale: 1.3,
        before: () async =>
            Get.find<UserDashboardController>().onBottomNavTap(index),
      );
    });
  }

  testWidgets('exercise detail', (tester) async {
    bindDashboard();
    await render(
      tester,
      'PExerciseDetail',
      const UserDashboardScreen(),
      before: () async =>
          Get.find<ExercisesController>().onExerciseTap(exercises[2]),
    );
    expect(find.text('Mark as done'), findsOneWidget);
    await tester.tap(find.text('Mark as done'));
    await settle(tester);
    expect(Get.find<ExercisesController>().isDoneToday(exercises[2]), isTrue);
  });

  testWidgets('a failed check-in is undone', (tester) async {
    bindDashboard();
    (Get.find<ExerciseRepository>() as FakeExercises).fail = true;
    await render(tester, 'fail', const UserDashboardScreen());
    final controller = Get.find<ExercisesController>();
    await expectLater(controller.onToggleDone(exercises[2]), throwsA(anything));
    expect(controller.isDoneToday(exercises[2]), isFalse);
    await tester.pump(const Duration(seconds: 5));
    await settle(tester);
  });

  testWidgets('login', (tester) async {
    Get.put(
      LoginController(
        Get.find<AuthRepository>(),
        Get.find<StorageService>(),
        Get.find<RemoteConfigService>(),
      ),
    );
    await render(tester, 'Main', const LoginScreen());
    await render(
      tester,
      'Main_small',
      const LoginScreen(),
      size: const Size(340, 640),
    );
  });

  testWidgets('profile setup', (tester) async {
    Get.put(
      ProfileSetupController(
        Get.find<StorageService>(),
        Get.find<ProfileRepository>(),
      ),
    );
    await render(tester, 'PSetup', const ProfileSetupScreen());
  });

  testWidgets('clinic, history, documents and bills', (tester) async {
    ClinicBinding().dependencies();
    TreatmentHistoryBinding().dependencies();
    Get.put(MyBillsController(Get.find<BillsRepository>()));
    await render(tester, 'PDoctor', const ClinicScreen());
    await render(tester, 'PHistory', const TreatmentHistoryScreen());
    await render(tester, 'PDocuments', const PatientDocumentsScreen());
    await render(tester, 'PBills', const MyBillsScreen());
    await render(tester, 'PBillDetail', BillViewerScreen(bill: bills.first));
  });

  testWidgets('booking: pick a time and review it', (tester) async {
    BookAppointmentBinding().dependencies();
    await render(tester, 'PBook', const BookAppointmentScreen());
    final controller = Get.find<BookAppointmentController>();
    await tester.tap(find.text('10:30'));
    await settle(tester);
    expect(controller.selectedSlot, isNotNull);
    await save(tester, 'PBook');
    await tester.tap(find.text('Continue'));
    await settle(tester);
    expect(find.text('Confirm booking'), findsOneWidget);
    await save(tester, 'PBookReview');
  });

  testWidgets('booking sent', (tester) async {
    Get.put(
      AppointmentConfirmationController(
        Get.find<AppointmentsRepository>(),
        appointment('new', at(1, 10), AppointmentStatus.pending),
      ),
    );
    await render(tester, 'PBookSuccess', const AppointmentConfirmationScreen());
    expect(find.text('Booking sent'), findsOneWidget);
  });
}
