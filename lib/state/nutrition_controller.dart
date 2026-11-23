import 'package:flutter/foundation.dart';
import '../core/network/api_exception.dart';
import '../data/nutrition_repository.dart';
import '../models/nutrition_models.dart';
import 'load_status.dart';

class NutritionController extends ChangeNotifier {
  NutritionController(this._repo) : _day = NutritionDay.empty(_today());
  final NutritionRepository _repo;

  NutritionDay _day;
  LoadStatus _status = LoadStatus.idle;
  String? _error;
  bool _disposed = false;

  static DateTime _today() {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  NutritionDay get day => _day;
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

  /// Loads "today". Also used when the app returns to the foreground, so a
  /// new calendar day starts fresh.
  Future<void> load() async {
    final today = _today();
    if (_status != LoadStatus.ready || _day.date != today) {
      _status = LoadStatus.loading;
      notifyListeners();
    }
    _error = null;
    try {
      _day = await _repo.summary(today);
      _status = LoadStatus.ready;
    } on ApiException catch (e) {
      _error = e.message;
      if (_status != LoadStatus.ready) _status = LoadStatus.error;
    }
    notifyListeners();
  }

  /// Waits for the server (we need its id and totals). Throws [ApiException].
  Future<void> addFood(NewFood food) async {
    final saved = await _repo.addFood(food, _day.date);
    _day = _day.copyWith(foods: [..._day.foods, saved]);
    notifyListeners();
  }

  /// Optimistic; restores the list if the server refuses.
  Future<void> removeFood(String id) async {
    final before = _day;
    _day = _day.copyWith(foods: _day.foods.where((f) => f.id != id).toList());
    notifyListeners();
    try {
      await _repo.removeFood(id);
    } on ApiException {
      _day = before;
      notifyListeners();
      rethrow;
    }
  }

  /// Adds water (optimistic); the server returns the real day total.
  Future<void> addWater(double liters) async {
    final before = _day;
    _day = _day.copyWith(waterL: _day.waterL + liters);
    notifyListeners();
    try {
      final total = await _repo.addWater(_day.date, liters);
      _day = _day.copyWith(waterL: total);
      notifyListeners();
    } on ApiException {
      _day = before;
      notifyListeners();
      rethrow;
    }
  }
}
