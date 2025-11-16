require 'singleton'
require 'redis'

class SharedRedisClient
  include Singleton
  
  def initialize
    @redis = Redis.new(
      host: ENV.fetch('REDIS_HOST', 'localhost'),
      port: ENV.fetch('REDIS_PORT', 6379),
      db: ENV.fetch('REDIS_DB', 0)
    )
  end
  
  def incr(key)
    @redis.incr(key)
  end
  
  def get(key)
    @redis.get(key)
  end
  
  def setex(key, ttl, value)
    @redis.setex(key, ttl, value)
  end
  
  def del(key)
    @redis.del(key)
  end
  
  def eval(script, keys = [], args = [])
    @redis.eval(script, keys, args)
  end
  
  def expire(key, ttl)
    @redis.expire(key, ttl)
  end
end