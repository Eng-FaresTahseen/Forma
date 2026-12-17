import '../core/l10n/app_locale.dart';
import '../core/network/api_exception.dart';
import '../models/support_models.dart';
import 'mock_backend_store.dart';

/// Support conversations of the signed-in user.
///
/// The real implementation is `HttpSupportRepository`
/// (`data/http_feature_repositories.dart`, /api/support/*).
/// [MockSupportRepository] is for demos (`FORMA_MOCK_BACKEND=true`) only.
abstract class SupportRepository {
  /// True when the data is fake. Screens show a "preview data" banner.
  bool get isMock;

  Future<List<SupportTicket>> tickets();
  Future<SupportTicket> ticket(String id);
  Future<SupportTicket> create(
    String subject,
    String message, {
    SupportCategory category = SupportCategory.other,
  });
  Future<SupportMessage> send(String ticketId, String text);
}

class UnavailableSupportRepository implements SupportRepository {
  const UnavailableSupportRepository();
  static const _e = FeatureUnavailableException('Support chat');

  @override
  bool get isMock => false;
  @override
  Future<List<SupportTicket>> tickets() => Future.error(_e);
  @override
  Future<SupportTicket> ticket(String id) => Future.error(_e);
  @override
  Future<SupportTicket> create(
    String subject,
    String message, {
    SupportCategory category = SupportCategory.other,
  }) => Future.error(_e);
  @override
  Future<SupportMessage> send(String ticketId, String text) => Future.error(_e);
}

class MockSupportRepository implements SupportRepository {
  MockSupportRepository(this._store);
  final MockBackendStore _store;

  @override
  bool get isMock => true;

  bool _mine(SupportTicket t) => t.userName == MockBackendStore.myName;

  @override
  Future<List<SupportTicket>> tickets() async {
    await _store.lag();
    final mine = _store.tickets.where(_mine).toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return mine;
  }

  @override
  Future<SupportTicket> ticket(String id) async {
    await _store.lag(200);
    return _store.tickets.firstWhere(
      (t) => t.id == id && _mine(t),
      orElse: () =>
          throw ApiException('We could not find that.'.tr, statusCode: 404),
    );
  }

  @override
  Future<SupportTicket> create(
    String subject,
    String message, {
    SupportCategory category = SupportCategory.other,
  }) async {
    await _store.lag();
    final now = DateTime.now();
    final t = SupportTicket(
      id: _store.nextId('T'),
      subject: subject.trim(),
      status: TicketStatus.open,
      createdAt: now,
      updatedAt: now,
      userName: MockBackendStore.myName,
      userEmail: MockBackendStore.myEmail,
      messages: [
        SupportMessage(
          id: _store.nextId('M'),
          text: message.trim(),
          fromAdmin: false,
          sentAt: now,
        ),
      ],
    );
    _store.tickets.insert(0, t);
    return t;
  }

  @override
  Future<SupportMessage> send(String ticketId, String text) async {
    await _store.lag();
    final i = _store.tickets.indexWhere((t) => t.id == ticketId && _mine(t));
    if (i < 0) {
      throw ApiException('We could not find that.'.tr, statusCode: 404);
    }
    final t = _store.tickets[i];
    if (t.isClosed) {
      throw ApiException('This conversation is closed.'.tr, statusCode: 409);
    }
    final now = DateTime.now();
    final m = SupportMessage(
      id: _store.nextId('M'),
      text: text.trim(),
      fromAdmin: false,
      sentAt: now,
    );
    _store.tickets[i] = t.copyWith(
      status: TicketStatus.open,
      updatedAt: now,
      messages: [...t.messages, m],
    );
    return m;
  }
}
