# World Cup Betting Pool — Design Spec

**Date:** 2026-05-20
**Stack:** Rails 8.1.3 · SQLite · Tailwind CSS · Hotwire · Solid Queue · Kamal
**Language convention:** Code and routes in English; all UI text in pt-BR.

---

## 1. Overview

A private "Bolão Brasileiro" web app for friends and family to predict World Cup match scores, accumulate points, and track a real-money pot managed manually by a single admin.

**Core loop:**
1. Admin syncs the championship from football-data.org
2. Participants self-register via magic link and place per-match bets (score + wager amount)
3. Bets lock at kickoff; results flow in via scheduled API sync
4. Points are calculated automatically after each sync; ranking and pot report reflect the latest calculation on next page load

---

## 2. Data Model

| Table | Key columns |
|---|---|
| `users` | `id, name, email, admin:bool, active:bool, created_at` |
| `magic_links` | `id, user_id, token, expires_at, used_at` |
| `championships` | `id, name, season, status, api_id` |
| `rounds` | `id, championship_id, number, starts_at, ends_at` |
| `matches` | `id, round_id, home_team, away_team, starts_at, home_goals, away_goals, status, api_id` |
| `bets` | `id, user_id, match_id, home_goals, away_goals, points, amount, created_at` |
| `payments` | `id, user_id, championship_id, paid:bool, confirmed_at` |

**Integrity rules:**
- `bets` has a unique index on `(user_id, match_id)` — no duplicate bets.
- `bets.points` is calculated and persisted (not derived at query time) for auditability.
- `championships.api_id` and `matches.api_id` store football-data.org identifiers for idempotent upserts.
- `payments.amount_owed` is not stored — always calculated as `SUM(bets.amount)` for that user + championship.

**Match statuses:** `scheduled · finished · cancelled · postponed`
**Championship statuses:** `not_started · in_progress · finished`

---

## 3. Authentication (Magic Link)

No Devise. Plain Rails with `has_secure_token` on `MagicLink`.

**Self-registration + login flow (single `/login` form):**
1. User submits name + email. Name field is always shown; ignored for existing accounts.
2. If email is new → `User` is created with the submitted name; if it exists → existing record is used (name unchanged).
3. A `MagicLink` is created: random token, expires in 15 minutes.
4. Email sent with `/auth/verify?token=abc123`.
5. Clicking the link sets `session[:user_id]` and marks `magic_link.used_at = now`.
6. Expired or already-used tokens redirect to `/login` with a pt-BR error.

**Admin creation:** Admin can create users at `/admin/users/new` (name + email). Useful for pre-registering participants and marking their payment before they log in.

**Security:**
- Tokens are single-use and expire in 15 minutes.
- `ApplicationController` has a `require_login` before_action.
- Admin actions additionally check `current_user.admin?`.
- Inactive users (`active: false`) do not receive magic link emails. The login form always responds with a neutral message ("Se esse email estiver cadastrado, você receberá um link em breve") to avoid user enumeration.

---

## 4. API Integration & Sync

**Provider:** football-data.org (free tier — 10 req/min, covers FIFA World Cup).

**Sync schedule (Solid Queue recurring jobs):**
- `06:00` daily — fetches upcoming match schedule and any overnight results.
- `23:00` daily — fetches all results from matches played that day.

**On sync completion:**
- Matches are upserted by `api_id` — idempotent, safe to re-run.
- Any match whose status changed to `finished` with goals present enqueues a `ScoreCalculationJob`.

**Manual sync:**
- Admin can trigger an immediate sync from `/admin/championships` (button per championship).
- Last sync timestamp and status displayed in the admin panel.

**Sync failures:**
- Solid Queue retries 3 times with exponential backoff.
- After 3 failures, admin sees a warning banner in `/admin` showing the last error and timestamp.

---

## 5. Scoring

Per `GAME-RULES.yml`:

| Outcome | Points | Condition |
|---|---|---|
| Exact score | 5 | Predicted both goals correctly |
| Correct result | 3 | Correct winner/draw, wrong score |
| Partial | 1 | One team's goals correct |
| Wrong | 0 | Everything wrong |

- Points are not cumulative (exact score does not stack with result points).
- Missing bet = 0 points.
- `ScoreCalculationJob` writes `bets.points` for all bets on a finished match.
- Recalculation is safe to re-run (idempotent overwrite).

---

## 6. Ranking

**Sort order:** `points DESC → exact_score_count DESC → first_bet_created_at ASC`

**Displayed columns:**
- Name, total points, exact scores count, win rate (`points_earned / (5 × bets_placed)` — matches with no bet are excluded from the denominator)

**Views:**
- `/ranking` — overall ranking across all rounds.
- `/ranking?round=N` — per-round ranking tab, same logic scoped to that round.

---

## 7. Participant Features

| Route | Feature |
|---|---|
| `/login` | Self-register or request magic link |
| `/` | Dashboard: upcoming matches summary, current ranking position, payment status banner ("Pagamento confirmado ✓" or "Aguardando confirmação") |
| `/bets` | Place/edit bets per match, grouped by round. Score + wager amount inputs. Locks at `match.starts_at`. |
| `/ranking` | Overall and per-round leaderboard |
| `/bets/history` | Past bets with real result, points earned, and breakdown label |

---

## 8. Admin Features

All routes under `/admin`, behind `current_user.admin?`.

| Route | Feature |
|---|---|
| `/admin/championships` | Create championship, trigger sync, view sync status |
| `/admin/matches` | List by round with status badges; manually override a result (also triggers ScoreCalculationJob) |
| `/admin/users` | List participants (points, bets, payment status); create user; toggle `active` |
| `/admin/pot` | Total pot amount; per-user table (name, total wagered, paid/unpaid, confirm payment button); printable/CSV report |

---

## 9. Edge Cases

| Scenario | Behavior |
|---|---|
| Cancelled match | `bets.points` set to `nil`; excluded from ranking; UI shows "Partida cancelada" |
| Postponed match | Bet lock shifts to new `starts_at`; existing bets remain editable; UI shows updated date |
| Duplicate bet | Unique index at DB level; controller silently updates existing bet instead of erroring |
| Bet submitted after kickoff | Server-side `starts_at` check rejects the bet with a pt-BR error message |
| Inactive user login attempt | No email sent; neutral response shown |
| API result override by admin | Manual result entry triggers `ScoreCalculationJob` same as automatic sync |

---

## 10. Deployment

- **Kamal** — already configured in the repo.
- **SQLite** with Litestream backup recommended (no managed DB needed).
- **Solid Queue** handles both recurring jobs and background jobs in-process.
- **Action Mailer** — configure SMTP (e.g. Postmark or Resend) for magic link emails.
