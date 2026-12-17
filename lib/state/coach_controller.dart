import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/network/api_exception.dart';
import '../data/coach_local_store.dart';
import '../data/coach_repository.dart';
import '../models/coach_models.dart';

/// The AI coach conversation. Screens never call the repository: they read
/// [messages] and call [send], [retry] or [clear].
class CoachController extends ChangeNotifier {
  CoachController(
    this._repo,
    this._store, {
    required this._firstName,
    this.onPremiumRequired,
  }) {
    _messages = [_greeting()];
  }

  final CoachRepository _repo;
  final CoachLocalStore _store;
  final String _firstName;

  /// Called when the server answers 402 (a photo was sent without Premium),
  /// so the app can refresh the plan and show the subscription popup.
  final VoidCallback? onPremiumRequired;

  late List<ChatMessage> _messages;
  bool _waiting = false;
  CoachAvailability? _availability;
  bool _disposed = false;
  String? _lastFailed;
  Uint8List? _lastFailedPhoto;
  AiUsage? _usage;

  List<ChatMessage> get messages => List.unmodifiable(_messages);
  bool get waiting => _waiting;

  /// Null until the first check.
  CoachAvailability? get availability => _availability;

  /// Today's AI allowance (null until loaded or when unreadable).
  AiUsage? get usage => _usage;

  /// The daily allowance is used up: asking is pointless until it resets.
  bool get blocked => _usage?.exhausted ?? false;

  /// True when the last question failed and can be sent again.
  bool get canRetry => _lastFailed != null && !_waiting;

  ChatMessage _greeting() => ChatMessage(
    'Hi $_firstName! I am Shafeq, your personal fitness coach in Forma. '
    'Ask me about your workout, meals or progress.',
    isUser: false,
  );

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  /// Restores the saved chat and checks that the coach is configured.
  Future<void> load() async {
    final saved = await _store.load();
    // Do not overwrite a conversation that already started.
    if (saved.isNotEmpty && _messages.length <= 1 && !_waiting) {
      _messages = saved;
      notifyListeners();
    }
    await refreshUsage();
    await _checkAvailability();
  }

  Future<void> _checkAvailability() async {
    final a = await _repo.availability();
    if (a != _availability) {
      _availability = a;
      notifyListeners();
    }
  }

  /// Sends a question, optionally with a meal [photo] (Premium; JPEG bytes).
  /// A photo alone is fine: the coach then estimates the meal.
  ///
  /// [responseType] asks for a structured answer: 'WORKOUT_PLAN' or
  /// 'NUTRITION_PLAN' (shown as a card, never saved to the user's plan).
  Future<void> send(
    String raw, {
    Uint8List? photo,
    String? responseType,
  }) async {
    final text = raw.trim();
    if ((text.isEmpty && photo == null) || _waiting || blocked) return;

    final history = historyForServer(_messages); // before the new message
    _messages = [
      for (final m in _messages)
        if (!m.isError) m,
      ChatMessage(
        text.isEmpty ? 'Photo of my meal' : text,
        isUser: true,
        photo: photo,
      ),
    ];
    _lastFailed = null;
    _lastFailedPhoto = null;
    _waiting = true;
    notifyListeners();

    try {
      // A meal photo goes to the food-analysis endpoint (its own allowance).
      final reply = photo != null
          ? await _repo.analyzeFood(photo, note: text)
          : await _repo.chat(
              text,
              history: history,
              responseType: responseType,
            );
      if (reply.usage != null) _usage = reply.usage!.keepingMonthly(_usage);
      if (photo == null) _availability = CoachAvailability.available;
      _messages = [
        ..._messages,
        ChatMessage(
          reply.text,
          isUser: false,
          flagged: reply.flagged,
          structured: reply.structured,
        ),
      ];
      unawaited(_store.save(_messages));
    } on ApiException catch (e) {
      // 429 = daily allowance used up, 402 = a photo needs Premium: sending
      // the same question again cannot work.
      // 403 on a photo = food analysis is Premium only (402 on older servers).
      final needsPremium =
          e.statusCode == 402 || (photo != null && e.statusCode == 403);
      _fail(
        text,
        e.message,
        retry: e.statusCode != 429 && !needsPremium,
        photo: photo,
      );
      if (needsPremium) onPremiumRequired?.call();
      unawaited(_checkAvailability());
    } catch (_) {
      _fail(
        text,
        'Sorry, something went wrong. Please try again.',
        photo: photo,
      );
    }
    _waiting = false;
    notifyListeners();
    unawaited(refreshUsage());
  }

  /// Answers a [CoachShortcut] on the phone: no AI call, so it also works when
  /// the daily allowance is used up. Adds the question and an answer with a
  /// card (or [CoachShortcut.emptyText] when there is nothing to show yet).
  void showShortcut(CoachShortcut s) {
    if (_waiting) return;
    final card = s.build();
    _messages = [
      for (final m in _messages)
        if (!m.isError) m,
      ChatMessage(s.label, isUser: true),
      ChatMessage(
        card == null ? s.emptyText : s.intro,
        isUser: false,
        structured: card,
      ),
    ];
    _lastFailed = null;
    _lastFailedPhoto = null;
    notifyListeners();
    unawaited(_store.save(_messages));
  }

  /// Re-reads today's allowance.
  Future<void> refreshUsage() async {
    final u = await _repo.usage();
    if (u != null) {
      _usage = u;
      notifyListeners();
    }
  }

  void _fail(
    String question,
    String message, {
    bool retry = true,
    Uint8List? photo,
  }) {
    _lastFailed = retry ? question : null;
    _lastFailedPhoto = retry ? photo : null;
    _messages = [
      ..._messages,
      ChatMessage(message, isUser: false, isError: true),
    ];
  }

  /// Sends the question that failed once more (removes the failed attempt first).
  Future<void> retry() async {
    final text = _lastFailed;
    final photo = _lastFailedPhoto;
    if ((text == null && photo == null) || _waiting) return;
    final m = [..._messages];
    if (m.isNotEmpty && m.last.isError) m.removeLast();
    if (m.isNotEmpty && m.last.isUser) m.removeLast();
    _messages = m;
    _lastFailed = null;
    _lastFailedPhoto = null;
    await send(text ?? '', photo: photo);
  }

  /// Starts a fresh conversation (also removes the copy on the phone).
  Future<void> clear() async {
    if (_waiting) return;
    _messages = [_greeting()];
    _lastFailed = null;
    _lastFailedPhoto = null;
    notifyListeners();
    await _store.clear();
  }
}
