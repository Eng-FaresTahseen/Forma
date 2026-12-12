import 'dart:typed_data';

import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/utils/photo_picker.dart';
import '../core/widgets/forma_ui.dart';
import '../models/coach_models.dart';
import '../state/coach_controller.dart';

/// AI Chat tab. All state (messages, waiting, errors, saved history) lives in
/// [CoachController]; this screen only draws it and forwards taps.
class CoachScreen extends StatefulWidget {
  final CoachController controller;
  final ValueChanged<int>? onNavTap;
  final int navIndex;

  /// Opens More > AI key (shown when the daily limit is reached).
  final VoidCallback? onOpenAiKey;

  /// Tapped image icon: returns true when the user is Premium (or just became
  /// Premium); a Free user sees the subscription popup first. Null hides the
  /// photo button.
  final Future<bool> Function()? onRequirePremium;

  const CoachScreen({
    super.key,
    required this.controller,
    this.onOpenAiKey,
    this.onRequirePremium,
    this.onNavTap,
    this.navIndex = FormaBottomNav.coachIndex,
  });

  @override
  State<CoachScreen> createState() => _CoachScreenState();
}

class _CoachScreenState extends State<CoachScreen> {
  final _text = TextEditingController();
  final _scroll = ScrollController();
  int _shown = 0;
  MealPhoto? _photo;

  /// (chip label, the question that is sent)
  static const _quickPrompts = [
    ('Plan my week', 'Plan my training week based on my current plan and goal.'),
    ('Dinner idea', 'Suggest a dinner that fits my remaining macros today.'),
    ('Last workout', 'Review my last workout and tell me what to improve.'),
    ('My progress', 'How is my progress going and what should I focus on next?'),
  ];

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onChange);
  }

  @override
  void didUpdateWidget(CoachScreen old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller.removeListener(_onChange);
      widget.controller.addListener(_onChange);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onChange);
    _text.dispose();
    _scroll.dispose();
    super.dispose();
  }

  /// Scroll down when a bubble (or the "typing" bubble) appears.
  void _onChange() {
    final c = widget.controller;
    final count = c.messages.length + (c.waiting ? 1 : 0);
    if (count == _shown) return;
    _shown = count;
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

  /// "at 02:00" for the moment the allowance resets (local time).
  String _resetText(AiUsage u) {
    final t = u.resetsAt;
    if (t == null) return 'tomorrow';
    final hh = t.hour.toString().padLeft(2, '0');
    final mm = t.minute.toString().padLeft(2, '0');
    return 'at $hh:$mm';
  }

  void _send([String? preset]) {
    final text = (preset ?? _text.text).trim();
    final photo = preset == null ? _photo : null;
    if (text.isEmpty && photo == null) return;
    _text.clear();
    setState(() => _photo = null);
    widget.controller.send(text, photo: photo?.bytes);
  }

  /// The image icon: Free users get the subscription popup, Premium users
  /// pick a photo that waits above the text box until they tap send.
  Future<void> _pickPhoto() async {
    final gate = widget.onRequirePremium;
    final c = widget.controller;
    if (gate == null || c.waiting || c.blocked) return;
    if (!await gate() || !mounted) return;
    final photo = await pickMealPhoto(context);
    if (photo == null || !mounted) return;
    setState(() => _photo = photo);
  }

  Future<void> _confirmClear() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Clear this chat?'),
        content: const Text(
            'The conversation will be removed from this phone. Your workouts '
            'and meals are not affected.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Clear')),
        ],
      ),
    );
    if (ok == true) await widget.controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    final keyboardOpen = MediaQuery.of(context).viewInsets.bottom > 0;
    final maxBubble = MediaQuery.of(context).size.width * 0.75;

    return FormaScaffold(
      bottom: keyboardOpen
          ? null
          : FormaBottomNav(currentIndex: widget.navIndex, onTap: widget.onNavTap),
      body: ListenableBuilder(
        listenable: widget.controller,
        builder: (context, _) {
          final c = widget.controller;
          final msgs = c.messages;
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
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
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Forma Coach',
                              style: formaText(20, FontWeight.w800, AppColors.textPrimary)),
                          Text(c.available ? 'Online' : 'Not available right now',
                              style: formaText(
                                  14,
                                  FontWeight.w400,
                                  c.available ? AppColors.textMuted : AppColors.warning)),
                          if (c.usage != null)
                            Text(
                                c.usage!.usingOwnKey
                                    ? 'Using your own Gemini key'
                                    : c.blocked
                                        ? 'Daily AI limit reached. Resets ${_resetText(c.usage!)}'
                                        : 'Daily AI allowance: ${c.usage!.percentLeft}% left',
                                style: formaText(
                                    12,
                                    FontWeight.w500,
                                    c.usage!.low && !c.usage!.usingOwnKey
                                        ? AppColors.warning
                                        : AppColors.textMuted)),
                          if (c.blocked && widget.onOpenAiKey != null)
                            GestureDetector(
                              onTap: widget.onOpenAiKey,
                              child: Text('Use your own key to keep going',
                                  style: formaText(
                                      12, FontWeight.w800, AppColors.primary)),
                            ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Clear chat',
                      onPressed: msgs.length > 1 && !c.waiting ? _confirmClear : null,
                      icon: const Icon(Icons.delete_outline_rounded,
                          color: AppColors.textMuted),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: ListView.builder(
                  controller: _scroll,
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                  itemCount: msgs.length + (c.waiting ? 1 : 0),
                  itemBuilder: (context, i) {
                    if (i == msgs.length) {
                      return const _Bubble(
                          text: 'Typing...', isUser: false, maxWidth: 200);
                    }
                    final m = msgs[i];
                    final isLast = i == msgs.length - 1;
                    return _Bubble(
                      text: m.text,
                      isUser: m.isUser,
                      maxWidth: maxBubble,
                      flagged: m.flagged,
                      isError: m.isError,
                      onRetry: m.isError && isLast && c.canRetry ? c.retry : null,
                      photo: m.photo,
                      hadPhoto: m.hadPhoto,
                    );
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
                    label: Text(_quickPrompts[i].$1),
                    onPressed: c.waiting || c.blocked
                        ? null
                        : () => _send(_quickPrompts[i].$2),
                  ),
                ),
              ),
              const SizedBox(height: 8),

              if (_photo != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image.memory(_photo!.bytes,
                              width: 84, height: 84, fit: BoxFit.cover),
                        ),
                        Positioned(
                          top: 4,
                          right: 4,
                          child: Material(
                            color: Colors.black54,
                            shape: const CircleBorder(),
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: () => setState(() => _photo = null),
                              child: const Padding(
                                padding: EdgeInsets.all(4),
                                child: Icon(Icons.close_rounded,
                                    size: 14, color: Colors.white),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                child: Container(
                  padding: EdgeInsets.fromLTRB(
                      widget.onRequirePremium != null ? 6 : 22, 6, 6, 6),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(32),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      if (widget.onRequirePremium != null)
                        IconButton(
                          tooltip: 'Add a photo of your meal',
                          onPressed: c.waiting || c.blocked ? null : _pickPhoto,
                          icon: Icon(Icons.image_rounded,
                              color: _photo != null
                                  ? AppColors.primary
                                  : AppColors.textMuted),
                        ),
                      Expanded(
                        child: TextField(
                          controller: _text,
                          maxLength: 2000,
                          style: formaText(16, FontWeight.w500, AppColors.textPrimary),
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => _send(),
                          decoration: InputDecoration(
                            hintText: _photo != null
                                ? 'Add a note (optional)...'
                                : 'Ask your coach...',
                            hintStyle:
                                formaText(16, FontWeight.w400, AppColors.textMuted),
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
                          onTap: c.waiting || c.blocked ? null : _send,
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
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                    'AI tips are general guidance, not medical advice.',
                    style: formaText(12, FontWeight.w400, AppColors.textMuted)),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  final String text;
  final bool isUser;
  final double maxWidth;
  final bool flagged;
  final bool isError;
  final VoidCallback? onRetry;
  final Uint8List? photo;
  final bool hadPhoto;
  const _Bubble({
    required this.text,
    required this.isUser,
    required this.maxWidth,
    this.flagged = false,
    this.isError = false,
    this.onRetry,
    this.photo,
    this.hadPhoto = false,
  });

  @override
  Widget build(BuildContext context) {
    final textColor = isUser
        ? AppColors.onPrimary
        : (isError ? AppColors.danger : AppColors.textPrimary);
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        constraints: BoxConstraints(maxWidth: maxWidth),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        decoration: BoxDecoration(
          color: isUser ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(22),
          border: isError ? Border.all(color: AppColors.danger) : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (photo != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.memory(photo!,
                    width: maxWidth, height: 160, fit: BoxFit.cover),
              ),
              const SizedBox(height: 8),
            ] else if (hadPhoto) ...[
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.image_rounded, size: 16, color: textColor),
                  const SizedBox(width: 6),
                  Text('Photo',
                      style: formaText(13, FontWeight.w700, textColor)),
                ],
              ),
              const SizedBox(height: 6),
            ],
            Text(
              text,
              style: formaText(16, isUser ? FontWeight.w700 : FontWeight.w400,
                  textColor,
                  h: 1.35),
            ),
            if (flagged) ...[
              const SizedBox(height: 8),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.shield_outlined,
                      size: 14, color: AppColors.warning),
                  const SizedBox(width: 6),
                  Text('Safety check applied',
                      style: formaText(12, FontWeight.w600, AppColors.warning)),
                ],
              ),
            ],
            if (onRetry != null) ...[
              const SizedBox(height: 8),
              GestureDetector(
                onTap: onRetry,
                child: Text('Try again',
                    style: formaText(14, FontWeight.w800, AppColors.primary)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
