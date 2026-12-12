/// Form validators. Each returns an error message, or null when valid.
/// Rules mirror the backend: name and email are required (email is unique on
/// the server, so the server may still reject duplicates).
class Validators {
  Validators._();

  static final _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String? name(String v) {
    final t = v.trim();
    if (t.isEmpty) return 'Enter your name';
    if (t.length < 2) return 'Name is too short';
    return null;
  }

  static String? email(String v) {
    final t = v.trim();
    if (t.isEmpty) return 'Enter your email';
    if (!_email.hasMatch(t)) return 'Enter a valid email';
    return null;
  }

  static String? newPassword(String v) {
    if (v.isEmpty) return 'Enter a password';
    if (v.length < 8) return 'Use at least 8 characters';
    return null;
  }

  static String? password(String v) => v.isEmpty ? 'Enter your password' : null;

  /// The 6 digit code from the password reset email (spaces and dashes are ignored).
  static String? resetCode(String v) {
    final digits = v.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return 'Enter the code from the email';
    if (digits.length != 6) return 'The code has 6 digits';
    return null;
  }

  /// [v] must equal the new password typed above it.
  static String? confirmPassword(String v, String original) {
    if (v.isEmpty) return 'Repeat your new password';
    if (v != original) return 'The passwords do not match';
    return null;
  }

  /// Integer in [min, max].
  static String? intInRange(String v, String label, int min, int max) {
    final n = int.tryParse(v.trim());
    if (n == null) return 'Enter $label';
    if (n < min || n > max) return '$min-$max';
    return null;
  }

  /// Decimal in [min, max].
  static String? numInRange(String v, String label, double min, double max) {
    final n = double.tryParse(v.trim().replaceAll(',', '.'));
    if (n == null) return 'Enter $label';
    if (n < min || n > max) return '${min.round()}-${max.round()}';
    return null;
  }
}
