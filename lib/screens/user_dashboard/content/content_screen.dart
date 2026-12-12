import 'dart:ui' show ImageFilter;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '/data/base_class/base_screen.dart';
import '/data/models/content_item.dart';
import '/screens/user_dashboard/content/content_controller.dart';
import '/widgets/app_bottom_nav_bar.dart';
import '/widgets/app_exercise_thumb.dart';
import '/widgets/app_kit.dart';
import '/widgets/app_video_view.dart';

/// "Clinic feed" tab: full-screen posts, swipe up for the next one.
class ContentScreen extends BaseScreenView<ContentController> {
  const ContentScreen({super.key});

  @override
  Widget buildView(BuildContext context) {
    return GetBuilder<ContentController>(
      id: ContentController.feedId,
      builder: (controller) {
        final items = controller.visibleItems;
        return Stack(
          fit: StackFit.expand,
          children: [
            if (items.isEmpty)
              _EmptyFeed(controller: controller)
            else
              PageView.builder(
                key: ValueKey(controller.pageController),
                controller: controller.pageController,
                scrollDirection: Axis.vertical,
                itemCount: items.length,
                onPageChanged: controller.onPageChanged,
                itemBuilder: (context, index) => _Post(
                  controller: controller,
                  item: items[index],
                  isActive: index == controller.page,
                ),
              ),
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              child: _FeedHeader(controller: controller),
            ),
          ],
        );
      },
    );
  }
}

class _FeedHeader extends StatelessWidget {
  final ContentController controller;

  const _FeedHeader({required this.controller});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x8C000000), Color(0x00000000)],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Clinic feed'.tr,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  AppIconButton(
                    controller.muted ? AppIcons.soundOff : AppIcons.soundOn,
                    tooltip: controller.muted ? 'Turn sound on'.tr : 'Mute'.tr,
                    color: Colors.white,
                    background: Colors.black.withValues(alpha: 0.35),
                    onTap: controller.onToggleMute,
                  ),
                ],
              ),
            ),
            AppChipRow(
              labels: ContentController.filters,
              selectedIndex: controller.filter,
              onChanged: controller.onFilterChanged,
              onDark: true,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            ),
          ],
        ),
      ),
    );
  }
}

/// The whole picture, never cut: a poster keeps all its text. The space
/// around it is filled with a blurred copy.
class _PostImage extends StatelessWidget {
  final ContentItem item;

  const _PostImage({required this.item});

  @override
  Widget build(BuildContext context) {
    final url = AppContentCover.imageUrlOf(item);
    if (url == null) return AppContentCover(item: item);
    return Stack(
      fit: StackFit.expand,
      children: [
        ImageFiltered(
          imageFilter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: CachedNetworkImage(
            imageUrl: url,
            fit: BoxFit.cover,
            errorWidget: (_, _, _) => const SizedBox.shrink(),
          ),
        ),
        const ColoredBox(color: Color(0x59000000)),
        CachedNetworkImage(
          imageUrl: url,
          fit: BoxFit.contain,
          placeholder: (_, _) => const SizedBox.shrink(),
          errorWidget: (_, _, _) => AppContentCover(item: item),
        ),
      ],
    );
  }
}

class _Post extends StatelessWidget {
  final ContentController controller;
  final ContentItem item;
  final bool isActive;

  const _Post({
    required this.controller,
    required this.item,
    required this.isActive,
  });

  @override
  Widget build(BuildContext context) {
    final saved = controller.isSaved(item);
    final description = item.description?.trim() ?? '';
    final clearance = AppBottomNavBar.clearance(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(
          color: AppColors.media,
          child: item.type == ContentType.video
              ? AppVideoView(
                  item: item,
                  isActive: isActive,
                  muted: controller.muted,
                  cover: true,
                )
              : _PostImage(item: item),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: IgnorePointer(
            child: Container(
              padding: EdgeInsets.fromLTRB(16, 60, 84, clearance),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x00000000), Color(0xBF000000)],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  if (description.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      description,
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.45,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        Positioned(
          right: 14,
          bottom: clearance + 24,
          child: AppTappable(
            onTap: () => controller.onToggleSave(item),
            semanticLabel: saved ? 'Remove from saved'.tr : 'Save post'.tr,
            child: Column(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.35),
                    shape: BoxShape.circle,
                  ),
                  child: AppIcon(
                    AppIcons.bookmark,
                    size: 26,
                    color: saved ? AppColors.peach : Colors.white,
                    filled: saved,
                  ),
                ),
                const SizedBox(height: 4),
                ExcludeSemantics(
                  child: Text(
                    saved ? 'Saved'.tr : 'Save'.tr,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _EmptyFeed extends StatelessWidget {
  final ContentController controller;

  const _EmptyFeed({required this.controller});

  @override
  Widget build(BuildContext context) {
    if (controller.loading) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.white),
      );
    }
    final message = controller.failed
        ? 'Could not load the feed. Check your internet connection.'.tr
        : controller.filter == ContentController.savedFilter
        ? 'Posts you save will show up here.'.tr
        : 'No posts here yet.'.tr;
    return Padding(
      padding: const EdgeInsets.all(40),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AppIconTile(
            AppIcons.feed,
            size: 88,
            iconSize: 38,
            radius: 44,
            background: Colors.white.withValues(alpha: 0.1),
            color: Colors.white,
          ),
          const SizedBox(height: 16),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              height: 1.5,
              color: Colors.white,
            ),
          ),
          if (controller.failed) ...[
            const SizedBox(height: 16),
            AppButton(
              'Try again'.tr,
              style: AppButtonStyle.white,
              height: 46,
              onPressed: controller.loadContent,
            ),
          ],
        ],
      ),
    );
  }
}
