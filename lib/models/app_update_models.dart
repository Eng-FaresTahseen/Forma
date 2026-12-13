import '../core/utils/app_version.dart';

/// What the update check tells the app. UI model: `HttpAppUpdateRepository`
/// maps GET /api/app-updates/check into it (the server speaks in build
/// numbers; the app compares "1.4.0+14"-style versions).
enum UpdateStatus { upToDate, optional, mandatory }

class AppUpdateInfo {
  /// Newest version available, e.g. "1.3.0" or "1.3.0+14".
  final String latestVersion;

  /// Oldest version still allowed to run. Anything older MUST update.
  final String minSupportedVersion;

  /// What is new (plain text, may be empty).
  final String notes;

  /// Address on the Spring Boot server that redirects to the APK. The app
  /// opens it as given and lets the server's redirect do the rest.
  final String downloadUrl;

  const AppUpdateInfo({
    required this.latestVersion,
    this.minSupportedVersion = '0.0.0',
    this.notes = '',
    this.downloadUrl = '',
  });

  UpdateStatus statusFor(String currentVersion) {
    if (compareVersions(currentVersion, minSupportedVersion) < 0) {
      return UpdateStatus.mandatory;
    }
    if (compareVersions(currentVersion, latestVersion) < 0) {
      return UpdateStatus.optional;
    }
    return UpdateStatus.upToDate;
  }
}
