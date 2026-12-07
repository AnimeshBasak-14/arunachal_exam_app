# Dawnlit system design

Goals: every learner gets a different, non-repeating set of questions; answers are never lost or double counted (ACID); the app learns what each learner is weak at and steers practice there; the question bank keeps improving and growing without anyone babysitting it.

## 1. Where things live today, and the problem

| Data | Today | Problem |
|---|---|---|
| PYQ / mock questions | Supabase Postgres | Fine. Source of truth. |
| Learn cards and articles | Dart code, plus `learn.json` on Firebase Hosting | Static. No per-user state, no statistics. |
| Profiles, quiz history | Firestore | Second database. No transaction across it and the question bank. |
| Progress on the website | Browser localStorage | Lost per device. Never reaches the server. |

Nothing records what a learner has already seen, so nothing can prevent repeats or learn from answers. That missing record is the foundation of this design.

**Decision: Postgres (Supabase) is the single system of record for everything that must be correct.** Firestore is retired for learning data (profiles can stay until migrated). Firebase Hosting stays for static files only (images, article JSON).

## 2. Data model

```
users(id, created_at, exam_target, daily_goal)              -- Supabase Auth id
items(id, kind, source, source_id, topic, subtopic, status,
      version, content_hash, cluster_id, created_at)        -- one row per askable thing
   kind: mcq_bank | card_quiz | card_flip      status: draft | live | retired
attempts(id, user_id, item_id, session_id, chosen, correct,
         ms_taken, shown_at, answered_at, client_id)        -- append-only, never updated
user_item_state(user_id, item_id, seen_count, last_seen,
                ease, interval_days, due_at, lapses)        -- spaced repetition state
user_topic_mastery(user_id, topic, mu, sigma, answered,
                   correct, updated_at)                     -- what the learner knows
item_stats(item_id, shown, correct, avg_ms, difficulty,
           discrimination, flag_rate, updated_at)           -- what the crowd tells us
sessions(id, user_id, mode, started_at, finished_at, seed)
question_flags(...)                                          -- exists
```

- `items.cluster_id` groups near-duplicates (same fact, reverse question, same bank question reused across mocks). Selection treats a cluster as one fact.
- `attempts` is append-only. Every derived table (`user_item_state`, `user_topic_mastery`, `item_stats`) can be rebuilt from it, so a bug in a model never destroys data.

## 3. ACID: how answers are recorded

All writes go through Postgres functions called over RPC, never loose table writes from the client.

- **Atomic**: `submit_answer(item, chosen, client_id)` runs in one transaction. It inserts the attempt, updates `user_item_state`, `user_topic_mastery` and XP/streak together, or none of them.
- **Idempotent**: `client_id` (a UUID made on the device) has a unique index with `user_id`. A retry after a flaky connection returns the original result instead of double counting. This is what makes offline-then-sync safe.
- **Consistent**: foreign keys, check constraints (`chosen in 'a'..'d'`), and the server decides correctness. The client never sends "correct", only the choice. Answer keys are never sent to the device before the answer for graded tests.
- **Isolated**: row-level security keeps each user to their own rows. Concurrent submits from two devices serialize on the `(user_id, item_id)` row (`INSERT ... ON CONFLICT DO UPDATE`), so counters never lose updates.
- **Durable**: Postgres WAL with Supabase's backups. Point-in-time recovery should be switched on before launch.

## 4. "Every user gets different questions" without repeats

Server-side function `next_items(user, mode, topic, n)`:

1. Candidates = `live` items for the requested scope, minus items in a cluster the user saw in the last N days (`user_item_state.last_seen`).
2. Remove items due later than now only if the mode is review. In review mode, prefer `due_at <= now()` (spaced repetition).
3. Score each candidate (section 5), then **sample** from the top slice instead of taking the top, using a per-user, per-day seed. Two users with the same weak topic therefore get different questions, and the same user gets a fresh set on the next call.
4. Enforce spacing: no two items of the same cluster in one batch; at most K from one source paper.
5. Insert the chosen items into `attempts`-pending rows (`shown_at`) in the same transaction, so the next call can never return them again, even from a second device at the same moment. Use `SELECT ... FOR UPDATE SKIP LOCKED` on the user's state row to serialize concurrent calls.

Mock and PYQ papers are the exception: a paper is a fixed, fair test, so its question order is fixed, but option order can be shuffled per attempt.

## 5. Recommendation engine that keeps learning

Keep it simple and explainable first; add machine learning only once there is data.

**Learner model.** Per topic, a mastery estimate `mu` with uncertainty `sigma`, updated after each answer with an Elo/Bayesian rule against the item's difficulty. Recent answers count more (decay), so it tracks improvement.

**Item score** used in step 3 above:

```
score = w1 * need(topic)          -- low mastery or high uncertainty in this topic
      + w2 * due(item)            -- spaced-repetition: overdue items first
      + w3 * fit(item, mastery)   -- difficulty near the learner's level (~70% expected success)
      + w4 * exam_weight(topic)   -- how often the exam asks this topic (from PYQ counts)
      - w5 * recency(cluster)     -- just seen
      - w6 * flag_rate(item)      -- suspect items sink
```

Weights start hand-set. A nightly job compares predicted and actual correctness and adjusts them (logistic regression is enough). Add an exploration share (about 15 percent) from topics the learner has not touched, so the engine can discover weak areas rather than only reinforce known ones.

**What the learner sees**: "Focus today: Polity, Governors" with the reason, a weak-topics list, and a streak. Explainable recommendations build trust and are easier to debug.

## 6. Questions keep improving and new ones arrive

**Quality loop (automatic).** A nightly job recomputes `item_stats`:
- difficulty = observed miss rate; discrimination = how well the item separates strong from weak learners;
- items nearly everyone gets right or wrong, or with negative discrimination, or a high flag rate, move to `needs_review`;
- an item whose most-chosen answer differs from the key is flagged as a probable wrong key.

**Duplicate control.** On import and nightly, compute a normalized text hash and an embedding. Items above the similarity threshold share a `cluster_id`. The admin Duplicates page (already built) is the review UI; merging picks one canonical item and retires the rest.

**Content pipeline.**
```
import / author  ->  draft  ->  auto checks (duplicate, key present, 2+ options)
                -> review (admin) -> live  -> stats -> needs_review or retired
```
Every edit bumps `items.version`; attempts keep the version they answered, so statistics are never mixed across a changed question.

**New questions.** AI-assisted drafting from the articles can produce candidates, but they enter as `draft` and need an admin to approve. New items get an exposure boost until they have ~30 answers (cold start), then normal scoring takes over.

**Answer keys.** Only about 2 percent of the bank has a key today. Missing keys are the biggest quality gap: fill them first (admin review queue sorted by popularity), because unscored items teach the recommender nothing.

## 7. Offline and clients

- The apps cache the next batch and queue answers locally with their `client_id`. On reconnect they replay; idempotency makes it safe.
- The student website and the Flutter app call the same RPCs, so progress follows the learner across devices.
- Learn cards (currently static JSON) become `items`, so they also get statistics and de-duplication.

## 8. Operations

- RLS on every user table; admin writes only through `is_admin()`; no secrets in clients.
- Rate-limit `submit_answer` and `next_items` per user.
- Indexes: `attempts(user_id, answered_at)`, `user_item_state(user_id, due_at)`, `items(topic, status)`.
- Nightly jobs (Supabase scheduled functions): stats refresh, mastery decay, weight tuning, duplicate clustering.
- Metrics to watch: repeat rate (target 0 within 14 days), median time to first question, mastery gain per week, flag rate, share of bank with keys.

## 9. Build order

1. **Foundation**: `items`, `attempts`, `user_item_state`, `submit_answer` with idempotency, `next_items` with no-repeat. Apps call these. (Fixes repeats permanently.)
2. **Mastery and recommendations**: topic mastery, scoring function, "focus today" screen.
3. **Quality loop**: `item_stats`, nightly review queue, wrong-key detection, clustering.
4. **Content growth**: answer-key backfill, AI-assisted drafts into review, cold-start boost.
5. **Tuning**: learned weights, A/B tests on recommendation variants.

## 10. Decisions needed before building

1. Confirm Postgres as the single source of truth and retire Firestore for quiz history.
2. Sign-in: anonymous-first with optional email (keeps friction low) or sign-in required.
3. Should graded mock tests keep a fixed order, or draw from the bank per attempt?
4. Is AI-assisted question drafting wanted, with admin approval always required?
