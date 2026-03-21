# frozen_string_literal: true

require 'redis'
require 'connection_pool'
require 'json'
require 'erb'

require_relative 'nebula_queue/version'
require_relative 'nebula_queue/configuration'
require_relative 'nebula_queue/yaml_loader'
require_relative 'nebula_queue/connection'
require_relative 'nebula_queue/handler_registry'
require_relative 'nebula_queue/worker'
require_relative 'nebula_queue/Dispatcher'

module NebulaQueue # rubocop:disable Style/Documentation
  class Error < StandardError; end

  class << self
    def configure
      yield configuration
    end

    def configuration
      @configuration ||= Configuration.new
    end

    # Convenience accessor for the shared Redis connection pool.
    def redis(&block)
      Connection.pool.with(&block)
    end
  end
end
