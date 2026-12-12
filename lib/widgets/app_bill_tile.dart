import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '/data/models/bill.dart';
import '/utils/formatters.dart';
import '/widgets/app_kit.dart';

/// One saved bill in a list (patient's bills and the doctor's patient page).
class AppBillTile extends StatelessWidget {
  final Bill bill;
  final VoidCallback onTap;
  final VoidCallback? onDelete;

  const AppBillTile({
    super.key,
    required this.bill,
    required this.onTap,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final sessions = bill.totalSessions == 1
        ? '@count session'.trParams({'count': '${bill.totalSessions}'})
        : '@count sessions'.trParams({'count': '${bill.totalSessions}'});
    return AppCard(
      outlined: true,
      radius: 16,
      padding: const EdgeInsets.all(14),
      onTap: onTap,
      child: Row(
        children: [
          const AppIconTile(AppIcons.receipt),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  bill.isHomeTreatment
                      ? '@sessions at home'.trParams({'sessions': sessions})
                      : sessions,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                Text(
                  bill.periodLabel.isNotEmpty
                      ? bill.periodLabel
                      : DateFormat('d MMM y').format(bill.createdAt.toLocal()),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: AppColors.muted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Text(
            formatRupees(bill.totalAmount),
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          if (onDelete != null)
            AppIconButton(
              AppIcons.trash,
              tooltip: 'Delete bill'.tr,
              iconSize: 20,
              color: AppColors.danger,
              onTap: onDelete,
            ),
        ],
      ),
    );
  }
}
