import 'dart:async';
import 'dart:typed_data';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/l10n/app_locale.dart';
import '../core/theme/app_colors.dart';
import '../core/utils/greeting.dart';
import '../core/utils/reminders.dart';
import '../core/widgets/forma_ui.dart';
import '../core/widgets/shafeq_avatar.dart';
import '../models/coach_models.dart';
import '../models/nutrition_models.dart';
import '../models/user_model.dart';
import 'add_food_sheet.dart';

/// Home dashboard (new design).
class HomeScreen extends StatefulWidget {
  final UserModel user;
  final ImageProvider? avatar; // e.g. AssetImage('assets/images/me.jpg')

  final int calorieGoal;
  final int eaten;
  final double protein, proteinTarget;
  final double carbs, carbsTarget;
  final double fat, fatTarget;

  final String workoutTitle;
  final int exerciseCount;
  final int workoutMinutes;

  final double waterLiters, waterGoalLiters;
  final int burned;

  /// Leave null to build the message from the protein numbers.
  final String? insight;

  final VoidCallback? onStartWorkout;
  final VoidCallback? onChatWithCoach;
  final VoidCallback? onProfileTap;
  final VoidCallback? onOpenNutrition;
  final VoidCallback? onWaterTap;
  final VoidCallback? onBurnedTap;

  /// Saves a food (API). Throws on failure (the sheet shows the message).
  final Future<void> Function(NewFood food)? onAddFood;

  /// AI meal estimate for the Add food sheet (null hides "Describe your meal").
  final Future<MealEstimate> Function(String description)? onEstimateMeal;

  /// Pro: AI estimate from a photo, and the check run when the image icon
  /// is tapped (shows the subscription popup to Free users).
  final Future<MealEstimate> Function(Uint8List image, String description)?
  onEstimateMealPhoto;
  final Future<bool> Function()? onRequirePro;
  final bool hasPaidAccess;
  final bool foodImageEnabled;
  final FoodAnalysisUsage? photoUsage;
  final Future<FoodAnalysisUsage?> Function()? onRefreshPhotoUsage;
  final Future<bool> Function()? onRefreshFoodImageAccess;

  /// A reminder card (water / workout) shown under the greeting, or null.
  final ReminderNudge? reminder;
  final VoidCallback? onReminderAction;
  final VoidCallback? onReminderDismiss;

  /// Today's workout is already logged.
  final bool workoutDone;

  /// Shown instead of the cards when the first load failed.
  final String? loadError;

  /// Shown under the greeting while changes wait to be synced.
  final String? syncNotice;
  final VoidCallback? onRetry;
  final ValueChanged<int>? onNavTap;
  final int navIndex;

  const HomeScreen({
    super.key,
    required this.user,
    this.avatar,
    this.calorieGoal = 0,
    this.eaten = 0,
    this.protein = 0,
    this.proteinTarget = 0,
    this.carbs = 0,
    this.carbsTarget = 0,
    this.fat = 0,
    this.fatTarget = 0,
    this.workoutTitle = 'Rest day',
    this.exerciseCount = 0,
    this.workoutMinutes = 0,
    this.waterLiters = 0,
    this.waterGoalLiters = 2.5,
    this.burned = 0,
    this.insight,
    this.onStartWorkout,
    this.onChatWithCoach,
    this.onProfileTap,
    this.onOpenNutrition,
    this.onWaterTap,
    this.onBurnedTap,
    this.onAddFood,
    this.onEstimateMeal,
    this.onEstimateMealPhoto,
    this.onRequirePro,
    this.hasPaidAccess = false,
    this.foodImageEnabled = true,
    this.photoUsage,
    this.onRefreshPhotoUsage,
    this.onRefreshFoodImageAccess,
    this.reminder,
    this.onReminderAction,
    this.onReminderDismiss,
    this.workoutDone = false,
    this.loadError,
    this.syncNotice,
    this.onRetry,
    this.onNavTap,
    this.navIndex = FormaBottomNav.homeIndex,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  Timer? _greetingTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scheduleGreetingRefresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _greetingTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Back from the background: the period (or day) may have changed.
    if (state == AppLifecycleState.resumed) {
      _scheduleGreetingRefresh();
      if (mounted) setState(() {});
    }
  }

  /// Rebuilds when the next period starts, so the greeting changes while the
  /// page stays open. Re-armed from the real clock each time.
  void _scheduleGreetingRefresh() {
    _greetingTimer?.cancel();
    final now = DateTime.now();
    final wait =
        Greeting.nextBoundary(now).difference(now) + const Duration(seconds: 1);
    _greetingTimer = Timer(wait, () {
      if (!mounted) return;
      setState(() {});
      _scheduleGreetingRefresh();
    });
  }

  int get _eaten => widget.eaten;
  double get _protein => widget.protein;
  double get _carbs => widget.carbs;
  double get _fat => widget.fat;

  int get _remaining => math.max(0, widget.calorieGoal - _eaten);

  String get _greeting =>
    Greeting.forTime(
      DateTime.now(),
      widget.user.firstName,
      arabic: AppLocale.isArabic,
    );

  String _n(int v) {
    final s = v.toString();
    final b = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
      b.write(s[i]);
    }
    return b.toString();
  }

  String _l(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toString();

  double _ratio(num a, num b) => b == 0 ? 0 : (a / b).toDouble();

  Future<void> _openAddFood() async {
    final save = widget.onAddFood;
    if (save == null) return;
    final saved = await showAddFoodSheet(
      context,
      onSave: save,
      onEstimate: widget.onEstimateMeal,
      onEstimatePhoto: widget.onEstimateMealPhoto,
      onRequirePro: widget.onRequirePro,
      hasPaidAccess: widget.hasPaidAccess,
      foodImageEnabled: widget.foodImageEnabled,
      photoUsage: widget.photoUsage,
      onRefreshPhotoUsage: widget.onRefreshPhotoUsage,
      onRefreshFoodImageAccess: widget.onRefreshFoodImageAccess,
    );
    if (!saved || !mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('Food added'.tr)));
  }

  void _showBurned() {
    final custom = widget.onBurnedTap;
    if (custom != null) return custom();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => _BurnedSheet(eaten: _eaten, burned: widget.burned),
    );
  }

  Widget _insightText() {
    final base = formaText(16, FontWeight.w400, AppColors.textPrimary, h: 1.4);
    if (widget.insight != null) return Text(widget.insight!, style: base);
    if (widget.proteinTarget <= 0) {
      return Text(
        'Log your first meal and I will track your protein.'.tr,
        style: base,
      );
    }
    final gap = (widget.proteinTarget - _protein).round();
    if (gap <= 0) {
      return Text('Great job! You hit your protein target today.'.tr, style: base);
    }
    return Text.rich(
      TextSpan(
        style: base,
        children: [
          TextSpan(text: "You're making progress! You're still ".tr),
          TextSpan(
            text: l10n('$gap g', '$gap جم'),
            style: formaText(16, FontWeight.w800, AppColors.primary, h: 1.4),
          ),
          TextSpan(text: ' away from your daily protein target.'.tr),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FormaScaffold(
      ribbons: 0.6,
      bottom: FormaBottomNav(
        currentIndex: widget.navIndex,
        onTap: widget.onNavTap,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
        children: [
          // ── Header ──
          Row(
            children: [
              const FormaLogo(size: 34),
              const SizedBox(width: 10),
              Text(
                'FORMA',
                style: formaText(
                  26,
                  FontWeight.w800,
                  AppColors.primary,
                  ls: 1.2,
                ),
              ),
              const Spacer(),
              FormaAvatar(
                initials: widget.user.initials,
                image: widget.avatar,
                ring: true,
                onTap: widget.onProfileTap,
              ),
            ],
          ),
          const SizedBox(height: 14),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              _greeting,
              style: formaText(
                42,
                FontWeight.w800,
                AppColors.textPrimary,
                ls: -1,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Ready to reach your goals?'.tr,
            style: formaText(18, FontWeight.w400, AppColors.textMuted),
          ),
          const SizedBox(height: 20),

          if (widget.syncNotice != null) ...[
            Row(
              children: [
                const Icon(
                  Icons.cloud_off_rounded,
                  size: 16,
                  color: AppColors.warning,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    widget.syncNotice!,
                    style: formaText(13, FontWeight.w600, AppColors.warning),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
          ],

          if (widget.loadError != null) ...[
            FormaRetryBanner(
              message: widget.loadError!,
              onRetry: widget.onRetry ?? () {},
            ),
            const SizedBox(height: 16),
          ],

          if (widget.reminder != null) ...[
            _ReminderBanner(
              nudge: widget.reminder!,
              onAction: widget.onReminderAction,
              onDismiss: widget.onReminderDismiss,
            ),
            const SizedBox(height: 16),
          ],

          // ── Calories consumed ──
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onOpenNutrition,
            child: FormaPanel(
              highlighted: true,
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.local_fire_department_rounded,
                        color: AppColors.primary,
                        size: 36,
                      ),
                      const SizedBox(width: 10),
                      Container(width: 1, height: 48, color: AppColors.border),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Calories Consumed'.tr,
                              style: formaText(
                                13,
                                FontWeight.w500,
                                AppColors.textMuted,
                              ),
                            ),
                            const SizedBox(height: 2),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: AlignmentDirectional.centerStart,
                              child: Text.rich(
                                TextSpan(
                                  children: [
                                    TextSpan(
                                      text: _n(_eaten),
                                      style: formaText(
                                        30,
                                        FontWeight.w800,
                                        AppColors.textPrimary,
                                      ),
                                    ),
                                    TextSpan(
                                      text: l10n(' / ${_n(widget.calorieGoal)} kcal', ' / ${_n(widget.calorieGoal)} سعرة'),
                                      style: formaText(
                                        17,
                                        FontWeight.w500,
                                        AppColors.textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Container(width: 1, height: 48, color: AppColors.border),
                      const SizedBox(width: 10),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primaryGlow,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Text(
                              l10n('${_n(_remaining)} kcal', '${_n(_remaining)} سعرة'),
                              style: formaText(
                                14,
                                FontWeight.w800,
                                AppColors.primary,
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'remaining'.tr,
                            style: formaText(
                              13,
                              FontWeight.w400,
                              AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: _ratio(_eaten, widget.calorieGoal).clamp(0.0, 1.0),
                      minHeight: 14,
                      backgroundColor: AppColors.track,
                      valueColor: const AlwaysStoppedAnimation(
                        AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // ── Today's nutrition + Add Food ──
          Row(
            children: [
              Expanded(
                child: Text(
                  "Today's Nutrition".tr,
                  style: formaText(22, FontWeight.w800, AppColors.textPrimary),
                ),
              ),
              _AddFoodButton(onTap: _openAddFood),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _MacroCard(
                  Icons.egg_alt_rounded,
                  'Protein'.tr,
                  _protein,
                  widget.proteinTarget,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MacroCard(
                  Icons.grass_rounded,
                  'Carbs'.tr,
                  _carbs,
                  widget.carbsTarget,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MacroCard(
                  Icons.water_drop_rounded,
                  'Fats'.tr,
                  _fat,
                  widget.fatTarget,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // ── Today's workout ──
          ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Stack(
              children: [
                FormaPanel(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.calendar_month_outlined,
                            color: AppColors.primary,
                            size: 22,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              "Today's Workout".tr,
                              style: formaText(
                                16,
                                FontWeight.w500,
                                AppColors.textMuted,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primaryGlow,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: const BoxDecoration(
                                    color: AppColors.primary,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  widget.workoutDone
                                      ? 'Done'.tr
                                      : (widget.exerciseCount == 0
                                            ? 'Rest'.tr
                                            : 'Upcoming'.tr),
                                  style: formaText(
                                    13,
                                    FontWeight.w700,
                                    AppColors.primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        widget.workoutTitle.tr,
                        style: formaText(
                          32,
                          FontWeight.w800,
                          AppColors.textPrimary,
                          ls: -0.4,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          const Icon(
                            Icons.schedule_rounded,
                            size: 18,
                            color: AppColors.textMuted,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            widget.workoutMinutes == 0
                                ? l10n('-- min', '-- دقيقة')
                                : l10n('${widget.workoutMinutes} min', '${widget.workoutMinutes} دقيقة'),
                            style: formaText(
                              15,
                              FontWeight.w500,
                              AppColors.textMuted,
                            ),
                          ),
                          Container(
                            width: 1,
                            height: 18,
                            margin: const EdgeInsets.symmetric(horizontal: 14),
                            color: AppColors.border,
                          ),
                          const Icon(
                            Icons.fitness_center,
                            size: 18,
                            color: AppColors.textMuted,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            l10n(
                              '${widget.exerciseCount} Exercises',
                              'عدد التمارين: ${widget.exerciseCount}',
                            ),
                            style: formaText(
                              15,
                              FontWeight.w500,
                              AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      FractionallySizedBox(
                        widthFactor: 0.74,
                        alignment: AlignmentDirectional.centerStart,
                        child: _StartButton(
                          label: widget.exerciseCount == 0
                              ? 'Plan workout'.tr
                              : (widget.workoutDone
                                    ? 'Train again'.tr
                                    : 'Start Workout'.tr),
                          onTap: widget.onStartWorkout,
                        ),
                      ),
                    ],
                  ),
                ),
                // Soft decorative dumbbell (replace with an image if you have one)
                Positioned(
                  right: -24,
                  bottom: -14,
                  child: IgnorePointer(
                    child: Transform.rotate(
                      angle: -0.55,
                      child: Icon(
                        Icons.fitness_center,
                        size: 150,
                        color: AppColors.textPrimary.withValues(alpha: 0.06),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // ── Water + burned ──
          Row(
            children: [
              Expanded(
                child: _InfoTile(
                  icon: Icons.water_drop_rounded,
                  iconColor: AppColors.water,
                  label: 'Water Intake'.tr,
                  value:
                      l10n('${_l(widget.waterLiters)} / ${_l(widget.waterGoalLiters)} L', '${_l(widget.waterLiters)} / ${_l(widget.waterGoalLiters)} لتر'),
                  onTap: widget.onWaterTap,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _InfoTile(
                  icon: Icons.local_fire_department_rounded,
                  iconColor: AppColors.primary,
                  label: 'Calories Burned'.tr,
                  value: l10n('${_n(widget.burned)} kcal', '${_n(widget.burned)} سعرة'),
                  onTap: _showBurned,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // ── AI coach ──
          FormaPanel(
            highlighted: true,
            padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            'Shafeq'.tr,
                            style: formaText(
                              19,
                              FontWeight.w800,
                              AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      _insightText(),
                      const SizedBox(height: 10),
                      GestureDetector(
                        onTap: widget.onChatWithCoach,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Chat with Shafeq'.tr,
                              style: formaText(
                                15,
                                FontWeight.w800,
                                AppColors.primary,
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Icon(
                              Icons.arrow_forward_rounded,
                              color: AppColors.primary,
                              size: 18,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                const ShafeqAvatar(size: 64, glow: true, borderWidth: 2),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ───────────────────────── Small widgets ─────────────────────────

class _AddFoodButton extends StatelessWidget {
  final VoidCallback onTap;
  const _AddFoodButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.primary,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 11, 20, 11),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.add_rounded,
                size: 22,
                color: AppColors.onPrimary,
              ),
              const SizedBox(width: 6),
              Text(
                'Add Food'.tr,
                style: formaText(15, FontWeight.w800, AppColors.onPrimary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MacroCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final double current;
  final double target;
  const _MacroCard(this.icon, this.label, this.current, this.target);

  @override
  Widget build(BuildContext context) {
    final ratio = target == 0 ? 0.0 : current / target;
    return FormaPanel(
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppColors.primary, size: 22),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: formaText(14, FontWeight.w500, AppColors.textMuted),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '${current.round()}',
                    style: formaText(
                      26,
                      FontWeight.w800,
                      AppColors.textPrimary,
                    ),
                  ),
                  TextSpan(
                    text: l10n(' / ${target.round()} g', ' / ${target.round()} جم'),
                    style: formaText(14, FontWeight.w500, AppColors.textMuted),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${(ratio * 100).round()}%',
            style: formaText(15, FontWeight.w800, AppColors.primary),
          ),
          const SizedBox(height: 8),
          FormaProgressBar(ratio),
        ],
      ),
    );
  }
}

class _StartButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  const _StartButton({required this.label, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        boxShadow: const [
          BoxShadow(
            color: AppColors.primaryGlow,
            blurRadius: 22,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(30),
        child: InkWell(
          borderRadius: BorderRadius.circular(30),
          onTap: onTap,
          child: SizedBox(
            height: 56,
            width: double.infinity,
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.play_arrow_rounded,
                    color: AppColors.onPrimary,
                    size: 26,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    label,
                    style: formaText(16, FontWeight.w800, AppColors.onPrimary),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Small stat tile (water, calories burned). Label and value always fit:
/// both scale down instead of being cut with "...".
class _InfoTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final VoidCallback? onTap;
  const _InfoTile({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: FormaPanel(
          padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, color: iconColor, size: 28),
                  const Spacer(),
                  if (onTap != null)
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.textMuted,
                      size: 22,
                    ),
                ],
              ),
              const SizedBox(height: 10),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  label,
                  maxLines: 1,
                  style: formaText(14, FontWeight.w500, AppColors.textMuted),
                ),
              ),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  value,
                  maxLines: 1,
                  style: formaText(22, FontWeight.w800, AppColors.textPrimary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Opens from the "Calories Burned" tile: eaten vs burned for today.
class _BurnedSheet extends StatelessWidget {
  final int eaten;
  final int burned;
  const _BurnedSheet({required this.eaten, required this.burned});

  String _n(int v) {
    final s = v.abs().toString();
    final b = StringBuffer(v < 0 ? '-' : '');
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
      b.write(s[i]);
    }
    return b.toString();
  }

  @override
  Widget build(BuildContext context) {
    final net = eaten - burned;
    Widget row(String label, String value, {bool strong = false}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: formaText(
                16,
                strong ? FontWeight.w800 : FontWeight.w500,
                strong ? AppColors.textPrimary : AppColors.textMuted,
              ),
            ),
          ),
          Text(
            l10n('$value kcal', '$value سعرة'),
            style: formaText(
              18,
              FontWeight.w800,
              strong ? AppColors.primary : AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(color: AppColors.border),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.track,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                const Icon(
                  Icons.local_fire_department_rounded,
                  color: AppColors.primary,
                  size: 28,
                ),
                const SizedBox(width: 10),
                Text(
                  'Calories today'.tr,
                  style: formaText(24, FontWeight.w800, AppColors.textPrimary),
                ),
              ],
            ),
            const SizedBox(height: 12),
            row('Eaten'.tr, _n(eaten)),
            row('Burned by training'.tr, _n(burned)),
            const Divider(color: AppColors.border, height: 24),
            row('Net'.tr, _n(net), strong: true),
            const SizedBox(height: 6),
            Text(
              burned == 0
                  ? 'Finish a workout and the calories you burn will show here.'.tr
                  : 'Net = eaten minus burned. Your daily goal already accounts for your normal activity.'.tr,
              style: formaText(
                14,
                FontWeight.w400,
                AppColors.textMuted,
                h: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A dismissible reminder card: water ("+250 ml") or workout ("Start").
class _ReminderBanner extends StatelessWidget {
  final ReminderNudge nudge;
  final VoidCallback? onAction;
  final VoidCallback? onDismiss;
  const _ReminderBanner({required this.nudge, this.onAction, this.onDismiss});

  @override
  Widget build(BuildContext context) {
    final isWater = nudge.kind == ReminderKind.hydration;
    final color = isWater ? AppColors.water : AppColors.primary;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 6, 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          Icon(
            isWater ? Icons.water_drop_rounded : Icons.fitness_center,
            color: color,
            size: 26,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              nudge.message,
              style: formaText(
                14,
                FontWeight.w600,
                AppColors.textPrimary,
                h: 1.3,
              ),
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: onAction,
            child: Text(
              nudge.actionLabel,
              style: formaText(15, FontWeight.w800, color),
            ),
          ),
          IconButton(
            tooltip: 'Remind me later'.tr,
            onPressed: onDismiss,
            icon: const Icon(
              Icons.close_rounded,
              size: 20,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
