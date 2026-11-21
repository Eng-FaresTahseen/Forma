import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/widgets/forma_ui.dart';

enum DayStatus { done, today, none }

class TrainPlanItem {
  final String title;
  final String subtitle;
  final String day;
  const TrainPlanItem(this.title, this.subtitle, this.day);
}

/// Design page 9: Train tab.
class TrainScreen extends StatefulWidget {
  final List<DayStatus> week;
  final String todayTitle;
  final String todaySubtitle;
  final List<TrainPlanItem> plan;
  final List<String> categories;
  final VoidCallback? onOpenWorkout;
  final ValueChanged<TrainPlanItem>? onPlanTap;
  final ValueChanged<String>? onCategoryChanged;
  final ValueChanged<int>? onNavTap;
  final int navIndex;

  const TrainScreen({
    super.key,
    this.week = const [
      DayStatus.done,
      DayStatus.done,
      DayStatus.none,
      DayStatus.done,
      DayStatus.today,
      DayStatus.none,
      DayStatus.none,
    ],
    this.todayTitle = 'Push Day',
    this.todaySubtitle = 'Chest, shoulders, triceps · 55 min',
    this.plan = const [
      TrainPlanItem('Pull Day', 'Back and biceps', 'Wed'),
      TrainPlanItem('Leg Day', 'Quads, hamstrings, glutes', 'Fri'),
      TrainPlanItem('Upper Body', 'Chest, back, arms', 'Sat'),
    ],
    this.categories = const ['Strength', 'Hypertrophy', 'Cardio', 'Mobility'],
    this.onOpenWorkout,
    this.onPlanTap,
    this.onCategoryChanged,
    this.onNavTap,
    this.navIndex = 1,
  });

  @override
  State<TrainScreen> createState() => _TrainScreenState();
}

class _TrainScreenState extends State<TrainScreen> {
  int _category = 0;

  static const _letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context) {
    return FormaScaffold(
      bottom: FormaBottomNav(
          currentIndex: widget.navIndex, onTap: widget.onNavTap),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
        children: [
          Text('Train',
              style: formaText(36, FontWeight.w800, AppColors.textPrimary,
                  ls: -0.5)),
          const SizedBox(height: 14),

          // Week tracker
          FormaPanel(
            padding: const EdgeInsets.fromLTRB(14, 18, 14, 16),
            child: Row(
              children: [
                for (var i = 0; i < 7; i++)
                  Expanded(
                    child: Column(
                      children: [
                        Text(_letters[i],
                            style: formaText(
                                16, FontWeight.w400, AppColors.textMuted)),
                        const SizedBox(height: 10),
                        _DayDot(
                            status: i < widget.week.length
                                ? widget.week[i]
                                : DayStatus.none),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Today
          FormaPanel(
            highlighted: true,
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('TODAY',
                    style: formaText(13, FontWeight.w700, AppColors.textMuted,
                        ls: 1.2)),
                const SizedBox(height: 8),
                Text(widget.todayTitle,
                    style:
                        formaText(30, FontWeight.w800, AppColors.textPrimary)),
                const SizedBox(height: 4),
                Text(widget.todaySubtitle,
                    style: formaText(16, FontWeight.w400, AppColors.textMuted)),
                const SizedBox(height: 18),
                FormaPrimaryButton(
                    label: 'Open workout', onTap: widget.onOpenWorkout),
              ],
            ),
          ),
          const SizedBox(height: 22),

          // My plan
          Row(
            children: [
              Expanded(
                child: Text('My plan',
                    style: formaText(22, FontWeight.w800, AppColors.textPrimary)),
              ),
              Text('${widget.plan.length} days',
                  style: formaText(16, FontWeight.w400, AppColors.textMuted)),
            ],
          ),
          const SizedBox(height: 12),
          for (final d in widget.plan) ...[
            _PlanTile(day: d, onTap: () => widget.onPlanTap?.call(d)),
            const SizedBox(height: 12),
          ],
          const SizedBox(height: 8),

          // Browse
          Text('Browse',
              style: formaText(22, FontWeight.w800, AppColors.textPrimary)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (var i = 0; i < widget.categories.length; i++)
                Material(
                  color: i == _category ? AppColors.primary : AppColors.surface,
                  shape: const StadiumBorder(),
                  child: InkWell(
                    customBorder: const StadiumBorder(),
                    onTap: () {
                      setState(() => _category = i);
                      widget.onCategoryChanged?.call(widget.categories[i]);
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 22, vertical: 17),
                      child: Text(widget.categories[i],
                          style: formaText(
                              16,
                              FontWeight.w800,
                              i == _category
                                  ? AppColors.onPrimary
                                  : AppColors.textPrimary)),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class _DayDot extends StatelessWidget {
  final DayStatus status;
  const _DayDot({required this.status});

  @override
  Widget build(BuildContext context) {
    switch (status) {
      case DayStatus.done:
        return Container(
          width: 40,
          height: 40,
          decoration: const BoxDecoration(
              color: AppColors.primary, shape: BoxShape.circle),
          child: const Icon(Icons.check_rounded,
              color: AppColors.onPrimary, size: 22),
        );
      case DayStatus.today:
        return Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppColors.surfaceHigh,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.primary, width: 2),
          ),
        );
      case DayStatus.none:
        return Container(
          width: 40,
          height: 40,
          decoration: const BoxDecoration(
              color: AppColors.surfaceHigh, shape: BoxShape.circle),
        );
    }
  }
}

class _PlanTile extends StatelessWidget {
  final TrainPlanItem day;
  final VoidCallback? onTap;
  const _PlanTile({required this.day, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: FormaPanel(
          padding: const EdgeInsets.fromLTRB(16, 16, 18, 16),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: AppColors.surfaceHigh,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(Icons.fitness_center,
                    color: AppColors.primary, size: 22),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(day.title,
                        style: formaText(
                            20, FontWeight.w800, AppColors.textPrimary)),
                    const SizedBox(height: 2),
                    Text(day.subtitle,
                        style: formaText(
                            15, FontWeight.w400, AppColors.textMuted)),
                  ],
                ),
              ),
              Text(day.day,
                  style: formaText(16, FontWeight.w400, AppColors.textMuted)),
            ],
          ),
        ),
      ),
    );
  }
}
