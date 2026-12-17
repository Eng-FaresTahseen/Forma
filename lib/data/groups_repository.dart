import '../core/l10n/app_locale.dart';
import '../core/network/api_client.dart';
import '../core/network/api_config.dart';
import '../core/network/api_exception.dart';
import '../core/utils/json_utils.dart';
import '../models/group_models.dart';

/// /api/groups/*
///   GET  mine                          -> [Crew]
///   POST (create) {name}               -> Crew            (POST /api/groups)
///   POST join {joinCode}               -> Crew
///   POST {id}/leave                    -> 204
///   GET  {id}/leaderboard?range=week   -> {entries[], challenge?}
class GroupsRepository {
  GroupsRepository(this._api);
  final ApiClient _api;

  Future<List<Crew>> mine() async => [
    for (final j in asObjects(
      await _api.get(ApiConfig.url('groups', 'mine')).onlineOnly('Gym Crew'.tr),
    ))
      Crew.fromJson(j),
  ];

  Future<Crew> create(String name) async => Crew.fromJson(
    asObject(
      await _api
          .post(ApiConfig.url('groups'), body: {'name': name.trim()})
          .onlineOnly('Gym Crew'.tr),
    ),
  );

  Future<Crew> join(String code) async => Crew.fromJson(
    asObject(
      await _api
          .post(
            ApiConfig.url('groups', 'join'),
            body: {'joinCode': code.trim().toUpperCase()},
          )
          .onlineOnly('Gym Crew'.tr),
    ),
  );

  Future<void> leave(String id) =>
      _api.post(ApiConfig.url('groups', '$id/leave')).onlineOnly('Gym Crew'.tr);

  Future<Leaderboard> leaderboard(String id, String range) async =>
      Leaderboard.fromJson(
        asObject(
          await _api
              .get(
                ApiConfig.url('groups', '$id/leaderboard'),
                query: {'range': range},
              )
              .onlineOnly('Gym Crew'.tr),
        ),
        range,
      );
}
