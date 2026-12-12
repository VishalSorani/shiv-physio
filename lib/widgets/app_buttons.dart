import 'package:flutter/material.dart';

import '/core/constants/app_colors.dart';
import 'app_icon.dart';
import 'app_tappable.dart';

enum AppButtonStyle {
  primary,
  outline,
  tint,
  danger,
  peach,
  onTeal,
  white,
  google,
}

/// Main button of the app.
class AppButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final AppButtonStyle style;
  final AppIcons? icon;

  /// Replaces [icon], e.g. the Google logo.
  final Widget? leading;
  final double height;
  final bool isLoading;

  const AppButton(
    this.label, {
    super.key,
    required this.onPressed,
    this.style = AppButtonStyle.primary,
    this.icon,
    this.leading,
    this.height = 54,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    final (background, foreground, border) = switch (style) {
      AppButtonStyle.primary => (
        AppColors.primary,
        Colors.white,
        AppColors.primary,
      ),
      AppButtonStyle.outline => (
        Colors.white,
        AppColors.primary,
        AppColors.border,
      ),
      AppButtonStyle.tint => (
        AppColors.tint,
        AppColors.primary,
        AppColors.tint,
      ),
      AppButtonStyle.danger => (
        Colors.white,
        AppColors.danger,
        AppColors.border,
      ),
      AppButtonStyle.peach => (AppColors.peach, AppColors.ink, AppColors.peach),
      AppButtonStyle.onTeal => (
        Colors.white.withValues(alpha: 0.12),
        Colors.white,
        Colors.transparent,
      ),
      AppButtonStyle.white => (Colors.white, AppColors.ink, Colors.white),
      AppButtonStyle.google => (Colors.white, AppColors.ink, AppColors.border),
    };
    final enabled = onPressed != null && !isLoading;
    return AppTappable(
      onTap: enabled ? onPressed : null,
      semanticLabel: label,
      child: Opacity(
        opacity: onPressed == null && !isLoading ? 0.45 : 1,
        child: Container(
          height: height,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(height < 48 ? 14 : 18),
            border: Border.all(color: border),
          ),
          child: Center(
            widthFactor: 1,
            child: isLoading
                ? SizedBox.square(
                    dimension: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: foreground,
                    ),
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (leading != null) ...[
                        leading!,
                        const SizedBox(width: 12),
                      ] else if (icon != null) ...[
                        AppIcon(icon!, size: 20, color: foreground),
                        const SizedBox(width: 8),
                      ],
                      Flexible(
                        child: ExcludeSemantics(
                          child: Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: height < 48 ? 14 : 15,
                              fontWeight: FontWeight.w700,
                              color: foreground,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

/// Round 44px icon button used in headers.
class AppIconButton extends StatelessWidget {
  final AppIcons icon;
  final String tooltip;
  final VoidCallback? onTap;
  final Color background;
  final Color color;
  final double size;
  final double iconSize;
  final bool elevated;
  final bool showDot;
  final Color? borderColor;

  const AppIconButton(
    this.icon, {
    super.key,
    required this.tooltip,
    required this.onTap,
    this.background = Colors.transparent,
    this.color = AppColors.ink,
    this.size = 44,
    this.iconSize = 22,
    this.elevated = false,
    this.showDot = false,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return AppTappable(
      onTap: onTap,
      semanticLabel: tooltip,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: background,
          shape: BoxShape.circle,
          border: borderColor == null ? null : Border.all(color: borderColor!),
          boxShadow: elevated
              ? [
                  BoxShadow(
                    color: AppColors.ink.withValues(alpha: 0.08),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            AppIcon(icon, size: iconSize, color: color),
            if (showDot)
              Positioned(
                top: 10,
                right: 11,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: AppColors.orange,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Floating action button with a label.
class AppFab extends StatelessWidget {
  final String label;
  final AppIcons icon;
  final VoidCallback onTap;

  const AppFab({
    super.key,
    required this.label,
    this.icon = AppIcons.plus,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppTappable(
      onTap: onTap,
      semanticLabel: label,
      child: Container(
        height: 56,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: AppColors.ink.withValues(alpha: 0.25),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppIcon(icon, color: Colors.white),
            const SizedBox(width: 8),
            ExcludeSemantics(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Small text action such as "See all" or "+ Add".
class AppTextLink extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;

  const AppTextLink(this.label, {super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return AppTappable(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppColors.primary,
          ),
        ),
      ),
    );
  }
}
