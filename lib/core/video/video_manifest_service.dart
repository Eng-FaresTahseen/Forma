import 'dart:convert';

import 'package:flutter/services.dart';

import '../../models/exercise_video.dart';

/// Parses the manifest JSON. Entries that are broken (no https url) are
/// skipped instead of failing the whole file.
Map<String, ExerciseVideo> parseVideoManifest(String raw) {
  final decoded = jsonDecode(raw);
  if (decoded is! Map) return const {};
  final videos = decoded['videos'];
  if (videos is! Map) return const {};
  final out = <String, ExerciseVideo>{};
  for (final entry in videos.entries) {
    final value = entry.value;
    if (value is! Map) continue;
    final video = ExerciseVideo.fromJson(
      entry.key.toString(),
      Map<String, dynamic>.from(value),
    );
    if (video.url.startsWith('https://')) out[video.id] = video;
  }
  return out;
}

/// The single place that knows where videos live. The manifest ships inside
/// the app (pinned to a commit), so looking a video up never needs the
/// network. To move to a CDN later, only the manifest changes.
class VideoManifestService {
  VideoManifestService({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  static final VideoManifestService instance = VideoManifestService();
  static const assetPath = 'assets/data/exercise_videos.json';

  final AssetBundle _bundle;
  Map<String, ExerciseVideo> _videos = const {};
  Future<void>? _loading;

  Future<void> _load() async {
    try {
      _videos = parseVideoManifest(await _bundle.loadString(assetPath));
    } catch (_) {
      _videos = const {}; // no manifest = no videos, workouts still work
    }
  }

  /// The video for an exercise id, or null when it has none. Never throws.
  Future<ExerciseVideo?> videoFor(String exerciseId) async {
    await (_loading ??= _load());
    return _videos[exerciseId];
  }
}
