import 'package:flutter/material.dart';

import '/core/constants/app_colors.dart';
import '/core/constants/app_constants.dart';

/// Simple bar chart: one bar per label, with the count above it.
/// Bars grow when the values change; [highlighted] is drawn in teal (-1 for
/// none). Bars and labels get narrower when there are many.
class AppBarChart extends StatelessWidget {
  final List<String> labels;
  final List<int> values;
  final int highlighted;
  final double barHeight;

  const AppBarChart({
    super.key,
    required this.labels,
    required this.values,
    required this.highlighted,
    this.barHeight = 74,
  });

  @override
  Widget build(BuildContext context) {
    final max = values.fold(1, (a, b) => a > b ? a : b);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final (i, value) in values.indexed)
          Expanded(
            child: Semantics(
              label: '${labels[i]}: $value',
              excludeSemantics: true,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    value == 0 ? '' : '$value',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: i == highlighted
                          ? AppColors.primary
                          : AppColors.muted,
                    ),
                  ),
                  const SizedBox(height: 4),
                  AnimatedContainer(
                    duration: AppConstants.longAnimation,
                    curve: Curves.easeOutCubic,
                    width: double.infinity,
                    constraints: const BoxConstraints(maxWidth: 26),
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    height: value == 0 ? 3 : barHeight * value / max,
                    decoration: BoxDecoration(
                      color: i == highlighted
                          ? AppColors.primary
                          : value == 0
                          ? AppColors.track
                          : AppColors.avatar,
                      borderRadius: BorderRadius.circular(value == 0 ? 2 : 6),
                    ),
                  ),
                  const SizedBox(height: 6),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      labels[i],
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: i == highlighted
                            ? FontWeight.w800
                            : FontWeight.w500,
                        color: i == highlighted
                            ? AppColors.ink
                            : AppColors.muted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
