import '../core/utils/json_utils.dart';

/// A "crew": a small private group of friends.
///
/// Joining uses a secret [joinCode] the owner shares - NOT the owner's
/// publicId. (publicId is shown to friends, so anyone could guess it.)
class Crew {
  final String id;
  final String name;
  final String joinCode;
  final int memberCount;
  final bool isOwner;
  const Crew({
    required this.id,
    required this.name,
    required this.joinCode,
    required this.memberCount,
    required this.isOwner,
  });

  factory Crew.fromJson(Map<String, dynamic> j) => Crew(
        id: asString(j['id']),
        name: asString(j['name'], 'My crew'),
        joinCode: asString(j['joinCode']),
        memberCount: asInt(j['memberCount']),
        isOwner: asBool(j['isOwner']),
      );
}

class LeaderboardEntry {
  final int rank;
  final String userId;
  final String name;
  final int points;
  final bool isYou;
  const LeaderboardEntry({
    required this.rank,
    required this.userId,
    required this.name,
    required this.points,
    required this.isYou,
  });

  factory LeaderboardEntry.fromJson(Map<String, dynamic> j) => LeaderboardEntry(
        rank: asInt(j['rank']),
        userId: asString(j['userId']),
        name: asString(j['name']),
        points: asInt(j['points']),
        isYou: asBool(j['isYou']),
      );
}

class Challenge {
  final String title;
  final int done;
  final int goal;
  const Challenge(this.title, this.done, this.goal);

  factory Challenge.fromJson(Map<String, dynamic> j) =>
      Challenge(asString(j['title']), asInt(j['done']), asInt(j['goal']));
}

/// GET /api/groups/{id}/leaderboard?range=week
class Leaderboard {
  final String range;
  final List<LeaderboardEntry> entries; // sorted by rank
  final Challenge? challenge;
  const Leaderboard(this.range, this.entries, this.challenge);

  factory Leaderboard.fromJson(Map<String, dynamic> j, String range) {
    final c = j['challenge'];
    return Leaderboard(
      range,
      [for (final e in asObjects(j['entries'])) LeaderboardEntry.fromJson(e)]
        ..sort((a, b) => a.rank.compareTo(b.rank)),
      c is Map ? Challenge.fromJson(asObject(c)) : null,
    );
  }
}
