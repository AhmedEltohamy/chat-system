class ApplicationCounterWorker
  include Sidekiq::Worker
  
  sidekiq_options queue: 'application_counters', retry: 3, dead: false
  
  def perform(event_data)
    logger.info "Processing application counter update: #{event_data.inspect}"
    
    application_id = event_data['application_id']
    
    begin
      application = Application.find(application_id)
      application.increment!(:chats_count, 1)

      logger.info "Updated chats_count for application #{application_id}: +#{application.as_json}"
      
      cache_application(application)
      
    rescue ActiveRecord::RecordNotFound => e
      logger.error "Application not found: #{application_id}"
      # Don't retry for missing records
      return
      
    rescue => e
      logger.error "Error updating application counter: #{e.message}"
      logger.error e.backtrace.join("\n")
      raise e
    end
  end
  
  private

  def cache_application(application)
    app_data = application.as_json(only: [:id, :name, :token, :chats_count])
    SharedRedisClient.instance.setex("app:#{application.token}", 15.minutes.to_i, app_data.to_json)
  end

end