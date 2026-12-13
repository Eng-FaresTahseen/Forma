/// Small, forgiving JSON readers. The server is the source of truth, but a
/// missing or null field must never crash the UI.
double asDouble(Object? v, [double d = 0]) =>
    v is num ? v.toDouble() : (v is String ? double.tryParse(v) ?? d : d);

int asInt(Object? v, [int d = 0]) =>
    v is num ? v.toInt() : (v is String ? int.tryParse(v) ?? d : d);

String asString(Object? v, [String d = '']) => v is String ? v : d;

bool asBool(Object? v, [bool d = false]) => v is bool ? v : d;

Map<String, dynamic> asObject(Object? v) =>
    v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};

List<Map<String, dynamic>> asObjects(Object? v) => v is List
    ? [
        for (final e in v)
          if (e is Map) Map<String, dynamic>.from(e),
      ]
    : const [];

List<double> asDoubles(Object? v) =>
    v is List ? [for (final e in v) asDouble(e)] : const [];

/// ISO-8601 string -> local DateTime (the server sends UTC instants).
DateTime asDate(Object? v) => v is String
    ? (DateTime.tryParse(v)?.toLocal() ?? DateTime.now())
    : DateTime.now();

/// 2026-11-22 (local calendar date). The client always sends the date
/// explicitly so the server never has to guess the user's time zone.
String dateKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// fullGym -> FULL_GYM, chest -> CHEST
String apiName(Enum e) =>
    e.name.replaceAllMapped(RegExp(r'[A-Z]'), (m) => '_${m[0]}').toUpperCase();

/// FULL_GYM / full_gym / fullGym -> EquipmentAccess.fullGym
T parseEnum<T extends Enum>(List<T> values, Object? raw, T fallback) {
  if (raw is! String) return fallback;
  final k = raw.replaceAll('_', '').toLowerCase();
  for (final v in values) {
    if (v.name.toLowerCase() == k) return v;
  }
  return fallback;
}

/// The phone's offset from UTC in minutes (Cairo winter = 120). Sent to the
/// endpoints that must split instants into the user's calendar days.
int utcOffsetMinutes() => DateTime.now().timeZoneOffset.inMinutes;
