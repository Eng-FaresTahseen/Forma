# Backend contracts: status

The contracts below are now published in `Forma_Flutter_API_Documentation.md`
and implemented in the app (`data/http_feature_repositories.dart`,
`data/coach_repository.dart`, `data/faq_repository.dart`).

| Feature | Endpoints used |
|---|---|
| Support (user) | `/api/support/tickets`, `/{id}`, `/{id}/messages`, `/{id}/read` |
| Support / admin inbox | `/api/admin/support/tickets`, `/{id}`, `/messages`, `PATCH /status`, `/summary` |
| Upgrade request, redeem code | `/api/subscription-requests` (+ `/cancel`), `/api/redemption-codes/redeem` |
| Admin requests | `/api/admin/subscription-requests` (+ approve / reject), `PUT /api/admin/users/{id}/subscription` (DEACTIVATE = revoke) |
| Admin identity | `GET /api/admin/me` (200 = admin, 403 = not) |
| App updates | `GET /api/app-updates/check`, `GET /api/app-updates/download` (302, needs the token) |
| Structured AI answers | `POST /api/coach/chat` (`responseType`, `type`, `data`) |
| Meal photo analysis | `POST /api/coach/food-analysis` (multipart, Premium) |
| FAQ | `GET /api/faq` (bundled FAQ is the offline fallback) |

## Still not covered by the API document

The app still calls these; verify production deployment and provider/mail configuration:
`/api/auth/forgot-password`, `/api/auth/reset-password` (implemented in Spring source; reset is safely disabled if its dedicated `PASSWORD_RESET_CODE_PEPPER` is absent). Target weight is implemented as `PUT /api/profile/target-weight` in Spring source.

## Documented but without a screen yet

Saved coach conversations (`/api/coach/conversations*`), admin users, AI and
registration analytics, redemption-code and FAQ administration, ticket
assignment / internal notes, user-side ticket close, `/api/support/unread-count`.

## Shafeq persona (coach name)

The app shows the coach as "Shafeq" and the Spring text, structured-plan and food-photo prompts now use that identity. No AI prompt is sent from Flutter; prompts remain on the server. `POST /api/coach/chat` includes the request/message data and `responseType`, while photo analysis uses its own multipart endpoint.
