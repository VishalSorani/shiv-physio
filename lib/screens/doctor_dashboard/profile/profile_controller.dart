import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '/data/base_class/base_controller.dart';
import '/data/models/user.dart';
import '/data/modules/profile_repository.dart';
import '/widgets/app_snackbar.dart';

/// Doctor and clinic details that patients see in their app.
class DoctorProfileController extends BaseController {
  static const String contentId = 'doctor_profile_content';
  static const String photoId = 'doctor_profile_photo';
  static const String savingId = 'doctor_profile_saving';

  final ProfileRepository _profileRepository;

  DoctorProfileController(this._profileRepository);

  final nameController = TextEditingController();
  final titleController = TextEditingController();
  final qualificationsController = TextEditingController();
  final specializationsController = TextEditingController();
  final experienceController = TextEditingController();
  final feeController = TextEditingController();
  final clinicNameController = TextEditingController();
  final clinicAddressController = TextEditingController();
  final phoneController = TextEditingController();

  User? _doctor;
  String get email => _doctor?.email ?? '';

  String? _avatarUrl;
  String? get avatarUrl => _avatarUrl;
  bool _isUploadingPhoto = false;
  bool get isUploadingPhoto => _isUploadingPhoto;

  bool _isLoading = true;
  @override
  bool get isLoading => _isLoading;
  bool _failed = false;
  bool get failed => _failed;
  bool _isSaving = false;
  bool get isSaving => _isSaving;

  @override
  void onInit() {
    super.onInit();
    trackScreenView('doctor_profile_screen');
    load();
  }

  @override
  void onClose() {
    for (final c in [
      nameController,
      titleController,
      qualificationsController,
      specializationsController,
      experienceController,
      feeController,
      clinicNameController,
      clinicAddressController,
      phoneController,
    ]) {
      c.dispose();
    }
    super.onClose();
  }

  Future<void> load() async {
    _isLoading = true;
    _failed = false;
    update([contentId, savingId]);
    try {
      final profile = await _profileRepository.getDoctorProfile();
      if (isClosed) return;
      final doctor = profile == null ? null : User.fromJson(profile);
      _doctor = doctor;
      _avatarUrl = doctor?.avatarUrl;
      nameController.text = doctor?.fullName ?? '';
      titleController.text = doctor?.title ?? '';
      qualificationsController.text = doctor?.qualifications ?? '';
      specializationsController.text = doctor?.specializations ?? '';
      experienceController.text = doctor?.yearsOfExperience?.toString() ?? '';
      feeController.text = doctor?.consultationFee?.toString() ?? '';
      clinicNameController.text = doctor?.clinicName ?? '';
      clinicAddressController.text = doctor?.clinicAddress ?? '';
      phoneController.text = doctor?.phone ?? '';
      _failed = doctor == null;
    } catch (_) {
      _failed = true; // Logged by the repository
    }
    _isLoading = false;
    if (!isClosed) update([contentId, savingId]);
  }

  static String? _valueOf(TextEditingController controller) {
    final value = controller.text.trim();
    return value.isEmpty ? null : value;
  }

  Future<void> _store() => _profileRepository.saveDoctorProfile(
    fullName: nameController.text.trim(),
    avatarUrl: _avatarUrl,
    email: _doctor?.email,
    phone: _valueOf(phoneController),
    title: _valueOf(titleController),
    qualifications: _valueOf(qualificationsController),
    specializations: _valueOf(specializationsController),
    yearsOfExperience: int.tryParse(experienceController.text.trim()),
    clinicName: _valueOf(clinicNameController),
    clinicAddress: _valueOf(clinicAddressController),
    consultationFee: int.tryParse(feeController.text.trim()),
  );

  Future<void> onSave() async {
    if (_isSaving) return;
    if (nameController.text.trim().isEmpty) {
      AppSnackBar.error(
        title: 'Name missing'.tr,
        message: "Enter the doctor's name.".tr,
      );
      return;
    }
    _isSaving = true;
    update([savingId]);
    try {
      await handleAsyncOperation(_store, showLoading: false);
      trackAnalyticsEvent('doctor_profile_saved');
      Get.back();
      AppSnackBar.success(
        title: 'Profile saved'.tr,
        message: 'Patients now see the new details.'.tr,
      );
    } catch (_) {
      // Already reported by handleAsyncOperation
      _isSaving = false;
      update([savingId]);
    }
  }

  /// Pick and upload a new photo. It is stored with the rest on save.
  Future<void> onPhotoTap() async {
    if (_isUploadingPhoto) return;
    final XFile? photo;
    try {
      photo = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 800,
        maxHeight: 800,
      );
    } catch (_) {
      AppSnackBar.error(
        title: 'Could not open your photos'.tr,
        message: 'Allow access to photos, then try again.'.tr,
      );
      return;
    }
    if (photo == null) return;
    final file = File(photo.path);
    _isUploadingPhoto = true;
    update([photoId]);
    try {
      _avatarUrl = await handleAsyncOperation(
        () => _profileRepository.uploadProfilePhoto(file),
        showLoading: false,
      );
    } catch (_) {
      // Already reported by handleAsyncOperation
    } finally {
      _isUploadingPhoto = false;
      if (!isClosed) update([photoId]);
    }
  }

  @override
  void handleNetworkChange(bool isConnected) {
    handleNetworkChangeDefault(isConnected);
    if (isConnected && _failed) load();
  }
}
