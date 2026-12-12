import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '/core/constants/app_colors.dart';

/// Photo, or initials when there is no photo.
class AppAvatar extends StatelessWidget {
  final String name;
  final String? imageUrl;
  final double size;
  final Color background;
  final Color foreground;

  /// Corner radius; a circle when null.
  final double? radius;

  const AppAvatar({
    super.key,
    required this.name,
    this.imageUrl,
    this.size = 44,
    this.background = AppColors.avatar,
    this.foreground = AppColors.primary,
    this.radius,
  });

  static String initialsOf(String name) {
    final parts = name
        .replaceFirst(RegExp(r'^dr\.?\s+', caseSensitive: false), '')
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    final first = parts.first.characters.first;
    final last = parts.length > 1 ? parts.last.characters.first : '';
    return '$first$last'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final fallback = Center(
      child: Text(
        initialsOf(name),
        style: TextStyle(
          fontSize: size * 0.37,
          fontWeight: FontWeight.w700,
          color: foreground,
        ),
      ),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius ?? size / 2),
      child: Container(
        width: size,
        height: size,
        color: background,
        child: imageUrl == null || imageUrl!.isEmpty
            ? fallback
            : CachedNetworkImage(
                imageUrl: imageUrl!,
                fit: BoxFit.cover,
                placeholder: (_, _) => fallback,
                errorWidget: (_, _, _) => fallback,
              ),
      ),
    );
  }
}
