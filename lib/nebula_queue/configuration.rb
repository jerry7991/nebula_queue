# frozen_string_literal: true

module NebulaQueue
  # Holds user-supplied configuration for the gem.
  # All values have sensible defaults so the gem works out of the box
  # against a local Redis instance.
  class Configuration
    # Redis connection URL.  Reads NEBULA_REDIS_URL from the environment
    # so 12-factor apps never have to touch Ruby config.
    attr_accessor :redis_url

    # Size of the Redis connection pool (one connection per thread).
    attr_accessor :pool_size

    # Seconds to wait for a connection from the pool before raising.
    attr_accessor :pool_timeout

    # Default queue name used when a worker doesn't declare its own.
    attr_accessor :default_queue

    # How many times a failed job is retried before being dead-lettered.
    attr_accessor :max_retries

    # Directories the worker process will glob for worker files.
    # The client app sets this to wherever they keep their workers.
    # Paths can be absolute or relative to Dir.pwd (the app root).
    #
    # Example:
    #   NebulaQueue.configure do |config|
    #     config.worker_paths = ["app/workers", "lib/jobs"]
    #   end
    attr_accessor :worker_paths

    def initialize
      @redis_url    = ENV.fetch('NEBULA_REDIS_URL', 'redis://127.0.0.1:6379/0')
      @pool_size    = Integer(ENV.fetch('NEBULA_POOL_SIZE', 5))
      @pool_timeout = Float(ENV.fetch('NEBULA_POOL_TIMEOUT', 5))
      @default_queue = 'default'
      @max_retries   = 3
      @worker_paths  = []
    end
  end
end
