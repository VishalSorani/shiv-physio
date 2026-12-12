import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '/data/base_class/base_controller.dart';
import '/data/models/user.dart';
import '/data/modules/patients_repository.dart';
import '/widgets/app_kit.dart';
import '/widgets/app_snackbar.dart';

/// What happened on the patient form.
class PatientFormResult {
  final User patient;
  final bool bookVisit;
  final bool deleted;

  const PatientFormResult(
    this.patient, {
    this.bookVisit = false,
    this.deleted = false,
  });
}

class AddEditPatientController extends BaseController {
  static const String formId = 'patient_form';
  static const String savingId = 'patient_form_saving';

  static const List<String> genders = ['male', 'female', 'other'];

  final PatientsRepository _patientsRepository;
  final User? existingPatient;

  AddEditPatientController(this._patientsRepository, {this.existingPatient});

  bool get isEditing => existingPatient != null;

  late final TextEditingController nameController = TextEditingController(
    text: existingPatient?.fullName,
  );
  late final TextEditingController emailController = TextEditingController(
    text: existingPatient?.email,
  );
  late final TextEditingController phoneController = TextEditingController(
    text: existingPatient?.phone,
  );
  late final TextEditingController ageController = TextEditingController(
    text: existingPatient?.age?.toString(),
  );
  late final TextEditingController addressController = TextEditingController(
    text: existingPatient?.address,
  );

  late String? _gender = existingPatient?.gender;
  String? get gender => _gender;

  bool _showErrors = false;
  String? get nameError => _showErrors && nameController.text.trim().isEmpty
      ? "Enter the patient's name".tr
      : null;
  String? get emailError {
    final email = emailController.text.trim();
    return _showErrors && email.isNotEmpty && !GetUtils.isEmail(email)
        ? 'Check the email address'.tr
        : null;
  }

  bool _isSaving = false;
  bool get isSaving => _isSaving;

  @override
  void onClose() {
    for (final c in [
      nameController,
      emailController,
      phoneController,
      ageController,
      addressController,
    ]) {
      c.dispose();
    }
    super.onClose();
  }

  void onGenderChanged(String value) {
    _gender = _gender == value ? null : value;
    update([formId]);
  }

  void onTextChanged(String _) {
    if (_showErrors) update([formId]);
  }

  static String? _valueOf(TextEditingController controller) {
    final value = controller.text.trim();
    return value.isEmpty ? null : value;
  }

  Future<void> onSave({bool bookVisit = false}) async {
    if (_isSaving) return;
    _showErrors = true;
    update([formId]);
    if (nameError != null || emailError != null) return;

    _setSaving(true);
    try {
      final name = nameController.text.trim();
      final age = int.tryParse(ageController.text.trim());
      final saved = await handleAsyncOperation(
        () => isEditing
            ? _patientsRepository.updatePatient(
                patientId: existingPatient!.id,
                fullName: name,
                email: _valueOf(emailController),
                phone: _valueOf(phoneController),
                age: age,
                gender: _gender,
                address: _valueOf(addressController),
              )
            : _patientsRepository.createPatient(
                fullName: name,
                email: _valueOf(emailController),
                phone: _valueOf(phoneController),
                age: age,
                gender: _gender,
                address: _valueOf(addressController),
              ),
        showLoading: false,
      );
      trackAnalyticsEvent(isEditing ? 'patient_updated' : 'patient_created');
      Get.back(result: PatientFormResult(saved, bookVisit: bookVisit));
      AppSnackBar.success(
        title: isEditing ? 'Patient updated'.tr : 'Patient added'.tr,
        message: name,
      );
    } catch (_) {
      // Already reported by handleAsyncOperation
      _setSaving(false);
    }
  }

  Future<void> onDeleteTap() async {
    final patient = existingPatient!;
    final name = patient.fullName ?? 'This patient'.tr;
    final confirmed = await showAppConfirm(
      Get.context!,
      title: 'Delete this patient?'.tr,
      message:
          '@name is removed with all visits, plans, files and bills. This cannot be undone.'
              .trParams({'name': name}),
      confirmLabel: 'Delete'.tr,
      destructive: true,
    );
    if (!confirmed) return;
    await handleAsyncOperation(
      () => _patientsRepository.deletePatient(patient.id),
    );
    trackAnalyticsEvent('patient_deleted');
    Get.back(result: PatientFormResult(patient, deleted: true));
    AppSnackBar.success(
      title: 'Patient deleted'.tr,
      message: '@name has been removed.'.trParams({'name': name}),
    );
  }

  void _setSaving(bool saving) {
    _isSaving = saving;
    if (!isClosed) update([savingId]);
  }

  @override
  void handleNetworkChange(bool isConnected) =>
      handleNetworkChangeDefault(isConnected);
}
