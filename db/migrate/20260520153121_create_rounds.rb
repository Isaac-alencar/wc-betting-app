class CreateRounds < ActiveRecord::Migration[8.1]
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
end
