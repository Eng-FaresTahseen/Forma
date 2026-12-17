import '../core/l10n/app_locale.dart';
import 'dart:async';
import 'dart:math';

import '../core/network/api_client.dart';
import '../core/network/api_config.dart';
import '../core/network/api_exception.dart';
import '../core/utils/json_utils.dart';
import '../models/admin_models.dart';
import '../models/app_update_models.dart';
import '../models/support_models.dart';
import 'admin_repository.dart';
import 'app_update_repository.dart';
import 'pro_request_repository.dart';
import 'support_repository.dart';

/// The real (Spring Boot) implementations of the feature repositories.
/// Endpoints and DTOs follow `Forma_Flutter_API_Documentation.md`:
///   * support        -> /api/support/*            (section 11)
///   * admin          -> /api/admin/*              (sections 9.6, 10, 11.3)
///   * upgrade/redeem -> /api/subscription-requests, /api/redemption-codes
///   * app updates    -> /api/app-updates/*        (section 13)
/// Screens and controllers only know the abstract repositories.

// ── Shared helpers ──────────────────────────────────────────────────────────

/// Reads the pages of a `PageOf<T>` endpoint (`{items, page, totalPages}`),
/// at most [maxPages] of them.
Future<List<Map<String, dynamic>>> _allItems(
  ApiClient api,
  String path, {
  Map<String, dynamic> query = const {},
  int size = 50,
  int maxPages = 4,
}) async {
  final out = <Map<String, dynamic>>[];
  for (var page = 0; page < maxPages; page++) {
    final j = asObject(
      await api.get(path, query: {...query, 'page': page, 'size': size}),
    );
    out.addAll(asObjects(j['items']));
    if (page + 1 >= asInt(j['totalPages'], 1)) break;
  }
  return out;
}

/// One key per user action: a retry of the SAME action must reuse it.
String _newKey(String scope) =>
    '$scope-${DateTime.now().microsecondsSinceEpoch}-${Random().nextInt(1 << 30)}';

DateTime? _optDate(Object? v) =>
    v is String ? DateTime.tryParse(v)?.toLocal() : null;

/// Marks a conversation as read. A failure is not worth telling the user.
Future<void> _markRead(ApiClient api, String path) async {
  try {
    await api.post(path);
  } catch (_) {}
}

// ── Support DTO -> UI model ────────────────────────────────────────────────

TicketStatus _ticketStatus(Object? raw) =>
    switch (asString(raw).toUpperCase()) {
      'CLOSED' => TicketStatus.closed,
      'RESOLVED' => TicketStatus.answered,
      _ => TicketStatus.open, // OPEN, IN_PROGRESS
    };

SupportMessage _messageFrom(Map<String, dynamic> j) => SupportMessage(
  id: asString(j['id']),
  text: asString(j['body']),
  fromAdmin: asString(j['authorSide']).toUpperCase() == 'ADMIN',
  sentAt: asDate(j['createdAt']),
);

List<SupportMessage> _messagesFrom(List<Map<String, dynamic>> items) =>
    [for (final j in items) _messageFrom(j)]
      ..sort((a, b) => a.sentAt.compareTo(b.sentAt));

/// `TicketView` (user) and `AdminTicketView` (admin, has `requester`).
SupportTicket _ticketFrom(
  Map<String, dynamic> j, {
  List<SupportMessage> messages = const [],
}) {
  final who = asObject(j['requester']);
  return SupportTicket(
    id: asString(j['id']),
    subject: asString(j['subject']),
    status: _ticketStatus(j['status']),
    createdAt: asDate(j['createdAt']),
    updatedAt: asDate(j['lastActivityAt'] ?? j['updatedAt']),
    messages: messages,
    userName: asString(who['name']),
    userEmail: asString(who['email']),
  );
}

// ── Subscription request DTO -> UI model ───────────────────────────────────

bool _isEnded(ProRequestStatus s) =>
    s == ProRequestStatus.revoked ||
    s == ProRequestStatus.cancelled ||
    s == ProRequestStatus.expired;

/// `MyRequestView` (user) and `AdminRequestView` (admin, has `user`).
ProRequest _requestFrom(Map<String, dynamic> j) {
  final user = asObject(j['user']);
  final until = _optDate(j['grantedUntil']);
  var status = switch (asString(j['status']).toUpperCase()) {
    'APPROVED' => ProRequestStatus.approved,
    'REJECTED' => ProRequestStatus.rejected,
    'CANCELLED' => ProRequestStatus.cancelled,
    _ => ProRequestStatus.pending,
  };
  if (status == ProRequestStatus.approved) {
    final state = asString(user['subscriptionState']).toUpperCase();
    if (until != null && until.isBefore(DateTime.now())) {
      status = ProRequestStatus.expired;
    } else if (state == 'NONE') {
      status = ProRequestStatus.revoked; // deactivated by an administrator
    } else if (state == 'EXPIRED') {
      status = ProRequestStatus.expired;
    }
  }
  return ProRequest(
    id: asString(j['id']),
    userName: asString(user['name'], 'You'.tr),
    userEmail: asString(user['email']),
    note: asString(j['message']),
    status: status,
    requestedAt: asDate(j['createdAt']),
    decidedAt: _optDate(j['reviewedAt']),
    expiresAt: until,
  );
}

// ── User: support conversations ────────────────────────────────────────────

class HttpSupportRepository implements SupportRepository {
  HttpSupportRepository(this._api);
  final ApiClient _api;

  @override
  bool get isMock => false;

  @override
  Future<List<SupportTicket>> tickets() async {
    final items = await _allItems(
      _api,
      ApiConfig.url('support', 'tickets'),
      maxPages: 3,
    );
    return [for (final j in items) _ticketFrom(j)]
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
  }

  @override
  Future<SupportTicket> ticket(String id) async {
    final base = ApiConfig.url('support', 'tickets/$id');
    final r = await Future.wait<Object?>([
      _api.get(base),
      _allItems(_api, '$base/messages', size: 100, maxPages: 5),
    ]);
    unawaited(_markRead(_api, '$base/read'));
    return _ticketFrom(
      asObject(r[0]),
      messages: _messagesFrom(r[1] as List<Map<String, dynamic>>),
    );
  }

  @override
  Future<SupportTicket> create(
    String subject,
    String message, {
    SupportCategory category = SupportCategory.other,
  }) async {
    final j = asObject(
      await _api.post(
        ApiConfig.url('support', 'tickets'),
        body: {
          'subject': subject.trim(),
          'category': category.apiName,
          'firstMessage': message.trim(),
        },
        idempotencyKey: _newKey('ticket'),
      ),
    );
    return _ticketFrom(
      asObject(j['ticket']),
      messages: [_messageFrom(asObject(j['firstMessage']))],
    );
  }

  @override
  Future<SupportMessage> send(String ticketId, String text) async =>
      _messageFrom(
        asObject(
          await _api.post(
            ApiConfig.url('support', 'tickets/$ticketId/messages'),
            body: {'body': text.trim()},
          ),
        ),
      );
}

// ── User: Forma Pro request and code ───────────────────────────────────────

class HttpProRequestRepository implements ProRequestRepository {
  HttpProRequestRepository(this._api);
  final ApiClient _api;

  @override
  bool get isMock => false;

  /// The list is newest first, so the first item is the latest request.
  @override
  Future<ProRequest?> mine() async {
    final j = asObject(
      await _api.get(
        ApiConfig.url('subscription-requests'),
        query: {'page': 0, 'size': 1},
      ),
    );
    final items = asObjects(j['items']);
    return items.isEmpty ? null : _requestFrom(items.first);
  }

  @override
  Future<ProRequest> submit(String note) async {
    final text = note.trim();
    return _requestFrom(
      asObject(
        await _api.post(
          ApiConfig.url('subscription-requests'),
          body: text.isEmpty ? null : {'message': text},
        ),
      ),
    );
  }

  @override
  Future<ProRequest> cancel(String id) async => _requestFrom(
    asObject(
      await _api.post(ApiConfig.url('subscription-requests', '$id/cancel')),
    ),
  );

  @override
  Future<RedeemResult> redeem(String code) async {
    final j = asObject(
      await _api.post(
        ApiConfig.url('redemption-codes', 'redeem'),
        body: {'code': code.trim()},
      ),
    );
    return RedeemResult(
      expiresAt: _optDate(j['expiresAt']),
      grantedDays: asInt(j['grantedDays']),
      extended: asBool(j['extended']),
    );
  }
}

// ── Admin ──────────────────────────────────────────────────────────────────

class HttpAdminRepository implements AdminRepository {
  HttpAdminRepository(this._api);
  final ApiClient _api;

  @override
  bool get isMock => false;

  @override
  Future<bool> isAdmin() async {
    try {
      await _api.get(ApiConfig.url('admin', 'me'));
      return true;
    } catch (_) {
      return false; // 403 for a normal user, or no connection
    }
  }

  @override
  Future<AdminDashboard> dashboard() async {
    final r = await Future.wait<Object?>([
      _api.get(ApiConfig.url('admin', 'support/summary')),
      _api.get(
        ApiConfig.url('admin', 'dashboard/summary'),
        query: {'days': 30},
      ),
    ]);
    final support = asObject(r[0]);
    final summary = asObject(r[1]);
    return AdminDashboard(
      openTickets:
          asInt(support['openTickets']) + asInt(support['inProgressTickets']),
      awaitingReply: asInt(support['awaitingAdminResponse']),
      activeSubscribers: asInt(asObject(summary['users'])['premiumActive']),
      pendingRequests: asInt(summary['pendingSubscriptionRequests']),
    );
  }

  @override
  Future<List<SupportTicket>> tickets({TicketStatus? status}) async {
    final List<Map<String, dynamic>> queries = switch (status) {
      null => [<String, dynamic>{}],
      TicketStatus.closed => [
        {'status': 'CLOSED'},
      ],
      TicketStatus.answered => [
        {'status': 'RESOLVED'},
      ],
      TicketStatus.open => [
        {'status': 'OPEN'},
        {'status': 'IN_PROGRESS'},
      ],
    };
    final path = ApiConfig.url('admin', 'support/tickets');
    final pages = await Future.wait([
      for (final q in queries) _allItems(_api, path, query: q, maxPages: 3),
    ]);
    return [
      for (final items in pages)
        for (final j in items) _ticketFrom(j),
    ]..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
  }

  @override
  Future<SupportTicket> ticket(String id) async {
    final base = ApiConfig.url('admin', 'support/tickets/$id');
    final r = await Future.wait<Object?>([
      _api.get(base),
      _allItems(_api, '$base/messages', maxPages: 10),
    ]);
    unawaited(_markRead(_api, '$base/read'));
    return _ticketFrom(
      asObject(asObject(r[0])['ticket']),
      messages: _messagesFrom(r[1] as List<Map<String, dynamic>>),
    );
  }

  @override
  Future<SupportMessage> reply(String ticketId, String text) async =>
      _messageFrom(
        asObject(
          await _api.post(
            ApiConfig.url('admin', 'support/tickets/$ticketId/messages'),
            body: {'body': text.trim()},
          ),
        ),
      );

  @override
  Future<SupportTicket> close(String ticketId) async {
    await _api.patch(
      ApiConfig.url('admin', 'support/tickets/$ticketId/status'),
      body: {'status': 'CLOSED'},
    );
    return ticket(ticketId); // keeps the messages on screen
  }

  @override
  Future<List<ProRequest>> proRequests({ProRequestStatus? status}) async {
    // "Ended" (revoked / cancelled / expired) has no single server filter:
    // read everything and keep the ended ones.
    final server = switch (status) {
      ProRequestStatus.pending => 'PENDING',
      ProRequestStatus.approved => 'APPROVED',
      ProRequestStatus.rejected => 'REJECTED',
      _ => null,
    };
    final items = await _allItems(
      _api,
      ApiConfig.url('admin', 'subscription-requests'),
      query: {'status': ?server},
      maxPages: 4,
    );
    bool keep(ProRequest r) {
      if (status == null) return true;
      final wantsEnded =
          status == ProRequestStatus.revoked ||
          status == ProRequestStatus.cancelled ||
          status == ProRequestStatus.expired;
      return wantsEnded ? _isEnded(r.status) : r.status == status;
    }

    return [
      for (final j in items)
        if (keep(_requestFrom(j))) _requestFrom(j),
    ]..sort((a, b) => b.requestedAt.compareTo(a.requestedAt));
  }

  @override
  Future<ProRequest> approve(String requestId, {int months = 1}) async =>
      _requestFrom(
        asObject(
          await _api.post(
            ApiConfig.url('admin', 'subscription-requests/$requestId/approve'),
            body: {'durationDays': (months * 30).clamp(1, 1095).toInt()},
          ),
        ),
      );

  @override
  Future<ProRequest> reject(String requestId) async => _requestFrom(
    asObject(
      await _api.post(
        ApiConfig.url('admin', 'subscription-requests/$requestId/reject'),
      ),
    ),
  );

  /// There is no "revoke a request" endpoint: ending an active Pro period is
  /// `PUT /api/admin/users/{userId}/subscription` with action DEACTIVATE.
  @override
  Future<ProRequest> revoke(String requestId) async {
    final req = asObject(
      await _api.get(
        ApiConfig.url('admin', 'subscription-requests/$requestId'),
      ),
    );
    final userId = asString(asObject(req['user'])['id']);
    if (userId.isEmpty) {
      throw ApiException('We could not find that.'.tr, statusCode: 404);
    }
    await _api.put(
      ApiConfig.url('admin', 'users/$userId/subscription'),
      body: {
        'action': 'DEACTIVATE',
        'note': 'Ended from the Forma app (request $requestId).',
      },
    );
    return _requestFrom(req)
        .copyWith(status: ProRequestStatus.revoked, decidedAt: DateTime.now());
  }
}

// ── App updates ────────────────────────────────────────────────────────────

class HttpAppUpdateRepository implements AppUpdateRepository {
  HttpAppUpdateRepository(this._api, this._installedVersion);
  final ApiClient _api;

  /// "1.0.0+14": version name + build number (= the server's version code).
  final Future<String> Function() _installedVersion;

  @override
  bool get isMock => false;

  static int _buildNumber(String v) {
    final i = v.indexOf('+');
    return i < 0 ? 0 : int.tryParse(v.substring(i + 1)) ?? 0;
  }

  static String _versionName(String v) {
    final i = v.indexOf('+');
    return i < 0 ? v : v.substring(0, i);
  }

  @override
  Future<AppUpdateInfo?> latest() async {
    final current = await _installedVersion();
    final j = asObject(
      await _api.get(
        ApiConfig.url('app-updates', 'check'),
        query: {
          'platform': 'ANDROID',
          'currentVersionCode': _buildNumber(current),
        },
      ),
    );
    if (!asBool(j['updateAvailable'])) return null;

    // The app compares "name+build"; keep the build so a new build of the
    // same version name still counts as newer.
    final name = asString(j['latestVersion']).trim();
    final code = asInt(j['latestVersionCode']);
    final base = name.isEmpty ? _versionName(current) : name;
    final latest = code > 0 && !base.contains('+') ? '$base+$code' : base;
    return AppUpdateInfo(
      latestVersion: latest,
      // forceUpdate: nothing older than the newest release may keep running.
      minSupportedVersion: asBool(j['forceUpdate']) ? latest : '0.0.0',
      notes: asString(j['releaseNotes']),
      downloadUrl: asString(j['downloadUrl']),
    );
  }

  /// GET /api/app-updates/download needs the login token and answers 302 to
  /// the GitHub APK. A browser cannot send the token, so the app reads the
  /// redirect target itself and hands THAT to the browser.
  @override
  Future<String?> resolveDownload(String downloadUrl) async {
    final location = await _api.redirectLocation(downloadUrl);
    final uri = location == null ? null : Uri.tryParse(location);
    if (uri == null || !_isGithubHttps(uri)) {
      throw ApiException(
        'The download link is not available. Please try again later.'.tr,
      );
    }
    return uri.toString();
  }

  static bool _isGithubHttps(Uri u) {
    if (u.scheme != 'https') return false;
    final h = u.host.toLowerCase();
    return h == 'github.com' ||
        h.endsWith('.github.com') ||
        h == 'githubusercontent.com' ||
        h.endsWith('.githubusercontent.com');
  }
}
