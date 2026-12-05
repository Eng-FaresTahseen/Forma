import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../core/network/api_exception.dart';
import '../core/theme/app_colors.dart';
import '../core/widgets/forma_ui.dart';
import '../models/chat_message.dart';
import '../models/coach_reply.dart';
import '../models/user_model.dart';

/// Sends [message] plus the earlier turns of this chat; returns the reply.
typedef AskCoach = Future<CoachReply> Function(
    String message, List<Map<String, String>> history);

/// Today's allowance (plan + messages left), without using a message.
typedef LoadCoachUsage = Future<CoachUsage?> Function();

class CoachScreen extends StatefulWidget {
  final UserModel user;
  final AskCoach? onAskCoach;
  final LoadCoachUsage? onLoadUsage;
  final ValueChanged<int>? onNavTap;
  final int navIndex;

  const CoachScreen({
    super.key,
    required this.user,
    this.onAskCoach,
    this.onLoadUsage,
    this.onNavTap,
    this.navIndex = FormaBottomNav.coachIndex,
  });

  @override
  State<CoachScreen> createState() => _CoachScreenState();
}

class _CoachScreenState extends State<CoachScreen> {
  static const _maxLength = 2000; // same limit as the server
  static const _historyLimit = 12; // messages sent along for context

  static const _quickPrompts = [
    'Plan my week',
    'Suggest a meal',
    'Review my progress',
    'Recovery tips',
  ];

  final _controller = TextEditingController();
  final _scroll = ScrollController();
  final _focus = FocusNode();
  bool _waiting = false;
  CoachUsage? _usage; // plan + messages left today (null until known)

  late List<ChatMessage> _messages = [_greeting()];

  ChatMessage _greeting() => ChatMessage(
      'Hi ${widget.user.firstName}! I am your Forma coach. Ask me about '
      'your workout, meals or progress.',
      isUser: false);

  @override
  void initState() {
    super.initState();
    _loadUsage();
  }

  Future<void> _loadUsage() async {
    final load = widget.onLoadUsage;
    if (load == null) return;
    try {
      final u = await load();
      if (mounted && u != null) setState(() => _usage = u);
    } catch (_) {
      // The header just stays on "Online"; the chat itself still works.
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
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

  /// The last messages before the new one. The greeting (always first) and
  /// failed requests are left out.
  List<Map<String, String>> _history() {
    final turns = _messages.skip(1).where((m) => !m.isError).toList();
    final recent = turns.length > _historyLimit
        ? turns.sublist(turns.length - _historyLimit)
        : turns;
    return [
      for (final m in recent)
        {'role': m.isUser ? 'user' : 'coach', 'text': _clip(m.text)},
    ];
  }

  /// The server refuses a history turn over 2000 characters (and with it the
  /// whole request), and a long coach answer can be longer than that. Cut it.
  static String _clip(String s) {
    if (s.length <= _maxLength) return s;
    var end = _maxLength;
    final last = s.codeUnitAt(end - 1);
    if (last >= 0xD800 && last <= 0xDBFF) end--; // do not cut an emoji in half
    return s.substring(0, end);
  }

  /// The model is told to write plain text; this removes the odd leftover
  /// markdown so it never shows up as raw symbols.
  static String _tidy(String s) => s
      .replaceAll('**', '')
      .replaceAll(RegExp(r'^\s{0,3}#{1,6}\s*', multiLine: true), '')
      .replaceAllMapped(
          RegExp(r'^(\s*)[*•]\s+', multiLine: true), (m) => '${m[1]}- ')
      .trim();

  Future<void> _send([String? preset]) async {
    final text = (preset ?? _controller.text).trim();
    if (text.isEmpty || _waiting) return;

    final history = _history(); // before the new message is added

    setState(() {
      _messages.add(ChatMessage(text, isUser: true));
      _controller.clear();
      _waiting = true;
    });
    _scrollToBottom();

    CoachReply? result;
    String? error;
    int? errorStatus;
    try {
      final ask = widget.onAskCoach;
      if (ask == null) {
        error = 'The coach is not available right now.';
      } else {
        result = await ask(text, history);
      }
    } on ApiException catch (e) {
      error = e.message; // offline: "The AI coach needs an internet connection..."
      errorStatus = e.statusCode;
    } catch (_) {
      error = 'Sorry, something went wrong. Please try again.';
    }

    if (!mounted) return;
    final answer = result;
    final failure = error;
    final status = errorStatus;
    setState(() {
      if (failure != null || answer == null) {
        // 429 = today's messages are used up (or too many in a minute): a retry
        // button would only fail again, so the bubble just shows the message.
        _messages.add(ChatMessage(
            failure ?? 'Sorry, something went wrong. Please try again.',
            isUser: false,
            isError: true,
            retryText: status == 429 ? null : text));
      } else {
        _messages.add(ChatMessage(_tidy(answer.text), isUser: false));
        _usage = answer.usage ?? _usage;
      }
      _waiting = false;
    });
    if (status == 429) _loadUsage(); // refresh "messages left" in the header
    _scrollToBottom();
    _focus.requestFocus();
  }

  /// Removes the failed question and its error bubble, then asks again.
  void _retry(ChatMessage failed) {
    final text = failed.retryText;
    final i = _messages.indexOf(failed);
    if (_waiting || text == null || i < 1) return;
    setState(() => _messages.removeRange(i - 1, i + 1));
    _send(text);
  }

  Future<void> _confirmClear() async {
    if (_waiting || _messages.length <= 1) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text('Clear chat?',
            style: formaText(18, FontWeight.w800, AppColors.textPrimary)),
        content: Text('This removes the conversation from this screen.',
            style: formaText(15, FontWeight.w400, AppColors.textMuted)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel',
                style: formaText(15, FontWeight.w700, AppColors.textMuted)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Clear',
                style: formaText(15, FontWeight.w700, AppColors.danger)),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      setState(() => _messages = [_greeting()]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final keyboardOpen = MediaQuery.of(context).viewInsets.bottom > 0;
    // Leaves room for the coach avatar next to the bubble.
    final maxBubble = MediaQuery.of(context).size.width * 0.72;

    return FormaScaffold(
      bottom: keyboardOpen
          ? null
          : FormaBottomNav(currentIndex: widget.navIndex, onTap: widget.onNavTap),
      body: Column(
        children: [
          _Header(typing: _waiting, usage: _usage, onClear: _confirmClear),
          Expanded(
            child: ListView.builder(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              itemCount: _messages.length + (_waiting ? 1 : 0),
              itemBuilder: (context, i) {
                if (i == _messages.length) {
                  return const _TypingBubble();
                }
                final m = _messages[i];
                return _Bubble(
                  message: m,
                  maxWidth: maxBubble,
                  onRetry:
                      m.isError && m.retryText != null ? () => _retry(m) : null,
                );
              },
            ),
          ),
          if (!keyboardOpen)
            SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: _quickPrompts.length,
                separatorBuilder: (context, index) => const SizedBox(width: 8),
                itemBuilder: (context, i) => ActionChip(
                  label: Text(_quickPrompts[i],
                      style: formaText(14, FontWeight.w600,
                          _waiting ? AppColors.textMuted : AppColors.textPrimary)),
                  backgroundColor: AppColors.surface,
                  side: const BorderSide(color: AppColors.primaryBorder),
                  onPressed: _waiting ? null : () => _send(_quickPrompts[i]),
                ),
              ),
            ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Container(
              padding: const EdgeInsets.fromLTRB(22, 6, 6, 6),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(32),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: TextField(
                        controller: _controller,
                        focusNode: _focus,
                        minLines: 1,
                        maxLines: 4,
                        maxLength: _maxLength,
                        keyboardType: TextInputType.text,
                        textCapitalization: TextCapitalization.sentences,
                        style: formaText(16, FontWeight.w500, AppColors.textPrimary),
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _send(),
                        buildCounter: (context,
                                {required currentLength,
                                required isFocused,
                                required maxLength}) =>
                            null,
                        decoration: InputDecoration(
                          hintText: _usage?.remaining == 0
                              ? 'Daily limit reached'
                              : 'Ask your coach...',
                          hintStyle:
                              formaText(16, FontWeight.w400, AppColors.textMuted),
                          border: InputBorder.none,
                          isDense: true,
                        ),
                      ),
                    ),
                  ),
                  ValueListenableBuilder<TextEditingValue>(
                    valueListenable: _controller,
                    builder: (context, value, _) {
                      final canSend = value.text.trim().isNotEmpty && !_waiting;
                      return Material(
                        color: canSend ? AppColors.primary : AppColors.surfaceHigh,
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: canSend ? _send : null,
                          child: SizedBox(
                            width: 52,
                            height: 52,
                            child: Icon(Icons.arrow_upward_rounded,
                                color: canSend
                                    ? AppColors.onPrimary
                                    : AppColors.textMuted,
                                size: 26),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final bool typing;
  final CoachUsage? usage;
  final VoidCallback onClear;
  const _Header({required this.typing, required this.onClear, this.usage});

  @override
  Widget build(BuildContext context) {
    final u = usage;
    final String subtitle = typing
        ? 'Typing...'
        : u == null
            ? 'Online'
            : '${u.remaining} of ${u.dailyLimit} messages left today';
    final Color subtitleColor = typing
        ? AppColors.primary
        : (u != null && u.remaining == 0)
            ? AppColors.danger
            : AppColors.textMuted;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
      child: Row(
        children: [
          const _CoachAvatar(size: 52, showOnlineDot: true),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text('Forma Coach',
                          overflow: TextOverflow.ellipsis,
                          style: formaText(
                              20, FontWeight.w800, AppColors.textPrimary)),
                    ),
                    if (u != null && u.isPremium) ...[
                      const SizedBox(width: 8),
                      const _PremiumBadge(),
                    ],
                  ],
                ),
                Text(subtitle,
                    style: formaText(14, FontWeight.w400, subtitleColor)),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Clear chat',
            onPressed: onClear,
            icon: const Icon(Icons.delete_outline_rounded,
                color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}

class _PremiumBadge extends StatelessWidget {
  const _PremiumBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text('PREMIUM',
          style: formaText(10, FontWeight.w800, AppColors.onPrimary)),
    );
  }
}

class _CoachAvatar extends StatelessWidget {
  final double size;
  final bool showOnlineDot;
  const _CoachAvatar({required this.size, this.showOnlineDot = false});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size,
            height: size,
            decoration: const BoxDecoration(
                color: AppColors.primary, shape: BoxShape.circle),
            alignment: Alignment.center,
            child: Text('AI',
                style: formaText(
                    size * 0.33, FontWeight.w800, AppColors.onPrimary)),
          ),
          if (showOnlineDot)
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.background, width: 2.5),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

String _hhmm(DateTime t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

class _Bubble extends StatelessWidget {
  final ChatMessage message;
  final double maxWidth;
  final VoidCallback? onRetry;
  const _Bubble({required this.message, required this.maxWidth, this.onRetry});

  @override
  Widget build(BuildContext context) {
    final isUser = message.isUser;
    final bubble = Container(
      constraints: BoxConstraints(maxWidth: maxWidth),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isUser ? AppColors.primary : AppColors.surface,
        borderRadius: BorderRadius.only(
          topLeft: const Radius.circular(22),
          topRight: const Radius.circular(22),
          bottomLeft: Radius.circular(isUser ? 22 : 6),
          bottomRight: Radius.circular(isUser ? 6 : 22),
        ),
        border: message.isError ? Border.all(color: AppColors.danger) : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          SelectableText(
            message.text,
            style: formaText(16, isUser ? FontWeight.w700 : FontWeight.w400,
                isUser ? AppColors.onPrimary : AppColors.textPrimary,
                h: 1.35),
          ),
          if (onRetry != null) ...[
            const SizedBox(height: 8),
            InkWell(
              onTap: onRetry,
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.refresh_rounded,
                        size: 18, color: AppColors.primary),
                    const SizedBox(width: 6),
                    Text('Tap to retry',
                        style: formaText(14, FontWeight.w700, AppColors.primary)),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );

    final stamp = Padding(
      padding: EdgeInsets.only(
          top: 4, left: isUser ? 0 : 4, right: isUser ? 4 : 0),
      child: Text(_hhmm(message.time),
          style: formaText(11, FontWeight.w400, AppColors.textMuted)),
    );

    final content = Column(
      crossAxisAlignment:
          isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [bubble, stamp],
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: isUser
          ? Align(alignment: Alignment.centerRight, child: content)
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _CoachAvatar(size: 30),
                const SizedBox(width: 8),
                Flexible(child: content),
              ],
            ),
    );
  }
}

class _TypingBubble extends StatelessWidget {
  const _TypingBubble();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          const _CoachAvatar(size: 30),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(22),
                topRight: Radius.circular(22),
                bottomLeft: Radius.circular(6),
                bottomRight: Radius.circular(22),
              ),
            ),
            child: const _TypingDots(),
          ),
        ],
      ),
    );
  }
}

/// Three dots that pulse one after the other.
class _TypingDots extends StatefulWidget {
  const _TypingDots();

  @override
  State<_TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<_TypingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < 3; i++)
              Padding(
                padding: EdgeInsets.only(right: i < 2 ? 5 : 0),
                child: Opacity(
                  opacity: 0.3 +
                      0.7 *
                          ((math.sin(2 * math.pi * (_c.value - i * 0.18)) + 1) /
                              2),
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                        color: AppColors.textMuted, shape: BoxShape.circle),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
