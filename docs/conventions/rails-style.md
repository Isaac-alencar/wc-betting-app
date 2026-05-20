# Rails Code Style — 37signals "Vanilla Rails Is Plenty"

Source: https://dev.37signals.com/vanilla-rails-is-plenty/

This document is the code style bible for this project. All contributors must follow these principles.

---

## Core Philosophy

Vanilla Rails with rich domain models. No extra architectural layers (no service objects, no interactors, no form objects) unless the problem genuinely demands it.

---

## Models

- **Rich domain models over anemic ones.** Business logic lives on models, not in service classes. Models expose natural public APIs (`bet.calculate_points!`, `championship.sync!`).
- **Concerns for organizing complexity.** When a model grows large, split responsibility into concerns: `Match::Scorable`, `Bet::Pointable`. Each concern has one clear purpose.
- **Delegation to named domain objects.** For complex, self-contained operations, create a dedicated class named after what it does — not "service": `Championship::Syncer`, `Bet::PointsCalculator`. Present these as domain models, not procedural scripts.
- **No anemic models.** Don't push business rules into other classes just to keep models thin. A model that does real domain work is correct, not a smell.

---

## Controllers

- **Thin controllers.** Controllers only dispatch: look up a record, call a domain method, redirect or render.
- **No business logic in controllers.** If a controller action has more than ~7 lines of logic, that logic belongs on a model.
- **Domain API calls.** Prefer `@match.record_result!(params)` over raw `@match.update(home_goals: ..., away_goals: ...)` in controllers.

---

## Views

- **Views only render.** No conditionals that encode business rules. Extract to helpers or presenter methods on the model if needed.
- **Hotwire over custom JS.** Use Turbo Frames, Turbo Streams, and Stimulus. Avoid writing bespoke JavaScript for things Hotwire handles natively.

---

## Architecture Anti-Patterns to Avoid

| Anti-pattern | Why |
|---|---|
| `BetService.call(params)` | Anemic model smell — put it on `Bet` |
| `PlaceBetInteractor` | Needless indirection |
| Delegating everything to a service that delegates to the model | Two hops of boilerplate |
| Large catch-all "lib" files | Use models, concerns, and named domain objects instead |

---

## Testing

- Minitest (Rails default).
- Test model methods, validations, and scopes in unit tests.
- Test controller flows in integration tests (`ActionDispatch::IntegrationTest`).
- Test jobs in isolation.
- No mocking the database — test against SQLite in test mode.

---

## Language Convention

- Code, routes, column names, method names: **English**
- All UI text, flash messages, labels, error messages: **pt-BR** (via `config/locales/pt-BR.yml`)
