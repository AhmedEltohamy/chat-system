class ChatServiceStarter
  def self.start_consumers
    ServiceConsumerStarter.start_for('chat', {
      prefetch: 1
    })
  end
end