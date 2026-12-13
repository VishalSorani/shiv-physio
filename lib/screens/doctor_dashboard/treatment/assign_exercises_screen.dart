import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '/data/base_class/base_screen.dart';
import '/data/models/exercise.dart';
import '/data/modules/content_repository.dart';
import '/data/modules/exercise_repository.dart';
import '/screens/doctor_dashboard/treatment/assign_exercises_controller.dart';
import '/widgets/app_exercise_thumb.dart';
import '/widgets/app_kit.dart';
import '/pose_coach/coach_exercise.dart';
import '/pose_coach/coach_screen.dart';

class AssignExercisesBinding extends Bindings {
  final String patientId;
  final String patientName;
  final String? planName;

  AssignExercisesBinding({
    required this.patientId,
    required this.patientName,
    this.planName,
  });

  @override
  void dependencies() {
    Get.put<AssignExercisesController>(
      AssignExercisesController(
        Get.find<ExerciseRepository>(),
        Get.find<ContentRepository>(),
        patientId: patientId,
        patientName: patientName,
        planName: planName,
      ),
    );
  }
}

class AssignExercisesScreen extends BaseScreenView<AssignExercisesController> {
  const AssignExercisesScreen({super.key});

  @override
  Widget buildView(BuildContext context) {
    final plan = controller.planName?.trim() ?? '';
    return Scaffold(
      appBar: AppPageHeader(
        title: 'Assign exercises'.tr,
        subtitle: [
          'For @name'.trParams({'name': controller.patientName}),
          if (plan.isNotEmpty) plan,
        ].join(' · '),
      ),
      body: GetBuilder<AssignExercisesController>(
        id: AssignExercisesController.contentId,
        builder: (c) {
          if (c.isLoading) return const AppLoading();
          if (c.failed) {
            return AppEmptyState(
              title: 'Could not load the exercises'.tr,
              message: 'Check your internet connection and try again.'.tr,
              actionLabel: 'Try again'.tr,
              onAction: c.load,
            );
          }
          final date = DateFormat('d MMM y');
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            children: [
              if (c.drafts.isEmpty)
                AppEmptyState(
                  compact: true,
                  icon: AppIcons.pulse,
                  title: 'No exercises yet'.tr,
                  message:
                      'Add one from the library and set how often to do it.'.tr,
                ),
              for (final draft in c.drafts) ...[
                _ExerciseCard(controller: c, draft: draft),
                const SizedBox(height: 10),
              ],
              AppButton(
                'Add exercise'.tr,
                icon: AppIcons.plus,
                height: 48,
                style: AppButtonStyle.outline,
                onPressed: c.onAddTap,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: AppPickerField(
                      label: 'Start'.tr,
                      value: date.format(c.startDate),
                      hint: '',
                      icon: AppIcons.calendar,
                      onTap: c.pickStartDate,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: AppPickerField(
                      label: 'End (optional)'.tr,
                      value: c.endDate == null ? null : date.format(c.endDate!),
                      hint: 'No end'.tr,
                      icon: AppIcons.calendar,
                      onTap: c.pickEndDate,
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: GetBuilder<AssignExercisesController>(
        id: AssignExercisesController.savingId,
        builder: (c) => AppBottomBar(
          child: AppButton(
            'Assign to @name'.trParams({'name': c.firstName}),
            isLoading: c.isSaving,
            onPressed: c.canSave && !c.isLoading ? c.onSave : null,
          ),
        ),
      ),
    );
  }
}

class _ExerciseCard extends StatelessWidget {
  final AssignExercisesController controller;
  final ExerciseDraft draft;

  const _ExerciseCard({required this.controller, required this.draft});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final demo = c.demoOf(draft);
    final note = draft.note.trim();
    return AppCard(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppExerciseThumb(demo: demo, size: 44),
              const SizedBox(width: 12),
              Expanded(
                child: AppTappable(
                  onTap: () => c.onEditTap(draft),
                  child: Text(
                    draft.name.isEmpty ? 'New exercise'.tr : draft.name.tr,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                ),
              ),
              if (CoachExercise.forName(draft.name) case final coach?)
                AppIconButton(
                  AppIcons.camera,
                  tooltip: 'Try @name with the camera'.trParams({
                    'name': draft.name.tr,
                  }),
                  iconSize: 18,
                  color: AppColors.primary,
                  onTap: () => CoachScreen.open(
                    exercise: coach,
                    title: draft.name,
                    sets: draft.sets,
                    reps: draft.reps,
                    holdSeconds: draft.holdSeconds,
                  ),
                ),
              AppIconButton(
                AppIcons.edit,
                tooltip: 'Edit @name'.trParams({'name': draft.name.tr}),
                iconSize: 18,
                color: AppColors.muted,
                onTap: () => c.onEditTap(draft),
              ),
              AppIconButton(
                AppIcons.close,
                tooltip: 'Remove @name'.trParams({'name': draft.name.tr}),
                color: AppColors.muted,
                onTap: () => c.onRemoveTap(draft),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _dose('SETS'.tr, '${draft.sets}', () => c.pickSets(draft)),
              const SizedBox(width: 6),
              _dose('REPS'.tr, '${draft.reps}', () => c.pickReps(draft)),
              const SizedBox(width: 6),
              _dose(
                'HOLD'.tr,
                draft.holdSeconds == 0
                    ? '–'
                    : '@seconds s'.trParams({
                        'seconds': '${draft.holdSeconds}',
                      }),
                () => c.pickHold(draft),
              ),
              const SizedBox(width: 6),
              _dose('PER DAY'.tr, '${draft.perDay}', () => c.pickPerDay(draft)),
            ],
          ),
          const SizedBox(height: 4),
          if (note.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'Note: @note'.trParams({'note': note}),
                style: const TextStyle(fontSize: 12, color: AppColors.muted),
              ),
            ),
          if (c.isUploading(draft))
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(
                children: [
                  const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Uploading…'.tr,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            )
          else
            AppTextLink(
              demo == null
                  ? 'Add a video or photo'.tr
                  : 'Shows: @title'.trParams({'title': demo.title.tr}),
              onTap: () => c.onDemoTap(draft),
            ),
        ],
      ),
    );
  }

  Widget _dose(String label, String value, VoidCallback onTap) => Expanded(
    child: AppTappable(
      onTap: onTap,
      semanticLabel: '@label @value, change'.trParams({
        'label': label,
        'value': value,
      }),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.muted,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Container(
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            child: FittedBox(
              child: Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
