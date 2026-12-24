# Student site: smoother, rounder, and the one we publish

**Why.** The page we publish (`web/`) is a mock-up with invented scores, news and
tutor replies. `sites/student/` is real and already looks like Dawnlit. Publish that
one, with the same feel as the app.

**Approaches.** A: upgrade `sites/student/` and publish it. B: polish the mock-up.
The owner chose A on 24 December 2026. The cost is no AI tutor, news or custom test on
the web for now.

**Shapes.** Same sizes as the app: 12, 20, 28, 32 px and full pills. Papers, articles,
places and topics are open rows. Numbers that belong together share one card.

**Motion.** 160, 240 and 360 ms, ease-out. The selected menu item glides. Pages and
cards fade in. All of it stops when the device asks for less motion.

**Smoothness.**
- A page shows its own shape while it loads, but only if it takes longer than 150 ms.
- A slow page can never replace the page opened after it.
- Practice changes only the card. An exam changes only what the tap affects.
- Pictures keep a space, fade in, and say so when they can't load.
- Going back returns to where you were in a list.

**Fixes.** Readable logo in dark mode, a Home tab on phones, paper filters by board,
papers grouped by year, an exam clock that stays right in a hidden tab, and rounded
dialogs in place of the browser's own.

**Publishing.** `deploy-web.yml` publishes `sites/student/`. `web/` stays in the repo,
unpublished. Nothing changes online until `main` is pushed.

**Not in this change.** Copy, colours, question data and `sites/admin/`.
