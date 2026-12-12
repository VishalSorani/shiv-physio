import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '/core/localization/app_language.dart';
import '/data/service/storage_service.dart';
import 'app_kit.dart';

/// Menu row that shows the language and lets the person change it.
class AppLanguageRow extends StatelessWidget {
  const AppLanguageRow({super.key});

  @override
  Widget build(BuildContext context) {
    return AppMenuRow(
      icon: AppIcons.globe,
      title: 'Language'.tr,
      subtitle: AppLanguage.current.label,
      onTap: () async {
        final index = await showAppOptions(
          context,
          title: 'Choose language'.tr,
          options: [for (final l in AppLanguage.values) l.label],
          selectedIndex: AppLanguage.current.index,
        );
        if (index == null) return;
        await AppLanguage.values[index].apply(Get.find<StorageService>());
      },
    );
  }
}

/// Small button that switches straight to the other language, for the login
/// page.
class AppLanguageButton extends StatelessWidget {
  const AppLanguageButton({super.key});

  @override
  Widget build(BuildContext context) {
    final other = AppLanguage.values.firstWhere(
      (l) => l != AppLanguage.current,
    );
    return AppTappable(
      onTap: () => other.apply(Get.find<StorageService>()),
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.25),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const AppIcon(AppIcons.globe, size: 18, color: Colors.white),
            const SizedBox(width: 6),
            Text(
              other.label,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
