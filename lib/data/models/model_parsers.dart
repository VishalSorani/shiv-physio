/// Shared parsing helpers for data-layer models.
///
/// These helpers are intentionally simple (no codegen) and defensive against
/// Supabase / Dio decoding variations.
class ModelParsers {
  ModelParsers._();

  static DateTime? dateTimeOrNull(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) {
      // If it's already a DateTime, ensure it's UTC if it's not already
      return value.isUtc ? value : value.toUtc();
    }
    if (value is String && value.isNotEmpty) {
      try {
        // Supabase timestamptz columns return ISO8601 strings
        // DateTime.parse handles timezone-aware strings correctly
        final parsed = DateTime.parse(value);
        // Ensure we always return UTC DateTime
        return parsed.isUtc ? parsed : parsed.toUtc();
      } catch (e) {
        // If parsing fails, try without timezone info and assume UTC
        final parsed = DateTime.tryParse(value);
        if (parsed != null) {
          return parsed.toUtc();
        }
      }
    }
    return null;
  }

  /// A `date` column ("2026-12-13") as that day at local midnight. Never
  /// shifted to UTC: in India that would turn it into the day before.
  static DateTime? calendarDateOrNull(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return DateTime(value.year, value.month, value.day);
    final text = value.toString().trim();
    if (text.length < 10) return null;
    final parsed = DateTime.tryParse(text.substring(0, 10));
    return parsed == null
        ? null
        : DateTime(parsed.year, parsed.month, parsed.day);
  }

  static DateTime dateTime(dynamic value, {required DateTime fallback}) {
    return dateTimeOrNull(value) ?? fallback;
  }

  static bool boolValue(dynamic value, {required bool fallback}) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) {
      final v = value.trim().toLowerCase();
      if (v == 'true' || v == '1' || v == 'yes') return true;
      if (v == 'false' || v == '0' || v == 'no') return false;
    }
    return fallback;
  }

  static int? intOrNull(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }

  static int intValue(dynamic value, {required int fallback}) {
    return intOrNull(value) ?? fallback;
  }

  static String? stringOrNull(dynamic value) {
    if (value == null) return null;
    final s = value.toString();
    return s.isEmpty ? null : s;
  }
}
