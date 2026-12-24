# Dawnlit Smoother and Rounder Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make Dawnlit's student screens move consistently, load without jumps, and look rounder with fewer boxes.

**Architecture:** Add motion tokens, change the shape tokens, and update the shared Aura widgets so most screens follow automatically. Then fix the call sites that bypass them.

**Tech Stack:** Flutter 3.47, Riverpod, go_router, cached_network_image, flutter_cache_manager.

**Spec:** `docs/superpowers/specs/2026-12-24-smooth-rounder-design.md`

## Global Constraints

- Work on local branch `ui/smooth-rounder`, cut from `redesign/donyi-prep`. Never push.
- Speeds: quick 160 ms, normal 240 ms, slow 360 ms; curve `Curves.easeOutCubic`.
- Radii: `radiusXS` 12, `radiusS` 20, `radius` 28, `radiusL` 32, `pill` 99.
- Don't touch colours, copy, `lib/features/admin/`, `web/`, `sites/`, auth logic, or exam scoring and draft saving.
- No new runtime packages. `integration_test` (Flutter SDK) may be added as a dev dependency.
- Tap targets at least 48 px. Layouts must hold at 360 px width and 130% text.
- **Check** means running `flutter analyze` and `flutter test` at the same time. Expected: no issues, all tests pass (baseline 283 passed, 3 skipped).

## Review Focus

1. Long button label at 130% text on a 360 px phone: the pill grows and no text is cut off (Task 3).
2. Question picture while offline: says "Image unavailable offline" and retries on tap (Task 6).
3. Reduced motion on, tapping Next in an exam: jumps to the next question without an error (Task 2).
4. Tapping tabs quickly: settles on the last one tapped, with no overflow mid-glide (Task 5).
5. Dark mode: cards still have a visible edge (Task 4).

---

### Task 1: Timing baseline

**Files:** Modify `pubspec.yaml`; create `integration_test/smoothness_test.dart`, `test_driver/perf_driver.dart`

**Produces:** `build/smoothness.json` with average, 90th percentile and worst build and raster times for `tabs`, `library_scroll`, `gk_scroll` and `exam_paging`.

- [ ] Create the branch and commit the spec and this plan.
- [ ] Write the test using `traceAction` or `watchPerformance`, with seeded data like `test/helpers/test_app.dart` and no network. The measured part must finish within a minute.
- [ ] Run `flutter drive --profile -d <device> --driver=test_driver/perf_driver.dart --target=integration_test/smoothness_test.dart`. Use an Android phone if one is connected, otherwise macOS. The iOS simulator can't run profile mode.
- [ ] Run it three times one after another, never in parallel, and keep the median as `build/smoothness_before.json`. If the macOS build can't run, record why and use Chrome profile mode.
- [ ] Commit.

### Task 2: Motion tokens

**Files:** Create `lib/core/theme/motion.dart`, `test/core/motion_test.dart`; modify every non-admin file with `Duration(milliseconds: …)` on an animation.

**Produces:**

```dart
abstract final class AuraMotion {
  static const quick = Duration(milliseconds: 160);
  static const normal = Duration(milliseconds: 240);
  static const slow = Duration(milliseconds: 360);
  static const curve = Curves.easeOutCubic;
}
Future<void> glideToPage(BuildContext context, PageController c, int page);
Future<void> glideTo(BuildContext context, ScrollController c, double offset);
```

Both helpers use `slow` and `curve`, and jump when `MediaQuery.disableAnimationsOf(context)` is true. `animateTo` rejects a zero duration.

- [ ] Write failing tests: with `disableAnimations: true`, `glideToPage(…, 2)` leaves `controller.page == 2` after one `pump()`. With it false, the page is between 0 and 2 after 100 ms and is 2 after 400 ms.
- [ ] Add an exam test: reduced motion on, tap Next, expect "Question 2" and `tester.takeException()` to be null.
- [ ] Add a source test: no `Duration(milliseconds:` in `lib/` outside `motion.dart` and `lib/features/admin/`, except an allowlist of delays and effects: photo retry backoff, the learn feed's 700, 1800 and 320 ms delays and 650 ms effect, the 1400 ms live pulse, the 1600 ms coin.
- [ ] Run them and see them fail. Implement. Map 200 ms and below to `quick`, 220–280 to `normal`, 300 and above to `slow`.
- [ ] Use the helpers at all five sites: `learn_feed_screen.dart` (2), `chatbot_screen.dart`, `result_screen.dart`, `exam_screen.dart`.
- [ ] Check, then commit.

### Task 3: Rounder shapes

**Files:** Modify `lib/core/theme/aura.dart` (`AuraSpace`), `lib/core/theme/app_theme.dart`, non-admin radius literals; create `test/core/shape_test.dart`

**Produces:** `AuraSpace.radiusXS`, `radiusS`, `radius`, `radiusL`, `pill` with the values above.

- [ ] Write failing tests: filled, elevated and outlined buttons use `StadiumBorder`; input borders use `radius`; sheets, dialogs and the drawer use `radiusL`; the snack bar uses `radiusS`.
- [ ] Add a layout test: a `FilledButton` labelled "Read full story on The Arunachal Times" at 360 px and 130% text has no overflow and is at least 48 px high.
- [ ] Add a source test: no numeric `Radius.circular(` in `lib/` outside `aura.dart` and `lib/features/admin/`. The tab bar's own radii are allowed.
- [ ] Implement. Literals 5–12 become `radiusXS`, 14 becomes `radiusS`, 16–24 become `radius`, 99 becomes `pill`. The 6 px corner on chat bubbles stays as a named constant in that file.
- [ ] The admin editors use `AppTheme.legacyTheme`, so their buttons get rounder too. Confirm they still lay out.
- [ ] Check, then commit.

### Task 4: Fewer boxes

**Files:** Modify `aura.dart`, `aura_widgets.dart`, `paper_widgets.dart`, `analytics_screen.dart`, `current_affairs_gk_screen.dart`, `pyq_library_screen.dart`, `mock_tests_screen.dart`; create `test/core/boxes_test.dart`

**Produces:** `Aura.cardEdge` (light: transparent; dark: same as `hairline`) and `GlassList({required children, double indent = 56, bool boxed = false})`.

- [ ] Write failing tests: a light `GlassCard` has no visible border or shadow; a dark one has a `hairline` border; `borderColor` still wins; `elevated: true` keeps its shadow in light mode; `GlassList` contains a `GlassCard` only when `boxed` is true.
- [ ] Implement `GlassCard` and `GlassList`. Open lists have no fill or dividers but keep a transparent `Material`, so taps still show ink.
- [ ] `GlassListRow`: icon in a 40 px `surface` circle, 4 px side padding, ink rounded to `radiusS`.
- [ ] Pass `boxed: true` to the reading lists that use `indent: 18`: notifications (2), grammar hub, chatbot, syllabus.
- [ ] `PaperRow`, `AttemptRow` and `_StoryRow` become open rows with the same content and tap action. Match their loading placeholders to the new shape.
- [ ] Replace the three `_Tile` cards on Performance with one `GlassCard` holding three equal columns.
- [ ] Check, including `test/a11y`. Render the screenshots and look at the dashboard, library, account, Performance and GK hub in light and dark. Commit.

### Task 5: Gliding tabs

**Files:** Modify `lib/features/shell/view/app_shell.dart`; create `test/shell/tab_motion_test.dart`

- [ ] Write failing tests: 80 ms after tapping Mock Tests the selected pill is between its start and end positions; tapping three tabs 50 ms apart ends on the last with no exception; scroll position on the first tab survives a round trip; tapping a new tab sends one `HapticFeedback.selectionClick`, and tapping the current tab sends none.
- [ ] Implement. Replace the `flex` jump with `AnimatedContainer` widths from a `LayoutBuilder` (selected 7/16, others 3/16) at `normal`. Keep the `IndexedStack` and wrap it in a `FadeTransition` that runs from 0 to 1 at `quick` on each change.
- [ ] Check, then commit.

### Task 6: Pictures

**Files:** Modify `lib/core/widgets/net_photo.dart`, `question_view.dart`, `current_affairs_gk_screen.dart`; create `test/core/net_photo_test.dart`

**Produces:** `NetPhoto(url, {fit, decodeWidth, placeholder, Widget? failed, CacheManager? cache})` and `newsCache` (key `dawnlit_news`, 7 days, 150 pictures), so news never pushes out study photos.

- [ ] Write failing tests: a failed question picture shows "Image unavailable offline"; `failed` replaces the default icon and is still tappable; without `failed` the behaviour is unchanged.
- [ ] Implement. Question pictures use `NetPhoto` with `BoxFit.contain`, a 160 px placeholder, screen-width decoding, and `AnimatedSize` at `normal` so the page grows smoothly.
- [ ] News pictures use `NetPhoto` with `newsCache`; thumbnails decode at 112 or 84 logical px times the pixel ratio.
- [ ] Check, then commit.

### Task 7: Loading and haptics

**Files:** Modify `exam_screen.dart`, `main.dart`, `paper_widgets.dart`, `bookmarks_screen.dart`; extend `test/exam/exam_screen_test.dart`

- [ ] Write failing tests: while a paper loads, the exam screen shows `SkeletonBox` widgets and no `CircularProgressIndicator`, and still exposes the text "Preparing your paper…".
- [ ] Add haptic tests: "Begin exam mode", "Study with answers" and a confirmed submit send `lightImpact`; bookmarking and clearing an answer send `selectionClick`.
- [ ] Implement. The exam placeholder is two question lines and four option shapes. The `/` route shows the plain background instead of a spinner.
- [ ] Check, then commit.

### Task 8: Prove it

**Files:** Modify `docs/ui_ux_upgrade_prompt.md`, whose design rules still say 20/14 corners, outlined cards and 200–260 ms

- [ ] Render both screenshot suites at the same time and compare every screen with the "before" set. Fix anything clipped, crowded or off-centre.
- [ ] Run the Task 1 timing three times on the same device and compare medians. Investigate anything more than 10% slower.
- [ ] Walk through onboarding, all four tabs, a paper, an exam and results on the iPhone simulator in light and dark.
- [ ] Update the design rules, run Check, commit, and report the results, including anything that didn't improve.
