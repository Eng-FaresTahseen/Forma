import '../core/network/api_client.dart';
import '../core/network/api_config.dart';
import '../core/network/api_exception.dart';
import '../core/utils/json_utils.dart';
import '../models/coach_reply.dart';

/// /api/coach/*
///   POST chat  {message, history?: [{role: "user"|"coach", text}]}
///              -> {reply, plan, remaining, dailyLimit}
///   GET  usage -> {plan, remaining, dailyLimit}
/// The AI provider keys (Gemini) live on the server only - never in the app.
/// A free account and a premium account get different daily limits; the server
/// answers 429 with a readable message when today's messages are used up.
class CoachRepository {
  CoachRepository(this._api);
  final ApiClient _api;

  /// The server may try up to 3 keys (20 s each); wait a little longer than that.
  static const _aiTimeout = Duration(seconds: 70);

  /// [history] = the last messages of this chat, oldest first, so the coach
  /// remembers what was just said. The server keeps no chat of its own.
  Future<CoachReply> chat(
    String message, [
    List<Map<String, String>> history = const [],
  ]) async {
    final j = asObject(await _api
        .post(
          ApiConfig.url('coach', 'chat'),
          body: {
            'message': message,
            if (history.isNotEmpty) 'history': history,
          },
          receiveTimeout: _aiTimeout,
        )
        .onlineOnly('The AI coach'));
    return CoachReply(
      asString(j['reply'], 'Sorry, I have no answer right now.'),
      _usage(j),
    );
  }

  /// Today's allowance without using a message.
  Future<CoachUsage?> usage() async {
    final j = asObject(await _api
        .get(ApiConfig.url('coach', 'usage'))
        .onlineOnly('The AI coach'));
    return _usage(j);
  }

  CoachUsage? _usage(Map<String, dynamic> j) {
    final limit = asInt(j['dailyLimit'], -1);
    if (limit < 0) return null; // an older server that sends no allowance
    return CoachUsage(
      plan: asString(j['plan'], 'FREE'),
      remaining: asInt(j['remaining']),
      dailyLimit: limit,
    );
  }
}
