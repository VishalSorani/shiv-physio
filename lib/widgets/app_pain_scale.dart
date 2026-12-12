import 'package:flutter/material.dart';

import '/core/constants/app_colors.dart';
import '/core/constants/app_constants.dart';
import 'app_tappable.dart';

/// Row of 0–10 buttons for rating pain.
class AppPainScale extends StatelessWidget {
  final int? value;
  final ValueChanged<int> onChanged;

  const AppPainScale({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i <= 10; i++) ...[
          if (i > 0) const SizedBox(width: 3),
          Expanded(
            child: AppTappable(
              selected: value == i,
              onTap: () => onChanged(i),
              child: AnimatedContainer(
                duration: AppConstants.shortAnimation,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: value == i ? AppColors.primary : Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: value == i ? AppColors.primary : AppColors.border,
                  ),
                ),
                child: Text(
                  '$i',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: value == i ? Colors.white : AppColors.body,
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
