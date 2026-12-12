import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '/data/base_class/base_screen.dart';
import '/screens/bills/bill_viewer_screen.dart';
import '/screens/user_dashboard/bills/my_bills_controller.dart';
import '/utils/formatters.dart';
import '/widgets/app_bill_tile.dart';
import '/widgets/app_kit.dart';

/// Patient: bills shared by the doctor; tap to view or download.
class MyBillsScreen extends BaseScreenView<MyBillsController> {
  const MyBillsScreen({super.key});

  @override
  Widget buildView(BuildContext context) {
    return Scaffold(
      appBar: AppPageHeader(title: 'Bills'.tr),
      body: GetBuilder<MyBillsController>(
        id: MyBillsController.listId,
        builder: (c) => RefreshIndicator(
          onRefresh: c.loadBills,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
            children: [
              if (c.loading)
                const AppLoading()
              else if (c.bills.isEmpty)
                AppEmptyState(
                  icon: AppIcons.receipt,
                  title: c.failed
                      ? 'Could not load bills'.tr
                      : 'No bills yet'.tr,
                  message: c.failed
                      ? 'Check your internet connection and try again.'.tr
                      : 'Bills shared by your physiotherapist will show up '
                                'here.'
                            .tr,
                  actionLabel: c.failed ? 'Try again'.tr : null,
                  onAction: c.failed ? c.loadBills : null,
                )
              else ...[
                _TotalCard(controller: c),
                const SizedBox(height: 16),
                AppSectionTitle('All bills'.tr),
                const SizedBox(height: 10),
                for (final bill in c.bills) ...[
                  AppBillTile(
                    bill: bill,
                    onTap: () => Get.to(() => BillViewerScreen(bill: bill)),
                  ),
                  const SizedBox(height: 10),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _TotalCard extends StatelessWidget {
  final MyBillsController controller;

  const _TotalCard({required this.controller});

  @override
  Widget build(BuildContext context) {
    final bills = controller.bills;
    final total = bills.fold(0, (sum, b) => sum + b.totalAmount);
    final sessions = bills.fold(0, (sum, b) => sum + b.totalSessions);
    return AppHeroCard(
      radius: 26,
      padding: const EdgeInsets.all(18),
      showRing: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Total billed'.tr,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.onPrimarySoft,
            ),
          ),
          Text(
            formatRupees(total),
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Sessions billed'.tr,
                    style: const TextStyle(fontSize: 13, color: AppColors.tint),
                  ),
                ),
                Text(
                  '$sessions',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.peach,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
