import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '/data/base_class/base_screen.dart';
import '/data/models/available_slot.dart';
import '/screens/user_dashboard/book_appointment/book_appointment_controller.dart';
import '/utils/formatters.dart';
import '/widgets/app_kit.dart';

/// Second step of booking: check the details, add a note, confirm.
class ReviewBookingScreen extends BaseScreenView<BookAppointmentController> {
  const ReviewBookingScreen({super.key});

  @override
  Widget buildView(BuildContext context) {
    return GetBuilder<BookAppointmentController>(
      id: BookAppointmentController.reviewId,
      builder: (c) {
        final slot = c.selectedSlot;
        return Scaffold(
          appBar: AppPageHeader(
            title: c.isReschedule ? 'Review new time'.tr : 'Review booking'.tr,
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            children: [
              // The slot list was refreshed because this time is gone
              if (slot == null)
                AppEmptyState(
                  title: 'Please pick another time'.tr,
                  message: 'The time you chose is no longer selected.'.tr,
                  actionLabel: 'Back to free times'.tr,
                  onAction: () => Get.back(),
                )
              else ...[
                _VisitHero(slot: slot),
                const SizedBox(height: 16),
                _Summary(controller: c),
                if (!c.isReschedule) ...[
                  const SizedBox(height: 16),
                  _WhoFor(controller: c),
                ],
                const SizedBox(height: 16),
                AppTextField(
                  label: 'Note for the doctor (optional)'.tr,
                  controller: c.noteController,
                  hint: 'Where it hurts, and since when'.tr,
                  maxLines: 3,
                  textCapitalization: TextCapitalization.sentences,
                ),
                const SizedBox(height: 16),
                AppNotice(
                  icon: const AppIcon(
                    AppIcons.clock,
                    size: 20,
                    color: AppColors.warning,
                  ),
                  text: c.isReschedule
                      ? 'Your old time is released once this one is booked. '
                                'The doctor then confirms the new time.'
                            .tr
                      : 'The doctor confirms each booking. You will get a '
                                'notification when yours is confirmed.'
                            .tr,
                ),
              ],
            ],
          ),
          bottomNavigationBar: slot == null
              ? null
              : AppBottomBar(
                  child: AppButton(
                    c.isReschedule ? 'Move visit'.tr : 'Confirm booking'.tr,
                    isLoading: c.isBooking,
                    onPressed: c.onConfirm,
                  ),
                ),
        );
      },
    );
  }
}

class _VisitHero extends StatelessWidget {
  final AvailableSlot slot;

  const _VisitHero({required this.slot});

  @override
  Widget build(BuildContext context) {
    final start = slot.slotStartAt.toLocal();
    return AppHeroCard(
      radius: 26,
      padding: const EdgeInsets.fromLTRB(20, 18, 18, 18),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'YOUR VISIT'.tr,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onPrimaryMuted,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  DateFormat('EEE, d MMM').format(start),
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  '${formatTime(start)} – ${formatTime(slot.slotEndAt)}',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.peach,
                  ),
                ),
              ],
            ),
          ),
          AppIconTile(
            AppIcons.calendar,
            size: 64,
            iconSize: 30,
            radius: 20,
            background: Colors.white.withValues(alpha: 0.1),
            color: AppColors.peach,
          ),
        ],
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  final BookAppointmentController controller;

  const _Summary({required this.controller});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    final fee = c.fee;
    return AppCard(
      child: Column(
        children: [
          AppKeyValueRow(
            c.forOther ? 'Booked by'.tr : 'Patient'.tr,
            c.patientName.isEmpty ? 'You'.tr : c.patientName,
          ),
          AppKeyValueRow('Visit type'.tr, c.visitTitle.tr),
          AppKeyValueRow('Doctor'.tr, c.doctorName),
          if (fee != null) ...[
            const Divider(height: 16, color: AppColors.border),
            AppKeyValueRow(
              'Fee'.tr,
              '@amount · pay at clinic'.trParams({'amount': formatRupees(fee)}),
            ),
          ],
        ],
      ),
    );
  }
}

class _WhoFor extends StatelessWidget {
  final BookAppointmentController controller;

  const _WhoFor({required this.controller});

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppField(
          label: 'Who is this visit for?'.tr,
          child: Row(
            children: [
              AppChoiceChip(
                label: 'Me'.tr,
                selected: !c.forOther,
                onTap: () => c.onForOtherChanged(false),
              ),
              const SizedBox(width: 8),
              AppChoiceChip(
                label: 'Someone else'.tr,
                selected: c.forOther,
                onTap: () => c.onForOtherChanged(true),
              ),
            ],
          ),
        ),
        if (c.forOther) ...[
          const SizedBox(height: 14),
          AppTextField(
            label: 'Their name'.tr,
            controller: c.otherNameController,
            textCapitalization: TextCapitalization.words,
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 2,
                child: AppTextField(
                  label: 'Their phone'.tr,
                  controller: c.otherPhoneController,
                  keyboardType: TextInputType.phone,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: AppTextField(
                  label: 'Age (optional)'.tr,
                  controller: c.otherAgeController,
                  keyboardType: TextInputType.number,
                  maxLength: 3,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
