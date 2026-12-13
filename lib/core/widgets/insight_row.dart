import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../utils/progress_insights.dart';
import 'forma_ui.dart';

/// One insight line: tone-colored icon, title and message. Shared by
/// Progress and Workouts so both read the same.
class InsightRow extends StatelessWidget {
  final Insight insight;
  const InsightRow({super.key, required this.insight});

  @override
  Widget build(BuildContext context) {
    final Color fg;
    final Color bg;
    switch (insight.tone) {
      case InsightTone.good:
        fg = AppColors.primary;
        bg = AppColors.primaryGlow;
      case InsightTone.watch:
        fg = AppColors.warning;
        bg = AppColors.warning.withValues(alpha: 0.16);
      case InsightTone.info:
        fg = AppColors.textPrimary;
        bg = AppColors.surfaceHigh;
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
          child: Icon(insight.icon, color: fg, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                insight.title,
                style: formaText(17, FontWeight.w800, AppColors.textPrimary),
              ),
              const SizedBox(height: 2),
              Text(
                insight.message,
                style: formaText(
                  15,
                  FontWeight.w400,
                  AppColors.textMuted,
                  h: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
