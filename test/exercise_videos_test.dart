import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forma/core/video/video_cache_manager.dart';
import 'package:forma/core/video/video_manifest_service.dart';
import 'package:forma/models/exercise_video.dart';
import 'package:forma/models/workout_models.dart';

void main() {
  late Directory tmp;
  final bytes = List<int>.generate(1000, (i) => i % 251);
  final video = ExerciseVideo(
    id: 'squat',
    url: 'https://example.com/squat.mp4',
    size: bytes.length,
    sha256: sha256.convert(bytes).toString(),
  );

  setUp(() => tmp = Directory.systemTemp.createTempSync('forma_vid'));
  tearDown(() => tmp.deleteSync(recursive: true));

  VideoCacheManager make(VideoDownloader d) => VideoCacheManager(
    downloader: d,
    directoryProvider: () async => tmp,
    retryDelay: Duration.zero,
  );

  test('manifest covers every exercise in the library', () {
    final map = parseVideoManifest(
      File('assets/data/exercise_videos.json').readAsStringSync(),
    );
    final missing = [
      for (final e in ExerciseLibrary.all)
        if (!map.containsKey(e.id)) e.id,
    ];
    expect(missing, isEmpty);
  });

  test('first play downloads, second play uses the local file', () async {
    var calls = 0;
    final cache = make((url, path, _) async {
      calls++;
      File(path).writeAsBytesSync(bytes);
    });
    expect(await cache.getCached(video), isNull);
    expect(await cache.getOrDownload(video), isNotNull);
    expect(await cache.getOrDownload(video), isNotNull);
    expect(calls, 1);
    expect(await cache.cachedIds(), {'squat'});
  });

  test('offline: returns null and leaves no files behind', () async {
    final cache = make((_, _, _) async => throw const SocketException('off'));
    expect(await cache.getOrDownload(video), isNull);
    expect(tmp.listSync(), isEmpty);
  });

  test('truncated download is never treated as cached', () async {
    final cache = make((url, path, _) async {
      File(path).writeAsBytesSync(bytes.sublist(0, 10));
    });
    expect(await cache.getOrDownload(video), isNull);
    expect(await cache.getCached(video), isNull);
    expect(tmp.listSync(), isEmpty);
  });

  test('simultaneous requests share one download', () async {
    var calls = 0;
    final cache = make((url, path, _) async {
      calls++;
      await Future<void>.delayed(const Duration(milliseconds: 20));
      File(path).writeAsBytesSync(bytes);
    });
    await Future.wait([
      cache.getOrDownload(video),
      cache.getOrDownload(video),
      cache.getOrDownload(video),
    ]);
    expect(calls, 1);
  });

  test('delete, size and clear', () async {
    final cache = make((url, path, _) async => File(path).writeAsBytesSync(bytes));
    await cache.getOrDownload(video);
    expect(await cache.totalBytes(), bytes.length);
    await cache.delete('squat');
    expect(await cache.cachedIds(), isEmpty);
    await cache.getOrDownload(video);
    await cache.clearAll();
    expect(await cache.totalBytes(), 0);
  });
}
