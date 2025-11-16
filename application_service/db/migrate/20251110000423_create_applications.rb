class CreateApplications < ActiveRecord::Migration[8.1]
  def change
    create_table :applications do |t|
      t.string :name, null: false
      t.string :token, null: false, index: { unique: true }
      t.integer :chats_count, default: 0
      t.timestamps
    end
  end
end
