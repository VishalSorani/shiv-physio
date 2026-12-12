import 'package:get/get.dart';

import '/data/base_class/base_controller.dart';
import '/data/models/appointment.dart';
import '/data/models/enums.dart';
import '/data/modules/appointments_repository.dart';
import '/screens/user_dashboard/history/treatment_history_binding.dart';
import '/screens/user_dashboard/history/treatment_history_screen.dart';
import '/screens/user_dashboard/home/home_controller.dart';
import '/screens/user_dashboard/user_dashboard_controller.dart';
import '/utils/formatters.dart';
import '/widgets/app_form.dart';
import '/widgets/app_snackbar.dart';

class AppointmentsController extends BaseController {
  static const String contentId = 'appointments_content';

  static List<String> get tabs => ['Upcoming'.tr, 'Past'.tr];

  final AppointmentsRepository _appointmentsRepository;

  AppointmentsController(this._appointmentsRepository);

  int _tabIndex = 0;
  int get tabIndex => _tabIndex;

  List<Appointment> _appointments = [];

  bool _loading = true;
  bool get loading => _loading;

  bool _failed = false;
  bool get failed => _failed;

  static bool _isOpen(Appointment a) =>
      (a.status == AppointmentStatus.pending ||
          a.status == AppointmentStatus.confirmed) &&
      a.endAt.isAfter(DateTime.now());

  /// Visits still to come, soonest first.
  List<Appointment> get upcoming =>
      _appointments.where(_isOpen).toList()
        ..sort((a, b) => a.startAt.compareTo(b.startAt));

  /// Everything else, most recent first.
  List<Appointment> get past =>
      _appointments.where((a) => !_isOpen(a)).toList()
        ..sort((a, b) => b.startAt.compareTo(a.startAt));

  @override
  void onInit() {
    super.onInit();
    trackScreenView('user_appointments_screen');
    refreshAppointments();
  }

  /// Reload the list (pull to refresh and push notifications).
  Future<void> refreshAppointments() async {
    _failed = false;
    try {
      _appointments = await handleAsyncOperation(
        _appointmentsRepository.getPatientAppointments,
        showLoading: false,
      );
    } catch (_) {
      _failed = true; // Already reported by handleAsyncOperation
    } finally {
      _loading = false;
      update([contentId]);
    }
  }

  void onTabChanged(int index) {
    _tabIndex = index;
    update([contentId]);
  }

  void onBookAppointmentTap() =>
      Get.find<UserDashboardController>().openBooking(Get.context!);

  void onRescheduleTap(Appointment appointment) =>
      Get.find<UserDashboardController>().openBooking(
        Get.context!,
        reschedule: appointment,
      );

  void onHistoryTap() => Get.to(
    () => const TreatmentHistoryScreen(),
    binding: TreatmentHistoryBinding(),
  );

  Future<void> onCancelTap(Appointment appointment) async {
    final confirmed = await showAppConfirm(
      Get.context!,
      title: 'Cancel this visit?'.tr,
      message:
          '@title on @day at @time will be cancelled and the time given to someone else.'
              .trParams({
                'title': appointment.title.tr,
                'day': formatRelativeDay(appointment.startAt),
                'time': formatTime(appointment.startAt),
              }),
      confirmLabel: 'Cancel visit'.tr,
      cancelLabel: 'Keep it'.tr,
      destructive: true,
    );
    if (!confirmed) return;

    await handleAsyncOperation(
      () => _appointmentsRepository.cancelAppointment(
        appointmentId: appointment.id,
        cancelReason: 'Cancelled by patient',
      ),
    );
    await refreshAppointments();
    if (Get.isRegistered<HomeController>()) {
      Get.find<HomeController>().loadData();
    }
    AppSnackBar.success(
      title: 'Visit cancelled'.tr,
      message: 'The clinic has been told.'.tr,
    );
  }

  @override
  void handleNetworkChange(bool isConnected) {
    handleNetworkChangeDefault(isConnected);
    if (isConnected) refreshAppointments();
  }
}
