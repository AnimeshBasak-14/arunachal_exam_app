# Dawnlit: smoother and rounder

**Approved in conversation, 2026-12-24.** Shape values are the builder's proposal, for the owner to check.

## Why

Dawnlit should feel smooth and calm on cheap Android phones. Today some changes are abrupt (tabs cut instantly, the tab bar jumps, images pop in) and the screens look boxy.

## Goals

- **Motion:** three speeds only: quick 160 ms, normal 240 ms, slow 360 ms, all `easeOutCubic`.
- **Tabs:** the selected pill glides and the new page fades in.
- **Loading:** no full-screen spinners. Pictures don't make the page jump.
- **Images:** question and news pictures are kept on the phone and decoded at screen size.
- **Haptics:** a light tap on tab change, starting or submitting a test, bookmarking and clearing an answer.
- **Rounder:** pill buttons and fields; cards 28 (was 20); thumbnails and small controls 20 (was 14); sheets and dialogs 32.
- **Fewer boxes:** cards lose their outline and shadow in light mode. Menu rows, papers, news and recent tests sit on the page without a box each. The three Performance tiles become one card.

```
Before                          After
┌──────────────────────────┐
│ ⌖  Exam goal           > │     (⌖)  Exam goal          >
├──────────────────────────┤
│ ▦  Study plan          > │     (▦)  Study plan         >
└──────────────────────────┘
┌──────────────────────────┐
│          Next            │     (          Next          )
└──────────────────────────┘
```

## Not changing

Colours, fonts, wording, features, navigation, sign-in, exam scoring and saving, the admin editors, the web portal in `web/` and the sites in `sites/`.

## Constraints

- Dark cards keep a hairline, because `#111111` on black barely shows without one.
- Text at 130% on a 360 px phone must still fit. Tap targets stay at least 48 px.
- Answer options stay as filled shapes, so the whole tap area is visible.
- Android's predictive back and the iPhone back swipe stay. Pushed screens already share one transition per platform.
- With reduced motion on, Flutter already shortens ordinary animations. Automatic page turns and scrolls ignore the setting, so those must jump instead.

## Approaches

1. **Change the shared tokens and widgets, then fix the exceptions (chosen).** Nearly every student screen uses them, so the look stays consistent and the change stays small.
2. **Restyle screen by screen.** More freedom for each screen, but slow, and it brings back the inconsistency we are removing.
3. **Add an animation or UI package.** More effects, but a bigger app and more work for cheap phones.

## Success

All existing tests pass, before and after pictures exist for every screen, and frame timings are no worse than before. Timings on a Mac only compare before with after. Only a real Android phone shows how it feels to students.
