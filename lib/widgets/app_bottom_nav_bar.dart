import 'package:flutter/material.dart';

import '/core/constants/app_colors.dart';
import '/core/constants/app_constants.dart';
import 'app_icon.dart';
import 'app_tappable.dart';

/// Bottom navigation bar item data
class BottomNavItem {
  final AppIcons icon;
  final String label;
  final int index;

  const BottomNavItem({
    required this.icon,
    required this.label,
    required this.index,
  });
}

/// Floating pill navigation bar. The selected tab expands to show its label.
class AppBottomNavBar extends StatelessWidget {
  /// Space tabs should leave at the bottom so content clears the bar.
  static double clearance(BuildContext context) =>
      64 + 8 + _bottomGap(context) + 12;

  static double _bottomGap(BuildContext context) {
    final inset = MediaQuery.viewPaddingOf(context).bottom;
    return inset > 18 ? inset : 18;
  }

  final int currentIndex;
  final List<BottomNavItem> items;
  final ValueChanged<int> onTap;

  const AppBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.items,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 8, 16, _bottomGap(context)),
      child: Container(
        height: 64,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(32),
          boxShadow: [
            BoxShadow(
              color: AppColors.ink.withValues(alpha: 0.25),
              blurRadius: 30,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (final item in items)
              // The selected tab keeps its full width, the others may shrink
              Flexible(
                flex: item.index == currentIndex ? 0 : 1,
                child: _NavTab(
                  item: item,
                  selected: item.index == currentIndex,
                  onTap: () => onTap(item.index),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _NavTab extends StatelessWidget {
  final BottomNavItem item;
  final bool selected;
  final VoidCallback onTap;

  const _NavTab({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.ink : AppColors.onPrimarySoft;
    return AppTappable(
      onTap: onTap,
      selected: selected,
      semanticLabel: item.label,
      child: AnimatedContainer(
        duration: AppConstants.shortAnimation,
        curve: Curves.easeOut,
        height: 48,
        constraints: BoxConstraints(maxWidth: selected ? 200 : 48),
        padding: EdgeInsets.only(
          left: selected ? 12 : 4,
          right: selected ? 16 : 4,
        ),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.peach
              : AppColors.peach.withValues(alpha: 0),
          borderRadius: BorderRadius.circular(24),
        ),
        child: AnimatedSize(
          duration: AppConstants.shortAnimation,
          curve: Curves.easeOut,
          child: Row(
            mainAxisSize: selected ? MainAxisSize.min : MainAxisSize.max,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AppIcon(item.icon, color: color, strokeWidth: selected ? 2 : 1.8),
              if (selected)
                // Flexible + clip, because the tab is still growing at first
                Flexible(
                  child: Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: ExcludeSemantics(
                      child: Text(
                        item.label,
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.clip,
                        // The bar has a fixed height, so limit large text
                        textScaler: MediaQuery.textScalerOf(
                          context,
                        ).clamp(maxScaleFactor: 1.1),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
