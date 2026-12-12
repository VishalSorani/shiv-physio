import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shiv_physio_app/data/models/enums.dart';
import 'package:shiv_physio_app/data/models/appointment.dart';
import 'package:shiv_physio_app/screens/doctor_dashboard/appointments/block_time_screen.dart';
import 'package:shiv_physio_app/screens/doctor_dashboard/attendance/attendance_binding.dart';
import 'package:shiv_physio_app/screens/doctor_dashboard/attendance/attendance_controller.dart';
import 'package:shiv_physio_app/screens/doctor_dashboard/attendance/attendance_screen.dart';
import 'package:shiv_physio_app/utils/case_report_pdf.dart';
import 'package:shiv_physio_app/screens/doctor_dashboard/appointments/book_visit_screen.dart';
import 'package:shiv_physio_app/screens/doctor_dashboard/availability/availability_controller.dart';
import 'package:shiv_physio_app/screens/doctor_dashboard/availability/availability_screen.dart';
import 'package:shiv_physio_app/screens/doctor_dashboard/bill_report/bill_report_binding.dart';
import 'package:shiv_physio_app/screens/doctor_dashboard/bill_report/bill_report_controller.dart';
import 'package:shiv_physio_app/screens/doctor_dashboard/bill_report/bill_report_screen.dart';
import 'package:shiv_physio_app/screens/doctor_dashboard/chat/chat_conversation_binding.dart';
import 'package:shiv_physio_app/screens/doctor_dashboard/chat/chat_conversation_screen.dart';
import 'package:shiv_physio_app/screens/doctor_dashboard/chat/chat_list_binding.dart';
import 'package:shiv_physio_app/screens/doctor_dashboard/chat/chat_list_screen.dart';
import 'package:shiv_physio_app/screens/doctor_dashboard/content/upload_content_binding.dart';
import 'package:shiv_physio_app/screens/doctor_dashboard/content/upload_content_screen.dart';
import 'package:shiv_physio_app/screens/doctor_dashboard/doctor_dashboard_binding.dart';
import 'package:shiv_physio_app/screens/doctor_dashboard/doctor_dashboard_controller.dart';
import 'package:shiv_physio_app/screens/doctor_dashboard/doctor_dashboard_screen.dart';
import 'package:shiv_physio_app/screens/doctor_dashboard/notifications/notifications_binding.dart';
import 'package:shiv_physio_app/screens/doctor_dashboard/notifications/notifications_screen.dart';
import 'package:shiv_physio_app/screens/doctor_dashboard/patients/add_edit_patient_binding.dart';
import 'package:shiv_physio_app/screens/doctor_dashboard/patients/add_edit_patient_screen.dart';
import 'package:shiv_physio_app/screens/doctor_dashboard/patients/patient_detail_binding.dart';
import 'package:shiv_physio_app/screens/doctor_dashboard/patients/patient_detail_screen.dart';
import 'package:shiv_physio_app/screens/doctor_dashboard/profile/profile_binding.dart';
import 'package:shiv_physio_app/screens/doctor_dashboard/profile/profile_screen.dart';
import 'package:shiv_physio_app/screens/doctor_dashboard/treatment/assign_exercises_screen.dart';
import 'package:shiv_physio_app/screens/doctor_dashboard/treatment/session_controller.dart';
import 'package:shiv_physio_app/screens/doctor_dashboard/treatment/session_screen.dart';
import 'package:shiv_physio_app/screens/doctor_dashboard/treatment/treatment_plan_form_screen.dart';

import 'support/doctor_fakes.dart';
import 'support/fakes.dart';
import 'support/render.dart';

const _small = Size(340, 640);

void main() {
  setUpAll(loadAppFonts);
  setUp(registerDoctorFakes);

  /// Renders the screen on a normal phone and on a small one with large text.
  void screenTest(
    String name,
    Bindings Function() binding,
    Widget Function() screen, {
    Future<void> Function()? before,
  }) {
    testWidgets(name, (tester) async {
      binding().dependencies();
      await render(tester, name, screen(), before: before);
    });
    testWidgets('$name on a small phone with large text', (tester) async {
      binding().dependencies();
      await render(
        tester,
        '${name}_small',
        screen(),
        size: _small,
        textScale: 1.3,
        before: before,
      );
    });
  }

  for (final (index, name) in [
    'DDashboard',
    'DSchedule',
    'DPatients',
    'DContent',
    'DMore',
  ].indexed) {
    screenTest(
      name,
      DoctorDashboardBinding.new,
      () => const DoctorDashboardScreen(),
      before: () async =>
          Get.find<DoctorDashboardController>().onBottomNavTap(index),
    );
  }
  screenTest(
    'DAvailability',
    AvailabilityBinding.new,
    () => const AvailabilityScreen(),
  );
  screenTest('DBlockTime', BlockTimeBinding.new, () => const BlockTimeScreen());
  screenTest(
    'DAttendance',
    AttendanceBinding.new,
    () => const AttendanceScreen(),
  );
  screenTest(
    'DAttendancePatient',
    () => AttendanceBinding(patient: patient),
    () => const AttendanceScreen(),
  );
  screenTest(
    'DBookVisit',
    () => BookVisitBinding(patient: patient),
    () => const BookVisitScreen(),
  );
  screenTest(
    'DPatientProfile',
    () => PatientDetailBinding('p1'),
    () => const PatientDetailScreen(),
  );
  screenTest(
    'DAddPatient',
    AddEditPatientBinding.new,
    () => const AddEditPatientScreen(),
  );
  screenTest(
    'DSession',
    () => SessionBinding(patient: patient, visit: schedule[1].appointment),
    () => const SessionScreen(),
  );
  screenTest(
    'DPlanForm',
    () => TreatmentPlanFormBinding(
      patientId: 'p1',
      patientName: 'Test Patient',
      existingPlan: plans.first,
    ),
    () => const TreatmentPlanFormScreen(),
  );
  screenTest(
    'DAssignExercise',
    () => AssignExercisesBinding(
      patientId: 'p1',
      patientName: 'Test Patient',
      planName: 'Knee rehab',
    ),
    () => const AssignExercisesScreen(),
  );
  screenTest(
    'DUploadPost',
    UploadContentBinding.new,
    () => const UploadContentScreen(),
  );
  screenTest(
    'DCreateBill',
    () => BillReportBinding(patient: patient),
    () => const BillReportScreen(),
    before: () async {
      final c = Get.find<BillReportController>();
      c.addDate(at(-4, 0));
      c.addDate(at(-2, 0));
      c.changeSessions(c.dates.last, 1);
    },
  );
  screenTest(
    'DDoctorProfile',
    DoctorProfileBinding.new,
    () => const DoctorProfileScreen(),
  );
  screenTest(
    'DClinicProfile',
    DoctorProfileBinding.new,
    () => const ClinicProfileScreen(),
  );
  screenTest(
    'DChatList',
    DoctorChatListBinding.new,
    () => const DoctorChatListScreen(),
  );
  screenTest(
    'DNotifications',
    DoctorNotificationsBinding.new,
    () => const DoctorNotificationsScreen(),
  );

  /// Opens a screen on top of an empty page, so that it can close itself.
  Future<void> open(
    WidgetTester tester,
    Widget Function() screen,
    Bindings binding,
  ) async {
    await render(
      tester,
      'flow',
      const Scaffold(),
      before: () async {
        // Not awaited: it only completes once the page closes
        Get.to<void>(screen, binding: binding);
      },
    );
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder.first);
    await settle(tester);
    await tester.tap(finder.first);
    await settle(tester);
    await tester.pump(const Duration(seconds: 5)); // Lets the message close
    await settle(tester);
  }

  for (final (name, size, scale) in [
    ('DChat', const Size(412, 915), 1.0),
    ('DChat_small', _small, 1.3),
  ]) {
    testWidgets('$name conversation', (tester) async {
      await render(
        tester,
        name,
        const Scaffold(),
        size: size,
        textScale: scale,
        before: () async {
          Get.to<void>(
            () => const DoctorChatConversationScreen(),
            binding: DoctorChatConversationBinding(),
            arguments: {'conversationId': 'k1', 'conversation': conversation},
          );
        },
      );
      expect(find.text('Okay, thank you!'), findsOneWidget);
    });
  }

  testWidgets('pages never stay covered by the loading overlay', (
    tester,
  ) async {
    for (final (screen, binding) in <(Widget Function(), Bindings)>[
      (() => const AvailabilityScreen(), AvailabilityBinding()),
      (() => const PatientDetailScreen(), PatientDetailBinding('p1')),
      (() => const DoctorProfileScreen(), DoctorProfileBinding()),
      (
        () => const SessionScreen(),
        SessionBinding(patient: patient, visit: schedule[1].appointment),
      ),
    ]) {
      await open(tester, screen, binding);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      Get.back<void>();
      await settle(tester);
    }
  });

  testWidgets('the next visit of today is on the dashboard', (tester) async {
    final soon = visit(
      'soon',
      people[1],
      DateTime.now().add(const Duration(minutes: 15)),
      AppointmentStatus.confirmed,
    );
    schedule.add(soon);
    addTearDown(() => schedule.remove(soon));
    DoctorDashboardBinding().dependencies();
    await render(tester, 'DDashboard_next', const DoctorDashboardScreen());
    expect(find.text('Start session'), findsOneWidget);
  });

  testWidgets('accepting a request approves it', (tester) async {
    DoctorDashboardBinding().dependencies();
    await render(tester, 'flow', const DoctorDashboardScreen());
    await tap(tester, find.bySemanticsLabel(RegExp('^Accept')));
    expect(calls, contains('approve r2'));
  });

  testWidgets('finishing a session stores pain and note', (tester) async {
    await open(
      tester,
      () => const SessionScreen(),
      SessionBinding(patient: patient, visit: schedule[1].appointment),
    );
    Get.find<SessionController>().onPainChanged(3);
    Get.find<SessionController>().noteController.text = 'Added wall squats';
    await tap(tester, find.text('Save note and finish session'));
    expect(calls.single, 'complete v2 Pain 3/10. Added wall squats');
    expect(find.byType(SessionScreen), findsNothing);
  });

  testWidgets('booking a visit for a patient', (tester) async {
    await open(
      tester,
      () => const BookVisitScreen(),
      BookVisitBinding(patient: patient),
    );
    await tap(tester, find.text('11:00'));
    await tap(tester, find.text('Book visit'));
    expect(calls.single, 'book p1 Follow-up session');
    expect(find.byType(BookVisitScreen), findsNothing);
  });

  testWidgets('adding a patient', (tester) async {
    await open(
      tester,
      () => const AddEditPatientScreen(),
      AddEditPatientBinding(),
    );
    await tester.enterText(find.byType(TextField).at(0), 'New Person');
    await tester.enterText(find.byType(TextField).at(1), '9000000002');
    await tap(tester, find.text('Female'));
    await tap(tester, find.text('Save'));
    expect(calls.single, startsWith('create New Person'));
    expect(find.byType(AddEditPatientScreen), findsNothing);
  });

  testWidgets('removing an exercise and assigning the rest', (tester) async {
    await open(
      tester,
      () => const AssignExercisesScreen(),
      AssignExercisesBinding(patientId: 'p1', patientName: 'Test Patient'),
    );
    await tap(tester, find.bySemanticsLabel('Remove Quadriceps sets'));
    await tap(tester, find.text('Assign to Test'));
    expect(calls.single, 'exercises 3 removed [e0]');
  });

  testWidgets('marking a patient who came on an earlier day', (tester) async {
    await open(
      tester,
      () => const AttendanceScreen(),
      AttendanceBinding(patient: patient),
    );
    Get.find<AttendanceController>().selectDay(at(-2, 0));
    await settle(tester);
    await tap(tester, find.text('Mark attendance'));
    await tester.enterText(find.byType(TextField).last, 'Ultrasound');
    await tap(tester, find.text('Save attendance'));
    expect(calls.single, 'attendance p1 came 10:00 Ultrasound');
  });

  testWidgets('a future day cannot be marked', (tester) async {
    await open(tester, () => const AttendanceScreen(), AttendanceBinding());
    Get.find<AttendanceController>().selectDay(at(2, 0));
    await settle(tester);
    expect(find.text('Mark attendance'), findsNothing);
  });

  testWidgets('the case report PDF is made from the record', (tester) async {
    Appointment session(int day, String note, AppointmentStatus status) =>
        visit('s$day', patient, at(day, 10), status).appointment.copyWith(
          doctorNote: note,
        );
    final bytes = await tester.runAsync(
      () => CaseReportPdf.build(
        CaseReportData(
          patient: patient,
          visits: [
            session(-9, 'Pain 6/10. Ultrasound', AppointmentStatus.completed),
            session(-5, '', AppointmentStatus.noShow),
            session(-2, 'Pain 3/10. Wall squats', AppointmentStatus.completed),
          ],
          plans: plans,
          exercises: const [],
          exerciseLogs: const [],
          doctorName: 'Dr. Test Doctor',
          doctorQualifications: 'BPT',
          doctorRole: 'Physiotherapist',
          clinicName: 'Test Clinic',
          clinicAddress: '1 Main Road',
          clinicPhone: '',
          includePrivateNotes: true,
        ),
      ),
    );
    expect(bytes, isNotNull);
    expect(String.fromCharCodes(bytes!.take(5)), '%PDF-');
    expect(bytes.length, greaterThan(5000));
    // Set CASE_PDF to a path to look at the report
    final out = Platform.environment['CASE_PDF'];
    if (out != null) File(out).writeAsBytesSync(bytes);
  });

  testWidgets('closing a day and saving the hours', (tester) async {
    await open(tester, () => const AvailabilityScreen(), AvailabilityBinding());
    Get.find<AvailabilityController>().onDayToggled(0, false);
    await tap(tester, find.text('Save availability'));
    expect(calls, contains('windows 12, closed days [0]'));
  });
}
