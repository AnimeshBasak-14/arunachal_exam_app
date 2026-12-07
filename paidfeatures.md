# Dawnlit Premium / Paid Features Roadmap

> [!NOTE]
> **Current Status**: All learning engine features listed below are currently **live and active in production** for testing, data collection, and tuning. In a future release, these will transition into the Dawnlit Pro / Premium paid tier.

---

## 1. Adaptive Learning & Recommendation Engine (Paid Tier)
- **"Focus Today" Personalized Guidance**:
  - Daily weakest 3 topics recommendation generated dynamically via `get_focus(user)`.
  - Bayesian / TrueSkill learner mastery tracking with uncertainty estimation ($\mu, \sigma$).
  - One-line human-readable explanation of why each topic needs practice (e.g., "Accuracy is 35% across 20 questions", "High exam weight with unverified mastery").
- **Smart No-Repeat Practice (`next_items`)**:
  - 14-day zero-repeat guarantee across near-duplicate question clusters.
  - Multi-factor scoring combining learner mastery need, SM-2 spaced repetition due status, exam historical frequency weights, and exploration jitter.
  - Dynamic difficulty calibration matching learner's ability.

## 2. Spaced Repetition Memory System
- **SuperMemo SM-2 Interval Scheduling**:
  - Per-item review schedule (`user_item_state`: `ease`, `interval_days`, `due_at`, `lapses`).
  - Automated review queues prioritizing overdue questions before memory decay.

## 3. Advanced Mock Analytics & IRT Insights
- **Item Response Theory (IRT) Metrics**:
  - Discrimination index and crowd miss rates from `item_stats`.
  - Detailed diagnostic reports comparing learner speed, accuracy, and topic percentile against the cohort.

---

## Free Tier vs. Paid Tier Matrix (Future Monetization)

| Feature | Free Tier | Dawnlit Pro (Paid Tier) |
|---|---|---|
| Fixed Official PYQ / Mock Papers | Unlimited Access | Unlimited Access |
| Static Learn Articles & Cards | Read-only | Spaced Repetition Active Recall |
| Standard Answer Review | Basic Key & Explanation | In-depth AI Breakdown + Linked PYQs |
| Adaptive Practice (`next_items`) | Limited Daily (e.g. 10/day) | Unlimited Fresh Practice |
| "Focus Today" & Topic Recommendations | Locked / Preview Only | Full Daily Personalized Guidance |
| Spaced Repetition Due Queue | Manual | Automated Daily Memory Reps |
| Cross-Device Cloud Sync | Enabled | Enabled |
