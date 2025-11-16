class MessagePersistenceWorker
  include Sidekiq::Worker
  
  sidekiq_options queue: 'message_persistence', retry: 3, dead: false
  
  def perform(event_data)
    logger.info "Processing message persistence: #{event_data.inspect}"
    
    chat_id = event_data['chat_id']
    message_number = event_data['message_number']
    body = event_data['body']
    created_at = event_data['created_at']
    
    begin
      existing_message = Message.find_by(chat_id: chat_id, message_number: message_number)
      
      if existing_message
        logger.info "Message already exists: chat_id=#{chat_id}, message_number=#{message_number}"
        return
      end
      
      message = Message.create!(
        chat_id: chat_id,
        message_number: message_number,
        body: body,
        created_at: created_at
      )
      
      SharedMessageQueue.instance.publish(
        'counter',
        'counter.chat.messages',
        {
          chat_id: chat_id,
          timestamp: Time.current.iso8601
        }
      )
      
      logger.info "Message persisted successfully: id=#{message.id}, chat_id=#{chat_id}, message_number=#{message_number}"
      
    rescue ActiveRecord::RecordInvalid => e
      logger.error "Validation error creating message: #{e.message}"
      return
      
    rescue => e
      logger.error "Error persisting message: #{e.message}"
      logger.error e.backtrace.join("\n")
      raise e
    end
  end
end