module NebulaQueue
  # Manages a thread-safe Redis connection pool for the entire gem.
  # All internal code should access Redis exclusively through this module
  # so that connections are never leaked.
  module Connection
    class << self
      # Returns the shared ConnectionPool instance, creating it on first call.
      # The pool is lazily initialised so that NebulaQueue.configure { } has a
      # chance to run before the first connection is opened.
      def pool
        @pool ||= build_pool
      end

      # Tears down the existing pool (used in tests and on reconfiguration).
      def reset!
        @pool&.shutdown { |conn| conn.close }
        @pool = nil
      end

      private

      def build_pool
        config = NebulaQueue.configuration

        ConnectionPool.new(size: config.pool_size, timeout: config.pool_timeout) do
          Redis.new(url: config.redis_url)
        end
      end
    end
  end
end
