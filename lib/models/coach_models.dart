import 'dart:typed_data';

import '../core/utils/json_utils.dart';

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

  const ChatMessage(
    this.text, {
    required this.isUser,
    this.flagged = false,
    this.isError = false,
    this.photo,
    bool hadPhoto = false,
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

/// What POST /api/coach/chat answers: {reply, flagged}.
class CoachReply {
  final String text;
  final bool flagged;
  const CoachReply(this.text, {this.flagged = false});
}

/// The last turns of the chat in the shape the server expects:
/// [{role: 'user' | 'assistant', text: '...'}], oldest first.
///
/// The server keeps nothing, so every request carries the recent history and
/// the coach can follow the conversation. Error bubbles are left out.
List<Map<String, String>> historyForServer(
  List<ChatMessage> messages, {
  int maxTurns = 10,
}) {
  final real = [
    for (final m in messages)
      if (!m.isError && m.text.trim().isNotEmpty) m
  ];
  final start = real.length > maxTurns ? real.length - maxTurns : 0;
  return [
    for (final m in real.sublist(start))
      {'role': m.isUser ? 'user' : 'assistant', 'text': m.text},
  ];
}

/// GET /api/coach/usage: today's AI allowance of this user. Coach chat and meal
/// estimates share it. The server enforces it; the app only shows it.
class AiUsage {
  final String plan;
  final int percentLeft; // 0..100
  final DateTime? resetsAt;

  /// The user saved their own Gemini key: the app's daily limit does not apply
  /// (Google's limits on their key do).
  final bool usingOwnKey;
  const AiUsage({
    required this.plan,
    required this.percentLeft,
    this.resetsAt,
    this.usingOwnKey = false,
  });

  factory AiUsage.fromJson(Map<String, dynamic> j) => AiUsage(
        plan: asString(j['plan'], 'free'),
        percentLeft: asInt(j['percentLeft'], 100).clamp(0, 100).toInt(),
        resetsAt: DateTime.tryParse(asString(j['resetsAt']))?.toLocal(),
        usingOwnKey: asBool(j['usingOwnKey']),
      );

  bool get exhausted => !usingOwnKey && percentLeft <= 0;
  bool get low => percentLeft <= 20;
}

/// GET/POST/DELETE /api/ai-key. The key itself is never sent back: only
/// whether one is saved and its last 4 characters.
class AiKeyStatus {
  /// False when the server cannot store keys (feature switched off).
  final bool enabled;
  final bool hasOwnKey;
  final String hint;
  const AiKeyStatus({this.enabled = false, this.hasOwnKey = false, this.hint = ''});

  factory AiKeyStatus.fromJson(Map<String, dynamic> j) => AiKeyStatus(
        enabled: asBool(j['enabled']),
        hasOwnKey: asBool(j['hasOwnKey']),
        hint: asString(j['hint']),
      );
}
