import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/l10n/app_locale.dart';
import '../core/network/api_exception.dart';
import '../data/coach_local_store.dart';
import '../data/coach_repository.dart';
import '../models/ai_structured_models.dart';
import '../models/coach_models.dart';

/// The AI coach conversation. Screens never call the repository: they read
/// [messages] and call [send], [retry] or [clear].
class CoachController extends ChangeNotifier {
  CoachController(
    this._repo,
    this._store, {
    required this._firstName,
    this.onPremiumRequired,
    this.prepareWorkoutAction,
    this.onWorkoutPlanUpdated,
  }) {
    _messages = [_greeting()];
  }

  final CoachRepository _repo;
  final CoachLocalStore _store;
  final String _firstName;

  /// Called for a legacy photo-plan denial (402/403) so the app can refresh
  /// the plan and show the existing upgrade flow to Free users.
  final VoidCallback? onPremiumRequired;

  /// Flushes and refreshes the offline-first workout outbox before the backend
  /// applies a remote action. Returns false while local changes remain pending.
  final Future<bool> Function()? prepareWorkoutAction;

  /// Receives the authoritative PlanDto returned by the backend after apply.
  final Future<void> Function(Map<String, dynamic> plan)? onWorkoutPlanUpdated;

  late List<ChatMessage> _messages;
  bool _waiting = false;
  CoachAvailability? _availability;
  bool _disposed = false;
  String? _lastFailed;
  Uint8List? _lastFailedPhoto;
  String? _lastFailedResponseType;
  AiUsage? _usage;
  FoodAnalysisUsage? _photoUsage;
  String? _busyWorkoutActionId;
  final Map<String, String> _workoutActionErrors = {};

  List<ChatMessage> get messages => List.unmodifiable(_messages);
  bool get waiting => _waiting;
  String? get busyWorkoutActionId => _busyWorkoutActionId;
  String? workoutActionError(String id) => _workoutActionErrors[id];

  /// Null until the first check.
  CoachAvailability? get availability => _availability;

  /// Today's text-chat allowance (separate from photo analyses).
  AiUsage? get usage => _usage;

  /// Today's food-photo allowance, independent of the chat allowance.
  FoodAnalysisUsage? get photoUsage => _photoUsage;

  bool get canUseCoach => _usage?.monthly?.allowsCoach ?? true;
  bool get canUseWorkoutPlan => _usage?.monthly?.allowsWorkoutPlan ?? true;
  bool get canUseNutritionPlan => _usage?.monthly?.allowsNutritionPlan ?? true;
  bool get canUseFoodImage => _usage?.monthly?.allowsFoodImage ?? true;
  bool get canAnalyzeFoodImage => canUseFoodImage && !monthlyChatBlocked;

  bool get dailyChatBlocked => _usage?.exhausted ?? false;
  bool get monthlyChatBlocked => _usage?.monthly?.exhausted ?? false;

  /// Daily or monthly general AI allowance is exhausted, or COACH is
  /// explicitly disabled by the backend.
  bool get chatBlocked =>
      dailyChatBlocked || monthlyChatBlocked || !canUseCoach;

  bool get workoutPlanBlocked =>
      dailyChatBlocked || monthlyChatBlocked || !canUseWorkoutPlan;
  bool get nutritionPlanBlocked =>
      dailyChatBlocked || monthlyChatBlocked || !canUseNutritionPlan;

  /// Photo requests use FOOD_IMAGE, the shared monthly token cap, and their
  /// own daily image counter (not the daily chat-message counter).
  bool get photoBlocked =>
      !canAnalyzeFoodImage || (_photoUsage?.exhausted ?? false);

  /// Kept as a compatibility alias for any older call site. It refers only
  /// to text chat, never to meal-photo analysis.
  bool get blocked => chatBlocked;

  /// True when the last question failed and can be sent again once.
  bool get canRetry =>
      (_lastFailed != null || _lastFailedPhoto != null) && !_waiting;

  ChatMessage _greeting() => ChatMessage(
    'Hi $_firstName! I am Shafeq, your personal fitness coach in Forma. '
    'Ask me about your workout, meals or progress.',
    isUser: false,
  );

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  /// Restores the saved chat and independently checks both AI allowances.
  Future<void> load() async {
    final saved = await _store.load();
    // Do not overwrite a conversation that already started.
    if (saved.isNotEmpty && _messages.length <= 1 && !_waiting) {
      _messages = saved;
      notifyListeners();
    }
    await Future.wait([refreshUsage(), refreshPhotoUsage()]);
    await _checkAvailability();
  }

  Future<void> _checkAvailability() async {
    final a = await _repo.availability();
    if (a != _availability) {
      _availability = a;
      notifyListeners();
    }
  }

  bool _allowsTextRequest(String? responseType) {
    if (dailyChatBlocked || monthlyChatBlocked) return false;
    return switch (responseType?.toUpperCase()) {
      'WORKOUT_PLAN' => canUseWorkoutPlan,
      'NUTRITION_PLAN' => canUseNutritionPlan,
      _ => canUseCoach,
    };
  }

  /// Sends a question, optionally with a meal [photo]. Photo analysis uses its
  /// own daily allowance and is not blocked by exhausted daily chat messages.
  /// It still shares the plan-level monthly AI token allowance.
  ///
  /// Normal text requests use AUTO so Shafeq can choose a message and/or plan widgets.
  /// [responseType] keeps explicit shortcut types ('WORKOUT_PLAN' or 'NUTRITION_PLAN').
  Future<void> send(
    String raw, {
    Uint8List? photo,
    String? responseType,
    bool allowRetry = true,
  }) async {
    final text = raw.trim();
    if ((text.isEmpty && photo == null) || _waiting) return;
    if (photo != null ? photoBlocked : !_allowsTextRequest(responseType)) {
      return;
    }

    final history = historyForServer(_messages); // before the new message
    _messages = [
      for (final m in _messages)
        if (!m.isError) m,
      ChatMessage(
        text.isEmpty ? 'Photo of my meal'.tr : text,
        isUser: true,
        photo: photo,
      ),
    ];
    _clearRetryState();
    _waiting = true;
    notifyListeners();

    try {
      // A meal photo goes to the food-analysis endpoint (its own allowance).
      final reply = photo != null
          ? await _repo.analyzeFood(photo, note: text)
          : await _repo.chat(
              text,
              history: history,
              responseType: responseType,
            );
      if (reply.usage != null) _usage = reply.usage!.keepingMonthly(_usage);
      if (photo == null) _availability = CoachAvailability.available;
      _messages = [
        ..._messages,
        ChatMessage(
          reply.text,
          isUser: false,
          flagged: reply.flagged,
          structured: reply.structured,
          structuredBlocks: reply.structuredBlocks,
          historyText: reply.historyText,
        ),
      ];
      _clearRetryState();
      unawaited(_store.save(_messages));
    } on ApiException catch (e) {
      final code = e.code?.toUpperCase();
      final featureDisabled = code == 'AI_FEATURE_DISABLED';
      final monthlyQuotaExhausted = code == 'AI_QUOTA_EXHAUSTED';
      final dailyQuotaExhausted = e.statusCode == 429;

      // A 403 is not automatically a Free-plan denial: explicit feature and
      // monthly quota errors are handled as permanent AI-access errors first.
      final needsPremium =
          photo != null &&
          !featureDisabled &&
          !monthlyQuotaExhausted &&
          !dailyQuotaExhausted &&
          (e.statusCode == 402 || e.statusCode == 403);
      final permanent =
          featureDisabled ||
          monthlyQuotaExhausted ||
          dailyQuotaExhausted ||
          needsPremium ||
          (photo != null && e.statusCode == 413);

      _fail(
        text,
        e.message,
        retry: allowRetry && !permanent,
        photo: photo,
        responseType: responseType,
      );

      if (needsPremium) onPremiumRequired?.call();
      if (photo == null) unawaited(_checkAvailability());
    } catch (_) {
      _fail(
        text,
        'Sorry, something went wrong. Please try again.'.tr,
        retry: allowRetry,
        photo: photo,
        responseType: responseType,
      );
    }

    _waiting = false;
    notifyListeners();
    if (photo != null) {
      // Photo analyses consume the shared monthly AI token allowance too,
      // even though their daily image counter is separate from chat.
      unawaited(() async {
        await Future.wait([refreshPhotoUsage(), refreshUsage()]);
      }());
    } else {
      unawaited(refreshUsage());
    }
  }

  /// Applies the backend-stored workout proposal. The client sends only the
  /// action ID; the backend owns the payload, validation and execution.
  Future<void> applyWorkoutAction(String actionId) async {
    if (_busyWorkoutActionId != null) return;
    _busyWorkoutActionId = actionId;
    _workoutActionErrors.remove(actionId);
    notifyListeners();
    try {
      final ready = await (prepareWorkoutAction?.call() ?? Future.value(true));
      if (!ready) {
        throw ApiException(
          'Your workout changes are still syncing. Please sync them and try again.'.tr,
        );
      }

      final result = await _repo.confirmWorkoutAction(actionId);
      if (result.action.isApplied && result.workoutPlan == null) {
        throw const FormatException(
          'An applied workout action did not include its updated workout plan.',
        );
      }
      if (result.action.isApplied && result.workoutPlan != null) {
        await onWorkoutPlanUpdated?.call(result.workoutPlan!);
      }
      _replaceWorkoutAction(result.action);
      if (result.action.isExpired) {
        _workoutActionErrors[actionId] =
            'This proposal has expired. Ask Shafeq to create a new one.'.tr;
      }
    } on ApiException catch (e) {
      _workoutActionErrors[actionId] = friendlyError(e);
      // A timeout may happen after the server commits. Confirmation is
      // idempotent, so retrying is safe. Refresh terminal states when possible.
      if (e.statusCode == 409 || e.statusCode == 410) {
        try {
          _replaceWorkoutAction(await _repo.getWorkoutAction(actionId));
        } on Object {
          // Keep the original safe request error if status refresh also fails.
        }
      }
    } on Object catch (e, st) {
      debugPrint('[coach] workout action apply failed: $e\n$st');
      _workoutActionErrors[actionId] =
          'Something went wrong while applying this workout. Please try again.'.tr;
    } finally {
      _busyWorkoutActionId = null;
      notifyListeners();
    }
  }

  /// Rejects a pending proposal. No workout data is sent by Flutter.
  Future<void> rejectWorkoutAction(String actionId) async {
    if (_busyWorkoutActionId != null) return;
    _busyWorkoutActionId = actionId;
    _workoutActionErrors.remove(actionId);
    notifyListeners();
    try {
      final action = await _repo.rejectWorkoutAction(actionId);
      _replaceWorkoutAction(action);
      if (action.isExpired) {
        _workoutActionErrors[actionId] =
            'This proposal has expired.'.tr;
      }
    } on ApiException catch (e) {
      _workoutActionErrors[actionId] = friendlyError(e);
      if (e.statusCode == 409 || e.statusCode == 410) {
        try {
          _replaceWorkoutAction(await _repo.getWorkoutAction(actionId));
        } on Object {
          // Keep the original safe request error.
        }
      }
    } on Object catch (e, st) {
      debugPrint('[coach] workout action rejection failed: $e\n$st');
      _workoutActionErrors[actionId] =
          'Something went wrong while dismissing this proposal.'.tr;
    } finally {
      _busyWorkoutActionId = null;
      notifyListeners();
    }
  }

  void _replaceWorkoutAction(AiWorkoutAction action) {
    AiStructuredReply? update(AiStructuredReply? value) {
      if (value is AiWorkoutPlanReply && value.action?.id == action.id) {
        return value.copyWith(action: action);
      }
      return value;
    }

    var changed = false;
    _messages = [
      for (final message in _messages)
        () {
          final single = update(message.structured);
          final blocks = [
            for (final block in message.structuredBlocks) update(block)!,
          ];
          if (single == message.structured &&
              _sameStructuredList(blocks, message.structuredBlocks)) {
            return message;
          }
          changed = true;
          return ChatMessage(
            message.text,
            isUser: message.isUser,
            flagged: message.flagged,
            isError: message.isError,
            photo: message.photo,
            hadPhoto: message.hadPhoto,
            structured: single,
            structuredBlocks: blocks,
            historyText: message.historyText,
          );
        }(),
    ];
    if (changed) unawaited(_store.save(_messages));
    notifyListeners();
  }

  bool _sameStructuredList(
    List<AiStructuredReply> a,
    List<AiStructuredReply> b,
  ) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (!identical(a[i], b[i])) return false;
    }
    return true;
  }

  /// Answers a [CoachShortcut] on the phone: no AI call, so it also works when
  /// the daily allowance is used up. Adds the question and an answer with a
  /// card (or [CoachShortcut.emptyText] when there is nothing to show yet).
  void showShortcut(CoachShortcut s) {
    if (_waiting) return;
    final card = s.build();
    _messages = [
      for (final m in _messages)
        if (!m.isError) m,
      ChatMessage(s.label, isUser: true),
      ChatMessage(
        card == null ? s.emptyText : s.intro,
        isUser: false,
        structured: card,
      ),
    ];
    _clearRetryState();
    notifyListeners();
    unawaited(_store.save(_messages));
  }

  /// Re-reads today's chat allowance and monthly feature entitlements.
  Future<void> refreshUsage() async {
    final u = await _repo.usage();
    if (u != null) {
      // This endpoint is authoritative for monthly entitlements. A missing
      // monthly block means use the legacy permissive behavior.
      _usage = u;
      notifyListeners();
    }
  }

  /// Re-reads the independent daily photo-analysis allowance.
  Future<FoodAnalysisUsage?> refreshPhotoUsage() async {
    final u = await _repo.foodAnalysisUsage();
    if (u != null) {
      _photoUsage = u;
      notifyListeners();
    }
    return _photoUsage;
  }

  void _fail(
    String question,
    String message, {
    bool retry = true,
    Uint8List? photo,
    String? responseType,
  }) {
    _lastFailed = retry ? question : null;
    _lastFailedPhoto = retry ? photo : null;
    _lastFailedResponseType = retry ? responseType : null;
    _messages = [
      ..._messages,
      ChatMessage(message, isUser: false, isError: true),
    ];
  }

  void _clearRetryState() {
    _lastFailed = null;
    _lastFailedPhoto = null;
    _lastFailedResponseType = null;
  }

  /// Sends the failed question one more time, preserving its original request
  /// type. A retry attempt itself cannot create another retry button.
  Future<void> retry() async {
    final text = _lastFailed;
    final photo = _lastFailedPhoto;
    final responseType = _lastFailedResponseType;
    if ((text == null && photo == null) || _waiting) return;

    final m = [..._messages];
    if (m.isNotEmpty && m.last.isError) m.removeLast();
    if (m.isNotEmpty && m.last.isUser) m.removeLast();
    _messages = m;
    _clearRetryState();
    await send(
      text ?? '',
      photo: photo,
      responseType: responseType,
      allowRetry: false,
    );
  }

  /// Starts a fresh conversation (also removes the copy on the phone).
  Future<void> clear() async {
    if (_waiting) return;
    _messages = [_greeting()];
    _clearRetryState();
    notifyListeners();
    await _store.clear();
  }
}
