class ChatCounterWorker
  include Sidekiq::Worker
  
  sidekiq_options queue: 'chat_counters', retry: 3, dead: false
  
  def perform(event_data)
    logger.info "Processing chat counter update: #{event_data.inspect}"
    
    chat_id = event_data['chat_id']
    
    begin
      chat = Chat.find(chat_id)
      chat.increment!(:messages_count, 1)

      cache_chat(chat)
      
      logger.info "Updated messages_count for chat #{chat_id}: +1"
      
    rescue ActiveRecord::RecordNotFound => e
      logger.error "Chat not found: #{chat_id}"
      return
      
    rescue => e
      logger.error "Error updating chat counter: #{e.message}"
      logger.error e.backtrace.join("\n")
      raise e
    end
  end
  
  private

  def cache_chat(chat)
    chat_data = chat.as_json(only: [:id, :chat_number, :messages_count, :application_id])
    SharedRedisClient.instance.setex("chat:#{chat.application_id}:#{chat.chat_number}", 15.minutes.to_i, chat_data.to_json)
  end
end