import '../core/l10n/app_locale.dart';
import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/network/api_exception.dart';
import '../data/auth_repository.dart';
import '../data/profile_repository.dart';
import '../data/session_cache.dart';
import '../core/storage/app_database.dart';
import '../models/user_model.dart';

/// Where the app is in its life: decides which screen the gate shows.
enum SessionStatus {
  unknown,
  unauthenticated,
  verifyEmail,
  onboarding,
  authenticated,
}

class SessionController extends ChangeNotifier {
  SessionController(
    this._auth,
    this._profile,
    this._cache,
    this._database,
    this._hasStoredSession, {
    this._localTimeout = const Duration(seconds: 10),
  });

  /// Reading the phone's own storage answers in milliseconds. If it takes this
  /// long something is wrong, and the splash screen must not wait forever.
  final Duration _localTimeout;

  final AuthRepository _auth;
  final ProfileRepository _profile;
  final SessionCache _cache;
  final AppDatabase _database;
  final Future<bool> Function() _hasStoredSession;

  static String get _needInternet =>
      'Signing in needs an internet connection. After the first sign in, '
      'Forma works offline.'.tr;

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

  /// App start. Offline-first: a remembered user opens the app at once from
  /// the phone; the server is asked in the background only to confirm.
  Future<void> boot() async {
    if (_booting) return;
    _booting = true;
    _bootError = null;
    notifyListeners(); // "Try again" shows the spinner again
    try {
      await _boot();
    } catch (e, st) {
      // Whatever went wrong, never leave the splash screen spinning: show it
      // and let the user retry.
      debugPrint('[session] start-up failed: $e\n$st');
      _bootError = _describeStartupError(e);
      _set(SessionStatus.unknown);
    } finally {
      _booting = false;
    }
  }

  bool _booting = false;

  static String _describeStartupError(Object e) {
    final noSqlite =
        kIsWeb ||
        defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.linux;
    final hint = noSqlite
        ? ' Forma keeps its data in SQLite (sqflite), which works on Android, '
              'iOS and macOS only. Run it on an emulator or a phone.'.tr
        : '';
    return kReleaseMode
        ? 'Forma could not start. Please try again.'.tr
        : 'Forma could not start: $e.$hint';
  }

  Future<void> _boot() async {
    if (!await _hasStoredSession().timeout(_localTimeout)) {
      await _cache.clear().timeout(_localTimeout);
      return _set(SessionStatus.unauthenticated);
    }
    final cached = await _cache.load().timeout(_localTimeout);
    if (cached != null) {
      _set(
        !cached.emailVerified
            ? SessionStatus.verifyEmail
            : cached.onboardingCompleted == true
            ? SessionStatus.authenticated
            : SessionStatus.onboarding,
        user: cached,
      );
      unawaited(_confirmInBackground());
      return;
    }
    // Signed in but nothing remembered (e.g. updated from an older version).
    try {
      await _enter(await _auth.me());
    } on ApiException catch (e) {
      if (e.isNetwork || (e.statusCode ?? 0) >= 500) {
        _bootError = e.message;
        _set(SessionStatus.unknown);
      } else {
        _set(SessionStatus.unauthenticated, clearUser: true);
      }
    }
  }

  /// Refreshes the remembered user. Network trouble is ignored (we are
  /// simply offline); a rejected session is handled by the API client
  /// (it calls [expire]).
  Future<void> _confirmInBackground() async {
    try {
      final current = _user;
      final fresh = await _auth.me();
      // Ignore a late answer if the session moved on while we waited.
      if (current == null ||
          !identical(current, _user) ||
          fresh.id != current.id) {
        return;
      }
      final updated = fresh.copyWith(
        onboardingCompleted:
            fresh.onboardingCompleted ?? current.onboardingCompleted,
      );
      if (!updated.emailVerified) return await _holdForVerification(updated);
      // Verified elsewhere (another phone, or before a restart).
      if (_status == SessionStatus.verifyEmail) return await _enter(updated);
      _user = updated;
      await _cache.save(updated);
      notifyListeners();
    } on ApiException {
      // offline or server down: keep working with the local copy
    } catch (e) {
      debugPrint('[session] background check failed: $e');
    }
  }

  /// Decides between email verification, onboarding and the app.
  ///  * an unverified account waits (no profile calls, tokens are kept);
  ///  * a brand-new account ([isNew]) has no profile yet -> onboarding;
  ///  * if the server said so in the user object, believe it;
  ///  * otherwise ask: GET /api/profile/me answers 404 until onboarding is
  ///    done. (We never assume "done" - that skipped onboarding before.)
  Future<void> _enter(UserModel u, {bool isNew = false}) async {
    var done = isNew ? false : u.onboardingCompleted;
    if (!u.emailVerified) {
      return _holdForVerification(u.copyWith(onboardingCompleted: done));
    }
    try {
      done ??= await _hasProfile();
    } on ApiException catch (e) {
      if (e.code != ApiException.emailNotVerified) rethrow;
      return _holdForVerification(u.copyWith(emailVerified: false));
    }
    final user = u.copyWith(onboardingCompleted: done);
    await _cache.save(user);
    _set(
      done == true ? SessionStatus.authenticated : SessionStatus.onboarding,
      user: user,
    );
  }

  Future<void> _holdForVerification(UserModel u) async {
    await _cache.save(u);
    _set(SessionStatus.verifyEmail, user: u);
  }

  /// The API client calls this on 403 EMAIL_NOT_VERIFIED.
  void requireEmailVerification() {
    final u = _user;
    if (u == null || _status == SessionStatus.verifyEmail) return;
    final held = u.copyWith(emailVerified: false);
    _cache.save(held);
    _set(SessionStatus.verifyEmail, user: held);
  }

  /// Verifies the signed-in user's email, confirms it with GET /auth/me and
  /// moves on to onboarding or the app. Throws [ApiException] otherwise.
  Future<void> verifyEmail(String code) async {
    final u = _user;
    if (u == null) return;

    ApiException? refused;
    try {
      await _auth.verifyEmail(u.email, code);
    } on ApiException catch (e) {
      // An already verified account also answers "invalid code" (verified on
      // another phone, or an earlier try stopped half way): ask the server.
      if (e.code != 'EMAIL_CODE_INVALID') rethrow;
      refused = e;
    }

    try {
      final fresh = await _auth.me();
      final current = _user;
      if (current == null || current.id != u.id || fresh.id != u.id) return;
      if (!fresh.emailVerified) {
        throw refused ??
            ApiException(
              'Your email is not confirmed yet. Please try again.'.tr,
            );
      }
      await _enter(
        fresh.copyWith(
          onboardingCompleted:
              fresh.onboardingCompleted ?? current.onboardingCompleted,
        ),
      );
    } on ApiException catch (e) {
      if (refused != null) throw refused;
      throw ApiException(
        'Could not finish signing you in. Tap Verify to try again. '
        '${e.message}',
        statusCode: e.statusCode,
        isNetwork: e.isNetwork,
      );
    }
  }

  /// Returns the server's cooldown before the next resend, in seconds.
  Future<int> resendVerification() async {
    final u = _user;
    return u == null ? 0 : _auth.resendVerification(u.email);
  }

  Future<bool> _hasProfile() async {
    try {
      await _profile.me();
      return true;
    } on ApiException catch (e) {
      if (e.statusCode == 404) return false;
      rethrow;
    }
  }

  /// Throws [ApiException] so the form can show the message.
  Future<void> login(LoginData d) async {
    final UserModel u;
    try {
      u = await _auth.login(d);
    } on ApiException catch (e) {
      throw _offlineAware(e);
    }
    await _finishSignIn(u);
  }

  /// "Continue with Google". Returns false when the user closed the Google
  /// sheet (nothing happened); throws [ApiException] for real problems.
  /// A Google user who has no profile yet lands in onboarding, exactly like
  /// a new email account.
  Future<bool> loginWithGoogle() async {
    final UserModel? u;
    try {
      u = await _auth.loginWithGoogle();
    } on ApiException catch (e) {
      if (e.code == 'GOOGLE_ACCOUNT_CONFLICT' || e.statusCode == 409) {
        throw ApiException(
          'This email already has a Forma account, so Google was not linked '
          'to it. Log in with your email and password instead.'.tr,
          statusCode: e.statusCode,
          code: e.code,
        );
      }
      throw _offlineAware(e);
    }
    if (u == null) return false;
    await _finishSignIn(u);
    return true;
  }

  /// Step after the server accepted the credentials (password or Google).
  Future<void> _finishSignIn(UserModel u) async {
    try {
      await _enter(u);
    } on ApiException catch (e) {
      await _auth.discardLocalSession(); // do not stay half logged in
      // The sign in worked; the call AFTER it failed. Say so.
      throw ApiException(
        'Signed in, but the server refused the next request '
        '(${e.statusCode ?? 'no response'}): ${e.message}',
        statusCode: e.statusCode,
        isNetwork: e.isNetwork,
      );
    }
  }

  /// Forgot password, step 1: email a 6 digit code. Looks the same for
  /// unknown emails (the server never says whether an account exists).
  Future<PasswordResetTiming> requestPasswordReset(String email) =>
      _auth.requestPasswordReset(email);

  /// Forgot password, step 2: the emailed code plus the new password.
  /// The user is NOT logged in by this; they log in with the new password.
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) => _auth.resetPassword(email: email, code: code, newPassword: newPassword);

  /// False: the password changed but the user has to log in again.
  Future<bool> changePassword(String current, String next) async {
    if (await _auth.changePassword(current, next)) return true;
    await signOutKeepingData();
    return false;
  }

  /// Ends a session whose tokens the server has revoked. Unlike [logout] it
  /// keeps the local data, including unsynced changes.
  Future<void> signOutKeepingData() async {
    await _auth.logout();
    await _cache.clear();
    _set(SessionStatus.unauthenticated, clearUser: true);
  }

  Future<void> register(SignUpData d) async {
    final UserModel u;
    try {
      u = await _auth.register(d);
    } on ApiException catch (e) {
      throw _offlineAware(e);
    }
    await _enter(u, isNew: true);
  }

  ApiException _offlineAware(ApiException e) =>
      e.isNetwork ? ApiException(_needInternet, isNetwork: true) : e;

  /// Called after POST /profile/onboarding succeeded and the user tapped
  /// "Go to dashboard".
  void finishOnboarding() {
    final u = _user;
    if (u == null) return;
    final done = u.copyWith(onboardingCompleted: true);
    _cache.save(done);
    _set(SessionStatus.authenticated, user: done);
  }

  /// Changes made offline that the server has not received yet. Show this
  /// to the user before logging out: logging out deletes them.
  Future<int> unsyncedChanges() async {
    final u = _user;
    return u == null ? 0 : _database.pendingCount(u.id);
  }

  Future<void> logout() async {
    final id = _user?.id;
    await _auth.logout();
    await _cache.clear();
    if (id != null) await _database.wipeOwner(id);
    _set(SessionStatus.unauthenticated, clearUser: true);
  }

  /// The API client calls this when the refresh token was rejected
  /// (expired after 90 days, revoked, or reuse detected).
  void expire() {
    if (_status == SessionStatus.unauthenticated) return;
    // Keep the user's local data: they may sign in again and still have
    // unsynced changes. Only the remembered session is dropped.
    _cache.clear();
    _set(SessionStatus.unauthenticated, clearUser: true);
  }
}
