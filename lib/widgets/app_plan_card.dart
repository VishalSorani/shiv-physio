import 'package:flutter/material.dart';
import 'package:get/get_utils/get_utils.dart';
import 'package:intl/intl.dart';

import '/data/models/treatment_plan.dart';
import 'app_kit.dart';

/// A treatment plan as the doctor sees it.
class AppPlanCard extends StatelessWidget {
  final TreatmentPlan plan;
  final int sessionsDone;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const AppPlanCard({
    super.key,
    required this.plan,
    required this.sessionsDone,
    this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final planned = plan.plannedSessions ?? 0;
    final goal = plan.treatmentGoals?.trim() ?? '';
    final notes = plan.notes?.trim() ?? '';
    final day = DateFormat('d MMM');
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: AppOverline('Diagnosis'.tr)),
              AppBadge(
                (plan.status.capitalizeFirst ?? plan.status).tr,
                tone: plan.isActive
                    ? AppTone.green
                    : plan.isPaused
                    ? AppTone.amber
                    : AppTone.neutral,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            plan.diagnosis?.trim().isNotEmpty ?? false
                ? plan.diagnosis!.trim()
                : 'Treatment plan'.tr,
            style: const TextStyle(
              fontSize: 17,
              height: 1.3,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          if (goal.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'Goal: @goal'.trParams({'goal': goal}),
              style: const TextStyle(
                fontSize: 13,
                height: 1.45,
                color: AppColors.body,
              ),
            ),
          ],
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (plan.frequencyPerWeek != null)
                _fact(
                  'Frequency'.tr,
                  '@count× week'.trParams({
                    'count': '${plan.frequencyPerWeek}',
                  }),
                ),
              _fact('Started'.tr, day.format(plan.startDay)),
              if (plan.expectedEnd != null)
                _fact('Expected end'.tr, day.format(plan.expectedEnd!)),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Sessions'.tr,
                  style: const TextStyle(fontSize: 13, color: AppColors.ink),
                ),
              ),
              Text(
                planned > 0
                    ? '@done of @planned'.trParams({
                        'done': '$sessionsDone',
                        'planned': '$planned',
                      })
                    : '$sessionsDone',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink,
                ),
              ),
            ],
          ),
          if (planned > 0) ...[
            const SizedBox(height: 8),
            AppProgressBar(value: sessionsDone / planned),
          ],
          const SizedBox(height: 14),
          AppDetailRow(label: 'Treatment'.tr, value: plan.treatmentPlan),
          if (plan.medicalConditions?.isNotEmpty ?? false)
            AppDetailRow(
              label: 'Medical history'.tr,
              value: plan.medicalConditions!.join(', '),
            ),
          if (notes.isNotEmpty)
            AppDetailRow(label: 'Your notes'.tr, value: notes),
          if (onEdit != null || onDelete != null) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                if (onEdit != null)
                  Expanded(
                    child: AppButton(
                      'Edit'.tr,
                      icon: AppIcons.edit,
                      height: 44,
                      style: AppButtonStyle.tint,
                      onPressed: onEdit,
                    ),
                  ),
                if (onDelete != null) ...[
                  const SizedBox(width: 10),
                  AppIconButton(
                    AppIcons.trash,
                    tooltip: 'Delete plan'.tr,
                    color: AppColors.danger,
                    borderColor: AppColors.border,
                    onTap: onDelete!,
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _fact(String label, String value) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: AppColors.muted),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
          ),
        ),
      ],
    ),
  );
}
