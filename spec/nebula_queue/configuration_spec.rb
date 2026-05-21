# frozen_string_literal: true

RSpec.describe NebulaQueue::Configuration do
  describe '#initialize defaults' do
    it 'defaults default_queue to "default"' do
      expect(fresh_configuration.default_queue).to eq('default')
    end

    it 'defaults max_retries to 3' do
      expect(fresh_configuration.max_retries).to eq(3)
    end

    it 'defaults worker_paths to an empty array' do
      expect(fresh_configuration.worker_paths).to eq([])
    end

    it 'reads redis_url from NEBULA_REDIS_URL' do
      original = ENV['NEBULA_REDIS_URL']
      ENV['NEBULA_REDIS_URL'] = 'redis://example.test:6380/3'
      expect(fresh_configuration.redis_url).to eq('redis://example.test:6380/3')
    ensure
      ENV['NEBULA_REDIS_URL'] = original
    end

    it 'coerces NEBULA_POOL_SIZE to an Integer' do
      original = ENV['NEBULA_POOL_SIZE']
      ENV['NEBULA_POOL_SIZE'] = '11'
      expect(fresh_configuration.pool_size).to eq(11)
    ensure
      ENV['NEBULA_POOL_SIZE'] = original
    end

    it 'coerces NEBULA_POOL_TIMEOUT to a Float' do
      original = ENV['NEBULA_POOL_TIMEOUT']
      ENV['NEBULA_POOL_TIMEOUT'] = '2.5'
      expect(fresh_configuration.pool_timeout).to eq(2.5)
    ensure
      ENV['NEBULA_POOL_TIMEOUT'] = original
    end
  end

  describe 'mutators' do
    it 'allows callers to override every attribute' do
      config = fresh_configuration
      config.redis_url     = 'redis://other:6379/1'
      config.pool_size     = 9
      config.pool_timeout  = 1.0
      config.default_queue = 'critical'
      config.max_retries   = 10
      config.worker_paths  = ['app/workers']

      expect(config.redis_url).to eq('redis://other:6379/1')
      expect(config.pool_size).to eq(9)
      expect(config.pool_timeout).to eq(1.0)
      expect(config.default_queue).to eq('critical')
      expect(config.max_retries).to eq(10)
      expect(config.worker_paths).to eq(['app/workers'])
    end
  end
end
