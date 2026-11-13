import 'package:flutter/material.dart';

/// Colours and text styles of physio_report_generator.html (:root variables).
class BillReportTheme {
  BillReportTheme._();

  static const Color navy = Color(0xFF1B4F72);
  static const Color mid = Color(0xFF2471A3);
  static const Color lite = Color(0xFFEAF4FB);
  static const Color grd = Color(0xFFAED6F1);
  static const Color ink = Color(0xFF1A1A2E);
  static const Color mute = Color(0xFF6B7280);
  static const Color bg = Color(0xFFF0F6FB);
  static const Color accent = Color(0xFF2E86C1);
  static const Color danger = Color(0xFFC0392B);
  static const Color dangerBorder = Color(0xFFFCA5A5);
  static const Color dangerBg = Color(0xFFFFF5F5);

  static const String sans = 'DMSans';
  static const String serif = 'DMSerifDisplay';

  // .section-title
  static const TextStyle sectionTitle = TextStyle(
    fontFamily: sans,
    fontSize: 11.5,
    fontWeight: FontWeight.w600,
    color: mid,
    letterSpacing: 1.4,
  );

  // label
  static const TextStyle label = TextStyle(
    fontFamily: sans,
    fontSize: 13,
    fontWeight: FontWeight.w500,
    color: navy,
  );

  // input text
  static const TextStyle input = TextStyle(
    fontFamily: sans,
    fontSize: 14.5,
    color: ink,
  );

  // input, select, textarea
  static InputDecoration inputDecoration({String? hint, Widget? suffixIcon}) {
    OutlineInputBorder border(Color color, [double width = 1.5]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: color, width: width),
        );
    return InputDecoration(
      hintText: hint,
      hintStyle: input.copyWith(color: mute.withValues(alpha: 0.7)),
      isDense: true,
      filled: true,
      fillColor: lite,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: border(grd),
      enabledBorder: border(grd),
      focusedBorder: border(mid),
      suffixIcon: suffixIcon,
    );
  }
}
