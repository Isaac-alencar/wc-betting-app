# ⚽ Bolão da Copa

> A modern World Cup betting pool — built with Rails 8, dark-themed, and ready for production.

![Ruby](https://img.shields.io/badge/Ruby-3.4-CC342D?style=flat-square&logo=ruby&logoColor=white)
![Rails](https://img.shields.io/badge/Rails-8.1.3-D30001?style=flat-square&logo=rubyonrails&logoColor=white)
![Tailwind CSS](https://img.shields.io/badge/Tailwind-v4-06B6D4?style=flat-square&logo=tailwindcss&logoColor=white)
![daisyUI](https://img.shields.io/badge/daisyUI-v5-5A0EF8?style=flat-square&logo=daisyui&logoColor=white)

---

## What is it?

**Bolão da Copa** is a full-featured football betting pool. Participants predict match scores, stake an amount per bet, and earn points based on accuracy. An admin manages championships, records official results, and tracks the prize pot — all from a clean dark-themed interface.

---

## Features

### For Participants
- 🔐 **Passwordless login** — magic link sent by email, no password required
- 🎯 **Score predictions** — pick home/away goals before each match kicks off
- 💰 **Amount per bet** — stake any value per prediction
- 📊 **Live rankings** — overall leaderboard and per-round breakdown with 🥇🥈🥉 medals
- 📋 **Bet history** — full log with results and points earned per match
- 🏠 **Dashboard** — current position, total points, and upcoming fixtures at a glance

### For Admins
- 🏆 **Championship management** — create, edit, and sync competitions
- 🔄 **Auto-sync** — pulls match data from [football-data.org](https://www.football-data.org/) API
- ⏰ **Scheduled sync** — runs daily at 6am and 11pm via Solid Queue
- ⚽ **Result override** — record official scores directly from the admin panel
- 👥 **User management** — add participants, activate/deactivate accounts
- 💵 **Pot overview** — track payment status, confirm deposits, export CSV report

---

## Scoring System

| Result | Points |
|--------|--------|
| 🎯 Exact score (e.g. predicted 2–1, result 2–1) | **5 pts** |
| ✅ Correct outcome (win / draw / loss) | **3 pts** |
| 〰️ One side correct (home or away goals match) | **1 pt** |
| ❌ Completely wrong | **0 pts** |
| 🚫 Cancelled match | — |

**Tiebreakers:** total points → exact score count → most round wins → draw.

---

## Tech Stack

| Layer | Choice |
|-------|--------|
| Framework | Rails 8.1.3 |
| Language | Ruby 3.4 |
| Database | SQLite (Litestream-ready for production) |
| Background jobs | Solid Queue |
| Frontend | Tailwind CSS v4 + daisyUI v5 (CDN, importmap) |
| Auth | Magic links — no Devise, no passwords |
| Match data | football-data.org API v4 |
| Deployment | Kamal 2 |

---

## Getting Started

### Prerequisites

- Ruby 3.4+
- Bundler

### Setup

```bash
git clone <repo-url>
cd wc-betting

bundle install
bin/rails db:setup
```

### Credentials

Get a free API key at [football-data.org](https://www.football-data.org/client/register), then:

```bash
bin/rails credentials:edit
```

```yaml
football_data_api_key: YOUR_KEY_HERE
```

### Run

```bash
bin/dev
```

Open `http://localhost:3000`.

---

## Development Login

In development the magic link step is skipped — submitting the login form logs you straight in. No email server needed.

Create an admin account:

```bash
bin/rails runner "
  User.create!(name: 'Admin', email: 'admin@example.com', admin: true, active: true)
"
```

---

## Loading Match Data

Create a championship and import all group-stage fixtures from the API:

```bash
bin/rails runner "
  champ = Championship.find_or_create_by!(api_id: 'WC') do |c|
    c.name   = 'Copa do Mundo 2026'
    c.season = '2026'
    c.status = 'in_progress'
  end
  champ.sync!
  puts \"#{champ.rounds.count} rounds, #{champ.matches.count} matches imported\"
"
```

Or trigger it from **Admin → Campeonatos → Sincronizar**.

---

## Project Structure

```
app/
├── controllers/
│   ├── admin/                  # Championships, matches, users, pot, payments
│   ├── bets_controller.rb      # Bet placement and history
│   ├── home_controller.rb      # Dashboard
│   ├── rankings_controller.rb  # Leaderboard (overall + per round)
│   └── sessions_controller.rb  # Magic link auth
├── models/
│   ├── championship/
│   │   └── syncer.rb           # football-data.org HTTP client
│   ├── bet.rb                  # 5/3/1/0 scoring logic
│   ├── match.rb                # result recording, status scopes
│   └── payment.rb              # pot tracking per user
└── jobs/
    ├── match_sync_job.rb       # Enqueues championship.sync!
    └── score_calculation_job.rb # Recalculates all bets after a result
```

---

## Tests

```bash
bin/rails test
```

59 tests — unit, controller, and integration smoke tests covering the full user and admin flows.

---

## Deployment

Configured for [Kamal 2](https://kamal-deploy.org/). Update `config/deploy.yml` with your server, then:

```bash
kamal setup
kamal deploy
```

---

## License

MIT
