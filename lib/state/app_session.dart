import 'package:flutter/foundation.dart';

import '../core/services/plan_generator.dart';
import '../data/auth_repository.dart';
import '../models/food_entry.dart';

/// Single source of truth for "who is logged in, what is their plan, what did
/// they log today". Screens never keep their own copy of this data.
/// Later: back every list here with the local database + sync service.
class AppSession extends ChangeNotifier {
  AppSession(this._auth);
  final AuthRepository _auth;

  UserAccount? _user;
  bool _onboardingDone = false;
  UserProfile? _profile;
  GeneratedPlan? _plan;
  final List<FoodEntry> _foods = [];
  int _completedWorkouts = 0;

  // ── Read ──────────────────────────────────────────────────────
  UserAccount? get user => _user;
  bool get isLoggedIn => _user != null;
  bool get onboardingDone => _onboardingDone;
  UserProfile? get profile => _profile;
  GeneratedPlan? get plan => _plan;
  List<FoodEntry> get foods => List.unmodifiable(_foods);
  int get completedWorkouts => _completedWorkouts;

  // ── Auth (each returns an error message, or null on success) ──
  Future<String?> register(String name, String email, String password) =>
      _finishAuth(
          _auth.register(name: name, email: email, password: password));

  Future<String?> logIn(String email, String password) =>
      _finishAuth(_auth.login(email: email, password: password));

  Future<String?> signInWithGoogle() => _finishAuth(_auth.google());

  Future<String?> _finishAuth(Future<AuthResult> call) async {
    final r = await call;
    if (!r.ok) return r.error ?? 'Something went wrong.';
    _user = r.user;
    _onboardingDone = r.user!.onboardingCompleted;
    notifyListeners();
    return null;
  }

  Future<void> logOut() async {
    await _auth.logout();
    _user = null;
    _onboardingDone = false;
    _profile = null;
    _plan = null;
    _foods.clear();
    _completedWorkouts = 0;
    notifyListeners();
  }

  // ── Onboarding ────────────────────────────────────────────────
  /// Validates the answers, builds the plan locally (works offline).
  String? buildPlan(UserProfile p) {
    if (p.age < 14 || p.age > 90) return 'Enter an age between 14 and 90.';
    if (p.heightCm < 120 || p.heightCm > 230) {
      return 'Enter a height between 120 and 230 cm.';
    }
    if (p.weightKg < 30 || p.weightKg > 250) {
      return 'Enter a weight between 30 and 250 kg.';
    }
    if (p.daysPerWeek < 1 || p.daysPerWeek > 7) {
      return 'Days per week must be between 1 and 7.';
    }
    _profile = p;
    _plan = PlanGenerator.generate(p);
    notifyListeners();
    return null;
  }

  void completeOnboarding() {
    _onboardingDone = true;
    notifyListeners();
  }

  /// "Goals and plan" on the Me tab: run the 3 steps again.
  void restartOnboarding() {
    _onboardingDone = false;
    notifyListeners();
  }

  // ── Nutrition ─────────────────────────────────────────────────
  void addFood(FoodEntry f) {
    _foods.add(f);
    notifyListeners();
  }

  int get eatenKcal => _foods.fold(0, (a, f) => a + f.kcal);
  double get proteinG => _foods.fold(0.0, (a, f) => a + f.protein);
  double get carbsG => _foods.fold(0.0, (a, f) => a + f.carbs);
  double get fatG => _foods.fold(0.0, (a, f) => a + f.fat);

  /// ~35 ml per kg of body weight, rounded to a quarter litre.
  double get waterGoalLiters {
    final w = _profile?.weightKg ?? 70;
    return (w * 0.035 * 4).round() / 4;
  }

  // ── Workouts ──────────────────────────────────────────────────
  int get nextWorkoutIndex {
    final days = _plan?.days.length ?? 0;
    return days == 0 ? 0 : _completedWorkouts % days;
  }

  PlanDay? get todayWorkout {
    final p = _plan;
    if (p == null || p.days.isEmpty) return null;
    return p.days[nextWorkoutIndex];
  }

  void completeWorkout() {
    _completedWorkouts++;
    notifyListeners();
  }

  // ── Labels ────────────────────────────────────────────────────
  static String goalLabel(Goal g) => switch (g) {
        Goal.buildMuscle => 'Build muscle',
        Goal.loseFat => 'Lose fat',
        Goal.getStronger => 'Get stronger',
        Goal.stayActive => 'Stay active',
      };

  static String experienceLabel(Experience e) => switch (e) {
        Experience.beginner => 'Beginner',
        Experience.intermediate => 'Intermediate',
        Experience.advanced => 'Advanced',
      };
}
