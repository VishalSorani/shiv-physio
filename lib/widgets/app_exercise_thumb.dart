import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '/core/constants/app_colors.dart';
import '/core/constants/app_constants.dart';
import '/data/models/content_item.dart';
import '/utils/video_cover.dart';
import 'app_icon.dart';
import 'app_tappable.dart';

/// Picture of a post or exercise: its image, a frame of its video, or a plain
/// cover with an icon when it has neither.
class AppContentCover extends StatelessWidget {
  final ContentItem? item;
  final Color background;
  final Color iconColor;

  /// Icon of the plain cover when there is no post.
  final AppIcons icon;
  final double iconSize;

  const AppContentCover({
    super.key,
    this.item,
    this.background = AppColors.media,
    this.iconColor = Colors.white,
    this.icon = AppIcons.pulse,
    this.iconSize = 32,
  });

  /// Image to show for a post, or null when it only has a video file.
  static String? imageUrlOf(ContentItem? item) {
    if (item == null) return null;
    final url = item.type == ContentType.image
        ? item.fileUrl
        : item.thumbnailUrl;
    // Older video posts have the video itself saved as their thumbnail
    final isVideoFile = item.type == ContentType.video && url == item.fileUrl;
    return url == null || url.isEmpty || isVideoFile ? null : url;
  }

  @override
  Widget build(BuildContext context) {
    final post = item;
    final isVideo = post?.type == ContentType.video;
    final plain = ColoredBox(
      color: background,
      child: Center(
        child: AppIcon(
          post == null
              ? icon
              : isVideo
              ? AppIcons.video
              : AppIcons.image,
          size: iconSize,
          color: iconColor,
        ),
      ),
    );
    final url = imageUrlOf(post);
    if (url != null) {
      return CachedNetworkImage(
        imageUrl: url,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        placeholder: (_, _) => ColoredBox(color: background),
        errorWidget: (_, _, _) => plain,
      );
    }
    if (!isVideo) return plain;
    return AppVideoCover(source: post!.fileUrl, placeholder: plain);
  }
}

/// A frame of a video, or [placeholder] until it is ready.
class AppVideoCover extends StatelessWidget {
  /// Web address or path on the phone.
  final String source;
  final Widget placeholder;

  const AppVideoCover({
    super.key,
    required this.source,
    required this.placeholder,
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: VideoCover.of(source),
      builder: (_, snapshot) {
        final file = snapshot.data;
        return AnimatedSwitcher(
          duration: AppConstants.mediumAnimation,
          layoutBuilder: (child, previous) =>
              Stack(fit: StackFit.expand, children: [...previous, ?child]),
          child: file == null
              ? placeholder
              : Image.file(file, key: ValueKey(file.path), fit: BoxFit.cover),
        );
      },
    );
  }
}

/// 64px rounded thumbnail of an exercise.
class AppExerciseThumb extends StatelessWidget {
  final ContentItem? demo;
  final double size;

  const AppExerciseThumb({super.key, this.demo, this.size = 64});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(size / 4),
      child: SizedBox.square(
        dimension: size,
        child: AppContentCover(
          item: demo,
          background: AppColors.tint,
          iconColor: AppColors.primary,
          iconSize: size * 0.45,
        ),
      ),
    );
  }
}

/// Round tick that fills green when checked.
class AppCheckCircle extends StatelessWidget {
  final bool checked;
  final String semanticLabel;
  final VoidCallback onTap;

  const AppCheckCircle({
    super.key,
    required this.checked,
    required this.semanticLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppTappable(
      onTap: onTap,
      semanticLabel: semanticLabel,
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: AnimatedContainer(
          duration: AppConstants.shortAnimation,
          width: 32,
          height: 32,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: checked ? AppColors.success : Colors.white,
            border: Border.all(
              color: checked ? AppColors.success : AppColors.outline,
              width: 2,
            ),
          ),
          child: checked
              ? const AppIcon(AppIcons.check, size: 18, color: Colors.white)
              : null,
        ),
      ),
    );
  }
}
