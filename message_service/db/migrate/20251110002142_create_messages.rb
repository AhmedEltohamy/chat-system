class CreateMessages < ActiveRecord::Migration[8.1]
  def change
    create_table :messages do |t|
      t.integer :chat_id, null: false
      t.integer :message_number, null: false
      t.text :body, null: false
      t.timestamps
    end

    add_index :messages, [:chat_id, :message_number], unique: true
  end
end
