# App setup

## 1. pubspec.yaml

Add under `dependencies:` (keep what you already have):

```yaml
  dio: ^5.7.0
  flutter_secure_storage: ^10.0.0
  sqflite: ^2.4.1
  path: ^1.9.0
```
Then `flutter pub get`. Dart SDK 3.7+ is needed (the code uses `(_, _)` wildcards);
the app already required a recent Flutter for `activeThumbColor`.

## 2. Android

`android/app/build.gradle(.kts)`: `minSdk` must be **23 or higher** (secure storage).

`android/app/src/main/AndroidManifest.xml`, inside `<manifest>` (outside `<application>`):

```xml
<uses-permission android:name="android.permission.INTERNET"/>
```

While developing against `http://10.0.2.2:8080` (plain http), also add to the
`<application ...>` tag:

```xml
android:usesCleartextTraffic="true"
```
Remove that attribute (or move it to `android/app/src/debug/AndroidManifest.xml`) for
release builds. Release builds also refuse a non-https `API_BASE_URL` in `main()`.

## 3. Pointing the app at your server

The default is `https://forma-ft.vercel.app` (set in `core/network/api_config.dart`).
Override it only to test locally:

```
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080            # emulator -> your PC
flutter run --dart-define=API_BASE_URL=http://192.168.1.20:8080        # real phone, same Wi-Fi
flutter build apk --dart-define=API_BASE_URL=https://api.yourdomain.com
```
Every request goes to `{API_BASE_URL}/api/{feature}/{part}`.

For Continue with Google also pass the Google web client id (same value as the backend's `GOOGLE_OAUTH_CLIENT_IDS`):

```
flutter run --dart-define=GOOGLE_SERVER_CLIENT_ID=1234-abc.apps.googleusercontent.com
```
Several defines can be combined in the same command (or in Android Studio's Additional run args).

## 4. How the app is organised

```
lib/
  main.dart                  gate: splash | auth | verify email | onboarding | app
  core/network/              ApiClient (Dio), JWT refresh, token storage, errors
  core/utils/ core/widgets/  helpers and the shared UI kit (forma_ui.dart)
  core/theme/                colours + theme
  models/                    plain Dart models with fromJson / toJson
  data/                      one repository per feature (auth, workout, nutrition...)
  state/                     ChangeNotifier controllers (session, plan, nutrition...)
  screens/                   UI only: no HTTP inside screens
```
Rule: screens never call Dio. They call a controller or a callback; controllers call
repositories; repositories call `ApiClient`.

## 5. Behaviour you should know

* Logging out (or a rejected refresh token) clears the stored tokens, closes every
  open page and shows the welcome screen.
* No network at start-up keeps you logged in and shows "Try again".
* Plan edits are optimistic and sent in order. If one fails the plan reloads from the
  server and a message is shown.
* Continue with Google sends Google's ID token to `POST /api/auth/google`. A Google user with no profile
  yet goes to onboarding like a new account. Needs internet and the setup in `GOOGLE_SIGN_IN_SETUP.md`.
* Email verification: new password accounts enter a 6 digit code before onboarding. Google accounts skip it.
* Forgot password (verified accounts): email -> 6 digit code (lifetime and resend wait come from the server) -> new password.
  Resetting signs the account out on every device; the user then logs in with the new password.
* Units and language open a "Coming soon" page (not built).
* Coach chat history lives on the phone only (the app sends the last 10 turns with each question).
* Add food > "Describe your meal" asks the AI for an estimate; nothing is saved until you tap Add food.
* Goals and plan: set a target weight, or change goal / days / level / equipment and recalculate
  (this replaces the workout plan; it needs internet and no unsynced changes).
* AI key (More): optional. Paste your own free Google Gemini key to remove the app's daily AI limit for your account. Without it you use the shared key and its daily allowance.
* Notifications: hydration and workout reminders are real system notifications (`flutter_local_notifications`),
  scheduled on the phone, so they arrive when the app is closed. `core/utils/reminder_schedule.dart` decides
  what to schedule (water every 2 h inside the window; workout at 17:00 on training days, skipped once done),
  `core/notifications/notification_service.dart` talks to the OS. The permission is requested from
  More > Notifications. They are rescheduled when settings or the plan change and each time the app is opened.
  The smarter "you are behind on water" card (with +250 ml) still shows on Home while the app is open.
  Setup done for you: Android needs `compileSdk` 37+, core library desugaring, the receivers and permissions in
  `AndroidManifest.xml`; iOS needs the `UNUserNotificationCenter` delegate line in `AppDelegate.swift`.
* The exercise library is built into the app (see the exercise names in `BACKEND_API.md`).

* More > "All changes saved" opens the Sync page: changes waiting, last sync, last error and a Sync now button.

## Offline-first storage (Milestone 1)
- `core/storage/` : SQLite (`kv` cache + `outbox` queue), partitioned per user id.
- `core/sync/sync_engine.dart` : sends queued changes oldest-first, retries every 20 s, uses `Idempotency-Key`.
- The app opens from the remembered user (`data/session_cache.dart`); only first login/sign-up need internet.
- Logout deletes the user's local data (the app should warn when `SessionController.unsyncedChanges() > 0`).

## Troubleshooting: "Forma could not start"

The splash screen now shows the real error (in debug builds) with a **Try again** button instead of spinning forever.

* **Running on Chrome, Windows or Linux?** The app stores its data with `sqflite`, which only works on Android, iOS and macOS. Run it on an Android emulator or a phone (`flutter run -d <device>`).
* **Plugin error such as `MissingPluginException` after adding a package?** Stop the app and do a full rebuild (`flutter clean`, `flutter pub get`, `flutter run`). Hot restart is not enough for native plugins.
* **Keystore / secure storage error on Android?** Uninstall the app from the emulator once (or "Wipe data"), then run again. The app now treats unreadable tokens as "signed out" by itself.
* **"Cannot reach the server"?** Check `API_BASE_URL` (see section 3) and that the backend is running.
