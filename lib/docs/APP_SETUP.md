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

## 4. How the app is organised

```
lib/
  main.dart                  gate: splash | auth | onboarding | app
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
* Google sign-in, password reset, Goals and plan, Notifications and Units and
  language open a "Coming soon" page (they are not built).
* Coach chat history lives on the phone only.
* The exercise library is built into the app (see the exercise names in `BACKEND_API.md`).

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
