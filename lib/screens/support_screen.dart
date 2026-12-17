import '../core/l10n/app_locale.dart';
import 'package:flutter/material.dart';

import '../core/network/api_exception.dart';
import '../core/theme/app_colors.dart';
import '../core/utils/time_format.dart';
import '../core/widgets/forma_states.dart';
import '../core/widgets/forma_ui.dart';
import '../models/support_models.dart';
import '../state/support_controller.dart';
import 'support_chat_screen.dart';

/// "Contact support": the user's conversations with the administration, a way
/// to start a new one, and a shortcut to the FAQ.
class SupportScreen extends StatefulWidget {
  final SupportController controller;
  final VoidCallback? onBack;
  final VoidCallback? onOpenFaq;
  const SupportScreen({
    super.key,
    required this.controller,
    this.onBack,
    this.onOpenFaq,
  });

  @override
  State<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends State<SupportScreen> {
  SupportController get _c => widget.controller;

  @override
  void initState() {
    super.initState();
    _c.load();
  }

  void _open(SupportTicket t) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (ctx) => SupportChatScreen(
          thread: _c.thread(t),
          onBack: () => Navigator.of(ctx).pop(),
        ),
      ),
    );
  }

  Future<void> _newRequest() async {
    final t = await showModalBottomSheet<SupportTicket>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _NewTicketSheet(controller: _c),
    );
    if (t != null && mounted) _open(t);
  }

  @override
  Widget build(BuildContext context) {
    return FormaScaffold(
      body: ListenableBuilder(
        listenable: _c,
        builder: (context, _) {
          final available = !_c.tickets.unavailable;
          return Column(
            children: [
              FormaSubHeader(title: 'Contact support'.tr, onBack: widget.onBack),
              FormaPreviewBanner(visible: _c.isMock),
              Expanded(
                child: FormaMaxWidth(
                  child: FormaLoadStateView<List<SupportTicket>>(
                    state: _c.tickets,
                    featureName: 'Support chat'.tr,
                    onRetry: _c.load,
                    isEmpty: (l) => l.isEmpty,
                    emptyBuilder: () => FormaEmptyState(
                      icon: Icons.forum_outlined,
                      title: 'No conversations yet'.tr,
                      message: 'Questions, problems or ideas: write to the Forma team and the replies will appear here.'.tr,
                      actionLabel: 'New request'.tr,
                      onAction: _newRequest,
                      secondaryLabel: widget.onOpenFaq == null
                          ? null
                          : 'Read the FAQ first'.tr,
                      onSecondary: widget.onOpenFaq,
                    ),
                    builder: (context, list) => RefreshIndicator(
                      color: AppColors.primary,
                      backgroundColor: AppColors.surface,
                      onRefresh: _c.load,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                        children: [
                          if (widget.onOpenFaq != null) ...[
                            FormaMenuTile(
                              icon: Icons.help_outline_rounded,
                              title: 'Help & FAQ',
                              subtitle: 'Quick answers, no waiting',
                              onTap: widget.onOpenFaq,
                            ),
                            const SizedBox(height: 18),
                          ],
                          const FormaSectionLabel('Your conversations'),
                          const SizedBox(height: 10),
                          for (final t in list) ...[
                            TicketTile(ticket: t, onTap: () => _open(t)),
                            const SizedBox(height: 12),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (available && (_c.tickets.data?.isNotEmpty ?? false))
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                  child: FormaPrimaryButton(
                    label: 'New request',
                    onTap: _newRequest,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// One conversation in a list (also used by the admin inbox).
class TicketTile extends StatelessWidget {
  final SupportTicket ticket;
  final VoidCallback onTap;

  /// Administrators see who wrote it.
  final bool showUser;
  const TicketTile({
    super.key,
    required this.ticket,
    required this.onTap,
    this.showUser = false,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: FormaPanel(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      ticket.subject,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: formaText(
                        17,
                        FontWeight.w800,
                        AppColors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FormaStatusPill(
                    label: ticket.status.label,
                    color: ticketStatusColor(ticket.status),
                  ),
                ],
              ),
              if (showUser && ticket.userName.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  ticket.userName,
                  style: formaText(13, FontWeight.w700, AppColors.primary),
                ),
              ],
              if (ticket.lastMessagePreview.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  ticket.lastMessagePreview,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: formaText(
                    14,
                    FontWeight.w400,
                    AppColors.textMuted,
                    h: 1.35,
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Text(
                formatWhen(ticket.updatedAt),
                style: formaText(12, FontWeight.w500, AppColors.textMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NewTicketSheet extends StatefulWidget {
  final SupportController controller;
  const _NewTicketSheet({required this.controller});

  @override
  State<_NewTicketSheet> createState() => _NewTicketSheetState();
}

class _NewTicketSheetState extends State<_NewTicketSheet> {
  final _subject = TextEditingController();
  final _message = TextEditingController();
  String? _subjectError;
  String? _messageError;
  String? _error;
  bool _working = false;
  SupportCategory _category = SupportCategory.other;

  @override
  void dispose() {
    _subject.dispose();
    _message.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_working) return;
    final subject = _subject.text.trim();
    final message = _message.text.trim();
    setState(() {
      _subjectError = subject.length < 3
          ? 'Give your request a short title'.tr
          : subject.length > 120
          ? 'Keep the title under 120 characters'.tr
          : null;
      _messageError = message.length < 5
          ? 'Tell us a little more'.tr
          : message.length > 4000
          ? 'Please shorten your message (4000 characters at most)'.tr
          : null;
      _error = null;
    });
    if (_subjectError != null || _messageError != null) return;

    setState(() => _working = true);
    try {
      final t = await widget.controller.create(
        subject,
        message,
        category: _category,
      );
      if (mounted) Navigator.of(context).pop(t);
    } catch (e) {
      if (mounted) {
        setState(() {
          _working = false;
          _error = friendlyError(
            e,
            fallback: 'Could not send your request. Please try again.'.tr,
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
            'New request'.tr,
            style: formaText(24, FontWeight.w800, AppColors.textPrimary),
          ),
          const SizedBox(height: 6),
          Text(
            'We usually reply here in the app.'.tr,
            style: formaText(14, FontWeight.w400, AppColors.textMuted),
          ),
          const SizedBox(height: 16),
          const FormaSectionLabel('TOPIC'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final c in SupportCategory.values)
                ChoiceChip(
                  label: Text(c.label),
                  selected: _category == c,
                  onSelected: _working
                      ? null
                      : (_) => setState(() => _category = c),
                ),
            ],
          ),
          const SizedBox(height: 14),
          FormaTextField(
            label: 'TITLE',
            hint: 'e.g. Problem with meal photos',
            controller: _subject,
            errorText: _subjectError,
            enabled: !_working,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 14),
          FormaMultilineField(
            label: 'MESSAGE',
            hint: 'What happened? What did you expect?'.tr,
            controller: _message,
            errorText: _messageError,
            enabled: !_working,
            minLines: 4,
            maxLines: 6,
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            FormaErrorBanner(_error!),
          ],
          const SizedBox(height: 16),
          FormaPrimaryButton(label: 'Send', loading: _working, onTap: _send),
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
