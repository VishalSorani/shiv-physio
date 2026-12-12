import 'package:get/get.dart';

import '/data/base_class/base_controller.dart';
import '/data/models/appointment_request.dart';
import '/data/models/enums.dart';
import '/data/models/user.dart';
import '/data/modules/appointments_repository.dart';
import '/screens/doctor_dashboard/appointments/appointments_controller.dart';
import '/screens/doctor_dashboard/appointments/block_time_screen.dart';
import '/screens/doctor_dashboard/appointments/book_visit_screen.dart';
import '/screens/doctor_dashboard/appointments/visit_sheet.dart';
import '/screens/doctor_dashboard/availability/availability_screen.dart';
import '/screens/doctor_dashboard/bill_report/bill_report_binding.dart';
import '/screens/doctor_dashboard/attendance/attendance_binding.dart';
import '/screens/doctor_dashboard/attendance/attendance_screen.dart';
import '/screens/doctor_dashboard/bill_report/bill_report_screen.dart';
import '/screens/doctor_dashboard/content/content_controller.dart';
import '/screens/doctor_dashboard/content/upload_content_binding.dart';
import '/screens/doctor_dashboard/content/upload_content_screen.dart';
import '/screens/doctor_dashboard/home/home_controller.dart';
import '/screens/doctor_dashboard/patients/add_edit_patient_binding.dart';
import '/screens/doctor_dashboard/patients/add_edit_patient_screen.dart';
import '/screens/doctor_dashboard/patients/patient_detail_binding.dart';
import '/screens/doctor_dashboard/patients/patient_detail_screen.dart';
import '/screens/doctor_dashboard/patients/patients_controller.dart';
import '/screens/doctor_dashboard/treatment/session_screen.dart';
import '/utils/formatters.dart';
import '/widgets/app_bottom_nav_bar.dart';
import '/widgets/app_kit.dart';
import '/widgets/app_snackbar.dart';

/// Bottom navigation of the doctor app, plus the steps that several of its
/// screens share: acting on a visit, opening a patient, booking and billing.
class DoctorDashboardController extends BaseController {
  static const String contentId = 'doctor_dashboard_content';
  static const String bottomNavId = 'bottom_nav';

  final AppointmentsRepository _appointmentsRepository;

  DoctorDashboardController(this._appointmentsRepository);

  int _currentTabIndex = 0;
  int get currentTabIndex => _currentTabIndex;

  // Tab indices
  static const int homeTabIndex = 0;
  static const int appointmentsTabIndex = 1;
  static const int patientsTabIndex = 2;
  static const int contentTabIndex = 3;
  static const int moreTabIndex = 4;

  // Bottom nav items
  static List<BottomNavItem> get bottomNavItems => [
    BottomNavItem(
      icon: AppIcons.grid,
      label: 'Dashboard'.tr,
      index: homeTabIndex,
    ),
    BottomNavItem(
      icon: AppIcons.calendar,
      label: 'Schedule'.tr,
      index: appointmentsTabIndex,
    ),
    BottomNavItem(
      icon: AppIcons.people,
      label: 'Patients'.tr,
      index: patientsTabIndex,
    ),
    BottomNavItem(
      icon: AppIcons.feed,
      label: 'Content'.tr,
      index: contentTabIndex,
    ),
    BottomNavItem(icon: AppIcons.menu, label: 'More'.tr, index: moreTabIndex),
  ];

  @override
  void onInit() {
    super.onInit();
    trackScreenView('doctor_dashboard_screen');
  }

  void onBottomNavTap(int index) {
    if (_currentTabIndex == index) return;
    _currentTabIndex = index;
    update([bottomNavId, contentId]);
  }

  /// Reload the screens that show visits.
  void refreshVisits() {
    if (Get.isRegistered<DoctorHomeController>()) {
      Get.find<DoctorHomeController>().refreshHomeData();
    }
    if (Get.isRegistered<DoctorAppointmentsController>()) {
      Get.find<DoctorAppointmentsController>().refreshAppointmentRequests();
    }
  }

  // --- Visits ---

  /// Shows one visit with everything the doctor can do with it.
  /// [fromRecord] leaves out the link back to the patient's record.
  Future<void> openVisit(
    AppointmentRequest request, {
    bool fromRecord = false,
  }) async {
    final action = await showVisitSheet(
      Get.context!,
      request,
      showRecordLink: !fromRecord,
    );
    switch (action) {
      case VisitAction.accept:
        await acceptRequest(request);
      case VisitAction.reject:
        await rejectRequest(request);
      case VisitAction.startSession:
        await startSession(request);
      case VisitAction.openRecord:
        await openPatient(request.patient);
      case VisitAction.noShow:
        await _markNoShow(request);
      case null:
        break;
    }
  }

  Future<void> acceptRequest(AppointmentRequest request) async {
    await handleAsyncOperation(
      () => _appointmentsRepository.approveAppointment(request.appointment.id),
    );
    trackAnalyticsEvent('appointment_approved');
    AppSnackBar.success(
      title: 'Visit confirmed'.tr,
      message: '@name has been told.'.trParams({'name': request.visitorName}),
    );
    refreshVisits();
  }

  /// Turn down a request or cancel a confirmed visit. The reason is optional
  /// and is sent to the patient.
  Future<void> rejectRequest(AppointmentRequest request) async {
    final isRequest = request.appointment.status == AppointmentStatus.pending;
    final reason = await showReasonSheet(
      Get.context!,
      title: isRequest ? 'Reject this request?'.tr : 'Cancel this visit?'.tr,
      message: '@name, @time. The patient gets a message with your reason.'
          .trParams({
            'name': request.visitorName,
            'time': formatVisitTime(request.appointment),
          }),
      confirmLabel: isRequest ? 'Reject request'.tr : 'Cancel visit'.tr,
    );
    if (reason == null) return;
    await handleAsyncOperation(
      () => _appointmentsRepository.rejectAppointment(
        request.appointment.id,
        reason: reason.isEmpty ? null : reason,
      ),
    );
    trackAnalyticsEvent('appointment_rejected');
    AppSnackBar.success(
      title: isRequest ? 'Request rejected'.tr : 'Visit cancelled'.tr,
      message: '@name has been told.'.trParams({'name': request.visitorName}),
    );
    refreshVisits();
  }

  Future<void> _markNoShow(AppointmentRequest request) async {
    final confirmed = await showAppConfirm(
      Get.context!,
      title: 'Patient did not come?'.tr,
      message: '@name, @time. The visit is closed as a no-show.'.trParams({
        'name': request.visitorName,
        'time': formatVisitTime(request.appointment),
      }),
      confirmLabel: 'Mark no-show'.tr,
    );
    if (!confirmed) return;
    await handleAsyncOperation(
      () => _appointmentsRepository.markNoShow(request.appointment.id),
    );
    trackAnalyticsEvent('appointment_no_show');
    refreshVisits();
  }

  /// Treatment plan, earlier notes and the note that closes the visit.
  Future<void> startSession(AppointmentRequest request) async {
    final finished = await Get.to<bool>(
      () => const SessionScreen(),
      binding: SessionBinding(
        patient: request.patient,
        visit: request.appointment,
      ),
    );
    if (finished == true) refreshVisits();
  }

  // --- Patients ---

  Future<void> openPatient(User patient) async {
    await Get.to(
      () => const PatientDetailScreen(),
      binding: PatientDetailBinding(patient.id),
    );
    refreshPatients();
  }

  void refreshPatients() {
    if (Get.isRegistered<PatientManagementController>()) {
      Get.find<PatientManagementController>().refreshPatients();
    }
  }

  Future<void> addPatient() async {
    final result = await Get.to<PatientFormResult>(
      () => const AddEditPatientScreen(),
      binding: AddEditPatientBinding(),
    );
    if (result == null) return;
    refreshPatients();
    if (result.bookVisit) await bookVisit(patient: result.patient);
  }

  // --- Booking, time off and bills ---

  /// Book a visit for a patient. [slotStart] preselects a free time.
  Future<void> bookVisit({User? patient, DateTime? slotStart}) async {
    final booked = await Get.to<bool>(
      () => const BookVisitScreen(),
      binding: BookVisitBinding(patient: patient, slotStart: slotStart),
    );
    if (booked == true) refreshVisits();
  }

  /// Who came on which day; [patient] shows only that patient.
  Future<void> openAttendance({User? patient}) async {
    await Get.to(
      () => const AttendanceScreen(),
      binding: AttendanceBinding(patient: patient),
    );
    refreshVisits();
  }

  /// Keep patients from booking part of a day.
  Future<void> blockTime({DateTime? day}) async {
    final saved = await Get.to<bool>(
      () => const BlockTimeScreen(),
      binding: BlockTimeBinding(day: day),
    );
    if (saved == true) refreshVisits();
  }

  Future<void> openAvailability() async {
    await Get.to(
      () => const AvailabilityScreen(),
      binding: AvailabilityBinding(),
    );
    refreshVisits();
  }

  Future<void> newPost() async {
    final saved = await Get.to<bool>(
      () => const UploadContentScreen(),
      binding: UploadContentBinding(),
    );
    if (saved == true) {
      await Get.find<ContentManagementController>().refreshContentItems();
    }
  }

  Future<void> createBill({User? patient}) async {
    await Get.to(
      () => const BillReportScreen(),
      binding: BillReportBinding(patient: patient),
    );
    refreshVisits();
  }

  @override
  void handleNetworkChange(bool isConnected) =>
      handleNetworkChangeDefault(isConnected);
}
