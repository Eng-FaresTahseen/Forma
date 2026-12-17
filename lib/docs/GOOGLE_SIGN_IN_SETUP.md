# Continue with Google: setup

The app shows Google's account sheet and gets an **ID token**. It sends the token to
`POST /api/auth/google`; the backend has Google verify it and checks that the token was made for
**your** OAuth client. So two things must match: the **Web client id** in the app and on the server.

## 1. Google Cloud Console (one time)

1. Open https://console.cloud.google.com and create (or pick) a project.
2. **APIs & Services > OAuth consent screen**: choose *External*, fill in app name and your email,
   and add yourself under **Test users** (while the app is in "Testing", only test users can sign in).
3. **APIs & Services > Credentials > Create credentials > OAuth client ID**. Create **two** clients:
   * **Web application** (any name). Copy its **Client ID**: this is the value used below as
     `<WEB_CLIENT_ID>`. No redirect URIs are needed.
   * **Android**: package name `com.ft.forma` and the **SHA-1** of the key that signs your build
     (see step 2). Nothing from this client is copied into the code; Google matches it by package + SHA-1.

## 2. Get your SHA-1

Debug builds (what Android Studio runs) are signed with the debug key:

```bash
# Windows PowerShell
keytool -list -v -keystore $env:USERPROFILE\.android\debug.keystore -alias androiddebugkey -storepass android -keypass android
```

Copy the line `SHA1: AA:BB:...` into the Android OAuth client. A release build or a teammate's computer
has a different key: add its SHA-1 as another Android client (or another fingerprint) as well.

## 3. Backend

Set the **Web** client id (several ids: separate with commas), then restart the backend:

```
GOOGLE_OAUTH_CLIENT_IDS=<WEB_CLIENT_ID>
```

In `.env` for a local server, or as an environment variable on the host (for example Vercel).

## 4. App

Run with the same Web client id (one value, two places: backend env `GOOGLE_OAUTH_CLIENT_IDS`,
Flutter compile-time define `GOOGLE_SERVER_CLIENT_ID`):

```bash
flutter run --dart-define=GOOGLE_SERVER_CLIENT_ID=<WEB_CLIENT_ID>
```

In Android Studio: **Run > Edit Configurations > Additional run args** (combine with
`--dart-define=API_BASE_URL=...` if you use a local backend, separated by a space). Do a full restart,
not a hot reload.

The emulator needs a **Google Play** system image (the icon with the Play logo in Device Manager) and
a Google account added in its Settings.

## What happens on the server

* Known Google account -> log in.
* Email already registered with a password -> `409 GOOGLE_ACCOUNT_CONFLICT`. Nothing is linked; the user
  logs in with email and password. Linking would need an authenticated flow.
* Google accounts are already verified, so they skip email verification.
* Otherwise -> a new account without a password is created; the app sends the user to onboarding.

## Troubleshooting

| Message | Cause |
|---|---|
| "not set up in this build" | The app was run without `--dart-define=GOOGLE_SERVER_CLIENT_ID=...` |
| "not configured correctly for this app" | Android client missing, wrong package name, or wrong SHA-1 |
| "Google sign-in is not available right now" (503) | For example, the backend has no `GOOGLE_OAUTH_CLIENT_IDS` |
| "Google sign-in failed" (401) | Check that the Web client id in the app is listed in the server's `GOOGLE_OAUTH_CLIENT_IDS` |
| Sheet closes / "access blocked" | Your Google account is not in **Test users** on the consent screen |
| Sheet shows no accounts | Emulator image without Google Play, or no Google account on the phone |

iOS needs extra steps (an iOS OAuth client, `GIDClientID` and the reversed client id URL scheme in
`ios/Runner/Info.plist`). They are not set up in this project.
