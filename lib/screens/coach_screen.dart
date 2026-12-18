
import 'package:flutter/material.dart';

import '../core/l10n/app_locale.dart';
import '../core/theme/app_colors.dart';
import '../core/utils/photo_picker.dart';
import '../core/utils/text_direction_utils.dart';
import '../core/widgets/ai_cards.dart';
import '../core/widgets/chat_bubble.dart';
import '../core/widgets/forma_ui.dart';
import '../core/widgets/shafeq_avatar.dart';
import '../models/coach_models.dart';
import '../models/ai_structured_models.dart';
import '../state/coach_controller.dart';

/// Shafeq tab (the chat with Forma's personal fitness coach). All state
/// (messages, waiting, errors, saved history) lives in
/// [CoachController]; this screen only draws it and forwards taps.
class CoachScreen extends StatefulWidget {
  final CoachController controller;
  final ValueChanged<int>? onNavTap;
  final int navIndex;

  /// Tapped image icon: returns true when the user has paid access
  /// (Pro or Max); a Free user sees the subscription popup first.
  /// Null hides the photo button.
  final Future<bool> Function()? onRequirePro;

  /// True for Pro and Max. Free users see a lock on the photo button.
  final bool hasPaidAccess;

  /// Navigation to Plans and usage, the FAQ and Contact support.
  final VoidCallback? onOpenPlans;
  final VoidCallback? onOpenFaq;
  final VoidCallback? onOpenSupport;

  /// One-tap questions answered on the phone with a plan / targets card.
  final List<CoachShortcut> shortcuts;

  const CoachScreen({
    super.key,
    required this.controller,
    this.onRequirePro,
    this.hasPaidAccess = true,
    this.onOpenPlans,
    this.onOpenFaq,
    this.onOpenSupport,
    this.shortcuts = const [],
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
  bool _composerRtl = AppLocale.isArabic;

  /// (chip label, the request, response type): the AI answers with a card.
  static const _planPrompts = [
    (
      'AI workout plan',
      'Create a workout plan for me based on my goal and experience.',
      'WORKOUT_PLAN',
    ),
    (
      'AI meal plan',
      'Create a daily nutrition plan for me based on my goal.',
      'NUTRITION_PLAN',
    ),
  ];

  /// (chip label, the question that is sent)
  static const _quickPrompts = [
    (
      'Plan my week',
      'Plan my training week based on my current plan and goal.',
    ),
    ('Dinner idea', 'Suggest a dinner that fits my remaining macros today.'),
    ('Last workout', 'Review my last workout and tell me what to improve.'),
    (
      'My progress',
      'How is my progress going and what should I focus on next?',
    ),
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

    if (t == null) return 'tomorrow'.tr;

    final hh = t.hour.toString().padLeft(2, '0');
    final mm = t.minute.toString().padLeft(2, '0');

    return l10n('at $hh:$mm', 'عند $hh:$mm');
  }

  void _send([String? preset, String? responseType]) {
    final text = (preset ?? _text.text).trim();
    final photo = preset == null ? _photo : null;

    if (text.isEmpty && photo == null) return;

    final c = widget.controller;

    if (photo != null && c.photoBlocked) return;

    if (photo == null) {
      final locked = switch (responseType?.toUpperCase()) {
        'WORKOUT_PLAN' => c.workoutPlanBlocked,
        'NUTRITION_PLAN' => c.nutritionPlanBlocked,
        _ => c.chatBlocked,
      };

      if (locked) return;
    }

    _text.clear();

    setState(() {
      _photo = null;
      _composerRtl = AppLocale.isArabic;
    });

    widget.controller.send(
      text,
      photo: photo?.bytes,
      responseType: responseType,
    );
  }

  /// Free users see the existing upgrade flow. Paid users are checked against
  /// FOOD_IMAGE entitlement and the separate daily photo-analysis allowance.
  Future<void> _pickPhoto() async {
    final gate = widget.onRequirePro;
    final c = widget.controller;

    if (gate == null || c.waiting) return;

    if (!widget.hasPaidAccess && !await gate()) return;
    if (!mounted) return;

    await c.refreshUsage();
    final photoUsage = await c.refreshPhotoUsage();

    if (!mounted) return;

    if (!c.canAnalyzeFoodImage) {
      final message = !c.canUseFoodImage
          ? 'Meal photo analysis is not enabled for your current plan.'
          : 'Your monthly AI allowance has been used up.';

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );

      return;
    }

    if (photoUsage?.exhausted == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("You have used today's meal photo analyses.".tr),
        ),
      );

      return;
    }

    final photo = await pickMealPhoto(context);

    if (photo == null || !mounted) return;

    setState(() => _photo = photo);
  }

  Future<void> _confirmClear() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Clear this chat?'.tr),
        content: Text(
          'The conversation will be removed from this phone. Your workouts '
          'and meals are not affected.'.tr,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text('Cancel'.tr),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text('Clear'.tr),
          ),
        ],
      ),
    );

    if (ok == true) await widget.controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    final keyboardOpen = MediaQuery.of(context).viewInsets.bottom > 0;
    final maxBubble = chatBubbleMaxWidth(context);

    return FormaScaffold(
      ribbons: 0.45,
      bottom: keyboardOpen
          ? null
          : FormaBottomNav(
              currentIndex: widget.navIndex,
              onTap: widget.onNavTap,
            ),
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
                    const ShafeqAvatar(size: 52, glow: true),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Shafeq'.tr,
                            style: formaText(
                              20,
                              FontWeight.w800,
                              AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            switch (c.availability) {
                              CoachAvailability.unavailable =>
                                'Not available right now'.tr,
                              CoachAvailability.unknown =>
                                "Can't check the coach right now".tr,
                              _ => 'Forma fitness coach'.tr,
                            },
                            style: formaText(
                              14,
                              FontWeight.w400,
                              c.availability == null ||
                                      c.availability ==
                                          CoachAvailability.available
                                  ? AppColors.textMuted
                                  : AppColors.warning,
                            ),
                          ),
                          if (c.usage != null)
                            GestureDetector(
                              onTap: widget.onOpenPlans,
                              child: Text(
                                !c.canUseCoach
                                    ? 'AI chat is not enabled for your plan'.tr
                                    : c.monthlyChatBlocked
                                        ? 'Monthly AI allowance reached'.tr
                                        : c.dailyChatBlocked
                                            ? l10n(
                                                'Daily AI limit reached. Resets ${_resetText(c.usage!)}',
                                                'تم بلوغ حد الذكاء الاصطناعي اليومي. يتجدد ${_resetText(c.usage!)}',
                                              )
                                            : l10n(
                                                'Daily AI allowance: ${c.usage!.percentLeft}% left',
                                                'رصيد الذكاء الاصطناعي اليومي: متبقٍ ${c.usage!.percentLeft}%',
                                              ),
                                style: formaText(
                                  12,
                                  FontWeight.w500,
                                  c.chatBlocked || c.usage!.low
                                      ? AppColors.warning
                                      : AppColors.textMuted,
                                ),
                              ),
                            ),
                          if (c.photoUsage != null)
                            GestureDetector(
                              onTap: widget.onOpenPlans,
                              child: Text(
                                c.photoBlocked
                                    ? (!c.canUseFoodImage
                                        ? 'Meal photos are not enabled for your plan'.tr
                                        : c.monthlyChatBlocked
                                            ? 'Monthly AI allowance reached'.tr
                                            : 'Meal photo limit reached today'.tr)
                                    : 'Meal photos: ${c.photoUsage!.remaining} left today'.tr,
                                style: formaText(
                                  12,
                                  FontWeight.w500,
                                  c.photoBlocked
                                      ? AppColors.warning
                                      : AppColors.textMuted,
                                ),
                              ),
                            ),
                          if (c.chatBlocked &&
                              !widget.hasPaidAccess &&
                              widget.onOpenPlans != null)
                            GestureDetector(
                              onTap: widget.onOpenPlans,
                              child: Text(
                                'Upgrade for a bigger allowance'.tr,
                                style: formaText(
                                  12,
                                  FontWeight.w800,
                                  AppColors.primary,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (widget.onOpenPlans != null ||
                        widget.onOpenFaq != null ||
                        widget.onOpenSupport != null)
                      PopupMenuButton<String>(
                        tooltip: 'Plans, help and support'.tr,
                        icon: const Icon(
                          Icons.help_outline_rounded,
                          color: AppColors.textMuted,
                        ),
                        color: AppColors.surfaceHigh,
                        onSelected: (v) {
                          switch (v) {
                            case 'plans':
                              widget.onOpenPlans?.call();
                            case 'faq':
                              widget.onOpenFaq?.call();
                            case 'support':
                              widget.onOpenSupport?.call();
                          }
                        },
                        itemBuilder: (_) => [
                          if (widget.onOpenPlans != null)
                            PopupMenuItem(
                              value: 'plans',
                              child: Text('Plans and usage'.tr),
                            ),
                          if (widget.onOpenFaq != null)
                            PopupMenuItem(
                              value: 'faq',
                              child: Text('Help & FAQ'.tr),
                            ),
                          if (widget.onOpenSupport != null)
                            PopupMenuItem(
                              value: 'support',
                              child: Text('Contact support'.tr),
                            ),
                        ],
                      ),
                    IconButton(
                      tooltip: 'Clear chat'.tr,
                      onPressed: msgs.length > 1 && !c.waiting
                          ? _confirmClear
                          : null,
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        color: AppColors.textMuted,
                      ),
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
                      return FormaChatBubble(
                        text: 'Shafeq is typing...'.tr,
                        isUser: false,
                        maxWidth: 200,
                      );
                    }

                    final m = msgs[i];
                    final isLast = i == msgs.length - 1;

                    final structured = m.structuredBlocks.isNotEmpty
                        ? m.structuredBlocks
                        : (m.structured == null
                            ? const []
                            : [m.structured!]);

                    return FormaChatBubble(
                      cards: [
                        for (final reply in structured)
                          AiStructuredView(
                            reply: reply,
                            onApplyWorkoutAction: (id) =>
                                c.applyWorkoutAction(id),
                            onRejectWorkoutAction: (id) =>
                                c.rejectWorkoutAction(id),
                            busyActionId: c.busyWorkoutActionId,
                            workoutActionError: reply is AiWorkoutPlanReply &&
                                    reply.action != null
                                ? c.workoutActionError(reply.action!.id)
                                : null,
                          ),
                      ],
                      text: m.text,
                      isUser: m.isUser,
                      maxWidth: maxBubble,
                      flagged: m.flagged,
                      isError: m.isError,
                      onRetry: m.isError && isLast && c.canRetry
                          ? c.retry
                          : null,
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
                  itemCount:
                      widget.shortcuts.length +
                      _planPrompts.length +
                      _quickPrompts.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, i) {
                    // Shortcuts are answered on the phone: no AI allowance used.
                    if (i < widget.shortcuts.length) {
                      final s = widget.shortcuts[i];

                      return ActionChip(
                        avatar: const Icon(
                          Icons.bolt_rounded,
                          size: 16,
                          color: AppColors.primary,
                        ),
                        label: Text(s.label),
                        onPressed: c.waiting ? null : () => c.showShortcut(s),
                      );
                    }

                    final pi = i - widget.shortcuts.length;

                    if (pi < _planPrompts.length) {
                      final p = _planPrompts[pi];

                      return ActionChip(
                        avatar: const Icon(
                          Icons.auto_awesome_rounded,
                          size: 16,
                          color: AppColors.primary,
                        ),
                        label: Text(p.$1.tr),
                        onPressed:
                            c.waiting ||
                                    (p.$3 == 'WORKOUT_PLAN'
                                        ? c.workoutPlanBlocked
                                        : c.nutritionPlanBlocked)
                                ? null
                                : () => _send(p.$2.tr, p.$3),
                      );
                    }

                    final q = _quickPrompts[pi - _planPrompts.length];

                    return ActionChip(
                      label: Text(q.$1.tr),
                      onPressed: c.waiting || c.chatBlocked
                          ? null
                          : () => _send(q.$2.tr),
                    );
                  },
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
                          child: Image.memory(
                            _photo!.bytes,
                            width: 84,
                            height: 84,
                            fit: BoxFit.cover,
                          ),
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
                                child: Icon(
                                  Icons.close_rounded,
                                  size: 14,
                                  color: Colors.white,
                                ),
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
                    widget.onRequirePro != null ? 6 : 22,
                    6,
                    6,
                    6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(32),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      if (widget.onRequirePro != null)
                        IconButton(
                          tooltip: widget.hasPaidAccess
                              ? 'Add a photo of your meal'.tr
                              : 'Meal photos are a Pro feature'.tr,
                          onPressed: c.waiting ? null : _pickPhoto,
                          icon: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Icon(
                                Icons.image_rounded,
                                color: _photo != null
                                    ? AppColors.primary
                                    : AppColors.textMuted,
                              ),
                              if (!widget.hasPaidAccess)
                                const Positioned(
                                  right: -4,
                                  bottom: -3,
                                  child: Icon(
                                    Icons.lock_rounded,
                                    size: 12,
                                    color: AppColors.primary,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      Expanded(
                        child: TextField(
                          controller: _text,
                          textDirection: _composerRtl
                              ? TextDirection.rtl
                              : TextDirection.ltr,
                          textAlign: _composerRtl
                              ? TextAlign.right
                              : TextAlign.left,
                          onChanged: (value) {
                            final rtl = value.trim().isEmpty
                                ? AppLocale.isArabic
                                : containsArabic(value);

                            if (rtl != _composerRtl) {
                              setState(() => _composerRtl = rtl);
                            }
                          },
                          maxLength: 2000,
                          style: formaText(
                            16,
                            FontWeight.w500,
                            AppColors.textPrimary,
                          ),
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => _send(),
                          decoration: InputDecoration(
                            hintText: _photo != null
                                ? 'Add a note (optional)...'.tr
                                : 'Ask Shafeq...'.tr,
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
                          onTap: c.waiting ||
                                  (_photo != null
                                      ? c.photoBlocked
                                      : c.chatBlocked)
                              ? null
                              : _send,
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

              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  'AI tips are general guidance, not medical advice.'.tr,
                  style: formaText(
                    12,
                    FontWeight.w400,
                    AppColors.textMuted,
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
