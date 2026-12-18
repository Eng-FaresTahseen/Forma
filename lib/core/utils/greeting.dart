/// Time-of-day greetings for the Home page.
///
/// Pure Dart (no Flutter, no clock access): callers pass the local time, so
/// the logic is trivial to test. Selection is deterministic, so the phrase
/// never changes on a rebuild; it only changes on a new day or period.
enum DayPeriod { morning, afternoon, evening, night }

class Greeting {
  Greeting._();

  /// Local hours at which a new period starts, in order of the day.
  static const morningStart = 5;
  static const afternoonStart = 12;
  static const eveningStart = 17;
  static const nightStart = 21;

  /// Morning 05:00-11:59, afternoon 12:00-16:59, evening 17:00-20:59,
  /// night 21:00-04:59.
  static DayPeriod periodFor(DateTime local) {
    final h = local.hour;
    if (h >= morningStart && h < afternoonStart) return DayPeriod.morning;
    if (h >= afternoonStart && h < eveningStart) return DayPeriod.afternoon;
    if (h >= eveningStart && h < nightStart) return DayPeriod.evening;
    return DayPeriod.night;
  }

  /// `{name}` marks where the first name goes. Without a name the
  /// ", {name}" part is dropped. A phrase ending in "?" keeps its "?",
  /// every other phrase ends with "!" (like the previous Home greeting).
  static const Map<DayPeriod, List<String>> phrases = {
    DayPeriod.morning: [
      'Good morning, {name}',
      'Rise and shine, {name}',
      'A fresh start, {name}',
      'Ready to make today count, {name}?',
      "Let's make today stronger, {name}",
      'A new day awaits, {name}',
    ],
    DayPeriod.afternoon: [
      'Good afternoon, {name}',
      'Keep the momentum, {name}',
      'Make this afternoon count, {name}',
      'Still time for progress, {name}',
      'How is your day going, {name}?',
      'Steady does it, {name}',
    ],
    DayPeriod.evening: [
      'Good evening, {name}',
      'Finish the day strong, {name}',
      'Time to reset and recharge, {name}',
      'Your progress still matters, {name}',
      'How are you feeling today, {name}?',
      'Winding down well, {name}',
    ],
    DayPeriod.night: [
      'Late-night check-in, {name}',
      'Take a moment to recharge, {name}',
      'Rest is part of progress, {name}',
      'A quiet moment for yourself, {name}',
      'Looking after yourself matters, {name}',
      'Easy does it tonight, {name}',
    ],
  };

  /// Arabic phrases, same order and count as [phrases] so the same day picks
  /// the same slot in both languages. A phrase ending in "?" gets "؟".
  static const Map<DayPeriod, List<String>> phrasesAr = {
    DayPeriod.morning: [
      'صباح الخير، {name}',
      'يوم جديد وبداية نشيطة، {name}',
      'بداية جديدة، {name}',
      'هل أنت مستعد لتجعل يومك مميزًا، {name}?',
      'لنجعل يومنا أقوى، {name}',
      'يوم جديد بانتظارك، {name}',
    ],
    DayPeriod.afternoon: [
      'طاب يومك، {name}',
      'حافظ على حماسك، {name}',
      'اجعل هذا العصر مميزًا، {name}',
      'ما زال هناك وقت للتقدم، {name}',
      'كيف يسير يومك، {name}?',
      'بخطوات ثابتة، {name}',
    ],
    DayPeriod.evening: [
      'مساء الخير، {name}',
      'اختم يومك بقوة، {name}',
      'وقت الراحة واستعادة النشاط، {name}',
      'تقدمك ما زال مهمًا، {name}',
      'كيف تشعر اليوم، {name}?',
      'نهاية هادئة ليومك، {name}',
    ],
    DayPeriod.night: [
      'تحية آخر الليل، {name}',
      'خذ لحظة لتستعيد نشاطك، {name}',
      'الراحة جزء من التقدم، {name}',
      'لحظة هادئة لنفسك، {name}',
      'اهتمامك بنفسك مهم، {name}',
      'على مهلك الليلة، {name}',
    ],
  };

  /// The greeting for [local] (the device's local time) and [name] (first
  /// name; null, empty or blank is handled).
  ///
  /// Stable: the same day + period always gives the same phrase. The early
  /// hours after midnight belong to the night that started the evening
  /// before, so the phrase does not change at 00:00.
  static String forTime(DateTime local, String? name, {bool arabic = false}) {
    final period = periodFor(local);
    final list = (arabic ? phrasesAr : phrases)[period]!;
    final template = list[_index(local, period, list.length)];
    return _fill(template, name, arabic: arabic);
  }

  /// When the period changes next (local time), for scheduling a refresh.
  static DateTime nextBoundary(DateTime local) {
    DateTime at(int hour, {int addDays = 0}) =>
        DateTime(local.year, local.month, local.day + addDays, hour);
    final h = local.hour;
    if (h < morningStart) return at(morningStart);
    if (h < afternoonStart) return at(afternoonStart);
    if (h < eveningStart) return at(eveningStart);
    if (h < nightStart) return at(nightStart);
    return at(morningStart, addDays: 1);
  }

  static int _index(DateTime local, DayPeriod period, int length) {
    // Night after midnight still counts as the previous day's night.
    final anchor = (period == DayPeriod.night && local.hour < morningStart)
        ? DateTime(local.year, local.month, local.day - 1)
        : DateTime(local.year, local.month, local.day);
    final dayNumber = DateTime.utc(
      anchor.year,
      anchor.month,
      anchor.day,
    ).difference(DateTime.utc(2020)).inDays;
    // Offset per period so consecutive periods do not share an index; walking
    // forward one day moves to the next phrase, so days differ.
    return (dayNumber + period.index * 2) % length;
  }

  static String _fill(String template, String? name, {bool arabic = false}) {
    final n = name?.trim() ?? '';
    final question = template.endsWith('?');
    final mark = question ? (arabic ? '؟' : '?') : '!';
    final body = question
        ? template.substring(0, template.length - 1)
        : template;
    final filled = n.isEmpty
        ? body.replaceAll(', {name}', '').replaceAll('{name}', '').trim()
        : body.replaceAll('{name}', n);
    return '$filled$mark';
  }
}
