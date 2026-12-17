import '../l10n/app_locale.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../network/api_exception.dart';

class GoogleAuth {
  static const String serverClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
  );

  static bool _initialized = false;

  Future<String?> idToken() async {
    if (serverClientId.isEmpty) {
      throw ApiException(
        'Google sign-in is not set up in this build. Run the app with '
        '--dart-define=GOOGLE_SERVER_CLIENT_ID=<your web client id> '
        '(see lib/docs/GOOGLE_SIGN_IN_SETUP.md).'.tr,
      );
    }

    final signIn = GoogleSignIn.instance;
    try {
      if (!_initialized) {
        await signIn.initialize(serverClientId: serverClientId);
        _initialized = true;
      }
      if (!signIn.supportsAuthenticate()) {
        throw ApiException(
          'Google sign-in is not available on this device. Use email and password.'.tr,
        );
      }

      final account = await signIn.authenticate();
      final token = account.authentication.idToken;
      if (token == null || token.isEmpty) {
        throw ApiException(
          'Google did not give a sign-in token. Please try again.'.tr,
        );
      }
      return token;
    } on GoogleSignInException catch (e) {
      // Debug console only: debugPrint also prints in release builds, and a
      // raw platform error must not end up in a user's device log.
      if (kDebugMode) {
        debugPrint('GOOGLE SIGN-IN ERROR -> code=${e.code}');
      }
      switch (e.code) {
        case GoogleSignInExceptionCode.canceled:
        case GoogleSignInExceptionCode.interrupted:
          return null;
        case GoogleSignInExceptionCode.clientConfigurationError:
        case GoogleSignInExceptionCode.providerConfigurationError:
          throw ApiException(
            'Google sign-in is not configured correctly for this app. Check the '
            'package name and SHA-1 in Google Cloud (see '
            'lib/docs/GOOGLE_SIGN_IN_SETUP.md).'.tr,
          );
        default:
          throw ApiException(
            'Google sign-in failed. Check your internet connection and try again.'.tr,
          );
      }
    }
  }

  Future<void> signOut() async {
    if (!_initialized) return;
    try {
      await GoogleSignIn.instance.signOut();
    } catch (_) {}
  }
}
