import 'package:flutter/material.dart';

import '../core/config/plan_labels.dart';
import '../core/network/api_exception.dart';
import '../core/theme/app_colors.dart';
import '../core/utils/time_format.dart';
import '../core/widgets/forma_states.dart';
import '../core/widgets/forma_ui.dart';
import '../core/widgets/plan_widgets.dart';
import '../models/admin_models.dart';
import '../models/coach_models.dart';
import '../state/coach_controller.dart';
import '../state/pro_request_controller.dart';
import '../state/subscription_controller.dart';

/// "Plans and usage": which plan you are on, the Free vs Pro comparison,
/// today's AI allowance (numbers straight from the server) and the way to ask
/// the team for Pro. Links on to Shafeq, the FAQ and support.
class PlansScreen extends StatefulWidget {
  final SubscriptionController subscription;
  final CoachController coach;
  final ProRequestController proRequests;
  final VoidCallback? onBack;

  /// Opens the existing subscribe popup / goes back to Free.
  final VoidCallback? onUpgrade;
  final VoidCallback? onCancel;
  final VoidCallback? onOpenCoach;
  final VoidCallback? onOpenFaq;
  final VoidCallback? onOpenSupport;

  const PlansScreen({
    super.key,
    required this.subscription,
    required this.coach,
    required this.proRequests,
    this.onBack,
    this.onUpgrade,
    this.onCancel,
    this.onOpenCoach,
    this.onOpenFaq,
    this.onOpenSupport,
  });

  @override
  State<PlansScreen> createState() => _PlansScreenState();
}

class _PlansScreenState extends State<PlansScreen> {
  bool _usageLoading = false;

  @override
  void initState() {
    super.initState();
    _refreshAll();
  }

  Future<void> _refreshAll() async {
    setState(() => _usageLoading = true);
    await Future.wait([
      widget.coach.refreshUsage(),
      widget.coach.refreshPhotoUsage(),
      widget.subscription.refresh(),
      widget.proRequests.load(),
    ]);
    if (mounted) setState(() => _usageLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return FormaScaffold(
      body: Column(
        children: [
          FormaSubHeader(title: 'Plans and usage', onBack: widget.onBack),
          Expanded(
            child: FormaMaxWidth(
              child: ListenableBuilder(
                listenable: Listenable.merge([
                  widget.subscription,
                  widget.coach,
                  widget.proRequests,
                ]),
                builder: (context, _) {
                  final info = widget.subscription.info;
                  return RefreshIndicator(
                    color: AppColors.primary,
                    backgroundColor: AppColors.surface,
                    onRefresh: _refreshAll,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                      children: [
                        PlanPanel(
                          info: info,
                          onUpgrade: widget.onUpgrade,
                          onCancel: widget.onCancel,
                        ),
                        const SizedBox(height: 22),
                        const FormaSectionLabel('Your AI allowance today'),
                        const SizedBox(height: 10),
                        _UsagePanel(
                          usage: widget.coach.usage,
                          photoUsage: widget.coach.photoUsage,
                          loading: _usageLoading,
                          onRetry: _refreshAll,
                        ),
                        const SizedBox(height: 22),
                        const FormaSectionLabel('Compare plans'),
                        const SizedBox(height: 10),
                        _CompareTable(planCode: info.planCode),
                        if (info.isFree) ...[
                          const SizedBox(height: 22),
                          _RequestCard(
                            controller: widget.proRequests,
                            onPlanChanged: widget.subscription.refresh,
                          ),
                        ],
                        const SizedBox(height: 22),
                        const FormaSectionLabel('Related'),
                        const SizedBox(height: 10),
                        if (widget.onOpenCoach != null) ...[
                          FormaMenuTile(
                            icon: Icons.auto_awesome_rounded,
                            title: 'Shafeq',
                            subtitle: 'Ask your coach',
                            onTap: widget.onOpenCoach,
                          ),
                          const SizedBox(height: 12),
                        ],
                        if (widget.onOpenFaq != null) ...[
                          FormaMenuTile(
                            icon: Icons.help_outline_rounded,
                            title: 'Help & FAQ',
                            subtitle: 'Answers to common questions',
                            onTap: widget.onOpenFaq,
                          ),
                          const SizedBox(height: 12),
                        ],
                        if (widget.onOpenSupport != null)
                          FormaMenuTile(
                            icon: Icons.support_agent_rounded,
                            title: 'Contact support',
                            subtitle: 'Talk to the Forma team',
                            onTap: widget.onOpenSupport,
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── AI allowance ────────────────────────────────────────────────────────────

class _UsagePanel extends StatelessWidget {
  final AiUsage? usage;
  final FoodAnalysisUsage? photoUsage;
  final bool loading;
  final VoidCallback onRetry;
  const _UsagePanel({
    required this.usage,
    required this.photoUsage,
    required this.loading,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final u = usage;
    if (u == null) {
      return loading
          ? const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: FormaLoading(label: 'Loading your usage...'),
            )
          : FormaRetryBanner(
              message: 'Could not load your AI usage.',
              onRetry: onRetry,
            );
    }
    final color = u.exhausted
        ? AppColors.danger
        : (u.low ? AppColors.warning : AppColors.primary);
    return FormaPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${u.percentLeft}%',
                style: formaText(34, FontWeight.w800, color),
              ),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  'left today',
                  style: formaText(14, FontWeight.w500, AppColors.textMuted),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FormaProgressBar(u.percentLeft / 100),
          const SizedBox(height: 14),
          _UsageLine(label: 'Current plan', value: u.planName),
          if (u.hasCounters) ...[
            if (u.requestsLimit > 0)
              _UsageLine(
                label: 'Messages today',
                value:
                    '${formatCount(u.requestsUsed)} of ${formatCount(u.requestsLimit)}',
              ),
            if (u.tokensLimit > 0)
              _UsageLine(
                label: 'AI tokens',
                value:
                    '${formatCount(u.tokensUsed)} of ${formatCount(u.tokensLimit)}',
              ),
          ],
          if (u.monthly case final m?) ...[
            _UsageLine(
              label: 'Tokens this month',
              value: formatCount(m.totalTokens),
            ),
            if (m.tokenLimit case final limit?)
              _UsageLine(label: 'Monthly allowance', value: formatCount(limit)),
            if (m.remainingTokens case final left?)
              _UsageLine(label: 'Remaining', value: formatCount(left)),
            if (m.exhausted)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Your monthly AI allowance is used up.',
                  style: formaText(13, FontWeight.w700, AppColors.danger),
                ),
              ),
          ],
          const SizedBox(height: 8),
          Text(
            u.resetsAt == null
                ? 'Chat messages reset daily. Meal photo analysis has a separate allowance.'
                : 'Chat messages reset at ${formatClock(u.resetsAt!)}. Meal photo analysis has a separate allowance.',
            style: formaText(13, FontWeight.w400, AppColors.textMuted, h: 1.35),
          ),
          if (photoUsage case final photo?) ...[
            const SizedBox(height: 12),
            _UsageLine(
              label: 'Meal photo analyses today',
              value:
                  '${formatCount(photo.remaining)} of ${formatCount(photo.dailyLimit)} remaining',
            ),
            if (photo.exhausted)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Your daily meal photo allowance is used up.',
                  style: formaText(13, FontWeight.w700, AppColors.danger),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _UsageLine extends StatelessWidget {
  final String label;
  final String value;
  const _UsageLine({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: formaText(14, FontWeight.w500, AppColors.textMuted),
          ),
        ),
        Text(
          value,
          style: formaText(14, FontWeight.w700, AppColors.textPrimary),
        ),
      ],
    ),
  );
}

// ── Free vs Pro (Max is internal and not purchasable) ───────────────────────

class _CompareTable extends StatelessWidget {
  final String planCode;
  const _CompareTable({required this.planCode});

  // Only customer-facing Free and Pro are shown. Max remains an internal,
  // administrator-assigned tier and is never shown as a purchase option.
  static const List<(String, Object, Object)> _rows = [
    ('Monthly price', 'Free', '199 EGP'),
    ('Shafeq messages per day', '10', '100'),
    ('Workout plan widgets', 'Limited', 'Full access'),
    ('Nutrition plan widgets', 'Limited', 'Full access'),
    ('Meal photo analysis', 'Not included', '5 photos / day'),
    ('Monthly AI tokens', '60,000', '400,000'),
    ('Conversation history', '6 turns', '12 turns'),
    ('Progress and workout tracking', 'Included', 'Included'),
  ];

  Widget _cell(Object v) => SizedBox(
    width: 84,
    child: Center(
      child: v is bool
          ? Icon(
              v ? Icons.check_circle_rounded : Icons.remove_rounded,
              size: 20,
              color: v ? AppColors.primary : AppColors.textMuted,
            )
          : Text(
              '$v',
              textAlign: TextAlign.center,
              style: formaText(13, FontWeight.w700, AppColors.textPrimary),
            ),
    ),
  );

  Widget _head(String name, bool current) => SizedBox(
    width: 84,
    child: Column(
      children: [
        Text(
          name,
          style: formaText(
            13,
            FontWeight.w800,
            current ? AppColors.primary : AppColors.textPrimary,
          ),
        ),
        if (current)
          Text(
            'YOUR PLAN',
            style: formaText(9, FontWeight.w800, AppColors.primary, ls: 0.8),
          ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    return FormaPanel(
      padding: const EdgeInsets.fromLTRB(16, 14, 8, 8),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Expanded(child: SizedBox.shrink()),
              _head(PlanLabels.free, planCode == 'FREE'),
              _head(PlanLabels.paid, planCode == 'PRO'),
            ],
          ),
          const SizedBox(height: 8),
          for (final r in _rows)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 11),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      r.$1,
                      style: formaText(
                        14,
                        FontWeight.w600,
                        AppColors.textPrimary,
                      ),
                    ),
                  ),
                  _cell(r.$2),
                  _cell(r.$3),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// ── Ask the team for Pro ────────────────────────────────────────────────

class _RequestCard extends StatelessWidget {
  final ProRequestController controller;

  /// Re-reads the plan after a code was redeemed.
  final Future<void> Function()? onPlanChanged;
  const _RequestCard({required this.controller, this.onPlanChanged});

  Future<void> _cancel(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await controller.cancel();
      messenger.showSnackBar(
        const SnackBar(content: Text('Request cancelled.')),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            friendlyError(
              e,
              fallback: 'Could not cancel the request. Please try again.',
            ),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = controller.mine;
    // The server has no upgrade-request endpoint yet: show nothing rather than
    // a button that cannot work.
    if (s.unavailable) return const SizedBox.shrink();

    Widget body;
    if (s.loading && s.data == null) {
      body = const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: FormaLoading(),
      );
    } else if (s.hasError && s.data == null) {
      body = FormaRetryBanner(
        message: s.error ?? 'Could not load your request.',
        onRetry: controller.load,
      );
    } else {
      final r = s.data;
      body = FormaPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              r == null
                  ? 'Ask the Forma team for ${PlanLabels.paid}'
                  : 'Your ${PlanLabels.paid} request',
              style: formaText(17, FontWeight.w800, AppColors.textPrimary),
            ),
            const SizedBox(height: 6),
            if (r == null)
              Text(
                'Prefer to pay another way? Send a request and an '
                'administrator will review it.',
                style: formaText(
                  14,
                  FontWeight.w400,
                  AppColors.textMuted,
                  h: 1.4,
                ),
              )
            else
              _RequestStatus(request: r),
            if (r == null || (!r.isPending && !r.isActive)) ...[
              const SizedBox(height: 14),
              FormaSecondaryButton(
                label: r == null ? 'Send a request' : 'Send a new request',
                onTap: () => showProRequestSheet(context, controller),
              ),
            ],
            if (r != null && r.isPending) ...[
              const SizedBox(height: 14),
              FormaSecondaryButton(
                label: 'Cancel request',
                onTap: controller.submitting ? null : () => _cancel(context),
              ),
            ],
            const SizedBox(height: 10),
            FormaSecondaryButton(
              label: 'I have a code',
              onTap: () => showRedeemCodeSheet(
                context,
                controller,
                onRedeemed: onPlanChanged,
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FormaPreviewBanner(visible: controller.isMock),
        body,
      ],
    );
  }
}

class _RequestStatus extends StatelessWidget {
  final ProRequest request;
  const _RequestStatus({required this.request});

  @override
  Widget build(BuildContext context) {
    final (color, text) = switch (request.status) {
      ProRequestStatus.pending => (
        AppColors.warning,
        'Sent ${formatWhen(request.requestedAt)}. We will answer here.',
      ),
      ProRequestStatus.approved => (
        AppColors.primary,
        'Approved. Your plan updates on the next refresh.',
      ),
      ProRequestStatus.rejected => (
        AppColors.danger,
        'This request was not approved. You can send a new one.',
      ),
      ProRequestStatus.revoked => (
        AppColors.danger,
        'This subscription was ended by the team. You can send a new request.',
      ),
      ProRequestStatus.cancelled => (
        AppColors.textMuted,
        'You cancelled this request. You can send a new one.',
      ),
      ProRequestStatus.expired => (
        AppColors.textMuted,
        'Your ${PlanLabels.paid} period ended. You can send a new request.',
      ),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FormaStatusPill(label: request.status.label, color: color),
        const SizedBox(height: 8),
        Text(
          text,
          style: formaText(14, FontWeight.w400, AppColors.textMuted, h: 1.4),
        ),
      ],
    );
  }
}

/// Bottom sheet to enter a Forma Pro code. Resolves true when it was redeemed
/// (after [onRedeemed], which re-reads the plan, has finished).
Future<bool> showRedeemCodeSheet(
  BuildContext context,
  ProRequestController controller, {
  Future<void> Function()? onRedeemed,
}) async {
  final days = await showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) =>
        _RedeemSheet(controller: controller, onRedeemed: onRedeemed),
  );
  if (days != null && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          days > 0
              ? 'Code redeemed: $days days of ${PlanLabels.paid}.'
              : 'Code redeemed.',
        ),
      ),
    );
  }
  return days != null;
}

class _RedeemSheet extends StatefulWidget {
  final ProRequestController controller;
  final Future<void> Function()? onRedeemed;
  const _RedeemSheet({required this.controller, this.onRedeemed});

  @override
  State<_RedeemSheet> createState() => _RedeemSheetState();
}

class _RedeemSheetState extends State<_RedeemSheet> {
  final _code = TextEditingController();
  String? _codeError;
  String? _error;
  bool _working = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _redeem() async {
    if (_working) return;
    final code = _code.text.trim();
    setState(() {
      _codeError = code.isEmpty
          ? 'Enter your code'
          : code.length > 64
          ? 'That code is too long'
          : null;
      _error = null;
    });
    if (_codeError != null) return;

    setState(() => _working = true);
    try {
      final result = await widget.controller.redeem(code);
      await widget.onRedeemed?.call();
      if (mounted) Navigator.of(context).pop(result.grantedDays);
    } catch (e) {
      if (mounted) {
        setState(() {
          _working = false;
          _error = friendlyError(
            e,
            fallback: 'Could not redeem that code. Please try again.',
          );
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return FormaSheet(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Redeem a code',
            style: formaText(24, FontWeight.w800, AppColors.textPrimary),
          ),
          const SizedBox(height: 6),
          Text(
            'Enter the ${PlanLabels.paid} code you were given.',
            style: formaText(14, FontWeight.w400, AppColors.textMuted),
          ),
          const SizedBox(height: 16),
          FormaTextField(
            label: 'CODE',
            hint: 'e.g. FRMA-7K9P-2M4X',
            controller: _code,
            errorText: _codeError,
            enabled: !_working,
            textCapitalization: TextCapitalization.characters,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _redeem(),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            FormaErrorBanner(_error!),
          ],
          const SizedBox(height: 16),
          FormaPrimaryButton(
            label: 'Redeem',
            loading: _working,
            onTap: _redeem,
          ),
          const SizedBox(height: 10),
          FormaSecondaryButton(
            label: 'Cancel',
            onTap: _working ? null : () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
}

/// Bottom sheet to write the request. Resolves true when it was sent.
Future<bool> showProRequestSheet(
  BuildContext context,
  ProRequestController controller,
) async {
  final sent = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _RequestSheet(controller: controller),
  );
  if (sent == true && context.mounted) {
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Request sent.')));
  }
  return sent ?? false;
}

class _RequestSheet extends StatefulWidget {
  final ProRequestController controller;
  const _RequestSheet({required this.controller});

  @override
  State<_RequestSheet> createState() => _RequestSheetState();
}

class _RequestSheetState extends State<_RequestSheet> {
  final _note = TextEditingController();
  String? _error;
  bool _working = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_working) return;
    setState(() {
      _working = true;
      _error = null;
    });
    try {
      await widget.controller.submit(_note.text);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _working = false;
          _error = friendlyError(
            e,
            fallback: 'Could not send your request. Please try again.',
          );
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return FormaSheet(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Request ${PlanLabels.paid}',
            style: formaText(24, FontWeight.w800, AppColors.textPrimary),
          ),
          const SizedBox(height: 6),
          Text(
            'Add anything that helps us, such as a payment reference.',
            style: formaText(14, FontWeight.w400, AppColors.textMuted),
          ),
          const SizedBox(height: 16),
          FormaMultilineField(
            label: 'NOTE (OPTIONAL)',
            hint: 'e.g. Paid by transfer, reference 48213',
            controller: _note,
            minLines: 3,
            maxLines: 5,
            maxLength: 500,
            enabled: !_working,
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            FormaErrorBanner(_error!),
          ],
          const SizedBox(height: 16),
          FormaPrimaryButton(
            label: 'Send request',
            loading: _working,
            onTap: _send,
          ),
          const SizedBox(height: 10),
          FormaSecondaryButton(
            label: 'Cancel',
            onTap: _working ? null : () => Navigator.of(context).pop(false),
          ),
        ],
      ),
    );
  }
}
