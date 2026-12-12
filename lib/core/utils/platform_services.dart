import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

/// The only file that touches platform plugins for updates, so the update
/// logic (AppUpdateController) stays plain Dart and testable.

/// "1.0.0+1" (version name + build number) of the installed app.
Future<String> installedAppVersion() async {
  final i = await PackageInfo.fromPlatform();
  return i.buildNumber.isEmpty ? i.version : '${i.version}+${i.buildNumber}';
}

/// Opens [url] in the phone's browser / download manager (outside the app).
/// The Spring Boot server answers with a redirect and the browser follows it.
Future<bool> openExternalUrl(String url) =>
    launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);

/// The update flow installs an APK, which only Android can do.
bool get platformSupportsApkUpdates =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
