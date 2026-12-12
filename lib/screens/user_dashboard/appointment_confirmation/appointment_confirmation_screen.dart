import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '/core/constants/app_constants.dart';
import '/data/base_class/base_screen.dart';
import '/data/models/enums.dart';
import '/screens/user_dashboard/appointment_confirmation/appointment_confirmation_controller.dart';
import '/utils/formatters.dart';
import '/widgets/app_kit.dart';

class AppointmentConfirmationScreen
    extends BaseScreenView<AppointmentConfirmationController> {
  const AppointmentConfirmationScreen({super.key});

  static const String appointmentConfirmationScreen =
      '/appointment-confirmation';

  @override
  Widget buildView(BuildContext context) {
    final appointment = controller.appointment;
    final confirmed = appointment.status == AppointmentStatus.confirmed;
    final start = appointment.localStart;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) controller.onBackToHome();
      },
      child: Scaffold(
        body: SafeArea(
          minimum: const EdgeInsets.only(bottom: 20),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Column(
                        children: [
                          const _SuccessTick(),
                          const SizedBox(height: 18),
                          Text(
                            confirmed
                                ? 'Visit confirmed'.tr
                                : 'Booking sent'.tr,
                            style: const TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                              color: AppColors.ink,
                            ),
                          ),
                          const SizedBox(height: 8),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 300),
                            child: Text(
                              confirmed
                                  ? 'See you at the clinic.'.tr
                                  : 'The time is held for you. We will notify '
                                            'you when the doctor confirms it.'
                                        .tr,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 15,
                                height: 1.5,
                                color: AppColors.body,
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),
                          GetBuilder<AppointmentConfirmationController>(
                            id: AppointmentConfirmationController.contentId,
                            builder: (c) => AppCard(
                              child: Column(
                                children: [
                                  AppKeyValueRow(
                                    'When'.tr,
                                    '${DateFormat('EEE, d MMM').format(start)}'
                                    ' · ${formatTime(start)}',
                                  ),
                                  AppKeyValueRow(
                                    'Visit'.tr,
                                    appointment.title.tr,
                                  ),
                                  if (appointment.otherPersonName != null)
                                    AppKeyValueRow(
                                      'For'.tr,
                                      appointment.otherPersonName!,
                                    ),
                                  AppKeyValueRow('Doctor'.tr, c.doctorName),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                AppButton(
                  'Add to calendar'.tr,
                  style: AppButtonStyle.outline,
                  icon: AppIcons.calendar,
                  onPressed: controller.onAddToCalendar,
                ),
                const SizedBox(height: 10),
                AppButton(
                  'Back to home'.tr,
                  onPressed: controller.onBackToHome,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Green tick that pops in.
class _SuccessTick extends StatelessWidget {
  const _SuccessTick();

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.8, end: 1),
      duration: AppConstants.longAnimation,
      curve: Curves.easeOutBack,
      builder: (_, scale, child) => Transform.scale(scale: scale, child: child),
      child: Container(
        width: 136,
        height: 136,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.success.withValues(alpha: 0.12),
          shape: BoxShape.circle,
        ),
        child: const DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.success,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: AppIcon(AppIcons.check, size: 48, color: Colors.white),
          ),
        ),
      ),
    );
  }
}
