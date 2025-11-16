require 'bunny'
require 'json'

class ConsumerService
  attr_reader :service_name, :connection, :channel, :logger
  
  def initialize(service_name, config = {})
    @service_name = service_name
    @config = config
    @logger = Rails.logger
    @consumers = []
  end
  
  def start
    @logger.info "Starting #{@service_name} Consumer Service..."
    
    setup_connection
    setup_channel
    setup_consumers
    
    @logger.info "All #{@service_name} consumers started"
    
    # Keep running and handle graceful shutdown
    begin
      loop { sleep 1 }
    rescue Interrupt => _
      @logger.info "#{@service_name} consumer shutting down..."
      shutdown
    rescue => e
      @logger.error "Fatal error in #{@service_name} consumer: #{e.message}"
      @logger.error e.backtrace.join("\n")
      shutdown
      raise e
    end
  end
  
  def add_consumer(queue_config)
    @consumers << queue_config
  end
  
  private
  
  def setup_connection
    @connection = Bunny.new(
      host: ENV.fetch('RABBITMQ_HOST', 'localhost'),
      port: ENV.fetch('RABBITMQ_PORT', 5672),
      username: ENV.fetch('RABBITMQ_USER', 'guest'),
      password: ENV.fetch('RABBITMQ_PASS', 'guest')
    )
    @connection.start
  end
  
  def setup_channel
    @channel = @connection.create_channel
    @channel.prefetch(@config[:prefetch] || 1)
  end
  
  def setup_consumers
    @consumers.each do |consumer_config|
      setup_single_consumer(consumer_config)
    end
  end
  
  def setup_single_consumer(config)
    exchange_name = config[:exchange]
    queue_name = config[:queue]
    routing_key = config[:routing_key]
    worker_class = config[:worker_class]
    
    # Create exchange and queue
    exchange = @channel.topic(exchange_name, durable: true)
    queue = @channel.queue(queue_name, durable: true)
    queue.bind(exchange, routing_key: routing_key)
    
    @logger.info "#{@service_name} consumer listening on queue: #{queue_name}"
    
    # Set up consumer
    queue.subscribe(manual_ack: true) do |delivery_info, properties, body|
      begin
        event_data = JSON.parse(body)
        @logger.info "Received #{queue_name} event: #{event_data.inspect}"
        
        # Transform data if transformer provided
        if config[:transformer]
          event_data = config[:transformer].call(event_data)
        end
        
        # Enqueue to Sidekiq for processing
        worker_class.perform_async(event_data)
        
        @channel.ack(delivery_info.delivery_tag)
        @logger.info "#{queue_name} event acknowledged and queued for processing"
        
      rescue JSON::ParserError => e
        @logger.error "Invalid JSON in #{queue_name} event: #{e.message}"
        @channel.nack(delivery_info.delivery_tag, false, false) # Don't requeue invalid JSON
        
      rescue => e
        @logger.error "Error processing #{queue_name} event: #{e.message}"
        @logger.error e.backtrace.join("\n")
        @channel.nack(delivery_info.delivery_tag, false, true) # Requeue for retry
      end
    end
  end
  
  def shutdown
    @connection.close if @connection&.open?
  end
end