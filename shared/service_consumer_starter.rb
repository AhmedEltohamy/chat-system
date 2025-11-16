class ServiceConsumerStarter
  def self.start_for(service_name, config = {})
    consumer_configs = ConsumerConfigBuilder.build_for_service(service_name)

    consumer_service = ConsumerService.new(service_name, config)
    
    consumer_configs.each do |consumer_config|
      consumer_service.add_consumer(consumer_config)
    end
    
    consumer_service.start
  end
end