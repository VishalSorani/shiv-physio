import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '/data/models/exercise.dart';
import '/pose_coach/coach_exercise.dart';
import '/widgets/app_bar_chart.dart';
import '/widgets/app_kit.dart';

/// Every time a patient did one exercise with the camera coach: reps, form,
/// range of motion, pain and the corrections they needed. For the doctor.
class ExerciseSessionsScreen extends StatelessWidget {
  final String title;

  /// Newest first.
  final List<ExerciseSession> sessions;

  const ExerciseSessionsScreen({
    super.key,
    required this.title,
    required this.sessions,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppPageHeader(title: title.tr, subtitle: 'Camera sessions'.tr),
      body: sessions.isEmpty
          ? AppEmptyState(
              icon: AppIcons.camera,
              title: 'No camera sessions yet'.tr,
              message:
                  'Each time the patient does this exercise with the camera, it shows here.'
                      .tr,
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
              children: [
                _Overview(sessions: sessions),
                const SizedBox(height: 18),
                AppSectionTitle('All sessions'.tr),
                const SizedBox(height: 8),
                for (final s in sessions) ...[
                  _SessionCard(session: s),
                  const SizedBox(height: 10),
                ],
              ],
            ),
    );
  }
}

String _romLabel(String exercise) {
  for (final e in CoachExercise.all) {
    if (e.id == exercise) return e.romLabel.tr;
  }
  return 'Range'.tr;
}

String _degrees(double? value) => value == null ? '–' : '${value.round()}°';

class _Overview extends StatelessWidget {
  final List<ExerciseSession> sessions;

  const _Overview({required this.sessions});

  @override
  Widget build(BuildContext context) {
    final reps = sessions.fold(0, (n, s) => n + s.repsDone);
    final good = sessions.fold(0, (n, s) => n + s.goodReps);
    final first = sessions.last.bestRom, latest = sessions.first.bestRom;
    final change = first == null || latest == null || sessions.length < 2
        ? null
        : (latest - first).round();
    // Oldest to newest, the last 10
    final chart = sessions.take(10).toList().reversed.toList();
    final label = _romLabel(sessions.first.exercise);

    Widget stat(String name, String value, {String? note}) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          Text(
            name,
            style: const TextStyle(fontSize: 12, color: AppColors.muted),
          ),
          if (note != null)
            Text(
              note,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: (change ?? 0) >= 0
                    ? AppColors.primary
                    : const Color(0xFFB42318),
              ),
            ),
        ],
      ),
    );

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              stat('Sessions'.tr, '${sessions.length}'),
              stat('Reps done'.tr, '$reps'),
              stat(
                'Good form'.tr,
                reps == 0 ? '–' : '${(good * 100 / reps).round()}%',
              ),
              stat(
                label,
                _degrees(latest),
                note: change == null
                    ? null
                    : '${change >= 0 ? '+' : ''}$change° ${'since first'.tr}',
              ),
            ],
          ),
          if (chart.length >= 2) ...[
            const SizedBox(height: 16),
            Text(
              'Best @what per session'.trParams({'what': label}),
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.body,
              ),
            ),
            const SizedBox(height: 8),
            AppBarChart(
              labels: [
                for (final s in chart) DateFormat('d/M').format(s.startedAt),
              ],
              values: [for (final s in chart) (s.bestRom ?? 0).round()],
              highlighted: chart.length - 1,
            ),
          ],
        ],
      ),
    );
  }
}

class _SessionCard extends StatelessWidget {
  final ExerciseSession session;

  const _SessionCard({required this.session});

  @override
  Widget build(BuildContext context) {
    final s = session;
    final label = _romLabel(s.exercise);
    final minutes = (s.duration.inSeconds / 60).ceil();
    final corrections = s.topCorrections;
    return AppCard(
      outlined: true,
      radius: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  DateFormat('EEE d MMM, h:mm a').format(s.startedAt),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
              ),
              AppBadge(
                s.finished ? 'All sets done'.tr : 'Stopped early'.tr,
                tone: s.finished ? AppTone.green : AppTone.amber,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            [
              s.side == 'left' ? 'Left side'.tr : 'Right side'.tr,
              '@done of @planned sets'.trParams({
                'done': '${s.setsDone}',
                'planned': '${s.setsPlanned}',
              }),
              if (minutes > 0) '@count min'.trParams({'count': '$minutes'}),
            ].join(' · '),
            style: const TextStyle(fontSize: 13, color: AppColors.muted),
          ),
          const SizedBox(height: 10),
          AppKeyValueRow(
            'Reps done'.tr,
            '${s.repsDone} / ${s.setsPlanned * s.repsPlanned}',
          ),
          AppKeyValueRow(
            'With good form'.tr,
            '${s.goodReps} (${s.goodPercent}%)',
          ),
          AppKeyValueRow(
            'Best @what'.trParams({'what': label}),
            _degrees(s.bestRom),
          ),
          AppKeyValueRow(
            'Average @what'.trParams({'what': label}),
            _degrees(s.averageRom),
          ),
          if (s.pain != null) AppKeyValueRow('Pain'.tr, '${s.pain}/10'),
          if (s.reps.length >= 2) ...[
            const SizedBox(height: 10),
            Text(
              '@what per rep'.trParams({'what': label}),
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.body,
              ),
            ),
            const SizedBox(height: 6),
            AppBarChart(
              labels: [for (var i = 1; i <= s.reps.length; i++) '$i'],
              values: [for (final r in s.reps) (r.rom ?? 0).round()],
              highlighted: -1,
              barHeight: 44,
            ),
          ],
          if (corrections.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              'Reminders the coach gave'.tr,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.body,
              ),
            ),
            const SizedBox(height: 4),
            for (final c in corrections.take(4))
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  '• ${c.key.trParams({'seconds': '${s.holdSeconds}'})} ×${c.value}',
                  style: const TextStyle(fontSize: 13, color: AppColors.ink),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
