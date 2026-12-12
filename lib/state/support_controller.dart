import 'package:flutter/foundation.dart';
import '../core/network/api_exception.dart';
import '../data/support_repository.dart';
import '../models/support_models.dart';
import 'load_state.dart';
import 'load_status.dart';

/// The user's list of support conversations. Screens read [tickets] and call
/// [load] / [create]; they never touch the repository.
class SupportController extends ChangeNotifier {
  SupportController(this._repo);
  final SupportRepository _repo;

  bool _disposed = false;
  LoadState<List<SupportTicket>> _tickets = const LoadState();

  LoadState<List<SupportTicket>> get tickets => _tickets;
  bool get isMock => _repo.isMock;

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  Future<void> load() async {
    _tickets = _tickets.toLoading();
    notifyListeners();
    _tickets = await runLoad(_repo.tickets, keep: _tickets.data);
    notifyListeners();
  }

  /// Opens a new conversation. Throws an `ApiException` (the form shows it).
  Future<SupportTicket> create(String subject, String message) async {
    final t = await _repo.create(subject, message);
    _put(t);
    return t;
  }

  /// The controller of one open conversation (the user's side).
  SupportThreadController thread(SupportTicket t) => SupportThreadController(
        initial: t,
        isAdminView: false,
        reload: () => _repo.ticket(t.id),
        sendText: (text) => _repo.send(t.id, text),
        onChanged: _put,
      );

  void _put(SupportTicket t) {
    final list = [...?_tickets.data];
    final i = list.indexWhere((x) => x.id == t.id);
    if (i >= 0) {
      list[i] = t;
    } else {
      list.insert(0, t);
    }
    list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    _tickets = LoadState(status: LoadStatus.ready, data: list);
    notifyListeners();
  }
}

/// One conversation, used for BOTH sides: the user's Support chat and the
/// administrator's inbox. [isAdminView] decides which messages are "mine".
///
/// Sending is optimistic: the message appears at once, faded; if the server
/// refuses it, it stays in the list marked failed with a "Try again" action.
class SupportThreadController extends ChangeNotifier {
  SupportThreadController({
    required SupportTicket initial,
    required this.isAdminView,
    required Future<SupportTicket> Function() reload,
    required Future<SupportMessage> Function(String text) sendText,
    Future<SupportTicket> Function()? closeTicket,
    void Function(SupportTicket)? onChanged,
  })  : _ticket = initial,
        _reload = reload,
        _sendText = sendText,
        _closeTicket = closeTicket,
        _onChanged = onChanged;

  final bool isAdminView;
  final Future<SupportTicket> Function() _reload;
  final Future<SupportMessage> Function(String) _sendText;
  final Future<SupportTicket> Function()? _closeTicket;
  final void Function(SupportTicket)? _onChanged;

  SupportTicket _ticket;
  bool _disposed = false;
  bool _refreshing = false;
  bool _closing = false;
  String? _error;
  int _local = 0;

  SupportTicket get ticket => _ticket;
  List<SupportMessage> get messages => _ticket.messages;
  bool get refreshing => _refreshing;
  bool get closing => _closing;
  bool get canClose => _closeTicket != null && !_ticket.isClosed;

  /// A message that is safe to show (last refresh / close problem), or null.
  String? get error => _error;

  /// A message of this conversation was written by the viewer.
  bool isMine(SupportMessage m) => m.fromAdmin == isAdminView;

  bool get hasFailed => _ticket.messages.any((m) => m.failed);

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _set(SupportTicket t, {bool report = true}) {
    _ticket = t;
    if (report) _onChanged?.call(t);
    notifyListeners();
  }

  /// Re-reads the conversation. Local messages that are still waiting or
  /// failed are kept at the end, so a refresh never makes them vanish.
  Future<void> refresh() async {
    if (_refreshing) return;
    _refreshing = true;
    _error = null;
    notifyListeners();
    try {
      final fresh = await _reload();
      final local = [
        for (final m in _ticket.messages)
          if (m.pending || m.failed) m
      ];
      _set(fresh.copyWith(messages: [...fresh.messages, ...local]));
    } catch (e) {
      _error = friendlyError(e);
    }
    _refreshing = false;
    notifyListeners();
  }

  Future<void> send(String raw) async {
    final text = raw.trim();
    if (text.isEmpty || _ticket.isClosed) return;
    final id = 'local-${_local++}';
    _set(
        _ticket.copyWith(messages: [
          ..._ticket.messages,
          SupportMessage(
              id: id,
              text: text,
              fromAdmin: isAdminView,
              sentAt: DateTime.now(),
              pending: true),
        ]),
        report: false);
    await _deliver(id, text);
  }

  /// Sends a message that failed once more.
  Future<void> retry(String localId) async {
    final i = _ticket.messages.indexWhere((m) => m.id == localId && m.failed);
    if (i < 0) return;
    final m = _ticket.messages[i];
    _replace(localId, m.copyWith(pending: true, failed: false));
    await _deliver(localId, m.text);
  }

  Future<void> _deliver(String localId, String text) async {
    try {
      final sent = await _sendText(text);
      final msgs = [
        for (final m in _ticket.messages)
          if (m.id != localId) m,
        sent,
      ];
      _set(_ticket.copyWith(
        messages: msgs,
        updatedAt: sent.sentAt,
        status: isAdminView ? TicketStatus.answered : TicketStatus.open,
      ));
    } catch (e) {
      _error = friendlyError(e);
      _replace(localId,
          _ticket.messages.firstWhere((m) => m.id == localId).copyWith(
              pending: false, failed: true));
    }
  }

  void _replace(String id, SupportMessage updated) {
    _set(
        _ticket.copyWith(messages: [
          for (final m in _ticket.messages) m.id == id ? updated : m
        ]),
        report: false);
  }

  /// Administrators only. Returns true when the conversation is now closed.
  Future<bool> close() async {
    final closer = _closeTicket;
    if (closer == null || _closing || _ticket.isClosed) return false;
    _closing = true;
    _error = null;
    notifyListeners();
    try {
      final t = await closer();
      _set(t.copyWith(messages: _ticket.messages));
      _closing = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = friendlyError(e);
      _closing = false;
      notifyListeners();
      return false;
    }
  }
}
