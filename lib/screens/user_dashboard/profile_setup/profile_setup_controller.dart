import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '/data/base_class/base_controller.dart';
import '/data/modules/profile_repository.dart';
import '/data/service/storage_service.dart';
import '/screens/user_dashboard/home/home_controller.dart';
import '/screens/user_dashboard/profile/profile_controller.dart';
import '/screens/user_dashboard/user_dashboard_screen.dart';
import '/widgets/app_snackbar.dart';

/// Patient details form. Used once after the first sign-in ("About you") and
/// later from the profile tab ("Personal details").
class ProfileSetupController extends BaseController {
  static const String formId = 'profile_setup_form';
  static const String buttonId = 'profile_setup_button';

  static const List<String> genders = ['male', 'female', 'other'];

  final StorageService _storageService;
  final ProfileRepository _profileRepository;

  ProfileSetupController(this._storageService, this._profileRepository);

  final TextEditingController nameController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController ageController = TextEditingController();
  final TextEditingController addressController = TextEditingController();

  String get email => _storageService.getUser()?.email ?? '';

  String? _avatarUrl;
  String? get avatarUrl => _avatarUrl;

  String? _gender;
  String? get gender => _gender;

  bool _consent = false;
  bool get consent => _consent;

  bool _isSaving = false;
  bool get isSaving => _isSaving;

  @override
  void onInit() {
    super.onInit();
    trackScreenView('user_details_screen');
    final user = _storageService.getUser();
    nameController.text = user?.fullName ?? '';
    phoneController.text = user?.phone ?? '';
    ageController.text = user?.age?.toString() ?? '';
    addressController.text = user?.address ?? '';
    _avatarUrl = user?.avatarUrl;
    _gender = user?.gender?.toLowerCase();
  }

  @override
  void onClose() {
    nameController.dispose();
    phoneController.dispose();
    ageController.dispose();
    addressController.dispose();
    super.onClose();
  }

  void onGenderChanged(String value) {
    _gender = value;
    update([formId]);
  }

  void onConsentChanged() {
    _consent = !_consent;
    update([formId, buttonId]);
  }

  Future<void> onPhotoTap() async {
    final image = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
      maxWidth: 800,
      maxHeight: 800,
    );
    if (image == null) return;
    _avatarUrl = await handleAsyncOperation(
      () => _profileRepository.uploadProfilePhoto(File(image.path)),
    );
    update([formId]);
  }

  /// First sign-in: save, then open the app.
  Future<void> onContinue() async {
    if (!_consent) {
      AppSnackBar.error(
        title: 'Consent needed'.tr,
        message: 'Please agree to the clinic storing your health records.'.tr,
      );
      return;
    }
    if (await _save()) {
      navigationService.offAllToRoute(
        UserDashboardScreen.userDashboardScreen,
        requireNetwork: false,
      );
    }
  }

  /// Profile tab: save, then go back.
  Future<void> onSave() async {
    if (!await _save()) return;
    Get.find<ProfileController>().refreshProfile();
    Get.find<HomeController>().onProfileUpdated();
    Get.back();
    AppSnackBar.success(
      title: 'Saved'.tr,
      message: 'Your details are updated.'.tr,
    );
  }

  Future<bool> _save() async {
    if (_isSaving) return false;
    final name = nameController.text.trim();
    final phone = phoneController.text.trim();
    final digits = phone.replaceAll(RegExp(r'\D'), '');
    final ageText = ageController.text.trim();
    final age = int.tryParse(ageText);

    final error = name.isEmpty
        ? 'Please enter your name.'.tr
        : digits.length < 10
        ? 'Please enter a 10-digit mobile number.'.tr
        : ageText.isNotEmpty && (age == null || age < 1 || age > 120)
        ? 'Please enter a valid age.'.tr
        : null;
    if (error != null) {
      AppSnackBar.error(title: 'Check your details'.tr, message: error);
      return false;
    }

    _isSaving = true;
    update([buttonId]);
    try {
      await handleAsyncOperation(
        () => _profileRepository.savePatientDetails(
          fullName: name,
          phone: phone,
          age: age,
          gender: _gender,
          address: addressController.text.trim(),
          avatarUrl: _avatarUrl,
        ),
        showLoading: false,
      );
      return true;
    } catch (_) {
      return false; // Already reported by handleAsyncOperation
    } finally {
      _isSaving = false;
      update([buttonId]);
    }
  }

  @override
  void handleNetworkChange(bool isConnected) =>
      handleNetworkChangeDefault(isConnected);
}
