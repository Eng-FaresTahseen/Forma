import 'dart:math';

/// Mirrors the Spring `User` entity (id, publicId, name, email) plus a flag
/// the app needs to decide whether to show onboarding.
class UserAccount {
  final String id; // UUID from Spring
  final String publicId; // 8-char invite/friend code from Spring
  final String name;
  final String email;
  final bool onboardingCompleted;

  const UserAccount({
    required this.id,
    required this.publicId,
    required this.name,
    required this.email,
    this.onboardingCompleted = false,
  });

  factory UserAccount.fromJson(Map<String, dynamic> j) => UserAccount(
        id: j['id'] as String,
        publicId: j['publicId'] as String,
        name: j['name'] as String,
        email: j['email'] as String,
        onboardingCompleted: (j['onboardingCompleted'] as bool?) ?? false,
      );

  String get firstName {
    final p = name.trim().split(RegExp(r'\s+'));
    return p.first.isEmpty ? 'there' : p.first;
  }

  String get initials {
    final parts =
        name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) {
      return parts.first.substring(0, min(2, parts.first.length)).toUpperCase();
    }
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }
}

class AuthResult {
  final UserAccount? user;
  final String? token;
  final String? error;
  const AuthResult._(this.user, this.token, this.error);

  factory AuthResult.success(UserAccount user, String token) =>
      AuthResult._(user, token, null);
  factory AuthResult.failure(String message) =>
      AuthResult._(null, null, message);

  bool get ok => error == null && user != null;
}

/// The only thing the app knows about "the server" for auth.
/// Swap [FakeAuthRepository] for an `ApiAuthRepository` (Dio + Spring) later;
/// no screen has to change.
abstract class AuthRepository {
  Future<AuthResult> register(
      {required String name, required String email, required String password});
  Future<AuthResult> login({required String email, required String password});
  Future<AuthResult> google();
  Future<void> logout();
}

/// In-memory stand-in so the whole app can be run and demoed today.
class FakeAuthRepository implements AuthRepository {
  final _rng = Random.secure();
  final Map<String, ({String name, String password})> _accounts = {};

  @override
  Future<AuthResult> register(
      {required String name,
      required String email,
      required String password}) async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    final key = email.toLowerCase();
    if (_accounts.containsKey(key)) {
      return AuthResult.failure('An account with this email already exists.');
    }
    _accounts[key] = (name: name, password: password);
    return AuthResult.success(_make(name, key), 'fake-token');
  }

  @override
  Future<AuthResult> login(
      {required String email, required String password}) async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    final key = email.toLowerCase();
    final acct = _accounts[key];
    if (acct != null && acct.password != password) {
      return AuthResult.failure('Wrong email or password.');
    }
    // Dev convenience: unknown emails get a demo account. Remove with the real API.
    final name = acct?.name ?? _nameFromEmail(key);
    return AuthResult.success(_make(name, key), 'fake-token');
  }

  @override
  Future<AuthResult> google() async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    return AuthResult.success(
        _make('Google User', 'google.user@example.com'), 'fake-token');
  }

  @override
  Future<void> logout() async {}

  String _nameFromEmail(String email) {
    final local = email.split('@').first;
    if (local.isEmpty) return 'Athlete';
    return local[0].toUpperCase() + local.substring(1);
  }

  UserAccount _make(String name, String email) => UserAccount(
        id: _uuid(),
        publicId: _publicId(),
        name: name,
        email: email,
      );

  String _hex(int n) =>
      List.generate(n, (_) => _rng.nextInt(16).toRadixString(16)).join();

  String _uuid() =>
      '${_hex(8)}-${_hex(4)}-4${_hex(3)}-${(8 + _rng.nextInt(4)).toRadixString(16)}${_hex(3)}-${_hex(12)}';

  String _publicId() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    return List.generate(8, (_) => chars[_rng.nextInt(chars.length)]).join();
  }
}
