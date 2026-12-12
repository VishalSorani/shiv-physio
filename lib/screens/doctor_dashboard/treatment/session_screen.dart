import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '/data/base_class/base_screen.dart';
import '/data/models/appointment.dart';
import '/data/models/user.dart';
import '/data/modules/appointments_repository.dart';
import '/data/modules/patients_repository.dart';
import '/screens/doctor_dashboard/treatment/session_controller.dart';
import '/utils/formatters.dart';
import '/widgets/app_kit.dart';
import '/widgets/app_plan_card.dart';

class SessionBinding extends Bindings {
  final User patient;
  final Appointment visit;

  SessionBinding({required this.patient, required this.visit});

  @override
  void dependencies() {
    Get.put<SessionController>(
      SessionController(
        Get.find<PatientsRepository>(),
        Get.find<AppointmentsRepository>(),
        patient: patient,
        visit: visit,
      ),
    );
  }
}

/// A visit in progress: the plan, earlier notes and the note that closes it.
class SessionScreen extends BaseScreenView<SessionController> {
  const SessionScreen({super.key});

  @override
  Widget buildView(BuildContext context) {
    return Scaffold(
      appBar: AppPageHeader(
        title: 'Session'.tr,
        subtitle:
            '${controller.patientName} · ${formatVisitTime(controller.visit)}',
      ),
      body: GetBuilder<SessionController>(
        id: SessionController.contentId,
        builder: (c) {
          if (c.isLoading) return const AppLoading();
          final plan = c.activePlan;
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            children: [
              if (c.failed)
                AppEmptyState(
                  compact: true,
                  title: 'Could not load the record'.tr,
                  message: 'You can still write the note below.'.tr,
                  actionLabel: 'Try again'.tr,
                  onAction: c.load,
                )
              else if (plan != null)
                AppPlanCard(
                  plan: plan,
                  sessionsDone: c.sessionsDone,
                  onEdit: () => c.openPlanForm(plan),
                )
              else
                AppButton(
                  'Make a treatment plan'.tr,
                  icon: AppIcons.plus,
                  style: AppButtonStyle.outline,
                  onPressed: c.openPlanForm,
                ),
              const SizedBox(height: 12),
              const _NewNote(),
              if (c.sessions.isNotEmpty) ...[
                const SizedBox(height: 20),
                AppSectionTitle('Earlier sessions'.tr),
                const SizedBox(height: 10),
                AppCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  child: AppDividedColumn(
                    children: [
                      for (final visit in c.sessions) _EarlierNote(visit),
                    ],
                  ),
                ),
              ],
            ],
          );
        },
      ),
      bottomNavigationBar: GetBuilder<SessionController>(
        id: SessionController.savingId,
        builder: (c) => AppBottomBar(
          child: AppButton(
            'Save note and finish session'.tr,
            isLoading: c.isSaving,
            onPressed: c.onFinish,
          ),
        ),
      ),
    );
  }
}

class _NewNote extends StatelessWidget {
  const _NewNote();

  @override
  Widget build(BuildContext context) {
    final c = Get.find<SessionController>();
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppSectionTitle('New note'.tr),
          const SizedBox(height: 12),
          AppField(
            label: 'Pain today (optional)'.tr,
            child: GetBuilder<SessionController>(
              id: SessionController.painId,
              builder: (c) =>
                  AppPainScale(value: c.pain, onChanged: c.onPainChanged),
            ),
          ),
          const SizedBox(height: 14),
          AppTextField(
            label: 'What you did and what comes next'.tr,
            controller: c.noteController,
            hint: 'For example: manual therapy, added wall squats'.tr,
            helper: 'The patient can see this note in their app.'.tr,
            textCapitalization: TextCapitalization.sentences,
            maxLines: 4,
          ),
        ],
      ),
    );
  }
}

class _EarlierNote extends StatelessWidget {
  final Appointment visit;

  const _EarlierNote(this.visit);

  @override
  Widget build(BuildContext context) {
    final note = visit.doctorNote?.trim() ?? '';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${formatRelativeDay(visit.startAt)} · ${visit.title.tr}',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            note.isEmpty ? 'No note was written.'.tr : note,
            style: const TextStyle(
              fontSize: 13,
              height: 1.45,
              color: AppColors.body,
            ),
          ),
        ],
      ),
    );
  }
}
