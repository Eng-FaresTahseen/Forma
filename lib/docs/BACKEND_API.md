# Forma API: required endpoints and outputs

Every endpoint is `https://forma-ft.vercel.app/api/{feature}/{part}`.
JSON in and out. All except the public auth endpoints (signup, login, google, verify-email, resend-verification, forgot-password, reset-password, refresh, logout) need
`Authorization: Bearer <accessToken>` (access token 1 hour, refresh token 90 days, rotated).

* Errors: any non-2xx returns `{ "message": "...", "errors": { "field": "..." } }`.
  The app shows `message` as-is. `401` = bad/expired token (the app then calls refresh).
* Dates: the app sends calendar days as `yyyy-MM-dd` (the user's local day) and the
  server returns instants as ISO-8601 UTC. Enums are your Java enums exactly
  (`BUILD_MUSCLE`, `FULL_GYM`, `BODY_WEIGHT`, ...).
* "UserDto" = `{ id, publicId, name, email, createdAt }` (never the entity, never `passwordHash`).

## auth  (tables `users`, `refresh_tokens`, `password_reset_challenge`)

| Endpoint | Function | Request | Response |
|---|---|---|---|
| `POST /api/auth/signup` | Create account, return tokens | `{name,email,password}` | `201 {user, accessToken, refreshToken}` |
| `POST /api/auth/login` | Log in | `{email,password}` | `200 {user, accessToken, refreshToken}` |
| `POST /api/auth/google` | Continue with Google: the server verifies the ID token, then logs in the account with that Google identity or creates a password-less, already verified one. **It never links by email** | `{idToken}` | `200 {user, accessToken, refreshToken}`; `401 GOOGLE_TOKEN_INVALID`; `409 GOOGLE_ACCOUNT_CONFLICT` (email belongs to an account not linked to this Google identity); `503 GOOGLE_SIGN_IN_UNAVAILABLE` (e.g. `GOOGLE_OAUTH_CLIENT_IDS` empty) |
| `POST /api/auth/verify-email` | Confirm the emailed 6 digit code (15 minutes, 5 tries, by default) | `{email,code}` | `200 {emailVerified,message}`; `400 EMAIL_CODE_INVALID` (also for an already verified account) / `EMAIL_CODE_EXPIRED`; `429 EMAIL_CODE_ATTEMPTS_EXCEEDED` |
| `POST /api/auth/resend-verification` | Send a new code. Same `200` for unknown or verified emails | `{email}` | `200 {message,resendCooldownSeconds}`; `429 EMAIL_RESEND_COOLDOWN` / `EMAIL_RESEND_LIMIT` (with `Retry-After`); `503 EMAIL_SEND_FAILED` |
| `POST /api/auth/forgot-password` | Email a 6 digit code to a **verified** account. Same answer for any email | `{email}` | `200 {message,resendAfterSeconds,expiresInSeconds,resendCooldownSeconds}` (the last is a deprecated alias) |
| `POST /api/auth/reset-password` | Set a new password with the emailed code. A code works once. Revokes every refresh token of the user | `{email,code,newPassword}` | `200 {passwordReset,message}`; `400 PASSWORD_RESET_CODE_INVALID` |
| `POST /api/auth/refresh` | Swap a refresh token for a new pair (old one is revoked) | `{refreshToken}` | `{accessToken, refreshToken}` |
| `POST /api/auth/logout` | Revoke the refresh token | `{refreshToken}` | `204` |
| `GET /api/auth/me` | Current user (works before verification) | none | `200 {id,publicId,name,email,createdAt,emailVerified}` |

`409` when the email exists. Store only `SHA-256(refreshToken)` in `refresh_tokens.tokenHash`.
Tables added: `users.google_subject` (nullable, unique), `password_reset_challenge` and the email verification table (only an HMAC of each code is stored).

**Email verification.** New password accounts start with `emailVerified=false`. Until verified, protected requests answer `403 {code:"EMAIL_NOT_VERIFIED"}`; `/api/auth/*` above (including `me`) still works. The app keeps the tokens, shows the verification screen and keeps queued offline changes.

The public auth endpoints are also rate limited per client address (`429` with `Retry-After`).

## profile  (table `profiles`)  — decides if onboarding is shown

| Endpoint | Function | Request | Response |
|---|---|---|---|
| `GET /api/profile/me` | The user's profile. **Must answer `404` until onboarding is done** (the app uses this to decide between onboarding and Home) | none | `Profile` |
| `PUT /api/profile/target-weight` | Set or clear the target body weight | `{targetWeightKg}` (null clears) | `Profile` |
| `POST /api/profile/onboarding` | Create the profile, nutrition goal and workout plan in one transaction (calling it again replaces them) | `OnboardingRequest` | `{profile, nutritionGoal, workoutPlan}` |

```json
// OnboardingRequest / Profile
{ "goal": "BUILD_MUSCLE", "gender": "MALE", "birthDate": "2002-05-14",
  "weightKg": 76.5, "heightCm": 178, "daysPerWeek": 4,
  "experience": "INTERMEDIATE", "equipment": "FULL_GYM" }
```
(`weightKg`/`heightCm` map to the entity's `weight`/`height`.) The server generates the
`nutrition_goals` row (protein/carbs/fat grams, `waterMl`) and a `workout_plans` tree from these values.

## workout  (tables `workout_plans`, `workout_days`, `workout_exercises`, `workout_sets`, `workout_logs`)

`dayNumber` (and `day` in requests) = **0 = Saturday, 1 = Sunday, 2 = Monday, 3 = Tuesday, 4 = Wednesday, 5 = Thursday, 6 = Friday**. A day with no exercises has no row. `WorkoutDay.dayNumber` must allow 0 (use `@PositiveOrZero`, or `@Min(0) @Max(6)`, not `@Positive`).

| Endpoint | Function | Request | Response |
|---|---|---|---|
| `GET /api/workout/plan` | Whole plan | none | `WorkoutPlan` |
| `POST /api/workout/plan/exercises` | Add an exercise to a weekday (create the day if missing, order = last + 1) | `{exerciseName, day, sets:[{reps,weightKg}]}` | `201 PlanExercise` |
| `PUT /api/workout/plan/exercises/{id}` | Replace its sets and/or move it to another day | `{day?, sets?}` | `204` |
| `DELETE /api/workout/plan/exercises/{id}` | Remove it (delete the day if it becomes empty) | none | `204` |
| `PUT /api/workout/plan/days/{dayNumber}/order` | Reorder a day's exercises | `{entryIds:[id,...]}` | `204` |
| `GET /api/workout/alternatives?exerciseName=&reason=` | Swap suggestions (optional: on error/empty the app uses its own list) | none | `[{exerciseName, note?, matchPercent?}]` |
| `POST /api/workout/logs` | Save a finished session: **one `workout_logs` row per set** | `WorkoutSessionLog` | `WorkoutLogResult` |
| `GET /api/workout/stats?offsetMinutes=120` | Streak, total workouts, weekdays trained this week | none | `WorkoutStats` |

```json
// WorkoutPlan
{ "name": "Push / Pull / Legs", "days": [
  { "dayNumber": 2, "name": "Push Day", "exercises": [
    { "id": "uuid", "exerciseName": "Barbell Bench Press", "exerciseOrder": 1,
      "sets": [ { "setNumber": 1, "reps": 8, "weightKg": 60.0 } ] } ] } ] }

// WorkoutSessionLog (POST)
{ "workoutDayName": "Push Day", "performedAt": "2026-11-23T09:30:00Z", "date": "2026-11-23",
  "durationSeconds": 3130,
  "exercises": [ { "exerciseName": "Barbell Bench Press", "sets": [ { "reps": 8, "weightKg": 60 } ] } ] }
// -> rows: workoutName = plan name, workoutDayName, exerciseName, exerciseOrder = index+1,
//    setNumber = index+1, reps, weightKg, performedAt

// WorkoutLogResult
{ "volumeKg": 6840, "sets": 18, "durationSeconds": 3130, "newPrs": ["Barbell Bench Press"], "streakDays": 7 }

// WorkoutStats
{ "streakDays": 7, "totalWorkouts": 48, "completedDaysThisWeek": [2, 4, 6], "lastWorkoutDate": "2026-11-22" }   // same 0 = Saturday ... 6 = Friday numbering
```
Exercises are matched by **name**. Use the app's names when you generate plans
(list at the end); other names still work, they just have no muscle info.

## plan  (column `users.plan` = `free` | `premium`, `users.premium_since`)

Premium unlocks meal photos in Add food and in the AI Coach, and a bigger daily AI allowance
(`ai.premium.*`, default 400000 tokens / 150 requests; free stays 60000 / 30).

| Endpoint | Function | Request | Response |
|---|---|---|---|
| `GET /api/plan` | The user's plan and the monthly price in pounds | none | `PlanResponse` |
| `POST /api/plan/subscribe` | Switch to Premium (**no payment is taken yet**, see below) | none | `PlanResponse` |
| `POST /api/plan/cancel` | Back to Free | none | `PlanResponse` |

```json
// PlanResponse
{ "plan": "premium", "premium": true, "priceGbp": 6.99, "period": "month",
  "since": "2026-12-12T10:00:00Z", "canSubscribe": true }
```
`402 Payment Required` = the feature needs Premium (message is shown as-is by the app).
`subscribe` only works while `premium.dev-subscribe=true` (default). Before a real launch set
`PREMIUM_DEV_SUBSCRIBE=false` and verify a purchase (Google Play Billing / Stripe) inside
`PlanService.subscribe`; the price is `PREMIUM_PRICE_GBP` (default 6.99).

## nutrition  (tables `nutrition_goals`, `nutrition_logs` = ONE row per user per day)

The database keeps daily totals only, so the app adds **macros** (grams) to today's row.
Calories are not stored: the app computes `4·protein + 4·carbs + 9·fat`.

| Endpoint | Function | Request | Response |
|---|---|---|---|
| `GET /api/nutrition/summary?date=` | Goal + that day's totals (zeros if no row) | none | `{goal, intake, burnedKcal}` |
| `POST /api/nutrition/logs` | **Add** macros to the day (create the row if missing) | `{date,proteinG,carbsG,fatG}` | `DayTotals` |
| `DELETE /api/nutrition/logs?date=` | Reset the day's macros to 0 (water kept) | none | `DayTotals` |
| `POST /api/nutrition/water` | **Add** water to the day | `{date,amountMl}` | `DayTotals` |
| `POST /api/nutrition/estimate` | AI estimate of ONE meal described in words and/or (**Premium**) a photo. **Saves nothing**: the user checks it and adds it with `POST /logs` | `{description?, imageBase64?}` (one of them required) | `{name,proteinG,carbsG,fatG,kcal,confidence,note}` |

`estimate`: calories are recomputed from the grams (4/4/9), impossible values are rejected with `422`,
`503` without an AI key, `429` above 15 per minute. `imageBase64` (JPEG/PNG/WebP, max 5 MB decoded) on the Free plan answers `402` "Photo calorie estimates are a Premium feature."

```json
// goal   = { "proteinG": 170, "carbsG": 260, "fatG": 72, "waterMl": 2500 }
// intake = DayTotals = { "proteinG": 95, "carbsG": 140, "fatG": 30, "waterMl": 1500 }
// burnedKcal: estimate from that day's workout_logs (e.g. MET 5.5 x weightKg x hours), not stored
```

## progress  (derived from `workout_logs`, `nutrition_logs`, `profiles` + new `weight_logs`)

| Endpoint | Function | Request | Response |
|---|---|---|---|
| `GET /api/progress/overview?days=90&offsetMinutes=120` | Everything the Progress tab needs | none | `ProgressData` |
| `POST /api/progress/weight` | Log a weigh-in (one per day, update if it exists) and update `Profile.weight` | `{date,kg}` | `201` |

```json
{ "goal": "BUILD_MUSCLE", "targetWeightKg": null,
  "weights": [ { "date": "2026-09-01T00:00:00Z", "kg": 76.0 } ],          // oldest -> newest
  "volumeThisWeek": [3200,4100,0,5200,3800,6840,0],  "volumePrevWeek": [3000,3900,0,4600,3500,5200,0], // array order Monday..Sunday, kg lifted
  "plannedSessions": 5, "completedSessions": 4,                           // days in plan / distinct days trained this week
  "lifts": [ { "name": "Barbell Bench Press",
               "sessions": [ { "date": "2026-11-15T00:00:00Z", "kg": 62.5, "reps": 9 } ] } ], // best set of each session
  "caloriesTarget": 2420, "caloriesLast7": [..7 numbers..],               // from macros
  "proteinTarget": 170,   "proteinLast7":  [..7..],
  "waterGoalL": 2.5,      "waterLast7":    [..7.. litres] }               // last 7 days, oldest -> newest
```

## coach

Powered by Google Gemini. Keys stay on the server (`GEMINI_API_KEYS`, one or several separated by commas: requests rotate over them and skip a key that is out of quota or rejected).
Every user has a daily message allowance that depends on their plan. A message is reserved before the call and given back if the call fails.

| Plan | Daily messages | History sent to the model | Max answer length |
|---|---|---|---|
| FREE (default) | `COACH_FREE_DAILY_MESSAGES` = 10 | `COACH_FREE_HISTORY_TURNS` = 6 | `COACH_FREE_MAX_OUTPUT_TOKENS` = 800 |
| PREMIUM | `COACH_PREMIUM_DAILY_MESSAGES` = 100 | `COACH_PREMIUM_HISTORY_TURNS` = 12 | `COACH_PREMIUM_MAX_OUTPUT_TOKENS` = 1500, optional own model via `COACH_PREMIUM_MODEL` |

A user is PREMIUM when `users.subscription_plan = 'PREMIUM'` and `users.subscription_expires_at` is empty or in the future. Everyone else is FREE.
"Today" follows `COACH_QUOTA_TIMEZONE` (default UTC). The per-minute limit (20/min) is unchanged and applies to both plans.

| Endpoint | Function | Request | Response |
|---|---|---|---|
| `POST /api/coach/chat` | Ask the AI coach (key stays on the server; prompt built from profile, plan, targets, recent workouts, meals and weight). With a meal photo (**Premium**; `402` on Free) the message may be empty | `{message?, history?:[{role,text}], imageBase64?}` | `{reply, flagged}` |
| `GET /api/coach/usage` | The user's AI allowance for today (coach + meal estimates share it) | none | `{plan,tokensUsed,tokensLimit,requestsUsed,requestsLimit,percentLeft,resetsAt}` |
| `GET /api/coach/status` | Is an AI provider configured? | none | `{available, provider}` |

`history` = the last turns of the chat (`role` is `user` or `assistant`); the server stores nothing.
Every message passes the safety layer: crisis / eating-disorder messages get a fixed answer without calling the model,
and the model's answer is validated (no daily calories below 1500 men / 1200 women, no loss faster than ~1 kg per week,
no drug advice, medical note on pain questions). `flagged = true` when the answer was changed or replaced.
`503` when no AI key is configured. `429` when more than 20 messages per minute, or when the user has used today's AI allowance (free plan: 60,000 tokens or 30 requests per day, whichever comes first; resets at midnight UTC). The allowance is per user; everyone shares the one provider key.

## ai-key (optional: the user's own Gemini key)

| Endpoint | Function | Request | Response |
|---|---|---|---|
| `GET /api/ai-key` | Is an own key saved? | none | `{enabled,hasOwnKey,hint}` |
| `POST /api/ai-key` | Save or replace the key (checked with Google first, stored encrypted) | `{apiKey}` | `{enabled,hasOwnKey,hint}` |
| `DELETE /api/ai-key` | Remove the key (back to the shared key) | none | `{enabled,hasOwnKey,hint}` |

The key is never returned (`hint` = last 4 characters). `enabled=false` / `503` when the server has no `AI_KEY_ENCRYPTION_SECRET`.
`400` when the key looks wrong or Google rejects it. Max 5 requests per minute per user.
With an own key the app's daily allowance is **not** applied; `GET /api/coach/usage` then answers `usingOwnKey: true`.
If Google says the user's key is out of quota, coach and estimate answer `429` with a readable message
(daily limit vs per-minute limit and how long to wait, taken from Google's answer; a generic message if Google gives none).
If Google rejects the key later, they answer `400` asking the user to check or remove it.

## groups ("Gym Crew", not in your entities yet)

| Endpoint | Function | Request | Response |
|---|---|---|---|
| `GET /api/groups/mine` | My crews | none | `[Crew]` |
| `POST /api/groups` | Create a crew (caller = owner and member) | `{name}` | `201 Crew` |
| `POST /api/groups/join` | Join with the secret code | `{joinCode}` | `Crew` |
| `POST /api/groups/{id}/leave` | Leave | none | `204` |
| `GET /api/groups/{id}/leaderboard?range=week\|month\|all` | Members ranked by points | none | `{entries:[{rank,userId,name,points,isYou}], challenge?:{title,done,goal}}` |

`Crew = { id, name, joinCode, memberCount, isOwner }`. Join by a random secret `joinCode`,
never by `publicId`. Tables to add: `groups(id,name,joinCode UNIQUE,owner)`,
`group_members(groupId,userId)`, `point_events(id,userId,points,sourceId UNIQUE,createdAt)`;
award points inside the same transaction that saves a workout log.

## Database changes the app needs

1. **`weight_logs`** (id, user, logDate, weightKg, UNIQUE(user, logDate)): this is the user's own BODY weight. `workout_logs.weightKg` is the weight lifted, which the app already uses for lift charts and PRs, but it cannot give a body-weight history (`Profile.weight` is one number). Entity provided in `backend/`.
2. Optional `Profile.targetWeightKg` (nullable). Optional `workout_logs.sessionId` (+ duration) so one session = one id instead of "distinct day".
3. The three group tables above (entities provided in `backend/`).
4. Nothing else: calories, streaks, volume, PRs, burned calories and "onboarding done" are all computed.

## Watch out for

* `GET /api/profile/me` **404 before onboarding**, 200 after. This single rule drives the onboarding screens.
* Ownership: every `{id}` must belong to the caller (404 otherwise).
* `workout_exercises` has `UNIQUE(day, exercise_order)` and `workout_days` `UNIQUE(plan, day_number)` (day numbers 0-6): when you delete or reorder, renumber in one transaction (move to temporary orders first).
* `nutrition_logs` has `UNIQUE(user, log_date)`: upsert, and use the `date` the client sends (never "today" from the server).
* Rotate refresh tokens; a revoked token coming back means theft, revoke all of that user's tokens. Rate-limit login, refresh and join.
* Normalise email to lower case; BCrypt the password; `passwordHash` is nullable so reject password login when it is null.
* Return DTOs, not entities. HTTPS only.

## Exercise names the app ships (use them when generating plans)
* **Chest**: Barbell Bench Press, Incline Dumbbell Press, Dumbbell Bench Press, Machine Chest Press, Cable Fly, Push-ups
* **Back**: Pull-ups, Barbell Row, Lat Pulldown, Seated Cable Row, One-arm Dumbbell Row
* **Shoulders**: Overhead Press, Dumbbell Shoulder Press, Lateral Raise, Face Pull
* **Biceps**: Barbell Curl, Hammer Curl
* **Triceps**: Triceps Pushdown, Skull Crusher, Dips
* **Quads**: Barbell Squat, Leg Press, Goblet Squat, Walking Lunge, Leg Extension
* **Hamstrings**: Romanian Deadlift, Leg Curl
* **Glutes**: Hip Thrust, Glute Bridge
* **Calves**: Standing Calf Raise
* **Core**: Plank, Cable Crunch, Hanging Leg Raise


## Offline-first rules (what the backend must guarantee)

### Workout (replayed changes)
- Every POST/PUT/DELETE of the workout feature may carry an `Idempotency-Key` header. Store the key with the created
  result (unique per user); if the same key arrives again, return the ORIGINAL response and do not create a second row.
- `POST /api/workout/logs`: `performedAt` is the real moment the workout ended (can be hours/days old when it was done offline).
- `GET /api/workout/stats` must also return `lastWorkoutDate` (`yyyy-MM-dd` in the user's `offsetMinutes`).
- Streak rule (the app uses the same one offline): a session continues the streak when the gap to the previous
  session is at most 2 calendar days; the streak is 0 when the last session is older. "This week" = Monday..Sunday
  (returned in the 0 = Saturday numbering).

### Nutrition, weight and cached reads
- Nutrition and weight requests are replayed later, so each carries the day the user logged it (`date`) and an `Idempotency-Key`.
  `POST /api/nutrition/logs` ADDS macros once per key; `POST /api/nutrition/water` adds water once per key;
  `POST /api/progress/weight` with the same `date` replaces that day's weight.
- `burnedKcal` = MET 5.5 x body weight (kg) x workout hours (sum of that day's sessions); the app shows the same estimate until the server answers.
- The app keeps the last `GET /api/progress/overview` and `GET /api/nutrition/summary` answers on the phone and replaces them only when nothing is waiting to be sent.
