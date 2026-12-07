# Prompt for Gemini: build the Dawnlit learning backend

Paste everything below the line into Gemini. Attach `docs/system_design.md` and, if it can take them, the files listed under "Context".

---

## Role

You are a senior backend and mobile engineer. You are helping build **Dawnlit**, an exam-prep product for Arunachal Pradesh competitive exams (APPSC, APSSB). Work step by step, show your plan before writing code, and never skip a verification step.

## What to build

Implement the learning backend described in the attached `system_design.md`:

1. **Per-user answer history** stored in Postgres with full ACID guarantees.
2. **No-repeat question selection**: every learner gets a different, fresh set, and the same fact is never asked twice close together.
3. **A recommendation engine** that learns each learner's weak topics and steers practice toward them.
4. **A quality loop** that improves questions over time and lets new ones in safely.

## Context (the existing system, do not break it)

- Backend: **Supabase** (Postgres 17, project ref `fllopztywwblbucvaths`). Existing tables: `tests`, `questions`, `question_groups`, `question_flags`, `admin_users`. Admin writes are guarded by the function `is_admin()` and row-level security.
- `questions` columns that matter: `id uuid`, `test_id`, `question_number`, `question_text`, `options jsonb` (array of `{id, text}`), `correct_answer` (the real key, empty string when missing), `correct_option` (usually null), `explanation`, `subject`, `topic`, `difficulty`, `review_status` (`unreviewed|approved|flagged|needs_ocr_rerun`).
- The bank has about 2,900 questions and **only about 2% have an answer key**. About 200 are exact duplicates.
- Clients: a Flutter app (Riverpod, go_router) and a vanilla JS website. Both read from the Supabase REST API with the public publishable key.
- Learn cards are static data, built in Dart (`lib/features/learn/data/learn_deck.dart`) and exported to `learn.json`. They must become first-class `items`.
- Quiz history currently lives in Firestore. Move it to Postgres.

## Rules you must follow

- All schema changes are **SQL migrations** in `supabase/migrations/`, numbered, reversible, and safe to run on a database that already has data. Never drop or rewrite existing tables in a migration.
- **The server decides correctness.** The client sends only the chosen option, never "correct".
- Every user table has **row-level security**: a user can read and write only their own rows.
- Every write goes through a **Postgres function (RPC)** that runs in one transaction. No loose table writes from clients.
- `submit_answer` must be **idempotent** using a client-generated `client_id` with a unique index on `(user_id, client_id)`.
- Never expose answer keys to the client before the answer is submitted in graded tests.
- Do not put secrets in client code. Use only the publishable key.
- Keep changes small and reviewable. After each step, say what changed and how to check it.

## Process (do these in order, stop after each for confirmation)

### Step 1: Foundation schema
Create migration `010_learning_core.sql` with:
- `items` (id, kind, source, source_id, topic, subtopic, status, version, content_hash, cluster_id, created_at)
- `attempts` (append-only), `sessions`, `user_item_state`, `user_topic_mastery`, `item_stats`
- Indexes: `attempts(user_id, answered_at)`, `user_item_state(user_id, due_at)`, `items(topic, status)`, unique `(user_id, client_id)`.
- RLS policies for each table.
- A backfill that creates one `items` row per existing `questions` row (kind `mcq_bank`, status `live` if approved or has a key, otherwise `draft`), setting `content_hash` from normalized question text.

### Step 2: Answer recording
Write `submit_answer(item_id, chosen, client_id, ms_taken, session_id)`:
1. Return the stored result if `client_id` already exists (idempotent).
2. Look up the correct answer on the server.
3. In one transaction insert the attempt and update `user_item_state` (spaced-repetition ease and `due_at`) and `user_topic_mastery`.
4. Return `{correct, correct_answer, explanation}`.
Write SQL tests (pgTAP or plain `DO` blocks) proving: retry does not double count, two concurrent calls do not lose updates, a user cannot read another user's attempts.

### Step 3: No-repeat selection
Write `next_items(mode, topic, n, session_id)`:
- Exclude items whose `cluster_id` was seen in the last 14 days and anything already shown in this session.
- Rank by the score formula in the design doc, then **sample** from the top slice using a seed from `(user_id, current_date)` so different users differ.
- Allow at most one item per cluster per batch.
- Record the batch as shown in the same transaction, locking with `FOR UPDATE SKIP LOCKED` on the user's state row so two devices cannot receive the same items.
Test: two users with identical history receive different batches; one user calling twice receives disjoint batches; repeat rate over 14 days is 0 in a simulation of 1,000 calls.

### Step 4: Duplicate clustering
Write a function and one-time job that assigns `cluster_id` using normalized text hash first, then a trigram similarity threshold (`pg_trgm`, start at 0.9). Report the number of clusters and items affected. Do **not** delete anything; the admin Duplicates page reviews merges.

### Step 5: Recommendations
Implement the mastery update (Elo or Bayesian, with time decay) and the scoring function. Add an RPC `get_focus(user)` returning the weakest 3 topics with a one-line reason each. Make weights a table `rec_weights` so they can be tuned without a deploy.

### Step 6: Quality loop
Create a scheduled function (nightly) that recomputes `item_stats`, then moves items to `needs_review` when: miss rate is above 95% or below 5% with 50+ answers, discrimination is negative, flag rate is high, or the most-chosen answer differs from the key. Write the result to a review queue the admin site can read.

### Step 7: Clients
- Flutter: replace Firestore quiz-history writes with `submit_answer`; fetch batches with `next_items`; queue answers offline with their `client_id` and replay on reconnect; add a "Focus today" card using `get_focus`.
- Website (`sites/student`): same RPCs; keep localStorage only as a cache.
- Keep existing screens working; change data access in the repository layer only.

### Step 8: Content growth
- Add an admin queue to fill missing answer keys, most-attempted items first.
- Add optional AI-assisted question drafting from article text. Drafts go in as `status = draft`, never `live`, until an admin approves.
- New items get an exposure boost until they have 30 answers.

## Deliverables for every step
1. The SQL or code, complete and runnable.
2. A short explanation of why it is correct and what could go wrong.
3. Tests, with the exact command to run them.
4. A rollback note.

## Definition of done
- A retry never double counts an answer.
- Two users never get the same sequence; one user never sees the same cluster within 14 days.
- Wrong or no-key items are never presented as graded.
- Weak topics measurably receive more practice after 20 answers.
- Both clients work offline and sync without losing or duplicating answers.

## First message to me
Before writing any code, reply with: (1) the questions you still need answered, (2) the files you want to see, and (3) your plan for Step 1 in five lines.
