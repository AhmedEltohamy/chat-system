class MessageServiceStarter
  def self.start_consumers
    ServiceConsumerStarter.start_for('message', {
      prefetch: 2
    })
  end
end