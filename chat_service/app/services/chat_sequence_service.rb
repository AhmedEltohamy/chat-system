class ChatSequenceService
  include Singleton
  
  def next_chat_number(application_id)
    key = "chat_seq:#{application_id}"
    number = SharedRedisClient.instance.incr(key)
    SharedRedisClient.instance.expire(key, 1.year.to_i) if number == 1
    number
  end
end