import '../core/l10n/app_locale.dart';
import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/widgets/forma_states.dart';
import '../core/widgets/forma_ui.dart';
import '../models/support_models.dart';
import '../state/admin_controller.dart';
import 'support_chat_screen.dart';
import 'support_screen.dart' show TicketTile;

/// Administrator's support inbox: filter by status, open a conversation,
/// reply and close it.
class AdminSupportScreen extends StatefulWidget {
  final AdminController controller;
  final VoidCallback? onBack;
  const AdminSupportScreen({super.key, required this.controller, this.onBack});

  @override
  State<AdminSupportScreen> createState() => _AdminSupportScreenState();
}

class _AdminSupportScreenState extends State<AdminSupportScreen> {
  AdminController get _c => widget.controller;

  static const _filters = <(String, TicketStatus?)>[
    ('All', null),
    ('Open', TicketStatus.open),
    ('Answered', TicketStatus.answered),
    ('Closed', TicketStatus.closed),
  ];

  @override
  void initState() {
    super.initState();
    _c.loadTickets();
  }

  void _open(SupportTicket t) {
    Navigator.of(context)
        .push(
          MaterialPageRoute(
            builder: (ctx) => SupportChatScreen(
              thread: _c.thread(t),
              onBack: () => Navigator.of(ctx).pop(),
            ),
          ),
        )
        .then((_) {
          if (mounted) _c.loadTickets(keepFilter: true);
        });
  }

  @override
  Widget build(BuildContext context) {
    return FormaScaffold(
      body: ListenableBuilder(
        listenable: _c,
        builder: (context, _) => Column(
          children: [
            FormaSubHeader(title: 'Support inbox'.tr, onBack: widget.onBack),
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
                  selected: _c.ticketFilter == _filters[i].$2,
                  onTap: () => _c.loadTickets(filter: _filters[i].$2),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: FormaMaxWidth(
                child: FormaLoadStateView<List<SupportTicket>>(
                  state: _c.tickets,
                  featureName: 'Admin tools'.tr,
                  onRetry: () => _c.loadTickets(keepFilter: true),
                  isEmpty: (l) => l.isEmpty,
                  emptyBuilder: () => FormaEmptyState(
                    icon: Icons.inbox_rounded,
                    title: 'Nothing in this list'.tr,
                    message: 'No conversations match this filter.'.tr,
                  ),
                  builder: (context, list) => RefreshIndicator(
                    color: AppColors.primary,
                    backgroundColor: AppColors.surface,
                    onRefresh: () => _c.loadTickets(keepFilter: true),
                    child: ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                      itemCount: list.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, i) => TicketTile(
                        ticket: list[i],
                        showUser: true,
                        onTap: () => _open(list[i]),
                      ),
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
