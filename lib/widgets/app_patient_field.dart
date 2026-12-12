import 'package:get/get.dart';
import 'package:flutter/material.dart';

import '/core/constants/app_colors.dart';
import '/data/models/user.dart';
import '/utils/formatters.dart';
import 'app_avatar.dart';
import 'app_card.dart';
import 'app_icon.dart';
import 'app_list_rows.dart';

/// Card showing the chosen patient, or a prompt to choose one.
/// Without [onTap] the patient cannot be changed.
class AppPatientField extends StatelessWidget {
  final User? patient;
  final VoidCallback? onTap;

  const AppPatientField({super.key, required this.patient, this.onTap});

  @override
  Widget build(BuildContext context) {
    final person = patient;
    final details = person == null
        ? 'Search by name or phone'.tr
        : [
            formatAgeGender(person),
            person.phone ?? '',
          ].where((s) => s.trim().isNotEmpty).join(' · ');
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          if (person == null)
            const AppIconTile(AppIcons.person)
          else
            AppAvatar(
              name: person.fullName ?? 'Patient'.tr,
              imageUrl: person.avatarUrl,
            ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  person == null
                      ? 'Choose patient'.tr
                      : person.fullName ?? 'Patient'.tr,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                if (details.isNotEmpty)
                  Text(
                    details,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.muted,
                    ),
                  ),
              ],
            ),
          ),
          if (onTap != null)
            Text(
              person == null ? 'Choose'.tr : 'Change'.tr,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
        ],
      ),
    );
  }
}
