import '../l10n/app_locale.dart';

/// "Just now", "5 min ago", "3 h ago", "Yesterday", "Dec 4", "Dec 4, 2025".
/// [now] can be passed in (tests).
String formatWhen(DateTime when, {DateTime? now}) {
  final n = now ?? DateTime.now();
  final diff = n.difference(when);
  if (diff.isNegative || diff.inMinutes < 1) return 'Just now'.tr;
  if (diff.inMinutes < 60) return l10n('${diff.inMinutes} min ago', 'منذ ${diff.inMinutes} دقيقة');
  final sameDay =
      when.year == n.year && when.month == n.month && when.day == n.day;
  if (sameDay || diff.inHours < 12) return l10n('${diff.inHours} h ago', 'منذ ${diff.inHours} ساعة');
  final yesterday = DateTime(
    n.year,
    n.month,
    n.day,
  ).subtract(const Duration(days: 1));
  if (when.year == yesterday.year &&
      when.month == yesterday.month &&
      when.day == yesterday.day) {
    return 'Yesterday'.tr;
  }
  final m = [
    'Jan'.tr,
    'Feb'.tr,
    'Mar'.tr,
    'Apr'.tr,
    'May'.tr,
    'Jun'.tr,
    'Jul'.tr,
    'Aug'.tr,
    'Sep'.tr,
    'Oct'.tr,
    'Nov'.tr,
    'Dec'.tr,
  ];
  final base = '${m[when.month - 1]} ${when.day}';
  return when.year == n.year ? base : '$base, ${when.year}';
}

/// "12:05" (local time).
String formatClock(DateTime t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

/// 15000 -> "15,000"
String formatCount(int v) {
  final s = v.abs().toString();
  final b = StringBuffer(v < 0 ? '-' : '');
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return b.toString();
}

/// "Dec 4, 2026" (always with the year; for dates in the future, such as the
/// end of a subscription).
String formatDate(DateTime d) {
  final m = [
    'Jan'.tr,
    'Feb'.tr,
    'Mar'.tr,
    'Apr'.tr,
    'May'.tr,
    'Jun'.tr,
    'Jul'.tr,
    'Aug'.tr,
    'Sep'.tr,
    'Oct'.tr,
    'Nov'.tr,
    'Dec'.tr,
  ];
  return '${m[d.month - 1]} ${d.day}, ${d.year}';
}
