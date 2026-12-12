import 'package:flutter/material.dart';
import 'package:path_parsing/path_parsing.dart';

/// Line icons drawn on a 24x24 grid. Each entry is SVG path data.
enum AppIcons {
  back(['M15 5l-7 7 7 7']),
  chevronRight(['M9 5l7 7-7 7']),
  chevronDown(['M6 9l6 6 6-6']),
  close(['M6 6l12 12M18 6 6 18']),
  plus(['M12 5v14M5 12h14']),
  check(['M5 12.5l4.5 4.5L19 7.5']),
  edit(['M4 20h4L19 9l-4-4L4 16z']),
  trash(['M4 7h16M9 7V4h6v3M6 7l1 13h10l1-13M10 11v5M14 11v5']),
  menu(['M4 6h16M4 12h16M4 18h16']),
  search(['M11 4a7 7 0 1 0 0 14a7 7 0 1 0 0-14z', 'M20 20l-4-4']),
  home(['M3 10.5 12 3l9 7.5', 'M5 9.5V21h14V9.5', 'M10 21v-6h4v6']),
  grid([
    'M4.5 3h4.5a1.5 1.5 0 0 1 1.5 1.5v4.5a1.5 1.5 0 0 1-1.5 1.5h-4.5a1.5 1.5 0 0 1-1.5-1.5v-4.5a1.5 1.5 0 0 1 1.5-1.5z',
    'M15 3h4.5a1.5 1.5 0 0 1 1.5 1.5v4.5a1.5 1.5 0 0 1-1.5 1.5h-4.5a1.5 1.5 0 0 1-1.5-1.5v-4.5a1.5 1.5 0 0 1 1.5-1.5z',
    'M4.5 13.5h4.5a1.5 1.5 0 0 1 1.5 1.5v4.5a1.5 1.5 0 0 1-1.5 1.5h-4.5a1.5 1.5 0 0 1-1.5-1.5v-4.5a1.5 1.5 0 0 1 1.5-1.5z',
    'M15 13.5h4.5a1.5 1.5 0 0 1 1.5 1.5v4.5a1.5 1.5 0 0 1-1.5 1.5h-4.5a1.5 1.5 0 0 1-1.5-1.5v-4.5a1.5 1.5 0 0 1 1.5-1.5z',
  ]),
  calendar([
    'M5 4.5h14a2 2 0 0 1 2 2v12.5a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V6.5a2 2 0 0 1 2-2z',
    'M3 9.5h18M8 2.5v4M16 2.5v4',
  ]),
  feed([
    'M7 3h10a4 4 0 0 1 4 4v10a4 4 0 0 1-4 4H7a4 4 0 0 1-4-4V7a4 4 0 0 1 4-4z',
    'M10 8.5v7l6-3.5z',
  ]),
  pulse(['M3 12h4l3-8 4 16 3-8h4']),
  person([
    'M12 4a4 4 0 1 0 0 8a4 4 0 1 0 0-8z',
    'M4 21c1.5-4 4.5-6 8-6s6.5 2 8 6',
  ]),
  people([
    'M9 4.5a3.5 3.5 0 1 0 0 7a3.5 3.5 0 1 0 0-7z',
    'M2.5 20c1-3.5 3.5-5 6.5-5s5.5 1.5 6.5 5',
    'M16 4.5a3.5 3.5 0 0 1 0 7M18 15c2 .7 3 2.3 3.5 5',
  ]),
  bell(['M6 16v-5a6 6 0 0 1 12 0v5l2 2H4z', 'M10 20a2 2 0 0 0 4 0']),
  pin(['M12 21s-7-6.5-7-12a7 7 0 0 1 14 0c0 5.5-7 12-7 12z', _pinDot]),
  phone([
    'M5 3h4l2 5-2.5 1.5a11 11 0 0 0 6 6L16 13l5 2v4a2 2 0 0 1-2 2A16 16 0 0 1 3 5a2 2 0 0 1 2-2z',
  ]),
  chat(['M4 5h16v11H9l-5 4z']),
  clock([_circle9, 'M12 7v5l3 2']),
  clipboard([
    'M7 4h10a2 2 0 0 1 2 2v13a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2V6a2 2 0 0 1 2-2z',
    'M9 4V2.5h6V4M9 10h6M9 14h6M9 18h3',
  ]),
  receipt(['M6 3h12v18l-3-2-3 2-3-2-3 2z', 'M9 8h6M9 12h6']),
  document(['M14 3H6v18h12V7z', 'M14 3v4h4M9 13h6M9 17h6']),
  file(['M7 3h7l5 5v13H7z', 'M14 3v5h5']),
  image([
    'M5 4h14a2 2 0 0 1 2 2v12a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V6a2 2 0 0 1 2-2z',
    'M8.5 8a1.5 1.5 0 1 0 0 3a1.5 1.5 0 1 0 0-3z',
    'M21 16l-5-5-9 9',
  ]),
  video([
    'M5 6h9a2 2 0 0 1 2 2v8a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V8a2 2 0 0 1 2-2z',
    'M16 10l5-3v10l-5-3z',
  ]),
  camera([
    'M4 8h3l2-3h6l2 3h3v11H4z',
    'M12 9.5a3.5 3.5 0 1 0 0 7a3.5 3.5 0 1 0 0-7z',
  ]),
  eye([
    'M2 12s3.5-7 10-7 10 7 10 7-3.5 7-10 7S2 12 2 12z',
    'M12 9a3 3 0 1 0 0 6a3 3 0 1 0 0-6z',
  ]),
  eyeOff([
    'M2 12s3.5-7 10-7 10 7 10 7-3.5 7-10 7S2 12 2 12z',
    'M12 9a3 3 0 1 0 0 6a3 3 0 1 0 0-6z',
    'M4 20 20 4',
  ]),
  upload(['M12 20V9M7 14l5-5 5 5M5 4h14']),
  download(['M12 4v11M7 10l5 5 5-5M5 20h14']),
  share([
    'M6 9.5a2.5 2.5 0 1 0 0 5a2.5 2.5 0 1 0 0-5z',
    'M18 3.5a2.5 2.5 0 1 0 0 5a2.5 2.5 0 1 0 0-5z',
    'M18 15.5a2.5 2.5 0 1 0 0 5a2.5 2.5 0 1 0 0-5z',
    'M8.2 10.8l7.6-3.6M8.2 13.2l7.6 3.6',
  ]),
  rupee(['M7 4h10M7 8.5h10M7 4c5 0 6 2.5 6 4.5S11 13 7 13l7 7']),
  walk([
    'M13 2a2 2 0 1 0 0 4a2 2 0 1 0 0-4z',
    'M9 21l2-6 3 3v3M8 11l3-3 3 2 3 2M11 8l-1 5',
  ]),
  block([_circle9, 'M5.6 5.6l12.8 12.8']),
  settings([
    'M12 9a3 3 0 1 0 0 6a3 3 0 1 0 0-6z',
    'M12 2v3M12 19v3M2 12h3M19 12h3M4.9 4.9 7 7M17 17l2.1 2.1M4.9 19.1 7 17M17 7l2.1-2.1',
  ]),
  printer(['M7 8V3h10v5M7 17H4V8h16v9h-3', 'M7 14h10v7H7z']),
  send(['M21 3L10 14', 'M21 3l-7 18-4-7-7-4z']),
  chart(['M4 20V10M10 20V4M16 20v-7M22 20H2']),
  play(['M8 5v14l11-7z']),
  bookmark(['M6 3h12v18l-6-4-6 4z']),
  globe([_circle9, 'M3 12h18M12 3c5 5 5 13 0 18M12 3c-5 5-5 13 0 18']),
  shield(['M12 3l8 3v6c0 5-3.5 8-8 9-4.5-1-8-4-8-9V6z']),
  soundOff(['M4 9h4l5-4v14l-5-4H4z', 'M17 9l4 6M21 9l-4 6']),
  soundOn([
    'M4 9h4l5-4v14l-5-4H4z',
    'M16.5 9a4.5 4.5 0 0 1 0 6M19 6.5a8 8 0 0 1 0 11',
  ]),
  signOut(['M10 4H5v16h5M15 8l4 4-4 4M19 12H9']),
  help([_circle9, 'M9.5 9.5a2.5 2.5 0 0 1 5 0c0 1.5-2.5 2-2.5 3.5M12 17h.01']);

  const AppIcons(this.paths);

  final List<String> paths;
}

const String _circle9 = 'M12 3a9 9 0 1 0 0 18a9 9 0 1 0 0-18z';
const String _pinDot = 'M12 6.5a2.5 2.5 0 1 0 0 5a2.5 2.5 0 1 0 0-5z';

/// Draws one of the [AppIcons].
class AppIcon extends StatelessWidget {
  final AppIcons icon;
  final double size;
  final Color? color;
  final double strokeWidth;

  /// Fill the shape as well as stroking it (e.g. the play triangle).
  final bool filled;

  const AppIcon(
    this.icon, {
    super.key,
    this.size = 22,
    this.color,
    this.strokeWidth = 1.8,
    this.filled = false,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _AppIconPainter(
        icon,
        color ?? IconTheme.of(context).color ?? const Color(0xFF0E2229),
        strokeWidth,
        filled,
      ),
    );
  }
}

class _AppIconPainter extends CustomPainter {
  _AppIconPainter(this.icon, this.color, this.strokeWidth, this.filled);

  final AppIcons icon;
  final Color color;
  final double strokeWidth;
  final bool filled;

  static final Map<AppIcons, Path> _cache = {};

  static Path _pathFor(AppIcons icon) => _cache.putIfAbsent(icon, () {
    final proxy = _PathProxy();
    for (final data in icon.paths) {
      writeSvgPathDataToPath(data, proxy);
    }
    return proxy.path;
  });

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final path = _pathFor(icon);
    if (filled) canvas.drawPath(path, Paint()..color = color);
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_AppIconPainter old) =>
      old.icon != icon ||
      old.color != color ||
      old.strokeWidth != strokeWidth ||
      old.filled != filled;
}

/// Turns SVG path data into a [Path].
Path parseSvgPath(String data) {
  final proxy = _PathProxy();
  writeSvgPathDataToPath(data, proxy);
  return proxy.path;
}

class _PathProxy extends PathProxy {
  final Path path = Path();

  @override
  void close() => path.close();

  @override
  void cubicTo(
    double x1,
    double y1,
    double x2,
    double y2,
    double x3,
    double y3,
  ) => path.cubicTo(x1, y1, x2, y2, x3, y3);

  @override
  void lineTo(double x, double y) => path.lineTo(x, y);

  @override
  void moveTo(double x, double y) => path.moveTo(x, y);
}
