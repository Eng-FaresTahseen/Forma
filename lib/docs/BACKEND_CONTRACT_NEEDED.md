# Backend contracts the Flutter app is waiting for

The app must not guess endpoint names or JSON. The features below have **no
published contract** in `Forma_Backend-main` (checked against `CHANGES.md`,
`lib/docs/BACKEND_API.md` and every controller). Until the backend team
publishes them, the app uses the repository interfaces listed here:

* **debug builds / `--dart-define=FORMA_MOCK_BACKEND=true`**: in-memory mock
  data, with a yellow "Preview data" banner on each screen.
* **release builds**: NO fake data. The screens say "… is coming soon".

## How to connect a real endpoint (no screen changes)

1. Write `HttpXxxRepository(ApiClient)` implementing the interface (use
   `ApiConfig.url(...)`, `asObject(...)`, map the server DTO to the UI model).
2. In `lib/data/feature_repositories.dart` return it instead of the
   mock / unavailable one.
3. Delete the matching "waiting" line below.

| Feature | Dart interface (file) | UI models | What the backend must provide |
|---|---|---|---|
| Support tickets and messages | `SupportRepository` (`data/support_repository.dart`) | `SupportTicket`, `SupportMessage` | List my conversations; read one; create one (subject + first message); add a message. A closed conversation refuses new messages (the app shows `409` text). |
| Admin support inbox | `AdminRepository` (`data/admin_repository.dart`) | same | List all conversations (filter by status), read one, reply, close. |
| Admin dashboard | `AdminRepository.dashboard()` | `AdminDashboard` | Counters: open conversations, conversations waiting for a reply, active subscribers, pending requests. |
| Upgrade request (user) | `ProRequestRepository` (`data/pro_request_repository.dart`) | `ProRequest` | Submit a request with an optional note; read my latest request and its status (pending / approved / rejected / revoked). |
| Admin subscription management | `AdminRepository` | `ProRequest` | List requests (filter by status); approve (with a duration in months); reject; revoke an active one. |
| App update check | `AppUpdateRepository` (`data/app_update_repository.dart`) | `AppUpdateInfo` | Latest version, minimum supported version (older = mandatory), notes, and the **download address on the Spring server** that answers with a redirect to the APK. |
| Structured AI answers | `CoachRepository.chat` + `AiStructuredReply` (`models/ai_structured_models.dart`) | `AiWorkoutPlanReply`, `AiNutritionPlanReply`, `AiFoodAnalysisReply` | Today `POST /api/coach/chat` returns only `{reply, flagged}`. To show plan/analysis cards from the AI, publish a structured DTO; add ONE mapper in `CoachRepository` that fills `CoachReply.structured`. |

## Decisions the backend team must make

1. **Who is an administrator?** `UserDto` is `{id, publicId, name, email, createdAt}`:
   no role. The app therefore never shows Admin tools on its own
   (`FeatureFlags.showAdminEntry` is only for mock demos). Every admin endpoint
   must be authorised **on the server** (the app maps `403` to "You are not
   allowed to do that."). If the app should hide the entry for non-admins, add
   a role to the user answer and the app can read it.
2. **`PREMIUM_DEV_SUBSCRIBE` defaults to `true`**: `POST /api/plan/subscribe`
   upgrades ANY user to Premium with no payment and no approval. That cannot
   coexist with admin approval. Set it to `false` before launch and decide
   whether approval (or a purchase) is what flips `users.plan`.
3. **Update download address**: must be on the same host as `API_BASE_URL`;
   the app refuses any other host or plain `http` against an `https` server.
