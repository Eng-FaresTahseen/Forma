import 'package:flutter/material.dart';

import '../core/l10n/app_locale.dart';
import '../core/theme/app_colors.dart';
import '../core/widgets/forma_ui.dart';

class WorkoutExercise {
  final String name;
  final String muscle;
  final String setsReps;
  const WorkoutExercise(this.name, this.muscle, this.setsReps);
}

/// Design page 10: today's workout overview.
class TodayWorkoutScreen extends StatelessWidget {
  final String dayTitle;
  final String heading;
  final String time;
  final String sets;
  final List<WorkoutExercise> exercises;
  final VoidCallback? onBack;
  final VoidCallback? onStart;
  final ValueChanged<WorkoutExercise>? onExerciseTap;

  const TodayWorkoutScreen({
    super.key,
    this.dayTitle = 'Push Day',
    this.heading = 'Chest and Triceps',
    this.time = '55 min',
    this.sets = '18',
    this.exercises = const [
      WorkoutExercise('Barbell Bench Press', 'Chest · Triceps', '4 x 8'),
      WorkoutExercise('Incline Dumbbell Press', 'Upper chest', '3 x 10'),
      WorkoutExercise('Cable Fly', 'Chest', '3 x 12'),
      WorkoutExercise('Overhead Press', 'Shoulders', '3 x 8'),
      WorkoutExercise('Triceps Pushdown', 'Triceps', '3 x 12'),
      WorkoutExercise('Lateral Raise', 'Side delts', '2 x 15'),
    ],
    this.onBack,
    this.onStart,
    this.onExerciseTap,
  });

  @override
  Widget build(BuildContext context) {
    return FormaScaffold(
      body: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                FormaSquareIconButton(
                  icon: Icons.arrow_back_ios_new_rounded,
                  onTap: onBack ?? () => Navigator.maybePop(context),
                ),
                Text(
                  dayTitle.tr,
                  style: formaText(16, FontWeight.w400, AppColors.textMuted),
                ),
              ],
            ),
            const SizedBox(height: 22),
            Text(
              "TODAY'S WORKOUT".tr,
              style: formaText(
                13,
                FontWeight.w700,
                AppColors.textMuted,
                ls: 1.2,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              heading.tr,
              style: formaText(
                36,
                FontWeight.w800,
                AppColors.textPrimary,
                ls: -0.5,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _StatCard(label: 'TIME', value: time),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _StatCard(label: 'SETS', value: sets),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Expanded(
              child: ListView.separated(
                padding: EdgeInsets.zero,
                itemCount: exercises.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (_, i) => _ExerciseRow(
                  exercise: exercises[i],
                  onTap: () => onExerciseTap?.call(exercises[i]),
                ),
              ),
            ),
            const SizedBox(height: 16),
            FormaPrimaryButton(label: 'Start workout', onTap: onStart),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  const _StatCard({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return FormaPanel(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.tr,
            style: formaText(12, FontWeight.w700, AppColors.textMuted, ls: 1.2),
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: formaText(30, FontWeight.w800, AppColors.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}

class _ExerciseRow extends StatelessWidget {
  final WorkoutExercise exercise;
  final VoidCallback? onTap;
  const _ExerciseRow({required this.exercise, this.onTap});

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
                child: const Icon(
                  Icons.fitness_center,
                  color: AppColors.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      exercise.name,
                      style: formaText(
                        18,
                        FontWeight.w800,
                        AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      exercise.muscle.tr,
                      style: formaText(
                        15,
                        FontWeight.w400,
                        AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                exercise.setsReps,
                style: formaText(16, FontWeight.w600, AppColors.textMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
