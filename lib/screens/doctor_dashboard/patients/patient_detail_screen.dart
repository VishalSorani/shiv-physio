import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '/data/base_class/base_screen.dart';
import '/data/models/appointment.dart';
import '/data/models/user.dart';
import '/screens/bills/bill_viewer_screen.dart';
import '/screens/doctor_dashboard/patients/patient_detail_controller.dart';
import '/utils/contact_actions.dart';
import '/utils/formatters.dart';
import '/widgets/app_attachments.dart';
import '/widgets/app_bill_tile.dart';
import '/widgets/app_exercise_thumb.dart';
import '/widgets/app_kit.dart';
import '/widgets/app_plan_card.dart';

/// A patient's record: details, visits, plans, exercises, files and bills.
class PatientDetailScreen extends BaseScreenView<PatientDetailController> {
  const PatientDetailScreen({super.key});

  @override
  Widget buildView(BuildContext context) {
    return GetBuilder<PatientDetailController>(
      id: PatientDetailController.contentId,
      builder: (c) {
        final patient = c.patient;
        final phone = patient?.phone?.trim() ?? '';
        return Scaffold(
          appBar: AppPageHeader(
            title: 'Patient'.tr,
            actions: [
              if (patient != null) ...[
                AppIconButton(
                  AppIcons.edit,
                  tooltip: 'Edit patient'.tr,
                  onTap: c.onEditTap,
                ),
                AppIconButton(
                  AppIcons.document,
                  tooltip: 'Case report'.tr,
                  onTap: c.onCaseReportTap,
                ),
                AppIconButton(
                  AppIcons.chat,
                  tooltip: 'Chat'.tr,
                  onTap: c.onChatTap,
                ),
                if (phone.isNotEmpty)
                  AppIconButton(
                    AppIcons.phone,
                    tooltip: 'Call'.tr,
                    onTap: () => callPhone(phone),
                  ),
              ],
            ],
          ),
          body: patient == null
              ? _placeholder(c)
              : RefreshIndicator(
                  onRefresh: c.loadPatientData,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
                    children: [
                      _Profile(controller: c, patient: patient),
                      const SizedBox(height: 14),
                      _Actions(controller: c),
                      const SizedBox(height: 14),
                      AppTextTabs(
                        labels: [for (final t in PatientTab.values) t.label.tr],
                        selectedIndex: c.tab.index,
                        onChanged: c.onTabChanged,
                      ),
                      const SizedBox(height: 14),
                      switch (c.tab) {
                        PatientTab.overview => _Overview(controller: c),
                        PatientTab.visits => _Visits(controller: c),
                        PatientTab.plans => _Plans(controller: c),
                        PatientTab.exercises => _Exercises(controller: c),
                        PatientTab.documents => _Documents(controller: c),
                        PatientTab.bills => _Bills(controller: c),
                      },
                    ],
                  ),
                ),
        );
      },
    );
  }

  Widget _placeholder(PatientDetailController c) {
    if (c.isLoading) return const AppLoading();
    return AppEmptyState(
      title: c.failed
          ? 'Could not load this patient'.tr
          : 'Patient not found'.tr,
      message: c.failed
          ? 'Check your internet connection and try again.'.tr
          : 'This patient may have been deleted.'.tr,
      actionLabel: c.failed ? 'Try again'.tr : null,
      onAction: c.failed ? c.retry : null,
    );
  }
}

class _Profile extends StatelessWidget {
  final PatientDetailController controller;
  final User patient;

  const _Profile({required this.controller, required this.patient});

  @override
  Widget build(BuildContext context) {
    final plan = controller.activePlan;
    final planned = plan?.plannedSessions;
    final details = [
      formatAgeGender(patient),
      patient.phone ?? '',
    ].where((s) => s.trim().isNotEmpty).join(' · ');
    return Row(
      children: [
        AppAvatar(
          name: controller.patientName,
          imageUrl: patient.avatarUrl,
          size: 60,
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                controller.patientName,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 19,
                  height: 1.25,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
              if (details.isNotEmpty)
                Text(
                  details,
                  style: const TextStyle(fontSize: 13, color: AppColors.muted),
                ),
              if (plan != null) ...[
                const SizedBox(height: 6),
                AppBadge(
                  planned == null
                      ? 'Active plan'.tr
                      : 'Active plan · @done/@planned'.trParams({
                          'done': '${controller.sessionsDone(plan)}',
                          'planned': '$planned',
                        }),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _Actions extends StatelessWidget {
  final PatientDetailController controller;

  const _Actions({required this.controller});

  @override
  Widget build(BuildContext context) {
    final actions = [
      (AppIcons.calendar, 'Book'.tr, controller.onBookTap),
      (AppIcons.receipt, 'Bill'.tr, controller.onBillTap),
      (AppIcons.pulse, 'Exercise'.tr, controller.onAssignTap),
      (AppIcons.check, 'Attendance'.tr, controller.onAttendanceTap),
      (AppIcons.upload, 'Upload'.tr, controller.onUploadTap),
    ];
    return Row(
      children: [
        for (final (i, (icon, label, onTap)) in actions.indexed) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: AppCard(
              outlined: true,
              radius: 16,
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
              onTap: onTap,
              child: Column(
                children: [
                  AppIcon(icon, color: AppColors.primary),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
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

class _Overview extends StatelessWidget {
  final PatientDetailController controller;

  const _Overview({required this.controller});

  @override
  Widget build(BuildContext context) {
    final patient = controller.patient!;
    final plan = controller.activePlan;
    final last = controller.lastSession;
    final upcoming = controller.upcomingVisits;
    final (done, planned) = controller.adherence;
    final details = [
      if (upcoming.isNotEmpty)
        ('Next visit'.tr, formatVisitTime(upcoming.first)),
      ('Diagnosis'.tr, plan?.diagnosis ?? ''),
      ('Medical history'.tr, plan?.medicalConditions?.join(', ') ?? ''),
      ('Address'.tr, patient.address ?? ''),
      ('Email'.tr, patient.email ?? ''),
    ].where((row) => row.$2.trim().isNotEmpty).toList();
    const gap = SizedBox(height: 12);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (details.isNotEmpty) ...[
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: AppDividedColumn(
              children: [
                for (final (label, value) in details)
                  AppDetailRow(label: label, value: value),
              ],
            ),
          ),
          gap,
        ],
        if (last != null) ...[
          AppCard(
            onTap: () => controller.onTabChanged(PatientTab.visits.index),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppSectionTitle(
                  'Last session · @day'.trParams({
                    'day': formatRelativeDay(last.startAt),
                  }),
                ),
                const SizedBox(height: 6),
                Text(
                  last.doctorNote?.trim().isNotEmpty ?? false
                      ? last.doctorNote!.trim()
                      : 'No note was written.'.tr,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.5,
                    color: AppColors.body,
                  ),
                ),
              ],
            ),
          ),
          gap,
        ],
        if (planned > 0) ...[
          AppCard(
            child: Column(
              children: [
                AppSectionTitle(
                  'Exercises done at home'.tr,
                  trailing: AppTextLink(
                    'Edit'.tr,
                    onTap: controller.onAssignTap,
                  ),
                ),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Last 7 days'.tr,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.muted,
                        ),
                      ),
                    ),
                    Text(
                      '@done of @planned days'.trParams({
                        'done': '$done',
                        'planned': '$planned',
                      }),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                AppProgressBar(value: done / planned),
              ],
            ),
          ),
          gap,
        ],
        if (plan == null)
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppSectionTitle('No active treatment plan'.tr),
                const SizedBox(height: 4),
                Text(
                  'A plan keeps the diagnosis, goal and number of sessions '
                          'together.'
                      .tr,
                  style: const TextStyle(fontSize: 13, color: AppColors.muted),
                ),
                const SizedBox(height: 12),
                AppButton(
                  'Make a treatment plan'.tr,
                  height: 48,
                  style: AppButtonStyle.tint,
                  onPressed: controller.openPlanForm,
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Visits extends StatelessWidget {
  final PatientDetailController controller;

  const _Visits({required this.controller});

  @override
  Widget build(BuildContext context) {
    final upcoming = controller.upcomingVisits;
    final past = controller.pastVisits;
    if (upcoming.isEmpty && past.isEmpty) {
      return AppEmptyState(
        compact: true,
        icon: AppIcons.calendar,
        title: 'No visits yet'.tr,
        message: 'Book the first visit for this patient.'.tr,
        actionLabel: 'Book a visit'.tr,
        onAction: controller.onBookTap,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (upcoming.isNotEmpty) ...[
          AppSectionTitle('Upcoming'.tr),
          const SizedBox(height: 10),
          ..._rows(upcoming),
          const SizedBox(height: 10),
        ],
        if (past.isNotEmpty) ...[
          AppSectionTitle('Past'.tr),
          const SizedBox(height: 10),
          ..._rows(past),
        ],
      ],
    );
  }

  Iterable<Widget> _rows(List<Appointment> visits) => visits.map(
    (visit) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AppCard(
        outlined: true,
        radius: 16,
        padding: const EdgeInsets.all(12),
        onTap: () => controller.onVisitTap(visit),
        child: Row(
          children: [
            AppDateTile(visit.localStart),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    visit.title.tr,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                  Text(
                    [
                      DateFormat('y').format(visit.localStart),
                      formatTime(visit.startAt),
                      if (visit.doctorNote?.trim().isNotEmpty ?? false)
                        visit.doctorNote!.trim(),
                    ].join(' · '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            AppBadge.appointment(visit.status),
          ],
        ),
      ),
    ),
  );
}

class _Plans extends StatelessWidget {
  final PatientDetailController controller;

  const _Plans({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (controller.plans.isEmpty)
          AppEmptyState(
            compact: true,
            title: 'No treatment plans'.tr,
            message: 'Write down the diagnosis, goal and planned sessions.'.tr,
          ),
        for (final plan in controller.plans) ...[
          AppPlanCard(
            plan: plan,
            sessionsDone: controller.sessionsDone(plan),
            onEdit: () => controller.openPlanForm(plan),
            onDelete: () => controller.onDeletePlan(plan),
          ),
          const SizedBox(height: 12),
        ],
        AppButton(
          'New treatment plan'.tr,
          icon: AppIcons.plus,
          style: AppButtonStyle.outline,
          onPressed: controller.openPlanForm,
        ),
      ],
    );
  }
}

class _Exercises extends StatelessWidget {
  final PatientDetailController controller;

  const _Exercises({required this.controller});

  @override
  Widget build(BuildContext context) {
    final exercises = controller.exercises;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (exercises.isEmpty)
          AppEmptyState(
            compact: true,
            icon: AppIcons.pulse,
            title: 'No home exercises'.tr,
            message: 'Exercises you assign show up in the patient\'s app.'.tr,
          ),
        for (final exercise in exercises) ...[
          AppCard(
            outlined: true,
            radius: 16,
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                AppExerciseThumb(demo: exercise.demo, size: 52),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        exercise.name.tr,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                      Text(
                        exercise.dosage,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
        AppButton(
          exercises.isEmpty ? 'Assign exercises'.tr : 'Change exercises'.tr,
          icon: exercises.isEmpty ? AppIcons.plus : AppIcons.edit,
          style: AppButtonStyle.outline,
          onPressed: controller.onAssignTap,
        ),
      ],
    );
  }
}

class _Documents extends StatelessWidget {
  final PatientDetailController controller;

  const _Documents({required this.controller});

  @override
  Widget build(BuildContext context) {
    final plans = controller.plans.where((p) => p.attachments.isNotEmpty);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GetBuilder<PatientDetailController>(
          id: PatientDetailController.uploadId,
          builder: (c) => c.uploadMessage == null
              ? AppFilePickButtons(onPicked: c.onFilesPicked)
              : AppCard(
                  outlined: true,
                  radius: 16,
                  child: Row(
                    children: [
                      const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2.5),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          c.uploadMessage!,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            const AppIcon(AppIcons.eye, size: 16, color: AppColors.success),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                'The patient can see these files in their app.'.tr,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.success,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (plans.isEmpty)
          AppEmptyState(
            compact: true,
            icon: AppIcons.document,
            title: 'No documents'.tr,
            message: 'Add X-rays, MRI reports or prescriptions.'.tr,
          ),
        for (final plan in plans) ...[
          AppSectionTitle(plan.diagnosis ?? 'Treatment plan'.tr),
          const SizedBox(height: 10),
          AppAttachmentGrid(
            files: plan.attachments,
            onRemove: (file) => controller.onRemoveDocument(plan, file),
          ),
          const SizedBox(height: 18),
        ],
      ],
    );
  }
}

class _Bills extends StatelessWidget {
  final PatientDetailController controller;

  const _Bills({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (controller.bills.isEmpty)
          AppEmptyState(
            compact: true,
            icon: AppIcons.receipt,
            title: 'No bills'.tr,
            message: 'Bills you make for this patient are kept here.'.tr,
          ),
        for (final bill in controller.bills) ...[
          AppBillTile(
            bill: bill,
            onTap: () => Get.to(() => BillViewerScreen(bill: bill)),
            onDelete: () => controller.onDeleteBill(bill),
          ),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 4),
        AppButton(
          'New bill'.tr,
          icon: AppIcons.plus,
          style: AppButtonStyle.outline,
          onPressed: controller.onBillTap,
        ),
      ],
    );
  }
}
