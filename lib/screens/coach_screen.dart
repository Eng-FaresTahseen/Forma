import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/widgets/forma_ui.dart';

class ChatMessage {
  final String text;
  final bool isUser;
  const ChatMessage(this.text, {required this.isUser});
}

class CoachScreen extends StatefulWidget {
  final Future<String> Function(String message)? onAskCoach;
  final ValueChanged<int>? onNavTap;
  final int navIndex;

  const CoachScreen({
    super.key,
    this.onAskCoach,
    this.onNavTap,
    this.navIndex = 2,
  });

  @override
  State<CoachScreen> createState() => _CoachScreenState();
}

class _CoachScreenState extends State<CoachScreen> {
  final _controller = TextEditingController();
  final _scroll = ScrollController();
  bool _waiting = false;

  final List<ChatMessage> _messages = [
    const ChatMessage(
        'Hi Alex! You hit every session last week. Ready to raise your bench weight today?',
        isUser: false),
    const ChatMessage('The bench is taken. What can I do instead?', isUser: true),
    const ChatMessage(
        'Great options for chest: Dumbbell Press, Machine Chest Press or Push-ups. '
        'Dumbbell Press is the closest. Try 3 x 10.',
        isUser: false),
    const ChatMessage('How much protein do I need today?', isUser: true),
    const ChatMessage(
        'Your target is 150 g and you are at 112 g. One chicken meal or a shake closes the gap.',
        isUser: false),
  ];

  static const _quickPrompts = ['Plan my week', 'Suggest a meal', 'Check my form'];

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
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

  Future<void> _send([String? preset]) async {
    final text = (preset ?? _controller.text).trim();
    if (text.isEmpty || _waiting) return;

    setState(() {
      _messages.add(ChatMessage(text, isUser: true));
      _controller.clear();
      _waiting = true;
    });
    _scrollToBottom();

    String reply;
    try {
      reply = widget.onAskCoach != null
          ? await widget.onAskCoach!(text)
          : await Future.delayed(
              const Duration(milliseconds: 700),
              () => 'Got it! (Placeholder reply. Connect the AI backend to get real answers.)',
            );
    } catch (_) {
      reply = 'Sorry, I could not reach the coach. Please try again.';
    }

    if (!mounted) return;
    setState(() {
      _messages.add(ChatMessage(reply, isUser: false));
      _waiting = false;
    });
    _scrollToBottom();
  }

  @override
  Widget build(BuildContext context) {
    final keyboardOpen = MediaQuery.of(context).viewInsets.bottom > 0;
    final maxBubble = MediaQuery.of(context).size.width * 0.75;

    return FormaScaffold(
      bottom: keyboardOpen
          ? null
          : FormaBottomNav(currentIndex: widget.navIndex, onTap: widget.onNavTap),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: const BoxDecoration(
                      color: AppColors.primary, shape: BoxShape.circle),
                  alignment: Alignment.center,
                  child: Text('AI',
                      style: formaText(17, FontWeight.w800, AppColors.onPrimary)),
                ),
                const SizedBox(width: 14),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Forma Coach',
                        style: formaText(20, FontWeight.w800, AppColors.textPrimary)),
                    Text('Online',
                        style: formaText(14, FontWeight.w400, AppColors.textMuted)),
                  ],
                ),
              ],
            ),
          ),

          Expanded(
            child: ListView.builder(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              itemCount: _messages.length + (_waiting ? 1 : 0),
              itemBuilder: (context, i) {
                if (i == _messages.length) {
                  return const _Bubble(text: 'Typing...', isUser: false, maxWidth: 200);
                }
                final m = _messages[i];
                return _Bubble(text: m.text, isUser: m.isUser, maxWidth: maxBubble);
              },
            ),
          ),

          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: _quickPrompts.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, i) => ActionChip(
                label: Text(_quickPrompts[i],
                    style: formaText(14, FontWeight.w700, AppColors.textPrimary)),
                backgroundColor: const Color(0xFF1B1D20),
                side: const BorderSide(color: AppColors.border),
                shape: const StadiumBorder(),
                onPressed: () => _send(_quickPrompts[i]),
              ),
            ),
          ),
          const SizedBox(height: 8),

          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Container(
              padding: const EdgeInsets.fromLTRB(22, 6, 6, 6),
              decoration: BoxDecoration(
                color: const Color(0xFF1B1D20),
                borderRadius: BorderRadius.circular(32),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      style: formaText(16, FontWeight.w500, AppColors.textPrimary),
                      cursorColor: AppColors.primary,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: InputDecoration(
                        hintText: 'Ask your coach...',
                        hintStyle:
                            formaText(16, FontWeight.w400, AppColors.textMuted),
                        border: InputBorder.none,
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
                        child: Icon(Icons.chevron_right_rounded,
                            color: AppColors.onPrimary, size: 30),
                      ),
                    ),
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

class _Bubble extends StatelessWidget {
  final String text;
  final bool isUser;
  final double maxWidth;
  const _Bubble({required this.text, required this.isUser, required this.maxWidth});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        constraints: BoxConstraints(maxWidth: maxWidth),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        decoration: BoxDecoration(
          color: isUser ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Text(
          text,
          style: formaText(16, isUser ? FontWeight.w700 : FontWeight.w400,
              isUser ? AppColors.onPrimary : AppColors.textPrimary,
              h: 1.35),
        ),
      ),
    );
  }
}
