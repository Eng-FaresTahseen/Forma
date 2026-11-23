import 'package:flutter/foundation.dart';
import '../core/network/api_exception.dart';
import '../data/progress_repository.dart';
import '../models/progress_models.dart';
import 'load_status.dart';

class ProgressController extends ChangeNotifier {
  ProgressController(this._repo);
  final ProgressRepository _repo;

  ProgressData _data = ProgressData.empty();
  LoadStatus _status = LoadStatus.idle;
  String? _error;
  bool _disposed = false;

  ProgressData get data => _data;
  LoadStatus get status => _status;
  String? get error => _error;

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
    if (_status != LoadStatus.ready) {
      _status = LoadStatus.loading;
      notifyListeners();
    }
    _error = null;
    try {
      _data = await _repo.overview();
      _status = LoadStatus.ready;
    } on ApiException catch (e) {
      _error = e.message;
      if (_status != LoadStatus.ready) _status = LoadStatus.error;
    }
    notifyListeners();
  }

  Future<void> logWeight(double kg) async {
    await _repo.logWeight(DateTime.now(), kg);
    await load();
  }
}
