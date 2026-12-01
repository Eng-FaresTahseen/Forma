import 'dart:async';
import 'package:flutter/foundation.dart';
import '../core/network/api_exception.dart';
import '../data/coach_local_store.dart';
import '../data/coach_repository.dart';
import '../models/coach_models.dart';

/// The AI coach conversation. Screens never call the repository: they read
/// [messages] and call [send], [retry] or [clear].
class CoachController extends ChangeNotifier {
  CoachController(this._repo, this._store, {required String firstName})
      : _firstName = firstName {
    _messages = [_greeting()];
  }

  final CoachRepository _repo;
  final CoachLocalStore _store;
  final String _firstName;

  late List<ChatMessage> _messages;
  bool _waiting = false;
  bool _available = true;
  bool _disposed = false;
  String? _lastFailed;
  AiUsage? _usage;

  List<ChatMessage> get messages => List.unmodifiable(_messages);
  bool get waiting => _waiting;

  /// False only when the server says no AI is configured.
  bool get available => _available;

  /// Today's AI allowance (null until loaded or when unreadable).
  AiUsage? get usage => _usage;

  /// The daily allowance is used up: asking is pointless until it resets.
  bool get blocked => _usage?.exhausted ?? false;

  /// True when the last question failed and can be sent again.
  bool get canRetry => _lastFailed != null && !_waiting;

  ChatMessage _greeting() => ChatMessage(
      'Hi $_firstName! I am your Forma coach. Ask me about your workout, '
      'meals or progress.',
      isUser: false);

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
    final ok = await _repo.available();
    if (ok != _available) {
      _available = ok;
      notifyListeners();
    }
  }

  Future<void> send(String raw) async {
    final text = raw.trim();
    if (text.isEmpty || _waiting || blocked) return;

    final history = historyForServer(_messages); // before the new message
    _messages = [
      for (final m in _messages)
        if (!m.isError) m,
      ChatMessage(text, isUser: true),
    ];
    _lastFailed = null;
    _waiting = true;
    notifyListeners();

    try {
      final reply = await _repo.chat(text, history: history);
      _messages = [
        ..._messages,
        ChatMessage(reply.text, isUser: false, flagged: reply.flagged),
      ];
      unawaited(_store.save(_messages));
    } on ApiException catch (e) {
      // 429 = daily allowance used up: sending the same question again cannot work.
      _fail(text, e.message, retry: e.statusCode != 429);
    } catch (_) {
      _fail(text, 'Sorry, something went wrong. Please try again.');
    }
    _waiting = false;
    notifyListeners();
    unawaited(refreshUsage());
  }

  /// Re-reads today's allowance (also after the user adds or removes their own key).
  Future<void> refreshUsage() async {
    final u = await _repo.usage();
    if (u != null) {
      _usage = u;
      notifyListeners();
    }
  }

  void _fail(String question, String message, {bool retry = true}) {
    _lastFailed = retry ? question : null;
    _messages = [..._messages, ChatMessage(message, isUser: false, isError: true)];
  }

  /// Sends the question that failed once more (removes the failed attempt first).
  Future<void> retry() async {
    final text = _lastFailed;
    if (text == null || _waiting) return;
    final m = [..._messages];
    if (m.isNotEmpty && m.last.isError) m.removeLast();
    if (m.isNotEmpty && m.last.isUser && m.last.text == text) m.removeLast();
    _messages = m;
    _lastFailed = null;
    await send(text);
  }

  /// Starts a fresh conversation (also removes the copy on the phone).
  Future<void> clear() async {
    if (_waiting) return;
    _messages = [_greeting()];
    _lastFailed = null;
    notifyListeners();
    await _store.clear();
  }
}
