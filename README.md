# Forma (mobile app)

An AI-powered mobile fitness coach built with **Flutter / Dart**. Forma builds a personal workout plan and daily calorie and macro targets, tracks every set, meal and glass of water, shows your progress, and includes an AI coach that knows your data.

This repository is the **frontend**. The server (REST API, database, AI integration) is in the **forma-backend** repository.

> Human-Computer Interaction course project.

## Features

- **Onboarding:** goal, body data, experience and equipment give you a generated plan and daily targets.
- **Workouts:** editable weekly plan, active workout with set logging and rest timers (vibrates when rest ends), and exercise swap by muscle group and equipment.
- **Nutrition:** calories, protein, carbs, fat and water with live totals. **Describe your meal** and the AI estimates the macros; you check and edit them before adding.
- **AI coach:** a chat that follows the conversation and knows your plan, meals, weight and workouts. Answers can show a "Safety check applied" note. The chat is kept on your phone and can be cleared.
- **Progress:** weight, training volume, personal records, streaks, calorie and water history.
- **Reminders:** hydration and workout reminders appear on Home with a one-tap +250 ml and "remind me later".
- **Goals and plan:** set a target weight, or change goal, days per week, level and equipment and recalculate the plan.
- **Gym Crew:** groups and a points leaderboard.
- **Offline first:** changes are saved on the phone and synced when you are online again.

## Not built yet

Google sign-in, password reset by email, and Units and language settings (they open a "Coming soon" page). Reminders appear inside the app while it is open; they are not system push notifications (see `lib/docs/APP_SETUP.md` for how to add those).

## Requirements

- Flutter with Dart `^3.13.7` (see `pubspec.yaml`)
- An Android emulator, iOS simulator or a phone
- A running backend (the deployed one is used by default)

## Run

```bash
flutter pub get

# uses the deployed API (https://forma-ft.vercel.app)
flutter run

# or your own backend (10.0.2.2 is the host machine from the Android emulator)
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080
```

The AI keys are **never** in the app. The app only talks to the backend, which holds the keys.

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
