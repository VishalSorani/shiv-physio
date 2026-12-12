import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '/data/base_class/base_screen.dart';
import '/data/models/exercise.dart';
import '/screens/user_dashboard/exercises/exercises_controller.dart';
import '/widgets/app_bottom_nav_bar.dart';
import '/widgets/app_exercise_thumb.dart';
import '/widgets/app_kit.dart';

/// "My exercises" tab.
class ExercisesScreen extends BaseScreenView<ExercisesController> {
  const ExercisesScreen({super.key});

  @override
  Widget buildView(BuildContext context) {
    return GetBuilder<ExercisesController>(
      id: ExercisesController.contentId,
      builder: (controller) => Column(
        children: [
          AppPageHeader(title: 'My exercises'.tr, showBack: false),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: AppSegmentedControl(
              labels: ExercisesController.tabs,
              selectedIndex: controller.tabIndex,
              onChanged: controller.onTabChanged,
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: controller.load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  20,
                  16,
                  20,
                  AppBottomNavBar.clearance(context),
                ),
                children: _content(controller),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _content(ExercisesController c) {
    if (c.loading) return const [AppLoading()];
    if (c.failed && c.exercises.isEmpty) {
      return [
        AppEmptyState(
          title: 'Could not load your exercises'.tr,
          message: 'Check your internet connection and try again.'.tr,
          actionLabel: 'Try again'.tr,
          onAction: c.load,
        ),
      ];
    }
    if (c.exercises.isEmpty) {
      return [
        AppEmptyState(
          icon: AppIcons.pulse,
          title: 'No exercises yet'.tr,
          message:
              'Exercises your physiotherapist gives you after a visit will '
                      'show up here.'
                  .tr,
        ),
      ];
    }

    final items = switch (c.tabIndex) {
      0 => c.todayExercises,
      1 => c.exercises.where((e) => c.weekDays.any(e.isScheduledOn)).toList(),
      _ => c.exercises,
    };
    return [
      if (c.tabIndex == 0 && c.todayTotal > 0) ...[
        _TodayCard(controller: c),
        const SizedBox(height: 10),
      ],
      if (items.isEmpty)
        AppEmptyState(
          icon: AppIcons.pulse,
          title: 'Nothing scheduled'.tr,
          message: 'Enjoy the rest. Check the All tab for your full list.'.tr,
        ),
      for (final exercise in items) ...[
        if (c.tabIndex == 1)
          _WeekTile(controller: c, exercise: exercise)
        else
          _ExerciseTile(controller: c, exercise: exercise),
        const SizedBox(height: 10),
      ],
    ];
  }
}

class _TodayCard extends StatelessWidget {
  final ExercisesController controller;

  const _TodayCard({required this.controller});

  @override
  Widget build(BuildContext context) {
    final left = controller.todayTotal - controller.todayDone;
    return AppHeroCard(
      child: Row(
        children: [
          AppProgressRing(
            value: controller.todayProgress,
            label: '${(controller.todayProgress * 100).round()}%',
            size: 72,
            strokeWidth: 8,
            labelSize: 17,
            color: AppColors.peach,
            trackColor: Colors.white.withValues(alpha: 0.15),
            labelColor: Colors.white,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '@done of @total done today'.trParams({
                    'done': '${controller.todayDone}',
                    'total': '${controller.todayTotal}',
                  }),
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  left == 0
                      ? 'All done. Great work!'.tr
                      : 'Tap an exercise to see how to do it'.tr,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.onPrimarySoft,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ExerciseTile extends StatelessWidget {
  final ExercisesController controller;
  final ExerciseAssignment exercise;

  const _ExerciseTile({required this.controller, required this.exercise});

  @override
  Widget build(BuildContext context) {
    final done = controller.isDoneToday(exercise);
    final scheduled = exercise.isScheduledOn(DateTime.now());
    return AppCard(
      outlined: true,
      radius: 16,
      padding: const EdgeInsets.all(10),
      onTap: () => controller.onExerciseTap(exercise),
      child: Row(
        children: [
          AppExerciseThumb(demo: exercise.demo),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  exercise.name.tr,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: done ? AppColors.muted : AppColors.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  exercise.dosage,
                  style: const TextStyle(fontSize: 12, color: AppColors.muted),
                ),
              ],
            ),
          ),
          if (scheduled)
            AppCheckCircle(
              checked: done,
              semanticLabel: done
                  ? 'Mark @name as not done'.trParams({
                      'name': exercise.name.tr,
                    })
                  : 'Mark @name as done'.trParams({'name': exercise.name.tr}),
              onTap: () => controller.onToggleDone(exercise),
            ),
        ],
      ),
    );
  }
}

class _WeekTile extends StatelessWidget {
  final ExercisesController controller;
  final ExerciseAssignment exercise;

  const _WeekTile({required this.controller, required this.exercise});

  @override
  Widget build(BuildContext context) {
    final days = controller.weekDays;
    final planned = days.where(exercise.isScheduledOn).length;
    return AppCard(
      outlined: true,
      radius: 16,
      padding: const EdgeInsets.all(14),
      onTap: () => controller.onExerciseTap(exercise),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  exercise.name.tr,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
              ),
              Text(
                '@done of @planned days'.trParams({
                  'done': '${controller.doneThisWeek(exercise)}',
                  'planned': '$planned',
                }),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final day in days)
                _DayDot(
                  label: 'M T W T F S S'.tr.split(' ')[day.weekday - 1],
                  done: controller.isDoneOn(exercise, day),
                  planned: exercise.isScheduledOn(day),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DayDot extends StatelessWidget {
  final String label;
  final bool done;
  final bool planned;

  const _DayDot({
    required this.label,
    required this.done,
    required this.planned,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 34,
      height: 34,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: done
            ? AppColors.success
            : planned
            ? AppColors.tint
            : AppColors.neutral,
      ),
      child: done
          ? const AppIcon(AppIcons.check, size: 16, color: Colors.white)
          : Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: planned ? AppColors.primary : AppColors.disabled,
              ),
            ),
    );
  }
}
