require 'singleton'
require 'bunny'
require 'json'

class SharedMessageQueue
  include Singleton
  
  def initialize
    @connection = Bunny.new(
      host: ENV.fetch('RABBITMQ_HOST', 'localhost'),
      port: ENV.fetch('RABBITMQ_PORT', 5672),
      username: ENV.fetch('RABBITMQ_USER', 'guest'),
      password: ENV.fetch('RABBITMQ_PASS', 'guest')
    )
    @connection.start
    @channel = @connection.create_channel
    setup_exchanges
  end
  
  def publish(exchange_name, routing_key, data)
    exchange = @exchanges[exchange_name]
    exchange.publish(
      data.to_json,
      routing_key: routing_key,
      persistent: true,
      timestamp: Time.current.to_i
    )
  end
  
  private
  
  def setup_exchanges
    @exchanges = {
      'application' => @channel.topic('application.events', durable: true),
      'chat' => @channel.topic('chat.events', durable: true),
      'message' => @channel.topic('message.events', durable: true),
      'counter' => @channel.topic('counter.events', durable: true)
    }
  end
end