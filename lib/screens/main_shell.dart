import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../core/l10n/app_locale.dart';
import '../core/config/feature_flags.dart';
import '../core/network/api_config.dart';
import '../core/network/api_exception.dart';
import '../core/notifications/notification_service.dart';
import '../core/sync/sync_status.dart';
import '../core/utils/reminder_schedule.dart';
import '../core/utils/platform_services.dart';
import '../core/utils/reminders.dart';
import '../core/widgets/forma_ui.dart';
import '../models/about_you_data.dart';
import '../models/ai_structured_models.dart';
import '../models/app_update_models.dart';
import '../models/coach_models.dart';
import '../models/progress_models.dart';
import '../models/profile_models.dart';
import '../models/nutrition_models.dart';
import '../models/user_model.dart';
import '../models/workout_models.dart';
import '../state/admin_controller.dart';
import '../state/app_services.dart';
import '../state/app_update_controller.dart';
import '../state/coach_controller.dart';
import '../state/groups_controller.dart';
import '../state/load_status.dart';
import '../state/nutrition_controller.dart';
import '../state/pro_request_controller.dart';
import '../state/progress_controller.dart';
import '../state/reminder_controller.dart';
import '../state/subscription_controller.dart';
import '../state/support_controller.dart';
import '../state/user_scope.dart';
import '../state/workout_plan_controller.dart';
import 'admin_dashboard_screen.dart';
import 'change_password_screen.dart';
import 'coach_screen.dart';
import 'faq_screen.dart';
import 'goals_plan_screen.dart';
import 'groups_screen.dart';
import 'home_screen.dart';
import 'more_screen.dart';
import 'notifications_screen.dart';
import 'nutrition_screen.dart';
import 'plan_editor_screen.dart';
import 'plans_screen.dart';
import 'premium_sheet.dart';
import 'profile_screen.dart';
import 'progress_screen.dart';
import 'support_screen.dart';
import 'swap_exercise_screen.dart';
import 'sync_screen.dart';
import 'today_workout_screen.dart';
import 'train_screen.dart';
import 'update_dialog.dart';
import 'workout_complete_screen.dart';
import 'workout_screen.dart';

/// The 5 bottom-bar tabs (same order as [FormaBottomNav]):
/// 0 Home, 1 Workouts, 2 Shafeq, 3 Progress, 4 More.
/// Profile, Nutrition and Gym Crew open from More (or Home) as pages.
///
/// The shell owns one controller per feature. They live exactly as long as
/// the signed-in user (the gate gives the shell a key per user id), so after
/// a logout nothing of the previous account is left in memory.
class MainShell extends StatefulWidget {
  final AppServices services;
  final UserModel user;
  const MainShell({super.key, required this.services, required this.user});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with WidgetsBindingObserver {
  int _index = FormaBottomNav.homeIndex;

  late final UserScope _scope = UserScope(widget.services, widget.user);
  late final WorkoutPlanController _plan = WorkoutPlanController(
    widget.services.workout,
    _scope.workoutStore,
    _scope.sync,
  );
  late final NutritionController _nutrition = NutritionController(
    widget.services.nutrition,
    _scope.nutritionStore,
    _scope.sync,
  );
  late final ProgressController _progress = ProgressController(
    widget.services.progress,
    _scope.progressStore,
    _scope.sync,
  );
  late final GroupsController _groups = GroupsController(
    widget.services.groups,
  );
  late final SubscriptionController _subscription = SubscriptionController(
    widget.services.subscription,
    _scope.kv,
  );
  late final CoachController _coach = CoachController(
    widget.services.coach,
    _scope.coachStore,
    firstName: widget.user.firstName,
    prepareWorkoutAction: _plan.prepareForRemoteWorkoutAction,
    onWorkoutPlanUpdated: _plan.acceptServerWorkoutPlan,
    // A legacy photo-plan denial: refresh subscription state before showing
    // the existing Free-user upgrade flow.
    onPremiumRequired: () => unawaited(_handlePhotoPremiumRequired()),
  );
  // Support, upgrade requests, admin, app updates (see
  // data/feature_repositories.dart): the server, or demo data on request.
  late final SupportController _support = SupportController(
    widget.services.features.support,
  );
  late final ProRequestController _proRequests = ProRequestController(
    widget.services.features.proRequests,
  );
  late final AdminController _admin = AdminController(
    widget.services.features.admin,
  );
  late final AppUpdateController _updates = AppUpdateController(
    widget.services.features.appUpdates,
    currentVersion: installedAppVersion,
    openUrl: openExternalUrl,
    apiBase: ApiConfig.baseUrl,
    readDismissed: () async {
      final v = await _scope.kv.get('update.dismissed');
      return v is String ? v : null;
    },
    saveDismissed: (v) => _scope.kv.put('update.dismissed', v),
    enabled: platformSupportsApkUpdates,
  );
  bool _updateDialogOpen = false;

  /// The server accepted this user as an administrator (GET /api/admin/me).
  bool _isAdmin = false;

  late final ReminderController _reminders = ReminderController(
    _scope.reminderStore,
  );

  final NotificationService _notifications = NotificationService.instance;

  UserProfile? _profile;

  /// Bumped whenever [_profile] changes, so pages pushed above the shell
  /// (Goals and plan) rebuild even though they do not watch the shell.
  final ValueNotifier<int> _profileTick = ValueNotifier<int>(0);

  UserModel get _user => widget.user;
  AppServices get _s => widget.services;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _plan.addListener(_showPlanSyncError);
    _plan.addListener(_scheduleNotifications);
    _reminders.addListener(_scheduleNotifications);
    _scope.start();
    _plan.load();
    _nutrition.load();
    _progress.load();
    _loadProfile();
    _coach.load();
    _reminders.load();
    _subscription.load();
    _probeAdmin();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _checkForUpdateQuietly(),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _plan.removeListener(_showPlanSyncError);
    _plan.removeListener(_scheduleNotifications);
    _reminders.removeListener(_scheduleNotifications);
    _plan.dispose();
    _scope.dispose();
    _nutrition.dispose();
    _progress.dispose();
    _groups.dispose();
    _coach.dispose();
    _subscription.dispose();
    _support.dispose();
    _proRequests.dispose();
    _admin.dispose();
    _updates.dispose();
    _reminders.dispose();
    _profileTick.dispose();
    super.dispose();
  }

  /// Coming back to the app (maybe the next morning): refresh today.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _nutrition.load();
      unawaited(() async {
        await Future.wait([
          _coach.refreshUsage(),
          _coach.refreshPhotoUsage(),
          _subscription.refresh(),
        ]);
      }());
      _scope.sync.flush();
      _checkForUpdateQuietly(); // a required update must not be skipped by backgrounding
      _plan.reloadStats();
      _scheduleNotifications(); // a new day: today's workout may need skipping
    } else if (state == AppLifecycleState.paused) {
      _plan.flushPendingEdits();
    }
  }

  /// Keeps the phone's scheduled notifications in line with the reminder
  /// settings and the workout plan. Cheap to call often: nothing is
  /// rescheduled unless the result changed.
  void _scheduleNotifications({bool force = false}) {
    final items = planNotifications(
      now: DateTime.now(),
      settings: _reminders.settings,
      trainingDays: _plan.plan.trainingDays,
      completedDays: _plan.completedDays,
    );
    unawaited(_notifications.apply(items, force: force));
  }

  Future<bool> _requestNotificationPermission() async {
    final ok = await _notifications.requestPermission();
    _scheduleNotifications(force: true);
    return ok;
  }

  Future<void> _loadProfile() async {
    try {
      final p = await _s.profile.me();
      if (!mounted) return;
      setState(() => _profile = p);
      _profileTick.value++;
    } on ApiException {
      // Not critical: the app works without it (no equipment filter).
    }
  }

  void _showPlanSyncError() {
    final e = _plan.takeSyncError();
    if (e == null || !mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(l10n('Could not save your change. $e', 'تعذّر حفظ تغييرك. $e'))));
  }

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void _goTab(int i) {
    setState(() => _index = i);
    if (i == FormaBottomNav.progressIndex) _progress.load();
    if (i == FormaBottomNav.homeIndex) _nutrition.load();
  }

  /// Used by pages pushed above the shell: close them, then switch tab.
  void _backToTab(int i) {
    Navigator.of(context).popUntil((r) => r.isFirst);
    _goTab(i);
  }

  bool Function(ExerciseDef)? get _available => _profile?.equipmentAvailable;
  GoalType get _goal => _profile?.goal ?? _progress.data.goal;

  // ── Workout flow: Today -> Active -> (Swap | Complete) ──────────────
  void _openWorkout() {
    final plan = _plan.plan;
    final day = DateTime.now().weekday;
    final items = plan.exercisesOn(day);
    if (items.isEmpty) {
      _goTab(FormaBottomNav.workoutsIndex); // rest day: show the plan
      return;
    }
    final muscles = plan.topMuscles(day, n: 2).map((m) => m.label).toList();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (ctx) => TodayWorkoutScreen(
          dayTitle: plan.dayTitle(day),
          heading: muscles.join(l10n(' and ', ' و')),
          time: l10n('${plan.minutesOn(day)} min', '${plan.minutesOn(day)} دقيقة'),
          sets: '${plan.setsOn(day)}',
          exercises: [
            for (final e in items)
              WorkoutExercise(
                e.exercise.name,
                '${e.exercise.primary.label} · ${e.exercise.equipment.label}',
                e.setsLabel,
              ),
          ],
          onBack: () => Navigator.of(ctx).pop(),
          onStart: () => _openActiveWorkout(ctx, day),
        ),
      ),
    );
  }

  /// Open the plan editor on [day] (null = today), optionally with the
  /// exercise picker already open.
  void _openPlanEditor(int? day, bool addExercise) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (ctx) => PlanEditorScreen(
          controller: _plan,
          initialDay: day ?? DateTime.now().weekday,
          openPickerOnStart: addExercise,
          available: _available,
          onBack: () => Navigator.of(ctx).pop(),
        ),
      ),
    );
  }

  void _openActiveWorkout(BuildContext ctx, int day) {
    final items = _plan.plan.exercisesOn(day);
    final title = _plan.plan.dayTitle(day);
    Navigator.of(ctx).push(
      MaterialPageRoute(
        builder: (c) => WorkoutScreen(
          plan: items,
          onBack: () => Navigator.of(c).pop(),
          onSwap: (current) => _pickAlternative(c, current),
          onFinish: (logged, seconds) async {
            // Saved on the phone at once; sent to the server when online.
            final result = await _plan.completeWorkout(
              WorkoutSessionLog(
                title: title,
                date: DateTime.now(),
                durationSeconds: seconds,
                exercises: logged,
              ),
            );
            _nutrition.addBurnedEstimate(_burnedEstimate(seconds));
            _progress.load();
            if (c.mounted) _openWorkoutComplete(c, title, result);
          },
        ),
      ),
    );
  }

  /// kcal = MET 5.5 x body weight x hours (same formula as the server).
  int _burnedEstimate(int seconds) {
    final weights = _progress.data.weights;
    final kg = weights.isEmpty ? 75.0 : weights.last.kg;
    return (5.5 * kg * seconds / 3600).round();
  }

  /// Asks the server for alternatives; if it has none (or fails) falls back
  /// to other exercises for the same muscle from the built-in library.
  Future<ExerciseDef?> _pickAlternative(
    BuildContext ctx,
    ExerciseDef current,
  ) async {
    List<ExerciseAlternative> alts = const [];
    try {
      alts = await _s.workout.alternatives(current.name);
    } on ApiException {
      alts = const [];
    }
    alts = alts.where((a) => a.exercise.id != current.id).toList();
    if (alts.isEmpty) {
      alts = [
        for (final e in ExerciseLibrary.all)
          if (e.primary == current.primary &&
              e.id != current.id &&
              (_available?.call(e) ?? true))
            ExerciseAlternative(e, '', ''),
      ];
    }
    if (alts.isEmpty) {
      _toast(l10n('No alternatives found for ${current.name}.', 'لم يتم العثور على بدائل لـ ${current.name}.'));
      return null;
    }
    if (!ctx.mounted) return null;
    return Navigator.of(ctx).push<ExerciseDef>(
      MaterialPageRoute(
        builder: (c) => SwapExerciseScreen(
          replacing: current.name,
          alternatives: alts,
          onBack: () => Navigator.of(c).pop(),
          onConfirm: (a) => Navigator.of(c).pop(a.exercise),
        ),
      ),
    );
  }

  void _openWorkoutComplete(
    BuildContext ctx,
    String title,
    WorkoutLogResult r,
  ) {
    String clock(int secs) =>
        '${(secs ~/ 60).toString().padLeft(2, '0')}:${(secs % 60).toString().padLeft(2, '0')}';
    String thousands(int v) {
      final s = v.toString();
      final b = StringBuffer();
      for (var i = 0; i < s.length; i++) {
        if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
        b.write(s[i]);
      }
      return b.toString();
    }

    Navigator.of(ctx).pushReplacement(
      MaterialPageRoute(
        builder: (c) => WorkoutCompleteScreen(
          userName: _user.firstName,
          workoutName: title,
          time: clock(r.durationSeconds),
          volume: l10n('${thousands(r.volumeKg.round())} kg', '${thousands(r.volumeKg.round())} كجم'),
          sets: '${r.sets}',
          newPrs: '${r.newPrs.length}',
          onShareToGroup: () {
            Navigator.of(c).popUntil((x) => x.isFirst);
            _openGroups();
          },
          onBackToDashboard: () => _backToTab(FormaBottomNav.homeIndex),
        ),
      ),
    );
  }

  // ── Pro ─────────────────────────────────────────────────────────────
  /// True when the user is on a paid plan. A Free user sees the existing
  /// upgrade/request flow; true is returned only after paid access is active.
  /// Used by the image icon in Add food and in Shafeq's chat.
  Future<bool> _requirePro() async {
    final allowed = await showPremiumSheet(
      context,
      _subscription,
      proRequests: _proRequests,
    );
    if (allowed) {
      await _coach.refreshUsage();
      await _coach.refreshPhotoUsage();
    }
    return allowed;
  }

  Future<void> _handlePhotoPremiumRequired() async {
    await _subscription.refresh();
    await _requirePro();
  }

  Future<bool> _refreshFoodImageAccess() async {
    await _coach.refreshUsage();
    return _coach.canAnalyzeFoodImage;
  }

  Future<MealEstimate> _estimateMealPhoto(
    Uint8List image,
    String description,
  ) async {
    final estimate = await _nutrition.estimateMealPhoto(image, description);
    // Photo analysis consumes the shared monthly AI token allowance. The
    // Add Food sheet refreshes the separate daily photo counter itself.
    await _coach.refreshUsage();
    return estimate;
  }

  /// Pro -> Free. Asks first; the server is the source of truth.
  Future<void> _cancelPro() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Switch back to Free?'.tr),
        content: Text(
          'You will lose meal photos in Add food and with Shafeq. '
          'You can upgrade again at any time.'.tr,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text('Keep Pro'.tr),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text('Switch to Free'.tr),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await _subscription.cancel();
      _toast('You are on the Free plan.'.tr);
    } on ApiException catch (e) {
      _toast(e.message);
    }
  }

  // ── App updates ─────────────────────────────────────────────────────
  /// Start-up and coming back to the app: ask the server, show the dialog only
  /// when there is something to say. A failed check stays silent.
  Future<void> _checkForUpdateQuietly() async {
    await _updates.check();
    await _showUpdateIfNeeded();
  }

  Future<void> _showUpdateIfNeeded() async {
    if (!mounted || _updateDialogOpen || !_updates.shouldPrompt) return;
    _updateDialogOpen = true;
    try {
      await showAppUpdateDialog(context, _updates);
    } finally {
      _updateDialogOpen = false;
    }
  }

  /// More > Check for updates: always answers, also when nothing is new.
  Future<void> _checkUpdatesManually() async {
    final status = await _updates.check(manual: true);
    if (!mounted) return;
    final problem = _updates.checkError;
    if (problem != null) {
      _toast(problem);
    } else if (status == UpdateStatus.upToDate) {
      _toast(
        _updates.info == null
            ? 'No update information is available right now.'.tr
            : 'You have the latest version.'.tr,
      );
    } else {
      await _showUpdateIfNeeded();
    }
  }

  // ── Plans, help, support, AI key, admin ─────────────────────────────
  void _openPlans() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (ctx) => PlansScreen(
          subscription: _subscription,
          coach: _coach,
          proRequests: _proRequests,
          onBack: () => Navigator.of(ctx).pop(),
          onUpgrade: () => _requirePro(),
          // "Switch back to Free" needs a self-service endpoint the API does
          // not have: only offered when the server says it can.
          onCancel: _subscription.info.canSubscribe ? _cancelPro : null,
          onOpenCoach: () => _backToTab(FormaBottomNav.coachIndex),
          onOpenFaq: _openFaq,
          onOpenSupport: _openSupport,
        ),
      ),
    );
  }

  void _openFaq() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (ctx) => FaqScreen(
          onBack: () => Navigator.of(ctx).pop(),
          onContactSupport: _openSupport,
          onOpenPlans: _openPlans,
          loader: _s.faq.load,
        ),
      ),
    );
  }

  void _openSupport() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (ctx) => SupportScreen(
          controller: _support,
          onBack: () => Navigator.of(ctx).pop(),
          onOpenFaq: _openFaq,
        ),
      ),
    );
  }

  void _openChangePassword() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChangePasswordScreen(session: _s.session),
      ),
    );
  }

  /// Shows the Admin entry only to users the server accepts as administrators.
  /// (The server authorises every admin call anyway.)
  Future<void> _probeAdmin() async {
    final repo = _s.features.admin;
    if (repo.isMock) return; // demo: FeatureFlags.showAdminEntry decides
    final ok = await repo.isAdmin();
    if (mounted && ok != _isAdmin) setState(() => _isAdmin = ok);
  }

  void _openAdmin() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (ctx) => AdminDashboardScreen(
          controller: _admin,
          onBack: () => Navigator.of(ctx).pop(),
        ),
      ),
    );
  }

  /// One-tap coach questions answered on the phone from data the app already
  /// has (no AI call, no allowance used).
  List<CoachShortcut> _coachShortcuts() => [
    CoachShortcut(
      label: 'My workout plan'.tr,
      intro: 'Here is your current workout plan.'.tr,
      emptyText:
          'You do not have a workout plan yet. Open Workouts to create one.'.tr,
      build: () {
        final r = AiWorkoutPlanReply.fromPlan(_plan.plan);
        return r.isEmpty ? null : r;
      },
    ),
    CoachShortcut(
      label: 'My daily targets'.tr,
      intro: 'These are your daily calorie and macro targets.'.tr,
      emptyText:
          'Your daily targets are not set yet. Finish your goal setup first.'.tr,
      build: () {
        final r = AiNutritionPlanReply.fromGoal(_nutrition.day.goal);
        return r.isEmpty ? null : r;
      },
    ),
  ];

  // ── Pages opened from Home / More ───────────────────────────────────
  void _openProfile() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (ctx) => ListenableBuilder(
          listenable: Listenable.merge([_plan, _subscription]),
          builder: (_, _) => ProfileScreen(
            user: _user,
            levelAndGoal: _profile?.levelAndGoal ?? '',
            streakDays: _plan.stats.streakDays,
            workouts: _plan.stats.totalWorkouts,
            subscription: _subscription.info,
            onUpgrade: () => _requirePro(),
            onBack: () => Navigator.of(ctx).pop(),
          ),
        ),
      ),
    );
  }

  void _openNutrition() {
    _nutrition.load();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (ctx) => NutritionScreen(
          controller: _nutrition,
          onRequirePro: _requirePro,
          hasPaidAccess: _subscription.info.isPaid,
          foodImageEnabled: _coach.canAnalyzeFoodImage,
          photoUsage: _coach.photoUsage,
          onEstimateMealPhoto: _estimateMealPhoto,
          onRefreshPhotoUsage: _coach.refreshPhotoUsage,
          onRefreshFoodImageAccess: _refreshFoodImageAccess,
          onBack: () => Navigator.of(ctx).pop(),
          onSuggestDinner: () {
            _backToTab(FormaBottomNav.coachIndex);
            _coach.send(
              'Suggest a dinner that fits my remaining macros today.'.tr,
            );
          },
        ),
      ),
    );
  }

  void _openGroups() {
    _groups.load();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (ctx) => GroupsScreen(
          controller: _groups,
          onBack: () => Navigator.of(ctx).pop(),
        ),
      ),
    );
  }

  void _openNotifications() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (ctx) => NotificationsScreen(
          controller: _reminders,
          isPermissionGranted: _notifications.isPermitted,
          onRequestPermission: _requestNotificationPermission,
          onBack: () => Navigator.of(ctx).pop(),
        ),
      ),
    );
  }

  void _openGoalsPlan() {
    // The profile is only fetched online. If the start-up fetch failed, try
    // again now; the page updates itself when it arrives.
    if (_profile == null) unawaited(_loadProfile());
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (ctx) => ListenableBuilder(
          // Rebuilds when a recalculation refreshes the targets and the plan.
          listenable: Listenable.merge([
            _nutrition,
            _plan,
            _profileTick,
            _subscription,
          ]),
          builder: (_, _) => GoalsPlanScreen(
            // New state (fresh form values) when the profile first arrives.
            key: ValueKey(_profile != null),
            profile: _profile,
            goal: _nutrition.day.goal,
            onSaveTarget: _saveTargetWeight,
            onRecalculate: _recalculatePlan,
            subscription: _subscription.info,
            onUpgrade: () => _requirePro(),
            onCancelPro: _subscription.info.canSubscribe ? _cancelPro : null,
            onBack: () => Navigator.of(ctx).pop(),
          ),
        ),
      ),
    );
  }

  Future<void> _saveTargetWeight(double? kg) async {
    await _s.profile.setTargetWeight(kg);
    await _loadProfile();
    unawaited(_progress.load());
  }

  /// Rebuilds the targets and the plan from new answers. The server replaces
  /// them in one transaction; then every controller reloads from it.
  Future<void> _recalculatePlan(
    GoalType goal,
    int days,
    ExperienceLevel experience,
    EquipmentAccess equipment,
  ) async {
    final p = _profile;
    if (p == null) {
      throw ApiException('Your profile has not loaded yet. Try again.'.tr);
    }
    _plan.flushPendingEdits();
    if (await _scope.sync.pendingCount() > 0) {
      throw ApiException(
        'Some changes are not synced yet. Connect to the internet, tap '
        '"Sync now" in More, then try again.'.tr,
      );
    }
    await _s.profile.completeOnboarding(
      OnboardingRequest(
        goal,
        AboutYouData(
          gender: p.gender,
          birthDate: p.birthDate,
          heightCm: p.heightCm,
          weightKg: p.weightKg,
          daysPerWeek: days,
          experience: experience,
          equipment: equipment,
        ),
      ),
    );
    await _loadProfile(); // first, so the screens rebuilt below see it
    await Future.wait([
      _plan.refreshFromServer(),
      _nutrition.refreshFromServer(),
      _progress.load(),
    ]);
  }

  void _onReminderAction(ReminderNudge n) {
    if (n.kind == ReminderKind.hydration) {
      _nutrition.addWater(n.addMl);
      _toast(l10n('Added ${n.addMl} ml of water', 'تمت إضافة ${n.addMl} مل من الماء'));
    } else {
      _openWorkout();
    }
  }

  /// More > All changes saved: opens the sync details page.
  void _openSync() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (ctx) => SyncScreen(
          sync: _scope.sync,
          onSyncNow: _syncNow,
          onBack: () => Navigator.of(ctx).pop(),
        ),
      ),
    );
  }

  /// "Sync now": try to send the queue and refresh from the server. Returns
  /// the message to show; it never throws.
  Future<String> _syncNow() async {
    try {
      await _scope.sync.flush();
      if (await _scope.sync.pendingCount() > 0) {
        return 'Could not reach the server. Your changes are safe on this phone.'.tr;
      }
      await Future.wait([
        _plan.refreshFromServer(),
        _nutrition.refreshFromServer(),
        _progress.refreshFromServer(),
      ]);
      return 'Everything is up to date.'.tr;
    } catch (_) {
      return 'Sync did not finish. Your changes are safe on this phone.'.tr;
    }
  }

  Future<void> _logOut() async {
    final unsynced = await _s.session.unsyncedChanges();
    if (!mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Log out?'.tr),
        content: Text(
          unsynced > 0
              ? l10n('$unsynced change${unsynced == 1 ? '' : 's'} made offline '
                    'have not been sent yet and will be LOST if you log out. '
                    'Connect to the internet first to keep them.', 'لديك $unsynced من التغييرات التي أُجريت دون اتصال ولم تُرسل بعد، وستُفقد إذا سجّلت الخروج. اتصل بالإنترنت أولًا للاحتفاظ بها.')
              : 'You will need to log in again.'.tr,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text('Cancel'.tr),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text('Log out'.tr),
          ),
        ],
      ),
    );
    if (ok == true) {
      // Reminders belong to this account: remove them from the phone.
      await _notifications.cancelAll();
      await _s.session.logout();
    }
    // The gate shows the login flow and clears every pushed page.
  }

  String _homeWorkoutTitle() {
    final plan = _plan.plan;
    final day = DateTime.now().weekday;
    if (!plan.isTrainingDay(day)) return 'Rest day'.tr;
    return plan.topMuscles(day, n: 2).map((m) => m.label).join(' & ');
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([
      _plan,
      _nutrition,
      _progress,
      _scope.sync,
      _reminders,
      _subscription,
      _coach,
    ]),
    builder: (_, _) => _buildTabs(),
  );

  Widget _buildTabs() {
    final today = DateTime.now().weekday;
    final day = _nutrition.day;
    final goal = day.goal;
    final nutritionFailed = _nutrition.status == LoadStatus.error;
    final sync = SyncStatusText.of(_scope.sync);
    final nudge = _reminders.current(
      now: DateTime.now(),
      drankMl: day.waterMl,
      goalMl: goal.waterMl,
      isTrainingDay: _plan.plan.isTrainingDay(today),
      workoutDone: _plan.completedDays.contains(today),
    );

    // Every tab keeps its own ScaffoldMessenger. Tabs live side by side in an
    // IndexedStack, and with a shared messenger one SnackBar was built in all
    // five Scaffolds at once.
    final tabs = <Widget>[
      HomeScreen(
        user: _user,
        navIndex: FormaBottomNav.homeIndex,
        onNavTap: _goTab,
        calorieGoal: goal.calories,
        eaten: day.eatenKcal,
        protein: day.protein,
        proteinTarget: goal.proteinG,
        carbs: day.carbs,
        carbsTarget: goal.carbsG,
        fat: day.fat,
        fatTarget: goal.fatG,
        waterLiters: day.waterL,
        waterGoalLiters: goal.waterL,
        burned: day.burnedKcal,
        workoutTitle: _homeWorkoutTitle(),
        exerciseCount: _plan.plan.exercisesOn(today).length,
        workoutMinutes: _plan.plan.minutesOn(today),
        workoutDone: _plan.completedDays.contains(today),
        onStartWorkout: _openWorkout,
        onOpenNutrition: _openNutrition,
        onWaterTap: _openNutrition,
        onChatWithCoach: () => _goTab(FormaBottomNav.coachIndex),
        onProfileTap: _openProfile,
        onAddFood: _nutrition.addFood,
        onEstimateMeal: _nutrition.estimateMeal,
        onEstimateMealPhoto: _estimateMealPhoto,
        onRequirePro: _requirePro,
        hasPaidAccess: _subscription.info.isPaid,
        foodImageEnabled: _coach.canAnalyzeFoodImage,
        photoUsage: _coach.photoUsage,
        onRefreshPhotoUsage: _coach.refreshPhotoUsage,
        onRefreshFoodImageAccess: _refreshFoodImageAccess,
        reminder: nudge,
        onReminderAction: nudge == null ? null : () => _onReminderAction(nudge),
        onReminderDismiss: nudge == null
            ? null
            : () => _reminders.dismiss(nudge.kind),
        loadError: nutritionFailed ? _nutrition.error : null,
        syncNotice: sync.needsAttention ? sync.title : null,
        onRetry: _nutrition.load,
      ),
      TrainScreen(
        controller: _plan,
        goal: _goal,
        available: _available,
        navIndex: FormaBottomNav.workoutsIndex,
        onNavTap: _goTab,
        onOpenWorkout: _openWorkout,
        onEditPlan: _openPlanEditor,
      ),
      CoachScreen(
        controller: _coach,
        onRequirePro: _requirePro,
        hasPaidAccess: _subscription.info.isPaid,
        shortcuts: _coachShortcuts(),
        onOpenPlans: _openPlans,
        onOpenFaq: _openFaq,
        onOpenSupport: _openSupport,
        navIndex: FormaBottomNav.coachIndex,
        onNavTap: _goTab,
      ),
      ProgressScreen(
        data: _progress.data,
        loading:
            _progress.status == LoadStatus.idle ||
            _progress.status == LoadStatus.loading,
        error: _progress.status == LoadStatus.error ? _progress.error : null,
        onRetry: _progress.load,
        onLogWeight: _progress.logWeight,
        navIndex: FormaBottomNav.progressIndex,
        onNavTap: _goTab,
        onAskCoach: () => _goTab(FormaBottomNav.coachIndex),
      ),
      MoreScreen(
        user: _user,
        navIndex: FormaBottomNav.moreIndex,
        onNavTap: _goTab,
        onOpenProfile: _openProfile,
        onOpenNutrition: _openNutrition,
        onOpenGroups: _openGroups,
        onGoalsAndPlan: _openGoalsPlan,
        onNotifications: _openNotifications,
        onUnitsAndLanguage: () =>
            showLanguageSheet(context),
        onLogOut: _logOut,
        onChangePassword: _openChangePassword,
        planName: _subscription.info.planName,
        onOpenPlans: _openPlans,
        onOpenFaq: _openFaq,
        onOpenSupport: _openSupport,
        onCheckUpdates: platformSupportsApkUpdates
            ? _checkUpdatesManually
            : null,
        onOpenAdmin: (FeatureFlags.showAdminEntry || _isAdmin)
            ? _openAdmin
            : null,
        syncTitle: sync.title,
        syncDetail: sync.detail,
        onSyncNow: _openSync,
      ),
    ];

    return IndexedStack(
      index: _index,
      children: [
        for (final (i, t) in tabs.indexed)
          TickerMode(
            enabled: i == _index,
            child: ScaffoldMessenger(child: t),
          ),
      ],
    );
  }
}
