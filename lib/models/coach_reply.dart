/// What is left of today's coach messages (comes with every reply and from
/// GET /api/coach/usage). [plan] is "FREE" or "PREMIUM".
class CoachUsage {
  final String plan;
  final int remaining;
  final int dailyLimit;

  const CoachUsage({
    required this.plan,
    required this.remaining,
    required this.dailyLimit,
  });

  bool get isPremium => plan == 'PREMIUM';
}

/// One answer from the coach, plus the allowance after this message
/// (null if the server did not send it).
class CoachReply {
  final String text;
  final CoachUsage? usage;

  const CoachReply(this.text, [this.usage]);
}
