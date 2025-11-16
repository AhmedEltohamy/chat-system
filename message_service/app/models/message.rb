class Message < ApplicationRecord
  include Elasticsearch::Model
  include Elasticsearch::Model::Callbacks

  validates :message_number, presence: true, uniqueness: { scope: :chat_id }
  validates :body, presence: true
  validates :chat_id, presence: true
  
  scope :ordered, -> { order(:message_number) }

  settings index: { number_of_shards: 1 } do
    mapping do
      indexes :chat_id, type: :integer
      indexes :body, type: :text, analyzer: :standard
      indexes :created_at, type: :date
    end
  end

  def self.search_in_chat(chat_id, query)
    __elasticsearch__.search(
      {
        query: {
          bool: {
            must: [
              { match: { body: query } },
              { term: { chat_id: chat_id } }
            ]
          }
        }
      }
    )
  end

end

Message.__elasticsearch__.create_index! force: true
Message.import