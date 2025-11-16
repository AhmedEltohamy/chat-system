class MessageSequenceService
  include Singleton

  def next_message_number(application_id, chat_id)
    key = "msg_seq:#{application_id}:#{chat_id}"
    number = SharedRedisClient.instance.incr(key)
    SharedRedisClient.instance.expire(key, 1.year.to_i) if number == 1
    number
  end
end