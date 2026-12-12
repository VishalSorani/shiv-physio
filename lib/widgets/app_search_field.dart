import 'package:get/get.dart';
import 'package:flutter/material.dart';

import '/core/constants/app_colors.dart';
import 'app_icon.dart';

/// White search box with a clear button while there is text.
class AppSearchField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;

  const AppSearchField({
    super.key,
    required this.controller,
    required this.hint,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: controller,
      builder: (context, value, _) => TextField(
        controller: controller,
        onChanged: onChanged,
        textInputAction: TextInputAction.search,
        style: const TextStyle(fontSize: 15, color: AppColors.ink),
        decoration: InputDecoration(
          hintText: hint,
          prefixIcon: const Padding(
            padding: EdgeInsets.only(left: 14, right: 12),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: AppIcon(AppIcons.search, size: 20, color: AppColors.muted),
            ),
          ),
          prefixIconConstraints: const BoxConstraints(minHeight: 48),
          suffixIcon: value.text.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Clear search'.tr,
                  icon: const AppIcon(
                    AppIcons.close,
                    size: 18,
                    color: AppColors.muted,
                  ),
                  onPressed: () {
                    controller.clear();
                    onChanged('');
                  },
                ),
        ),
      ),
    );
  }
}
