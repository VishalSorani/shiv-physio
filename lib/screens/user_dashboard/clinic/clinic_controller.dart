import 'package:get/get.dart';

import '/data/base_class/base_controller.dart';
import '/data/models/user.dart';
import '/data/modules/appointments_repository.dart';
import '/screens/user_dashboard/home/home_controller.dart';
import '/utils/contact_actions.dart';
import '/utils/formatters.dart';

/// Doctor and clinic details for patients.
class ClinicController extends BaseController {
  static const String contentId = 'clinic_content';

  final AppointmentsRepository _repository;

  ClinicController(this._repository);

  User? _doctor;
  User? get doctor => _doctor;

  List<String> _hours = [];
  List<String> get hours => _hours;

  bool _loading = true;
  bool get loading => _loading;

  List<String> get specializations => (_doctor?.specializations ?? '')
      .split(',')
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .toList();

  @override
  void onInit() {
    super.onInit();
    trackScreenView('user_clinic_screen');
    load();
  }

  Future<void> load() async {
    try {
      await handleAsyncOperation(() async {
        final info = await _repository.getDoctorInfo();
        if (info == null) return;
        final doctor = User.fromJson(info);
        _doctor = doctor;
        _hours = formatWeeklyHours(await _repository.getClinicHours(doctor.id));
      }, showLoading: false);
    } catch (_) {
      // Already reported by handleAsyncOperation
    } finally {
      _loading = false;
      update([contentId]);
    }
  }

  void onCallTap() => callPhone(_doctor!.phone!);
  void onMapTap() => openMap(_doctor!.clinicAddress!);
  void onMessageTap() => Get.find<HomeController>().onChatTap();
  void onBookTap() => Get.find<HomeController>().onBookTap();

  @override
  void handleNetworkChange(bool isConnected) {
    handleNetworkChangeDefault(isConnected);
    if (isConnected && _doctor == null) load();
  }
}
