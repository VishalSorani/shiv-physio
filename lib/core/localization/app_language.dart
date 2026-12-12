import 'dart:ui';

import 'package:get/get.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

import '/data/service/storage_service.dart';
import 'gujarati_common.dart';
import 'gujarati_doctor.dart';
import 'gujarati_patient.dart';

/// Languages of the app. Gujarati is used until the person picks another one.
enum AppLanguage {
  gujarati('gu', 'ગુજરાતી'),
  english('en', 'English');

  const AppLanguage(this.code, this.label);

  final String code;

  /// Name of the language, written in that language.
  final String label;

  Locale get locale => Locale(code);

  static const AppLanguage fallback = gujarati;

  static AppLanguage get current => fromCode(Get.locale?.languageCode);

  static AppLanguage fromCode(String? code) =>
      values.firstWhere((l) => l.code == code, orElse: () => fallback);

  /// Language chosen on this phone. Call once before the app starts.
  static Future<AppLanguage> load(StorageService storage) async {
    await initializeDateFormatting();
    final language = fromCode(storage.getLanguage());
    Intl.defaultLocale = language.code;
    return language;
  }

  /// Switches the whole app to this language and remembers it.
  Future<void> apply(StorageService storage) async {
    await storage.setLanguage(code);
    Intl.defaultLocale = code;
    await Get.updateLocale(locale);
  }
}

/// Texts are written in English in the code and looked up here with `.tr`.
/// A text that is missing from the Gujarati files shows in English.
class AppTranslations extends Translations {
  static const Map<String, String> gujarati = {
    ...gujaratiCommon,
    ...gujaratiPatient,
    ...gujaratiDoctor,
  };

  @override
  Map<String, Map<String, String>> get keys => {
    AppLanguage.gujarati.code: gujarati,
    AppLanguage.english.code: const {},
  };
}
