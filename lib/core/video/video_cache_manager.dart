import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../models/exercise_video.dart';

typedef VideoDownloader =
    Future<void> Function(
      String url,
      String savePath,
      void Function(int received, int total)? onProgress,
    );
typedef VideoDirectoryProvider = Future<Directory> Function();

/// Cache on first play: finds, downloads, validates and stores exercise
/// videos in persistent app storage.
///
/// Every public method is safe to call at any time and never throws; a video
/// that cannot be had simply comes back as null so the workout carries on.
class VideoCacheManager {
  VideoCacheManager({
    VideoDownloader? downloader,
    VideoDirectoryProvider? directoryProvider,
    this.maxAttempts = 2,
    this.retryDelay = const Duration(seconds: 1),
  }) : _downloader = downloader ?? _dioDownload,
       _directoryProvider = directoryProvider ?? _defaultDirectory;

  static final VideoCacheManager instance = VideoCacheManager();

  final VideoDownloader _downloader;
  final VideoDirectoryProvider _directoryProvider;
  final int maxAttempts;
  final Duration retryDelay;

  final Map<String, Future<File?>> _inflight = {};
  final Map<String, ValueNotifier<double>> _progress = {};

  static final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 30),
    ),
  );

  static Future<void> _dioDownload(
    String url,
    String savePath,
    void Function(int received, int total)? onProgress,
  ) async {
    await _dio.download(url, savePath, onReceiveProgress: onProgress);
  }

  static Future<Directory> _defaultDirectory() async {
    // Application SUPPORT dir: persistent, unlike the temporary cache dir
    // that the OS may wipe.
    final base = await getApplicationSupportDirectory();
    return Directory(p.join(base.path, 'exercise_videos'));
  }

  Future<Directory> _dir() async {
    final dir = await _directoryProvider();
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  Future<File> _fileFor(ExerciseVideo v) async =>
      File(p.join((await _dir()).path, v.fileName));

  /// Download progress (0..1) for an exercise, for progress indicators.
  ValueNotifier<double> progressOf(String exerciseId) =>
      _progress.putIfAbsent(exerciseId, () => ValueNotifier<double>(0));

  // ── Find ────────────────────────────────────────────────────────────

  /// The cached file, or null. A file with the wrong size is treated as
  /// damaged: it is deleted and reported as not cached.
  Future<File?> getCached(ExerciseVideo v) async {
    try {
      final file = await _fileFor(v);
      if (!await file.exists()) return null;
      if (v.size > 0 && await file.length() != v.size) {
        await _safeDelete(file);
        return null;
      }
      return file;
    } catch (_) {
      return null;
    }
  }

  // ── Download ────────────────────────────────────────────────────────

  /// The cached file, downloading it first when missing. Concurrent calls for
  /// the same exercise share one download. Returns null when the video cannot
  /// be had (offline, server error, corrupt file).
  Future<File?> getOrDownload(ExerciseVideo v) {
    return _inflight.putIfAbsent(
      v.id,
      () => _fetch(v).whenComplete(() {
        // Block body on purpose: an arrow would return the removed future,
        // and whenComplete would then wait on itself forever.
        _inflight.remove(v.id);
      }),
    );
  }

  Future<File?> _fetch(ExerciseVideo v) async {
    final cached = await getCached(v);
    if (cached != null) return cached;

    final progress = progressOf(v.id)..value = 0;
    try {
      final target = await _fileFor(v);
      final part = File('${target.path}.part');

      for (var attempt = 1; attempt <= maxAttempts; attempt++) {
        try {
          await _safeDelete(part);
          await _downloader(v.url, part.path, (received, total) {
            final all = total > 0 ? total : v.size;
            if (all > 0) progress.value = (received / all).clamp(0.0, 1.0);
          });
          if (!await _isValid(part, v)) {
            throw const FileSystemException('Downloaded video is invalid');
          }
          await _removeOtherVersions(v, keep: target);
          await _safeDelete(target);
          await part.rename(target.path); // only now does it count as cached
          progress.value = 1;
          return target;
        } catch (e) {
          debugPrint('[videoCache] ${v.id} attempt $attempt/$maxAttempts failed: $e (${v.url})');
          await _safeDelete(part); // never leave a half file behind
          if (attempt < maxAttempts) await Future<void>.delayed(retryDelay);
        }
      }
    } catch (e) {
      debugPrint('[videoCache] ${v.id} storage problem: $e');
      // storage problem: fall through to "unavailable"
    }
    progress.value = 0;
    return null;
  }

  Future<bool> _isValid(File file, ExerciseVideo v) async {
    if (!await file.exists()) return false;
    final length = await file.length();
    if (length == 0) {
      debugPrint('[videoCache] ${v.id}: downloaded file is empty');
      return false;
    }
    if (v.size > 0 && length != v.size) {
      debugPrint('[videoCache] ${v.id}: size mismatch, got $length bytes, manifest says ${v.size}');
      return false;
    }
    if (v.sha256.isNotEmpty) {
      final digest = await sha256.bind(file.openRead()).first;
      if (digest.toString() != v.sha256) {
        debugPrint('[videoCache] ${v.id}: sha256 mismatch, got $digest, manifest says ${v.sha256}');
        return false;
      }
    }
    return true;
  }

  /// Replaces outdated copies when the manifest bumps a video's version.
  Future<void> _removeOtherVersions(ExerciseVideo v, {required File keep}) async {
    final pattern = RegExp('^${RegExp.escape(v.id)}_v\\d+\\.');
    final dir = await _dir();
    await for (final e in dir.list()) {
      final name = p.basename(e.path);
      // Never touch '<file>.part': that is the download we just verified and
      // are about to rename.
      if (e is File &&
          e.path != keep.path &&
          !name.endsWith('.part') &&
          pattern.hasMatch(name)) {
        await _safeDelete(e);
      }
    }
  }

  // ── Cache management ────────────────────────────────────────────────

  static final _cachedName = RegExp(r'^(.+)_v\d+\.[a-z0-9]+$');

  /// Exercise ids that currently have a complete cached video.
  Future<Set<String>> cachedIds() async {
    final ids = <String>{};
    try {
      await for (final e in (await _dir()).list()) {
        if (e is! File) continue;
        final m = _cachedName.firstMatch(p.basename(e.path));
        if (m != null) ids.add(m.group(1)!);
      }
    } catch (_) {}
    return ids;
  }

  /// Total bytes used by cached videos.
  Future<int> totalBytes() async {
    var total = 0;
    try {
      await for (final e in (await _dir()).list()) {
        if (e is File) total += await e.length();
      }
    } catch (_) {}
    return total;
  }

  /// Deletes one exercise's video. Workout data is untouched.
  Future<void> delete(String exerciseId) async {
    try {
      final pattern = RegExp('^${RegExp.escape(exerciseId)}_v\\d+\\.');
      await for (final e in (await _dir()).list()) {
        if (e is File && pattern.hasMatch(p.basename(e.path))) {
          await _safeDelete(e);
        }
      }
    } catch (_) {}
  }

  /// Deletes every cached video.
  Future<void> clearAll() async {
    try {
      await for (final e in (await _dir()).list()) {
        if (e is File) await _safeDelete(e);
      }
    } catch (_) {}
  }

  Future<void> _safeDelete(File f) async {
    try {
      if (await f.exists()) await f.delete();
    } catch (_) {}
  }
}
