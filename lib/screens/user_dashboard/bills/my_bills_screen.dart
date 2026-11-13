import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../data/base_class/base_screen.dart';
import '../../../widgets/app_bill_tile.dart';
import '../../../widgets/app_custom_app_bar.dart';
import '../../bills/bill_viewer_screen.dart';
import 'my_bills_controller.dart';

/// Patient: list of bills shared by the doctor; tap to view / download.
class MyBillsScreen extends BaseScreenView<MyBillsController> {
  const MyBillsScreen({super.key});

  @override
  Widget buildView(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark
        ? AppColors.backgroundDark
        : AppColors.backgroundLight;
    final textColor = isDark ? Colors.white : const Color(0xFF111518);
    final subColor = isDark ? Colors.grey.shade400 : Colors.grey.shade600;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppCustomAppBar(
        title: 'My Bills',
        centerTitle: true,
        leading: IconButton(
          tooltip: 'Back',
          icon: Icon(Icons.arrow_back, color: textColor),
          onPressed: () {
            HapticFeedback.lightImpact();
            Get.back();
          },
        ),
      ),
      body: SafeArea(
        bottom: false,
        child: GetBuilder<MyBillsController>(
          id: MyBillsController.listId,
          builder: (controller) {
            if (controller.loading) {
              return const Center(child: CircularProgressIndicator());
            }

            Widget empty(IconData icon, String title, String message) =>
                ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(AppConstants.spacing6),
                  children: [
                    const SizedBox(height: 80),
                    Icon(icon, size: 56, color: subColor),
                    const SizedBox(height: AppConstants.spacing3),
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: AppConstants.body1Size,
                        fontWeight: FontWeight.bold,
                        color: textColor,
                      ),
                    ),
                    const SizedBox(height: AppConstants.spacing1),
                    Text(
                      message,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: AppConstants.body2Size,
                        color: subColor,
                      ),
                    ),
                  ],
                );

            return RefreshIndicator(
              onRefresh: controller.loadBills,
              color: AppColors.primary,
              child: controller.failed
                  ? empty(
                      Icons.cloud_off,
                      'Could not load bills',
                      'Pull down to try again.',
                    )
                  : controller.bills.isEmpty
                  ? empty(
                      Icons.receipt_long_outlined,
                      'No bills yet',
                      'Bills shared by your physiotherapist will appear here.',
                    )
                  : ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(AppConstants.spacing4),
                      itemCount: controller.bills.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppConstants.spacing3),
                      itemBuilder: (context, index) {
                        final bill = controller.bills[index];
                        return AppBillTile(
                          bill: bill,
                          isDark: isDark,
                          onTap: () =>
                              Get.to(() => BillViewerScreen(bill: bill)),
                        );
                      },
                    ),
            );
          },
        ),
      ),
    );
  }
}
