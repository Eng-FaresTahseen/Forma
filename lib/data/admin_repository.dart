import '../core/l10n/app_locale.dart';
import '../core/network/api_exception.dart';
import '../models/admin_models.dart';
import '../models/support_models.dart';
import 'mock_backend_store.dart';

/// Admin operations: dashboard, support inbox, paid-plan requests.
///
/// The real implementation is `HttpAdminRepository`
/// (`data/http_feature_repositories.dart`, /api/admin/*). Every call is
/// authorised by Spring Boot; a 403 reaches the screens as an [ApiException]
/// with a friendly message. [MockAdminRepository] is for demos only.
abstract class AdminRepository {
  bool get isMock;

  /// True when the server accepts this user as an administrator
  /// (GET /api/admin/me answers 200; a normal user gets 403). Never throws:
  /// any problem counts as "not an admin". Hiding the entry is a convenience:
  /// the server authorises every admin call.
  Future<bool> isAdmin();

  Future<AdminDashboard> dashboard();

  Future<List<SupportTicket>> tickets({TicketStatus? status});
  Future<SupportTicket> ticket(String id);
  Future<SupportMessage> reply(String ticketId, String text);
  Future<SupportTicket> close(String ticketId);

  Future<List<ProRequest>> proRequests({ProRequestStatus? status});
  Future<ProRequest> approve(String requestId, {int months = 1});
  Future<ProRequest> reject(String requestId);
  Future<ProRequest> revoke(String requestId);
}

class UnavailableAdminRepository implements AdminRepository {
  const UnavailableAdminRepository();
  static const _e = FeatureUnavailableException('Admin tools');

  @override
  bool get isMock => false;
  @override
  Future<bool> isAdmin() async => false;
  @override
  Future<AdminDashboard> dashboard() => Future.error(_e);
  @override
  Future<List<SupportTicket>> tickets({TicketStatus? status}) =>
      Future.error(_e);
  @override
  Future<SupportTicket> ticket(String id) => Future.error(_e);
  @override
  Future<SupportMessage> reply(String ticketId, String text) =>
      Future.error(_e);
  @override
  Future<SupportTicket> close(String ticketId) => Future.error(_e);
  @override
  Future<List<ProRequest>> proRequests({ProRequestStatus? status}) =>
      Future.error(_e);
  @override
  Future<ProRequest> approve(String requestId, {int months = 1}) =>
      Future.error(_e);
  @override
  Future<ProRequest> reject(String requestId) => Future.error(_e);
  @override
  Future<ProRequest> revoke(String requestId) => Future.error(_e);
}

class MockAdminRepository implements AdminRepository {
  MockAdminRepository(this._store);
  final MockBackendStore _store;

  @override
  bool get isMock => true;

  /// Demo only: the admin entry is shown by `FeatureFlags.showAdminEntry`.
  @override
  Future<bool> isAdmin() async => false;

  @override
  Future<AdminDashboard> dashboard() async {
    await _store.lag();
    return AdminDashboard(
      openTickets: _store.tickets.where((t) => !t.isClosed).length,
      awaitingReply: _store.tickets
          .where((t) => t.status == TicketStatus.open)
          .length,
      activeSubscribers: _store.proRequests.where((r) => r.isActive).length,
      pendingRequests: _store.proRequests.where((r) => r.isPending).length,
    );
  }

  @override
  Future<List<SupportTicket>> tickets({TicketStatus? status}) async {
    await _store.lag();
    return [
      for (final t in _store.tickets)
        if (status == null || t.status == status) t,
    ]..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
  }

  int _ticketIndex(String id) {
    final i = _store.tickets.indexWhere((t) => t.id == id);
    if (i < 0) {
      throw ApiException('We could not find that.'.tr, statusCode: 404);
    }
    return i;
  }

  @override
  Future<SupportTicket> ticket(String id) async {
    await _store.lag(200);
    return _store.tickets[_ticketIndex(id)];
  }

  @override
  Future<SupportMessage> reply(String ticketId, String text) async {
    await _store.lag();
    final i = _ticketIndex(ticketId);
    final t = _store.tickets[i];
    if (t.isClosed) {
      throw ApiException('This conversation is closed.'.tr, statusCode: 409);
    }
    final now = DateTime.now();
    final m = SupportMessage(
      id: _store.nextId('M'),
      text: text.trim(),
      fromAdmin: true,
      sentAt: now,
    );
    _store.tickets[i] = t.copyWith(
      status: TicketStatus.answered,
      updatedAt: now,
      messages: [...t.messages, m],
    );
    return m;
  }

  @override
  Future<SupportTicket> close(String ticketId) async {
    await _store.lag();
    final i = _ticketIndex(ticketId);
    _store.tickets[i] = _store.tickets[i].copyWith(
      status: TicketStatus.closed,
      updatedAt: DateTime.now(),
    );
    return _store.tickets[i];
  }

  @override
  Future<List<ProRequest>> proRequests({ProRequestStatus? status}) async {
    await _store.lag();
    return [
      for (final r in _store.proRequests)
        if (status == null || r.status == status) r,
    ]..sort((a, b) => b.requestedAt.compareTo(a.requestedAt));
  }

  Future<ProRequest> _decide(
    String id,
    ProRequestStatus to, {
    DateTime? expiresAt,
  }) async {
    await _store.lag();
    final i = _store.proRequests.indexWhere((r) => r.id == id);
    if (i < 0) {
      throw ApiException('We could not find that.'.tr, statusCode: 404);
    }
    final r = _store.proRequests[i];
    final ok = switch (to) {
      ProRequestStatus.approved || ProRequestStatus.rejected => r.isPending,
      ProRequestStatus.revoked => r.isActive,
      ProRequestStatus.pending ||
      ProRequestStatus.cancelled ||
      ProRequestStatus.expired => false,
    };
    if (!ok) {
      throw ApiException(
        'That request was already handled.'.tr,
        statusCode: 409,
      );
    }
    final updated = r.copyWith(
      status: to,
      decidedAt: DateTime.now(),
      expiresAt: expiresAt,
    );
    _store.proRequests[i] = updated;
    return updated;
  }

  @override
  Future<ProRequest> approve(String requestId, {int months = 1}) => _decide(
    requestId,
    ProRequestStatus.approved,
    expiresAt: DateTime.now().add(Duration(days: 30 * months)),
  );

  @override
  Future<ProRequest> reject(String requestId) =>
      _decide(requestId, ProRequestStatus.rejected);

  @override
  Future<ProRequest> revoke(String requestId) =>
      _decide(requestId, ProRequestStatus.revoked);
}
