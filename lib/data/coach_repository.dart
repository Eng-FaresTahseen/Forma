import '../core/network/api_client.dart';
import '../core/network/api_config.dart';
import '../core/network/api_exception.dart';
import '../core/utils/json_utils.dart';

/// /api/coach/*
///   POST chat {message} -> {reply}
/// The AI provider key lives on the server only - never in the app.
class CoachRepository {
  CoachRepository(this._api);
  final ApiClient _api;

  Future<String> chat(String message) async {
    final j = asObject(await _api
        .post(ApiConfig.url('coach', 'chat'), body: {'message': message})
        .onlineOnly('The AI coach'));
    return asString(j['reply'], 'Sorry, I have no answer right now.');
  }
}
