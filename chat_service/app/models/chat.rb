class Chat < ApplicationRecord
  validates :chat_number, presence: true, uniqueness: { scope: :application_id }
  validates :application_id, presence: true
  validates :messages_count, presence: true, numericality: { greater_than_or_equal_to: 0 }
  
end