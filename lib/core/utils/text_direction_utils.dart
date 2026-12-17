import 'package:flutter/widgets.dart';

/// Detect Arabic-script text for local directionality without changing the
/// application's global direction or the English plan widgets.
bool containsArabic(String value) =>
    RegExp(r'[\u0600-\u06FF\u0750-\u077F\u08A0-\u08FF]').hasMatch(value);

TextDirection textDirectionForText(String value) =>
    containsArabic(value) ? TextDirection.rtl : TextDirection.ltr;
