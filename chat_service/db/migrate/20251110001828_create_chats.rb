class CreateChats < ActiveRecord::Migration[8.1]
  def change
    create_table :chats do |t|
      t.integer :application_id, null: false
      t.integer :chat_number, null: false
      t.integer :messages_count, default: 0
      t.timestamps
    end

    add_index :chats, [:application_id, :chat_number], unique: true
  end
end
