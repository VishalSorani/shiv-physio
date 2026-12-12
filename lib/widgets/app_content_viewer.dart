import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '/data/models/content_item.dart';
import 'app_exercise_thumb.dart';
import 'app_kit.dart';
import 'app_video_view.dart';

/// Opens a post full screen.
void showContentViewer(ContentItem item) =>
    Get.to(() => AppContentViewer(item: item), fullscreenDialog: true);

/// Full-screen viewer for a video or a photo (pinch to zoom).
class AppContentViewer extends StatelessWidget {
  final ContentItem item;

  const AppContentViewer({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    final description = item.description?.trim() ?? '';
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: AppColors.mediaDark,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    AppIconButton(
                      AppIcons.close,
                      tooltip: 'Close'.tr,
                      color: Colors.white,
                      onTap: () => Get.back(),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: item.type == ContentType.video
                    ? AppVideoView(item: item)
                    : InteractiveViewer(
                        maxScale: 4,
                        child: Image.network(
                          item.fileUrl,
                          fit: BoxFit.contain,
                          width: double.infinity,
                          loadingBuilder: (_, child, progress) =>
                              progress == null
                              ? child
                              : const Center(
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                  ),
                                ),
                          errorBuilder: (_, _, _) => const AppContentCover(),
                        ),
                      ),
              ),
              if (description.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    description,
                    maxLines: 5,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.45,
                      color: Colors.white,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
