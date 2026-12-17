import '../l10n/app_locale.dart';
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
        'Syncing...'.tr,
        l10n('$n change${n == 1 ? '' : 's'} being sent', 'جارٍ إرسال $n من التغييرات'),
        needsAttention: false,
      );
    }
    if (n > 0) {
      return SyncStatusText(
        l10n('$n change${n == 1 ? '' : 's'} waiting', '$n من التغييرات بانتظار الإرسال'),
        s.lastError == null
            ? 'Saved on this phone. They are sent when you are online.'.tr
            : l10n('Saved on this phone. Will retry: ${s.lastError}', 'محفوظ على هذا الهاتف. ستُعاد المحاولة: ${s.lastError}'),
        needsAttention: true,
      );
    }
    final at = s.lastSyncAt;
    return SyncStatusText(
      'All changes saved'.tr,
      at == null
          ? 'Nothing to send.'.tr
          : l10n('Last synced ${_ago(at, now ?? DateTime.now())}.', 'آخر مزامنة ${_ago(at, now ?? DateTime.now())}.'),
      needsAttention: false,
    );
  }

  static String _ago(DateTime at, DateTime now) {
    final d = now.difference(at);
    if (d.inSeconds < 60) return 'just now'.tr;
    if (d.inMinutes < 60) return l10n('${d.inMinutes} min ago', 'منذ ${d.inMinutes} دقيقة');
    if (d.inHours < 24) return l10n('${d.inHours} h ago', 'منذ ${d.inHours} ساعة');
    return l10n('${d.inDays} d ago', 'منذ ${d.inDays} يوم');
  }
}
