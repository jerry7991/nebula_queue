# frozen_string_literal: true

require 'yaml'

module NebulaQueue
  # Reads nebula_queue.yml from the app root (Dir.pwd) and applies
  # the values onto a Configuration instance.
  #
  # The file is optional — if it doesn't exist, nothing happens and
  # all defaults stay in place.
  #
  # Supported keys (all optional):
  #
  #   redis_url:     redis://localhost:6379/0
  #   pool_size:     5
  #   pool_timeout:  5
  #   default_queue: default
  #   max_retries:   3
  #   worker_paths:
  #     - app/workers
  #     - lib/jobs
  #
  module YamlLoader
    CONFIG_FILENAME = 'nebula_queue.yml'

    # Locate, parse, and apply the YAML config file.
    #
    # @param config [Configuration] the instance to mutate
    # @param root   [String]        directory to search (defaults to Dir.pwd)
    def self.load!(config, root: Dir.pwd)
      path = File.join(root, CONFIG_FILENAME)
      return unless File.exist?(path)

      raw  = YAML.safe_load(ERB.new(File.read(path)).result, symbolize_names: false)
      data = raw || {}

      apply(config, data)

      puts "[NebulaQueue] Loaded config from #{path}"
    end

    # ---------------------------------------------------------------------------
    private_class_method def self.apply(config, data)
      config.redis_url     = data['redis_url'] if data.key?('redis_url')
      config.pool_size     = Integer(data['pool_size'])   if data.key?('pool_size')
      config.pool_timeout  = Float(data['pool_timeout'])  if data.key?('pool_timeout')
      config.default_queue = data['default_queue'] if data.key?('default_queue')
      config.max_retries   = Integer(data['max_retries']) if data.key?('max_retries')

      return unless data.key?('worker_paths')

      paths = Array(data['worker_paths']).map(&:to_s).reject(&:empty?)
      config.worker_paths = paths unless paths.empty?
    end
  end
end
