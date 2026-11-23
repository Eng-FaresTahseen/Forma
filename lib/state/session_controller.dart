import 'package:flutter/foundation.dart';
import '../core/network/api_exception.dart';
import '../data/auth_repository.dart';
import '../models/user_model.dart';

/// Where the app is in its life: decides which screen the gate shows.
enum SessionStatus { unknown, unauthenticated, onboarding, authenticated }

class SessionController extends ChangeNotifier {
  SessionController(this._auth, this._hasStoredSession);

  final AuthRepository _auth;
  final Future<bool> Function() _hasStoredSession;

  SessionStatus _status = SessionStatus.unknown;
  UserModel? _user;
  String? _bootError;

  SessionStatus get status => _status;
  UserModel? get user => _user;

  /// Set when startup could not reach the server (show Retry, not login).
  String? get bootError => _bootError;

  void _set(SessionStatus s, {UserModel? user, bool clearUser = false}) {
    _status = s;
    if (user != null) _user = user;
    if (clearUser) _user = null;
    notifyListeners();
  }

  /// App start: is there a stored refresh token, and is it still good?
  Future<void> boot() async {
    _bootError = null;
    if (!await _hasStoredSession()) {
      return _set(SessionStatus.unauthenticated);
    }
    try {
      _enter(await _auth.me());
    } on ApiException catch (e) {
      if (e.isNetwork || (e.statusCode ?? 0) >= 500) {
        // Do NOT log out because the network is down.
        _bootError = e.message;
        _set(SessionStatus.unknown);
      } else {
        _set(SessionStatus.unauthenticated, clearUser: true);
      }
    }
  }

  void _enter(UserModel u) => _set(
      u.onboardingCompleted
          ? SessionStatus.authenticated
          : SessionStatus.onboarding,
      user: u);

  /// Throws [ApiException] so the form can show the message.
  Future<void> login(LoginData d) async => _enter(await _auth.login(d));

  Future<void> register(SignUpData d) async => _enter(await _auth.register(d));

  /// Called after POST /profile/onboarding succeeded and the user tapped
  /// "Go to dashboard".
  void finishOnboarding() {
    final u = _user;
    if (u == null) return;
    _set(SessionStatus.authenticated,
        user: u.copyWith(onboardingCompleted: true));
  }

  Future<void> logout() async {
    await _auth.logout();
    _set(SessionStatus.unauthenticated, clearUser: true);
  }

  /// The API client calls this when the refresh token was rejected
  /// (expired after 90 days, revoked, or reuse detected).
  void expire() {
    if (_status == SessionStatus.unauthenticated) return;
    _set(SessionStatus.unauthenticated, clearUser: true);
  }
}
