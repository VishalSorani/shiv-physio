import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '/data/base_class/base_screen.dart';
import '/data/models/content_item.dart';
import '/data/models/exercise.dart';
import '/pose_coach/coach_exercise.dart';
import '/screens/user_dashboard/exercises/exercises_controller.dart';
import '/widgets/app_content_viewer.dart';
import '/widgets/app_exercise_thumb.dart';
import '/widgets/app_kit.dart';

/// How to do one exercise, with the pain check-in.
class ExerciseDetailScreen extends BaseScreenView<ExercisesController> {
  const ExerciseDetailScreen({super.key});

  @override
  Widget buildView(BuildContext context) {
    return GetBuilder<ExercisesController>(
      id: ExercisesController.detailId,
      builder: (controller) {
        final exercise = controller.selected;
        if (exercise == null) return const Scaffold();
        final done = controller.isDoneToday(exercise);
        final canLog = exercise.isScheduledOn(DateTime.now());
        return Scaffold(
          appBar: AppPageHeader(
            title: exercise.name.tr,
            subtitle: 'From your physiotherapist'.tr,
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            children: [
              if (exercise.demo case final demo?) ...[
                _Demo(demo: demo, name: exercise.name.tr),
                const SizedBox(height: 14),
              ],
              _Dosage(exercise: exercise),
              if (canLog &&
                  !done &&
                  CoachExercise.forName(exercise.name) != null) ...[
                const SizedBox(height: 14),
                AppCard(
                  onTap: controller.onCameraTap,
                  child: Row(
                    children: [
                      const AppIconTile(AppIcons.camera, size: 44),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Do it with the camera'.tr,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: AppColors.ink,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'The phone counts your reps and tells you how to correct them.'
                                  .tr,
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const AppIcon(
                        AppIcons.chevronRight,
                        size: 18,
                        color: AppColors.muted,
                      ),
                    ],
                  ),
                ),
              ],
              if (exercise.steps.isNotEmpty) ...[
                const SizedBox(height: 16),
                AppSectionTitle('How to do it'.tr),
                const SizedBox(height: 8),
                for (final (index, step) in exercise.steps.indexed)
                  _Step(number: index + 1, text: step.tr),
              ],
              if (exercise.note != null) ...[
                const SizedBox(height: 14),
                AppNotice(
                  icon: const AppIcon(
                    AppIcons.shield,
                    size: 20,
                    color: AppColors.warning,
                  ),
                  text: "Doctor's note: @note".trParams({
                    'note': '${exercise.note}',
                  }),
                ),
              ],
              if (canLog && !done) ...[
                const SizedBox(height: 16),
                AppField(
                  label: 'Pain during exercise (0–10)'.tr,
                  child: AppPainScale(
                    value: controller.pain,
                    onChanged: controller.onPainSelected,
                  ),
                ),
              ],
            ],
          ),
          bottomNavigationBar: !canLog
              ? null
              : AppBottomBar(
                  child: done
                      ? AppButton(
                          'Done for today · Undo'.tr,
                          style: AppButtonStyle.tint,
                          icon: AppIcons.check,
                          onPressed: () => controller.onToggleDone(exercise),
                        )
                      : AppButton(
                          'Mark as done'.tr,
                          icon: AppIcons.check,
                          isLoading: controller.saving,
                          onPressed: controller.onMarkDone,
                        ),
                ),
        );
      },
    );
  }
}

class _Demo extends StatelessWidget {
  final ContentItem demo;
  final String name;

  const _Demo({required this.demo, required this.name});

  @override
  Widget build(BuildContext context) {
    final isVideo = demo.type == ContentType.video;
    return AppTappable(
      semanticLabel: 'Open demo of @name'.trParams({'name': name}),
      onTap: () => showContentViewer(demo),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: SizedBox(
          height: 200,
          child: Stack(
            fit: StackFit.expand,
            children: [
              AppContentCover(item: demo, background: AppColors.primary),
              if (isVideo)
                Center(
                  child: Container(
                    width: 56,
                    height: 56,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.92),
                      shape: BoxShape.circle,
                    ),
                    child: const AppIcon(AppIcons.play, size: 24, filled: true),
                  ),
                ),
              Positioned(
                left: 12,
                top: 12,
                child: AppBadge('Demo by your doctor'.tr, tone: AppTone.peach),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Dosage extends StatelessWidget {
  final ExerciseAssignment exercise;

  const _Dosage({required this.exercise});

  @override
  Widget build(BuildContext context) {
    final values = [
      ('${exercise.sets}', 'SETS'.tr),
      ('${exercise.reps}', 'REPS'.tr),
      if (exercise.holdSeconds > 0)
        (
          '@seconds s'.trParams({'seconds': '${exercise.holdSeconds}'}),
          'HOLD'.tr,
        ),
      ('${exercise.perDay}×', 'PER DAY'.tr),
    ];
    return Row(
      children: [
        for (final (index, (value, label)) in values.indexed) ...[
          if (index > 0) const SizedBox(width: 8),
          Expanded(
            child: AppCard(
              outlined: true,
              radius: 14,
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
              child: Column(
                children: [
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _Step extends StatelessWidget {
  final int number;
  final String text;

  const _Step({required this.number, required this.text});

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(fontSize: 14, height: 1.5, color: AppColors.body);
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 22, child: Text('$number.', style: style)),
          Expanded(child: Text(text, style: style)),
        ],
      ),
    );
  }
}
