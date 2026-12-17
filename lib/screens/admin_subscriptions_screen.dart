import '../core/l10n/app_locale.dart';
import 'package:flutter/material.dart';

import '../core/network/api_exception.dart';
import '../core/config/plan_labels.dart';
import '../core/theme/app_colors.dart';
import '../core/utils/time_format.dart';
import '../core/widgets/forma_states.dart';
import '../core/widgets/forma_ui.dart';
import '../models/admin_models.dart';
import '../state/admin_controller.dart';

/// Administrator: approve, reject and end paid-plan subscriptions.
/// Each button asks the server; a refusal is shown in plain words.
class AdminSubscriptionsScreen extends StatefulWidget {
  final AdminController controller;
  final VoidCallback? onBack;
  const AdminSubscriptionsScreen({
    super.key,
    required this.controller,
    this.onBack,
  });

  @override
  State<AdminSubscriptionsScreen> createState() =>
      _AdminSubscriptionsScreenState();
}

class _AdminSubscriptionsScreenState extends State<AdminSubscriptionsScreen> {
  AdminController get _c => widget.controller;

  static const _filters = <(String, ProRequestStatus?)>[
    ('Pending', ProRequestStatus.pending),
    ('Active', ProRequestStatus.approved),
    ('Rejected', ProRequestStatus.rejected),
    ('Ended', ProRequestStatus.revoked),
    ('All', null),
  ];

  @override
  void initState() {
    super.initState();
    _c.loadRequests(filter: ProRequestStatus.pending);
  }

  void _say(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  }

  Future<void> _run(Future<void> Function() job, String done) async {
    try {
      await job();
      _say(done);
    } catch (e) {
      _say(friendlyError(e, fallback: 'That did not work. Please try again.'.tr));
    }
  }

  Future<void> _approve(ProRequest r) async {
    final months = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => FormaSheet(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n('Approve ${PlanLabels.paid}', 'الموافقة على ${PlanLabels.paid}'),
              style: formaText(22, FontWeight.w800, AppColors.textPrimary),
            ),
            const SizedBox(height: 4),
            Text(
              '${r.userName} · ${r.userEmail}',
              style: formaText(14, FontWeight.w400, AppColors.textMuted),
            ),
            const SizedBox(height: 16),
            for (final m in const [1, 3, 12]) ...[
              FormaSecondaryButton(
                label: m == 1 ? 'For 1 month' : l10n('For $m months', 'لمدة $m ${m <= 10 ? 'أشهر' : 'شهرًا'}'),
                onTap: () => Navigator.of(context).pop(m),
              ),
              const SizedBox(height: 10),
            ],
          ],
        ),
      ),
    );
    if (months == null) return;
    await _run(() => _c.approve(r, months: months), 'Approved.'.tr);
  }

  Future<void> _confirm(
    String title,
    String body,
    String action,
    Future<void> Function() job,
    String done,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text('Cancel'.tr),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(action),
          ),
        ],
      ),
    );
    if (ok == true) await _run(job, done);
  }

  @override
  Widget build(BuildContext context) {
    return FormaScaffold(
      body: ListenableBuilder(
        listenable: _c,
        builder: (context, _) => Column(
          children: [
            FormaSubHeader(title: 'Subscriptions'.tr, onBack: widget.onBack),
            FormaPreviewBanner(visible: _c.isMock),
            SizedBox(
              height: 52,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 4,
                ),
                itemCount: _filters.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, i) => FormaPill(
                  label: _filters[i].$1,
                  dense: true,
                  selected: _c.requestFilter == _filters[i].$2,
                  onTap: () => _c.loadRequests(filter: _filters[i].$2),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: FormaMaxWidth(
                child: FormaLoadStateView<List<ProRequest>>(
                  state: _c.requests,
                  featureName: 'Admin tools'.tr,
                  onRetry: () => _c.loadRequests(keepFilter: true),
                  isEmpty: (l) => l.isEmpty,
                  emptyBuilder: () => FormaEmptyState(
                    icon: Icons.workspace_premium_outlined,
                    title: 'Nothing in this list'.tr,
                    message: 'No requests match this filter.'.tr,
                  ),
                  builder: (context, list) => RefreshIndicator(
                    color: AppColors.primary,
                    backgroundColor: AppColors.surface,
                    onRefresh: () => _c.loadRequests(keepFilter: true),
                    child: ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                      itemCount: list.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, i) {
                        final r = list[i];
                        final busy = _c.isBusy(r.id);
                        return _RequestTile(
                          request: r,
                          busy: busy,
                          onApprove: () => _approve(r),
                          onReject: () => _confirm(
                            'Reject this request?'.tr,
                            l10n('${r.userName} will see that it was not approved.', 'سيرى ${r.userName} أن الطلب لم تتم الموافقة عليه.'),
                            'Reject'.tr,
                            () => _c.reject(r),
                            'Rejected.'.tr,
                          ),
                          onRevoke: () => _confirm(
                            'End this subscription?'.tr,
                            l10n('${r.userName} goes back to the ${PlanLabels.free} plan.', 'يعود ${r.userName} إلى الباقة المجانية.'),
                            'End it'.tr,
                            () => _c.revoke(r),
                            'Subscription ended.'.tr,
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RequestTile extends StatelessWidget {
  final ProRequest request;
  final bool busy;
  final VoidCallback onApprove, onReject, onRevoke;
  const _RequestTile({
    required this.request,
    required this.busy,
    required this.onApprove,
    required this.onReject,
    required this.onRevoke,
  });

  Color get _color => switch (request.status) {
    ProRequestStatus.pending => AppColors.warning,
    ProRequestStatus.approved => AppColors.primary,
    ProRequestStatus.rejected => AppColors.danger,
    ProRequestStatus.revoked ||
    ProRequestStatus.cancelled ||
    ProRequestStatus.expired => AppColors.textMuted,
  };

  @override
  Widget build(BuildContext context) {
    final r = request;
    return FormaPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  r.userName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: formaText(17, FontWeight.w800, AppColors.textPrimary),
                ),
              ),
              const SizedBox(width: 8),
              FormaStatusPill(label: r.status.label, color: _color),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            r.userEmail,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: formaText(13, FontWeight.w500, AppColors.textMuted),
          ),
          if (r.note.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              r.note,
              style: formaText(
                14,
                FontWeight.w400,
                AppColors.textPrimary,
                h: 1.35,
              ),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            r.isActive && r.expiresAt != null
                ? l10n('Active until ${formatDate(r.expiresAt!)}', 'نشط حتى ${formatDate(r.expiresAt!)}')
                : l10n('Requested ${formatWhen(r.requestedAt)}', 'طُلب ${formatWhen(r.requestedAt)}'),
            style: formaText(12, FontWeight.w500, AppColors.textMuted),
          ),
          if (r.isPending || r.isActive) ...[
            const SizedBox(height: 14),
            if (busy)
              const Center(child: FormaLoading())
            else if (r.isPending)
              Row(
                children: [
                  Expanded(
                    child: FormaSecondaryButton(
                      label: 'Reject',
                      onTap: onReject,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FormaPrimaryButton(
                      label: 'Approve',
                      onTap: onApprove,
                    ),
                  ),
                ],
              )
            else
              FormaSecondaryButton(label: 'End subscription', onTap: onRevoke),
          ],
        ],
      ),
    );
  }
}
