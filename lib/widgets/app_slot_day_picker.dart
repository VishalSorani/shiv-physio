import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '/data/models/available_slot.dart';
import '/utils/formatters.dart';
import '/utils/slot_days.dart';
import 'app_kit.dart';
import 'app_slot_picker.dart';

/// Date strip with the free times of the selected day below it.
class AppSlotDayPicker extends StatelessWidget {
  final SlotDays days;
  final bool loading;
  final bool failed;
  final DateTime selectedDate;
  final AvailableSlot? selectedSlot;
  final ValueChanged<DateTime> onDateSelected;
  final ValueChanged<AvailableSlot> onSlotSelected;
  final VoidCallback onRetry;

  const AppSlotDayPicker({
    super.key,
    required this.days,
    required this.loading,
    required this.failed,
    required this.selectedDate,
    required this.selectedSlot,
    required this.onDateSelected,
    required this.onSlotSelected,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    if (loading) return const AppLoading();
    if (failed) {
      return AppEmptyState(
        title: 'Could not load free times'.tr,
        message: 'Check your internet connection and try again.'.tr,
        actionLabel: 'Try again'.tr,
        onAction: onRetry,
      );
    }
    final groups = days.groupsOn(selectedDate);
    final nextDay = days.nextFreeDayAfter(selectedDate);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppSectionTitle(
          'Date'.tr,
          trailing: Text(
            DateFormat('MMMM y').format(selectedDate),
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.body,
            ),
          ),
        ),
        const SizedBox(height: 10),
        AppDateStrip(
          firstDate: DateTime.now(),
          dayCount: days.dayCount,
          selected: selectedDate,
          onSelected: onDateSelected,
        ),
        const SizedBox(height: 18),
        AppSectionTitle(
          'Free times'.tr,
          trailing: Text(
            DateFormat('EEE, d MMM').format(selectedDate),
            style: const TextStyle(fontSize: 12, color: AppColors.muted),
          ),
        ),
        const SizedBox(height: 12),
        if (groups.isEmpty)
          AppEmptyState(
            compact: true,
            title: 'No free times on this day'.tr,
            message: nextDay == null
                ? 'Try another day or come back later.'.tr
                : 'The next free day is @day.'.trParams({
                    'day': formatRelativeDay(nextDay),
                  }),
            actionLabel: nextDay == null
                ? null
                : 'Go to @day'.trParams({'day': formatRelativeDay(nextDay)}),
            onAction: nextDay == null ? null : () => onDateSelected(nextDay),
          )
        else
          AppSlotPicker(
            groups: groups,
            selected: selectedSlot,
            onSelected: onSlotSelected,
          ),
      ],
    );
  }
}

/// Bottom bar of a booking page: the chosen time and the main button.
class AppSlotBottomBar extends StatelessWidget {
  final AvailableSlot? slot;
  final String buttonLabel;
  final bool isLoading;
  final VoidCallback? onPressed;

  const AppSlotBottomBar({
    super.key,
    required this.slot,
    required this.buttonLabel,
    required this.onPressed,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return AppBottomBar(
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Selected'.tr,
                  style: const TextStyle(fontSize: 12, color: AppColors.muted),
                ),
                Text(
                  slot == null
                      ? 'Pick a time'.tr
                      : '${formatRelativeDay(slot!.slotStartAt)} · '
                            '${formatTime(slot!.slotStartAt)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          AppButton(buttonLabel, isLoading: isLoading, onPressed: onPressed),
        ],
      ),
    );
  }
}
