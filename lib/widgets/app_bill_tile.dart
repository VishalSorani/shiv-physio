import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_constants.dart';
import '../data/models/bill.dart';

/// One saved bill in a list (Patient Details and the patient's My Bills).
class AppBillTile extends StatelessWidget {
  final Bill bill;
  final bool isDark;
  final VoidCallback onTap;
  final VoidCallback? onDelete;

  const AppBillTile({
    super.key,
    required this.bill,
    required this.isDark,
    required this.onTap,
    this.onDelete,
  });

  static const Color _navy = Color(0xFF1B4F72);

  @override
  Widget build(BuildContext context) {
    final amount = NumberFormat('#,##,##0', 'en_IN').format(bill.totalAmount);
    final created = DateFormat('d MMM yyyy').format(bill.createdAt.toLocal());
    final period = bill.periodLabel;
    final titleColor = isDark ? Colors.white : const Color(0xFF111518);
    final subColor = isDark ? Colors.grey.shade400 : Colors.grey.shade600;

    return Material(
      color: isDark ? AppColors.surfaceDark : Colors.white,
      borderRadius: BorderRadius.circular(AppConstants.radiusLarge),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppConstants.radiusLarge),
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        child: Container(
          padding: const EdgeInsets.all(AppConstants.spacing3),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppConstants.radiusLarge),
            border: Border.all(
              color: isDark ? Colors.grey.shade800 : Colors.grey.shade200,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: _navy.withValues(alpha: isDark ? 0.35 : 0.1),
                  borderRadius: BorderRadius.circular(
                    AppConstants.radiusMedium,
                  ),
                ),
                child: Icon(
                  Icons.receipt_long,
                  color: isDark ? Colors.white : _navy,
                ),
              ),
              const SizedBox(width: AppConstants.spacing3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            'Rs. $amount/-',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: AppConstants.body1Size,
                              fontWeight: FontWeight.bold,
                              color: titleColor,
                            ),
                          ),
                        ),
                        if (bill.isHomeTreatment) ...[
                          const SizedBox(width: AppConstants.spacing2),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.orange.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'HOME',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: Colors.orange.shade800,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [
                        if (period.isNotEmpty) period,
                        '${bill.totalSessions} session${bill.totalSessions == 1 ? '' : 's'}',
                      ].join(' · '),
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: AppConstants.body2Size,
                        color: subColor,
                      ),
                    ),
                    Text(
                      'Created $created',
                      style: TextStyle(
                        fontSize: AppConstants.captionSize,
                        color: subColor,
                      ),
                    ),
                  ],
                ),
              ),
              if (onDelete != null)
                IconButton(
                  tooltip: 'Delete bill',
                  onPressed: onDelete,
                  icon: Icon(Icons.delete_outline, color: Colors.red.shade400),
                )
              else
                Icon(Icons.chevron_right, color: subColor),
            ],
          ),
        ),
      ),
    );
  }
}
