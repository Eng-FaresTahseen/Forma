import 'dart:typed_data';

import '../core/utils/json_utils.dart';
import 'ai_structured_models.dart';

/// One bubble in the coach chat.
class ChatMessage {
  final String text;
  final bool isUser;

  /// The server's safety layer changed or replaced this answer (the screen
  /// shows a small "safety check" note under it).
  final bool flagged;

  /// A local error bubble ("no internet"...). Never sent to the server and
  /// never saved on the phone.
  final bool isError;

  /// A meal photo the user sent with this message (Premium). Kept only while
  /// the app is open: the saved chat stores just [hadPhoto].
  final Uint8List? photo;

  /// This message had a photo (true also after the chat is reloaded).
  final bool hadPhoto;

  /// A plan or analysis shown as a card under [text] (workout plan, nutrition
  /// plan, food analysis). Kept only while the app is open: the saved chat
  /// stores [text] alone, which reads fine without the card.
  final AiStructuredReply? structured;

  const ChatMessage(
    this.text, {
    required this.isUser,
    this.flagged = false,
    this.isError = false,
    this.photo,
    bool hadPhoto = false,
    this.structured,
  }) : hadPhoto = hadPhoto || photo != null;

  Map<String, dynamic> toJson() => {
    'text': text,
    'isUser': isUser,
    'flagged': flagged,
    if (hadPhoto) 'hadPhoto': true,
  };

  factory ChatMessage.fromJson(Map<String, dynamic> j) => ChatMessage(
    asString(j['text']),
    isUser: asBool(j['isUser']),
    flagged: asBool(j['flagged']),
    hadPhoto: asBool(j['hadPhoto']),
  );
}

/// What POST /api/coach/chat answers: {reply, plan, remaining, dailyLimit,
/// type, data}.
class CoachReply {
  final String text;
  final bool flagged;

  /// A workout / nutrition plan or a food analysis. Null = a plain text answer.
  final AiStructuredReply? structured;

  /// Today's coach allowance after this message (null = not sent, or this
  /// reply used another allowance such as photo analyses).
  final AiUsage? usage;
  const CoachReply(
    this.text, {
    this.flagged = false,
    this.structured,
    this.usage,
  });
}

/// A one-tap question in the coach that is answered on the phone from data the
/// app already has (no AI call, no allowance used): the text is [intro], the
/// card comes from [build]. [build] returns null when there is nothing to
/// show yet (no plan) and the coach then says so.
class CoachShortcut {
  final String label;
  final String intro;
  final String emptyText;
  final AiStructuredReply? Function() build;
  const CoachShortcut({
    required this.label,
    required this.intro,
    required this.emptyText,
    required this.build,
  });
}

/// The last turns of the chat in the shape the server expects:
/// [{role: 'user' | 'coach', text: '...'}], oldest first.
///
/// The server keeps nothing, so every request carries the recent history and
/// the coach can follow the conversation. Error bubbles are left out.
List<Map<String, String>> historyForServer(
  List<ChatMessage> messages, {
  int maxTurns = 10,
}) {
  final real = [
    for (final m in messages)
      if (!m.isError && m.text.trim().isNotEmpty) m,
  ];
  final start = real.length > maxTurns ? real.length - maxTurns : 0;
  return [
    for (final m in real.sublist(start))
      {
        'role': m.isUser ? 'user' : 'coach',
        // The server accepts at most 2000 characters per turn.
        'text': m.text.length > 2000 ? m.text.substring(0, 2000) : m.text,
      },
  ];
}

/// Whether the coach can answer. [unknown]: the check itself failed (offline,
/// server error), which says nothing either way.
enum CoachAvailability { available, unavailable, unknown }

/// `monthly` of GET /api/coach/usage, exactly as the server computed it.
class MonthlyAiUsage {
  final String planName;
  final int totalTokens;
  final int? tokenLimit, remainingTokens;
  final bool exhausted;

  /// Feature access returned by GET /api/coach/usage. Missing keys are kept
  /// absent so older backend responses retain their previous permissive UX.
  final Map<String, String> features;

  const MonthlyAiUsage({
    this.planName = '',
    this.totalTokens = 0,
    this.tokenLimit,
    this.remainingTokens,
    this.exhausted = false,
    this.features = const {},
  });

  factory MonthlyAiUsage.fromJson(Map<String, dynamic> j) {
    final rawFeatures = asObject(j['features']);
    return MonthlyAiUsage(
      planName: asString(j['planDisplayName']),
      totalTokens: asInt(j['totalTokens']),
      tokenLimit: j['monthlyTokenLimit'] is num
          ? asInt(j['monthlyTokenLimit'])
          : null,
      remainingTokens: j['remainingTokens'] is num
          ? asInt(j['remainingTokens'])
          : null,
      exhausted: asBool(j['quotaExhausted']) || asBool(j['tokensExhausted']),
      features: {
        for (final entry in rawFeatures.entries)
          if (entry.value is String)
            entry.key.toUpperCase(): (entry.value as String).toUpperCase(),
      },
    );
  }

  /// Only an explicit DISABLED value denies access. LIMITED and ENABLED are
  /// both usable; missing data means the older backend contract is in use.
  bool allows(String feature) =>
      features[feature.toUpperCase()] != 'DISABLED';

  bool get allowsCoach => allows('COACH');
  bool get allowsWorkoutPlan => allows('WORKOUT_PLAN');
  bool get allowsNutritionPlan => allows('NUTRITION_PLAN');
  bool get allowsFoodImage => allows('FOOD_IMAGE');
}

/// Separate daily allowance for POST /api/coach/food-analysis.
/// This counter is independent from the text-chat allowance.
class FoodAnalysisUsage {
  final String plan;
  final int remaining;
  final int dailyLimit;

  const FoodAnalysisUsage({
    required this.plan,
    required this.remaining,
    required this.dailyLimit,
  });

  factory FoodAnalysisUsage.fromJson(Map<String, dynamic> j) =>
      FoodAnalysisUsage(
        plan: asString(j['plan'], 'FREE').toUpperCase(),
        remaining: asInt(j['remaining']).clamp(0, 1 << 30).toInt(),
        dailyLimit: asInt(j['dailyLimit']).clamp(0, 1 << 30).toInt(),
      );

  bool get exhausted => remaining <= 0;
}

/// GET /api/coach/usage: today's coach-message allowance of this user (photo
/// analyses have their own, GET /api/coach/food-analysis/usage). The server
/// enforces it; the app only shows it.
class AiUsage {
  final String plan;
  final int percentLeft; // 0..100
  final DateTime? resetsAt;

  /// This month's token allowance (only GET usage sends it).
  final MonthlyAiUsage? monthly;

  /// Today's counters, exactly as the server reports them
  /// ({tokensUsed, tokensLimit, requestsUsed, requestsLimit}). 0 = not sent.
  final int tokensUsed, tokensLimit, requestsUsed, requestsLimit;
  const AiUsage({
    required this.plan,
    required this.percentLeft,
    this.resetsAt,
    this.monthly,
    this.tokensUsed = 0,
    this.tokensLimit = 0,
    this.requestsUsed = 0,
    this.requestsLimit = 0,
  });

  /// {plan, remaining, dailyLimit} (GET /api/coach/usage and every chat
  /// reply). The older {percentLeft, requestsUsed...} shape still works.
  factory AiUsage.fromJson(Map<String, dynamic> j) {
    if (j['dailyLimit'] is num) {
      final limit = asInt(j['dailyLimit']);
      final left = asInt(
        j['remaining'],
        limit,
      ).clamp(0, limit < 0 ? 0 : limit).toInt();
      return AiUsage(
        plan: asString(j['plan'], 'free').toLowerCase(),
        percentLeft: limit > 0 ? (left * 100 / limit).round() : 100,
        requestsUsed: limit - left,
        requestsLimit: limit,
        monthly: j['monthly'] is Map
            ? MonthlyAiUsage.fromJson(asObject(j['monthly']))
            : null,
      );
    }
    return AiUsage._legacy(j);
  }

  factory AiUsage._legacy(Map<String, dynamic> j) => AiUsage(
    plan: asString(j['plan'], 'free'),
    percentLeft: asInt(j['percentLeft'], 100).clamp(0, 100).toInt(),
    resetsAt: DateTime.tryParse(asString(j['resetsAt']))?.toLocal(),
    tokensUsed: asInt(j['tokensUsed']),
    tokensLimit: asInt(j['tokensLimit']),
    requestsUsed: asInt(j['requestsUsed']),
    requestsLimit: asInt(j['requestsLimit']),
  );

  bool get hasCounters => tokensLimit > 0 || requestsLimit > 0;

  /// The effective plan, for display.
  String get planName => switch (plan.toLowerCase()) {
    'pro' => 'Pro',
    'max' => 'Max',
    'premium' => 'Premium',
    _ => 'Free',
  };

  /// Chat replies carry no monthly figures: keep the last known ones.
  AiUsage keepingMonthly(AiUsage? last) => monthly != null
      ? this
      : AiUsage(
          plan: plan,
          percentLeft: percentLeft,
          resetsAt: resetsAt,
          tokensUsed: tokensUsed,
          tokensLimit: tokensLimit,
          requestsUsed: requestsUsed,
          requestsLimit: requestsLimit,
          monthly: last?.monthly,
        );

  bool get exhausted => percentLeft <= 0;
  bool get low => percentLeft <= 20;
}

