import '../core/l10n/app_locale.dart';
import 'package:flutter/foundation.dart';

import '../core/network/api_exception.dart';
import '../data/app_update_repository.dart';
import '../models/app_update_models.dart';

/// Turns a download address from the server into the one the app may open, or
/// null when it must not be opened.
///
/// The app opens ONLY addresses on the Spring Boot server itself (the server
/// then redirects to the APK). A relative path ("/...") is placed on
/// [apiBase]. Anything on another host, or plain http outside local
/// development, is refused, so a tampered response cannot send the user to an
/// arbitrary site.
String? resolveDownloadUrl(String raw, String apiBase) {
  final value = raw.trim();
  if (value.isEmpty) return null;
  final base = Uri.tryParse(apiBase);
  if (base == null || base.host.isEmpty) return null;
  final uri = value.startsWith('/')
      ? Uri.tryParse('${base.scheme}://${base.authority}$value')
      : Uri.tryParse(value);
  if (uri == null || uri.host.isEmpty) return null;
  if (uri.host != base.host) return null;
  if (uri.scheme != 'https' &&
      !(uri.scheme == 'http' && base.scheme == 'http')) {
    return null;
  }
  return uri.toString();
}

/// Checks for a newer app version and opens the download.
///
/// * Optional update: shown once per version (the user can say "Later").
/// * Mandatory update: shown again every time; it cannot be dismissed.
/// * A failed check is silent at start-up. Only a check the user asked for
///   ([check] with `manual: true`) reports its problem.
class AppUpdateController extends ChangeNotifier {
  AppUpdateController(
    this._repo, {
    required this.currentVersion,
    required this.openUrl,
    required this.apiBase,
    required this.readDismissed,
    required this.saveDismissed,
    this.enabled = true,
  });

  final AppUpdateRepository _repo;

  /// e.g. "1.0.0+1".
  final Future<String> Function() currentVersion;

  /// Opens an address outside the app; false when nothing could open it.
  final Future<bool> Function(String url) openUrl;
  final String apiBase;
  final Future<String?> Function() readDismissed;
  final Future<void> Function(String version) saveDismissed;

  /// False on platforms that cannot install an APK (iOS): no check at all.
  final bool enabled;

  bool _disposed = false;
  bool _checking = false;
  AppUpdateInfo? _info;
  UpdateStatus _status = UpdateStatus.upToDate;
  String? _dismissed;
  String? _checkError;

  AppUpdateInfo? get info => _info;
  UpdateStatus get status => _status;
  bool get checking => _checking;

  /// Problem of the last MANUAL check, friendly text, or null.
  String? get checkError => _checkError;
  bool get isMock => _repo.isMock;

  /// Should the update dialog be shown now?
  bool get shouldPrompt {
    final i = _info;
    if (!enabled || i == null) return false;
    if (_status == UpdateStatus.mandatory) return true;
    return _status == UpdateStatus.optional && _dismissed != i.latestVersion;
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  /// Asks the server. Returns the resulting status ([UpdateStatus.upToDate]
  /// when nothing newer exists or the check failed).
  Future<UpdateStatus> check({bool manual = false}) async {
    if (!enabled || _checking) return _status;
    _checking = true;
    _checkError = null;
    notifyListeners();
    try {
      _dismissed ??= await readDismissed();
      final info = await _repo.latest();
      _info = info;
      _status = info == null
          ? UpdateStatus.upToDate
          : info.statusFor(await currentVersion());
      // A manual check is an explicit "show me": forget an earlier "Later".
      if (manual && _status == UpdateStatus.optional) _dismissed = null;
    } catch (e) {
      _checkError = manual ? friendlyError(e) : null;
    }
    _checking = false;
    notifyListeners();
    return _status;
  }

  /// "Later" on an optional update.
  Future<void> dismiss() async {
    final i = _info;
    if (i == null || _status == UpdateStatus.mandatory) return;
    _dismissed = i.latestVersion;
    await saveDismissed(i.latestVersion);
    notifyListeners();
  }

  /// Opens the server's download address. The server redirects to the APK.
  /// Returns a friendly problem text, or null on success.
  Future<String?> download() async {
    final i = _info;
    if (i == null) return 'There is nothing to download right now.'.tr;
    final url = resolveDownloadUrl(i.downloadUrl, apiBase);
    if (url == null) {
      return 'The download link is not available. Please try again later.'.tr;
    }
    try {
      // The real server's download endpoint needs the login token: the
      // repository fetches the redirect target (the APK address) for us.
      final target = await _repo.resolveDownload(url) ?? url;
      final ok = await openUrl(target);
      return ok ? null : 'Could not open the download. Please try again.'.tr;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Could not open the download. Please try again.'.tr;
    }
  }
}
