import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../l10n/app_locale.dart';
import '../theme/app_colors.dart';
import '../video/video_cache_manager.dart';
import '../video/video_manifest_service.dart';
import 'forma_ui.dart';

enum _Phase { loading, ready, unavailable, failed }

/// Looping, muted demo video for one exercise (cache on first play).
///
/// It loads on its own and never blocks the screen around it: while the video
/// is loading, missing, or the device is offline, it shows a quiet
/// placeholder and everything else (sets, reps, weights) keeps working.
class ExerciseVideoPlayer extends StatefulWidget {
  const ExerciseVideoPlayer({
    super.key,
    required this.exerciseId,
    this.height = 230,
    this.cache,
    this.manifest,
  });

  final String exerciseId;
  final double height;
  final VideoCacheManager? cache;
  final VideoManifestService? manifest;

  @override
  State<ExerciseVideoPlayer> createState() => _ExerciseVideoPlayerState();
}

class _ExerciseVideoPlayerState extends State<ExerciseVideoPlayer> {
  VideoPlayerController? _controller;
  ValueNotifier<double>? _progress;
  _Phase _phase = _Phase.loading;
  int _generation = 0; // lets a stale load notice it was replaced

  VideoCacheManager get _cache => widget.cache ?? VideoCacheManager.instance;
  VideoManifestService get _manifest =>
      widget.manifest ?? VideoManifestService.instance;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(ExerciseVideoPlayer old) {
    super.didUpdateWidget(old);
    if (old.exerciseId != widget.exerciseId) {
      _phase = _Phase.loading;
      _progress = null;
      _releaseController();
      _load();
    }
  }

  @override
  void dispose() {
    _generation++;
    _releaseController();
    super.dispose();
  }

  void _releaseController() {
    final c = _controller;
    _controller = null;
    c?.dispose();
  }

  bool _alive(int gen) => mounted && gen == _generation;

  void _finish(int gen, _Phase phase) {
    if (_alive(gen)) setState(() => _phase = phase);
  }

  Future<void> _load() async {
    final gen = ++_generation;
    try {
      final video = await _manifest.videoFor(widget.exerciseId);
      if (!_alive(gen)) return;
      if (video == null) return _finish(gen, _Phase.unavailable);

      var file = await _cache.getCached(video);
      if (!_alive(gen)) return;
      if (file == null) {
        setState(() => _progress = _cache.progressOf(video.id));
        file = await _cache.getOrDownload(video); // offline => null
        if (!_alive(gen)) return;
      }
      if (file == null) return _finish(gen, _Phase.failed);

      final controller = VideoPlayerController.file(file);
      try {
        await controller.initialize();
      } catch (e) {
        debugPrint('[videoPlayer] ${video.id} cannot be played: $e');
        await controller.dispose();
        await _cache.delete(video.id); // unplayable file: fetch fresh next time
        return _finish(gen, _Phase.failed);
      }
      if (!_alive(gen)) {
        await controller.dispose();
        return;
      }
      await controller.setLooping(true);
      await controller.setVolume(0);
      await controller.play();
      if (!_alive(gen)) {
        await controller.dispose();
        return;
      }
      setState(() {
        _controller = controller;
        _phase = _Phase.ready;
      });
    } catch (e) {
      debugPrint('[videoPlayer] load failed: $e');
      _finish(gen, _Phase.failed);
    }
  }

  void _retry() {
    setState(() => _phase = _Phase.loading);
    _load();
  }

  void _togglePlay() {
    final c = _controller;
    if (c == null) return;
    setState(() => c.value.isPlaying ? c.pause() : c.play());
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Container(
        // Ready: height follows the video's own aspect ratio (no bars).
        // Loading / unavailable: fixed height so the layout doesn't jump much.
        height: _phase == _Phase.ready ? null : widget.height,
        width: double.infinity,
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: Border.all(color: AppColors.border),
          borderRadius: BorderRadius.circular(20),
        ),
        child: switch (_phase) {
          _Phase.ready => _player(),
          _Phase.loading => _loading(),
          _Phase.unavailable => _placeholder(),
          _Phase.failed => _placeholder(canRetry: true),
        },
      ),
    );
  }

  Widget _player() {
    final c = _controller!;
    return GestureDetector(
      onTap: _togglePlay,
      behavior: HitTestBehavior.opaque,
      child: Stack(
        alignment: Alignment.center,
        children: [
          AspectRatio(
            aspectRatio: c.value.aspectRatio == 0 ? 16 / 9 : c.value.aspectRatio,
            child: VideoPlayer(c),
          ),
          if (!c.value.isPlaying)
            const DecoratedBox(
              decoration: BoxDecoration(
                color: Color(0x80000000),
                shape: BoxShape.circle,
              ),
              child: Padding(
                padding: EdgeInsets.all(14),
                child: Icon(
                  Icons.play_arrow_rounded,
                  size: 36,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _loading() {
    final progress = _progress;
    return Center(
      child: progress == null
          ? const _Spinner()
          : ValueListenableBuilder<double>(
              valueListenable: progress,
              builder: (_, value, _) => _Spinner(value: value > 0 ? value : null),
            ),
    );
  }

  Widget _placeholder({bool canRetry = false}) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.fitness_center_rounded,
            size: 44,
            color: AppColors.textMuted,
          ),
          if (canRetry) ...[
            const SizedBox(height: 8),
            Text(
              l10n('Video not available right now', 'الفيديو غير متاح حالياً'),
              style: formaText(13, FontWeight.w500, AppColors.textMuted),
            ),
            TextButton(
              onPressed: _retry,
              child: Text(
                l10n('Retry', 'إعادة المحاولة'),
                style: formaText(14, FontWeight.w700, AppColors.primary),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Spinner extends StatelessWidget {
  const _Spinner({this.value});
  final double? value;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 32,
    height: 32,
    child: CircularProgressIndicator(
      value: value,
      strokeWidth: 3,
      color: AppColors.primary,
      backgroundColor: AppColors.track,
    ),
  );
}
