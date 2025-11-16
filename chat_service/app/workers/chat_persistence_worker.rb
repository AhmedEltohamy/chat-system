class ChatPersistenceWorker
  include Sidekiq::Worker
  
  sidekiq_options queue: 'chat_persistence', retry: 3, dead: false
  
  def perform(event_data)
    logger.info "Processing chat persistence: #{event_data.inspect}"
    
    application_id = event_data['application_id']
    chat_number = event_data['chat_number']
    created_at = event_data['created_at']
    
    begin
      existing_chat = Chat.find_by(application_id: application_id, chat_number: chat_number)
      
      if existing_chat
        logger.info "Chat already exists: app_id=#{application_id}, chat_number=#{chat_number}"
        return
      end
      
      chat = Chat.create!(
        application_id: application_id,
        chat_number: chat_number,
        messages_count: 0,
        created_at: created_at
      )

      SharedMessageQueue.instance.publish(
        'counter',
        'counter.application.chats',
        {
          application_id: application_id,
          timestamp: Time.current.iso8601
        }
      )
      
      logger.info "Chat persisted successfully: id=#{chat.id}, app_id=#{application_id}, chat_number=#{chat_number}"
      
      cache_chat(chat)

    rescue ActiveRecord::RecordInvalid => e
      logger.error "Validation error creating chat: #{e.message}"
      return
      
    rescue => e
      logger.error "Error persisting chat: #{e.message}"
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