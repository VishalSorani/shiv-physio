import 'package:flutter/material.dart';

import '/core/constants/app_colors.dart';
import '/core/constants/app_constants.dart';
import 'app_tappable.dart';

/// Pill-shaped tabs inside a grey track.
class AppSegmentedControl extends StatelessWidget {
  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  const AppSegmentedControl({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.track,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: AppTappable(
                selected: i == selectedIndex,
                onTap: () => onChanged(i),
                child: _segment(i, i == selectedIndex),
              ),
            ),
        ],
      ),
    );
  }

  Widget _segment(int i, bool selected) {
    return AnimatedContainer(
      duration: AppConstants.shortAnimation,
      height: 40,
      margin: EdgeInsets.only(left: i == 0 ? 0 : 4),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: selected ? 1 : 0),
        borderRadius: BorderRadius.circular(12),
        boxShadow: selected
            ? [
                BoxShadow(
                  color: AppColors.ink.withValues(alpha: 0.10),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: Text(
        labels[i],
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 13,
          fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
          color: selected ? AppColors.ink : AppColors.muted,
        ),
      ),
    );
  }
}

/// Underlined text tabs that scroll sideways when they do not fit.
class AppTextTabs extends StatelessWidget {
  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  const AppTextTabs({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (var i = 0; i < labels.length; i++)
              AppTappable(
                selected: i == selectedIndex,
                onTap: () => onChanged(i),
                child: AnimatedContainer(
                  duration: AppConstants.shortAnimation,
                  margin: const EdgeInsets.only(right: 18),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 2,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        width: 3,
                        color: AppColors.primary.withValues(
                          alpha: i == selectedIndex ? 1 : 0,
                        ),
                      ),
                    ),
                  ),
                  child: Text(
                    labels[i],
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: i == selectedIndex
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: i == selectedIndex
                          ? AppColors.primary
                          : AppColors.muted,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Rounded filter / choice chip.
class AppChoiceChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  /// Translucent style for the dark feed.
  final bool onDark;

  const AppChoiceChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.onDark = false,
  });

  @override
  Widget build(BuildContext context) {
    final background = onDark
        ? (selected ? Colors.white : Colors.black.withValues(alpha: 0.45))
        : (selected ? AppColors.ink : Colors.white);
    final foreground = onDark
        ? (selected ? AppColors.ink : Colors.white)
        : (selected ? Colors.white : AppColors.body);
    return AppTappable(
      selected: selected,
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppConstants.shortAnimation,
        height: onDark ? 32 : 36,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(999),
          border: onDark
              ? null
              : Border.all(color: selected ? AppColors.ink : AppColors.border),
        ),
        child: Center(
          widthFactor: 1,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: foreground,
            ),
          ),
        ),
      ),
    );
  }
}

/// Horizontally scrolling row of chips.
class AppChipRow extends StatelessWidget {
  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onChanged;
  final bool onDark;
  final EdgeInsetsGeometry padding;

  const AppChipRow({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onChanged,
    this.onDark = false,
    this.padding = EdgeInsets.zero,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      heightFactor: 1,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: padding,
        child: Row(
          children: [
            for (var i = 0; i < labels.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              AppChoiceChip(
                label: labels[i],
                selected: i == selectedIndex,
                onDark: onDark,
                onTap: () => onChanged(i),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Animated on/off switch.
class AppSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool>? onChanged;
  final String semanticLabel;

  const AppSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    required this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    return AppTappable(
      semanticLabel: '$semanticLabel, ${value ? 'on' : 'off'}',
      onTap: onChanged == null ? null : () => onChanged!(!value),
      child: AnimatedContainer(
        duration: AppConstants.shortAnimation,
        width: 48,
        height: 28,
        padding: const EdgeInsets.all(3),
        alignment: value ? Alignment.centerRight : Alignment.centerLeft,
        decoration: BoxDecoration(
          color: value ? AppColors.primary : AppColors.switchOff,
          borderRadius: BorderRadius.circular(14),
        ),
        child: const DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
          ),
          child: SizedBox.square(dimension: 22),
        ),
      ),
    );
  }
}

/// Radio row with a title and a description.
class AppRadioRow extends StatelessWidget {
  final String title;
  final String? subtitle;
  final bool selected;
  final VoidCallback onTap;

  /// Draws its own bordered box; off when used inside a card.
  final bool boxed;

  const AppRadioRow({
    super.key,
    required this.title,
    this.subtitle,
    required this.selected,
    required this.onTap,
    this.boxed = true,
  });

  @override
  Widget build(BuildContext context) {
    return AppTappable(
      selected: selected,
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppConstants.shortAnimation,
        padding: EdgeInsets.symmetric(
          horizontal: boxed ? 14 : 0,
          vertical: boxed ? 12 : 10,
        ),
        decoration: BoxDecoration(
          color: boxed && selected ? AppColors.tint : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: boxed
              ? Border.all(
                  color: selected ? AppColors.primary : AppColors.border,
                  width: selected ? 2 : 1,
                )
              : null,
        ),
        child: Row(
          children: [
            AppRadioDot(selected: selected),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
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
    );
  }
}

/// The round radio mark itself.
class AppRadioDot extends StatelessWidget {
  final bool selected;

  const AppRadioDot({super.key, required this.selected});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 22,
      height: 22,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: selected ? AppColors.primary : AppColors.outline,
          width: 2,
        ),
      ),
      child: AnimatedScale(
        scale: selected ? 1 : 0,
        duration: AppConstants.shortAnimation,
        child: const DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.primary,
            shape: BoxShape.circle,
          ),
          child: SizedBox.square(dimension: 10),
        ),
      ),
    );
  }
}
