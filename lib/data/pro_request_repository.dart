import '../core/l10n/app_locale.dart';
import '../core/network/api_exception.dart';
import '../models/admin_models.dart';
import 'mock_backend_store.dart';

/// The signed-in user's request to be upgraded to the paid plan (an
/// administrator approves it).
///
/// Real implementation: `HttpProRequestRepository`
/// (/api/subscription-requests, /api/redemption-codes/redeem).
abstract class ProRequestRepository {
  bool get isMock;

  /// The user's latest request, or null when they never asked.
  Future<ProRequest?> mine();
  Future<ProRequest> submit(String note);

  /// Withdraws a request that is still pending.
  Future<ProRequest> cancel(String id);

  /// Redeems a one-time Forma Pro code.
  Future<RedeemResult> redeem(String code);
}

class UnavailableProRequestRepository implements ProRequestRepository {
  const UnavailableProRequestRepository();
  static const _e = FeatureUnavailableException('Upgrade requests');

  @override
  bool get isMock => false;
  @override
  Future<ProRequest?> mine() => Future.error(_e);
  @override
  Future<ProRequest> submit(String note) => Future.error(_e);
  @override
  Future<ProRequest> cancel(String id) => Future.error(_e);
  @override
  Future<RedeemResult> redeem(String code) => Future.error(_e);
}

class MockProRequestRepository implements ProRequestRepository {
  MockProRequestRepository(this._store);
  final MockBackendStore _store;

  @override
  bool get isMock => true;

  @override
  Future<ProRequest?> mine() async {
    await _store.lag();
    return _store.myRequest;
  }

  @override
  Future<ProRequest> submit(String note) async {
    await _store.lag();
    final current = _store.myRequest;
    if (current != null && current.isPending) {
      throw ApiException(
        'You already have a request waiting.'.tr,
        statusCode: 409,
      );
    }
    final r = ProRequest(
      id: _store.nextId('R'),
      userName: 'You'.tr,
      userEmail: MockBackendStore.myEmail,
      note: note.trim(),
      status: ProRequestStatus.pending,
      requestedAt: DateTime.now(),
    );
    _store.myRequest = r;
    _store.proRequests.insert(0, r);
    return r;
  }

  @override
  Future<ProRequest> cancel(String id) async {
    await _store.lag();
    final r = _store.myRequest;
    if (r == null || r.id != id) {
      throw ApiException('We could not find that.'.tr, statusCode: 404);
    }
    if (!r.isPending) {
      throw ApiException(
        'That request was already handled.'.tr,
        statusCode: 409,
      );
    }
    final updated = r.copyWith(
      status: ProRequestStatus.cancelled,
      decidedAt: DateTime.now(),
    );
    _store.myRequest = updated;
    final i = _store.proRequests.indexWhere((x) => x.id == id);
    if (i >= 0) _store.proRequests[i] = updated;
    return updated;
  }

  /// Demo only: the code "DEMO" is accepted.
  @override
  Future<RedeemResult> redeem(String code) async {
    await _store.lag();
    if (code.trim().toUpperCase() != 'DEMO') {
      throw ApiException(
        'This code is not valid. Please check it and try again.'.tr,
        statusCode: 400,
      );
    }
    return RedeemResult(
      expiresAt: DateTime.now().add(const Duration(days: 30)),
      grantedDays: 30,
    );
  }
}
