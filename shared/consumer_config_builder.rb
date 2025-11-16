class ConsumerConfigBuilder
  def self.build_for_service(service_name)
    case service_name.to_s
    when 'application'
      build_application_config
    when 'chat'
      build_chat_config
    when 'message'
      build_message_config
    else
      raise "Unknown service: #{service_name}"
    end
  end
  
  private
  
  def self.build_application_config
    [
      {
        exchange: 'counter.events',
        queue: 'application_counter_queue',
        routing_key: 'counter.application.*',
        worker_class: ApplicationCounterWorker
      }
    ]
  end
  
  def self.build_chat_config
    [
      {
        exchange: 'chat.events',
        queue: 'chat_persistence_queue',
        routing_key: 'chat.created',
        worker_class: ChatPersistenceWorker
      },
      {
        exchange: 'counter.events',
        queue: 'chat_counter_queue',
        routing_key: 'counter.chat.*',
        worker_class: ChatCounterWorker
      }
    ]
  end
  
  def self.build_message_config
    [
      {
        exchange: 'message.events',
        queue: 'message_persistence_queue',
        routing_key: 'message.created',
        worker_class: MessagePersistenceWorker
      }
    ]
  end
  
end