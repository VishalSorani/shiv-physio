import 'package:get/get.dart';

import 'app_language.dart';

/// Text of the notifications the app sends.
///
/// The sender's phone writes the text, and does not know the language of the
/// receiver, so it is sent in Gujarati. The list in the app shows it again in
/// the language of the person reading it.
class NotificationText {
  NotificationText._();

  static const String booked =
      '@name has requested an appointment on @date at @time';
  static const String requested =
      'Your appointment request for @date at @time has been submitted';
  static const String confirmed =
      'Your appointment on @date at @time has been confirmed';
  static const String declined =
      'Your appointment request for @date at @time has been declined';
  static const String cancelledByDoctor =
      'Your appointment on @date at @time has been cancelled by @name';
  static const String cancelledByPatient =
      '@name has cancelled the appointment on @date at @time';
  static const String bill =
      'Your physiotherapy bill of Rs. @amount/- is ready. '
      'Open My Bills to view or download it.';

  /// Added to a template when a reason is given.
  static const String reason = '. Reason: @reason';

  // The ones with a reason come first, or the reason would end up in @name.
  static const List<String> _templates = [
    declined + reason,
    cancelledByDoctor + reason,
    cancelledByPatient + reason,
    booked,
    requested,
    confirmed,
    declined,
    cancelledByDoctor,
    cancelledByPatient,
    bill,
  ];

  /// [template] or a title, in the language notifications are sent in.
  static String outgoing(
    String template, [
    Map<String, String> params = const {},
  ]) => _fill(AppTranslations.gujarati[template] ?? template, params);

  /// A received title or message in the language of the app.
  static String shown(String text) {
    for (final MapEntry(key: english, value: gujarati)
        in AppTranslations.gujarati.entries) {
      if (text == english || text == gujarati) return english.tr;
    }
    for (final template in _templates) {
      for (final version in [template, AppTranslations.gujarati[template]]) {
        final params = version == null ? null : _read(version, text);
        if (params != null) {
          return _fill(template.tr, {
            for (final entry in params.entries) entry.key: entry.value.tr,
          });
        }
      }
    }
    return text;
  }

  static final RegExp _param = RegExp(r'@(\w+)');

  static String _fill(String template, Map<String, String> params) =>
      template.replaceAllMapped(_param, (m) => params[m[1]] ?? m[0]!);

  /// Values of the @parts of [template] in [text], or null if it differs.
  static Map<String, String>? _read(String template, String text) {
    final names = [for (final m in _param.allMatches(template)) m[1]!];
    final pattern = template.split(_param).map(RegExp.escape).join('(.+?)');
    final match = RegExp('^$pattern\$', dotAll: true).firstMatch(text);
    if (match == null) return null;
    return {for (final (index, name) in names.indexed) name: match[index + 1]!};
  }
}
