import '../core/network/api_client.dart';
import '../core/network/api_config.dart';
import '../core/network/token_storage.dart';
import '../core/utils/json_utils.dart';
import '../models/user_model.dart';

/// /api/auth/*
///   POST signup    {name,email,password}            -> AuthResponse
///   POST login     {email,password}                 -> AuthResponse
///   POST refresh   {refreshToken}                   -> {accessToken,refreshToken}
///   POST logout    {refreshToken}                   -> 204
///   GET  me                                         -> User
/// AuthResponse = {user, accessToken, refreshToken}
class AuthRepository {
  AuthRepository(this._api, this._tokens);
  final ApiClient _api;
  final TokenStorage _tokens;

  Future<UserModel> register(SignUpData d) => _authenticate(
      'signup', {'name': d.name.trim(), 'email': d.email.trim(), 'password': d.password});

  Future<UserModel> login(LoginData d) =>
      _authenticate('login', {'email': d.email.trim(), 'password': d.password});

  Future<UserModel> _authenticate(String part, Map<String, dynamic> body) async {
    final j = asObject(await _api.post(ApiConfig.url('auth', part),
        body: body, auth: false));
    await _tokens.save(
        access: asString(j['accessToken']), refresh: asString(j['refreshToken']));
    return UserModel.fromJson(asObject(j['user']));
  }

  Future<UserModel> me() async =>
      UserModel.fromJson(asObject(await _api.get(ApiConfig.url('auth', 'me'))));

  /// Best effort: the server revokes the refresh token, but the user is
  /// logged out locally even if the network call fails.
  Future<void> logout() async {
    final rt = await _tokens.refresh;
    try {
      if (rt != null) {
        await _api.post(ApiConfig.url('auth', 'logout'),
            body: {'refreshToken': rt}, auth: false);
      }
    } catch (_) {
      // ignore: local logout must always succeed
    } finally {
      await _tokens.clear();
    }
  }
}