# frozen_string_literal: true

RSpec.describe NebulaQueue do
  describe 'VERSION' do
    it 'is a non-empty semver string' do
      expect(NebulaQueue::VERSION).to be_a(String)
      expect(NebulaQueue::VERSION).to match(/\A\d+\.\d+\.\d+/)
    end
  end

  describe '.configuration' do
    it 'memoises a single Configuration instance' do
      expect(NebulaQueue.configuration).to be_a(NebulaQueue::Configuration)
      expect(NebulaQueue.configuration).to equal(NebulaQueue.configuration)
    end
  end

  describe '.configure' do
    it 'yields the configuration so callers can mutate it' do
      NebulaQueue.configure do |c|
        c.default_queue = 'mailer'
        c.max_retries   = 7
      end

      expect(NebulaQueue.configuration.default_queue).to eq('mailer')
      expect(NebulaQueue.configuration.max_retries).to eq(7)
    end
  end

  describe '.redis', :redis do
    it 'yields a working Redis connection from the pool' do
      result = NebulaQueue.redis { |r| r.ping }
      expect(result).to eq('PONG')
    end

    it 'returns the value of the block' do
      NebulaQueue.redis { |r| r.set('nebula_queue:spec', 'hello') }
      value = NebulaQueue.redis { |r| r.get('nebula_queue:spec') }
      expect(value).to eq('hello')
    end
  end

  describe NebulaQueue::Error do
    it 'is a StandardError subclass' do
      expect(NebulaQueue::Error.ancestors).to include(StandardError)
    end
  end
end
