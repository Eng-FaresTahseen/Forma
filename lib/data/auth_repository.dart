import '../core/auth/google_auth.dart';
import '../core/network/api_client.dart';
import '../core/network/api_exception.dart';
import '../core/network/api_config.dart';
import '../core/network/token_storage.dart';
import '../core/utils/json_utils.dart';
import '../models/user_model.dart';

/// /api/auth/*
///   POST signup    {name,email,password}            -> AuthResponse
///   POST login     {email,password}                 -> AuthResponse
///   POST google    {idToken}                        -> AuthResponse  (Continue with Google)
///   POST forgot-password {email}                    -> 204 (always, even for unknown emails)
///   POST reset-password  {email,code,newPassword}   -> 204 (400 = wrong or expired code)
///   POST refresh   {refreshToken}                   -> {accessToken,refreshToken}
///   POST logout    {refreshToken}                   -> 204
///   GET  me                                         -> User
/// AuthResponse = {user, accessToken, refreshToken}
class AuthRepository {
  AuthRepository(this._api, this._tokens, {GoogleAuth? google})
    : _google = google ?? GoogleAuth();
  final ApiClient _api;
  final TokenStorage _tokens;
  final GoogleAuth _google;

  Future<UserModel> register(SignUpData d) => _authenticate('signup', {
    'name': d.name.trim(),
    'email': d.email.trim(),
    'password': d.password,
  });

  Future<UserModel> login(LoginData d) =>
      _authenticate('login', {'email': d.email.trim(), 'password': d.password});

  /// Shows Google's account sheet, then lets the server verify the token.
  /// Returns null when the user closed the sheet (not an error).
  Future<UserModel?> loginWithGoogle() async {
    final token = await _google.idToken();
    if (token == null) return null;
    return _authenticate('google', {'idToken': token});
  }

  /// Sends a 6 digit code by email. The server answers the same for unknown
  /// emails, so this never tells whether an account exists.
  Future<void> requestPasswordReset(String email) async {
    await _api
        .post(
          ApiConfig.url('auth', 'forgot-password'),
          body: {'email': email.trim()},
          auth: false,
        )
        .onlineOnly('Resetting your password');
  }

  /// Throws [ApiException] (400) when the code is wrong or expired.
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    await _api
        .post(
          ApiConfig.url('auth', 'reset-password'),
          body: {
            'email': email.trim(),
            'code': code.trim(),
            'newPassword': newPassword,
          },
          auth: false,
        )
        .onlineOnly('Resetting your password');
  }

  Future<UserModel> _authenticate(
    String part,
    Map<String, dynamic> body,
  ) async {
    final Map<String, dynamic> j;
    try {
      j = asObject(
        await _api.post(ApiConfig.url('auth', part), body: body, auth: false),
      );
    } on ApiException catch (e) {
      // A 401/403 from login itself means wrong email or password.
      if (part == 'login' && (e.statusCode == 401 || e.statusCode == 403)) {
        throw ApiException(
          'Incorrect email or password.',
          statusCode: e.statusCode,
        );
      }
      rethrow;
    }
    await _tokens.save(
      access: asString(j['accessToken']),
      refresh: asString(j['refreshToken']),
    );

    // The user can come as {"user": {...}}, as the top-level fields, or not
    // at all. In the last case ask /auth/me (the token is already saved).
    final u = j['user'];
    if (u is Map) return UserModel.fromJson(asObject(u));
    if (j['email'] is String) return UserModel.fromJson(j);
    return me();
  }

  /// Forget the tokens on this phone without calling the server.
  Future<void> discardLocalSession() => _tokens.clear();

  Future<UserModel> me() async =>
      UserModel.fromJson(asObject(await _api.get(ApiConfig.url('auth', 'me'))));

  /// Best effort: the server revokes the refresh token, but the user is
  /// logged out locally even if the network call fails.
  Future<void> logout() async {
    final rt = await _tokens.refresh;
    try {
      if (rt != null) {
        await _api.post(
          ApiConfig.url('auth', 'logout'),
          body: {'refreshToken': rt},
          auth: false,
        );
      }
    } catch (_) {
      // ignore: local logout must always succeed
    } finally {
      await _tokens.clear();
      await _google.signOut();
    }
  }
}
