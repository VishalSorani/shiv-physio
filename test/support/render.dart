import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:shiv_physio_app/core/localization/app_language.dart';
import 'package:shiv_physio_app/theme/app_theme.dart';

Future<void> loadAppFonts() async {
  final loader = FontLoader('PlusJakartaSans');
  for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
    loader.addFont(rootBundle.load('assets/fonts/PlusJakartaSans-$weight.ttf'));
  }
  await loader.load();

  // Only to look at the pages in Gujarati: APP_LANG=gu and a Gujarati font
  final font = Platform.environment['GUJARATI_FONT'];
  if (font != null) {
    final bytes = File(font).readAsBytesSync();
    await (FontLoader(
      _gujaratiFont,
    )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
  }
  if (_language != null) {
    await initializeDateFormatting();
    Intl.defaultLocale = _language;
  }
}

const _gujaratiFont = 'TestGujarati';
final String? _language = Platform.environment['APP_LANG'];

ThemeData get _theme {
  final theme = AppTheme.light;
  return theme.copyWith(
    textTheme: theme.textTheme.apply(fontFamilyFallback: [_gujaratiFont]),
  );
}

final _boundary = GlobalKey();

/// Shows [screen] on a 412x915 phone. Set RENDER_DIR to also save a PNG.
Future<void> render(
  WidgetTester tester,
  String name,
  Widget screen, {
  Size size = const Size(412, 915),
  double textScale = 1,
  Future<void> Function()? before,
}) async {
  debugDisableShadows = false;
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    RepaintBoundary(
      key: _boundary,
      child: GetMaterialApp(
        debugShowCheckedModeBanner: false,
        theme: _theme,
        translations: AppTranslations(),
        locale: _language == null
            ? null
            : AppLanguage.fromCode(_language).locale,
        supportedLocales: [for (final l in AppLanguage.values) l.locale],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: screen,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
      ),
    ),
  );
  await settle(tester);
  await before?.call();
  await settle(tester);
  await save(tester, name);
  debugDisableShadows = true;
}

/// pumpAndSettle that tolerates endless spinners.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 20; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Future<void> save(WidgetTester tester, String name) async {
  final dir = Platform.environment['RENDER_DIR'];
  if (dir == null) return;
  final boundary =
      _boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage();
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    await File('$dir/$name.png').writeAsBytes(bytes!.buffer.asUint8List());
  });
}
