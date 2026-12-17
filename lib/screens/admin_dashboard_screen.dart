import '../core/l10n/app_locale.dart';
import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/widgets/forma_states.dart';
import '../core/widgets/forma_ui.dart';
import '../models/admin_models.dart';
import '../state/admin_controller.dart';
import 'admin_subscriptions_screen.dart';
import 'admin_support_screen.dart';

/// Administrator home: counters and the two work areas. Every action behind it
/// is authorised by the SERVER; if the account is not an administrator the
/// server answers 403 and the screens show "You are not allowed to do that."
class AdminDashboardScreen extends StatefulWidget {
  final AdminController controller;
  final VoidCallback? onBack;
  const AdminDashboardScreen({
    super.key,
    required this.controller,
    this.onBack,
  });

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  AdminController get _c => widget.controller;

  @override
  void initState() {
    super.initState();
    _c.loadDashboard();
  }

  void _push(Widget Function(BuildContext) b) =>
      Navigator.of(context).push(MaterialPageRoute(builder: b)).then((_) {
        if (mounted) _c.loadDashboard(); // counters may have changed
      });

  @override
  Widget build(BuildContext context) {
    return FormaScaffold(
      body: ListenableBuilder(
        listenable: _c,
        builder: (context, _) => Column(
          children: [
            FormaSubHeader(title: 'Admin'.tr, onBack: widget.onBack),
            FormaPreviewBanner(visible: _c.isMock),
            Expanded(
              child: FormaMaxWidth(
                child: FormaLoadStateView<AdminDashboard>(
                  state: _c.dashboard,
                  featureName: 'Admin tools'.tr,
                  onRetry: _c.loadDashboard,
                  builder: (context, d) => RefreshIndicator(
                    color: AppColors.primary,
                    backgroundColor: AppColors.surface,
                    onRefresh: _c.loadDashboard,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: FormaStatTile(
                                label: 'Open chats',
                                value: '${d.openTickets}',
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: FormaStatTile(
                                label: 'Need a reply',
                                value: '${d.awaitingReply}',
                                valueColor: d.awaitingReply > 0
                                    ? AppColors.warning
                                    : AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: FormaStatTile(
                                label: 'Subscribers',
                                value: '${d.activeSubscribers}',
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: FormaStatTile(
                                label: 'Pending requests',
                                value: '${d.pendingRequests}',
                                valueColor: d.pendingRequests > 0
                                    ? AppColors.warning
                                    : AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 22),
                        const FormaSectionLabel('Manage'),
                        const SizedBox(height: 10),
                        FormaMenuTile(
                          icon: Icons.forum_outlined,
                          title: 'Support inbox',
                          subtitle: l10n('${d.awaitingReply} waiting for a reply', '${d.awaitingReply} بانتظار الرد'),
                          onTap: () => _push(
                            (ctx) => AdminSupportScreen(
                              controller: _c,
                              onBack: () => Navigator.of(ctx).pop(),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        FormaMenuTile(
                          icon: Icons.workspace_premium_rounded,
                          title: 'Subscriptions',
                          subtitle: l10n('${d.pendingRequests} pending requests', '${d.pendingRequests} طلبات معلقة'),
                          onTap: () => _push(
                            (ctx) => AdminSubscriptionsScreen(
                              controller: _c,
                              onBack: () => Navigator.of(ctx).pop(),
                            ),
                          ),
                        ),
                      ],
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
