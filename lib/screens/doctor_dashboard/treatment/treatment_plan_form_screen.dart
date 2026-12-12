import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '/data/base_class/base_screen.dart';
import '/data/models/treatment_plan.dart';
import '/data/modules/patients_repository.dart';
import '/screens/doctor_dashboard/treatment/treatment_plan_form_controller.dart';
import '/widgets/app_attachments.dart';
import '/widgets/app_kit.dart';

class TreatmentPlanFormBinding extends Bindings {
  final String patientId;
  final String patientName;
  final TreatmentPlan? existingPlan;

  TreatmentPlanFormBinding({
    required this.patientId,
    required this.patientName,
    this.existingPlan,
  });

  @override
  void dependencies() {
    Get.put<TreatmentPlanFormController>(
      TreatmentPlanFormController(
        Get.find<PatientsRepository>(),
        patientId: patientId,
        patientName: patientName,
        existingPlan: existingPlan,
      ),
    );
  }
}

class TreatmentPlanFormScreen
    extends BaseScreenView<TreatmentPlanFormController> {
  const TreatmentPlanFormScreen({super.key});

  @override
  Widget buildView(BuildContext context) {
    final digits = [
      FilteringTextInputFormatter.digitsOnly,
      LengthLimitingTextInputFormatter(2),
    ];
    const gap = SizedBox(height: 16);
    return Scaffold(
      appBar: AppPageHeader(
        title: controller.isEditing ? 'Edit plan'.tr : 'New treatment plan'.tr,
        subtitle: controller.patientName,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          GetBuilder<TreatmentPlanFormController>(
            id: TreatmentPlanFormController.formId,
            builder: (c) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (c.isEditing) ...[
                  AppField(
                    label: 'Status'.tr,
                    child: AppChipRow(
                      labels: [
                        for (final s in TreatmentPlanFormController.statuses)
                          s.capitalizeFirst!.tr,
                      ],
                      selectedIndex: TreatmentPlanFormController.statuses
                          .indexOf(c.status),
                      onChanged: c.onStatusChanged,
                    ),
                  ),
                  gap,
                ],
                AppTextField(
                  label: 'Diagnosis'.tr,
                  controller: c.diagnosisController,
                  hint: 'For example: left knee, patellofemoral pain'.tr,
                  errorText: c.diagnosisError,
                  textCapitalization: TextCapitalization.sentences,
                  onChanged: c.onTextChanged,
                ),
                gap,
                AppTextField(
                  label: 'Treatment'.tr,
                  controller: c.planController,
                  hint: 'Manual therapy, TENS, strengthening'.tr,
                  errorText: c.planError,
                  textCapitalization: TextCapitalization.sentences,
                  maxLines: 3,
                  onChanged: c.onTextChanged,
                ),
              ],
            ),
          ),
          gap,
          AppTextField(
            label: 'Goal (optional)'.tr,
            controller: controller.goalsController,
            hint: 'Climb stairs without pain in 4 weeks'.tr,
            textCapitalization: TextCapitalization.sentences,
            maxLines: 2,
          ),
          gap,
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: AppTextField(
                  label: 'Sessions a week'.tr,
                  controller: controller.frequencyController,
                  hint: '3',
                  keyboardType: TextInputType.number,
                  inputFormatters: digits,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: AppTextField(
                  label: 'Number of weeks'.tr,
                  controller: controller.durationController,
                  hint: '4',
                  keyboardType: TextInputType.number,
                  inputFormatters: digits,
                ),
              ),
            ],
          ),
          gap,
          AppTextField(
            label: 'Medical history (optional)'.tr,
            controller: controller.conditionsController,
            hint: 'Diabetes, high blood pressure'.tr,
            helper: 'Separate with commas.'.tr,
            textCapitalization: TextCapitalization.sentences,
          ),
          gap,
          AppTextField(
            label: 'Your notes (optional)'.tr,
            controller: controller.notesController,
            textCapitalization: TextCapitalization.sentences,
            maxLines: 3,
          ),
          const SizedBox(height: 20),
          AppSectionTitle('Documents'.tr),
          const SizedBox(height: 10),
          AppFilePickButtons(onPicked: controller.onFilesPicked),
          const SizedBox(height: 12),
          GetBuilder<TreatmentPlanFormController>(
            id: TreatmentPlanFormController.filesId,
            builder: (c) => AppAttachmentDraftGrid(
              draft: c.files,
              onChanged: c.onFilesChanged,
            ),
          ),
        ],
      ),
      bottomNavigationBar: GetBuilder<TreatmentPlanFormController>(
        id: TreatmentPlanFormController.savingId,
        builder: (c) => AppBottomBar(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (c.savingMessage.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    c.savingMessage,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.muted,
                    ),
                  ),
                ),
              AppButton(
                'Save plan'.tr,
                isLoading: c.isSaving,
                onPressed: c.save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
