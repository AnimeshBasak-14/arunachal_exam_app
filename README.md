# Dawnlit

Study app for APPSC and APSSB exams in Arunachal Pradesh, by ZAP. Previous year papers, mock tests, GK chapters, revision cards, a syllabus tracker and an AI tutor. Independent: not affiliated with any recruiting board or government.

## Run it

Needs Flutter (stable).

```
flutter pub get
flutter run --dart-define-from-file=dart_defines.env
```

`dart_defines.env` holds the public Supabase address and key and is not in git. Never build with `.env`: it contains server secrets.

The Google Maps key goes in `android/local.properties` as `MAPS_API_KEY=...`.

## Check it

```
flutter analyze
flutter test
```

`test/a11y` holds every screen to 48 dp tap targets, a name on every button and 4.5:1 text contrast, in both themes.

To see every screen as a picture:

```
flutter test --tags screenshots --run-skipped --update-goldens test/screenshots
```

The PNGs land in `test/screenshots/goldens/`.

## Where things are

| Path | What |
| --- | --- |
| `lib/core/theme/aura.dart` | Colours, type and spacing. Feature code uses only these. |
| `lib/core/widgets/aura/` | Shared cards, rows, headers, empty states |
| `lib/features/exam/` | The test engine. `data/exam_draft.dart` keeps an unfinished test on the phone. |
| `lib/features/legal/` | Privacy policy and terms. Keep in step with `sites/student/privacy.html` and the Play data safety form. |
| `lib/features/auth/data/guest_mode.dart` | Which pages open without an account |
| `sites/student/`, `sites/admin/` | The public website and the question admin |
| `supabase/functions/ai-tutor/` | Proxy that keeps the Gemini key off the phone |
| `store/` | Play Store text and images |
| `brand/` | Logo files and colours |
| `docs/LAUNCH_SETUP.md` | Console steps before launch |

## Release

```
flutter build appbundle --release --dart-define-from-file=dart_defines.env --dart-define=SUPPORT_EMAIL=you@example.org
```

Without `SUPPORT_EMAIL` the app builds, but the contact row and the "report this answer" button in the tutor stay hidden. Google Play expects a way to report AI answers, so set it.
