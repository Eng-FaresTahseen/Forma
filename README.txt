Forma Flutter subscription compatibility patch v2

Replace these files in your project:
  lib/models/subscription_models.dart
  lib/screens/premium_sheet.dart

Then run from the Flutter project root:
  flutter test test/subscription_test.dart
  flutter test

Changes:
- Legacy/default price label still returns "£6.99 / month".
- Backend PRO code uses the existing user-facing "Premium" label when the server
  does not provide a display name. An explicit backend planName still wins.
- Legacy cached `premium: true` values round-trip correctly even if their old
  planCode was still FREE.
- Old PREMIUM payloads preserve the Premium display label.
- The Premium sheet no longer displays a fake self-service subscription price
  when the backend exposes read-only subscriptions.

The current backend GET /api/subscription remains read-only. Parsed current
backend responses continue to set canSubscribe=false unless the server payload
explicitly supplies a legacy self-service pricing contract.
