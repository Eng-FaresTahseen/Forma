import '../l10n/app_locale.dart';

/// Form validators. Each returns an error message, or null when valid.
/// Rules mirror the backend: name and email are required (email is unique on
/// the server, so the server may still reject duplicates).
class Validators {
  Validators._();

  static final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String? name(String v) {
    final t = v.trim();
    if (t.isEmpty) return 'Enter your name'.tr;
    if (t.length < 2) return 'Name is too short'.tr;
    return null;
  }

  static String? email(String v) {
    final t = v.trim();
    if (t.isEmpty) return 'Enter your email'.tr;
    if (!_email.hasMatch(t)) return 'Enter a valid email'.tr;
    return null;
  }

  static String? newPassword(String v) {
    if (v.isEmpty) return 'Enter a password'.tr;
    if (v.length < 8) return 'Use at least 8 characters'.tr;
    return null;
  }

  static String? password(String v) => v.isEmpty ? 'Enter your password'.tr : null;

  /// The 6 digit code from the password reset email (spaces and dashes are ignored).
  static String? resetCode(String v) {
    final digits = v.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return 'Enter the code from the email'.tr;
    if (digits.length != 6) return 'The code has 6 digits'.tr;
    return null;
  }

  /// [v] must equal the new password typed above it.
  static String? confirmPassword(String v, String original) {
    if (v.isEmpty) return 'Repeat your new password'.tr;
    if (v != original) return 'The passwords do not match'.tr;
    return null;
  }

  /// Integer in [min, max].
  static String? intInRange(String v, String label, int min, int max) {
    final n = int.tryParse(v.trim());
    if (n == null) return l10n('Enter $label', 'أدخل ${label.tr}');
    if (n < min || n > max) return '$min-$max';
    return null;
  }

  /// Decimal in [min, max].
  static String? numInRange(String v, String label, double min, double max) {
    final n = double.tryParse(v.trim().replaceAll(',', '.'));
    if (n == null) return l10n('Enter $label', 'أدخل ${label.tr}');
    if (n < min || n > max) return '${min.round()}-${max.round()}';
    return null;
  }
}
