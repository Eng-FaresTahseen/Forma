import 'package:flutter/foundation.dart';
import '../data/admin_repository.dart';
import '../models/admin_models.dart';
import '../models/support_models.dart';
import 'load_state.dart';
import 'load_status.dart';
import 'support_controller.dart';

/// Admin dashboard, support inbox and paid-plan requests. Every action is
/// authorised by the SERVER; a refusal (403) arrives as an `ApiException` that
/// the screen shows in friendly words. The app never decides who is an admin.
class AdminController extends ChangeNotifier {
  AdminController(this._repo);
  final AdminRepository _repo;

  bool _disposed = false;
  LoadState<AdminDashboard> _dashboard = const LoadState();
  LoadState<List<SupportTicket>> _tickets = const LoadState();
  LoadState<List<ProRequest>> _requests = const LoadState();
  TicketStatus? _ticketFilter;
  ProRequestStatus? _requestFilter = ProRequestStatus.pending;
  final Set<String> _busy = {};

  LoadState<AdminDashboard> get dashboard => _dashboard;
  LoadState<List<SupportTicket>> get tickets => _tickets;
  LoadState<List<ProRequest>> get requests => _requests;
  TicketStatus? get ticketFilter => _ticketFilter;
  ProRequestStatus? get requestFilter => _requestFilter;
  bool get isMock => _repo.isMock;

  /// Ids of requests or tickets with an action running (their buttons wait).
  bool isBusy(String id) => _busy.contains(id);

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  Future<void> loadDashboard() async {
    _dashboard = _dashboard.toLoading();
    notifyListeners();
    _dashboard = await runLoad(_repo.dashboard, keep: _dashboard.data);
    notifyListeners();
  }

  /// [filter] null = all conversations.
  Future<void> loadTickets({TicketStatus? filter, bool keepFilter = false}) async {
    if (!keepFilter) _ticketFilter = filter;
    _tickets = _tickets.toLoading();
    notifyListeners();
    _tickets = await runLoad(() => _repo.tickets(status: _ticketFilter),
        keep: _tickets.data);
    notifyListeners();
  }

  /// [filter] null = all requests.
  Future<void> loadRequests(
      {ProRequestStatus? filter, bool keepFilter = false}) async {
    if (!keepFilter) _requestFilter = filter;
    _requests = _requests.toLoading();
    notifyListeners();
    _requests = await runLoad(() => _repo.proRequests(status: _requestFilter),
        keep: _requests.data);
    notifyListeners();
  }

  /// The controller of one conversation, administrator's side.
  SupportThreadController thread(SupportTicket t) => SupportThreadController(
        initial: t,
        isAdminView: true,
        reload: () => _repo.ticket(t.id),
        sendText: (text) => _repo.reply(t.id, text),
        closeTicket: () => _repo.close(t.id),
        onChanged: (updated) {
          final list = [...?_tickets.data];
          final i = list.indexWhere((x) => x.id == updated.id);
          if (i >= 0) list[i] = updated;
          _tickets = LoadState(status: LoadStatus.ready, data: list);
          notifyListeners();
        },
      );

  /// Each of these throws an `ApiException` when the server refuses; the
  /// screen shows it. On success the request is updated in the list (or
  /// dropped from it when it no longer matches the current filter).
  Future<void> approve(ProRequest r, {int months = 1}) =>
      _act(r, () => _repo.approve(r.id, months: months));

  Future<void> reject(ProRequest r) => _act(r, () => _repo.reject(r.id));

  Future<void> revoke(ProRequest r) => _act(r, () => _repo.revoke(r.id));

  Future<void> _act(ProRequest r, Future<ProRequest> Function() job) async {
    if (_busy.contains(r.id)) return;
    _busy.add(r.id);
    notifyListeners();
    try {
      final updated = await job();
      final list = [...?_requests.data];
      final i = list.indexWhere((x) => x.id == r.id);
      if (i >= 0) {
        if (_requestFilter == null || _requestFilter == updated.status) {
          list[i] = updated;
        } else {
          list.removeAt(i);
        }
      }
      _requests = LoadState(status: LoadStatus.ready, data: list);
      // The dashboard counters are now stale.
      if (_dashboard.ready) await loadDashboard();
    } finally {
      _busy.remove(r.id);
      notifyListeners();
    }
  }
}
