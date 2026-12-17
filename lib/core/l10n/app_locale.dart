import 'package:flutter/material.dart';

import '../storage/app_database.dart';
import '../storage/kv_store.dart';
import 'ar.dart';

/// The app language (English or Arabic), saved for the whole device.
class AppLocale {
  AppLocale._();

  static const _key = 'ui.language';

  static const supported = [Locale('en'), Locale('ar')];

  static final ValueNotifier<Locale> current = ValueNotifier(const Locale('en'));

  static KvStore? _store;

  static bool get isArabic => current.value.languageCode == 'ar';

  /// Call once at start-up. Never throws.
  static Future<void> init(AppDatabase database) async {
    try {
      _store = KvStore(database, AppDatabase.globalOwner);
      final saved = await _store!.getObject(_key);
      if (saved?['code'] == 'ar') current.value = const Locale('ar');
    } catch (_) {
      // keep English
    }
  }

  static Future<void> set(String code) async {
    current.value = Locale(code);
    try {
      await _store?.put(_key, {'code': code});
    } catch (_) {
      // still applies for this session
    }
  }
}

/// For sentences with values in them: pass both versions.
String l10n(String en, String ar) => AppLocale.isArabic ? ar : en;

extension Tr on String {
  /// The text in the current language; falls back to the English original.
  String get tr => AppLocale.isArabic ? arStrings[this] ?? this : this;
}

Future<void> showLanguageSheet(BuildContext context) => showModalBottomSheet(
  context: context,
  builder: (context) => SafeArea(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (code, name) in const [('en', 'English'), ('ar', 'العربية')])
          ListTile(
            title: Text(name),
            trailing: AppLocale.current.value.languageCode == code
                ? const Icon(Icons.check_rounded)
                : null,
            onTap: () {
              Navigator.pop(context);
              AppLocale.set(code);
            },
          ),
      ],
    ),
  ),
);
