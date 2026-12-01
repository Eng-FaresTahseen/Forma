# Forma (mobile app)

An AI-powered mobile fitness coach built with **Flutter / Dart**. Forma builds a personal workout plan and daily calorie and macro targets, tracks every set, meal and glass of water, shows your progress, and includes an AI coach that knows your data.

This repository is the **frontend**. The server (REST API, database, AI integration) is in the **forma-backend** repository.

> Human-Computer Interaction course project.

## Features

- **Onboarding:** goal, body data, experience and equipment give you a generated plan and daily targets.
- **Workouts:** editable weekly plan, active workout with set logging and rest timers (vibrates when rest ends), and exercise swap by muscle group and equipment.
- **Nutrition:** calories, protein, carbs, fat and water with live totals. **Describe your meal** and the AI estimates the macros; you check and edit them before adding.
- **AI coach:** a chat that follows the conversation and knows your plan, meals, weight and workouts. Answers can show a "Safety check applied" note. The chat is kept on your phone and can be cleared.
- **Your own AI key (optional):** paste your own Gemini key in More > AI key to remove the app's daily limit for you. If Google says your key is out of quota, the app tells you how long to wait.
- **Daily AI allowance:** every user has their own daily limit on the shared AI key (coach and meal estimates together). The coach shows how much is left and pauses when it is used up.
- **Progress:** weight, training volume, personal records, streaks, calorie and water history.
- **Reminders:** hydration and workout reminders appear on Home with a one-tap +250 ml and "remind me later".
- **Goals and plan:** set a target weight, or change goal, days per week, level and equipment and recalculate the plan.
- **Gym Crew:** groups and a points leaderboard.
- **Offline first:** workouts, food, water, plan edits and reminders work without internet and sync later. The AI coach, meal estimate, Gym Crew, account creation and Goals and plan changes need internet.

## Not built yet

Google sign-in, password reset by email, and Units and language settings (they open a "Coming soon" page). Reminders appear inside the app while it is open; they are not system push notifications (see `lib/docs/APP_SETUP.md` for how to add those).

## Requirements

- Flutter with Dart `^3.13.7` (see `pubspec.yaml`)
- An Android emulator, iOS simulator or a phone
- A running backend (the deployed one is used by default)

## Run

The default server (`https://forma-ft.vercel.app`) is the deployed backend. To use the newest AI features, run the backend from the **forma-backend** repository (or redeploy it) and point the app at it.

```bash
flutter pub get

# deployed API
flutter run

# backend on your computer, Android emulator (10.0.2.2 = your computer)
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080

# backend on your computer, real phone on the same Wi-Fi (use your computer's IP)
flutter run --dart-define=API_BASE_URL=http://192.168.1.25:8080
```

In Android Studio put the `--dart-define=...` text in **Run > Edit Configurations > Additional run args**.

Notes for Android:
- Debug builds may use plain `http://` (needed for a backend on your computer). Release builds need `https://`.
- Allow port 8080 through your computer's firewall if the phone cannot connect.
- The AI keys are **never** in the app. The app only talks to the backend, which holds the keys.

## Tests

```bash
flutter test
```

Unit tests cover the reminder rules, chat history building and meal-estimate parsing.

## Project structure

```
lib/
  core/        network client, theme, shared widgets (forma_ui.dart), storage, sync, utils
  models/      plain data classes parsed from the API
  data/        repositories (API calls) and local stores (SQLite / key-value)
  state/       ChangeNotifier controllers (screens read these, never the network)
  screens/     one file per screen
  docs/        APP_SETUP.md, BACKEND_API.md
test/          unit tests
```

Rule of the codebase: **screens -> controllers -> repositories -> API client.** Screens never call the network directly.

## Documentation

- `lib/docs/APP_SETUP.md`: setup, behaviours and known limits
- `lib/docs/BACKEND_API.md`: every endpoint the app uses

## Related repository

- **forma-backend**: Spring Boot API, PostgreSQL, JWT, Gemini / Claude integration
