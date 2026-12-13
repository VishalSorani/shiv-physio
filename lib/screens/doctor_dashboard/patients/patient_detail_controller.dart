import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '/data/base_class/base_controller.dart';
import '/data/models/appointment.dart';
import '/data/models/appointment_request.dart';
import '/data/models/bill.dart';
import '/data/models/enums.dart';
import '/data/models/exercise.dart';
import '/data/models/treatment_plan.dart';
import '/data/models/treatment_plan_attachment.dart';
import '/data/models/user.dart';
import '/data/modules/bills_repository.dart';
import '/data/modules/chat_repository.dart';
import '/data/modules/exercise_repository.dart';
import '/data/modules/patients_repository.dart';
import '/screens/doctor_dashboard/patients/case_report_screen.dart';
import '/screens/doctor_dashboard/chat/chat_conversation_screen.dart';
import '/screens/doctor_dashboard/doctor_dashboard_controller.dart';
import '/screens/doctor_dashboard/patients/add_edit_patient_binding.dart';
import '/screens/doctor_dashboard/patients/add_edit_patient_screen.dart';
import '/screens/doctor_dashboard/treatment/assign_exercises_screen.dart';
import '/screens/doctor_dashboard/patients/exercise_sessions_screen.dart';
import '/screens/doctor_dashboard/treatment/treatment_plan_form_screen.dart';
import '/widgets/app_kit.dart';
import '/widgets/app_snackbar.dart';

enum PatientTab {
  overview('Overview'),
  visits('Visits'),
  plans('Plans'),
  exercises('Exercises'),
  documents('Docs'),
  bills('Bills');

  const PatientTab(this.label);
  final String label;
}

/// One patient's full record.
class PatientDetailController extends BaseController {
  static const String contentId = 'patient_detail_content';
  static const String uploadId = 'patient_detail_upload';

  final PatientsRepository _patientsRepository;
  final ExerciseRepository _exerciseRepository;
  final BillsRepository _billsRepository;
  final ChatRepository _chatRepository;
  final String patientId;

  PatientDetailController(
    this._patientsRepository,
    this._exerciseRepository,
    this._billsRepository,
    this._chatRepository,
    this.patientId,
  );

  DoctorDashboardController get _dashboard =>
      Get.find<DoctorDashboardController>();

  bool _isLoading = true;
  @override
  bool get isLoading => _isLoading;
  bool _failed = false;
  bool get failed => _failed;

  PatientTab _tab = PatientTab.overview;
  PatientTab get tab => _tab;

  User? _patient;
  User? get patient => _patient;
  String get patientName {
    final name = _patient?.fullName?.trim() ?? '';
    return name.isEmpty ? 'Patient'.tr : name;
  }

  // Visits, newest first
  List<Appointment> _visits = [];
  List<Appointment> get visits => _visits;
  List<Appointment> get upcomingVisits {
    final now = DateTime.now();
    return _visits
        .where(
          (v) =>
              v.endAt.isAfter(now) &&
              (v.status == AppointmentStatus.pending ||
                  v.status == AppointmentStatus.confirmed),
        )
        .toList()
        .reversed
        .toList();
  }

  List<Appointment> get pastVisits {
    final upcoming = upcomingVisits.toSet();
    return _visits.where((v) => !upcoming.contains(v)).toList();
  }

  Appointment? get lastSession {
    for (final visit in _visits) {
      if (visit.status == AppointmentStatus.completed) return visit;
    }
    return null;
  }

  // Treatment plans, newest first
  List<TreatmentPlan> _plans = [];
  List<TreatmentPlan> get plans => _plans;
  TreatmentPlan? get activePlan {
    for (final plan in _plans) {
      if (plan.isActive) return plan;
    }
    return null;
  }

  int sessionsDone(TreatmentPlan plan) => plan.sessionsDone(_visits);

  // Exercises
  List<ExerciseAssignment> _exercises = [];
  List<ExerciseAssignment> get exercises => _exercises;
  List<ExerciseLog> _logs = [];

  /// Camera-coached sessions, newest first.
  List<ExerciseSession> _sessions = [];

  /// Whether the patient ticked [exercise] as done on [day] (last 7 days).
  bool doneOn(ExerciseAssignment exercise, DateTime day) => _logs.any(
    (l) => l.assignmentId == exercise.id && DateUtils.isSameDay(l.date, day),
  );

  /// Camera sessions of one exercise, newest first.
  List<ExerciseSession> sessionsOf(ExerciseAssignment exercise) =>
      _sessions.where((s) => s.assignmentId == exercise.id).toList();

  void onSessionsTap(ExerciseAssignment exercise) => Get.to(
    () => ExerciseSessionsScreen(
      title: exercise.name,
      sessions: sessionsOf(exercise),
    ),
  );

  /// Days of the last week the patient did at least one exercise, and how many
  /// days they had exercises to do.
  (int, int) get adherence {
    if (_exercises.isEmpty) return (0, 0);
    final today = DateUtils.dateOnly(DateTime.now());
    final week = [
      for (var i = 0; i < 7; i++) DateUtils.addDaysToDate(today, -i),
    ];
    final planned = week
        .where((day) => _exercises.any((e) => e.isScheduledOn(day)))
        .toList();
    final done = planned
        .where((day) => _logs.any((l) => DateUtils.isSameDay(l.date, day)))
        .length;
    return (done, planned.length);
  }

  // Bills
  List<Bill> _bills = [];
  List<Bill> get bills => _bills;

  int get documentCount => _plans.fold(0, (n, p) => n + p.attachments.length);

  /// Text shown while files are uploading, or null.
  String? _uploadMessage;
  String? get uploadMessage => _uploadMessage;

  @override
  void onInit() {
    super.onInit();
    trackScreenView('doctor_patient_detail_screen');
    loadPatientData();
  }

  /// Load the record. Exercises and bills load on their own, so a problem
  /// there never hides the patient.
  Future<void> loadPatientData() async {
    try {
      final (patient, visits, plans) = await (
        _patientsRepository.getPatientById(patientId),
        _patientsRepository.getPatientAppointments(patientId),
        _patientsRepository.getPatientTreatmentPlans(patientId),
      ).wait;
      _patient = patient;
      _visits = visits;
      _plans = plans;
      _failed = false;
    } catch (_) {
      _failed = true; // Logged by the repository
    }
    _isLoading = false;
    update([contentId]);
    if (!_failed) await Future.wait([_loadExercises(), _loadBills()]);
  }

  Future<void> retry() {
    _isLoading = true;
    update([contentId]);
    return loadPatientData();
  }

  Future<void> _loadExercises() async {
    try {
      final from = DateUtils.addDaysToDate(
        DateUtils.dateOnly(DateTime.now()),
        -6,
      );
      final (exercises, logs, sessions) = await (
        _exerciseRepository.getExercises(patientId),
        _exerciseRepository.getLogs(patientId, from: from),
        _exerciseRepository.getSessions(patientId),
      ).wait;
      _exercises = exercises;
      _logs = logs;
      _sessions = sessions;
      update([contentId]);
    } catch (_) {
      // Logged by the repository
    }
  }

  Future<void> _loadBills() async {
    try {
      _bills = await _billsRepository.getPatientBills(patientId);
      update([contentId]);
    } catch (_) {
      // Logged by the repository
    }
  }

  void onTabChanged(int index) {
    _tab = PatientTab.values[index];
    update([contentId]);
  }

  // --- Visits and bills ---

  Future<void> onBookTap() async {
    await _dashboard.bookVisit(patient: _patient);
    await loadPatientData();
  }

  Future<void> onVisitTap(Appointment visit) async {
    await _dashboard.openVisit(
      AppointmentRequest(appointment: visit, patient: _patient!),
      fromRecord: true,
    );
    await loadPatientData();
  }

  Future<void> onBillTap() async {
    await _dashboard.createBill(patient: _patient);
    await _loadBills();
  }

  Future<void> onDeleteBill(Bill bill) async {
    final confirmed = await showAppConfirm(
      Get.context!,
      title: 'Delete this bill?'.tr,
      message: '@name can no longer open it. This cannot be undone.'.trParams({
        'name': patientName,
      }),
      confirmLabel: 'Delete'.tr,
      destructive: true,
    );
    if (!confirmed) return;
    await handleAsyncOperation(() => _billsRepository.deleteBill(bill));
    _bills = _bills.where((b) => b.id != bill.id).toList();
    update([contentId]);
    AppSnackBar.success(
      title: 'Bill deleted'.tr,
      message: 'The bill was removed.'.tr,
    );
  }

  // --- Plans and exercises ---

  /// Create a plan, or edit [plan].
  Future<void> openPlanForm([TreatmentPlan? plan]) async {
    final saved = await Get.to<TreatmentPlan>(
      () => const TreatmentPlanFormScreen(),
      binding: TreatmentPlanFormBinding(
        patientId: patientId,
        patientName: patientName,
        existingPlan: plan,
      ),
    );
    if (saved == null) return;
    _storePlan(saved);
  }

  void _storePlan(TreatmentPlan plan) {
    final index = _plans.indexWhere((p) => p.id == plan.id);
    _plans = index == -1
        ? [plan, ..._plans]
        : [for (final p in _plans) p.id == plan.id ? plan : p];
    update([contentId]);
  }

  Future<void> onDeletePlan(TreatmentPlan plan) async {
    final confirmed = await showAppConfirm(
      Get.context!,
      title: 'Delete this plan?'.tr,
      message: '"@diagnosis" and its files are removed. This cannot be undone.'
          .trParams({'diagnosis': plan.diagnosis ?? 'Treatment plan'}),
      confirmLabel: 'Delete'.tr,
      destructive: true,
    );
    if (!confirmed) return;
    await handleAsyncOperation(
      () => _patientsRepository.deleteTreatmentPlan(plan.id),
    );
    _plans = _plans.where((p) => p.id != plan.id).toList();
    update([contentId]);
  }

  Future<void> onAssignTap() async {
    final saved = await Get.to<bool>(
      () => const AssignExercisesScreen(),
      binding: AssignExercisesBinding(
        patientId: patientId,
        patientName: patientName,
        planName: activePlan?.diagnosis,
      ),
    );
    if (saved == true) await _loadExercises();
  }

  // --- Documents ---

  Future<void> onAttendanceTap() async {
    final patient = _patient;
    if (patient == null) return;
    await _dashboard.openAttendance(patient: patient);
    await loadPatientData();
  }

  void onCaseReportTap() {
    final patient = _patient;
    if (patient == null) return;
    trackAnalyticsEvent('case_report_opened');
    Get.to(
      () => CaseReportScreen(
        patient: patient,
        visits: _visits,
        plans: _plans,
        exercises: _exercises,
      ),
    );
  }

  void onUploadTap() => onTabChanged(PatientTab.documents.index);

  /// Upload files to the active plan, or to the newest one.
  Future<void> onFilesPicked(List<PendingAttachment> files) async {
    if (_uploadMessage != null) return;
    final plan = activePlan ?? (_plans.isEmpty ? null : _plans.first);
    if (plan == null) {
      final create = await showAppConfirm(
        Get.context!,
        title: 'Make a treatment plan first'.tr,
        message: 'Documents are kept with the treatment plan.'.tr,
        confirmLabel: 'Make a plan'.tr,
      );
      if (create) await openPlanForm();
      return;
    }

    _setUploadMessage(
      'Uploading 0 of @count…'.trParams({'count': '${files.length}'}),
    );
    try {
      final saved = await handleAsyncOperation(() async {
        final uploaded = await _patientsRepository
            .uploadTreatmentPlanAttachments(
              patientId: patientId,
              files: files,
              onFileUploaded: (done, total) => _setUploadMessage(
                'Uploading @done of @total…'.trParams({
                  'done': '$done',
                  'total': '$total',
                }),
              ),
            );
        try {
          return await _patientsRepository.updatePlanAttachments(
            treatmentPlanId: plan.id,
            attachments: [...plan.attachments, ...uploaded],
          );
        } catch (_) {
          await _patientsRepository.deleteTreatmentPlanAttachmentFiles(
            uploaded,
          );
          rethrow;
        }
      }, showLoading: false);
      _storePlan(saved);
      trackAnalyticsEvent(
        'patient_documents_added',
        parameters: {'count': files.length},
      );
    } catch (_) {
      // Already reported by handleAsyncOperation
    } finally {
      _setUploadMessage(null);
    }
  }

  void _setUploadMessage(String? message) {
    _uploadMessage = message;
    if (!isClosed) update([uploadId]);
  }

  Future<void> onRemoveDocument(
    TreatmentPlan plan,
    TreatmentPlanAttachment file,
  ) async {
    final confirmed = await showAppConfirm(
      Get.context!,
      title: 'Delete this file?'.tr,
      message: '@name is removed for you and the patient.'.trParams({
        'name': file.name,
      }),
      confirmLabel: 'Delete'.tr,
      destructive: true,
    );
    if (!confirmed) return;
    await handleAsyncOperation(() async {
      final saved = await _patientsRepository.updatePlanAttachments(
        treatmentPlanId: plan.id,
        attachments: plan.attachments.where((a) => a != file).toList(),
      );
      _storePlan(saved);
      await _patientsRepository.deleteTreatmentPlanAttachmentFiles([file]);
    });
  }

  // --- Patient ---

  Future<void> onEditTap() async {
    final result = await Get.to<PatientFormResult>(
      () => const AddEditPatientScreen(),
      binding: AddEditPatientBinding(patient: _patient),
    );
    if (result == null) return;
    if (result.deleted) {
      Get.back();
      return;
    }
    _patient = result.patient;
    update([contentId]);
  }

  Future<void> onChatTap() async {
    await handleAsyncOperation(() async {
      final conversation = await _chatRepository.getOrCreatePatientConversation(
        patientId,
      );
      final details = await _chatRepository.getConversation(conversation.id);
      navigationService.navigateToRoute(
        DoctorChatConversationScreen.chatConversationScreen,
        arguments: {'conversationId': conversation.id, 'conversation': details},
      );
      trackAnalyticsEvent(
        'chat_started_from_patient_detail',
        parameters: {'conversation_id': conversation.id},
      );
    });
  }

  @override
  void handleNetworkChange(bool isConnected) {
    handleNetworkChangeDefault(isConnected);
    if (isConnected) loadPatientData();
  }
}
