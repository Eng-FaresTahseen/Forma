import 'package:google_sign_in/google_sign_in.dart';
import '../network/api_exception.dart';

/// "Continue with Google": shows Google's account sheet and returns an ID token.
/// The token is then sent to the backend (POST /api/auth/google), which has Google verify it.
/// The app never sees the user's Google password.
///
/// [serverClientId] is the OAuth client id of type "Web application" from Google Cloud Console
/// (the SAME value as the backend's GOOGLE_CLIENT_ID). Pass it when running or building:
///
///   flutter run --dart-define=GOOGLE_SERVER_CLIENT_ID=1234-abc.apps.googleusercontent.com
///
/// Setup steps are in lib/docs/GOOGLE_SIGN_IN_SETUP.md.
class GoogleAuth {
  static const String serverClientId =
      String.fromEnvironment('GOOGLE_SERVER_CLIENT_ID');

  static bool _initialized = false;

  /// The Google ID token, or null when the user closed the Google sheet.
  /// Throws [ApiException] (message ready to show) for every real problem.
  Future<String?> idToken() async {
    if (serverClientId.isEmpty) {
      throw const ApiException(
          'Google sign-in is not set up in this build. Run the app with '
          '--dart-define=GOOGLE_SERVER_CLIENT_ID=<your web client id> '
          '(see lib/docs/GOOGLE_SIGN_IN_SETUP.md).');
    }

    final signIn = GoogleSignIn.instance;
    try {
      if (!_initialized) {
        await signIn.initialize(serverClientId: serverClientId);
        _initialized = true;
      }
      if (!signIn.supportsAuthenticate()) {
        throw const ApiException(
            'Google sign-in is not available on this device. Use email and password.');
      }

      final account = await signIn.authenticate();
      final token = account.authentication.idToken;
      if (token == null || token.isEmpty) {
        throw const ApiException(
            'Google did not give a sign-in token. Please try again.');
      }
      return token;
    } on GoogleSignInException catch (e) {
      switch (e.code) {
        case GoogleSignInExceptionCode.canceled:
        case GoogleSignInExceptionCode.interrupted:
          return null; // the user closed the sheet: not an error
        case GoogleSignInExceptionCode.clientConfigurationError:
        case GoogleSignInExceptionCode.providerConfigurationError:
          throw const ApiException(
              'Google sign-in is not configured correctly for this app. Check the '
              'package name and SHA-1 in Google Cloud (see '
              'lib/docs/GOOGLE_SIGN_IN_SETUP.md).');
        default:
          throw const ApiException(
              'Google sign-in failed. Check your internet connection and try again.');
      }
    }
  }

  /// So the next "Continue with Google" shows the account chooser again.
  /// Best effort: logging out must never fail because of this.
  Future<void> signOut() async {
    if (!_initialized) return;
    try {
      await GoogleSignIn.instance.signOut();
    } catch (_) {
      // ignore
    }
  }
}
