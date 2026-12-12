import 'package:get/get.dart';
import '/data/base_class/base_controller.dart';
import '/data/models/appointment.dart';
import '/data/models/user.dart';
import '/data/modules/appointments_repository.dart';
import '/screens/user_dashboard/user_dashboard_screen.dart';
import '/utils/contact_actions.dart';
import '/utils/formatters.dart';

/// Shown right after a booking request was sent.
class AppointmentConfirmationController extends BaseController {
  static const String contentId = 'confirmation_content';

  final AppointmentsRepository _appointmentsRepository;
  final Appointment appointment;

  AppointmentConfirmationController(
    this._appointmentsRepository,
    this.appointment,
  );

  User? _doctor;
  String get doctorName => formatDoctorName(_doctor?.fullName);

  @override
  void onInit() {
    super.onInit();
    trackScreenView('appointment_confirmation_screen');
    _loadDoctor();
  }

  Future<void> _loadDoctor() async {
    try {
      final info = await _appointmentsRepository.getDoctorInfo();
      _doctor = info == null ? null : User.fromJson(info);
      update([contentId]);
    } catch (_) {
      // Logged by the repository; the page shows a generic name
    }
  }

  Future<void> onAddToCalendar() => addToCalendar(
    title: '@title with @doctorName'.trParams({
      'title': appointment.title.tr,
      'doctorName': doctorName,
    }),
    start: appointment.startAt,
    end: appointment.endAt,
    location: _doctor?.clinicAddress,
  );

  void onBackToHome() => navigationService.offAllToRoute(
    UserDashboardScreen.userDashboardScreen,
    requireNetwork: false,
  );

  @override
  void handleNetworkChange(bool isConnected) =>
      handleNetworkChangeDefault(isConnected);
}
