class CreateChampionships < ActiveRecord::Migration[8.1]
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
end
