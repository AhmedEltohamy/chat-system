shared_paths = [
    '/app/shared',                    # Docker mounted path
    Rails.root.join('shared'),  
    Rails.root.join('..', 'shared')
  ]
  
shared_dir = shared_paths.find { |path| Dir.exist?(path) }

shared_files = [
  'redis_client.rb',
  'message_queue.rb',
  'service_client.rb',
  'consumer_service.rb',
  'consumer_config_builder.rb',
  'service_consumer_starter.rb'
]

shared_files.each do |filename|
  file_path = File.join(shared_dir, filename)
  require file_path
end