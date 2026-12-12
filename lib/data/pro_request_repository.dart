import '../core/network/api_exception.dart';
import '../models/admin_models.dart';
import 'mock_backend_store.dart';

/// The signed-in user's request to be upgraded to the paid plan (an
/// administrator approves it).
///
/// Do not confuse it with `SubscriptionRepository` (GET /api/plan,
/// POST /api/plan/subscribe), which EXISTS on the server and switches the plan
/// at once while `PREMIUM_DEV_SUBSCRIBE=true`. The request-and-approve flow
/// has no server contract yet (lib/docs/BACKEND_CONTRACT_NEEDED.md).
abstract class ProRequestRepository {
  bool get isMock;

  /// The user's latest request, or null when they never asked.
  Future<ProRequest?> mine();
  Future<ProRequest> submit(String note);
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
      throw const ApiException('You already have a request waiting.',
          statusCode: 409);
    }
    final r = ProRequest(
      id: _store.nextId('R'),
      userName: 'You',
      userEmail: MockBackendStore.myEmail,
      note: note.trim(),
      status: ProRequestStatus.pending,
      requestedAt: DateTime.now(),
    );
    _store.myRequest = r;
    _store.proRequests.insert(0, r);
    return r;
  }
}
