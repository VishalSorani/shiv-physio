import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shiv_physio_app/core/localization/app_language.dart';
import 'package:shiv_physio_app/core/localization/notification_text.dart';

final _param = RegExp(r'@\w+');
Set<String> _params(String text) => {
  for (final m in _param.allMatches(text)) m[0]!,
};

void main() {
  setUp(() {
    Get.clearTranslations();
    Get.addTranslations(AppTranslations().keys);
  });

  test('Gujarati texts use only the values the English text has', () {
    for (final MapEntry(key: english, value: gujarati)
        in AppTranslations.gujarati.entries) {
      expect(_params(gujarati), _params(english), reason: english);
      expect(gujarati.trim(), isNotEmpty, reason: english);
    }
  });

  test('every text in the code has a Gujarati version', () {
    const single = r"'((?:[^'\\\n]|\\.)*)'";
    const double = r'"((?:[^"\\\n]|\\.)*)"';
    final piece = RegExp('$single|$double');
    final literal = RegExp('((?:(?:$single|$double)\\s*)+)\\.tr(?:Params)?\\b');
    final missing = <String>[];
    for (final file in Directory('lib').listSync(recursive: true)) {
      if (file is! File || !file.path.endsWith('.dart')) continue;
      for (final match in literal.allMatches(file.readAsStringSync())) {
        final text = [
          for (final p in piece.allMatches(match[1]!)) p[1] ?? p[2]!,
        ].join().replaceAll(r'\n', '\n').replaceAll(r"\'", "'");
        if (!AppTranslations.gujarati.containsKey(text)) {
          missing.add('${file.path}: $text');
        }
      }
    }
    expect(missing, isEmpty);
  });

  test('a notification is shown in the language of the reader', () {
    const english =
        'Your appointment request for 14/12/2026 at 11:00 has been declined. '
        'Reason: Clinic closed';
    const gujarati =
        'તમારી 14/12/2026, 11:00 ની એપોઇન્ટમેન્ટ મંજૂર થઈ નથી. '
        'કારણ: Clinic closed';
    final sent = NotificationText.outgoing(
      NotificationText.declined + NotificationText.reason,
      {'date': '14/12/2026', 'time': '11:00', 'reason': 'Clinic closed'},
    );
    expect(sent, gujarati);

    Get.locale = AppLanguage.gujarati.locale;
    expect(NotificationText.shown(english), gujarati);
    expect(
      NotificationText.shown('Appointment Confirmed'),
      isNot(contains('A')),
    );

    Get.locale = AppLanguage.english.locale;
    expect(NotificationText.shown(gujarati), english);
    expect(NotificationText.shown('Something else'), 'Something else');
  });
}
