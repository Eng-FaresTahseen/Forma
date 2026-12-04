# Forma (mobile app)

An AI-powered mobile fitness coach built with **Flutter / Dart**. Forma builds a personal workout plan and daily calorie and macro targets, tracks every set, meal and glass of water, shows your progress, and includes an AI coach that knows your data.

This project is the **frontend**. The server (REST API, database, AI integration) is the **forma-backend** project.

> Human-Computer Interaction course project.

---

# PART 1: Run it from zero (do these in order)

Commands are for **Windows PowerShell**. `<app>` means the folder that contains `pubspec.yaml`. The backend's own steps (database, `.env`, ngrok) are in the **forma-backend** README.

## Your values (fill in once)

| What | Your value |
|---|---|
| App folder (`<app>`) | |
| Flutter SDK folder | |
| ngrok domain (`https://...ngrok-free.dev`) | |
| Google Web client id (`...apps.googleusercontent.com`) | |
| Phone serial (`adb devices`) | |

## Step 1: Install the tools (once)

1. **Flutter SDK** (Dart `^3.13.7`). Check: `flutter doctor`. Accept licenses: `flutter doctor --android-licenses`.
2. **Android Studio** with the **Flutter** and **Dart** plugins (File > Settings > Plugins > Marketplace > install both, restart).
3. In Android Studio: **File > Settings > Languages & Frameworks > Flutter** and set **Flutter SDK path** to the folder that contains `bin\flutter` (not `...\bin`). Under **Dart**, tick *Enable Dart support* and use `<flutter>\bin\cache\dart-sdk`.

## Step 2: Open the project (once)

1. **Keep the project outside OneDrive** (for example `C:\dev\forma`). OneDrive locks files while Gradle builds and causes "access denied" errors. If it must stay in OneDrive, see Troubleshooting.
2. Android Studio: **File > Open** and choose the folder that contains `pubspec.yaml` (not the `android` folder).
3. In the Terminal tab:
   ```powershell
   cd <app>
   flutter pub get
   ```
   It must end with `Got dependencies!`. If the editor still shows red errors, use **File > Invalidate Caches > Invalidate and Restart** and wait for indexing to finish.
4. Check `android\settings.gradle.kts` says `id("com.android.application") version "9.1.1" apply false`. (The older `9.1.0` makes the build fail with "AGP version is lower than Flutter's minimum".)

## Step 3: Choose where the app finds the backend

The address is built into the app at build time with `--dart-define=API_BASE_URL=...`. In Android Studio put it in **Run > Edit Configurations > Additional run args** (separate several options with a space). After changing it, **stop and run the app again** (hot reload does not pick it up).

| Situation | `API_BASE_URL` |
|---|---|
| Deployed server (default, nothing to set) | `https://forma-ft.vercel.app` |
| Emulator + backend on your laptop | `http://10.0.2.2:8080` |
| Phone with USB cable + backend on your laptop | `http://localhost:8080` and run `adb reverse tcp:8080 tcp:8080` every time the phone is plugged in |
| Phone on the same Wi-Fi or hotspot as the laptop | `http://<laptop-IP>:8080` (`ipconfig`, IPv4 address) + a firewall rule for port 8080 (Administrator PowerShell: `New-NetFirewallRule -DisplayName "Forma backend" -Direction Inbound -Protocol TCP -LocalPort 8080 -Action Allow`). The IP changes when the network changes. |
| **Anywhere, no cable (recommended)** | `https://<your-domain>.ngrok-free.dev` (the backend README, Step 5). Use `https://`, no `:8080`, no trailing slash. |

Example (ngrok + Google sign-in), all on one line in Additional run args:
```
--dart-define=API_BASE_URL=https://<your-domain>.ngrok-free.dev --dart-define=GOOGLE_SERVER_CLIENT_ID=<your web client id>
```

Debug builds may use plain `http://`. **Release builds need `https://`.** The AI keys are never in the app; it only talks to the backend.

## Step 4: Run on the Android emulator

1. **Tools > Device Manager**, create a device (Pixel with a recent API image; use a **Google Play** image if you want Google sign-in), press Play.
2. Pick the emulator in the device dropdown, make sure `main.dart` is next to it, press **Run**.
3. The first build takes several minutes.

## Step 5: Run on your phone

1. Phone: **Settings > About phone > Software information**, tap **Build number** 7 times.
2. **Settings > Developer options**: turn on **USB debugging**. Optional: turn on *Disable adb authorization timeout*.
3. Samsung: if USB debugging is blocked, turn off **Auto Blocker** (Settings > Security and privacy).
4. Plug in a **data** cable, unlock the phone, tap **Allow** on "Allow USB debugging?" (tick *Always allow*).
5. Check: `& "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" devices` shows your serial and `device`. If it shows `unauthorized`, accept the prompt. If it is empty, check Device Manager for the Samsung/Google USB driver and try another cable.
6. Close the emulator (two devices cause "more than one device" errors; if you keep it, add `-s <serial>` to adb commands).
7. Select the phone in the dropdown and press **Run**. The app installs and opens on the phone.

## Step 6: Use it without the cable

If you built with the ngrok address (Step 3), unplug the phone after the app opens. The installed app keeps working on **mobile data or any Wi-Fi**, as long as the laptop is on and the backend and ngrok windows are running.

- Laptop off or asleep, or either window closed: the app shows connection errors until you start them again (nothing is lost).
- Reconnecting the phone to data later needs nothing special: open the app, and tap Try again if the first request failed.

## Step 7: Give the app to friends

```powershell
cd <app>
flutter build apk --release --dart-define=API_BASE_URL=https://<your-domain>.ngrok-free.dev
```
Send `build\app\outputs\flutter-apk\app-release.apk`. They open it and allow **install from unknown sources**. It works on their Wi-Fi or data while your laptop runs the backend and ngrok.

- **Google sign-in** for them: their accounts must be **Test users** on your Google consent screen, and a release build is signed with a different key (add its SHA-1 as another Android client). Email and password is simpler.
- **Forgot password** for them needs the backend's email set up (`MAIL_*` in the backend `.env`).

## Every time you work (short checklist)

1. Laptop on and online; sleep set to **Never** while plugged in.
2. Backend window: `cd <backend>`, `.\mvnw.cmd spring-boot:run`, wait for `Started FormaApplication`.
3. ngrok window: `ngrok http --url=<your-domain>.ngrok-free.dev 8080`, wait for `online`.
4. Phone browser (Wi-Fi off): `https://<your-domain>.ngrok-free.dev/api/auth/login` shows the 401 JSON.
5. Android Studio: Additional run args contain your `API_BASE_URL`; pick the device; **Run**.
6. Test: sign up or log in, open the coach, try Forgot password.

---

# PART 2: Sign-in features

- **Email and password:** always available.
- **Continue with Google:** needs the Google Cloud setup (backend README, "Google sign-in setup") and the app run with `--dart-define=GOOGLE_SERVER_CLIENT_ID=<web client id>`. The same value must be `GOOGLE_CLIENT_ID` in the backend `.env`. More detail: `lib/docs/GOOGLE_SIGN_IN_SETUP.md`. A new Google user goes to onboarding.
- **Forgot password:** Login > *Forgot password?* > enter email > enter the 6 digit code and a new password > log in. With `DEV_LOG_RESET_CODES=true` on the backend, the code is printed in the backend window; otherwise it arrives by email (valid 15 minutes).

---

# PART 3: Troubleshooting

| What you see | Cause and fix |
|---|---|
| Red errors in `main.dart` (`runApp`, `State`, `WidgetsFlutterBinding` undefined) | The IDE does not know the Flutter SDK. Install the Flutter plugin, set the SDK path (Step 1), run `flutter pub get`, then Invalidate Caches. |
| `Entrypoint isn't within the current project` | Android Studio opened the wrong folder. Re-open the folder that contains `pubspec.yaml`. |
| `Android Gradle Plugin version 9.1.0 is lower than ... 9.1.1` | In `android\settings.gradle.kts` change the AGP version to `9.1.1`. |
| Warnings about Gradle, AGP or Kotlin "support will soon be dropped" | Harmless. The build continues. Do not upgrade just for this. |
| `AccessDeniedException`, `Unable to delete directory`, `Flutter failed to delete a directory ... ephemeral` | File locks, usually OneDrive or antivirus. Best fix: move the project out of OneDrive. Otherwise: close Android Studio, `taskkill /F /IM java.exe`, `taskkill /F /IM dart.exe`, pause OneDrive, then delete **only** the generated folders: `cmd /c rmdir /s /q build`, `.dart_tool`, and the `ephemeral` folders (`windows\flutter\ephemeral`, `linux\flutter\ephemeral`, `macos\Flutter\ephemeral`, `ios\Flutter\ephemeral`). Do **not** delete `windows`, `linux`, `macos` themselves; Flutter recreates `ephemeral` on `flutter pub get`. If you did, restore them with `flutter create --platforms=windows,linux,macos --org com.ft --project-name forma .` Add the project and `%USERPROFILE%\.gradle` to Windows Defender exclusions. |
| `this and base files have different roots` (Kotlin error) | The project is on a different drive from the Flutter pub cache (`C:`). Put the project on `C:`, or add `kotlin.incremental=false` as a new last line in `android\gradle.properties`. |
| Phone not listed in Android Studio | USB debugging is off or not allowed. Redo Step 5; try `adb kill-server` then `adb devices`; install the Samsung/Google USB driver. |
| `adb: more than one device/emulator` | Close the emulator or add `-s <serial>`. |
| `connectionError` in the log, or "can't reach the server" | The backend or ngrok is not running, the laptop slept, or `API_BASE_URL` is wrong. Redo the checklist. With the USB method, run `adb reverse tcp:8080 tcp:8080` again. |
| Coach: "The coach could not answer" | See the backend log: `HTTP 404` = wrong `GEMINI_MODEL`; `503` = Google busy, retry or switch model; `400/403` = bad key. Details in the backend README. |
| Google: "not set up in this build" | The app was run without `--dart-define=GOOGLE_SERVER_CLIENT_ID=...`. |
| Google: "not configured correctly" / `unknownError` | Android OAuth client missing, wrong package (`com.ft.forma`) or SHA-1, your account is not a Test user, or credentials were just created (wait a few minutes). |
| Google: "not meant for Forma" | The Web client id in the app differs from the backend's `GOOGLE_CLIENT_ID`. |
| Google: "not set up on the server" | `GOOGLE_CLIENT_ID` is missing in the backend `.env`, or the backend was not restarted. |

---

# PART 4: About the project

## Features

- **Sign in:** email and password, or **Continue with Google**. **Forgot password** sends a 6 digit code by email, then you choose a new password.
- **Onboarding:** goal, body data, experience and equipment give you a generated plan and daily targets.
- **Workouts:** editable weekly plan, active workout with set logging and rest timers (vibrates when rest ends), and exercise swap by muscle group and equipment.
- **Nutrition:** calories, protein, carbs, fat and water with live totals. **Describe your meal** and the AI estimates the macros; you check and edit them before adding.
- **AI coach:** a chat that follows the conversation and knows your plan, meals, weight and workouts. Answers can show a "Safety check applied" note. The chat is kept on your phone and can be cleared.
- **Your own AI key (optional):** paste your own Gemini key in More > AI key to remove the app's daily limit for you.
- **Daily AI allowance:** every user has their own daily limit on the shared AI key. The coach shows how much is left.
- **Progress:** weight, training volume, personal records, streaks, calorie and water history.
- **Reminders:** hydration and workout reminders appear on Home with a one-tap +250 ml and "remind me later".
- **Goals and plan:** set a target weight, or change goal, days per week, level and equipment and recalculate the plan.
- **Gym Crew:** groups and a points leaderboard.
- **Offline first:** workouts, food, water, plan edits and reminders work without internet and sync later. The AI coach, meal estimate, Gym Crew, account creation, Google sign-in, password reset and Goals and plan changes need internet.

## Not built yet

Units and language settings (they open a "Coming soon" page). Reminders appear inside the app while it is open; they are not system push notifications (see `lib/docs/APP_SETUP.md`). Google sign-in is set up for Android only (not iOS).

## Tests

```powershell
flutter test
```
Unit tests cover the reminder rules, chat history building, meal-estimate parsing and the password-reset form validators.

## Project structure

```
lib/
  core/        network client, theme, shared widgets (forma_ui.dart), storage, sync, auth (Google), utils
  models/      plain data classes parsed from the API
  data/        repositories (API calls) and local stores (SQLite / key-value)
  state/       ChangeNotifier controllers (screens read these, never the network)
  screens/     one file per screen
  docs/        APP_SETUP.md, BACKEND_API.md, GOOGLE_SIGN_IN_SETUP.md
test/          unit tests
```

Rule of the codebase: **screens -> controllers -> repositories -> API client.** Screens never call the network directly.

## Documentation

- `lib/docs/APP_SETUP.md`: setup, behaviours and known limits
- `lib/docs/BACKEND_API.md`: every endpoint the app uses
- `lib/docs/GOOGLE_SIGN_IN_SETUP.md`: Google Cloud and app setup for Continue with Google

## Related project

- **forma-backend**: Spring Boot API, PostgreSQL, JWT, Gemini / Claude integration