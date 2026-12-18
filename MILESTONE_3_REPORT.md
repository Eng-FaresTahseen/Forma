# Forma — Shafeq AI Agent
## Milestone 3: Flutter Integration Report

### Scope

This milestone modifies the Flutter project only. Spring Boot remains the authoritative source for action contracts, action status, ownership, validation, execution, and workout-plan data. No backend files or database migrations are included.

### Implemented

1. **Backend action model**
   - Added `AiWorkoutAction` with strict parsing for `ADD_WORKOUT_TO_EXISTING_PLAN` and the backend lifecycle statuses.
   - Added optional action metadata to `AiWorkoutPlanReply`.
   - Persisted action metadata with the existing local chat cache, so pending/applied/rejected/expired UI state survives app restarts.

2. **API integration**
   - `CoachRepository.chat()` reads `data.action` from the backend response and attaches it to the matching workout block in the top-level ordered `blocks` list.
   - Added `GET /api/coach/actions/{id}`.
   - Added body-less `POST /api/coach/actions/{id}/confirm`.
   - Added body-less `POST /api/coach/actions/{id}/reject`.
   - Confirmation sends only the action ID. Flutter never sends a replacement workout payload.

3. **Shafeq state management and UI**
   - `CoachController` applies/rejects actions and updates matching cached chat cards with the returned backend status.
   - Workout cards show Apply and Dismiss controls, busy state, errors, and terminal status labels.
   - The action UI is wired through `CoachScreen` and `MainShell` to the existing workout controller.
   - Added Arabic translations for the new action controls and status messages.

4. **Offline-first workout synchronization**
   - Before remote confirmation, Flutter flushes debounced set edits and the existing workout outbox, then refreshes the authoritative plan.
   - If local edits occur while confirmation is in flight, Flutter flushes them and fetches the latest server plan rather than overwriting them with a potentially stale confirmation response.
   - The authoritative `PlanDto` is parsed through the existing `WorkoutPlan.fromJson()` and `weekdayFromServer()` mapping. No duplicate day-number conversion was introduced.

5. **Compatibility fixes and tests**
   - Corrected the `CoachController` constructor parameter to match the existing `MainShell` call site (`firstName:`).
   - Added the explicit `dart:typed_data` import for `Uint8List` use in `CoachController`.
   - Added focused tests for action metadata cache persistence/status changes and backend `PlanDto` weekday mapping.

### Files changed

- `lib/core/l10n/ar.dart`
- `lib/core/widgets/ai_cards.dart`
- `lib/data/coach_repository.dart`
- `lib/docs/BACKEND_API.md`
- `lib/models/ai_structured_models.dart`
- `lib/models/coach_models.dart`
- `lib/screens/coach_screen.dart`
- `lib/screens/main_shell.dart`
- `lib/state/coach_controller.dart`
- `lib/state/workout_plan_controller.dart`
- `test/ai_structured_models_test.dart`

### Important existing backend behavior

The supplied backend creates persisted workout actions for actionable workout widgets in the `AUTO` chat flow. The existing explicit `responseType=WORKOUT_PLAN` flow remains display-only. Therefore, the Apply button appears only when the backend actually returns `data.action`. Ordinary chat requests already default to `AUTO`; the existing “AI workout plan” shortcut explicitly requests `WORKOUT_PLAN` and does not receive an action under the current backend implementation. This milestone intentionally does not change backend quota/feature routing to alter that behavior.

### Backend follow-up identified

`WorkoutActionService.confirm()` currently revalidates ownership, status, expiration, action type, and the persisted proposal, but does not re-check the user's current workout-plan entitlement at confirmation time. Entitlement was checked when the action was created. This should be addressed in the final backend hardening milestone before production rollout, particularly for a subscription that expires between proposal creation and confirmation.

### Tests

The container used to prepare this ZIP does not have Flutter or Dart installed. Therefore, `flutter analyze` and `flutter test` were **not run here**. The added tests are source changes only and must be executed in the user's Flutter environment.

Run from the Flutter project root:

```powershell
flutter pub get
flutter analyze
flutter test
```

### Definition of Done for Milestone 3

Milestone 3 is ready for user-side verification when analysis and tests pass and the app can:

1. Receive an AUTO workout response containing `data.action`.
2. Display the proposal with Apply and Dismiss controls.
3. Confirm/reject using only the action ID.
4. Display the returned terminal status.
5. Refresh the user's workout plan without dropping pending offline edits.

No actual workout mutation is performed by Flutter itself; the backend remains responsible for execution.
