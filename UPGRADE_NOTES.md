# UI and UX upgrade, December 2026

Version 2.1.0. The look and palette are unchanged.

## What changed
- Press feedback, 48 dp targets, reduced motion support, accessibility labels.
- Mock tests can be saved, left and resumed.
- Guest mode ("Look around first").
- No notification permission request at launch.
- Privacy and Terms screens in the app and on the student site.
- Placeholder personal details removed from the app; tests updated.
- Honest wording for the weekly mock, News and sync.
- Grammar test: leave confirmation and timer fixes. AI tutor: retry, undo, report.
- Student site: share image, footer, accessibility and dark-theme button fixes.
- Play Store listing text and graphics in `store/`.

## Checks
- `dart analyze lib test`: clean.
- 283 tests passed.
- Android debug APK builds.
- Student site: automated accessibility scan clean in light theme.

## Not verified
- Dark-theme site scan after the last style edit.
- The recomposed store feature graphic.
- A release build on a real device.

## Not done
- Admin screens still use the old design tokens.
- The old `web/index.html` portal is still there.
- History is not restored on a new phone.

## Build note
Pass a support address with `--dart-define=SUPPORT_EMAIL=...`.
