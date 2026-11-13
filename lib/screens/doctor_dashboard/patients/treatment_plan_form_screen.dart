import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../data/base_class/base_screen.dart';
import '../../../widgets/app_custom_app_bar.dart';
import '../../../widgets/treatment_plan_attachments.dart';
import 'treatment_plan_form_controller.dart';

/// Full-screen form for creating / editing a treatment plan.
class TreatmentPlanFormScreen
    extends BaseScreenView<TreatmentPlanFormController> {
  const TreatmentPlanFormScreen({super.key});

  @override
  Widget buildView(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark
        ? AppColors.backgroundDark
        : AppColors.backgroundLight;
    final textColor = isDark ? Colors.white : const Color(0xFF111518);

    return GetBuilder<TreatmentPlanFormController>(
      id: TreatmentPlanFormController.savingId,
      builder: (controller) {
        final saving = controller.isSaving;
        return PopScope(
          canPop: !saving,
          child: Stack(
            children: [
              Scaffold(
                backgroundColor: bgColor,
                appBar: AppCustomAppBar(
                  title: controller.isEditing
                      ? 'Edit Treatment Plan'
                      : 'Create Treatment Plan',
                  centerTitle: true,
                  leading: IconButton(
                    tooltip: 'Back',
                    icon: Icon(Icons.arrow_back, color: textColor),
                    onPressed: saving
                        ? null
                        : () {
                            HapticFeedback.lightImpact();
                            Get.back();
                          },
                  ),
                ),
                body: SafeArea(
                  bottom: false,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      AppConstants.spacing4,
                      AppConstants.spacing4,
                      AppConstants.spacing4,
                      AppConstants.spacing6,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _Section(
                          title: 'Diagnosis',
                          isDark: isDark,
                          children: [
                            _Field(
                              label: 'Diagnosis',
                              controller: controller.diagnosisController,
                              hint: 'e.g., Lower back pain, ACL injury',
                              isDark: isDark,
                              maxLines: 2,
                            ),
                            _Field(
                              label: 'Medical Conditions (comma-separated)',
                              controller: controller.conditionsController,
                              hint: 'e.g., Hypertension, Diabetes',
                              isDark: isDark,
                            ),
                          ],
                        ),
                        _Section(
                          title: 'Plan',
                          isDark: isDark,
                          children: [
                            _Field(
                              label: 'Treatment Goals',
                              controller: controller.goalsController,
                              hint: 'e.g., Reduce pain, Improve mobility',
                              isDark: isDark,
                              maxLines: 3,
                            ),
                            _Field(
                              label: 'Treatment Plan *',
                              controller: controller.planController,
                              hint:
                                  'Detailed treatment plan including exercises, therapies, etc.',
                              isDark: isDark,
                              maxLines: 8,
                            ),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: _Field(
                                    label: 'Duration (weeks)',
                                    controller: controller.durationController,
                                    hint: 'e.g., 8',
                                    isDark: isDark,
                                    keyboardType: TextInputType.number,
                                  ),
                                ),
                                const SizedBox(width: AppConstants.spacing3),
                                Expanded(
                                  child: _Field(
                                    label: 'Frequency/week',
                                    controller: controller.frequencyController,
                                    hint: 'e.g., 3',
                                    isDark: isDark,
                                    keyboardType: TextInputType.number,
                                  ),
                                ),
                              ],
                            ),
                            _Field(
                              label: 'Notes',
                              controller: controller.notesController,
                              hint: 'Additional notes and observations',
                              isDark: isDark,
                              maxLines: 4,
                            ),
                            if (controller.isEditing)
                              GetBuilder<TreatmentPlanFormController>(
                                id: TreatmentPlanFormController.formId,
                                builder: (c) => _StatusPicker(
                                  value: c.status,
                                  isDark: isDark,
                                  onChanged: c.setStatus,
                                ),
                              ),
                          ],
                        ),
                        _Section(
                          title: 'Records',
                          isDark: isDark,
                          children: [
                            TreatmentPlanAttachmentsEditor(
                              draft: controller.attachmentDraft,
                              isDark: isDark,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                bottomNavigationBar: _BottomBar(
                  isDark: isDark,
                  isEditing: controller.isEditing,
                  saving: saving,
                  onCancel: () => Get.back(),
                  onSave: () {
                    HapticFeedback.lightImpact();
                    FocusScope.of(context).unfocus();
                    controller.save();
                  },
                ),
              ),
              if (saving)
                _SavingOverlay(
                  message: controller.savingMessage,
                  isDark: isDark,
                ),
            ],
          ),
        );
      },
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final bool isDark;
  final List<Widget> children;

  const _Section({
    required this.title,
    required this.isDark,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppConstants.spacing4),
      padding: const EdgeInsets.all(AppConstants.spacing4),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(AppConstants.radiusLarge),
        border: Border.all(
          color: isDark ? Colors.grey.shade800 : Colors.grey.shade200,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: AppConstants.body1Size,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : const Color(0xFF111518),
            ),
          ),
          const SizedBox(height: AppConstants.spacing3),
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const SizedBox(height: AppConstants.spacing4),
            children[i],
          ],
        ],
      ),
    );
  }
}

class _Field extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final String hint;
  final bool isDark;
  final int maxLines;
  final TextInputType? keyboardType;

  const _Field({
    required this.label,
    required this.controller,
    required this.hint,
    required this.isDark,
    this.maxLines = 1,
    this.keyboardType,
  });

  @override
  Widget build(BuildContext context) {
    final borderColor = isDark ? Colors.grey.shade700 : Colors.grey.shade300;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: AppConstants.body2Size,
            fontWeight: FontWeight.w600,
            color: isDark ? Colors.grey.shade300 : Colors.grey.shade700,
          ),
        ),
        const SizedBox(height: AppConstants.spacing2),
        TextField(
          controller: controller,
          maxLines: maxLines,
          keyboardType: keyboardType,
          inputFormatters: keyboardType == TextInputType.number
              ? [FilteringTextInputFormatter.digitsOnly]
              : null,
          textCapitalization: keyboardType == TextInputType.number
              ? TextCapitalization.none
              : TextCapitalization.sentences,
          style: TextStyle(
            color: isDark ? Colors.white : const Color(0xFF111518),
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(
              color: isDark ? Colors.grey.shade600 : Colors.grey.shade400,
            ),
            filled: true,
            fillColor: isDark ? Colors.grey.shade800 : Colors.grey.shade50,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppConstants.radiusMedium),
              borderSide: BorderSide(color: borderColor),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppConstants.radiusMedium),
              borderSide: BorderSide(color: borderColor),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppConstants.radiusMedium),
              borderSide: const BorderSide(color: AppColors.primary, width: 2),
            ),
          ),
        ),
      ],
    );
  }
}

class _StatusPicker extends StatelessWidget {
  final String value;
  final bool isDark;
  final ValueChanged<String> onChanged;

  const _StatusPicker({
    required this.value,
    required this.isDark,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Status',
          style: TextStyle(
            fontSize: AppConstants.body2Size,
            fontWeight: FontWeight.w600,
            color: isDark ? Colors.grey.shade300 : Colors.grey.shade700,
          ),
        ),
        const SizedBox(height: AppConstants.spacing2),
        Wrap(
          spacing: AppConstants.spacing2,
          runSpacing: AppConstants.spacing2,
          children: TreatmentPlanFormController.statuses.map((status) {
            final selected = status == value;
            return ChoiceChip(
              label: Text(status[0].toUpperCase() + status.substring(1)),
              selected: selected,
              onSelected: (_) {
                HapticFeedback.selectionClick();
                onChanged(status);
              },
              selectedColor: AppColors.primary.withValues(alpha: 0.15),
              labelStyle: TextStyle(
                fontWeight: FontWeight.w600,
                color: selected
                    ? AppColors.primary
                    : (isDark ? Colors.grey.shade300 : Colors.grey.shade700),
              ),
              side: BorderSide(
                color: selected
                    ? AppColors.primary
                    : (isDark ? Colors.grey.shade700 : Colors.grey.shade300),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}

class _BottomBar extends StatelessWidget {
  final bool isDark;
  final bool isEditing;
  final bool saving;
  final VoidCallback onCancel;
  final VoidCallback onSave;

  const _BottomBar({
    required this.isDark,
    required this.isEditing,
    required this.saving,
    required this.onCancel,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        AppConstants.spacing4,
        AppConstants.spacing3,
        AppConstants.spacing4,
        AppConstants.spacing3 + MediaQuery.of(context).padding.bottom,
      ),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        border: Border(
          top: BorderSide(
            color: isDark ? Colors.grey.shade800 : Colors.grey.shade200,
          ),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: saving ? null : onCancel,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(
                    AppConstants.radiusMedium,
                  ),
                ),
              ),
              child: const Text('Cancel'),
            ),
          ),
          const SizedBox(width: AppConstants.spacing3),
          Expanded(
            flex: 2,
            child: ElevatedButton(
              onPressed: saving ? null : onSave,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                disabledBackgroundColor: AppColors.primary.withValues(
                  alpha: 0.6,
                ),
                disabledForegroundColor: Colors.white,
                minimumSize: const Size.fromHeight(52),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(
                    AppConstants.radiusMedium,
                  ),
                ),
              ),
              child: saving
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      isEditing ? 'Update Plan' : 'Create Plan',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SavingOverlay extends StatelessWidget {
  final String message;
  final bool isDark;

  const _SavingOverlay({required this.message, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: AbsorbPointer(
        child: Container(
          color: Colors.black54,
          alignment: Alignment.center,
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppConstants.spacing6,
              vertical: AppConstants.spacing5,
            ),
            decoration: BoxDecoration(
              color: isDark ? AppColors.surfaceDark : Colors.white,
              borderRadius: BorderRadius.circular(AppConstants.radiusLarge),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(color: AppColors.primary),
                const SizedBox(height: AppConstants.spacing4),
                Material(
                  type: MaterialType.transparency,
                  child: Text(
                    message,
                    style: TextStyle(
                      fontSize: AppConstants.body1Size,
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white : const Color(0xFF111518),
                    ),
                  ),
                ),
                const SizedBox(height: AppConstants.spacing1),
                Material(
                  type: MaterialType.transparency,
                  child: Text(
                    'Please keep the app open',
                    style: TextStyle(
                      fontSize: AppConstants.captionSize,
                      color: isDark
                          ? Colors.grey.shade400
                          : Colors.grey.shade600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
