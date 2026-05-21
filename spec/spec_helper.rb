# frozen_string_literal: true

ENV['NEBULA_REDIS_URL'] ||= 'redis://127.0.0.1:6379/15'

require 'stringio'
require 'tmpdir'
require 'nebula_queue'

module SpecHelpers
  # Wrap blocks that register workers so the gem's `puts "Registering …"`
  # chatter doesn't pollute test output.
  def silence_stdout
    original = $stdout
    $stdout  = StringIO.new
    yield
  ensure
    $stdout = original
  end

  # Build a fresh Configuration instance without touching the global one.
  def fresh_configuration
    NebulaQueue::Configuration.new
  end
end

RSpec.configure do |config|
  config.expect_with :rspec do |c|
    c.syntax = :expect
  end

  config.disable_monkey_patching!
  config.order = :random
  Kernel.srand config.seed

  config.include SpecHelpers

  config.before(:each) do
    NebulaQueue.instance_variable_set(:@configuration, nil)
    NebulaQueue::HandlerRegistry.clear!
    NebulaQueue::Connection.reset!
  end

  config.before(:each, :redis) do
    NebulaQueue.redis { |r| r.flushdb }
  end

  config.after(:each, :redis) do
    NebulaQueue.redis { |r| r.flushdb }
    NebulaQueue::Connection.reset!
  end
end
