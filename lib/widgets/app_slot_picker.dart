import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '/core/constants/app_colors.dart';
import '/core/constants/app_constants.dart';
import '/data/models/available_slot.dart';
import 'app_card.dart';
import 'app_tappable.dart';

/// Grid of free times grouped by part of the day.
class AppSlotPicker extends StatelessWidget {
  final Map<String, List<AvailableSlot>> groups;
  final AvailableSlot? selected;
  final ValueChanged<AvailableSlot> onSelected;

  const AppSlotPicker({
    super.key,
    required this.groups,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final MapEntry(key: name, value: slots) in groups.entries) ...[
          AppOverline(name),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              final width = (constraints.maxWidth - 8 * 3) / 4;
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final slot in slots)
                    SizedBox(
                      width: width,
                      child: _SlotButton(
                        slot: slot,
                        selected: identical(slot, selected),
                        onTap: () => onSelected(slot),
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 14),
        ],
      ],
    );
  }
}

class _SlotButton extends StatelessWidget {
  final AvailableSlot slot;
  final bool selected;
  final VoidCallback onTap;

  const _SlotButton({
    required this.slot,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppTappable(
      selected: selected,
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppConstants.shortAnimation,
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Text(
          DateFormat('h:mm').format(slot.slotStartAt.toLocal()),
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : AppColors.ink,
          ),
        ),
      ),
    );
  }
}
