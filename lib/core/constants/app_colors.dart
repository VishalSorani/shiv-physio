import 'package:flutter/material.dart';

/// App colour palette (teal + peach).
class AppColors {
  AppColors._();

  // Brand
  static const Color primary = Color(0xFF0F4C5C);
  static const Color primaryLight = Color(0xFF2A6372);
  static const Color primaryDark = Color(0xFF0B3A46);
  static const Color primarySoft = Color(0xFF1C5666);
  static const Color peach = Color(0xFFFFC285);
  static const Color onPeach = Color(0xFF5C3A12);

  // Accent (kept for existing call sites)
  static const Color accent = peach;
  static const Color accentLight = Color(0xFFFCEBDD);
  static const Color accentDark = Color(0xFFB4501A);

  // Text
  static const Color ink = Color(0xFF0E2229);
  static const Color body = Color(0xFF44575D);
  static const Color muted = Color(0xFF54666C);
  static const Color disabled = Color(0xFF7A8A90);

  // Surfaces
  static const Color background = Color(0xFFFFFFFF);
  static const Color canvas = Color(0xFFF3F6F7);
  static const Color surface = canvas;
  static const Color surfaceVariant = track;
  static const Color tint = Color(0xFFE3EEF0);
  static const Color avatar = Color(0xFFCCE1E6);
  static const Color neutral = Color(0xFFEBF0F1);
  static const Color track = Color(0xFFE1E8EA);
  static const Color border = Color(0xFFE2E9EB);
  static const Color dashed = Color(0xFF9DBAC1);
  static const Color outline = Color(0xFFB6C5CA);
  static const Color switchOff = Color(0xFFC8D3D7);

  // Text on the teal surfaces
  static const Color onPrimarySoft = Color(0xFFC5D9DE);
  static const Color onPrimaryMuted = Color(0xFFA6C3CA);

  // Dark media surfaces (feed, video covers)
  static const Color media = Color(0xFF173E48);
  static const Color mediaAlt = Color(0xFF24505C);
  static const Color mediaDark = Color(0xFF0B2229);

  // Semantic
  static const Color success = Color(0xFF1E7B3A);
  static const Color successBg = Color(0xFFE3F3E7);
  static const Color warning = Color(0xFF8A5A00);
  static const Color warningBg = Color(0xFFFFF1D1);
  static const Color danger = Color(0xFFB42318);
  static const Color dangerBg = Color(0xFFFDE8E6);
  static const Color orange = Color(0xFFB4501A);
  static const Color orangeBg = Color(0xFFFCEBDD);
  static const Color info = primary;

  // Aliases used by older screens
  static const Color onSurface = ink;
  static const Color onSurfaceVariant = muted;
  static const Color backgroundLight = canvas;
  static const Color backgroundDark = mediaDark;
  static const Color surfaceDark = media;
  static const Color privacyPurple = primaryLight;
  static const Color textPrimary = ink;
  static const Color textSecondary = muted;
  static const Color textOnPrimary = Colors.white;
}
