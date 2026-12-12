import '../core/network/api_client.dart';
import '../core/network/api_config.dart';
import '../core/network/api_exception.dart';
import '../core/utils/json_utils.dart';
import '../models/coach_models.dart';

/// /api/coach/*
///   POST chat   {message, history?: [{role, text}], imageBase64?} -> {reply, flagged}
///               (imageBase64 = a meal photo, Premium only: a Free user gets 402)
///   GET  status -> {available, provider}
///   GET  usage  -> {plan, tokensUsed, tokensLimit, requestsUsed, requestsLimit, percentLeft, resetsAt}
/// The AI provider key lives on the server only - never in the app.
class CoachRepository {
  CoachRepository(this._api);
  final ApiClient _api;

  Future<CoachReply> chat(
    String message, {
    List<Map<String, String>> history = const [],
    String? imageBase64,
  }) async {
    final j = asObject(await _api
        .post(ApiConfig.url('coach', 'chat'), body: {
          'message': message,
          if (history.isNotEmpty) 'history': history,
          if (imageBase64 != null) 'imageBase64': imageBase64,
        })
        .onlineOnly('The AI coach'));
    return CoachReply(
      asString(j['reply'], 'Sorry, I have no answer right now.'),
      flagged: asBool(j['flagged']),
    );
  }

  /// Today's AI allowance, or null when it cannot be read (offline...).
  Future<AiUsage?> usage() async {
    try {
      return AiUsage.fromJson(
          asObject(await _api.get(ApiConfig.url('coach', 'usage'))));
    } on ApiException {
      return null;
    }
  }

  /// False only when the server answers that no AI is configured. Any other
  /// problem (offline, server error) counts as "available" so the screen
  /// does not claim something it does not know.
  Future<bool> available() async {
    try {
      final j = asObject(await _api.get(ApiConfig.url('coach', 'status')));
      return asBool(j['available'], true);
    } on ApiException {
      return true;
    }
  }
}
