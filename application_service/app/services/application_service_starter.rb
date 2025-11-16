class ApplicationServiceStarter
  def self.start_consumers
    ServiceConsumerStarter.start_for('application', {
      prefetch: 1
    })
  end
end