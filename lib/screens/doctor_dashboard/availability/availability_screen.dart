import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '/data/base_class/base_screen.dart';
import '/data/modules/availability_repository.dart';
import '/screens/doctor_dashboard/availability/availability_controller.dart';
import '/utils/formatters.dart';
import '/widgets/app_kit.dart';

class AvailabilityBinding extends Bindings {
  @override
  void dependencies() {
    Get.put<AvailabilityController>(
      AvailabilityController(Get.find<AvailabilityRepository>()),
    );
  }
}

class AvailabilityScreen extends BaseScreenView<AvailabilityController> {
  const AvailabilityScreen({super.key});

  @override
  Widget buildView(BuildContext context) {
    return GetBuilder<AvailabilityController>(
      id: AvailabilityController.savingId,
      builder: (c) => PopScope(
        canPop: !c.hasChanges,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) c.onBack();
        },
        child: Scaffold(
          appBar: AppPageHeader(
            title: 'Availability'.tr,
            subtitle: 'Patients only see slots inside these hours'.tr,
            onBack: c.onBack,
          ),
          body: GetBuilder<AvailabilityController>(
            id: AvailabilityController.contentId,
            builder: (c) {
              if (c.isLoading) return const AppLoading();
              if (c.failed) {
                return AppEmptyState(
                  title: 'Could not load your hours'.tr,
                  message: 'Check your internet connection and try again.'.tr,
                  actionLabel: 'Try again'.tr,
                  onAction: c.load,
                );
              }
              return ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                children: [
                  _WeeklyHours(controller: c),
                  const SizedBox(height: 12),
                  _SlotRules(controller: c),
                  const SizedBox(height: 18),
                  _DaysOff(controller: c),
                ],
              );
            },
          ),
          bottomNavigationBar: c.isLoading || c.failed
              ? null
              : AppBottomBar(
                  child: AppButton(
                    'Save availability'.tr,
                    isLoading: c.isSaving,
                    onPressed: c.onSave,
                  ),
                ),
        ),
      ),
    );
  }
}

class _WeeklyHours extends StatelessWidget {
  final AvailabilityController controller;

  const _WeeklyHours({required this.controller});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Column(
        children: [
          AppSectionTitle('Weekly hours'.tr),
          AppDividedColumn(
            children: [
              for (final (day, schedule) in controller.week.indexed)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 44,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            AvailabilityController.dayNames[day],
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.ink,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          controller.hoursLabel(day),
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.body,
                          ),
                        ),
                      ),
                      if (schedule.isOpen)
                        AppIconButton(
                          AppIcons.edit,
                          tooltip: 'Edit @dayName'.trParams({
                            'dayName': AvailabilityController.dayNames[day],
                          }),
                          iconSize: 18,
                          color: AppColors.muted,
                          onTap: () => _editDay(context, day),
                        ),
                      AppSwitch(
                        value: schedule.isOpen,
                        semanticLabel: '@dayName open'.trParams({
                          'dayName': AvailabilityController.dayNames[day],
                        }),
                        onChanged: (open) => controller.onDayToggled(day, open),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  void _editDay(BuildContext context, int day) {
    final names = [
      'Monday'.tr,
      'Tuesday'.tr,
      'Wednesday'.tr,
      'Thursday'.tr,
      'Friday'.tr,
      'Saturday'.tr,
      'Sunday'.tr,
    ];
    showAppSheet<void>(
      context,
      title: '@dayName hours'.trParams({'dayName': names[day]}),
      builder: (context) => GetBuilder<AvailabilityController>(
        id: AvailabilityController.contentId,
        builder: (c) => _DayEditor(controller: c, day: day),
      ),
    );
  }
}

class _DayEditor extends StatelessWidget {
  final AvailabilityController controller;
  final int day;

  const _DayEditor({required this.controller, required this.day});

  @override
  Widget build(BuildContext context) {
    final hours = controller.week[day].hours;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (hours.isEmpty)
          Text(
            'Closed on this day.'.tr,
            style: const TextStyle(fontSize: 14, color: AppColors.muted),
          ),
        for (final (index, h) in hours.indexed) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: AppPickerField(
                  label: 'Opens'.tr,
                  value: AvailabilityController.timeLabel(h.start),
                  hint: '',
                  icon: AppIcons.clock,
                  onTap: () => controller.pickTime(day, index, isStart: true),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: AppPickerField(
                  label: 'Closes'.tr,
                  value: AvailabilityController.timeLabel(h.end),
                  hint: '',
                  icon: AppIcons.clock,
                  onTap: () => controller.pickTime(day, index, isStart: false),
                ),
              ),
              AppIconButton(
                AppIcons.trash,
                tooltip: 'Remove these hours'.tr,
                color: AppColors.danger,
                onTap: () => controller.onHoursRemoved(day, index),
              ),
            ],
          ),
          const SizedBox(height: 12),
        ],
        AppButton(
          'Add more hours'.tr,
          icon: AppIcons.plus,
          style: AppButtonStyle.tint,
          height: 48,
          onPressed: () {
            if (hours.isEmpty) {
              controller.onDayToggled(day, true);
            } else {
              controller.onHoursAdded(day);
            }
          },
        ),
        const SizedBox(height: 10),
        if (hours.isNotEmpty) ...[
          AppButton(
            'Use on all open days'.tr,
            style: AppButtonStyle.outline,
            height: 48,
            onPressed: () {
              controller.copyToOpenDays(day);
              Navigator.pop(context);
            },
          ),
          const SizedBox(height: 10),
        ],
        AppButton('Done'.tr, onPressed: () => Navigator.pop(context)),
      ],
    );
  }
}

class _SlotRules extends StatelessWidget {
  final AvailabilityController controller;

  const _SlotRules({required this.controller});

  @override
  Widget build(BuildContext context) {
    final settings = controller.settings;
    final rules = [
      (
        'Slot length'.tr,
        '@minutes min'.trParams({'minutes': '${settings.slotMinutes}'}),
        controller.pickSlotLength,
      ),
      (
        'Patients can book up to'.tr,
        '@days days ahead'.trParams({
          'days': '${settings.maxBookingDaysAhead}',
        }),
        controller.pickDaysAhead,
      ),
      (
        'Minimum notice'.tr,
        controller.noticeLabel(settings.minBookingNoticeMinutes),
        controller.pickNotice,
      ),
    ];
    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Column(
        children: [
          AppSectionTitle('Slot rules'.tr),
          AppDividedColumn(
            children: [
              for (final (label, value, onTap) in rules)
                AppTappable(
                  onTap: onTap,
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            label,
                            style: const TextStyle(
                              fontSize: 14,
                              color: AppColors.body,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          value,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const AppIcon(
                          AppIcons.chevronDown,
                          size: 16,
                          color: AppColors.muted,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DaysOff extends StatelessWidget {
  final AvailabilityController controller;

  const _DaysOff({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppSectionTitle(
          'Holidays and blocked time'.tr,
          trailing: AppTextLink('+ Add'.tr, onTap: controller.addTimeOff),
        ),
        const SizedBox(height: 4),
        if (controller.timeOff.isEmpty)
          Text(
            'Add days when the clinic is closed.'.tr,
            style: const TextStyle(fontSize: 13, color: AppColors.muted),
          )
        else
          AppCard(
            padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
            child: AppDividedColumn(
              children: [
                for (final off in controller.timeOff)
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          [
                            formatTimeOff(off),
                            if (off.reason?.isNotEmpty ?? false) off.reason!,
                          ].join(' · '),
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.ink,
                          ),
                        ),
                      ),
                      AppIconButton(
                        AppIcons.trash,
                        tooltip: 'Remove @period'.trParams({
                          'period': formatTimeOff(off),
                        }),
                        iconSize: 20,
                        color: AppColors.danger,
                        onTap: () => controller.removeTimeOff(off),
                      ),
                    ],
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
