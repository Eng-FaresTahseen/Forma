import 'sync_engine.dart';

/// Human-readable state of the sync queue, shown in More and Home.
class SyncStatusText {
  const SyncStatusText(this.title, this.detail, {required this.needsAttention});

  /// Short, e.g. "Syncing..." or "3 changes waiting".
  final String title;
  final String detail;

  /// True when changes are waiting and not being sent right now.
  final bool needsAttention;

  static SyncStatusText of(SyncEngine s, {DateTime? now}) {
    final n = s.pending;
    if (s.isSyncing && n > 0) {
      return SyncStatusText(
        'Syncing...',
        '$n change${n == 1 ? '' : 's'} being sent',
        needsAttention: false,
      );
    }
    if (n > 0) {
      return SyncStatusText(
        '$n change${n == 1 ? '' : 's'} waiting',
        s.lastError == null
            ? 'Saved on this phone. They are sent when you are online.'
            : 'Saved on this phone. Will retry: ${s.lastError}',
        needsAttention: true,
      );
    }
    final at = s.lastSyncAt;
    return SyncStatusText(
      'All changes saved',
      at == null
          ? 'Nothing to send.'
          : 'Last synced ${_ago(at, now ?? DateTime.now())}.',
      needsAttention: false,
    );
  }

  static String _ago(DateTime at, DateTime now) {
    final d = now.difference(at);
    if (d.inSeconds < 60) return 'just now';
    if (d.inMinutes < 60) return '${d.inMinutes} min ago';
    if (d.inHours < 24) return '${d.inHours} h ago';
    return '${d.inDays} d ago';
  }
}
