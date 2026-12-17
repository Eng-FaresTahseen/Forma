import '../l10n/app_locale.dart';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../utils/text_direction_utils.dart';
import 'forma_ui.dart';

/// Widest a chat bubble may be: three quarters of the screen, but never wider
/// than 520 px, so bubbles stay readable on a tablet or a phone in landscape.
double chatBubbleMaxWidth(BuildContext context) =>
    math.min(MediaQuery.of(context).size.width * 0.75, 520.0);

/// THE chat bubble. Shafeq and the Support chats both use it, so every
/// conversation in the app looks the same:
///   * mine   -> green, right, dark text
///   * theirs -> dark surface, left, light text
///   * error  -> red border, red text
///   * not sent yet -> faded; failed -> red border with "Try again"
/// [card] is an optional rich block (workout plan, nutrition plan, food
/// analysis) shown under the bubble, not inside it.
class FormaChatBubble extends StatelessWidget {
  final String text;
  final bool isUser;
  final double maxWidth;
  final bool flagged;
  final bool isError;
  final bool pending;
  final bool failed;

  /// Tapped "Try again" (shown for an error bubble or a failed message).
  final VoidCallback? onRetry;
  final Uint8List? photo;
  final bool hadPhoto;

  /// Small line above the text ("Forma support"). Optional.
  final String? sender;

  /// Small line under the bubble ("5 min ago"). Optional.
  final String? caption;
  final Widget? card;
  final List<Widget> cards;

  const FormaChatBubble({
    super.key,
    required this.text,
    required this.isUser,
    required this.maxWidth,
    this.flagged = false,
    this.isError = false,
    this.pending = false,
    this.failed = false,
    this.onRetry,
    this.photo,
    this.hadPhoto = false,
    this.sender,
    this.caption,
    this.card,
    this.cards = const [],
  });

  @override
  Widget build(BuildContext context) {
    final bad = isError || failed;
    final textColor = isUser
        ? AppColors.onPrimary
        : (isError ? AppColors.danger : AppColors.textPrimary);

    final bubble = Opacity(
      opacity: pending ? 0.6 : 1,
      child: Container(
        constraints: BoxConstraints(maxWidth: maxWidth),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        decoration: BoxDecoration(
          color: isUser ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(22),
          border: bad ? Border.all(color: AppColors.danger) : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (sender != null) ...[
              Text(
                sender!,
                style: formaText(
                  12,
                  FontWeight.w800,
                  isUser ? AppColors.onPrimary : AppColors.primary,
                ),
              ),
              const SizedBox(height: 4),
            ],
            if (photo != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.memory(
                  photo!,
                  width: maxWidth,
                  height: 160,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(height: 8),
            ] else if (hadPhoto) ...[
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.image_rounded, size: 16, color: textColor),
                  const SizedBox(width: 6),
                  Text(
                    'Photo'.tr,
                    style: formaText(13, FontWeight.w700, textColor),
                  ),
                ],
              ),
              const SizedBox(height: 6),
            ],
            if (text.trim().isNotEmpty)
              Directionality(
                textDirection: textDirectionForText(text),
                child: Text(
                  text,
                  textDirection: textDirectionForText(text),
                  textAlign: containsArabic(text)
                      ? TextAlign.right
                      : TextAlign.left,
                  softWrap: true,
                  style: formaText(
                    16,
                    isUser ? FontWeight.w700 : FontWeight.w400,
                    textColor,
                    h: 1.5,
                  ),
                ),
              ),
            if (flagged) ...[
              const SizedBox(height: 8),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.shield_outlined,
                    size: 14,
                    color: AppColors.warning,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Safety check applied'.tr,
                    style: formaText(12, FontWeight.w600, AppColors.warning),
                  ),
                ],
              ),
            ],
            if (failed) ...[
              const SizedBox(height: 8),
              Text(
                'Not sent'.tr,
                style: formaText(12, FontWeight.w700, AppColors.danger),
              ),
            ],
            if (onRetry != null) ...[
              const SizedBox(height: 8),
              GestureDetector(
                onTap: onRetry,
                child: Text(
                  'Try again'.tr,
                  style: formaText(
                    14,
                    FontWeight.w800,
                    isUser ? AppColors.onPrimary : AppColors.primary,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(
          crossAxisAlignment: isUser
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            bubble,
            if (caption != null) ...[
              const SizedBox(height: 4),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Text(
                  caption!,
                  style: formaText(11, FontWeight.w500, AppColors.textMuted),
                ),
              ),
            ],
            if (card != null || cards.isNotEmpty) ...[
              const SizedBox(height: 8),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: math.max(maxWidth, 320.0) + 40,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ?card,
                    for (var i = 0; i < cards.length; i++) ...[
                      if (card != null || i > 0) const SizedBox(height: 10),
                      cards[i],
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
