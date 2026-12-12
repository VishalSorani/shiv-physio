import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '/data/base_class/base_screen.dart';
import '/data/models/content_item.dart';
import '/screens/doctor_dashboard/content/content_controller.dart';
import '/screens/doctor_dashboard/doctor_dashboard_controller.dart';
import '/widgets/app_bottom_nav_bar.dart';
import '/widgets/app_exercise_thumb.dart';
import '/widgets/app_kit.dart';

class ContentManagementScreen
    extends BaseScreenView<ContentManagementController> {
  const ContentManagementScreen({super.key});

  @override
  Widget buildView(BuildContext context) {
    final clearance = AppBottomNavBar.clearance(context);
    return GetBuilder<ContentManagementController>(
      id: ContentManagementController.contentId,
      builder: (c) => Stack(
        children: [
          Column(
            children: [
              AppPageHeader(
                title: 'Content'.tr,
                subtitle: "Shown in every patient's feed".tr,
                showBack: false,
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: AppSegmentedControl(
                  labels: c.tabLabels,
                  selectedIndex: c.showDrafts ? 1 : 0,
                  onChanged: c.onTabChanged,
                ),
              ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: c.refreshContentItems,
                  child: _content(c, clearance + 68),
                ),
              ),
            ],
          ),
          Positioned(
            right: 20,
            bottom: clearance + 4,
            child: AppFab(
              label: 'New post'.tr,
              icon: AppIcons.upload,
              onTap: Get.find<DoctorDashboardController>().newPost,
            ),
          ),
        ],
      ),
    );
  }

  Widget _content(ContentManagementController c, double bottomPadding) {
    final items = c.visibleItems;
    if (c.isLoading || c.failed || items.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          if (c.isLoading)
            const AppLoading()
          else if (c.failed)
            AppEmptyState(
              title: 'Could not load your posts'.tr,
              message: 'Check your internet connection and try again.'.tr,
              actionLabel: 'Try again'.tr,
              onAction: c.retry,
            )
          else
            AppEmptyState(
              icon: AppIcons.feed,
              title: c.showDrafts ? 'No drafts'.tr : 'No posts yet'.tr,
              message: c.showDrafts
                  ? 'Posts you save without publishing are kept here.'.tr
                  : 'Share an exercise video or a photo with your patients.'.tr,
            ),
        ],
      );
    }
    return GridView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(20, 0, 20, bottomPadding),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 6,
        crossAxisSpacing: 6,
        childAspectRatio: 120 / 164,
      ),
      itemCount: items.length,
      itemBuilder: (_, index) => _PostTile(
        item: items[index],
        isDark: index.isEven,
        onTap: () => c.onPostTap(items[index]),
      ),
    );
  }
}

class _PostTile extends StatelessWidget {
  final ContentItem item;
  final bool isDark;
  final VoidCallback onTap;

  const _PostTile({
    required this.item,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppTappable(
      onTap: onTap,
      semanticLabel: item.title,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Stack(
          fit: StackFit.expand,
          children: [
            AppContentCover(
              item: item,
              background: isDark ? AppColors.media : AppColors.mediaAlt,
            ),
            Positioned(
              top: 8,
              right: 8,
              child: AppIcon(
                item.type == ContentType.video
                    ? AppIcons.video
                    : AppIcons.image,
                size: 18,
                color: Colors.white,
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.fromLTRB(8, 16, 8, 8),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      AppColors.mediaDark.withValues(alpha: 0),
                      AppColors.mediaDark.withValues(alpha: 0.85),
                    ],
                  ),
                ),
                child: Text(
                  item.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    height: 1.25,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
