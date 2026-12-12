import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '/data/base_class/base_controller.dart';
import '/data/models/appointment.dart';
import '/data/models/enums.dart';
import '/data/models/treatment_plan.dart';
import '/data/models/user.dart';
import '/data/modules/appointments_repository.dart';
import '/data/modules/patients_repository.dart';
import '/screens/doctor_dashboard/treatment/treatment_plan_form_screen.dart';
import '/widgets/app_snackbar.dart';

class SessionController extends BaseController {
  static const String contentId = 'session_content';
  static const String painId = 'session_pain';
  static const String savingId = 'session_saving';

  final PatientsRepository _patientsRepository;
  final AppointmentsRepository _appointmentsRepository;
  final User patient;
  final Appointment visit;

  SessionController(
    this._patientsRepository,
    this._appointmentsRepository, {
    required this.patient,
    required this.visit,
  });

  String get patientName => patient.fullName ?? 'Patient'.tr;

  bool _isLoading = true;
  @override
  bool get isLoading => _isLoading;
  bool _failed = false;
  bool get failed => _failed;

  TreatmentPlan? _activePlan;
  TreatmentPlan? get activePlan => _activePlan;

  /// Finished visits, newest first.
  List<Appointment> _sessions = [];
  List<Appointment> get sessions => _sessions;
  int get sessionsDone => _activePlan?.sessionsDone(_sessions) ?? 0;

  int? _pain;
  int? get pain => _pain;

  final TextEditingController noteController = TextEditingController();

  bool _isSaving = false;
  bool get isSaving => _isSaving;

  @override
  void onInit() {
    super.onInit();
    trackScreenView('doctor_session_screen');
    load();
  }

  @override
  void onClose() {
    noteController.dispose();
    super.onClose();
  }

  Future<void> load() async {
    _isLoading = true;
    _failed = false;
    update([contentId]);
    try {
      final (plans, visits) = await (
        _patientsRepository.getPatientTreatmentPlans(patient.id),
        _patientsRepository.getPatientAppointments(patient.id),
      ).wait;
      _activePlan = plans.where((p) => p.isActive).firstOrNull;
      _sessions = visits
          .where((v) => v.status == AppointmentStatus.completed)
          .toList();
    } catch (_) {
      _failed = true; // Logged by the repository
    }
    _isLoading = false;
    update([contentId]);
  }

  /// Tapping the chosen number again clears it.
  void onPainChanged(int value) {
    _pain = _pain == value ? null : value;
    update([painId]);
  }

  Future<void> openPlanForm([TreatmentPlan? plan]) async {
    final saved = await Get.to<TreatmentPlan>(
      () => const TreatmentPlanFormScreen(),
      binding: TreatmentPlanFormBinding(
        patientId: patient.id,
        patientName: patientName,
        existingPlan: plan,
      ),
    );
    if (saved == null) return;
    _activePlan = saved.isActive ? saved : null;
    update([contentId]);
  }

  Future<void> onFinish() async {
    if (_isSaving) return;
    final note = [
      if (_pain != null) 'Pain $_pain/10.',
      noteController.text.trim(),
    ].where((s) => s.isNotEmpty).join(' ');
    if (note.isEmpty) {
      AppSnackBar.error(
        title: 'Write a short note'.tr,
        message: 'Add the pain level or what you did in this session.'.tr,
      );
      return;
    }
    _isSaving = true;
    update([savingId]);
    try {
      await handleAsyncOperation(
        () => _appointmentsRepository.completeAppointment(visit.id, note: note),
        showLoading: false,
      );
      trackAnalyticsEvent('session_finished');
      Get.back(result: true);
      AppSnackBar.success(
        title: 'Session finished'.tr,
        message: '@name can now read your note.'.trParams({
          'name': patientName,
        }),
      );
    } catch (_) {
      // Already reported by handleAsyncOperation
      _isSaving = false;
      update([savingId]);
    }
  }

  @override
  void handleNetworkChange(bool isConnected) {
    handleNetworkChangeDefault(isConnected);
    if (isConnected && _failed) load();
  }
}
