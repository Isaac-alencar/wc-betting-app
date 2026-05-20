# World Cup Betting Pool Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build a full-featured Bolão Brasileiro betting pool web app for the 2026 World Cup — magic-link auth, per-match score predictions with wager amounts, automatic scoring via scheduled API sync, leaderboard, and an admin panel with pot/payment tracking.

**Architecture:** Rails 8.1.3 monolith. Business logic on models and domain objects following 37signals style (`docs/conventions/rails-style.md`) — no service objects. Hotwire (Turbo Frames + Turbo Streams + Stimulus) for all dynamic UI. Solid Queue handles background jobs and recurring syncs. All UI text in pt-BR via `config/locales/pt-BR.yml`; all code and routes in English.

**Tech Stack:** Rails 8.1.3, SQLite, Tailwind CSS, Hotwire (turbo-rails + stimulus-rails), Solid Queue, Minitest, Kamal, football-data.org API

---

## File Map

```
app/
  controllers/
    application_controller.rb          # current_user, require_login
    home_controller.rb                 # / dashboard
    sessions_controller.rb             # GET/POST /login, DELETE /logout
    auth_controller.rb                 # GET /auth/verify
    bets_controller.rb                 # /bets index, create, update, history
    rankings_controller.rb             # /ranking
    admin/
      base_controller.rb              # admin? guard
      championships_controller.rb     # CRUD + POST sync
      matches_controller.rb           # index + result override (edit/update)
      users_controller.rb             # index, new, create, update (toggle active)
      pot_controller.rb               # show + CSV report
      payments_controller.rb          # update (confirm payment)
  models/
    application_record.rb
    user.rb
    magic_link.rb
    championship.rb
    round.rb
    match.rb
    bet.rb
    payment.rb
    championship/syncer.rb            # API sync domain class
  jobs/
    match_sync_job.rb                 # enqueues sync for each championship
    score_calculation_job.rb          # calculates points for one match's bets
  mailers/
    user_mailer.rb
  views/
    layouts/application.html.erb
    home/index.html.erb
    sessions/new.html.erb
    bets/
      index.html.erb
      _round.html.erb
      _match_bet.html.erb             # Turbo Frame per match
      history.html.erb
    rankings/index.html.erb
    admin/
      championships/index.html.erb
      championships/new.html.erb
      championships/edit.html.erb
      matches/index.html.erb
      matches/edit.html.erb
      users/index.html.erb
      users/new.html.erb
      pot/show.html.erb
    user_mailer/magic_link.html.erb
    user_mailer/magic_link.text.erb
config/
  routes.rb
  application.rb                      # locale, timezone
  recurring.yml                       # Solid Queue schedules
  locales/pt-BR.yml
test/
  models/
    user_test.rb
    magic_link_test.rb
    championship_test.rb
    match_test.rb
    bet_test.rb
  controllers/
    sessions_controller_test.rb
    auth_controller_test.rb
    bets_controller_test.rb
    rankings_controller_test.rb
    admin/championships_controller_test.rb
    admin/matches_controller_test.rb
    admin/users_controller_test.rb
    admin/pot_controller_test.rb
  jobs/
    score_calculation_job_test.rb
  mailers/
    user_mailer_test.rb
  fixtures/
    users.yml
    magic_links.yml
    championships.yml
    rounds.yml
    matches.yml
    bets.yml
    payments.yml
db/migrate/
  *_create_users.rb
  *_create_magic_links.rb
  *_create_championships.rb
  *_create_rounds.rb
  *_create_matches.rb
  *_create_bets.rb
  *_create_payments.rb
```

---

### Task 1: Rails Configuration

**Files:**
- Modify: `config/application.rb`
- Create: `config/locales/pt-BR.yml`
- Modify: `config/routes.rb`

- [ ] **Step 1: Set locale and timezone in `config/application.rb`**

  Add inside the `Application` class:

  ```ruby
  config.i18n.default_locale = :'pt-BR'
  config.i18n.available_locales = [:'pt-BR']
  config.time_zone = 'America/Sao_Paulo'
  ```

- [ ] **Step 2: Create `config/locales/pt-BR.yml`**

  ```yaml
  pt-BR:
    activerecord:
      errors:
        messages:
          blank: "não pode ficar em branco"
          taken: "já está em uso"
          invalid: "é inválido"
          not_a_number: "não é um número"
          greater_than_or_equal_to: "deve ser maior ou igual a %{count}"
          not_an_integer: "deve ser um número inteiro"
          match_started: "a partida já começou"
    errors:
      messages:
        blank: "não pode ficar em branco"
    sessions:
      new:
        title: "Entrar no Bolão"
        name_label: "Seu nome"
        email_label: "Email"
        submit: "Enviar link de acesso"
        sent: "Se esse email estiver cadastrado, você receberá um link em breve."
      destroyed: "Você saiu com sucesso."
    auth:
      invalid_token: "Link inválido ou expirado. Solicite um novo."
      inactive_account: "Conta inativa. Entre em contato com o administrador."
    bets:
      index:
        title: "Meus Palpites"
        no_upcoming: "Nenhuma partida disponível para palpite."
        locked: "Partida iniciada"
      saved: "Palpite salvo com sucesso!"
      error: "Não foi possível salvar o palpite."
      history:
        title: "Histórico de Palpites"
        no_history: "Você ainda não fez nenhum palpite."
    rankings:
      index:
        title: "Classificação"
        overall: "Geral"
        by_round: "Por Rodada"
        position: "Pos."
        name: "Nome"
        points: "Pts"
        exact: "Exatos"
        win_rate: "Aproveitamento"
    home:
      index:
        welcome: "Bem-vindo ao Bolão da Copa!"
        payment_confirmed: "Pagamento confirmado ✓"
        payment_pending: "Aguardando confirmação de pagamento"
        your_position: "Sua posição"
        your_points: "Seus pontos"
    admin:
      championships:
        index:
          title: "Campeonatos"
          new: "Novo Campeonato"
          sync: "Sincronizar"
          last_sync: "Última sincronização"
          never_synced: "Nunca sincronizado"
          sync_error: "Erro na última sincronização"
        created: "Campeonato criado com sucesso."
        updated: "Campeonato atualizado com sucesso."
        synced: "Sincronização iniciada."
        sync_failed: "Erro ao sincronizar. Tente novamente."
      matches:
        index:
          title: "Partidas"
          result_override: "Corrigir Resultado"
        updated: "Resultado atualizado."
      users:
        index:
          title: "Participantes"
          new: "Novo Participante"
          active: "Ativo"
          inactive: "Inativo"
        created: "Participante criado. Link de acesso enviado por email."
        activated: "Usuário ativado."
        deactivated: "Usuário desativado."
      pot:
        show:
          title: "Bolsa e Pagamentos"
          total_pot: "Total na bolsa"
          export_csv: "Exportar CSV"
          name: "Nome"
          total_wagered: "Total apostado"
          status: "Status"
          paid: "Pago"
          unpaid: "Pendente"
          confirm: "Confirmar pagamento"
      payments:
        confirmed: "Pagamento confirmado."
    match:
      status:
        scheduled: "Agendada"
        finished: "Encerrada"
        cancelled: "Cancelada"
        postponed: "Adiada"
    bet:
      points:
        exact: "Placar exato"
        result: "Resultado"
        partial: "Parcial"
        wrong: "Erro"
        cancelled: "Cancelada"
        pending: "Aguardando"
  ```

- [ ] **Step 3: Set up routes in `config/routes.rb`**

  ```ruby
  Rails.application.routes.draw do
    root "home#index"

    get  "login",  to: "sessions#new",     as: :login
    post "login",  to: "sessions#create"
    delete "logout", to: "sessions#destroy", as: :logout
    get  "auth/verify", to: "auth#verify",  as: :auth_verify

    resources :bets, only: [:index, :create, :update] do
      collection { get :history }
    end

    resources :rankings, only: [:index]

    namespace :admin do
      resources :championships do
        member { post :sync }
      end
      resources :matches, only: [:index, :edit, :update]
      resources :users, only: [:index, :new, :create, :update]
      resource  :pot, only: [:show] do
        collection { get :report }
      end
      resources :payments, only: [:update]
    end

    get "up" => "rails/health#show", as: :rails_health_check
  end
  ```

- [ ] **Step 4: Commit**

  ```bash
  git add config/application.rb config/locales/pt-BR.yml config/routes.rb
  git commit -m "Configure locale (pt-BR), timezone, and routes"
  ```

---

### Task 2: Database Migrations

**Files:**
- Create: `db/migrate/*_create_users.rb` through `*_create_payments.rb`

- [ ] **Step 1: Generate all migrations**

  ```bash
  bin/rails generate migration CreateUsers name:string email:string admin:boolean active:boolean
  bin/rails generate migration CreateMagicLinks user:references token:string expires_at:datetime used_at:datetime
  bin/rails generate migration CreateChampionships name:string season:string status:string api_id:string last_synced_at:datetime sync_error:text
  bin/rails generate migration CreateRounds championship:references number:integer starts_at:datetime ends_at:datetime
  bin/rails generate migration CreateMatches round:references home_team:string away_team:string starts_at:datetime home_goals:integer away_goals:integer status:string api_id:string
  bin/rails generate migration CreateBets user:references match:references home_goals:integer away_goals:integer amount:decimal points:integer
  bin/rails generate migration CreatePayments user:references championship:references paid:boolean confirmed_at:datetime
  ```

- [ ] **Step 2: Edit each migration for constraints, defaults, and indexes**

  Open the `*_create_users.rb` migration and replace its `change` method:

  ```ruby
  def change
    create_table :users do |t|
      t.string  :name,   null: false
      t.string  :email,  null: false
      t.boolean :admin,  null: false, default: false
      t.boolean :active, null: false, default: true
      t.timestamps
    end
    add_index :users, :email, unique: true
  end
  ```

  Open `*_create_magic_links.rb`:

  ```ruby
  def change
    create_table :magic_links do |t|
      t.references :user, null: false, foreign_key: true
      t.string   :token,      null: false
      t.datetime :expires_at, null: false
      t.datetime :used_at
      t.timestamps
    end
    add_index :magic_links, :token, unique: true
  end
  ```

  Open `*_create_championships.rb`:

  ```ruby
  def change
    create_table :championships do |t|
      t.string   :name,          null: false
      t.string   :season,        null: false
      t.string   :status,        null: false, default: "not_started"
      t.string   :api_id
      t.datetime :last_synced_at
      t.text     :sync_error
      t.timestamps
    end
    add_index :championships, :api_id, unique: true, where: "api_id IS NOT NULL"
  end
  ```

  Open `*_create_rounds.rb`:

  ```ruby
  def change
    create_table :rounds do |t|
      t.references :championship, null: false, foreign_key: true
      t.integer  :number,     null: false
      t.datetime :starts_at
      t.datetime :ends_at
      t.timestamps
    end
    add_index :rounds, [:championship_id, :number], unique: true
  end
  ```

  Open `*_create_matches.rb`:

  ```ruby
  def change
    create_table :matches do |t|
      t.references :round, null: false, foreign_key: true
      t.string   :home_team,  null: false
      t.string   :away_team,  null: false
      t.datetime :starts_at,  null: false
      t.integer  :home_goals
      t.integer  :away_goals
      t.string   :status,     null: false, default: "scheduled"
      t.string   :api_id
      t.timestamps
    end
    add_index :matches, :api_id, unique: true, where: "api_id IS NOT NULL"
  end
  ```

  Open `*_create_bets.rb`:

  ```ruby
  def change
    create_table :bets do |t|
      t.references :user,  null: false, foreign_key: true
      t.references :match, null: false, foreign_key: true
      t.integer :home_goals, null: false
      t.integer :away_goals, null: false
      t.decimal :amount, precision: 10, scale: 2, null: false
      t.integer :points
      t.timestamps
    end
    add_index :bets, [:user_id, :match_id], unique: true
  end
  ```

  Open `*_create_payments.rb`:

  ```ruby
  def change
    create_table :payments do |t|
      t.references :user,         null: false, foreign_key: true
      t.references :championship, null: false, foreign_key: true
      t.boolean  :paid,         null: false, default: false
      t.datetime :confirmed_at
      t.timestamps
    end
    add_index :payments, [:user_id, :championship_id], unique: true
  end
  ```

- [ ] **Step 3: Run migrations**

  ```bash
  bin/rails db:migrate
  ```

  Expected: all migrations run without error; `db/schema.rb` created.

- [ ] **Step 4: Commit**

  ```bash
  git add db/migrate db/schema.rb
  git commit -m "Add all database migrations"
  ```

---

### Task 3: Fixtures

**Files:**
- Create: `test/fixtures/users.yml`, `magic_links.yml`, `championships.yml`, `rounds.yml`, `matches.yml`, `bets.yml`, `payments.yml`

- [ ] **Step 1: Write `test/fixtures/users.yml`**

  ```yaml
  admin:
    name: Admin
    email: admin@example.com
    admin: true
    active: true

  joao:
    name: João Silva
    email: joao@example.com
    admin: false
    active: true

  inactive:
    name: Inativo User
    email: inactive@example.com
    admin: false
    active: false
  ```

- [ ] **Step 2: Write `test/fixtures/championships.yml`**

  ```yaml
  world_cup_2026:
    name: Copa do Mundo
    season: "2026"
    status: in_progress
    api_id: "WC"
  ```

- [ ] **Step 3: Write `test/fixtures/rounds.yml`**

  ```yaml
  group_stage_1:
    championship: world_cup_2026
    number: 1
    starts_at: "2026-06-11 12:00:00"
    ends_at: "2026-06-16 23:00:00"
  ```

- [ ] **Step 4: Write `test/fixtures/matches.yml`**

  ```yaml
  brazil_vs_argentina:
    round: group_stage_1
    home_team: Brasil
    away_team: Argentina
    starts_at: "2026-06-15 18:00:00"
    home_goals: 2
    away_goals: 1
    status: finished
    api_id: "fixture-001"

  upcoming_match:
    round: group_stage_1
    home_team: França
    away_team: Espanha
    starts_at: "2026-12-31 18:00:00"
    status: scheduled
    api_id: "fixture-002"

  cancelled_match:
    round: group_stage_1
    home_team: Portugal
    away_team: Alemanha
    starts_at: "2026-06-14 15:00:00"
    status: cancelled
    api_id: "fixture-003"
  ```

- [ ] **Step 5: Write `test/fixtures/bets.yml`**

  ```yaml
  joao_exact:
    user: joao
    match: brazil_vs_argentina
    home_goals: 2
    away_goals: 1
    amount: "10.00"
    points: 5

  joao_upcoming:
    user: joao
    match: upcoming_match
    home_goals: 1
    away_goals: 0
    amount: "5.00"
  ```

- [ ] **Step 6: Write `test/fixtures/payments.yml`**

  ```yaml
  joao_payment:
    user: joao
    championship: world_cup_2026
    paid: false
  ```

- [ ] **Step 7: Write `test/fixtures/magic_links.yml`**

  ```yaml
  valid_link:
    user: joao
    token: "validtoken123456789012"
    expires_at: "2099-01-01 00:00:00"

  expired_link:
    user: joao
    token: "expiredtoken12345678901"
    expires_at: "2020-01-01 00:00:00"

  used_link:
    user: joao
    token: "usedtoken123456789012345"
    expires_at: "2099-01-01 00:00:00"
    used_at: "2026-05-01 10:00:00"
  ```

- [ ] **Step 8: Commit**

  ```bash
  git add test/fixtures/
  git commit -m "Add test fixtures"
  ```

---

### Task 4: User and MagicLink Models

**Files:**
- Modify: `app/models/user.rb`
- Create: `app/models/magic_link.rb`
- Create: `test/models/user_test.rb`
- Create: `test/models/magic_link_test.rb`

- [ ] **Step 1: Write failing tests for `User`**

  Create `test/models/user_test.rb`:

  ```ruby
  require "test_helper"

  class UserTest < ActiveSupport::TestCase
    test "valid with name and email" do
      user = User.new(name: "Ana", email: "ana@example.com")
      assert user.valid?
    end

    test "invalid without name" do
      user = User.new(email: "ana@example.com")
      assert_not user.valid?
      assert_includes user.errors[:name], "não pode ficar em branco"
    end

    test "invalid without email" do
      user = User.new(name: "Ana")
      assert_not user.valid?
    end

    test "invalid with duplicate email" do
      User.create!(name: "Ana", email: "ana@example.com")
      user = User.new(name: "Ana 2", email: "ANA@EXAMPLE.COM")
      assert_not user.valid?
    end

    test "normalizes email to lowercase" do
      user = User.create!(name: "Ana", email: "ANA@EXAMPLE.COM")
      assert_equal "ana@example.com", user.email
    end

    test "active scope excludes inactive users" do
      assert_includes User.active, users(:joao)
      assert_not_includes User.active, users(:inactive)
    end
  end
  ```

- [ ] **Step 2: Run user test — verify it fails**

  ```bash
  bin/rails test test/models/user_test.rb
  ```

  Expected: FAIL (model is empty).

- [ ] **Step 3: Implement `app/models/user.rb`**

  ```ruby
  class User < ApplicationRecord
    has_many :magic_links, dependent: :destroy
    has_many :bets, dependent: :destroy
    has_many :payments, dependent: :destroy

    validates :name,  presence: true
    validates :email, presence: true,
                      uniqueness: { case_sensitive: false },
                      format: { with: URI::MailTo::EMAIL_REGEXP }

    normalizes :email, with: -> { _1.strip.downcase }

    scope :active, -> { where(active: true) }

    def request_magic_link!
      magic_links.create!(expires_at: 15.minutes.from_now)
    end
  end
  ```

- [ ] **Step 4: Run user test — verify it passes**

  ```bash
  bin/rails test test/models/user_test.rb
  ```

  Expected: all pass.

- [ ] **Step 5: Write failing tests for `MagicLink`**

  Create `test/models/magic_link_test.rb`:

  ```ruby
  require "test_helper"

  class MagicLinkTest < ActiveSupport::TestCase
    test "valid link passes valid_for_auth?" do
      link = magic_links(:valid_link)
      assert link.valid_for_auth?
    end

    test "expired link fails valid_for_auth?" do
      link = magic_links(:expired_link)
      assert_not link.valid_for_auth?
    end

    test "used link fails valid_for_auth?" do
      link = magic_links(:used_link)
      assert_not link.valid_for_auth?
    end

    test "consume! sets used_at" do
      link = magic_links(:valid_link)
      assert_nil link.used_at
      link.consume!
      assert_not_nil link.reload.used_at
    end
  end
  ```

- [ ] **Step 6: Run magic link test — verify it fails**

  ```bash
  bin/rails test test/models/magic_link_test.rb
  ```

  Expected: FAIL.

- [ ] **Step 7: Implement `app/models/magic_link.rb`**

  ```ruby
  class MagicLink < ApplicationRecord
    belongs_to :user

    has_secure_token :token

    validates :expires_at, presence: true

    scope :valid, -> { where(used_at: nil).where("expires_at > ?", Time.current) }

    def valid_for_auth?
      used_at.nil? && expires_at > Time.current
    end

    def consume!
      update!(used_at: Time.current)
    end
  end
  ```

- [ ] **Step 8: Run magic link test — verify it passes**

  ```bash
  bin/rails test test/models/magic_link_test.rb
  ```

  Expected: all pass.

- [ ] **Step 9: Commit**

  ```bash
  git add app/models/user.rb app/models/magic_link.rb \
          test/models/user_test.rb test/models/magic_link_test.rb
  git commit -m "Add User and MagicLink models with tests"
  ```

---

### Task 5: Championship, Round, and Match Models

**Files:**
- Create: `app/models/championship.rb`, `app/models/round.rb`, `app/models/match.rb`
- Create: `test/models/championship_test.rb`, `test/models/match_test.rb`

- [ ] **Step 1: Write failing tests for `Match`**

  Create `test/models/match_test.rb`:

  ```ruby
  require "test_helper"

  class MatchTest < ActiveSupport::TestCase
    test "started? is true when starts_at is in the past" do
      match = matches(:brazil_vs_argentina)
      assert match.started?
    end

    test "started? is false for upcoming match" do
      match = matches(:upcoming_match)
      assert_not match.started?
    end

    test "finished? is true for finished status" do
      assert matches(:brazil_vs_argentina).finished?
    end

    test "cancelled? is true for cancelled status" do
      assert matches(:cancelled_match).cancelled?
    end

    test "result returns :home when home team wins" do
      match = matches(:brazil_vs_argentina)
      assert_equal :home, match.result
    end
  end
  ```

- [ ] **Step 2: Run test — verify it fails**

  ```bash
  bin/rails test test/models/match_test.rb
  ```

  Expected: FAIL.

- [ ] **Step 3: Implement `app/models/championship.rb`**

  ```ruby
  class Championship < ApplicationRecord
    has_many :rounds, dependent: :destroy
    has_many :matches, through: :rounds
    has_many :payments, dependent: :destroy

    validates :name,   presence: true
    validates :season, presence: true

    STATUSES = %w[not_started in_progress finished].freeze
    validates :status, inclusion: { in: STATUSES }

    def sync!
      Championship::Syncer.new(self).call
    end
  end
  ```

- [ ] **Step 4: Implement `app/models/round.rb`**

  ```ruby
  class Round < ApplicationRecord
    belongs_to :championship
    has_many :matches, dependent: :destroy

    validates :number, presence: true,
                       numericality: { only_integer: true, greater_than: 0 },
                       uniqueness: { scope: :championship_id }
  end
  ```

- [ ] **Step 5: Implement `app/models/match.rb`**

  ```ruby
  class Match < ApplicationRecord
    belongs_to :round
    has_one :championship, through: :round
    has_many :bets, dependent: :destroy

    validates :home_team, :away_team, :starts_at, presence: true

    STATUSES = %w[scheduled finished cancelled postponed].freeze
    validates :status, inclusion: { in: STATUSES }

    scope :upcoming, -> { where(status: "scheduled").where("starts_at > ?", Time.current).order(:starts_at) }
    scope :finished,  -> { where(status: "finished") }

    def started?
      starts_at <= Time.current
    end

    def finished?
      status == "finished"
    end

    def cancelled?
      status == "cancelled"
    end

    def postponed?
      status == "postponed"
    end

    def result
      return nil unless home_goals && away_goals
      if home_goals > away_goals then :home
      elsif away_goals > home_goals then :away
      else :draw
      end
    end

    def record_result!(home:, away:)
      update!(home_goals: home, away_goals: away, status: "finished")
      ScoreCalculationJob.perform_later(id)
    end
  end
  ```

- [ ] **Step 6: Run match test — verify it passes**

  ```bash
  bin/rails test test/models/match_test.rb
  ```

  Expected: all pass.

- [ ] **Step 7: Commit**

  ```bash
  git add app/models/championship.rb app/models/round.rb app/models/match.rb \
          test/models/match_test.rb
  git commit -m "Add Championship, Round, Match models with tests"
  ```

---

### Task 6: Bet Model and Score Calculation

**Files:**
- Create: `app/models/bet.rb`
- Create: `test/models/bet_test.rb`

- [ ] **Step 1: Write failing tests for `Bet`**

  Create `test/models/bet_test.rb`:

  ```ruby
  require "test_helper"

  class BetTest < ActiveSupport::TestCase
    test "exact score gives 5 points" do
      bet = bets(:joao_exact)
      # match: brasil 2x1 argentina, bet: 2x1
      bet.calculate_points!
      assert_equal 5, bet.reload.points
    end

    test "correct result gives 3 points" do
      bet = Bet.new(
        user: users(:joao),
        match: matches(:brazil_vs_argentina),
        home_goals: 3,
        away_goals: 0,
        amount: 10
      )
      bet.save!(validate: false)
      bet.calculate_points!
      assert_equal 3, bet.reload.points
    end

    test "partial correct gives 1 point" do
      bet = Bet.new(
        user: users(:joao),
        match: matches(:brazil_vs_argentina),
        home_goals: 2,
        away_goals: 2,
        amount: 10
      )
      bet.save!(validate: false)
      bet.calculate_points!
      assert_equal 1, bet.reload.points
    end

    test "wrong gives 0 points" do
      bet = Bet.new(
        user: users(:joao),
        match: matches(:brazil_vs_argentina),
        home_goals: 0,
        away_goals: 3,
        amount: 10
      )
      bet.save!(validate: false)
      bet.calculate_points!
      assert_equal 0, bet.reload.points
    end

    test "cancelled match sets points to nil" do
      bet = Bet.new(
        user: users(:joao),
        match: matches(:cancelled_match),
        home_goals: 1,
        away_goals: 0,
        amount: 10
      )
      bet.save!(validate: false)
      bet.calculate_points!
      assert_nil bet.reload.points
    end

    test "cannot place bet after match starts" do
      match = matches(:brazil_vs_argentina)
      bet = Bet.new(user: users(:joao), match: match, home_goals: 1, away_goals: 0, amount: 5)
      assert_not bet.valid?
    end

    test "cannot duplicate bet on same match" do
      existing = bets(:joao_exact)
      duplicate = Bet.new(user: existing.user, match: existing.match, home_goals: 0, away_goals: 0, amount: 5)
      assert_not duplicate.valid?
    end

    test "amount must be positive" do
      match = matches(:upcoming_match)
      bet = Bet.new(user: users(:admin), match: match, home_goals: 1, away_goals: 0, amount: 0)
      assert_not bet.valid?
    end

    test "goals must be non-negative integers" do
      match = matches(:upcoming_match)
      bet = Bet.new(user: users(:admin), match: match, home_goals: -1, away_goals: 0, amount: 5)
      assert_not bet.valid?
    end
  end
  ```

- [ ] **Step 2: Run test — verify it fails**

  ```bash
  bin/rails test test/models/bet_test.rb
  ```

  Expected: FAIL.

- [ ] **Step 3: Implement `app/models/bet.rb`**

  ```ruby
  class Bet < ApplicationRecord
    belongs_to :user
    belongs_to :match

    validates :home_goals, :away_goals, presence: true,
      numericality: { only_integer: true, greater_than_or_equal_to: 0 }
    validates :amount, presence: true,
      numericality: { greater_than: 0 }
    validates :user_id, uniqueness: { scope: :match_id }

    validate :match_not_started

    def calculate_points!
      if match.cancelled?
        update!(points: nil)
      elsif match.home_goals.nil? || match.away_goals.nil?
        # result not yet available
      else
        update!(points: computed_points)
      end
    end

    def points_label
      case points
      when 5    then :exact
      when 3    then :result
      when 1    then :partial
      when 0    then :wrong
      when nil  then match.cancelled? ? :cancelled : :pending
      end
    end

    private

    def computed_points
      if exact_score?   then 5
      elsif correct_result? then 3
      elsif partial_correct? then 1
      else 0
      end
    end

    def exact_score?
      home_goals == match.home_goals && away_goals == match.away_goals
    end

    def correct_result?
      predicted_result == match.result
    end

    def partial_correct?
      home_goals == match.home_goals || away_goals == match.away_goals
    end

    def predicted_result
      if home_goals > away_goals then :home
      elsif away_goals > home_goals then :away
      else :draw
      end
    end

    def match_not_started
      errors.add(:base, :match_started) if match&.started?
    end
  end
  ```

- [ ] **Step 4: Run bet test — verify it passes**

  ```bash
  bin/rails test test/models/bet_test.rb
  ```

  Expected: all pass.

- [ ] **Step 5: Commit**

  ```bash
  git add app/models/bet.rb test/models/bet_test.rb
  git commit -m "Add Bet model with 5/3/1/0 scoring logic and tests"
  ```

---

### Task 7: Payment Model

**Files:**
- Create: `app/models/payment.rb`

- [ ] **Step 1: Implement `app/models/payment.rb`**

  ```ruby
  class Payment < ApplicationRecord
    belongs_to :user
    belongs_to :championship

    validates :user_id, uniqueness: { scope: :championship_id }

    def confirm!
      update!(paid: true, confirmed_at: Time.current)
    end

    def amount_owed
      user.bets
          .joins(match: { round: :championship })
          .where(rounds: { championship_id: championship_id })
          .sum(:amount)
    end
  end
  ```

- [ ] **Step 2: Commit**

  ```bash
  git add app/models/payment.rb
  git commit -m "Add Payment model"
  ```

---

### Task 8: Application Layout and Auth Foundation

**Files:**
- Modify: `app/controllers/application_controller.rb`
- Modify: `app/views/layouts/application.html.erb`

- [ ] **Step 1: Implement `app/controllers/application_controller.rb`**

  ```ruby
  class ApplicationController < ActionController::Base
    allow_browser versions: :modern

    before_action :set_locale

    helper_method :current_user, :logged_in?

    private

    def current_user
      @current_user ||= User.find_by(id: session[:user_id]) if session[:user_id]
    end

    def logged_in?
      current_user.present?
    end

    def require_login
      redirect_to login_path, alert: "Faça login para continuar." unless logged_in?
    end

    def require_admin
      redirect_to root_path, alert: "Acesso negado." unless current_user&.admin?
    end

    def set_locale
      I18n.locale = :'pt-BR'
    end
  end
  ```

- [ ] **Step 2: Update `app/views/layouts/application.html.erb`**

  ```erb
  <!DOCTYPE html>
  <html lang="pt-BR">
    <head>
      <title>Bolão da Copa</title>
      <meta name="viewport" content="width=device-width,initial-scale=1">
      <%= csrf_meta_tags %>
      <%= csp_meta_tag %>
      <%= stylesheet_link_tag "tailwind", "inter-font", "data-turbo-track": "reload" %>
      <%= stylesheet_link_tag "application", "data-turbo-track": "reload" %>
      <%= javascript_importmap_tags %>
    </head>

    <body class="bg-gray-50 text-gray-900">
      <nav class="bg-green-700 text-white px-6 py-3 flex items-center justify-between">
        <a href="<%= root_path %>" class="font-bold text-lg">⚽ Bolão da Copa</a>
        <div class="flex gap-4 text-sm">
          <% if logged_in? %>
            <%= link_to "Palpites", bets_path, class: "hover:underline" %>
            <%= link_to "Classificação", rankings_path, class: "hover:underline" %>
            <% if current_user.admin? %>
              <%= link_to "Admin", admin_championships_path, class: "hover:underline" %>
            <% end %>
            <%= button_to "Sair", logout_path, method: :delete,
                class: "hover:underline bg-transparent border-0 cursor-pointer text-white" %>
          <% else %>
            <%= link_to "Entrar", login_path, class: "hover:underline" %>
          <% end %>
        </div>
      </nav>

      <% if notice.present? %>
        <div class="bg-green-100 border border-green-400 text-green-800 px-4 py-3 mx-6 mt-4 rounded" role="alert">
          <%= notice %>
        </div>
      <% end %>

      <% if alert.present? %>
        <div class="bg-red-100 border border-red-400 text-red-800 px-4 py-3 mx-6 mt-4 rounded" role="alert">
          <%= alert %>
        </div>
      <% end %>

      <main class="max-w-5xl mx-auto px-6 py-8">
        <%= yield %>
      </main>
    </body>
  </html>
  ```

- [ ] **Step 3: Commit**

  ```bash
  git add app/controllers/application_controller.rb \
          app/views/layouts/application.html.erb
  git commit -m "Add ApplicationController auth helpers and layout"
  ```

---

### Task 9: Magic Link Authentication

**Files:**
- Create: `app/controllers/sessions_controller.rb`
- Create: `app/controllers/auth_controller.rb`
- Create: `app/mailers/user_mailer.rb`
- Create: `app/views/sessions/new.html.erb`
- Create: `app/views/user_mailer/magic_link.html.erb`
- Create: `app/views/user_mailer/magic_link.text.erb`
- Create: `test/controllers/sessions_controller_test.rb`
- Create: `test/controllers/auth_controller_test.rb`

- [ ] **Step 1: Write failing tests for sessions**

  Create `test/controllers/sessions_controller_test.rb`:

  ```ruby
  require "test_helper"

  class SessionsControllerTest < ActionDispatch::IntegrationTest
    test "GET /login renders form" do
      get login_path
      assert_response :success
    end

    test "POST /login with existing email sends magic link" do
      assert_emails 1 do
        post login_path, params: { session: { name: "João", email: "joao@example.com" } }
      end
      assert_redirected_to login_path
    end

    test "POST /login with new email creates user and sends magic link" do
      assert_difference "User.count", 1 do
        assert_emails 1 do
          post login_path, params: { session: { name: "Nova Pessoa", email: "nova@example.com" } }
        end
      end
    end

    test "POST /login with inactive user sends no email" do
      assert_emails 0 do
        post login_path, params: { session: { name: "Inativo", email: "inactive@example.com" } }
      end
      assert_redirected_to login_path
    end

    test "DELETE /logout clears session" do
      post login_path, params: { session: { name: "João", email: "joao@example.com" } }
      delete logout_path
      assert_nil session[:user_id]
    end
  end
  ```

  Create `test/controllers/auth_controller_test.rb`:

  ```ruby
  require "test_helper"

  class AuthControllerTest < ActionDispatch::IntegrationTest
    test "valid token logs in user" do
      get auth_verify_path, params: { token: magic_links(:valid_link).token }
      assert_redirected_to root_path
      assert_equal users(:joao).id, session[:user_id]
    end

    test "expired token redirects with error" do
      get auth_verify_path, params: { token: magic_links(:expired_link).token }
      assert_redirected_to login_path
      assert_equal I18n.t("auth.invalid_token"), flash[:alert]
    end

    test "used token redirects with error" do
      get auth_verify_path, params: { token: magic_links(:used_link).token }
      assert_redirected_to login_path
    end

    test "missing token redirects with error" do
      get auth_verify_path, params: { token: "nonexistent" }
      assert_redirected_to login_path
    end
  end
  ```

- [ ] **Step 2: Run tests — verify they fail**

  ```bash
  bin/rails test test/controllers/sessions_controller_test.rb \
                 test/controllers/auth_controller_test.rb
  ```

  Expected: FAIL (controllers don't exist).

- [ ] **Step 3: Implement `app/controllers/sessions_controller.rb`**

  ```ruby
  class SessionsController < ApplicationController
    def new
    end

    def create
      email = params.dig(:session, :email).to_s.strip.downcase
      name  = params.dig(:session, :name).to_s.strip

      user = User.find_by(email: email)

      if user.nil?
        user = User.create!(name: name, email: email)
      end

      if user.active?
        link = user.request_magic_link!
        UserMailer.magic_link(user, link).deliver_later
      end

      redirect_to login_path, notice: I18n.t("sessions.new.sent")
    end

    def destroy
      session.delete(:user_id)
      redirect_to login_path, notice: I18n.t("sessions.destroyed")
    end
  end
  ```

- [ ] **Step 4: Implement `app/controllers/auth_controller.rb`**

  ```ruby
  class AuthController < ApplicationController
    def verify
      link = MagicLink.find_by(token: params[:token])

      if link&.valid_for_auth?
        link.consume!
        session[:user_id] = link.user_id
        redirect_to root_path
      else
        redirect_to login_path, alert: I18n.t("auth.invalid_token")
      end
    end
  end
  ```

- [ ] **Step 5: Implement `app/mailers/user_mailer.rb`**

  ```ruby
  class UserMailer < ApplicationMailer
    def magic_link(user, link)
      @user = user
      @magic_link_url = auth_verify_url(token: link.token)
      mail(to: @user.email, subject: "Seu link de acesso ao Bolão da Copa")
    end
  end
  ```

- [ ] **Step 6: Create `app/views/user_mailer/magic_link.html.erb`**

  ```erb
  <p>Olá, <%= @user.name %>!</p>
  <p>Clique no botão abaixo para entrar no Bolão da Copa. O link expira em 15 minutos.</p>
  <p>
    <%= link_to "Entrar no Bolão", @magic_link_url,
        style: "background:#15803d;color:white;padding:12px 24px;text-decoration:none;border-radius:6px;display:inline-block" %>
  </p>
  <p style="font-size:12px;color:#666;">
    Se você não solicitou este link, ignore este email.
  </p>
  ```

- [ ] **Step 7: Create `app/views/user_mailer/magic_link.text.erb`**

  ```erb
  Olá, <%= @user.name %>!

  Acesse o Bolão da Copa pelo link abaixo (expira em 15 minutos):

  <%= @magic_link_url %>

  Se você não solicitou este link, ignore este email.
  ```

- [ ] **Step 8: Create `app/views/sessions/new.html.erb`**

  ```erb
  <div class="max-w-md mx-auto mt-12">
    <h1 class="text-2xl font-bold mb-6"><%= t("sessions.new.title") %></h1>

    <%= form_with url: login_path, class: "space-y-4" do |f| %>
      <div>
        <label class="block text-sm font-medium mb-1"><%= t("sessions.new.name_label") %></label>
        <%= f.text_field :name, name: "session[name]",
            class: "w-full border border-gray-300 rounded px-3 py-2 focus:outline-none focus:ring-2 focus:ring-green-500",
            placeholder: "Seu nome completo" %>
      </div>

      <div>
        <label class="block text-sm font-medium mb-1"><%= t("sessions.new.email_label") %></label>
        <%= f.email_field :email, name: "session[email]",
            class: "w-full border border-gray-300 rounded px-3 py-2 focus:outline-none focus:ring-2 focus:ring-green-500",
            placeholder: "seu@email.com", required: true %>
      </div>

      <%= f.submit t("sessions.new.submit"),
          class: "w-full bg-green-700 text-white py-2 rounded hover:bg-green-800 cursor-pointer" %>
    <% end %>
  </div>
  ```

- [ ] **Step 9: Run tests — verify they pass**

  ```bash
  bin/rails test test/controllers/sessions_controller_test.rb \
                 test/controllers/auth_controller_test.rb
  ```

  Expected: all pass.

- [ ] **Step 10: Commit**

  ```bash
  git add app/controllers/sessions_controller.rb \
          app/controllers/auth_controller.rb \
          app/mailers/user_mailer.rb \
          app/views/sessions/ \
          app/views/user_mailer/ \
          test/controllers/sessions_controller_test.rb \
          test/controllers/auth_controller_test.rb
  git commit -m "Add magic link authentication"
  ```

---

### Task 10: Dashboard and Bet Placement

**Files:**
- Create: `app/controllers/home_controller.rb`
- Create: `app/controllers/bets_controller.rb`
- Create: `app/views/home/index.html.erb`
- Create: `app/views/bets/index.html.erb`, `_round.html.erb`, `_match_bet.html.erb`
- Create: `test/controllers/bets_controller_test.rb`

- [ ] **Step 1: Write failing tests for bets controller**

  Create `test/controllers/bets_controller_test.rb`:

  ```ruby
  require "test_helper"

  class BetsControllerTest < ActionDispatch::IntegrationTest
    setup { session_as(users(:joao)) }

    test "GET /bets renders upcoming matches" do
      get bets_path
      assert_response :success
    end

    test "POST /bets creates a bet on upcoming match" do
      match = matches(:upcoming_match)
      assert_difference "Bet.count", 1 do
        post bets_path, params: {
          bet: { match_id: match.id, home_goals: 1, away_goals: 0, amount: "10.00" }
        }
      end
      assert_redirected_to bets_path
    end

    test "POST /bets updates existing bet (upsert)" do
      existing = bets(:joao_upcoming)
      assert_no_difference "Bet.count" do
        post bets_path, params: {
          bet: { match_id: existing.match_id, home_goals: 2, away_goals: 1, amount: "15.00" }
        }
      end
      assert_equal 2, existing.reload.home_goals
    end

    test "POST /bets on started match is rejected" do
      match = matches(:brazil_vs_argentina)
      assert_no_difference "Bet.count" do
        post bets_path, params: {
          bet: { match_id: match.id, home_goals: 1, away_goals: 0, amount: "10.00" }
        }
      end
    end

    test "GET /bets/history shows past bets" do
      get history_bets_path
      assert_response :success
    end

    test "unauthenticated user is redirected to login" do
      delete logout_path
      get bets_path
      assert_redirected_to login_path
    end

    private

    def session_as(user)
      post login_path, params: { session: { name: user.name, email: user.email } }
      token = user.magic_links.order(:created_at).last.token
      get auth_verify_path, params: { token: token }
    end
  end
  ```

- [ ] **Step 2: Run test — verify it fails**

  ```bash
  bin/rails test test/controllers/bets_controller_test.rb
  ```

  Expected: FAIL.

- [ ] **Step 3: Implement `app/controllers/home_controller.rb`**

  ```ruby
  class HomeController < ApplicationController
    before_action :require_login

    def index
      @championship = Championship.where(status: "in_progress").first
      @payment = current_user.payments.find_by(championship: @championship) if @championship
      @ranking_position = ranking_position
      @user_points = current_user.bets.where.not(points: nil).sum(:points)
    end

    private

    def ranking_position
      return nil unless @championship
      scores = @championship.matches
        .joins(:bets)
        .where.not(bets: { points: nil })
        .group("bets.user_id")
        .sum("bets.points")
      sorted = scores.sort_by { |_, pts| -pts }
      idx = sorted.index { |uid, _| uid == current_user.id }
      idx ? idx + 1 : nil
    end
  end
  ```

- [ ] **Step 4: Implement `app/controllers/bets_controller.rb`**

  ```ruby
  class BetsController < ApplicationController
    before_action :require_login

    def index
      @championship = Championship.where(status: "in_progress").first
      @rounds = @championship&.rounds&.includes(matches: :bets)&.order(:number) || []
      @user_bets = current_user.bets.index_by(&:match_id)
    end

    def create
      match = Match.find(bet_params[:match_id])
      bet = current_user.bets.find_or_initialize_by(match: match)
      bet.assign_attributes(home_goals: bet_params[:home_goals],
                            away_goals: bet_params[:away_goals],
                            amount:     bet_params[:amount])

      if bet.save
        respond_to do |format|
          format.turbo_stream {
            render turbo_stream: turbo_stream.replace(
              "bet_form_#{match.id}",
              partial: "bets/match_bet",
              locals: { match: match, bet: bet }
            )
          }
          format.html { redirect_to bets_path, notice: I18n.t("bets.saved") }
        end
      else
        respond_to do |format|
          format.turbo_stream {
            render turbo_stream: turbo_stream.replace(
              "bet_form_#{match.id}",
              partial: "bets/match_bet",
              locals: { match: match, bet: bet }
            ), status: :unprocessable_entity
          }
          format.html { redirect_to bets_path, alert: I18n.t("bets.error") }
        end
      end
    end

    alias update create

    def history
      @bets = current_user.bets
        .includes(match: { round: :championship })
        .joins(match: :round)
        .where.not(matches: { status: "scheduled" })
        .order("rounds.number, matches.starts_at")
    end

    private

    def bet_params
      params.require(:bet).permit(:match_id, :home_goals, :away_goals, :amount)
    end
  end
  ```

- [ ] **Step 5: Create `app/views/home/index.html.erb`**

  ```erb
  <div class="space-y-6">
    <h1 class="text-2xl font-bold"><%= t("home.index.welcome") %></h1>

    <% if @payment %>
      <div class="<%= @payment.paid? ? 'bg-green-50 border-green-400 text-green-800' : 'bg-yellow-50 border-yellow-400 text-yellow-800' %> border rounded px-4 py-3">
        <%= @payment.paid? ? t("home.index.payment_confirmed") : t("home.index.payment_pending") %>
      </div>
    <% end %>

    <div class="grid grid-cols-2 gap-4">
      <div class="bg-white rounded-lg shadow p-6 text-center">
        <div class="text-3xl font-bold text-green-700"><%= @ranking_position || "—" %>º</div>
        <div class="text-sm text-gray-500 mt-1"><%= t("home.index.your_position") %></div>
      </div>
      <div class="bg-white rounded-lg shadow p-6 text-center">
        <div class="text-3xl font-bold text-green-700"><%= @user_points %></div>
        <div class="text-sm text-gray-500 mt-1"><%= t("home.index.your_points") %></div>
      </div>
    </div>

    <div class="flex gap-4">
      <%= link_to t("bets.index.title"), bets_path,
          class: "bg-green-700 text-white px-4 py-2 rounded hover:bg-green-800" %>
      <%= link_to t("rankings.index.title"), rankings_path,
          class: "border border-green-700 text-green-700 px-4 py-2 rounded hover:bg-green-50" %>
    </div>
  </div>
  ```

- [ ] **Step 6: Create `app/views/bets/index.html.erb`**

  ```erb
  <h1 class="text-2xl font-bold mb-6"><%= t("bets.index.title") %></h1>

  <% if @rounds.empty? %>
    <p class="text-gray-500"><%= t("bets.index.no_upcoming") %></p>
  <% else %>
    <% @rounds.each do |round| %>
      <%= render "round", round: round, user_bets: @user_bets %>
    <% end %>
  <% end %>
  ```

- [ ] **Step 7: Create `app/views/bets/_round.html.erb`**

  ```erb
  <div class="mb-8">
    <h2 class="text-lg font-semibold mb-3 text-gray-700">Rodada <%= round.number %></h2>
    <div class="space-y-3">
      <% round.matches.order(:starts_at).each do |match| %>
        <%= turbo_frame_tag "bet_form_#{match.id}" do %>
          <%= render "match_bet", match: match, bet: user_bets[match.id] %>
        <% end %>
      <% end %>
    </div>
  </div>
  ```

- [ ] **Step 8: Create `app/views/bets/_match_bet.html.erb`**

  ```erb
  <div class="bg-white rounded-lg shadow p-4">
    <div class="flex items-center justify-between mb-3">
      <span class="font-medium"><%= match.home_team %> × <%= match.away_team %></span>
      <span class="text-sm text-gray-500"><%= l(match.starts_at, format: :short) %></span>
    </div>

    <% if match.started? %>
      <div class="text-sm text-gray-500 italic"><%= t("bets.index.locked") %></div>
      <% if bet %>
        <div class="mt-1 text-sm">
          Palpite: <%= bet.home_goals %> × <%= bet.away_goals %>
          <% if bet.points %>
            — <span class="font-semibold text-green-700"><%= bet.points %> pts</span>
          <% end %>
        </div>
      <% end %>
    <% else %>
      <%= form_with url: bets_path, data: { turbo_frame: "bet_form_#{match.id}" } do |f| %>
        <%= f.hidden_field :match_id, value: match.id %>
        <div class="flex items-center gap-3">
          <%= f.number_field :home_goals, value: bet&.home_goals, min: 0,
              class: "w-16 border border-gray-300 rounded px-2 py-1 text-center",
              placeholder: "0", required: true %>
          <span class="text-gray-400">×</span>
          <%= f.number_field :away_goals, value: bet&.away_goals, min: 0,
              class: "w-16 border border-gray-300 rounded px-2 py-1 text-center",
              placeholder: "0", required: true %>
          <span class="text-gray-500 text-sm">R$</span>
          <%= f.number_field :amount, value: bet&.amount, min: 0.01, step: 0.01,
              class: "w-24 border border-gray-300 rounded px-2 py-1",
              placeholder: "0,00", required: true %>
          <%= f.submit "Salvar",
              class: "bg-green-700 text-white px-3 py-1 rounded hover:bg-green-800 cursor-pointer text-sm" %>
        </div>
        <% if bet&.errors&.any? %>
          <div class="text-red-600 text-sm mt-1"><%= bet.errors.full_messages.first %></div>
        <% end %>
      <% end %>
    <% end %>
  </div>
  ```

- [ ] **Step 9: Create `app/views/bets/history.html.erb`**

  ```erb
  <h1 class="text-2xl font-bold mb-6"><%= t("bets.history.title") %></h1>

  <% if @bets.empty? %>
    <p class="text-gray-500"><%= t("bets.history.no_history") %></p>
  <% else %>
    <div class="space-y-3">
      <% @bets.each do |bet| %>
        <div class="bg-white rounded-lg shadow p-4 flex items-center justify-between">
          <div>
            <div class="font-medium"><%= bet.match.home_team %> × <%= bet.match.away_team %></div>
            <div class="text-sm text-gray-500">
              Palpite: <%= bet.home_goals %> × <%= bet.away_goals %>
              <% if bet.match.finished? %>
                | Resultado: <%= bet.match.home_goals %> × <%= bet.match.away_goals %>
              <% end %>
            </div>
          </div>
          <div class="text-right">
            <% if bet.points %>
              <div class="text-xl font-bold text-green-700"><%= bet.points %> pts</div>
            <% end %>
            <div class="text-xs text-gray-400"><%= t("bet.points.#{bet.points_label}") %></div>
          </div>
        </div>
      <% end %>
    </div>
  <% end %>
  ```

- [ ] **Step 10: Run tests — verify they pass**

  ```bash
  bin/rails test test/controllers/bets_controller_test.rb
  ```

  Expected: all pass.

- [ ] **Step 11: Commit**

  ```bash
  git add app/controllers/home_controller.rb \
          app/controllers/bets_controller.rb \
          app/views/home/ \
          app/views/bets/ \
          test/controllers/bets_controller_test.rb
  git commit -m "Add dashboard, bet placement with Turbo Frames, and bet history"
  ```

---

### Task 11: Ranking

**Files:**
- Create: `app/controllers/rankings_controller.rb`
- Create: `app/views/rankings/index.html.erb`
- Create: `test/controllers/rankings_controller_test.rb`

- [ ] **Step 1: Write failing test**

  Create `test/controllers/rankings_controller_test.rb`:

  ```ruby
  require "test_helper"

  class RankingsControllerTest < ActionDispatch::IntegrationTest
    setup { session_as(users(:joao)) }

    test "GET /rankings renders leaderboard" do
      get rankings_path
      assert_response :success
    end

    test "GET /rankings?round=1 renders per-round leaderboard" do
      get rankings_path, params: { round: rounds(:group_stage_1).number }
      assert_response :success
    end

    private

    def session_as(user)
      post login_path, params: { session: { name: user.name, email: user.email } }
      token = user.magic_links.order(:created_at).last.token
      get auth_verify_path, params: { token: token }
    end
  end
  ```

- [ ] **Step 2: Run test — verify it fails**

  ```bash
  bin/rails test test/controllers/rankings_controller_test.rb
  ```

- [ ] **Step 3: Implement `app/controllers/rankings_controller.rb`**

  ```ruby
  class RankingsController < ApplicationController
    before_action :require_login

    def index
      @championship = Championship.where(status: "in_progress").first
      @round_number = params[:round]&.to_i
      @rounds       = @championship&.rounds&.order(:number) || []
      @ranking      = build_ranking
    end

    private

    def build_ranking
      return [] unless @championship

      scope = Bet.joins(match: { round: :championship })
                 .where(championships: { id: @championship.id })
                 .where.not(bets: { points: nil })

      if @round_number.present?
        scope = scope.where(rounds: { number: @round_number })
      end

      rows = scope.group(:user_id)
                  .select(
                    "bets.user_id",
                    "SUM(bets.points) AS total_points",
                    "SUM(CASE WHEN bets.points = 5 THEN 1 ELSE 0 END) AS exact_count",
                    "MIN(bets.created_at) AS first_bet_at",
                    "COUNT(bets.id) AS bet_count"
                  )
                  .order("total_points DESC, exact_count DESC, first_bet_at ASC")

      user_ids = rows.map(&:user_id)
      users_map = User.where(id: user_ids).index_by(&:id)

      rows.map.with_index(1) do |row, position|
        user = users_map[row.user_id]
        max_points = row.bet_count.to_i * 5
        win_rate = max_points > 0 ? (row.total_points.to_f / max_points * 100).round(1) : 0.0
        {
          position: position,
          user: user,
          total_points: row.total_points.to_i,
          exact_count: row.exact_count.to_i,
          win_rate: win_rate
        }
      end
    end
  end
  ```

- [ ] **Step 4: Create `app/views/rankings/index.html.erb`**

  ```erb
  <h1 class="text-2xl font-bold mb-4"><%= t("rankings.index.title") %></h1>

  <% if @rounds.any? %>
    <div class="flex gap-2 mb-6 border-b pb-3">
      <%= link_to t("rankings.index.overall"), rankings_path,
          class: "px-3 py-1 rounded #{@round_number.blank? ? 'bg-green-700 text-white' : 'text-green-700 hover:bg-green-50'}" %>
      <% @rounds.each do |round| %>
        <%= link_to "Rodada #{round.number}", rankings_path(round: round.number),
            class: "px-3 py-1 rounded #{@round_number == round.number ? 'bg-green-700 text-white' : 'text-green-700 hover:bg-green-50'}" %>
      <% end %>
    </div>
  <% end %>

  <% if @ranking.empty? %>
    <p class="text-gray-500">Nenhuma pontuação registrada ainda.</p>
  <% else %>
    <table class="w-full bg-white rounded-lg shadow overflow-hidden">
      <thead class="bg-green-700 text-white text-sm">
        <tr>
          <th class="px-4 py-3 text-left"><%= t("rankings.index.position") %></th>
          <th class="px-4 py-3 text-left"><%= t("rankings.index.name") %></th>
          <th class="px-4 py-3 text-right"><%= t("rankings.index.points") %></th>
          <th class="px-4 py-3 text-right"><%= t("rankings.index.exact") %></th>
          <th class="px-4 py-3 text-right"><%= t("rankings.index.win_rate") %></th>
        </tr>
      </thead>
      <tbody class="divide-y divide-gray-100">
        <% @ranking.each do |row| %>
          <tr class="<%= row[:user] == current_user ? 'bg-green-50 font-semibold' : '' %>">
            <td class="px-4 py-3"><%= row[:position] %>º</td>
            <td class="px-4 py-3"><%= row[:user]&.name %></td>
            <td class="px-4 py-3 text-right"><%= row[:total_points] %></td>
            <td class="px-4 py-3 text-right"><%= row[:exact_count] %></td>
            <td class="px-4 py-3 text-right"><%= row[:win_rate] %>%</td>
          </tr>
        <% end %>
      </tbody>
    </table>
  <% end %>
  ```

- [ ] **Step 5: Run test — verify it passes**

  ```bash
  bin/rails test test/controllers/rankings_controller_test.rb
  ```

- [ ] **Step 6: Commit**

  ```bash
  git add app/controllers/rankings_controller.rb \
          app/views/rankings/ \
          test/controllers/rankings_controller_test.rb
  git commit -m "Add ranking (overall + per-round)"
  ```

---

### Task 12: ScoreCalculationJob

**Files:**
- Create: `app/jobs/score_calculation_job.rb`
- Create: `test/jobs/score_calculation_job_test.rb`

- [ ] **Step 1: Write failing test**

  Create `test/jobs/score_calculation_job_test.rb`:

  ```ruby
  require "test_helper"

  class ScoreCalculationJobTest < ActiveJob::TestCase
    test "calculates points for all bets on a finished match" do
      match = matches(:brazil_vs_argentina)
      bet   = bets(:joao_exact)
      bet.update_column(:points, nil) # reset

      ScoreCalculationJob.perform_now(match.id)

      assert_equal 5, bet.reload.points
    end

    test "sets nil points for cancelled match bets" do
      match = matches(:cancelled_match)
      bet = Bet.create!(
        user: users(:joao), match: match,
        home_goals: 1, away_goals: 0, amount: 5
      )
      # bypass the started? validation by inserting directly
      Bet.where(id: bet.id).update_all(home_goals: 1, away_goals: 0)

      ScoreCalculationJob.perform_now(match.id)

      assert_nil bet.reload.points
    end
  end
  ```

- [ ] **Step 2: Run test — verify it fails**

  ```bash
  bin/rails test test/jobs/score_calculation_job_test.rb
  ```

- [ ] **Step 3: Implement `app/jobs/score_calculation_job.rb`**

  ```ruby
  class ScoreCalculationJob < ApplicationJob
    queue_as :default

    def perform(match_id)
      match = Match.find(match_id)
      match.bets.each(&:calculate_points!)
    end
  end
  ```

- [ ] **Step 4: Run test — verify it passes**

  ```bash
  bin/rails test test/jobs/score_calculation_job_test.rb
  ```

- [ ] **Step 5: Commit**

  ```bash
  git add app/jobs/score_calculation_job.rb \
          test/jobs/score_calculation_job_test.rb
  git commit -m "Add ScoreCalculationJob"
  ```

---

### Task 13: Admin Namespace

**Files:**
- Create: `app/controllers/admin/base_controller.rb`
- Create: `app/controllers/admin/championships_controller.rb`
- Create: `app/views/admin/championships/` (index, new, edit)
- Create: `test/controllers/admin/championships_controller_test.rb`

- [ ] **Step 1: Write failing tests for admin championships**

  Create `test/controllers/admin/championships_controller_test.rb`:

  ```ruby
  require "test_helper"

  module Admin
    class ChampionshipsControllerTest < ActionDispatch::IntegrationTest
      setup { session_as(users(:admin)) }

      test "GET /admin/championships renders list" do
        get admin_championships_path
        assert_response :success
      end

      test "POST /admin/championships creates a championship" do
        assert_difference "Championship.count", 1 do
          post admin_championships_path, params: {
            championship: { name: "Copa do Mundo", season: "2026", api_id: "WC2026" }
          }
        end
        assert_redirected_to admin_championships_path
      end

      test "POST /admin/championships/:id/sync enqueues MatchSyncJob" do
        champ = championships(:world_cup_2026)
        assert_enqueued_with(job: MatchSyncJob) do
          post sync_admin_championship_path(champ)
        end
        assert_redirected_to admin_championships_path
      end

      test "non-admin is redirected" do
        session_as(users(:joao))
        get admin_championships_path
        assert_redirected_to root_path
      end

      private

      def session_as(user)
        post login_path, params: { session: { name: user.name, email: user.email } }
        token = user.magic_links.order(:created_at).last.token
        get auth_verify_path, params: { token: token }
      end
    end
  end
  ```

- [ ] **Step 2: Run test — verify it fails**

  ```bash
  bin/rails test test/controllers/admin/championships_controller_test.rb
  ```

- [ ] **Step 3: Implement `app/controllers/admin/base_controller.rb`**

  ```ruby
  module Admin
    class BaseController < ApplicationController
      before_action :require_login
      before_action :require_admin

      layout "admin"
    end
  end
  ```

- [ ] **Step 4: Create `app/views/layouts/admin.html.erb`**

  Copy the application layout but add an admin sidebar or just inherit it:

  ```erb
  <!DOCTYPE html>
  <html lang="pt-BR">
    <head>
      <title>Admin — Bolão da Copa</title>
      <meta name="viewport" content="width=device-width,initial-scale=1">
      <%= csrf_meta_tags %>
      <%= csp_meta_tag %>
      <%= stylesheet_link_tag "tailwind", "inter-font", "data-turbo-track": "reload" %>
      <%= stylesheet_link_tag "application", "data-turbo-track": "reload" %>
      <%= javascript_importmap_tags %>
    </head>
    <body class="bg-gray-50 text-gray-900">
      <nav class="bg-gray-900 text-white px-6 py-3 flex items-center gap-6 text-sm">
        <span class="font-bold">Admin</span>
        <%= link_to "Campeonatos", admin_championships_path, class: "hover:underline" %>
        <%= link_to "Partidas", admin_matches_path, class: "hover:underline" %>
        <%= link_to "Participantes", admin_users_path, class: "hover:underline" %>
        <%= link_to "Bolsa", admin_pot_path, class: "hover:underline" %>
        <%= link_to "← Site", root_path, class: "ml-auto hover:underline" %>
      </nav>

      <% if notice.present? %>
        <div class="bg-green-100 border border-green-400 text-green-800 px-4 py-3 mx-6 mt-4 rounded">
          <%= notice %>
        </div>
      <% end %>
      <% if alert.present? %>
        <div class="bg-red-100 border border-red-400 text-red-800 px-4 py-3 mx-6 mt-4 rounded">
          <%= alert %>
        </div>
      <% end %>

      <main class="max-w-6xl mx-auto px-6 py-8"><%= yield %></main>
    </body>
  </html>
  ```

- [ ] **Step 5: Implement `app/controllers/admin/championships_controller.rb`**

  ```ruby
  module Admin
    class ChampionshipsController < BaseController
      before_action :set_championship, only: [:edit, :update, :destroy, :sync]

      def index
        @championships = Championship.order(created_at: :desc)
      end

      def new
        @championship = Championship.new
      end

      def create
        @championship = Championship.new(championship_params)
        if @championship.save
          redirect_to admin_championships_path, notice: I18n.t("admin.championships.created")
        else
          render :new, status: :unprocessable_entity
        end
      end

      def edit; end

      def update
        if @championship.update(championship_params)
          redirect_to admin_championships_path, notice: I18n.t("admin.championships.updated")
        else
          render :edit, status: :unprocessable_entity
        end
      end

      def sync
        MatchSyncJob.perform_later(@championship.id)
        redirect_to admin_championships_path, notice: I18n.t("admin.championships.synced")
      end

      private

      def set_championship
        @championship = Championship.find(params[:id])
      end

      def championship_params
        params.require(:championship).permit(:name, :season, :api_id, :status)
      end
    end
  end
  ```

- [ ] **Step 6: Create admin championship views**

  Create `app/views/admin/championships/index.html.erb`:

  ```erb
  <div class="flex items-center justify-between mb-6">
    <h1 class="text-2xl font-bold"><%= t("admin.championships.index.title") %></h1>
    <%= link_to t("admin.championships.index.new"), new_admin_championship_path,
        class: "bg-green-700 text-white px-4 py-2 rounded hover:bg-green-800" %>
  </div>

  <% if @championships.any? && (error = @championships.first.sync_error) %>
    <div class="bg-red-50 border border-red-300 text-red-800 px-4 py-3 rounded mb-4">
      <%= t("admin.championships.index.sync_error") %>: <%= error %>
    </div>
  <% end %>

  <table class="w-full bg-white rounded-lg shadow overflow-hidden">
    <thead class="bg-gray-100 text-sm font-semibold">
      <tr>
        <th class="px-4 py-3 text-left">Nome</th>
        <th class="px-4 py-3 text-left">Temporada</th>
        <th class="px-4 py-3 text-left">Status</th>
        <th class="px-4 py-3 text-left"><%= t("admin.championships.index.last_sync") %></th>
        <th class="px-4 py-3"></th>
      </tr>
    </thead>
    <tbody class="divide-y divide-gray-100">
      <% @championships.each do |champ| %>
        <tr>
          <td class="px-4 py-3"><%= champ.name %></td>
          <td class="px-4 py-3"><%= champ.season %></td>
          <td class="px-4 py-3"><%= champ.status %></td>
          <td class="px-4 py-3 text-sm text-gray-500">
            <%= champ.last_synced_at ? l(champ.last_synced_at, format: :short) : t("admin.championships.index.never_synced") %>
          </td>
          <td class="px-4 py-3 flex gap-2 justify-end">
            <%= link_to "Editar", edit_admin_championship_path(champ),
                class: "text-sm text-blue-600 hover:underline" %>
            <%= button_to t("admin.championships.index.sync"), sync_admin_championship_path(champ),
                method: :post,
                class: "text-sm bg-green-700 text-white px-3 py-1 rounded hover:bg-green-800" %>
          </td>
        </tr>
      <% end %>
    </tbody>
  </table>
  ```

  Create `app/views/admin/championships/new.html.erb`:

  ```erb
  <h1 class="text-2xl font-bold mb-6">Novo Campeonato</h1>
  <%= render "form", championship: @championship %>
  ```

  Create `app/views/admin/championships/edit.html.erb`:

  ```erb
  <h1 class="text-2xl font-bold mb-6">Editar Campeonato</h1>
  <%= render "form", championship: @championship %>
  ```

  Create `app/views/admin/championships/_form.html.erb`:

  ```erb
  <%= form_with model: [:admin, championship], class: "space-y-4 max-w-lg" do |f| %>
    <% if championship.errors.any? %>
      <div class="text-red-600 text-sm"><%= championship.errors.full_messages.first %></div>
    <% end %>

    <div>
      <label class="block text-sm font-medium mb-1">Nome</label>
      <%= f.text_field :name, class: "w-full border border-gray-300 rounded px-3 py-2", required: true %>
    </div>
    <div>
      <label class="block text-sm font-medium mb-1">Temporada</label>
      <%= f.text_field :season, class: "w-full border border-gray-300 rounded px-3 py-2", required: true %>
    </div>
    <div>
      <label class="block text-sm font-medium mb-1">API ID (ex: WC)</label>
      <%= f.text_field :api_id, class: "w-full border border-gray-300 rounded px-3 py-2" %>
    </div>
    <div>
      <label class="block text-sm font-medium mb-1">Status</label>
      <%= f.select :status, Championship::STATUSES,
          {}, class: "w-full border border-gray-300 rounded px-3 py-2" %>
    </div>

    <%= f.submit "Salvar", class: "bg-green-700 text-white px-6 py-2 rounded hover:bg-green-800 cursor-pointer" %>
  <% end %>
  ```

- [ ] **Step 7: Run test — verify it passes**

  ```bash
  bin/rails test test/controllers/admin/championships_controller_test.rb
  ```

- [ ] **Step 8: Commit**

  ```bash
  git add app/controllers/admin/ \
          app/views/admin/championships/ \
          app/views/layouts/admin.html.erb \
          test/controllers/admin/championships_controller_test.rb
  git commit -m "Add admin namespace with championships CRUD and sync trigger"
  ```

---

### Task 14: Admin Matches

**Files:**
- Create: `app/controllers/admin/matches_controller.rb`
- Create: `app/views/admin/matches/index.html.erb`, `edit.html.erb`
- Create: `test/controllers/admin/matches_controller_test.rb`

- [ ] **Step 1: Write failing test**

  Create `test/controllers/admin/matches_controller_test.rb`:

  ```ruby
  require "test_helper"

  module Admin
    class MatchesControllerTest < ActionDispatch::IntegrationTest
      setup { session_as(users(:admin)) }

      test "GET /admin/matches renders list" do
        get admin_matches_path
        assert_response :success
      end

      test "PATCH /admin/matches/:id records result and enqueues scoring" do
        match = matches(:upcoming_match)
        assert_enqueued_with(job: ScoreCalculationJob) do
          patch admin_match_path(match), params: {
            match: { home_goals: 2, away_goals: 1 }
          }
        end
        assert_equal "finished", match.reload.status
        assert_redirected_to admin_matches_path
      end

      private

      def session_as(user)
        post login_path, params: { session: { name: user.name, email: user.email } }
        token = user.magic_links.order(:created_at).last.token
        get auth_verify_path, params: { token: token }
      end
    end
  end
  ```

- [ ] **Step 2: Run test — verify it fails**

  ```bash
  bin/rails test test/controllers/admin/matches_controller_test.rb
  ```

- [ ] **Step 3: Implement `app/controllers/admin/matches_controller.rb`**

  ```ruby
  module Admin
    class MatchesController < BaseController
      before_action :set_match, only: [:edit, :update]

      def index
        @championship = Championship.find_by(params[:championship_id]) ||
                        Championship.order(:created_at).last
        @rounds = @championship&.rounds&.includes(:matches)&.order(:number) || []
      end

      def edit; end

      def update
        if params[:match][:home_goals].present? && params[:match][:away_goals].present?
          @match.record_result!(
            home: params[:match][:home_goals].to_i,
            away: params[:match][:away_goals].to_i
          )
          redirect_to admin_matches_path, notice: I18n.t("admin.matches.updated")
        else
          @match.errors.add(:base, "Placar inválido")
          render :edit, status: :unprocessable_entity
        end
      end

      private

      def set_match
        @match = Match.find(params[:id])
      end
    end
  end
  ```

- [ ] **Step 4: Create views**

  Create `app/views/admin/matches/index.html.erb`:

  ```erb
  <h1 class="text-2xl font-bold mb-6"><%= t("admin.matches.index.title") %></h1>

  <% @rounds.each do |round| %>
    <div class="mb-6">
      <h2 class="text-lg font-semibold mb-3 text-gray-700">Rodada <%= round.number %></h2>
      <table class="w-full bg-white rounded-lg shadow overflow-hidden mb-4">
        <tbody class="divide-y divide-gray-100">
          <% round.matches.order(:starts_at).each do |match| %>
            <tr>
              <td class="px-4 py-3">
                <%= match.home_team %> × <%= match.away_team %>
              </td>
              <td class="px-4 py-3 text-sm text-gray-500">
                <%= l(match.starts_at, format: :short) %>
              </td>
              <td class="px-4 py-3">
                <% if match.finished? %>
                  <span class="text-green-700 font-medium"><%= match.home_goals %> × <%= match.away_goals %></span>
                <% end %>
                <span class="text-xs text-gray-400 ml-2"><%= t("match.status.#{match.status}") %></span>
              </td>
              <td class="px-4 py-3 text-right">
                <%= link_to t("admin.matches.index.result_override"), edit_admin_match_path(match),
                    class: "text-sm text-blue-600 hover:underline" %>
              </td>
            </tr>
          <% end %>
        </tbody>
      </table>
    </div>
  <% end %>
  ```

  Create `app/views/admin/matches/edit.html.erb`:

  ```erb
  <h1 class="text-2xl font-bold mb-4"><%= t("admin.matches.index.result_override") %></h1>
  <p class="text-gray-600 mb-6"><%= @match.home_team %> × <%= @match.away_team %></p>

  <%= form_with model: [:admin, @match], method: :patch, class: "space-y-4 max-w-xs" do |f| %>
    <div class="flex items-center gap-4">
      <%= f.number_field :home_goals, min: 0, placeholder: "0",
          class: "w-20 border border-gray-300 rounded px-3 py-2 text-center", required: true %>
      <span class="text-gray-400 text-xl">×</span>
      <%= f.number_field :away_goals, min: 0, placeholder: "0",
          class: "w-20 border border-gray-300 rounded px-3 py-2 text-center", required: true %>
    </div>
    <%= f.submit "Salvar Resultado", class: "bg-green-700 text-white px-4 py-2 rounded hover:bg-green-800 cursor-pointer" %>
  <% end %>
  ```

- [ ] **Step 5: Run test — verify it passes**

  ```bash
  bin/rails test test/controllers/admin/matches_controller_test.rb
  ```

- [ ] **Step 6: Commit**

  ```bash
  git add app/controllers/admin/matches_controller.rb \
          app/views/admin/matches/ \
          test/controllers/admin/matches_controller_test.rb
  git commit -m "Add admin matches with result override"
  ```

---

### Task 15: Admin Users and Pot

**Files:**
- Create: `app/controllers/admin/users_controller.rb`
- Create: `app/controllers/admin/pot_controller.rb`
- Create: `app/controllers/admin/payments_controller.rb`
- Create: corresponding views
- Create: `test/controllers/admin/users_controller_test.rb`
- Create: `test/controllers/admin/pot_controller_test.rb`

- [ ] **Step 1: Write failing tests**

  Create `test/controllers/admin/users_controller_test.rb`:

  ```ruby
  require "test_helper"

  module Admin
    class UsersControllerTest < ActionDispatch::IntegrationTest
      setup { session_as(users(:admin)) }

      test "GET /admin/users renders list" do
        get admin_users_path
        assert_response :success
      end

      test "POST /admin/users creates user and sends magic link" do
        assert_difference "User.count", 1 do
          assert_emails 1 do
            post admin_users_path, params: {
              user: { name: "Novo User", email: "novo@example.com" }
            }
          end
        end
        assert_redirected_to admin_users_path
      end

      test "PATCH /admin/users/:id toggles active status" do
        user = users(:joao)
        patch admin_user_path(user), params: { user: { active: false } }
        assert_equal false, user.reload.active
        assert_redirected_to admin_users_path
      end

      private

      def session_as(user)
        post login_path, params: { session: { name: user.name, email: user.email } }
        token = user.magic_links.order(:created_at).last.token
        get auth_verify_path, params: { token: token }
      end
    end
  end
  ```

  Create `test/controllers/admin/pot_controller_test.rb`:

  ```ruby
  require "test_helper"

  module Admin
    class PotControllerTest < ActionDispatch::IntegrationTest
      setup { session_as(users(:admin)) }

      test "GET /admin/pot shows total pot" do
        get admin_pot_path
        assert_response :success
      end

      test "GET /admin/pot/report returns CSV" do
        get report_admin_pot_path
        assert_response :success
        assert_equal "text/csv", response.content_type
      end

      private

      def session_as(user)
        post login_path, params: { session: { name: user.name, email: user.email } }
        token = user.magic_links.order(:created_at).last.token
        get auth_verify_path, params: { token: token }
      end
    end
  end
  ```

- [ ] **Step 2: Run tests — verify they fail**

  ```bash
  bin/rails test test/controllers/admin/users_controller_test.rb \
                 test/controllers/admin/pot_controller_test.rb
  ```

- [ ] **Step 3: Implement `app/controllers/admin/users_controller.rb`**

  ```ruby
  module Admin
    class UsersController < BaseController
      before_action :set_user, only: [:update]

      def index
        @championship = Championship.where(status: "in_progress").first
        @users = User.order(:name).includes(:payments, :bets)
      end

      def new
        @user = User.new
      end

      def create
        @user = User.new(user_params)
        if @user.save
          link = @user.request_magic_link!
          UserMailer.magic_link(@user, link).deliver_later
          redirect_to admin_users_path, notice: I18n.t("admin.users.created")
        else
          render :new, status: :unprocessable_entity
        end
      end

      def update
        active = params.dig(:user, :active)
        @user.update!(active: active == "true" || active == true)
        notice = @user.active? ? I18n.t("admin.users.activated") : I18n.t("admin.users.deactivated")
        redirect_to admin_users_path, notice: notice
      end

      private

      def set_user = @user = User.find(params[:id])
      def user_params = params.require(:user).permit(:name, :email)
    end
  end
  ```

- [ ] **Step 4: Implement `app/controllers/admin/pot_controller.rb`**

  ```ruby
  require "csv"

  module Admin
    class PotController < BaseController
      before_action :set_championship

      def show
        @rows = build_rows
        @total_pot = @rows.sum { |r| r[:amount_owed] }
      end

      def report
        @rows = build_rows

        csv = CSV.generate(headers: true) do |c|
          c << ["Nome", "Email", "Total Apostado", "Pago", "Confirmado em"]
          @rows.each do |r|
            c << [
              r[:user].name,
              r[:user].email,
              r[:amount_owed].to_s,
              r[:payment]&.paid? ? "Sim" : "Não",
              r[:payment]&.confirmed_at&.strftime("%d/%m/%Y %H:%M") || ""
            ]
          end
        end

        send_data csv, filename: "bolsa-#{Date.today}.csv", type: "text/csv"
      end

      private

      def set_championship
        @championship = Championship.find_by(status: "in_progress") ||
                        Championship.order(:created_at).last
      end

      def build_rows
        return [] unless @championship

        payments_map = Payment.where(championship: @championship)
                              .index_by(&:user_id)

        User.active.order(:name).map do |user|
          payment = payments_map[user.id]
          amount_owed = user.bets
            .joins(match: { round: :championship })
            .where(championships: { id: @championship.id })
            .sum(:amount)

          { user: user, payment: payment, amount_owed: amount_owed }
        end
      end
    end
  end
  ```

- [ ] **Step 5: Implement `app/controllers/admin/payments_controller.rb`**

  ```ruby
  module Admin
    class PaymentsController < BaseController
      def update
        championship = Championship.find(params[:championship_id] ||
                        Championship.where(status: "in_progress").first&.id)
        user = User.find(params[:id])
        payment = user.payments.find_or_initialize_by(championship: championship)
        payment.confirm!
        redirect_to admin_pot_path, notice: I18n.t("admin.payments.confirmed")
      end
    end
  end
  ```

- [ ] **Step 6: Create admin users views**

  Create `app/views/admin/users/index.html.erb`:

  ```erb
  <div class="flex items-center justify-between mb-6">
    <h1 class="text-2xl font-bold"><%= t("admin.users.index.title") %></h1>
    <%= link_to t("admin.users.index.new"), new_admin_user_path,
        class: "bg-green-700 text-white px-4 py-2 rounded hover:bg-green-800" %>
  </div>

  <table class="w-full bg-white rounded-lg shadow overflow-hidden">
    <thead class="bg-gray-100 text-sm font-semibold">
      <tr>
        <th class="px-4 py-3 text-left">Nome</th>
        <th class="px-4 py-3 text-left">Email</th>
        <th class="px-4 py-3 text-right">Palpites</th>
        <th class="px-4 py-3 text-right">Pontos</th>
        <th class="px-4 py-3 text-center">Status</th>
        <th class="px-4 py-3"></th>
      </tr>
    </thead>
    <tbody class="divide-y divide-gray-100">
      <% @users.each do |user| %>
        <tr>
          <td class="px-4 py-3"><%= user.name %></td>
          <td class="px-4 py-3 text-sm text-gray-500"><%= user.email %></td>
          <td class="px-4 py-3 text-right"><%= user.bets.count %></td>
          <td class="px-4 py-3 text-right"><%= user.bets.where.not(points: nil).sum(:points) %></td>
          <td class="px-4 py-3 text-center">
            <span class="text-xs font-medium px-2 py-1 rounded <%= user.active? ? 'bg-green-100 text-green-800' : 'bg-gray-100 text-gray-500' %>">
              <%= user.active? ? t("admin.users.index.active") : t("admin.users.index.inactive") %>
            </span>
          </td>
          <td class="px-4 py-3 text-right">
            <%= button_to user.active? ? "Desativar" : "Ativar",
                admin_user_path(user),
                method: :patch,
                params: { user: { active: !user.active? } },
                class: "text-sm text-blue-600 hover:underline bg-transparent border-0 cursor-pointer" %>
          </td>
        </tr>
      <% end %>
    </tbody>
  </table>
  ```

  Create `app/views/admin/users/new.html.erb`:

  ```erb
  <h1 class="text-2xl font-bold mb-6"><%= t("admin.users.index.new") %></h1>

  <%= form_with model: [:admin, @user], class: "space-y-4 max-w-lg" do |f| %>
    <% if @user.errors.any? %>
      <div class="text-red-600 text-sm"><%= @user.errors.full_messages.first %></div>
    <% end %>

    <div>
      <label class="block text-sm font-medium mb-1">Nome</label>
      <%= f.text_field :name, class: "w-full border border-gray-300 rounded px-3 py-2", required: true %>
    </div>
    <div>
      <label class="block text-sm font-medium mb-1">Email</label>
      <%= f.email_field :email, class: "w-full border border-gray-300 rounded px-3 py-2", required: true %>
    </div>
    <%= f.submit "Criar Participante",
        class: "bg-green-700 text-white px-6 py-2 rounded hover:bg-green-800 cursor-pointer" %>
  <% end %>
  ```

- [ ] **Step 7: Create `app/views/admin/pot/show.html.erb`**

  ```erb
  <div class="flex items-center justify-between mb-6">
    <h1 class="text-2xl font-bold"><%= t("admin.pot.show.title") %></h1>
    <%= link_to t("admin.pot.show.export_csv"), report_admin_pot_path,
        class: "border border-green-700 text-green-700 px-4 py-2 rounded hover:bg-green-50" %>
  </div>

  <div class="bg-green-700 text-white rounded-lg p-6 mb-6 text-center">
    <div class="text-4xl font-bold">R$ <%= number_with_precision(@total_pot, precision: 2, delimiter: ".") %></div>
    <div class="text-sm mt-1 opacity-80"><%= t("admin.pot.show.total_pot") %></div>
  </div>

  <table class="w-full bg-white rounded-lg shadow overflow-hidden">
    <thead class="bg-gray-100 text-sm font-semibold">
      <tr>
        <th class="px-4 py-3 text-left"><%= t("admin.pot.show.name") %></th>
        <th class="px-4 py-3 text-right"><%= t("admin.pot.show.total_wagered") %></th>
        <th class="px-4 py-3 text-center"><%= t("admin.pot.show.status") %></th>
        <th class="px-4 py-3"></th>
      </tr>
    </thead>
    <tbody class="divide-y divide-gray-100" id="payment_rows">
      <% @rows.each do |row| %>
        <%= turbo_frame_tag "payment_#{row[:user].id}" do %>
          <tr>
            <td class="px-4 py-3"><%= row[:user].name %></td>
            <td class="px-4 py-3 text-right">R$ <%= number_with_precision(row[:amount_owed], precision: 2) %></td>
            <td class="px-4 py-3 text-center">
              <span class="text-xs font-medium px-2 py-1 rounded <%= row[:payment]&.paid? ? 'bg-green-100 text-green-800' : 'bg-yellow-100 text-yellow-800' %>">
                <%= row[:payment]&.paid? ? t("admin.pot.show.paid") : t("admin.pot.show.unpaid") %>
              </span>
            </td>
            <td class="px-4 py-3 text-right">
              <% unless row[:payment]&.paid? %>
                <%= button_to t("admin.pot.show.confirm"), admin_payment_path(row[:user].id),
                    method: :patch,
                    class: "text-sm bg-green-700 text-white px-3 py-1 rounded hover:bg-green-800",
                    data: { turbo_frame: "payment_#{row[:user].id}" } %>
              <% end %>
            </td>
          </tr>
        <% end %>
      <% end %>
    </tbody>
  </table>
  ```

- [ ] **Step 8: Run tests — verify they pass**

  ```bash
  bin/rails test test/controllers/admin/users_controller_test.rb \
                 test/controllers/admin/pot_controller_test.rb
  ```

- [ ] **Step 9: Commit**

  ```bash
  git add app/controllers/admin/users_controller.rb \
          app/controllers/admin/pot_controller.rb \
          app/controllers/admin/payments_controller.rb \
          app/views/admin/users/ \
          app/views/admin/pot/ \
          test/controllers/admin/users_controller_test.rb \
          test/controllers/admin/pot_controller_test.rb
  git commit -m "Add admin users, pot overview, and payment confirmation"
  ```

---

### Task 16: Football-data.org API Sync

**Files:**
- Create: `app/models/championship/syncer.rb`
- Create: `app/jobs/match_sync_job.rb`
- Create: `test/jobs/score_calculation_job_test.rb` (already created — no change needed)

- [ ] **Step 1: Add API key to credentials**

  ```bash
  bin/rails credentials:edit
  ```

  Add the following (replace with your actual key from football-data.org):

  ```yaml
  football_data_api_key: YOUR_KEY_HERE
  ```

- [ ] **Step 2: Implement `app/models/championship/syncer.rb`**

  ```ruby
  require "net/http"

  class Championship::Syncer
    API_BASE = "https://api.football-data.org/v4"

    STATUS_MAP = {
      "TIMED"     => "scheduled",
      "SCHEDULED" => "scheduled",
      "FINISHED"  => "finished",
      "CANCELLED" => "cancelled",
      "POSTPONED" => "postponed"
    }.freeze

    def initialize(championship)
      @championship = championship
    end

    def call
      matches_data = fetch_matches
      upsert_matches(matches_data)
      @championship.update!(last_synced_at: Time.current, sync_error: nil)
    rescue => e
      @championship.update!(sync_error: e.message)
      raise
    end

    private

    def fetch_matches
      uri = URI("#{API_BASE}/competitions/#{@championship.api_id}/matches")
      request = Net::HTTP::Get.new(uri)
      request["X-Auth-Token"] = Rails.application.credentials.football_data_api_key!

      response = Net::HTTP.start(uri.hostname, uri.port, use_ssl: true) do |http|
        http.request(request)
      end

      raise "API error #{response.code}: #{response.body}" unless response.is_a?(Net::HTTPSuccess)

      JSON.parse(response.body).fetch("matches")
    end

    def upsert_matches(matches_data)
      matches_data.each do |data|
        round = find_or_create_round(data)

        match = Match.find_or_initialize_by(api_id: data["id"].to_s)
        was_finished = match.persisted? && match.finished?

        match.assign_attributes(
          round:      round,
          home_team:  data.dig("homeTeam", "name") || "TBD",
          away_team:  data.dig("awayTeam", "name") || "TBD",
          starts_at:  data["utcDate"],
          status:     STATUS_MAP.fetch(data["status"], "scheduled"),
          home_goals: data.dig("score", "fullTime", "home"),
          away_goals: data.dig("score", "fullTime", "away")
        )
        match.save!

        if match.finished? && !was_finished
          ScoreCalculationJob.perform_later(match.id)
        end
      end
    end

    def find_or_create_round(data)
      matchday = data["matchday"] || 1
      Round.find_or_create_by!(championship: @championship, number: matchday) do |r|
        r.starts_at = data["utcDate"]
        r.ends_at   = data["utcDate"]
      end
    end
  end
  ```

- [ ] **Step 3: Implement `app/jobs/match_sync_job.rb`**

  ```ruby
  class MatchSyncJob < ApplicationJob
    queue_as :default

    retry_on StandardError, wait: :polynomially_longer, attempts: 3

    def perform(championship_id = nil)
      championships = championship_id ? [Championship.find(championship_id)] : Championship.where.not(api_id: nil)
      championships.each { |c| c.sync! }
    end
  end
  ```

- [ ] **Step 4: Commit**

  ```bash
  git add app/models/championship/syncer.rb app/jobs/match_sync_job.rb
  git commit -m "Add Championship::Syncer and MatchSyncJob with football-data.org integration"
  ```

---

### Task 17: Solid Queue Scheduled Jobs

**Files:**
- Create: `config/recurring.yml`

- [ ] **Step 1: Create `config/recurring.yml`**

  ```yaml
  sync_matches_morning:
    class: MatchSyncJob
    schedule: "0 6 * * *"
    description: "Sync match schedule and overnight results"

  sync_matches_evening:
    class: MatchSyncJob
    schedule: "0 23 * * *"
    description: "Sync all results from matches played today"
  ```

- [ ] **Step 2: Verify Solid Queue is configured in `config/environments/production.rb`**

  Open `config/environments/production.rb` and confirm (or add):

  ```ruby
  config.active_job.queue_adapter = :solid_queue
  config.solid_queue.connects_to = { database: { writing: :queue } }
  ```

- [ ] **Step 3: Verify `config/database.yml` has queue database entry**

  Open `config/database.yml` and confirm it has a queue section (Rails 8 default includes this). It should look like:

  ```yaml
  queue: &queue
    <<: *default
    migrations_paths: db/queue_migrate
  ```

- [ ] **Step 4: Run queue migrations**

  ```bash
  bin/rails db:migrate
  ```

- [ ] **Step 5: Commit**

  ```bash
  git add config/recurring.yml
  git commit -m "Add Solid Queue recurring jobs for match sync (06:00 and 23:00 daily)"
  ```

---

### Task 18: Date Localization and Final Polish

**Files:**
- Modify: `config/locales/pt-BR.yml`
- Create: `config/initializers/date_formats.rb`

- [ ] **Step 1: Add date/time formats**

  Create `config/initializers/date_formats.rb`:

  ```ruby
  Date::DATE_FORMATS[:default]     = "%d/%m/%Y"
  Time::DATE_FORMATS[:default]     = "%d/%m/%Y %H:%M"
  Time::DATE_FORMATS[:short]       = "%d/%m %H:%M"
  ```

- [ ] **Step 2: Add Rails i18n date/time translations to `config/locales/pt-BR.yml`**

  Add under the `pt-BR:` key (merging with existing content):

  ```yaml
  pt-BR:
    date:
      formats:
        default: "%d/%m/%Y"
        short: "%d/%m"
        long: "%d de %B de %Y"
      month_names: [~, Janeiro, Fevereiro, Março, Abril, Maio, Junho,
                    Julho, Agosto, Setembro, Outubro, Novembro, Dezembro]
      abbr_month_names: [~, Jan, Fev, Mar, Abr, Mai, Jun,
                         Jul, Ago, Set, Out, Nov, Dez]
      day_names: [Domingo, Segunda-feira, Terça-feira, Quarta-feira,
                  Quinta-feira, Sexta-feira, Sábado]
      abbr_day_names: [Dom, Seg, Ter, Qua, Qui, Sex, Sáb]
    time:
      formats:
        default: "%d/%m/%Y %H:%M"
        short: "%d/%m %H:%M"
        long: "%d de %B de %Y, %H:%M"
      am: ""
      pm: ""
    number:
      currency:
        format:
          unit: "R$"
          separator: ","
          delimiter: "."
  ```

- [ ] **Step 3: Run full test suite to confirm nothing is broken**

  ```bash
  bin/rails test
  ```

  Expected: all tests pass.

- [ ] **Step 4: Commit**

  ```bash
  git add config/initializers/date_formats.rb config/locales/pt-BR.yml
  git commit -m "Add pt-BR date/time formats and number formatting"
  ```

---

### Task 19: End-to-End Smoke Test

- [ ] **Step 1: Start the development server**

  ```bash
  bin/dev
  ```

- [ ] **Step 2: Walk through the golden path manually**

  1. Open `http://localhost:3000`
  2. You should be redirected to `/login` — fill in name + email, submit
  3. Check your email (or Rails logs in dev for the magic link URL)
  4. Click the link — you should land on the dashboard
  5. Navigate to `/bets` — see matches grouped by round
  6. Submit a bet on an upcoming match with a wager amount — verify the Turbo Frame updates inline
  7. Navigate to `/ranking` — see the leaderboard
  8. Go to `/bets/history` — see past bets
  9. Log out and log back in as admin
  10. Navigate to `/admin/championships` — create a championship with `api_id: WC`
  11. Click Sync — verify `MatchSyncJob` is enqueued (check `bin/jobs` output)
  12. Navigate to `/admin/pot` — verify the pot shows participants and amounts
  13. Confirm a payment — verify the row updates via Turbo Frame

- [ ] **Step 3: Fix any issues found, then commit**

  ```bash
  git add -p
  git commit -m "Fix issues found during smoke test"
  ```

---

## Self-Review Against Spec

| Spec requirement | Task(s) |
|---|---|
| Magic link auth (self-register + admin create) | Task 9, Task 15 |
| Admin creates users | Task 15 |
| Championships with API sync | Task 5 (model), Task 13, Task 16 |
| Rounds and matches | Task 5, Task 14 |
| Per-match bets with amount and lock at kickoff | Task 6, Task 10 |
| Scoring 5/3/1/0 | Task 6 |
| ScoreCalculationJob | Task 12 |
| Ranking overall + per-round | Task 11 |
| Bet history | Task 10 |
| Dashboard with payment banner | Task 10 |
| Admin match result override | Task 14 |
| Admin toggle user active | Task 15 |
| Admin pot + payment confirm + CSV | Task 15 |
| MatchSyncJob 06:00 + 23:00 | Task 16, Task 17 |
| Cancelled match → nil points | Task 6 |
| Postponed match → lock shifts | Task 5 (match.rb) |
| API failure → admin warning | Task 16 (sync_error), Task 13 (view) |
| Duplicate bet → update, not error | Task 10 (find_or_initialize) |
| Inactive user → no email sent | Task 9 |
| pt-BR UI | Tasks 1, 18 |
| 37signals style (rich models, no services) | All tasks — `Bet#calculate_points!`, `Match#record_result!`, `Championship#sync!`, `Championship::Syncer` |
