class CreateMatches < ActiveRecord::Migration[8.1]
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
end
