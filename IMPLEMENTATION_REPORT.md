# Forma Flutter: review and implementation report

Archive checked: `forma_2_1.rar` (Flutter app `Forma-main` + Spring Boot
`Forma_Backend-main`). Compared with the earlier `forma_2.rar`, the only
differences are Google sign-in (`google_auth.dart`, `GoogleLoginRequest`,
`GoogleTokenVerifier`). Backend contract documents are unchanged.
**The backend was not modified.**

## 1. What was and was not verified (read this first)

There is **no Flutter SDK** in my environment, so the app was **never compiled or run**.

| Check | Result |
|---|---|
| Dart analyzer on all logic code (models, repositories, controllers, utils; 30+ files incl. the edited `api_exception`, `coach_models`, `coach_controller`) | No issues |
| Unit tests running the real project code (support chat, admin flow, update gating, version compare, error sanitizer, formatters, structured models) | **71 pass** |
| Existing `subscription_test`, `validators_test` | Pass |
| Existing `coach_models_test` | 8 of 9 pass; the 1 failure is my test stub (it cannot compare a lazy `Iterable`); it fails **identically on your unmodified code** |
| Widgets and screens (14 files + edits to `coach_screen`, `more_screen`, `main_shell`) | Parsed OK; every project symbol resolves; **layout and behaviour not seen on a screen** |

Please run `flutter pub get && flutter analyze && flutter test` first, then try
the screens. Treat the widget layer as unverified until you do.

## 2. Gaps found and fixed in existing code

* **iOS crash risk**: `Info.plist` had no camera / photo-library descriptions, so meal photos would crash on iOS. Added.
* **Dead navigation**: `AiKeyScreen` existed but nothing opened it, so "Use your own key to keep going" in the coach did nothing. Wired.
* **Raw errors**: `ApiException` showed the server `message` as-is. It now replaces stack traces, exception names, SQL, HTML and JSON dumps with a friendly sentence. (Heuristic: a legitimate message containing words like "constraint" would also be replaced.)
* **Log leak**: the new `google_auth.dart` printed the raw Google error with `debugPrint`, which also prints in release builds. Now debug-only and without the raw text.
* No provider keys or admin secrets are in the Flutter code (scanned). The own-key screen sends the key to the server and stores nothing locally. Flutter talks only to Spring Boot.

## 3. Screens created (7, plus 4 sheets and dialogs)

`PlansScreen` (Plans and usage), `FaqScreen`, `SupportScreen`, `SupportChatScreen`,
`AdminDashboardScreen`, `AdminSupportScreen`, `AdminSubscriptionsScreen`,
Sheets and dialogs: new-ticket sheet, upgrade-request sheet, approval-duration sheet, `showAppUpdateDialog`.

## 4. Widgets created

`FormaChatBubble` (shared by Coach and Support), `WorkoutPlanCard`, `NutritionPlanCard`,
`FoodAnalysisCard`, `AiStructuredView`, `FormaEmptyState`, `FormaErrorState`,
`FormaLoadStateView` (loading / error+retry / empty / "coming soon"),
`FormaSubHeader`, `FormaMaxWidth` (responsive), `FormaMultilineField`, `FormaSheet`,
`FormaPreviewBanner`, `FormaStatusPill`, `FormaLockedTag`, `TicketTile`.
All use `AppColors`, `formaText`, `FormaPanel` and existing buttons.

## 5. API integrations

Existing and used (no new endpoints invented): `/api/coach/chat` (text + `imageBase64`),
`/api/coach/usage` (now shows used/limit counters), `/api/nutrition/estimate`
(photo analysis, via Spring), `/api/plan` (+ subscribe / cancel), `/api/ai-key`.
All go through the existing `ApiClient` (JWT, single refresh, session-expiry handling).

## 6. Existing files modified

`core/network/api_exception.dart`, `core/auth/google_auth.dart`, `models/coach_models.dart`,
`state/coach_controller.dart`, `state/app_services.dart`, `screens/coach_screen.dart`
(shared bubble, cards, Premium lock, plan/help menu, working own-key link),
`screens/more_screen.dart`, `screens/main_shell.dart`, `pubspec.yaml`
(+`package_info_plus`, `url_launcher`), `ios/Runner/Info.plist`, `AndroidManifest.xml`.
New tests: 6 files in `test/`. New docs: `lib/docs/BACKEND_CONTRACT_NEEDED.md`.

## 7. Acceptance criteria

| # | Criterion | Status |
|---|---|---|
| 1 | Existing auth and features still work | Edits are additive; logic tests pass. **Not run on a device** |
| 2 | AI text answers display | Existing flow, now on the shared bubble. Unrun |
| 3 | Workout plans use dedicated widgets | Widget done; shown by the free "My workout plan" shortcut from your real plan. **AI-generated plan cards wait for the backend DTO** |
| 4 | Nutrition plans use dedicated widgets | Same ("My daily targets") |
| 5 | Food analysis uses dedicated widgets | `FoodAnalysisCard` built and model-tested but **not placed in a live flow yet**: Add food still uses its own result block, and the chat photo reply is plain text |
| 6 | Camera and gallery work | Existed; iOS permissions fixed |
| 7 | Food analysis via Spring | Yes (`/api/nutrition/estimate`, `/api/coach/chat`) |
| 8 | Free vs Premium shown correctly | Plans screen comparison, lock on photo button, plan name in More |
| 9 | Quotas from backend data | Yes (`/api/coach/usage`: percent, used/limit, reset time) |
| 10 | Upgrade requests can be submitted | UI done; **mock only**, no backend endpoint |
| 11 | Update check via Spring | Logic + UI done and tested; **no backend endpoint** (mock only) |
| 12 | Optional / mandatory updates | Done and tested (mandatory cannot be dismissed). Demo: `--dart-define=FORMA_MOCK_UPDATE=optional` or `mandatory` |
| 13 | APK download follows Spring's redirect | Opens the server address externally and the server redirects; refuses other hosts. Endpoint not published |
| 14 | FAQ accessible | Yes, offline, searchable |
| 15 | Users can message administration | UI done; **mock only** |
| 16 | Admins manage support | UI done; **mock only** |
| 17 | Admins approve / manage Premium | UI done; **mock only** |
| 18 | Admin protected by backend authorization | **Cannot be confirmed**: the backend has no admin endpoints and `UserDto` has no role. The app never shows Admin on its own and maps 403 to friendly text |
| 19 | Existing functionality preserved | See 1 |

Responsive / loading / empty / error / retry: all new screens have them (tablet width cap,
scrolling empty states, retry banners, pull-to-refresh). I did **not** audit the older
screens for landscape or tablet layouts or empty states.

## 8. Waiting for backend endpoints

Support tickets and messages, admin inbox, admin dashboard counters, upgrade requests and
approval, app-update check and APK redirect, structured AI answers, an administrator role.
Details and how to plug each in: `lib/docs/BACKEND_CONTRACT_NEEDED.md`.
In debug builds these use mock data with a banner; release builds show "coming soon".

## 9. Remaining issues and things to decide

1. **Security (backend)**: `PREMIUM_DEV_SUBSCRIBE` defaults to `true`, so any user can upgrade themselves for free. This conflicts with admin approval. Set it to `false` before launch.
2. **A `.env` file is inside the archive** (Backend root, 1.4 KB). I did not open it. If it holds real keys, remove it from anything you share and rotate them.
3. **Backend `GoogleTokenVerifier` (new)**: the Google call has no timeout, and the specific "could not reach Google" errors were dropped. Not changed, as requested.
4. **Naming**: the brief says "Pro"; the app and server say "Premium". One constant, `PlanLabels.paid`, controls the new screens, and the older screens still say Premium. Decide the name and change them together.
5. Updates are Android-only (APK); iOS skips the check.
6. Dependency versions `package_info_plus ^8.1.0` and `url_launcher ^6.3.1` were chosen without access to pub.dev; adjust if resolution complains. `pubspec.lock` is not updated.
7. The FAQ wording is mine: please review it.
8. To demo admin screens: `flutter run --dart-define=FORMA_MOCK_ADMIN=true` (debug only).
