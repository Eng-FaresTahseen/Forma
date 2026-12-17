import '../core/l10n/app_locale.dart';
import '../core/network/api_client.dart';
import '../core/network/api_config.dart';
import '../core/network/api_exception.dart';
import '../core/utils/json_utils.dart';
import '../models/coach_models.dart';

/// /api/ai-key  (optional: the user's OWN Gemini key)
///   GET    -> {enabled, hasOwnKey, hint}
///   POST   {apiKey} -> same (the server checks the key with Google first)
///   DELETE -> same (back to the shared key)
/// The key travels only over HTTPS to our server and is never kept on the phone.
class AiKeyRepository {
  AiKeyRepository(this._api);
  final ApiClient _api;

  Future<AiKeyStatus> status() async => AiKeyStatus.fromJson(
    asObject(await _api.get(ApiConfig.url('ai-key')).onlineOnly('AI key'.tr)),
  );

  Future<AiKeyStatus> save(String apiKey) async => AiKeyStatus.fromJson(
    asObject(
      await _api
          .post(ApiConfig.url('ai-key'), body: {'apiKey': apiKey.trim()})
          .onlineOnly('Saving your AI key'.tr),
    ),
  );

  Future<AiKeyStatus> remove() async => AiKeyStatus.fromJson(
    asObject(
      await _api
          .delete(ApiConfig.url('ai-key'))
          .onlineOnly('Removing your AI key'.tr),
    ),
  );
}
