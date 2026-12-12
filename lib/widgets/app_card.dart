import 'package:flutter/material.dart';

import '/core/constants/app_colors.dart';
import 'app_tappable.dart';

/// White rounded card with a soft shadow.
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final VoidCallback? onTap;

  /// Hairline border instead of the shadow (list rows).
  final bool outlined;

  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 22,
    this.onTap,
    this.outlined = false,
  });

  static List<BoxShadow> get shadow => [
    BoxShadow(
      color: AppColors.ink.withValues(alpha: 0.05),
      blurRadius: 2,
      offset: const Offset(0, 1),
    ),
    BoxShadow(
      color: AppColors.ink.withValues(alpha: 0.06),
      blurRadius: 24,
      offset: const Offset(0, 8),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final card = Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(radius),
        border: outlined ? Border.all(color: AppColors.border) : null,
        boxShadow: outlined ? null : shadow,
      ),
      child: child,
    );
    return onTap == null ? card : AppTappable(onTap: onTap, child: card);
  }
}

/// Teal highlight card, optionally with the peach ring decoration.
class AppHeroCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final bool showRing;

  const AppHeroCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 24,
    this.showRing = false,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: ColoredBox(
        color: AppColors.primary,
        child: Stack(
          children: [
            if (showRing)
              Positioned(
                right: -50,
                top: -30,
                child: Container(
                  width: 170,
                  height: 170,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.peach.withValues(alpha: 0.14),
                      width: 26,
                    ),
                  ),
                ),
              ),
            SizedBox(
              width: double.infinity,
              child: Padding(
                padding: padding,
                child: DefaultTextStyle.merge(
                  style: const TextStyle(color: Colors.white),
                  child: child,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Section title with an optional trailing widget.
class AppSectionTitle extends StatelessWidget {
  final String title;
  final Widget? trailing;

  const AppSectionTitle(this.title, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.17,
              color: AppColors.ink,
            ),
          ),
        ),
        ?trailing,
      ],
    );
  }
}

/// Small grey capitals used above groups ("MORNING").
class AppOverline extends StatelessWidget {
  final String text;
  final Color color;

  const AppOverline(this.text, {super.key, this.color = AppColors.muted});

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.5,
        color: color,
      ),
    );
  }
}

/// Amber notice box.
class AppNotice extends StatelessWidget {
  final Widget icon;
  final String text;

  const AppNotice({super.key, required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.warningBg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          icon,
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 13,
                height: 1.45,
                color: AppColors.warning,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
