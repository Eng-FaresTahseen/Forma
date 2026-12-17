import '../core/l10n/app_locale.dart';
import 'package:flutter/material.dart';

import '../core/sync/sync_engine.dart';
import '../core/sync/sync_status.dart';
import '../core/theme/app_colors.dart';
import '../core/widgets/forma_ui.dart';

/// More > All changes saved: what is waiting to be sent, when the last sync
/// happened, why a sync failed, and a "Sync now" button.
///
/// The screen only reads the [SyncEngine]; [onSyncNow] does the work and
/// returns a short message to show (it never throws).
class SyncScreen extends StatefulWidget {
  final SyncEngine sync;
  final Future<String> Function() onSyncNow;
  final VoidCallback? onBack;

  const SyncScreen({
    super.key,
    required this.sync,
    required this.onSyncNow,
    this.onBack,
  });

  @override
  State<SyncScreen> createState() => _SyncScreenState();
}

class _SyncScreenState extends State<SyncScreen> {
  bool _running = false;
  String? _result;

  Future<void> _syncNow() async {
    setState(() {
      _running = true;
      _result = null;
    });
    final msg = await widget.onSyncNow();
    if (!mounted) return;
    setState(() {
      _running = false;
      _result = msg;
    });
  }

  @override
  Widget build(BuildContext context) {
    return FormaScaffold(
      body: ListenableBuilder(
        listenable: widget.sync,
        builder: (context, _) {
          final s = widget.sync;
          final status = SyncStatusText.of(s);
          final busy = _running || s.isSyncing;
          final icon = busy
              ? Icons.sync_rounded
              : status.needsAttention
              ? Icons.cloud_off_rounded
              : Icons.check_circle_rounded;
          final color = status.needsAttention
              ? AppColors.danger
              : AppColors.primary;

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [
              Row(
                children: [
                  FormaSquareIconButton(
                    icon: Icons.arrow_back_ios_new_rounded,
                    onTap: widget.onBack ?? () => Navigator.maybePop(context),
                  ),
                  Expanded(
                    child: Center(
                      child: Text(
                        'Sync'.tr,
                        style: formaText(
                          20,
                          FontWeight.w800,
                          AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
              const SizedBox(height: 20),
              FormaPanel(
                highlighted: !status.needsAttention,
                child: Row(
                  children: [
                    Icon(icon, color: color, size: 34),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            busy ? 'Syncing...'.tr : status.title,
                            style: formaText(
                              18,
                              FontWeight.w800,
                              AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            status.detail,
                            style: formaText(
                              14,
                              FontWeight.w400,
                              AppColors.textMuted,
                              h: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: FormaStatTile(
                      label: 'WAITING',
                      value: '${s.pending}',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FormaStatTile(
                      label: 'LAST SYNC',
                      value: _lastSync(s.lastSyncAt),
                    ),
                  ),
                ],
              ),
              if (s.lastError != null) ...[
                const SizedBox(height: 14),
                FormaErrorBanner(s.lastError!),
              ],
              if (_result != null) ...[
                const SizedBox(height: 14),
                FormaPanel(
                  child: Text(
                    _result!,
                    style: formaText(
                      14,
                      FontWeight.w600,
                      AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 18),
              FormaPrimaryButton(
                label: 'Sync now',
                loading: busy,
                onTap: busy ? null : _syncNow,
              ),
              const SizedBox(height: 14),
              Text(
                'Forma saves everything on this phone first, so workouts, '
                'meals, water and plan edits work offline. Changes are sent '
                'to your account automatically, and every 20 seconds while '
                'something is waiting. Do not log out while changes are '
                'waiting: they would be lost.'.tr,
                style: formaText(
                  13,
                  FontWeight.w400,
                  AppColors.textMuted,
                  h: 1.35,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  /// "Not yet" until the first sync of this session, else "just now", "5 min ago".
  String _lastSync(DateTime? at) {
    if (at == null) return 'Not yet'.tr;
    final d = DateTime.now().difference(at);
    if (d.inSeconds < 60) return 'Just now'.tr;
    if (d.inMinutes < 60) return l10n('${d.inMinutes} min ago', 'منذ ${d.inMinutes} دقيقة');
    if (d.inHours < 24) return l10n('${d.inHours} h ago', 'منذ ${d.inHours} ساعة');
    return l10n('${d.inDays} d ago', 'منذ ${d.inDays} يوم');
  }
}
