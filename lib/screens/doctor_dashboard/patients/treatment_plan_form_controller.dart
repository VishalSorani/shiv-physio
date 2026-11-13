import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../data/base_class/base_controller.dart';
import '../../../data/models/treatment_plan.dart';
import '../../../data/models/treatment_plan_attachment.dart';
import '../../../data/modules/patients_repository.dart';
import '../../../widgets/app_snackbar.dart';
import '../../../widgets/treatment_plan_attachments.dart';

/// Create / edit a patient's treatment plan, including photo and document
/// attachments. Returns the saved [TreatmentPlan] via `Get.back(result:)`.
class TreatmentPlanFormController extends BaseController {
  static const String formId = 'treatment_plan_form';
  static const String savingId = 'treatment_plan_saving';

  static const List<String> statuses = [
    'active',
    'completed',
    'paused',
    'cancelled',
  ];

  final PatientsRepository _patientsRepository;
  final String patientId;
  final TreatmentPlan? existingPlan;

  TreatmentPlanFormController(
    this._patientsRepository, {
    required this.patientId,
    this.existingPlan,
  });

  bool get isEditing => existingPlan != null;

  late final TextEditingController diagnosisController;
  late final TextEditingController conditionsController;
  late final TextEditingController goalsController;
  late final TextEditingController planController;
  late final TextEditingController durationController;
  late final TextEditingController frequencyController;
  late final TextEditingController notesController;
  late final AttachmentDraft attachmentDraft;

  String _status = 'active';
  String get status => _status;

  bool _isSaving = false;
  bool get isSaving => _isSaving;

  String _savingMessage = '';
  String get savingMessage => _savingMessage;

  @override
  void onInit() {
    super.onInit();
    final plan = existingPlan;
    diagnosisController = TextEditingController(text: plan?.diagnosis ?? '');
    conditionsController = TextEditingController(
      text: plan?.medicalConditions?.join(', ') ?? '',
    );
    goalsController = TextEditingController(text: plan?.treatmentGoals ?? '');
    planController = TextEditingController(text: plan?.treatmentPlan ?? '');
    durationController = TextEditingController(
      text: plan?.durationWeeks?.toString() ?? '',
    );
    frequencyController = TextEditingController(
      text: plan?.frequencyPerWeek?.toString() ?? '',
    );
    notesController = TextEditingController(text: plan?.notes ?? '');
    attachmentDraft = AttachmentDraft(plan?.attachments ?? []);
    _status = plan?.status ?? 'active';
  }

  @override
  void onClose() {
    diagnosisController.dispose();
    conditionsController.dispose();
    goalsController.dispose();
    planController.dispose();
    durationController.dispose();
    frequencyController.dispose();
    notesController.dispose();
    super.onClose();
  }

  @override
  void handleNetworkChange(bool isConnected) {
    // ignore: discarded_futures
    handleNetworkChangeDefault(isConnected);
  }

  void setStatus(String value) {
    _status = value;
    update([formId]);
  }

  void _setSaving(bool saving, [String message = '']) {
    _isSaving = saving;
    _savingMessage = message;
    update([savingId]);
  }

  String? _textOrNull(TextEditingController c) {
    final value = c.text.trim();
    return value.isEmpty ? null : value;
  }

  int? _intOrNull(TextEditingController c) => int.tryParse(c.text.trim());

  Future<void> save() async {
    if (_isSaving) return;

    if (planController.text.trim().isEmpty) {
      AppSnackBar.error(
        title: 'Missing details',
        message: 'Treatment plan is required',
      );
      return;
    }

    final conditions = conditionsController.text
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    final newFiles = List<PendingAttachment>.of(attachmentDraft.pending);
    final kept = List<TreatmentPlanAttachment>.of(attachmentDraft.kept);

    _setSaving(
      true,
      newFiles.isEmpty ? 'Saving plan…' : 'Uploading 0 of ${newFiles.length}…',
    );

    try {
      final saved = await handleAsyncOperation(() async {
        final uploaded = newFiles.isEmpty
            ? <TreatmentPlanAttachment>[]
            : await _patientsRepository.uploadTreatmentPlanAttachments(
                patientId: patientId,
                files: newFiles,
                onFileUploaded: (done, total) =>
                    _setSaving(true, 'Uploading $done of $total…'),
              );

        _setSaving(true, 'Saving plan…');

        final TreatmentPlan plan;
        try {
          if (isEditing) {
            plan = await _patientsRepository.updateTreatmentPlan(
              treatmentPlanId: existingPlan!.id,
              diagnosis: _textOrNull(diagnosisController),
              medicalConditions: conditions.isEmpty ? null : conditions,
              treatmentGoals: _textOrNull(goalsController),
              treatmentPlan: planController.text.trim(),
              durationWeeks: _intOrNull(durationController),
              frequencyPerWeek: _intOrNull(frequencyController),
              notes: _textOrNull(notesController),
              status: _status,
              attachments: [...kept, ...uploaded],
            );
          } else {
            plan = await _patientsRepository.createTreatmentPlan(
              patientId: patientId,
              diagnosis: _textOrNull(diagnosisController),
              medicalConditions: conditions.isEmpty ? null : conditions,
              treatmentGoals: _textOrNull(goalsController),
              treatmentPlan: planController.text.trim(),
              durationWeeks: _intOrNull(durationController),
              frequencyPerWeek: _intOrNull(frequencyController),
              notes: _textOrNull(notesController),
              attachments: uploaded,
            );
          }
        } catch (_) {
          await _patientsRepository.deleteTreatmentPlanAttachmentFiles(
            uploaded,
          );
          rethrow;
        }

        // Remove files the doctor took off the plan
        if (isEditing) {
          final keptUrls = kept.map((a) => a.url).toSet();
          final removed = existingPlan!.attachments
              .where((a) => !keptUrls.contains(a.url))
              .toList();
          if (removed.isNotEmpty) {
            await _patientsRepository.deleteTreatmentPlanAttachmentFiles(
              removed,
            );
          }
        }
        return plan;
      }, showLoading: false);

      _setSaving(false);
      trackAnalyticsEvent(
        isEditing ? 'treatment_plan_updated' : 'treatment_plan_created',
        parameters: {'attachments': saved.attachments.length},
      );
      Get.back(result: saved);
      AppSnackBar.success(
        title: isEditing ? 'Plan updated' : 'Plan created',
        message: 'Treatment plan saved successfully',
      );
    } catch (_) {
      // Error already shown by handleAsyncOperation; keep the form as is.
      _setSaving(false);
    }
  }
}
