/// One entry of the exercise video manifest (assets/exercise_videos.json).
///
/// The manifest is keyed by the exercise id (`ExerciseDef.id`), so nothing in
/// the UI ever builds a repository URL by hand.
class ExerciseVideo {
  const ExerciseVideo({
    required this.id,
    required this.url,
    this.format = 'mp4',
    this.size = 0,
    this.sha256 = '',
    this.version = 1,
  });

  final String id;
  final String url;
  final String format;

  /// Expected size in bytes (0 = unknown, skip the size check).
  final int size;

  /// Expected lowercase hex SHA-256 ('' = unknown, skip the hash check).
  final String sha256;

  /// Bump it in the manifest to replace an outdated cached video.
  final int version;

  /// File name used inside the cache directory.
  String get fileName => '${id}_v$version.$format';

  factory ExerciseVideo.fromJson(String id, Map<String, dynamic> j) {
    return ExerciseVideo(
      id: id,
      url: (j['url'] ?? '').toString(),
      format: (j['format'] ?? 'mp4').toString(),
      size: j['size'] is num ? (j['size'] as num).toInt() : 0,
      sha256: (j['sha256'] ?? '').toString().toLowerCase(),
      version: j['version'] is num ? (j['version'] as num).toInt() : 1,
    );
  }
}
