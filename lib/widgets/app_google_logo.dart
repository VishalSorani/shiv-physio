import 'package:flutter/material.dart';

import 'app_icon.dart';

/// Four-colour Google "G".
class AppGoogleLogo extends StatelessWidget {
  final double size;

  const AppGoogleLogo({super.key, this.size = 20});

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: const _GooglePainter());
}

class _GooglePainter extends CustomPainter {
  const _GooglePainter();

  static const _parts = [
    (
      Color(0xFFEA4335),
      'M24 9.5c3.5 0 6.6 1.2 9 3.5l6.7-6.7C35.6 2.4 30.2 0 24 0 14.6 0 6.6 5.4 2.7 13.3l7.8 6C12.4 13.7 17.7 9.5 24 9.5z',
    ),
    (
      Color(0xFF4285F4),
      'M46.5 24.5c0-1.6-.1-3.1-.4-4.5H24v9h12.7c-.6 3-2.3 5.5-4.8 7.2l7.5 5.8c4.4-4 7.1-10 7.1-17.5z',
    ),
    (
      Color(0xFFFBBC05),
      'M10.5 28.7c-.5-1.5-.8-3-.8-4.7s.3-3.2.8-4.7l-7.8-6C1 16.6 0 20.2 0 24s1 7.4 2.7 10.7z',
    ),
    (
      Color(0xFF34A853),
      'M24 48c6.5 0 11.9-2.1 15.9-5.8l-7.5-5.8c-2.1 1.4-4.9 2.3-8.4 2.3-6.3 0-11.6-4.2-13.5-9.9l-7.8 6C6.6 42.6 14.6 48 24 48z',
    ),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 48);
    for (final (color, data) in _parts) {
      canvas.drawPath(parseSvgPath(data), Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_GooglePainter oldDelegate) => false;
}
