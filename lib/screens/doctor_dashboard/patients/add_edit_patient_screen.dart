import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '/data/base_class/base_screen.dart';
import '/screens/doctor_dashboard/patients/add_edit_patient_controller.dart';
import '/widgets/app_kit.dart';

export '/screens/doctor_dashboard/patients/add_edit_patient_controller.dart'
    show PatientFormResult;

class AddEditPatientScreen extends BaseScreenView<AddEditPatientController> {
  const AddEditPatientScreen({super.key});

  @override
  Widget buildView(BuildContext context) {
    const gap = SizedBox(height: 16);
    return Scaffold(
      appBar: AppPageHeader(
        title: controller.isEditing ? 'Edit patient'.tr : 'Add patient'.tr,
      ),
      body: GetBuilder<AddEditPatientController>(
        id: AddEditPatientController.formId,
        builder: (c) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          children: [
            AppTextField(
              label: 'Full name'.tr,
              controller: c.nameController,
              hint: "Patient's full name".tr,
              errorText: c.nameError,
              textCapitalization: TextCapitalization.words,
              onChanged: c.onTextChanged,
            ),
            gap,
            AppTextField(
              label: 'Mobile number'.tr,
              controller: c.phoneController,
              hint: '98765 43210',
              keyboardType: TextInputType.phone,
            ),
            gap,
            AppTextField(
              label: 'Email (optional)'.tr,
              controller: c.emailController,
              hint: 'name@gmail.com',
              errorText: c.emailError,
              keyboardType: TextInputType.emailAddress,
              onChanged: c.onTextChanged,
            ),
            gap,
            AppField(
              label: 'Gender'.tr,
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final gender in AddEditPatientController.genders)
                    AppChoiceChip(
                      label: gender.capitalizeFirst!.tr,
                      selected: c.gender == gender,
                      onTap: () => c.onGenderChanged(gender),
                    ),
                ],
              ),
            ),
            gap,
            AppTextField(
              label: 'Age'.tr,
              controller: c.ageController,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(3),
              ],
            ),
            gap,
            AppTextField(
              label: 'Address (optional)'.tr,
              controller: c.addressController,
              textCapitalization: TextCapitalization.sentences,
              maxLines: 2,
            ),
            if (c.isEditing) ...[
              const SizedBox(height: 28),
              AppButton(
                'Delete patient'.tr,
                icon: AppIcons.trash,
                style: AppButtonStyle.danger,
                onPressed: c.onDeleteTap,
              ),
            ],
          ],
        ),
      ),
      bottomNavigationBar: GetBuilder<AddEditPatientController>(
        id: AddEditPatientController.savingId,
        builder: (c) => AppBottomBar(
          child: c.isEditing
              ? AppButton('Save'.tr, isLoading: c.isSaving, onPressed: c.onSave)
              : Row(
                  children: [
                    AppButton(
                      'Save'.tr,
                      style: AppButtonStyle.outline,
                      onPressed: c.isSaving ? null : c.onSave,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: AppButton(
                        'Save and book visit'.tr,
                        isLoading: c.isSaving,
                        onPressed: () => c.onSave(bookVisit: true),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
