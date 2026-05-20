class CreateBets < ActiveRecord::Migration[8.1]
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
end
