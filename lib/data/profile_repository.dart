import '../core/network/api_client.dart';
import '../core/network/api_config.dart';
import '../core/utils/json_utils.dart';
import '../models/profile_models.dart';

/// /api/profile/*
///   GET  me          -> UserProfile
///   POST onboarding  OnboardingRequest -> {profile, nutritionGoal, workoutPlan}
class ProfileRepository {
  ProfileRepository(this._api);
  final ApiClient _api;

  Future<UserProfile> me() async => UserProfile.fromJson(
      asObject(await _api.get(ApiConfig.url('profile', 'me'))));

  Future<OnboardingResult> completeOnboarding(OnboardingRequest r) async =>
      OnboardingResult.fromJson(asObject(await _api.post(
          ApiConfig.url('profile', 'onboarding'),
          body: r.toJson())));
}
