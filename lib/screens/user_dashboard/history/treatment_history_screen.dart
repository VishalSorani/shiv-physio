import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '/data/base_class/base_screen.dart';
import '/data/models/appointment.dart';
import '/data/models/treatment_plan.dart';
import '/screens/user_dashboard/history/treatment_history_controller.dart';
import '/utils/formatters.dart';
import '/widgets/app_attachments.dart';
import '/widgets/app_kit.dart';
import '/widgets/app_timeline_tile.dart';

/// Active treatment plan and a timeline of finished visits.
class TreatmentHistoryScreen
    extends BaseScreenView<TreatmentHistoryController> {
  const TreatmentHistoryScreen({super.key});

  @override
  Widget buildView(BuildContext context) {
    return Scaffold(
      appBar: AppPageHeader(title: 'Treatment history'.tr),
      body: GetBuilder<TreatmentHistoryController>(
        id: TreatmentHistoryController.contentId,
        builder: (c) => RefreshIndicator(
          onRefresh: c.load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
            children: _content(c),
          ),
        ),
      ),
    );
  }

  List<Widget> _content(TreatmentHistoryController c) {
    if (c.loading) return const [AppLoading()];
    final plan = c.activePlan;
    final otherPlans = c.plans.where((p) => p != plan).toList();
    if (c.plans.isEmpty && c.visits.isEmpty) {
      return [
        AppEmptyState(
          title: c.failed
              ? 'Could not load your history'.tr
              : 'No history yet'.tr,
          message: c.failed
              ? 'Check your internet connection and try again.'.tr
              : 'Your treatment plan and finished visits will show up here.'.tr,
          actionLabel: c.failed ? 'Try again'.tr : null,
          onAction: c.failed ? c.load : null,
        ),
      ];
    }
    return [
      if (plan != null) ...[
        _ActivePlanCard(plan: plan, done: c.sessionsDone(plan)),
        const SizedBox(height: 18),
      ],
      AppSectionTitle('Visits'.tr),
      const SizedBox(height: 12),
      if (c.visits.isEmpty)
        Text(
          'Finished visits will show up here.'.tr,
          style: const TextStyle(fontSize: 13, color: AppColors.muted),
        ),
      for (final (index, visit) in c.visits.indexed)
        _VisitTile(visit: visit, isLast: index == c.visits.length - 1),
      if (otherPlans.isNotEmpty) ...[
        const SizedBox(height: 18),
        AppSectionTitle('Earlier plans'.tr),
        const SizedBox(height: 10),
        for (final p in otherPlans) ...[
          _PlanRow(plan: p),
          const SizedBox(height: 10),
        ],
      ],
    ];
  }
}

class _ActivePlanCard extends StatelessWidget {
  final TreatmentPlan plan;
  final int done;

  const _ActivePlanCard({required this.plan, required this.done});

  @override
  Widget build(BuildContext context) {
    final planned = plan.plannedSessions;
    final progress = planned == null || planned == 0 ? null : done / planned;
    final details = [
      if (plan.treatmentGoals?.trim().isNotEmpty ?? false)
        'Goal: @goal'.trParams({'goal': plan.treatmentGoals!.trim()}),
      if (plan.frequencyPerWeek != null)
        '@count sessions a week'.trParams({
          'count': '${plan.frequencyPerWeek}',
        }),
    ];
    return AppHeroCard(
      radius: 22,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'ACTIVE TREATMENT PLAN'.tr,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onPrimarySoft,
                  ),
                ),
              ),
              AppBadge('Active'.tr, tone: AppTone.peach),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      plan.diagnosis ?? 'Your treatment plan'.tr,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (details.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        details.join(' · '),
                        style: const TextStyle(
                          fontSize: 13,
                          height: 1.45,
                          color: AppColors.tint,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  progress == null
                      ? (done == 1
                            ? '@count session done'.trParams({'count': '$done'})
                            : '@count sessions done'.trParams({
                                'count': '$done',
                              }))
                      : '@done of @planned sessions done'.trParams({
                          'done': '$done',
                          'planned': '$planned',
                        }),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (progress != null)
                Text(
                  '${(progress.clamp(0, 1) * 100).round()}%',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
          if (progress != null) ...[
            const SizedBox(height: 8),
            AppProgressBar(
              value: progress,
              color: AppColors.peach,
              trackColor: Colors.white.withValues(alpha: 0.15),
            ),
          ],
        ],
      ),
    );
  }
}

class _VisitTile extends StatelessWidget {
  final Appointment visit;
  final bool isLast;

  const _VisitTile({required this.visit, required this.isLast});

  @override
  Widget build(BuildContext context) {
    final note = visit.doctorNote?.trim() ?? '';
    return AppTimelineTile(
      isLast: isLast,
      overline: DateFormat('EEE, d MMM y').format(visit.localStart),
      title: visit.title.tr,
      body: note.isEmpty ? null : note,
    );
  }
}

class _PlanRow extends StatelessWidget {
  final TreatmentPlan plan;

  const _PlanRow({required this.plan});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      outlined: true,
      radius: 16,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  plan.diagnosis ?? 'Treatment plan'.tr,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                Text(
                  'Started @date'.trParams({
                    'date': DateFormat('d MMM y').format(plan.startDay),
                  }),
                  style: const TextStyle(fontSize: 12, color: AppColors.muted),
                ),
              ],
            ),
          ),
          AppBadge(
            (plan.status.capitalizeFirst ?? plan.status).tr,
            tone: plan.isCompleted ? AppTone.green : AppTone.neutral,
          ),
        ],
      ),
    );
  }
}

/// Reports, scans and photos the doctor attached to the treatment plans.
class PatientDocumentsScreen
    extends BaseScreenView<TreatmentHistoryController> {
  const PatientDocumentsScreen({super.key});

  @override
  Widget buildView(BuildContext context) {
    return Scaffold(
      appBar: AppPageHeader(title: 'My documents'.tr),
      body: GetBuilder<TreatmentHistoryController>(
        id: TreatmentHistoryController.contentId,
        builder: (c) => RefreshIndicator(
          onRefresh: c.load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
            children: [
              if (c.loading)
                const AppLoading()
              else if (c.documents.isEmpty)
                AppEmptyState(
                  title: c.failed
                      ? 'Could not load your documents'.tr
                      : 'No documents yet'.tr,
                  message: c.failed
                      ? 'Check your internet connection and try again.'.tr
                      : 'Reports, X-rays and photos your doctor adds will '
                                'show up here.'
                            .tr,
                  actionLabel: c.failed ? 'Try again'.tr : null,
                  onAction: c.failed ? c.load : null,
                ),
              for (final plan in c.plansWithDocuments) ...[
                AppSectionTitle(plan.diagnosis ?? 'Treatment plan'.tr),
                Text(
                  DateFormat('d MMM y').format(plan.startDay),
                  style: const TextStyle(fontSize: 12, color: AppColors.muted),
                ),
                const SizedBox(height: 12),
                AppAttachmentGrid(files: plan.attachments),
                const SizedBox(height: 20),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
