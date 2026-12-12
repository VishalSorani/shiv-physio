import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '/core/constants/app_constants.dart';

/// Tap target with a small press-in animation and haptic tick.
class AppTappable extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final String? semanticLabel;
  final bool? selected;

  const AppTappable({
    super.key,
    required this.child,
    required this.onTap,
    this.semanticLabel,
    this.selected,
  });

  @override
  State<AppTappable> createState() => _AppTappableState();
}

class _AppTappableState extends State<AppTappable> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (widget.onTap == null || _pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: widget.onTap != null,
      selected: widget.selected,
      label: widget.semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _setPressed(true),
        onTapUp: (_) => _setPressed(false),
        onTapCancel: () => _setPressed(false),
        onTap: widget.onTap == null
            ? null
            : () {
                HapticFeedback.selectionClick();
                widget.onTap!();
              },
        child: AnimatedScale(
          scale: _pressed ? 0.97 : 1,
          duration: AppConstants.microAnimation,
          child: widget.child,
        ),
      ),
    );
  }
}
