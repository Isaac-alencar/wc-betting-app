# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_05_20_153143) do
  create_table "bets", force: :cascade do |t|
    t.decimal "amount", precision: 10, scale: 2, null: false
    t.integer "away_goals", null: false
    t.datetime "created_at", null: false
    t.integer "home_goals", null: false
    t.integer "match_id", null: false
    t.integer "points"
    t.datetime "updated_at", null: false
    t.integer "user_id", null: false
    t.index ["match_id"], name: "index_bets_on_match_id"
    t.index ["user_id", "match_id"], name: "index_bets_on_user_id_and_match_id", unique: true
    t.index ["user_id"], name: "index_bets_on_user_id"
  end

  create_table "championships", force: :cascade do |t|
    t.string "api_id"
    t.datetime "created_at", null: false
    t.datetime "last_synced_at"
    t.string "name", null: false
    t.string "season", null: false
    t.string "status", default: "not_started", null: false
    t.text "sync_error"
    t.datetime "updated_at", null: false
    t.index ["api_id"], name: "index_championships_on_api_id", unique: true, where: "api_id IS NOT NULL"
  end

  create_table "magic_links", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "expires_at", null: false
    t.string "token", null: false
    t.datetime "updated_at", null: false
    t.datetime "used_at"
    t.integer "user_id", null: false
    t.index ["token"], name: "index_magic_links_on_token", unique: true
    t.index ["user_id"], name: "index_magic_links_on_user_id"
  end

  create_table "matches", force: :cascade do |t|
    t.string "api_id"
    t.integer "away_goals"
    t.string "away_team", null: false
    t.datetime "created_at", null: false
    t.integer "home_goals"
    t.string "home_team", null: false
    t.integer "round_id", null: false
    t.datetime "starts_at", null: false
    t.string "status", default: "scheduled", null: false
    t.datetime "updated_at", null: false
    t.index ["api_id"], name: "index_matches_on_api_id", unique: true, where: "api_id IS NOT NULL"
    t.index ["round_id"], name: "index_matches_on_round_id"
  end

  create_table "payments", force: :cascade do |t|
    t.integer "championship_id", null: false
    t.datetime "confirmed_at"
    t.datetime "created_at", null: false
    t.boolean "paid", default: false, null: false
    t.datetime "updated_at", null: false
    t.integer "user_id", null: false
    t.index ["championship_id"], name: "index_payments_on_championship_id"
    t.index ["user_id", "championship_id"], name: "index_payments_on_user_id_and_championship_id", unique: true
    t.index ["user_id"], name: "index_payments_on_user_id"
  end

  create_table "rounds", force: :cascade do |t|
    t.integer "championship_id", null: false
    t.datetime "created_at", null: false
    t.datetime "ends_at"
    t.integer "number", null: false
    t.datetime "starts_at"
    t.datetime "updated_at", null: false
    t.index ["championship_id", "number"], name: "index_rounds_on_championship_id_and_number", unique: true
    t.index ["championship_id"], name: "index_rounds_on_championship_id"
  end

  create_table "users", force: :cascade do |t|
    t.boolean "active", default: true, null: false
    t.boolean "admin", default: false, null: false
    t.datetime "created_at", null: false
    t.string "email", null: false
    t.string "name", null: false
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_users_on_email", unique: true
  end

  add_foreign_key "bets", "matches"
  add_foreign_key "bets", "users"
  add_foreign_key "magic_links", "users"
  add_foreign_key "matches", "rounds"
  add_foreign_key "payments", "championships"
  add_foreign_key "payments", "users"
  add_foreign_key "rounds", "championships"
end
