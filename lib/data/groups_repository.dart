import '../core/network/api_client.dart';
import '../core/network/api_config.dart';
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
        for (final j in asObjects(await _api.get(ApiConfig.url('groups', 'mine'))))
          Crew.fromJson(j)
      ];

  Future<Crew> create(String name) async => Crew.fromJson(asObject(
      await _api.post(ApiConfig.url('groups'), body: {'name': name.trim()})));

  Future<Crew> join(String code) async => Crew.fromJson(asObject(await _api.post(
      ApiConfig.url('groups', 'join'),
      body: {'joinCode': code.trim().toUpperCase()})));

  Future<void> leave(String id) =>
      _api.post(ApiConfig.url('groups', '$id/leave'));

  Future<Leaderboard> leaderboard(String id, String range) async =>
      Leaderboard.fromJson(
          asObject(await _api.get(ApiConfig.url('groups', '$id/leaderboard'),
              query: {'range': range})),
          range);
}
