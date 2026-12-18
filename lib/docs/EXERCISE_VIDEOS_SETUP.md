# Exercise videos (cache on first play)

## 1. pubspec.yaml

```yaml
dependencies:
  video_player: ^2.9.2
  path_provider: ^2.1.5
  crypto: ^3.0.6
  # dio and path are already there

flutter:
  assets:
    - assets/data/exercise_videos.json
```

Put the manifest at `assets/data/exercise_videos.json` (next to `lib/`).
Then `flutter pub get`.

## 2. Test import
`test/exercise_videos_test.dart` imports `package:forma/...`. If your package
`name:` in pubspec.yaml is different, change that prefix.

## 3. How it works
- `VideoManifestService` reads the bundled manifest (pinned to a git commit,
  so it needs no network) and maps `ExerciseDef.id` -> video.
- `VideoCacheManager` serves the cached file, or downloads to `<name>.part`,
  verifies size + SHA-256, then renames it. Failures return `null`.
- `ExerciseVideoPlayer` is used in `workout_screen.dart`; offline or missing
  video = quiet placeholder, logging is never affected.
- Cache control (Phase 6): `cachedIds()`, `totalBytes()`, `delete(id)`,
  `clearAll()`. To replace a video, change its file in the repo, update the
  manifest (new commit hash in the URL, new `size`/`sha256`) and bump
  `version`; the old copy is removed after the new one is verified.
- Videos are stored under the app support directory (persistent).

## 4. Notes
- The manifest has 2 videos the app has no exercise for yet: `cable_fly`,
  `plank`. They are ignored until you add those exercises.
- Plain https: no Android/iOS permission changes needed (INTERNET exists).
