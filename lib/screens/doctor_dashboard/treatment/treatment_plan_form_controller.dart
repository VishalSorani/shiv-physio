import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '/data/base_class/base_controller.dart';
import '/data/models/treatment_plan.dart';
import '/data/models/treatment_plan_attachment.dart';
import '/data/modules/patients_repository.dart';
import '/widgets/app_attachments.dart';
import '/widgets/app_snackbar.dart';

/// Creates or edits a treatment plan and its files. Returns the saved
/// [TreatmentPlan] to the page that opened it.
class TreatmentPlanFormController extends BaseController {
  static const String formId = 'treatment_plan_form';
  static const String filesId = 'treatment_plan_files';
  static const String savingId = 'treatment_plan_saving';

  static const List<String> statuses = [
    'active',
    'completed',
    'paused',
    'cancelled',
  ];

  final PatientsRepository _patientsRepository;
  final String patientId;
  final String patientName;
  final TreatmentPlan? existingPlan;

  TreatmentPlanFormController(
    this._patientsRepository, {
    required this.patientId,
    required this.patientName,
    this.existingPlan,
  });

  bool get isEditing => existingPlan != null;

  late final TextEditingController diagnosisController = _text(
    existingPlan?.diagnosis,
  );
  late final TextEditingController conditionsController = _text(
    existingPlan?.medicalConditions?.join(', '),
  );
  late final TextEditingController goalsController = _text(
    existingPlan?.treatmentGoals,
  );
  late final TextEditingController planController = _text(
    existingPlan?.treatmentPlan,
  );
  late final TextEditingController durationController = _text(
    existingPlan?.durationWeeks?.toString(),
  );
  late final TextEditingController frequencyController = _text(
    existingPlan?.frequencyPerWeek?.toString(),
  );
  late final TextEditingController notesController = _text(existingPlan?.notes);
  late final AttachmentDraft files = AttachmentDraft(
    existingPlan?.attachments ?? [],
  );

  final List<TextEditingController> _controllers = [];
  TextEditingController _text(String? value) {
    final controller = TextEditingController(text: value ?? '');
    _controllers.add(controller);
    return controller;
  }

  late String _status = existingPlan?.status ?? 'active';
  String get status => _status;

  bool _showErrors = false;
  String? get diagnosisError =>
      _showErrors && diagnosisController.text.trim().isEmpty
      ? 'Enter the diagnosis'.tr
      : null;
  String? get planError => _showErrors && planController.text.trim().isEmpty
      ? 'Describe the treatment'.tr
      : null;

  bool _isSaving = false;
  bool get isSaving => _isSaving;

  /// "Uploading 1 of 3…" while files are being sent.
  String _savingMessage = '';
  String get savingMessage => _savingMessage;

  @override
  void onClose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    super.onClose();
  }

  void onStatusChanged(int index) {
    _status = statuses[index];
    update([formId]);
  }

  void onFilesPicked(List<PendingAttachment> picked) {
    files.pending.addAll(picked);
    update([filesId]);
  }

  void onFilesChanged() => update([filesId]);

  /// Clears an error as soon as the doctor types.
  void onTextChanged(String _) {
    if (_showErrors) update([formId]);
  }

  void _setSaving(bool saving, [String message = '']) {
    _isSaving = saving;
    _savingMessage = message;
    if (!isClosed) update([savingId]);
  }

  static String? _valueOf(TextEditingController controller) {
    final value = controller.text.trim();
    return value.isEmpty ? null : value;
  }

  Future<void> save() async {
    if (_isSaving) return;
    final diagnosis = _valueOf(diagnosisController);
    final treatment = _valueOf(planController);
    if (diagnosis == null || treatment == null) {
      _showErrors = true;
      update([formId]);
      return;
    }

    final conditions = conditionsController.text
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    final newFiles = List.of(files.pending);
    final kept = List.of(files.kept);

    _setSaving(true);
    try {
      final saved = await handleAsyncOperation(() async {
        final uploaded = newFiles.isEmpty
            ? <TreatmentPlanAttachment>[]
            : await _patientsRepository.uploadTreatmentPlanAttachments(
                patientId: patientId,
                files: newFiles,
                onFileUploaded: (done, total) => _setSaving(
                  true,
                  'Uploading @done of @total…'.trParams({
                    'done': '$done',
                    'total': '$total',
                  }),
                ),
              );
        _setSaving(true);

        final TreatmentPlan plan;
        try {
          plan = isEditing
              ? await _patientsRepository.updateTreatmentPlan(
                  treatmentPlanId: existingPlan!.id,
                  diagnosis: diagnosis,
                  medicalConditions: conditions.isEmpty ? null : conditions,
                  treatmentGoals: _valueOf(goalsController),
                  treatmentPlan: treatment,
                  durationWeeks: int.tryParse(durationController.text),
                  frequencyPerWeek: int.tryParse(frequencyController.text),
                  notes: _valueOf(notesController),
                  status: _status,
                  attachments: [...kept, ...uploaded],
                )
              : await _patientsRepository.createTreatmentPlan(
                  patientId: patientId,
                  diagnosis: diagnosis,
                  medicalConditions: conditions.isEmpty ? null : conditions,
                  treatmentGoals: _valueOf(goalsController),
                  treatmentPlan: treatment,
                  durationWeeks: int.tryParse(durationController.text),
                  frequencyPerWeek: int.tryParse(frequencyController.text),
                  notes: _valueOf(notesController),
                  attachments: uploaded,
                );
        } catch (_) {
          await _patientsRepository.deleteTreatmentPlanAttachmentFiles(
            uploaded,
          );
          rethrow;
        }

        // Files the doctor took off the plan
        final removed = [
          for (final file in existingPlan?.attachments ?? const [])
            if (!kept.contains(file)) file as TreatmentPlanAttachment,
        ];
        if (removed.isNotEmpty) {
          await _patientsRepository.deleteTreatmentPlanAttachmentFiles(removed);
        }
        return plan;
      }, showLoading: false);

      trackAnalyticsEvent(
        isEditing ? 'treatment_plan_updated' : 'treatment_plan_created',
        parameters: {'attachments': saved.attachments.length},
      );
      Get.back(result: saved);
      AppSnackBar.success(
        title: 'Plan saved'.tr,
        message: '@name can see it in their app.'.trParams({
          'name': patientName,
        }),
      );
    } catch (_) {
      // Already reported by handleAsyncOperation; the form stays as it is
      _setSaving(false);
    }
  }

  @override
  void handleNetworkChange(bool isConnected) =>
      handleNetworkChangeDefault(isConnected);
}
