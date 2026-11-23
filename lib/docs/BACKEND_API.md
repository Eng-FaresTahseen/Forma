# Forma: backend API contract

Everything the Flutter app calls, in the form

    {DOMAIN}/api/{feature}/{part}

The app reads the domain from `--dart-define=API_BASE_URL=https://api.example.com`.
This document is the contract: build the Spring controllers to match it and
the app works without further changes.

## 1. Conventions

| Topic | Rule |
|---|---|
| Format | JSON, UTF-8. Send `Content-Type: application/json`. |
| Auth | `Authorization: Bearer <accessToken>` on every endpoint except `auth/register`, `auth/login`, `auth/refresh`, `auth/logout`. |
| Instants | ISO-8601 in UTC, e.g. `2026-11-22T10:15:30Z` (Java `Instant`). |
| Calendar days | The app sends `date` as `yyyy-MM-dd` **in the user's local time zone**. The server never guesses a day boundary from UTC. |
| Enums | `UPPER_SNAKE_CASE` strings (`BUILD_MUSCLE`, `FULL_GYM`). The app accepts any case on input. |
| IDs | UUID strings. |
| Errors | Any non-2xx returns `{ "message": "Human readable", "errors": { "field": "problem" } }`. `errors` is optional. `message` is shown to the user as-is, so keep it friendly and never leak stack traces or SQL. |
| Empty answers | `204 No Content` for deletes / reorder / logout. |
| Unknown fields | Ignore them (so the app and server can evolve separately). |

Status codes the app understands: `400/422` validation, `401` bad/expired token
(or wrong login), `403` forbidden, `404`, `409` conflict (email already used),
`429` rate limited, `5xx`.

## 2. Authentication (JWT)

* **Access token**: JWT, **1 hour**. Claims: `sub` = user id, `iat`, `exp`, `typ=access`.
* **Refresh token**: **90 days**, **rotated on every use**. The app stores both in the
  Android Keystore / iOS Keychain.
* The app never refreshes on a timer. It refreshes **only after a `401`**, once even
  if several requests fail together, then replays the request.
* If `POST /api/auth/refresh` answers `400/401/403` the app logs the user out.
  A network error or `5xx` never logs the user out.

### Endpoints

| Method | Path | Body | Response |
|---|---|---|---|
| POST | `/api/auth/register` | `{name,email,password}` | `201` AuthResponse |
| POST | `/api/auth/login` | `{email,password}` | `200` AuthResponse |
| POST | `/api/auth/refresh` | `{refreshToken}` | `200` `{accessToken,refreshToken}` |
| POST | `/api/auth/logout` | `{refreshToken}` | `204` |
| GET | `/api/auth/me` | none | User |

```json
// AuthResponse
{
  "user": {
    "id": "6f1c...-uuid",
    "publicId": "FRM4K9Q2",
    "name": "Fares Tarek",
    "email": "fares@example.com",
    "createdAt": "2026-09-01T08:00:00Z",
    "onboardingCompleted": false
  },
  "accessToken": "eyJ...",
  "refreshToken": "..."
}
```

`onboardingCompleted` is how the app resumes onboarding after a restart.
Derive it from "this user has a Profile row" (or keep a boolean column).

Never return `passwordHash`. Validation the app also does: name 2+ chars,
valid email, password 8+ chars.

## 3. Profile

| Method | Path | Body | Response |
|---|---|---|---|
| GET | `/api/profile/me` | none | UserProfile |
| POST | `/api/profile/onboarding` | OnboardingRequest | OnboardingResult |

```json
// OnboardingRequest  (the three onboarding screens in ONE call)
{
  "goal": "BUILD_MUSCLE",          // BUILD_MUSCLE | LOSE_FAT | GET_STRONGER | STAY_ACTIVE
  "gender": "MALE",                // MALE | FEMALE
  "age": 24,
  "heightCm": 178,
  "weightKg": 76.5,
  "daysPerWeek": 4,                // 1..7
  "experience": "INTERMEDIATE",    // BEGINNER | INTERMEDIATE | ADVANCED
  "equipment": "FULL_GYM"          // FULL_GYM | DUMBBELLS | BODYWEIGHT
}

// OnboardingResult
{
  "profile": { ...same fields as the request..., "targetWeightKg": null },
  "nutritionGoal": { "calories": 2420, "proteinG": 170, "carbsG": 260, "fatG": 72, "waterL": 2.5 },
  "workoutPlan": { ...WorkoutPlan, see section 4... }
}
```

Do it in **one transaction** (profile + nutrition goal + plan + first weight entry),
and make it **idempotent**: calling it again replaces the previous result (the user can
go back from "Plan ready" and press "Build my plan" again).

Suggested maths: BMR (Mifflin-St Jeor) x activity factor from `daysPerWeek`, then
+10 % for BUILD_MUSCLE / GET_STRONGER, -20 % for LOSE_FAT; protein ~2.0 g/kg,
fat ~0.9 g/kg, rest carbs; water ~35 ml/kg. Generate the plan from `daysPerWeek`,
`experience`, `equipment`, `goal`.

## 4. Workout

A plan is: **WorkoutPlan -> exercises -> sets -> (reps, weight)**.
Each plan exercise also has a weekday `day` (1 = Mon ... 7 = Sun) and an order
inside that day.

| Method | Path | Body | Response |
|---|---|---|---|
| GET | `/api/workout/plan` | none | WorkoutPlan |
| POST | `/api/workout/plan/exercises` | `{exerciseCode, day, sets:[{reps,weightKg}]}` | PlannedExercise (`201`) |
| PUT | `/api/workout/plan/exercises/{id}` | `{day?, sets?}` (send only what changed) | PlannedExercise or `204` |
| DELETE | `/api/workout/plan/exercises/{id}` | none | `204` |
| PUT | `/api/workout/plan/days/{day}/order` | `{entryIds:[id,...]}` | `204` |
| GET | `/api/workout/exercises/{code}/alternatives?reason=` | none | `[Alternative]` |
| POST | `/api/workout/logs` | WorkoutSessionLog | WorkoutLogResult |
| GET | `/api/workout/stats` | none | WorkoutStats |

```json
// WorkoutPlan
{ "name": "Push / Pull / Legs / Upper",
  "exercises": [
    { "id": "uuid", "exerciseCode": "bench_press", "name": "Barbell Bench Press",
      "muscle": "CHEST", "equipment": "BARBELL", "day": 1, "position": 0,
      "sets": [ { "reps": 8, "weightKg": 60.0 }, { "reps": 8, "weightKg": 60.0 } ] }
  ] }
```
Return `exercises` ordered by `day`, then `position`. The app trusts that order.

```json
// Alternative  (optional endpoint; if it fails/empty the app falls back to the library)
{ "exerciseCode": "db_bench", "name": "Dumbbell Bench Press", "muscle": "CHEST",
  "equipment": "DUMBBELL", "note": "Closest movement. Try 3 x 10.", "matchPercent": 94 }

// WorkoutSessionLog (POST /api/workout/logs)
{ "title": "Push Day", "date": "2026-11-22", "durationSeconds": 3130,
  "exercises": [ { "exerciseCode": "bench_press",
                   "sets": [ { "reps": 8, "weightKg": 60 }, { "reps": 8, "weightKg": 62.5 } ] } ] }

// WorkoutLogResult  (the server computes everything shown on "Workout complete")
{ "volumeKg": 6840, "sets": 18, "durationSeconds": 3130,
  "newPrs": ["Barbell Bench Press"], "streakDays": 7 }

// WorkoutStats
{ "streakDays": 7, "totalWorkouts": 48, "completedDaysThisWeek": [1, 3, 5] }
```

Exercise library: the app ships these exercises and identifies them by `code`.
**Seed the same codes in your `Exercise` table** (the server may add more; the app
builds an unknown code from the `name/muscle/equipment` fields in the response).

| code | name | muscle | equipment | compound |
|---|---|---|---|---|
| `bench_press` | Barbell Bench Press | CHEST | BARBELL | yes |
| `incline_db_press` | Incline Dumbbell Press | CHEST | DUMBBELL | yes |
| `db_bench` | Dumbbell Bench Press | CHEST | DUMBBELL | yes |
| `machine_chest_press` | Machine Chest Press | CHEST | MACHINE | no |
| `cable_fly` | Cable Fly | CHEST | CABLE | no |
| `push_up` | Push-ups | CHEST | BODYWEIGHT | yes |
| `pull_up` | Pull-ups | BACK | BODYWEIGHT | yes |
| `barbell_row` | Barbell Row | BACK | BARBELL | yes |
| `lat_pulldown` | Lat Pulldown | BACK | CABLE | yes |
| `seated_row` | Seated Cable Row | BACK | CABLE | no |
| `db_row` | One-arm Dumbbell Row | BACK | DUMBBELL | yes |
| `ohp` | Overhead Press | SHOULDERS | BARBELL | yes |
| `db_shoulder_press` | Dumbbell Shoulder Press | SHOULDERS | DUMBBELL | yes |
| `lateral_raise` | Lateral Raise | SHOULDERS | DUMBBELL | no |
| `face_pull` | Face Pull | SHOULDERS | CABLE | no |
| `barbell_curl` | Barbell Curl | BICEPS | BARBELL | no |
| `hammer_curl` | Hammer Curl | BICEPS | DUMBBELL | no |
| `triceps_pushdown` | Triceps Pushdown | TRICEPS | CABLE | no |
| `skull_crusher` | Skull Crusher | TRICEPS | BARBELL | no |
| `dips` | Dips | TRICEPS | BODYWEIGHT | yes |
| `squat` | Barbell Squat | QUADS | BARBELL | yes |
| `leg_press` | Leg Press | QUADS | MACHINE | yes |
| `goblet_squat` | Goblet Squat | QUADS | DUMBBELL | yes |
| `lunge` | Walking Lunge | QUADS | DUMBBELL | yes |
| `leg_extension` | Leg Extension | QUADS | MACHINE | no |
| `rdl` | Romanian Deadlift | HAMSTRINGS | BARBELL | yes |
| `leg_curl` | Leg Curl | HAMSTRINGS | MACHINE | no |
| `hip_thrust` | Hip Thrust | GLUTES | BARBELL | yes |
| `glute_bridge` | Glute Bridge | GLUTES | BODYWEIGHT | no |
| `calf_raise` | Standing Calf Raise | CALVES | MACHINE | no |
| `plank` | Plank | CORE | BODYWEIGHT | no |
| `cable_crunch` | Cable Crunch | CORE | CABLE | no |
| `hanging_leg_raise` | Hanging Leg Raise | CORE | BODYWEIGHT | no |
Muscles: `CHEST BACK SHOULDERS BICEPS TRICEPS QUADS HAMSTRINGS GLUTES CALVES CORE`.
Equipment: `BARBELL DUMBBELL MACHINE CABLE BODYWEIGHT`.

## 5. Nutrition

| Method | Path | Body | Response |
|---|---|---|---|
| GET | `/api/nutrition/summary?date=2026-11-22` | none | NutritionSummary |
| POST | `/api/nutrition/logs` | NewFood | FoodLog (`201`) |
| DELETE | `/api/nutrition/logs/{id}` | none | `204` |
| POST | `/api/nutrition/water` | `{date, amountL}` | `{waterL}` (the new total for that day) |

```json
// NutritionSummary
{ "goal": { "calories": 2420, "proteinG": 170, "carbsG": 260, "fatG": 72, "waterL": 2.5 },
  "foods": [ { "id": "uuid", "name": "Chicken and rice", "meal": "LUNCH", "kcal": 640,
               "proteinG": 45, "carbsG": 70, "fatG": 12, "loggedAt": "2026-11-22T10:15:30Z" } ],
  "waterL": 1.5,
  "burnedKcal": 320 }

// NewFood
{ "date": "2026-11-22", "name": "Chicken and rice", "meal": "LUNCH",   // BREAKFAST|LUNCH|DINNER|SNACK
  "kcal": 640, "proteinG": 45, "carbsG": 70, "fatG": 12 }
```
The app derives eaten calories and macros by summing `foods`, so totals can never
disagree with the list. `burnedKcal` = estimate from that day's workout logs
(for example MET 5-6 x weightKg x hours trained).

## 6. Progress

| Method | Path | Body | Response |
|---|---|---|---|
| GET | `/api/progress/overview?days=90` | none | ProgressData |
| POST | `/api/progress/weight` | `{date, kg}` | `201` (body ignored) |

```json
// ProgressData. Arrays of 7 numbers are Monday..Sunday (volume) or the last 7 days
// oldest -> newest (calories/protein/water).
{ "goal": "BUILD_MUSCLE", "targetWeightKg": 80,
  "weights": [ { "date": "2026-09-01T00:00:00Z", "kg": 76.0 } ],
  "volumeThisWeek": [3200,4100,0,5200,3800,6840,0],
  "volumePrevWeek": [3000,3900,0,4600,3500,5200,0],
  "plannedSessions": 5, "completedSessions": 4,
  "lifts": [ { "name": "Barbell Bench Press",
               "sessions": [ { "date": "2026-11-15T00:00:00Z", "kg": 62.5, "reps": 9 } ] } ],
  "caloriesTarget": 2420, "caloriesLast7": [2250,2400,2300,1900,2420,2380,2300],
  "proteinTarget": 170,   "proteinLast7":  [140,150,128,110,145,135,112],
  "waterGoalL": 2.5,      "waterLast7":    [2.2,2.5,1.8,2.0,2.4,1.9,1.5] }
```
`lifts`: for each main lift, the **best set of each session** (heaviest weight,
reps at that weight). The insight engine (plateaus, PRs, trend) runs on the device
from this data. One weight per day: a second POST for the same date should
update, not duplicate.

## 7. Coach

| Method | Path | Body | Response |
|---|---|---|---|
| POST | `/api/coach/chat` | `{message}` | `{reply}` |

Keep the AI provider key **on the server only**. Build the prompt from the user's
profile, plan and recent logs. Limit message length (e.g. 1000 chars) and rate-limit
per user. The chat history is kept only on the phone for now.

## 8. Groups ("Gym Crew")

The app has a Gym Crew page (More > Gym Crew). Your current schema only has `User`,
so this feature needs new tables:

```
Group        (id, name, joinCode UNIQUE, ownerId -> User, createdAt)
GroupMember  (groupId, userId, joinedAt, PRIMARY KEY (groupId, userId))
PointEvent   (id, userId, points, reason, sourceId UNIQUE, createdAt)   -- ledger
```

| Method | Path | Body | Response |
|---|---|---|---|
| GET | `/api/groups/mine` | none | `[Crew]` |
| POST | `/api/groups` | `{name}` | Crew (`201`) |
| POST | `/api/groups/join` | `{joinCode}` | Crew |
| POST | `/api/groups/{id}/leave` | none | `204` |
| GET | `/api/groups/{id}/leaderboard?range=week\|month\|all` | none | Leaderboard |

```json
// Crew
{ "id": "uuid", "name": "Iron Squad", "joinCode": "K7Q2-9XMA", "memberCount": 4, "isOwner": true }

// Leaderboard  (entries sorted by points desc; `rank` starts at 1; `isYou` is computed per caller)
{ "entries": [ { "rank": 1, "userId": "uuid", "name": "Omar", "points": 1420, "isYou": false } ],
  "challenge": { "title": "5 workouts in 7 days", "done": 4, "goal": 5 } }   // challenge optional
```

* Join by a **secret `joinCode`**, not by a user's `publicId`. `publicId` is shown to
  friends, so it can be guessed or collected. Make codes random (8+ chars from an
  unambiguous alphabet), unique, and rate-limit `join`.
* Award points in the same transaction that saves a `WorkoutLog`, using the log id as
  `sourceId` (UNIQUE) so retries cannot double-count. Leaderboard =
  `SUM(points)` of the crew's members in the range.
* Cap the members per crew and the crews per user.

## 9. Backend design cautions (read this before coding)

**Tokens**
1. Store refresh tokens **hashed** (SHA-256 is enough for a random 256-bit token) in a
   `refresh_token` table: `id, userId, familyId, tokenHash, expiresAt, revokedAt, replacedBy`.
2. **Rotate** on every refresh, and detect reuse: if an already-used token comes
   back, revoke the whole family (someone copied it). The app handles the resulting
   `401` by logging out.
3. A concurrent double refresh from the same phone can look like reuse. The app
   already sends only one refresh at a time; still, allow a short grace window
   (~10 s) for the previous token before treating it as reuse.
4. Access tokens are stateless, so after logout one may still work for up to 1 hour.
   Accept that, or keep a small deny list keyed by `jti`.
5. Sign with a strong secret or an RSA/EC key from configuration, never from the repo.
   Pin the algorithm on verification. Keep access tokens small (`sub`, `exp`, `iat`).
6. Return **401** for missing/invalid/expired access token (so the app refreshes) and
   **403** for authenticated-but-not-allowed (so it does not).
7. The refresh endpoint must be public (no access token) but strictly rate-limited.

**Accounts**
8. Normalise email (trim + lower-case) before saving **and** before login, and put a
   UNIQUE index on it. Answer `409` on duplicates.
9. Hash passwords with BCrypt (cost 10-12) or Argon2. `passwordHash` is nullable in
   your entity, which is correct for Google accounts: login must reject users whose
   hash is null instead of crashing.
10. Use the same message for "unknown email" and "wrong password", and rate-limit
    login per IP and per email (Spring: Bucket4j or a gateway). Return `429`.
11. Never serialise the `User` entity directly. Use DTOs so `passwordHash` and
    internal ids cannot leak.

**Data safety**
12. **Ownership checks on every id** (`/plan/exercises/{id}`, `/nutrition/logs/{id}`,
    `/groups/{id}`): load by `id AND userId`, and return `404` when it is not the
    caller's. This is the most common real-world API bug (IDOR).
13. Validate on the server even though the app validates too: ranges for age, height,
    weight, kcal, reps, weight, `day` 1..7, list sizes, string lengths.
14. Time zones: store instants in UTC, store calendar days as `LocalDate` using the
    `date` the client sent. "Today" for streaks, nutrition and the week bars is
    always the client's date.
15. Plan edits are sent one by one and quickly (the app debounces set changes).
    Make `PUT` idempotent, keep `position` consistent when an exercise is added,
    deleted or moved to another day, and run the reorder in a transaction.
16. Use `BigDecimal` or round to 1 decimal for kg and litres; never compare doubles
    with `==`.
17. Make "log a workout" and "award points" **atomic** and idempotent. Consider an
    optional `Idempotency-Key` header for `POST /workout/logs` and `POST /nutrition/logs`
    so a retry after a flaky connection cannot save it twice.
18. Paginate or cap anything that can grow (logs, weights). `overview?days=` should
    allow at most ~365.

**Platform**
19. **HTTPS only** in production (the app refuses release builds on plain http).
    Enable HSTS. CORS is irrelevant for the mobile app; do not open it with `*`.
20. One error shape everywhere (`{message, errors}`): add a `@RestControllerAdvice`
    that maps validation, not-found, conflict and unexpected exceptions to it.
21. Log request ids, never tokens, passwords or full request bodies.
22. Version the API early (for example keep a `X-Min-App-Version` check) so you can
    force-update old apps when you change a contract.
