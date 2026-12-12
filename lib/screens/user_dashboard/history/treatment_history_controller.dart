import '/data/base_class/base_controller.dart';
import '/data/models/appointment.dart';
import '/data/models/enums.dart';
import '/data/models/treatment_plan.dart';
import '/data/models/treatment_plan_attachment.dart';
import '/data/modules/appointments_repository.dart';
import '/data/modules/patients_repository.dart';

/// The patient's treatment plans, finished visits and reports.
class TreatmentHistoryController extends BaseController {
  static const String contentId = 'treatment_history';

  final PatientsRepository _patientsRepository;
  final AppointmentsRepository _appointmentsRepository;

  TreatmentHistoryController(
    this._patientsRepository,
    this._appointmentsRepository,
  );

  List<TreatmentPlan> _plans = [];
  List<TreatmentPlan> get plans => _plans;

  List<Appointment> _visits = [];

  /// Finished visits, most recent first.
  List<Appointment> get visits => _visits;

  bool _loading = true;
  bool get loading => _loading;

  bool _failed = false;
  bool get failed => _failed;

  TreatmentPlan? get activePlan {
    for (final plan in _plans) {
      if (plan.isActive) return plan;
    }
    return null;
  }

  /// Visits finished since the plan started.
  int sessionsDone(TreatmentPlan plan) => plan.sessionsDone(_visits);

  /// Plans that have reports or photos attached.
  List<TreatmentPlan> get plansWithDocuments =>
      _plans.where((p) => p.attachments.isNotEmpty).toList();

  List<TreatmentPlanAttachment> get documents => [
    for (final plan in _plans) ...plan.attachments,
  ];

  @override
  void onInit() {
    super.onInit();
    trackScreenView('user_treatment_history_screen');
    load();
  }

  Future<void> load() async {
    _failed = false;
    try {
      await handleAsyncOperation(() async {
        final results = await Future.wait([
          _patientsRepository.getMyTreatmentPlans(),
          _appointmentsRepository.getPatientAppointments(
            statusFilter: AppointmentStatus.completed,
          ),
        ]);
        _plans = results[0] as List<TreatmentPlan>;
        _visits = [...results[1] as List<Appointment>]
          ..sort((a, b) => b.startAt.compareTo(a.startAt));
      }, showLoading: false);
    } catch (_) {
      _failed = true; // Already reported by handleAsyncOperation
    } finally {
      _loading = false;
      update([contentId]);
    }
  }

  @override
  void handleNetworkChange(bool isConnected) {
    handleNetworkChangeDefault(isConnected);
    if (isConnected && _failed) load();
  }
}
