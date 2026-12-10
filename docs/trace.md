# Real development trace

This is an actual widget-test failure captured while building the app, not an invented planted crash.

- Message: `Expected: null; Actual: FlutterError:<A RenderFlex overflowed by 34 pixels on the right.>`
- First project-owned frame printed by the failing assertion: `main.<anonymous closure>`, `test/features/presentation_test.dart:43:363` in the pre-format source.
- Full host path: `C:/dev/QadamEvents/test/features/presentation_test.dart`.
- Context: the catalogue was rendered at 360 logical pixels with 2x text scaling.
- Root cause: the original fixed horizontal branding/city header could not fit at that scale. It was replaced with a wrapping header; cards also account for text scale.
- Regression: `Catalogue remains usable at 360px and largest font`, now passing.

The same initial log also reported a desktop login-panel Column overflow, with the application-owned widget locator `lib/features/auth/presentation/login_screen.dart:26:316`. That panel is now scrollable. Historical locations refer to the actual source before formatting/refactoring; current line numbers differ. Original output is preserved in `docs/validation/tests-initial.log`.
