import 'package:flutter/foundation.dart';

import '../core/network/api_exception.dart';
import '../data/groups_repository.dart';
import '../models/group_models.dart';
import 'load_status.dart';

class GroupsController extends ChangeNotifier {
  GroupsController(this._repo);
  final GroupsRepository _repo;

  static const ranges = ['Week', 'Month', 'All time'];
  static String _apiRange(String r) => switch (r) {
    'Week' => 'week',
    'Month' => 'month',
    _ => 'all',
  };

  List<Crew> _crews = const [];
  Crew? _selected;
  Leaderboard? _board;
  String _range = 'Week';
  LoadStatus _status = LoadStatus.idle;
  String? _error;
  bool _disposed = false;

  List<Crew> get crews => _crews;
  Crew? get selected => _selected;
  Leaderboard? get board => _board;
  String get range => _range;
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
    _status = LoadStatus.loading;
    _error = null;
    notifyListeners();
    try {
      _crews = await _repo.mine();
      _selected = _crews.isEmpty
          ? null
          : _crews.firstWhere(
              (c) => c.id == _selected?.id,
              orElse: () => _crews.first,
            );
      await _loadBoard();
      _status = LoadStatus.ready;
    } on ApiException catch (e) {
      _error = e.message;
      _status = LoadStatus.error;
    }
    notifyListeners();
  }

  Future<void> _loadBoard() async {
    final c = _selected;
    _board = c == null
        ? null
        : await _repo.leaderboard(c.id, _apiRange(_range));
  }

  Future<void> setRange(String r) async {
    _range = r;
    notifyListeners();
    try {
      await _loadBoard();
    } on ApiException catch (e) {
      _error = e.message;
    }
    notifyListeners();
  }

  Future<void> create(String name) async {
    _selected = await _repo.create(name);
    await load();
  }

  Future<void> join(String code) async {
    _selected = await _repo.join(code);
    await load();
  }

  Future<void> leave() async {
    final c = _selected;
    if (c == null) return;
    await _repo.leave(c.id);
    _selected = null;
    await load();
  }
}
