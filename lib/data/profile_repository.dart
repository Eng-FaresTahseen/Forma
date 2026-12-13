import '../core/network/api_client.dart';
import '../core/network/api_config.dart';
import '../core/utils/json_utils.dart';
import '../models/profile_models.dart';

/// /api/profile/*
///   GET  me          -> UserProfile
///   POST onboarding  OnboardingRequest -> {profile, nutritionGoal, workoutPlan}
///   PUT  target-weight {targetWeightKg|null} -> UserProfile
class ProfileRepository {
  ProfileRepository(this._api);
  final ApiClient _api;

  Future<UserProfile> me() async => UserProfile.fromJson(
    asObject(await _api.get(ApiConfig.url('profile', 'me'))),
  );

  Future<OnboardingResult> completeOnboarding(OnboardingRequest r) async =>
      OnboardingResult.fromJson(
        asObject(
          await _api.post(
            ApiConfig.url('profile', 'onboarding'),
            body: r.toJson(),
          ),
        ),
      );

  /// Sets (or, with null, clears) the weight the user is working towards.
  Future<UserProfile> setTargetWeight(double? kg) async => UserProfile.fromJson(
    asObject(
      await _api.put(
        ApiConfig.url('profile', 'target-weight'),
        body: {'targetWeightKg': kg},
      ),
    ),
  );
}
