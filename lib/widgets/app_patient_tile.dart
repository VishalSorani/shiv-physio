import 'package:get/get.dart';
import 'package:flutter/material.dart';

import '/core/constants/app_colors.dart';
import '/data/models/patient_display.dart';
import '/utils/formatters.dart';
import 'app_avatar.dart';
import 'app_badge.dart';
import 'app_tappable.dart';

/// One patient in a list. Rows join into a single white card: [isFirst] and
/// [isLast] round its corners.
class AppPatientTile extends StatelessWidget {
  final PatientDisplay item;
  final bool isFirst;
  final bool isLast;
  final VoidCallback onTap;

  const AppPatientTile({
    super.key,
    required this.item,
    required this.isFirst,
    required this.isLast,
    required this.onTap,
  });

  /// "34 · Male · Last visit 10 Dec"
  String get _details => [
    formatAgeGender(item.patient),
    if (item.nextAppointment != null)
      'Next: @time'.trParams({'time': formatVisitTime(item.nextAppointment!)})
    else if (item.lastAppointment != null)
      'Last visit @day'.trParams({
        'day': formatRelativeDay(item.lastAppointment!.startAt),
      })
    else
      'No visits yet'.tr,
  ].where((s) => s.isNotEmpty).join(' · ');

  @override
  Widget build(BuildContext context) {
    final name = item.patient.fullName?.trim() ?? '';
    const radius = Radius.circular(22);
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(
          top: isFirst ? radius : Radius.zero,
          bottom: isLast ? radius : Radius.zero,
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: AppTappable(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 65),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: isLast
              ? null
              : const BoxDecoration(
                  border: Border(bottom: BorderSide(color: AppColors.border)),
                ),
          child: Row(
            children: [
              AppAvatar(
                name: name.isEmpty ? 'Patient'.tr : name,
                imageUrl: item.patient.avatarUrl,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name.isEmpty ? 'Patient'.tr : name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    Text(
                      _details,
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
              if (item.isNew || item.activePlan != null) ...[
                const SizedBox(width: 10),
                AppBadge(
                  item.activePlan == null ? 'New'.tr : 'Active plan'.tr,
                  tone: item.activePlan == null ? AppTone.orange : AppTone.teal,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
