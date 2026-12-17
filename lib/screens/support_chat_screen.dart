import '../core/l10n/app_locale.dart';
import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/utils/time_format.dart';
import '../core/widgets/chat_bubble.dart';
import '../core/widgets/forma_states.dart';
import '../core/widgets/forma_ui.dart';
import '../models/support_models.dart';
import '../state/support_controller.dart';

/// One support conversation. Used by the user ("Contact support") AND by the
/// administrator (inbox): [SupportThreadController.isAdminView] decides which
/// side is "mine". Bubbles are the same widget as in Shafeq's chat.
class SupportChatScreen extends StatefulWidget {
  final SupportThreadController thread;
  final VoidCallback? onBack;
  const SupportChatScreen({super.key, required this.thread, this.onBack});

  @override
  State<SupportChatScreen> createState() => _SupportChatScreenState();
}

class _SupportChatScreenState extends State<SupportChatScreen> {
  final _text = TextEditingController();
  final _scroll = ScrollController();
  int _shown = 0;

  SupportThreadController get _t => widget.thread;

  @override
  void initState() {
    super.initState();
    _t.addListener(_onChange);
    _t.refresh(); // pick up replies that arrived since the list was loaded
  }

  @override
  void dispose() {
    _t.removeListener(_onChange);
    _text.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _onChange() {
    final n = _t.messages.length;
    if (n == _shown) return;
    _shown = n;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _send() {
    final text = _text.text.trim();
    if (text.isEmpty) return;
    _text.clear();
    _t.send(text);
  }

  Future<void> _confirmClose() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Close this conversation?'.tr),
        content: Text('The user will not be able to reply any more.'.tr),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text('Cancel'.tr),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text('Close'.tr),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final closed = await _t.close();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          closed
              ? 'Conversation closed.'.tr
              : (_t.error ?? 'Could not close it. Please try again.'.tr),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final maxBubble = chatBubbleMaxWidth(context);
    final keyboardOpen = MediaQuery.of(context).viewInsets.bottom > 0;

    return FormaScaffold(
      body: ListenableBuilder(
        listenable: _t,
        builder: (context, _) {
          final ticket = _t.ticket;
          final msgs = _t.messages;
          return Column(
            children: [
              FormaSubHeader(
                title: ticket.subject,
                onBack: widget.onBack,
                trailing: _t.canClose
                    ? IconButton(
                        tooltip: 'Close conversation'.tr,
                        onPressed: _t.closing ? null : _confirmClose,
                        icon: const Icon(
                          Icons.check_circle_outline_rounded,
                          color: AppColors.textMuted,
                        ),
                      )
                    : null,
              ),
              if (_t.isAdminView && ticket.userName.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                  child: Text(
                    '${ticket.userName} · ${ticket.userEmail}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: formaText(13, FontWeight.w500, AppColors.textMuted),
                  ),
                ),
              if (_t.error != null && _t.hasFailed)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                  child: FormaErrorBanner(_t.error!),
                ),
              if (_t.refreshing)
                const LinearProgressIndicator(
                  minHeight: 2,
                  color: AppColors.primary,
                  backgroundColor: Colors.transparent,
                ),
              Expanded(
                child: msgs.isEmpty
                    ? FormaEmptyState(
                        icon: Icons.chat_bubble_outline_rounded,
                        title: 'No messages yet'.tr,
                        message: 'Write the first message below.'.tr,
                      )
                    : RefreshIndicator(
                        color: AppColors.primary,
                        backgroundColor: AppColors.surface,
                        onRefresh: _t.refresh,
                        child: ListView.builder(
                          controller: _scroll,
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                          itemCount: msgs.length,
                          itemBuilder: (context, i) {
                            final m = msgs[i];
                            final mine = _t.isMine(m);
                            return FormaChatBubble(
                              text: m.text,
                              isUser: mine,
                              maxWidth: maxBubble,
                              pending: m.pending,
                              failed: m.failed,
                              sender: mine
                                  ? null
                                  : (m.fromAdmin
                                        ? 'Forma support'.tr
                                        : (ticket.userName.isEmpty
                                              ? 'User'.tr
                                              : ticket.userName)),
                              caption: m.pending
                                  ? 'Sending...'.tr
                                  : formatWhen(m.sentAt),
                              onRetry: m.failed ? () => _t.retry(m.id) : null,
                            );
                          },
                        ),
                      ),
              ),
              if (ticket.isClosed)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                  child: FormaPanel(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.lock_outline_rounded,
                          size: 18,
                          color: AppColors.textMuted,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _t.isAdminView ? 'This conversation is closed.'.tr : 'This conversation is closed. Start a new one if you still need help.'.tr,
                            style: formaText(
                              14,
                              FontWeight.w500,
                              AppColors.textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    0,
                    16,
                    keyboardOpen ? 8 : 16,
                  ),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(22, 6, 6, 6),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(32),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _text,
                            minLines: 1,
                            maxLines: 4,
                            maxLength: 2000,
                            textCapitalization: TextCapitalization.sentences,
                            style: formaText(
                              16,
                              FontWeight.w500,
                              AppColors.textPrimary,
                            ),
                            decoration: InputDecoration(
                              hintText: _t.isAdminView
                                  ? 'Reply to the user...'.tr
                                  : 'Write a message...'.tr,
                              hintStyle: formaText(
                                16,
                                FontWeight.w400,
                                AppColors.textMuted,
                              ),
                              border: InputBorder.none,
                              counterText: '',
                            ),
                          ),
                        ),
                        Material(
                          color: AppColors.primary,
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: _send,
                            child: const SizedBox(
                              width: 52,
                              height: 52,
                              child: Icon(
                                Icons.chevron_right_rounded,
                                color: AppColors.onPrimary,
                                size: 30,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// Colour for a ticket status tag, shared by the user and admin lists.
Color ticketStatusColor(TicketStatus s) => switch (s) {
  TicketStatus.open => AppColors.warning,
  TicketStatus.answered => AppColors.primary,
  TicketStatus.closed => AppColors.textMuted,
};
