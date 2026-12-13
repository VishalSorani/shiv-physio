import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '/widgets/app_kit.dart';
import 'coach_exercise.dart';
import 'coach_screen.dart';
import 'exercise_demo.dart';

/// For the doctor: try each camera-coached exercise, one after another,
/// before giving it to patients. Nothing is saved.
class CoachTryScreen extends StatelessWidget {
  const CoachTryScreen({super.key});

  static Future<void> open() => Get.to<void>(() => const CoachTryScreen())!;

  /// A short dose for a try: enough to see counting, rest and the summary.
  static (int sets, int reps, int hold) _dose(CoachExercise e) =>
      switch (e.id) {
        _ when e.timed => (1, 5, 5),
        'hamstring_stretch' => (1, 2, 15),
        'straight_leg_raise' || 'wall_squat' || 'glute_bridge' => (2, 5, 3),
        _ => (2, 5, 0),
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppPageHeader(
        title: 'Camera exercise coach'.tr,
        subtitle: 'Try each exercise before giving it'.tr,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          for (final arms in [false, true]) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 0, 10),
              child: Text(
                arms ? 'Arm exercises'.tr : 'Leg exercises'.tr,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
            ),
            for (final e in CoachExercise.all.where(
              (e) => e.isArm == arms,
            )) ...[
              _TryCard(exercise: e, dose: _dose(e)),
              const SizedBox(height: 12),
            ],
          ],
          AppNotice(
            icon: const AppIcon(
              AppIcons.camera,
              size: 20,
              color: AppColors.primary,
            ),
            text:
                'Tries are not saved. Patients\' sessions are saved and shown on their record.'
                    .tr,
          ),
        ],
      ),
    );
  }
}

class _TryCard extends StatelessWidget {
  final CoachExercise exercise;
  final (int, int, int) dose;

  const _TryCard({required this.exercise, required this.dose});

  @override
  Widget build(BuildContext context) {
    final (sets, reps, hold) = dose;
    final where =
        exercise.position == StartPosition.any &&
            exercise.view == CameraView.front
        ? 'Phone above you'.tr
        : exercise.view == CameraView.front
        ? 'Phone in front of you'.tr
        : 'Phone at your side'.tr;
    final how = switch (exercise.position) {
      StartPosition.lying => 'Lying down'.tr,
      StartPosition.sitting =>
        exercise.id == 'sit_to_stand' ? 'On a chair'.tr : 'Sitting'.tr,
      StartPosition.standing => 'Standing'.tr,
      StartPosition.any =>
        exercise.timed ? 'Sitting or lying'.tr : 'Lying down'.tr,
    };
    final timed = exercise.timed ? ' · ${'Timed hold'.tr}' : '';
    return AppCard(
      onTap: () => CoachScreen.open(
        exercise: exercise,
        title: exercise.name,
        sets: sets,
        reps: reps,
        holdSeconds: hold,
      ),
      child: Row(
        children: [
          if (ExerciseDemo.of(exercise.id) case final demo?)
            Container(
              width: 72,
              height: 64,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(12),
              ),
              child: ExerciseDemoView(demo: demo),
            )
          else
            const AppIconTile(AppIcons.camera, size: 48),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  exercise.name.tr,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$how · $where$timed',
                  style: const TextStyle(fontSize: 13, color: AppColors.muted),
                ),
                const SizedBox(height: 2),
                Text(
                  exercise.brief.tr,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13, color: AppColors.body),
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
    );
  }
}
