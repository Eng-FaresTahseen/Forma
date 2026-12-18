# Flutter Milestone 3 Follow-up — Subscription Price & Analyze Warning

## Findings from the latest local test output

- 134 tests passed; one subscription test failed.
- The failing assertion is caused by `monthlyLabel` being gated on `canSubscribe`.
- `SubscriptionInfo.fromJson` intentionally sets `canSubscribe` to `false` because the current subscription API does not expose checkout. That should not hide the Pro plan's catalogue price from the profile display.
- The only `flutter analyze` warning is an unused private `_Wordmark` widget in `welcome_screen.dart`.

## Changes

1. `lib/models/subscription_models.dart`
   - Make `monthlyLabel` depend on the canonical plan code (`PRO`), not checkout permission.
   - Keep MAX without a public monthly price because it is an internally assigned tier.
2. `lib/screens/welcome_screen.dart`
   - Remove the unused `_Wordmark` class. No UI behavior changes.
3. `test/subscription_test.dart`
   - Assert that Pro displays its catalogue price even with `canSubscribe == false`.
   - Assert that MAX does not display the Pro catalogue price.

## Apply

Extract this difference ZIP into the Flutter project root, preserving paths. Then run `dart format` on the three Dart files, followed by `flutter analyze` and `flutter test`.

## Validation

This patch has not been executed in this environment. The user's latest output is the baseline: 134 tests passed and one failed; `flutter analyze` reported one unused-element warning.
