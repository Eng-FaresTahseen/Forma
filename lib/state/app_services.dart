import '../core/network/api_client.dart';
import '../core/network/token_storage.dart';
import '../core/storage/app_database.dart';
import '../data/session_cache.dart';
import '../data/ai_key_repository.dart';
import '../data/auth_repository.dart';
import '../data/coach_repository.dart';
import '../data/feature_repositories.dart';
import '../data/groups_repository.dart';
import '../data/nutrition_repository.dart';
import '../data/profile_repository.dart';
import '../data/subscription_repository.dart';
import '../data/progress_repository.dart';
import '../data/workout_repository.dart';
import 'session_controller.dart';

/// Builds every long-lived object once, at app start (simple manual DI).
class AppServices {
  AppServices._(this.tokens, this.api, this.database)
      : auth = AuthRepository(api, tokens),
        profile = ProfileRepository(api),
        workout = WorkoutRepository(api),
        nutrition = NutritionRepository(api),
        progress = ProgressRepository(api),
        coach = CoachRepository(api),
        aiKey = AiKeyRepository(api),
        subscription = SubscriptionRepository(api),
        groups = GroupsRepository(api),
        features = FeatureRepositories.create() {
    session = SessionController(
        auth, profile, SessionCache(database), database, () => tokens.hasSession);
    api.onSessionExpired = session.expire;
  }

  factory AppServices.create() {
    final tokens = TokenStorage();
    return AppServices._(tokens, ApiClient(tokens: tokens), AppDatabase());
  }

  final TokenStorage tokens;
  final ApiClient api;
  final AppDatabase database;
  final AuthRepository auth;
  final ProfileRepository profile;
  final WorkoutRepository workout;
  final NutritionRepository nutrition;
  final ProgressRepository progress;
  final CoachRepository coach;
  final AiKeyRepository aiKey;
  final SubscriptionRepository subscription;
  final GroupsRepository groups;

  /// Support, admin, upgrade requests, app updates: features whose server
  /// endpoints are not published yet (mock in debug, "unavailable" in release).
  final FeatureRepositories features;
  late final SessionController session;
}
