import 'package:flutter/foundation.dart';
import '../data/pro_request_repository.dart';
import '../models/admin_models.dart';
import 'load_state.dart';
import 'load_status.dart';

/// The user's request for the paid plan (an administrator approves it).
class ProRequestController extends ChangeNotifier {
  ProRequestController(this._repo);
  final ProRequestRepository _repo;

  bool _disposed = false;
  bool _submitting = false;
  LoadState<ProRequest?> _mine = const LoadState();

  /// `data` is null when the user never sent a request.
  LoadState<ProRequest?> get mine => _mine;
  bool get submitting => _submitting;
  bool get isMock => _repo.isMock;

  /// A request is waiting for an answer: a second one cannot be sent.
  bool get hasPending => _mine.data?.isPending ?? false;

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
    _mine = _mine.toLoading();
    notifyListeners();
    _mine = await runLoad<ProRequest?>(_repo.mine, keep: _mine.data);
    notifyListeners();
  }

  /// Sends the request. Throws an `ApiException` (the form shows it).
  Future<void> submit(String note) async {
    if (_submitting) return;
    _submitting = true;
    notifyListeners();
    try {
      final r = await _repo.submit(note);
      _mine = LoadState<ProRequest?>(status: LoadStatus.ready, data: r);
    } finally {
      _submitting = false;
      notifyListeners();
    }
  }
}
