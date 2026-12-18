# Flutter Test Fix Report

This small follow-up patch addresses failures observed after applying Milestone 3. It does not change the Shafeq action integration or backend API contract.

## Changes

1. `lib/models/subscription_models.dart`
   - Make the customer-facing subscription label follow the canonical backend plan code: FREE, PRO, MAX.
   - Preserve legacy `premium: true` instances as Pro when no canonical paid plan code is supplied.

2. `lib/screens/welcome_screen.dart`
   - Constrain floating badge text with `Flexible` and wrapping/ellipsis so the hero badges fit narrow screens and large text settings.

3. `test/widget_test.dart`
   - Update stale assertions to the current WelcomeScreen content and labels.
   - Assert the actual `FormaLogo` widget rather than expecting a plain `FORMA` text node.

## Validation status

Flutter/Dart is not installed in the preparation environment, so this patch has not been executed here. Run `flutter analyze` and `flutter test` locally after applying it.
