import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../core/l10n/app_locale.dart';
import '../core/network/api_client.dart';
import '../core/network/api_config.dart';
import '../core/network/api_exception.dart';
import '../core/utils/json_utils.dart';
import '../core/utils/meal_photo_limits.dart';
import '../models/ai_structured_models.dart';
import '../models/coach_models.dart';

/// /api/coach/*
///   POST chat  {message, history?: [{role: user|coach, text}], responseType?}
///        -> {reply, plan, remaining, dailyLimit, type, data, blocks}
///        type AUTO can contain ordered MESSAGE / WORKOUT_PLAN / NUTRITION_PLAN blocks;
///        legacy TEXT and explicit single-plan response types remain supported.
///   POST actions/{id}/confirm -> {action, workoutPlan} (no request body)
///   POST actions/{id}/reject  -> WorkoutActionData (no request body)
///   GET  actions/{id}         -> WorkoutActionData
///   POST food-analysis (multipart: image, note?) -> same envelope, type
///        FOOD_ANALYSIS. Pro only: a Free user gets 403.
///   GET  usage -> {plan, remaining, dailyLimit}
/// The AI provider key lives on the server only - never in the app.
class CoachRepository {
  CoachRepository(this._api);
  final ApiClient _api;

  /// [responseType]: null / 'TEXT', 'WORKOUT_PLAN' or 'NUTRITION_PLAN'.
  Future<CoachReply> chat(
    String message, {
    List<Map<String, String>> history = const [],
    String? responseType,
  }) async {
    final j = asObject(
      await _api
          .post(
            ApiConfig.url('coach', 'chat'),
            body: {
              'message': message.length > 2000
                  ? message.substring(0, 2000)
                  : message,
              if (history.isNotEmpty) 'history': history,
              // AUTO lets Shafeq choose plain text, workout widgets, nutrition
              // widgets, or a combination. Explicit shortcut types remain supported.
              'responseType': responseType ?? 'AUTO',
            },
            // The AI can take a while (queue + provider).
            receiveTimeout: const Duration(seconds: 60),
          )
          .onlineOnly('Shafeq'.tr),
    );

    final rawBlocks = asObjects(j['blocks']);
    // Milestone 1 stores the actionable proposal at data.action while the
    // ordered display blocks remain at the response's top-level `blocks`.
    final action = AiWorkoutAction.tryParse(
      asObject(asObject(j['data'])['action']),
    );
    var actionAttached = false;

    if (rawBlocks.isNotEmpty) {
      final messages = <String>[];
      final structured = <AiStructuredReply>[];

      for (final block in rawBlocks) {
        final type = asString(block['type']).toUpperCase();
        if (type == 'MESSAGE') {
          final value = asString(block['text']).trim();
          if (value.isNotEmpty) messages.add(value);
          continue;
        }

        final candidateAction =
            !actionAttached && type == 'WORKOUT_PLAN' ? action : null;
        final reply = _structured(
          type,
          asObject(block['data']),
          action: candidateAction,
        );
        if (reply != null) {
          structured.add(reply);
          if (reply is AiWorkoutPlanReply && reply.action != null) {
            actionAttached = true;
          }
        }
      }

      final visibleText = messages.join('\n\n').trim();
      final fallback = asString(j['reply'], visibleText);
      return CoachReply(
        visibleText.isNotEmpty
            ? visibleText
            : (structured.isNotEmpty ? 'Your plan is ready.'.tr : fallback),
        flagged: asBool(j['flagged']),
        structured: structured.isEmpty ? null : structured.first,
        structuredBlocks: structured,
        historyText: fallback,
        usage: j['dailyLimit'] is num ? AiUsage.fromJson(j) : null,
      );
    }

    final legacyStructured = _structured(
      asString(j['type']),
      asObject(j['data']),
      action: action,
    );
    return CoachReply(
      asString(j['reply'], 'Sorry, I have no answer right now.'.tr),
      flagged: asBool(j['flagged']),
      structured: legacyStructured,
      structuredBlocks: legacyStructured == null
          ? const []
          : [legacyStructured],
      historyText: asString(j['reply']),
      usage: j['dailyLimit'] is num ? AiUsage.fromJson(j) : null,
    );
  }

  /// Pro: a meal photo -> structured calories and macros. Saves nothing.
  /// A Free user gets an [ApiException] with statusCode 403.
  Future<CoachReply> analyzeFood(Uint8List image, {String note = ''}) async {
    final r = await analyzeFoodPhoto(_api, image, note: note);
    return CoachReply(r.reply, structured: r.analysis);
  }

  static AiStructuredReply? _structured(
    String type,
    Map<String, dynamic> data, {
    AiWorkoutAction? action,
  }) {
    if (data.isEmpty) return null;
    switch (type.toUpperCase()) {
      case 'WORKOUT_PLAN':
        final parsed = AiWorkoutPlanReply.fromJson(data);
        final p = action == null ? parsed : parsed.copyWith(action: action);
        return p.isEmpty ? null : p;
      case 'NUTRITION_PLAN':
        final p = AiNutritionPlanReply.fromJson(data);
        return p.isEmpty ? null : p;
      default:
        return null;
    }
  }

  /// GET /api/coach/actions/{id}. The server returns the owned action directly.
  Future<AiWorkoutAction> getWorkoutAction(String id) async {
    final json = asObject(
      await _api
          .get(ApiConfig.url('coach', 'actions/$id'))
          .onlineOnly('Shafeq'.tr),
    );
    return AiWorkoutAction.fromJson(json);
  }

  /// POST /api/coach/actions/{id}/confirm. No payload is accepted by the API;
  /// the backend always executes its persisted proposal.
  Future<WorkoutActionExecutionResult> confirmWorkoutAction(String id) async {
    final json = asObject(
      await _api
          .post(ApiConfig.url('coach', 'actions/$id/confirm'))
          .onlineOnly('Shafeq'.tr),
    );
    final actionJson = asObject(json['action']);
    final planJson = json['workoutPlan'];
    return WorkoutActionExecutionResult(
      action: AiWorkoutAction.fromJson(actionJson),
      workoutPlan: planJson is Map
          ? Map<String, dynamic>.from(planJson)
          : null,
    );
  }

  /// POST /api/coach/actions/{id}/reject. No request body.
  Future<AiWorkoutAction> rejectWorkoutAction(String id) async {
    final json = asObject(
      await _api
          .post(ApiConfig.url('coach', 'actions/$id/reject'))
          .onlineOnly('Shafeq'.tr),
    );
    return AiWorkoutAction.fromJson(json);
  }

  /// Today's AI allowance, or null when it cannot be read (offline...).
  Future<AiUsage?> usage() async {
    try {
      return AiUsage.fromJson(
        asObject(await _api.get(ApiConfig.url('coach', 'usage'))),
      );
    } on ApiException {
      return null;
    }
  }

  /// Separate daily photo-analysis allowance. A failure to read it is
  /// represented as null; the upload endpoint remains authoritative.
  Future<FoodAnalysisUsage?> foodAnalysisUsage() async {
    try {
      return FoodAnalysisUsage.fromJson(
        asObject(await _api.get(ApiConfig.url('coach', 'food-analysis/usage'))),
      );
    } on ApiException {
      return null;
    }
  }

  /// GET /api/coach/status. A failed request is [CoachAvailability.unknown],
  /// never "available".
  Future<CoachAvailability> availability() async {
    try {
      final j = asObject(await _api.get(ApiConfig.url('coach', 'status')));
      return switch (j['available']) {
        true => CoachAvailability.available,
        false => CoachAvailability.unavailable,
        _ => CoachAvailability.unknown,
      };
    } on ApiException {
      return CoachAvailability.unknown;
    }
  }
}

/// The answer of POST /api/coach/food-analysis.
class FoodAnalysisResult {
  final String reply;
  final AiFoodAnalysisReply analysis;
  const FoodAnalysisResult(this.reply, this.analysis);
}

/// POST /api/coach/food-analysis (multipart/form-data: `image`, optional
/// `note` up to 300 characters). JPEG, PNG or WebP up to 3 MB; the server
/// checks the real bytes, so the part is labelled from them.
Future<FoodAnalysisResult> analyzeFoodPhoto(
  ApiClient api,
  Uint8List image, {
  String note = '',
}) async {
  if (image.length > mealPhotoMaxBytes) {
    throw const ApiException(
      'This photo is too large. Choose a smaller image and try again.',
      statusCode: 413,
    );
  }
  final (ext, mime) = _sniffImage(image);
  final trimmed = note.trim();
  final form = FormData.fromMap({
    'image': MultipartFile.fromBytes(
      image,
      filename: 'meal.$ext',
      contentType: DioMediaType.parse(mime),
    ),
    if (trimmed.isNotEmpty)
      'note': trimmed.length > 300 ? trimmed.substring(0, 300) : trimmed,
  });
  final j = asObject(
    await api
        .post(
          ApiConfig.url('coach', 'food-analysis'),
          body: form,
          receiveTimeout: const Duration(seconds: 60),
        )
        .onlineOnly('Photo analysis'.tr),
  );
  return FoodAnalysisResult(
    asString(j['reply']),
    AiFoodAnalysisReply.fromJson(asObject(j['data'])),
  );
}

/// (extension, mime type) from the first bytes; JPEG when unknown.
(String, String) _sniffImage(Uint8List b) {
  if (b.length > 12 &&
      b[0] == 0x52 &&
      b[1] == 0x49 &&
      b[2] == 0x46 &&
      b[3] == 0x46 &&
      b[8] == 0x57 &&
      b[9] == 0x45 &&
      b[10] == 0x42 &&
      b[11] == 0x50) {
    return ('webp', 'image/webp');
  }
  if (b.length > 4 &&
      b[0] == 0x89 &&
      b[1] == 0x50 &&
      b[2] == 0x4E &&
      b[3] == 0x47) {
    return ('png', 'image/png');
  }
  return ('jpg', 'image/jpeg');
}
