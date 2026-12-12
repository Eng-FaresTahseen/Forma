import 'package:flutter_test/flutter_test.dart';
import 'package:forma/core/utils/validators.dart';

void main() {
  group('resetCode', () {
    test('accepts six digits, with spaces or dashes', () {
      expect(Validators.resetCode('042917'), isNull);
      expect(Validators.resetCode('042 917'), isNull);
      expect(Validators.resetCode('042-917'), isNull);
    });

    test('rejects empty and wrong length', () {
      expect(Validators.resetCode(''), isNotNull);
      expect(Validators.resetCode('12345'), isNotNull);
      expect(Validators.resetCode('1234567'), isNotNull);
      expect(Validators.resetCode('abcdef'), isNotNull);
    });
  });

  group('confirmPassword', () {
    test('must match', () {
      expect(Validators.confirmPassword('secret123', 'secret123'), isNull);
      expect(Validators.confirmPassword('secret124', 'secret123'), isNotNull);
      expect(Validators.confirmPassword('', 'secret123'), isNotNull);
    });
  });

  group('newPassword', () {
    test('needs at least 8 characters', () {
      expect(Validators.newPassword('1234567'), isNotNull);
      expect(Validators.newPassword('12345678'), isNull);
    });
  });
}
