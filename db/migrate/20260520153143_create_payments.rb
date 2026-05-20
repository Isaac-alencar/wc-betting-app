class CreatePayments < ActiveRecord::Migration[8.1]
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
end
